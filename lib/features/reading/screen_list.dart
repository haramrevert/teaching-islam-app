import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../update/update_service.dart';

/// Phone models by kind of screen. The app ships a list (`assets/content/screens.json`) and,
/// with a connection, fetches the newest one. The phone is looked up in it on the phone
/// itself, so its model is never sent anywhere.
class ScreenList {
  const ScreenList._(this.updated, this._oled, this._lcd);

  static const _asset = 'assets/content/screens.json';
  static const _url =
      'https://raw.githubusercontent.com/haramrevert/teaching-islam-app/main/$_asset';
  static const _saved = 'screens.list';
  static const _lastFetch = 'screens.lastFetch';
  static const _fetchEvery = Duration(days: 7);

  /// The day the list was made, such as "2026-12-23". Later days sort later.
  final String updated;
  final Map<String, List<String>> _oled;
  final Map<String, List<String>> _lcd;

  /// Reads a list. Throws a [FormatException] for anything that is not one.
  factory ScreenList.parse(String text) {
    final data = jsonDecode(text);
    if (data case {
      'format': 1,
      'updated': final String updated,
      'oled': final Map<String, dynamic> oled,
      'lcd': final Map<String, dynamic> lcd,
    }) {
      return ScreenList._(updated, _makers(oled), _makers(lcd));
    }
    throw const FormatException('Not a list of screens');
  }

  static Map<String, List<String>> _makers(Map<String, dynamic> m) => {
    for (final e in m.entries)
      if (e.value case final List<dynamic> models)
        e.key: models.whereType<String>().toList()
      else
        e.key: throw const FormatException('Not a list of models'),
  };

  /// Whether [model] has an OLED screen: null when the list does not have it.
  bool? isOled(String manufacturer, String model) {
    final maker = manufacturer.toLowerCase();
    bool listed(List<String>? models) =>
        models?.any(
          (m) => m.endsWith('*')
              ? model.startsWith(m.substring(0, m.length - 1))
              : model == m,
        ) ??
        false;
    if (listed(_lcd[maker])) return false;
    if (listed(_oled[maker])) return true;
    return null;
  }

  /// The newest list on this phone: the downloaded one, or the one the app came with.
  static Future<ScreenList> load() async {
    final shipped = ScreenList.parse(await rootBundle.loadString(_asset));
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_saved);
    if (saved == null) return shipped;
    try {
      final downloaded = ScreenList.parse(saved);
      return downloaded.updated.compareTo(shipped.updated) > 0
          ? downloaded
          : shipped;
    } on FormatException {
      return shipped;
    }
  }

  /// Fetches the newest list, at most once a week, and saves it. True if it did. Without a
  /// connection it changes nothing and tries again at the next launch.
  static Future<bool> refresh({
    Future<String> Function() fetch = _download,
    DateTime? now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final time = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final last = prefs.getInt(_lastFetch);
    if (last != null && time - last < _fetchEvery.inMilliseconds) return false;
    try {
      final text = await fetch();
      ScreenList.parse(text); // Keeps what we have if this is not a list.
      await prefs.setString(_saved, text);
      await prefs.setInt(_lastFetch, time);
      return true;
    } on Object {
      return false;
    }
  }

  /// Whether this app may fetch the list: a real Android build, and the learner has not
  /// switched off looking for updates by itself.
  static Future<bool> mayFetch() async =>
      UpdateService.supported && await UpdateService.autoCheckEnabled();

  static Future<String> _download() async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..userAgent = 'learn-islam-app';
    try {
      final request = await client.getUrl(Uri.parse(_url));
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      if (response.statusCode != 200) {
        await response.drain<void>();
        throw HttpException('GitHub answered ${response.statusCode}');
      }
      return await response.transform(utf8.decoder).join();
    } finally {
      client.close();
    }
  }
}
