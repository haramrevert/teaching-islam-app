import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Everything the app keeps on the phone, as one file the learner can take to a
/// new phone. The app keeps all of it in shared preferences, so the file holds
/// every saved value except the few that only make sense on this phone.
class ProgressFile {
  ProgressFile._(this.savedAt, this.values);

  static const format = 'learn-islam-progress';
  static const version = 1;

  /// Values that belong to this phone and are never copied: when it last looked for an
  /// update or an answer, the list of phone screens, and reports it still has to send
  /// (this phone sends them, so a copy would send them twice). A new store that keeps
  /// such a value adds its key here.
  static const deviceOnly = {
    'updates.lastCheck',
    'reports.waiting',
    'reports.lastAsk',
    'screens.lastFetch',
    'screens.list',
    // Whoever has its secret is that learner in the leagues.
    'leagues.v1',
  };

  final DateTime savedAt;

  /// Saved values by key: bool, int, double, String or a list of strings.
  final Map<String, Object> values;

  /// Reads everything this phone has saved.
  static Future<ProgressFile> fromPhone({DateTime? now}) async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    final values = <String, Object>{
      for (final k in p.getKeys().toList()..sort())
        if (!deviceOnly.contains(k) && p.get(k) != null) k: p.get(k)!,
    };
    return ProgressFile._((now ?? DateTime.now()).toUtc(), values);
  }

  /// The file's text. Each value carries its type, so loading puts back exactly
  /// what was saved.
  String encode() => const JsonEncoder.withIndent(' ').convert({
    'format': format,
    'version': version,
    'savedAt': savedAt.toIso8601String(),
    'values': {
      for (final e in values.entries)
        e.key: {'type': _typeOf(e.value), 'value': e.value},
    },
  });

  static String _typeOf(Object v) => switch (v) {
    bool() => 'bool',
    int() => 'int',
    double() => 'double',
    String() => 'string',
    List() => 'strings',
    _ => throw ArgumentError('Cannot save a ${v.runtimeType}'),
  };

  /// Checks a file before anything is changed. Throws a [FormatException] whose
  /// message can be shown to the learner as it is.
  static ProgressFile decode(String text) {
    Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw const FormatException(
        'This file is not a progress file from this app.',
      );
    }
    if (json is! Map || json['format'] != format) {
      throw const FormatException(
        'This file is not a progress file from this app.',
      );
    }
    final v = json['version'];
    if (v is! int || v > version) {
      throw const FormatException(
        'This file comes from a newer version of the app. Update the app, then '
        'load it again.',
      );
    }
    final savedAt = DateTime.tryParse('${json['savedAt']}');
    final raw = json['values'];
    if (savedAt == null || raw is! Map) {
      throw const FormatException('This progress file is damaged.');
    }
    final values = <String, Object>{};
    for (final e in raw.entries) {
      final entry = e.value;
      if (e.key is! String || entry is! Map) {
        throw const FormatException('This progress file is damaged.');
      }
      final value = entry['value'];
      final ok = switch (entry['type']) {
        'bool' => value is bool,
        'int' => value is int,
        'double' => value is num,
        'string' => value is String,
        'strings' => value is List && value.every((x) => x is String),
        _ => false,
      };
      if (!ok) throw const FormatException('This progress file is damaged.');
      values[e.key as String] = switch (entry['type']) {
        'double' => (value as num).toDouble(),
        'strings' => List<String>.from(value as List),
        _ => value as Object,
      };
    }
    return ProgressFile._(savedAt, values);
  }

  /// Puts this file's progress on the phone in place of what is there. If any
  /// write fails, the phone's own progress is put back as it was.
  Future<void> restore() async {
    final p = await SharedPreferences.getInstance();
    final before = await fromPhone();
    try {
      await _replaceWith(p, values);
    } catch (e) {
      debugPrint('Loading progress failed, putting the old progress back: $e');
      await _replaceWith(p, before.values);
      rethrow;
    }
  }

  static Future<void> _replaceWith(
    SharedPreferences p,
    Map<String, Object> values,
  ) async {
    for (final k in p.getKeys().toList()) {
      if (!deviceOnly.contains(k) && !values.containsKey(k)) await p.remove(k);
    }
    for (final e in values.entries) {
      if (deviceOnly.contains(e.key)) continue;
      final ok = switch (e.value) {
        final bool v => await p.setBool(e.key, v),
        final int v => await p.setInt(e.key, v),
        final double v => await p.setDouble(e.key, v),
        final String v => await p.setString(e.key, v),
        final List<String> v => await p.setStringList(e.key, v),
        _ => false,
      };
      if (!ok) throw StateError('Could not save ${e.key}');
    }
  }

  /// What is in the file, in plain words, for the learner to read before saving
  /// or loading it.
  List<String> describe() {
    final lines = <String>[];
    final profile = values['profile.v1'];
    if (profile is List<String>) {
      final m = {
        for (final e in profile)
          e.split('=').first: e.substring(e.indexOf('=') + 1),
      };
      lines.add(
        'Your answers to the starting questions: whether you are Muslim, and '
        'your tradition, school and creed if you chose them',
      );
      final done = (m['done'] ?? '').split(',').where((e) => e.isNotEmpty);
      lines.add('Lessons marked as done: ${done.length}');
    }
    final review = values['review.v1'];
    if (review is String) {
      try {
        final cards = (jsonDecode(review) as Map)['cards'] as Map;
        lines.add(
          'Review questions and how well you remember them: ${cards.length}',
        );
      } catch (_) {
        lines.add('Review questions and how well you remember them');
      }
    }
    int count(String prefix) =>
        values.keys.where((k) => k.startsWith(prefix)).length;
    final saved = values['saved.items'];
    if (saved is String) {
      try {
        lines.add(
          'Saved lessons and words: ${(jsonDecode(saved) as List).length}',
        );
      } catch (_) {
        lines.add('Saved lessons and words');
      }
    }
    if (count('notes.') > 0) lines.add('Your notes: ${count('notes.')}');
    if (count('flashcards.') > 0) lines.add('Your flash cards');
    if (count('lesson.step.') + count('cards.') > 0) {
      lines.add('Where you stopped in lessons read in steps or cards');
    }
    if (count('game.') > 0) {
      lines.add('Points, levels and the topics you passed');
    }
    if (count('icons.') > 0) lines.add('App icons you earned');
    if (count('memorize.') > 0) lines.add('The verses you memorized');
    if (count('tajweed.') > 0) lines.add('Your tajweed practice');
    if (count('skills.') > 0) lines.add('Your Arabic levels');
    if (count('people.') > 0) lines.add('The scholars and people you know');
    if (count('reports.') + count('experiments.') + count('feedback.answers') >
        0) {
      lines.add('Problems you reported and your answers about new options');
    }
    if (count('reading.') +
            count('presentation.') +
            count('updates.') +
            count('feedback.sound') +
            count('feedback.vibration') >
        0) {
      lines.add('Your settings: reading, appearance, sounds and updates');
    }
    const known = [
      'profile.v1',
      'review.v1',
      'saved.items',
      'notes.',
      'lesson.step.',
      'cards.',
      'flashcards.',
      'game.',
      'icons.',
      'memorize.',
      'tajweed.',
      'people.',
      'skills.',
      'reports.',
      'experiments.',
      'feedback.',
      'reading.',
      'presentation.',
      'updates.',
    ];
    final other = values.keys.where((k) => !known.any(k.startsWith)).length;
    if (other > 0) {
      lines.add('Other progress: $other items');
    }
    return lines;
  }
}
