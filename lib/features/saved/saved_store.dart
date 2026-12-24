import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What can be saved: a lesson or a glossary word.
enum SavedKind { lesson, word }

/// One saved lesson or word, with the time it was saved.
class SavedItem {
  const SavedItem(this.kind, this.id, this.savedAt);

  final SavedKind kind;
  final String id;
  final DateTime savedAt;

  Map<String, Object> toJson() => {
    'kind': kind.name,
    'id': id,
    'at': savedAt.millisecondsSinceEpoch,
  };

  /// Null for an entry this version cannot read, so one odd entry never loses the rest.
  static SavedItem? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final kind = SavedKind.values
        .where((k) => k.name == raw['kind'])
        .firstOrNull;
    final id = raw['id'];
    final at = raw['at'];
    if (kind == null || id is! String || id.isEmpty || at is! int) return null;
    return SavedItem(kind, id, DateTime.fromMillisecondsSinceEpoch(at));
  }
}

/// Lessons and words the learner saved to come back to. Kept on the device only.
class SavedStore extends ChangeNotifier {
  SavedStore({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final List<SavedItem> _items = [];

  static const _key = 'saved.items';

  /// Newest first.
  List<SavedItem> get items => List.unmodifiable(_items);

  List<SavedItem> of(SavedKind kind) => [
    for (final i in _items)
      if (i.kind == kind) i,
  ];

  bool isSaved(SavedKind kind, String id) =>
      _items.any((i) => i.kind == kind && i.id == id);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _items.clear();
    final raw = p.getString(_key);
    if (raw != null) {
      try {
        final seen = <(SavedKind, String)>{};
        for (final e in jsonDecode(raw) as List) {
          final item = SavedItem.fromJson(e);
          if (item != null && seen.add((item.kind, item.id))) _items.add(item);
        }
      } catch (e) {
        // A damaged list must not stop the app from opening.
        debugPrint('Could not read saved items: $e');
      }
    }
    _items.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    notifyListeners();
  }

  /// Saves [id], or removes it if it was saved. Returns whether it is saved now.
  Future<bool> toggle(SavedKind kind, String id) async {
    final now = !isSaved(kind, id);
    if (now) {
      _items.insert(0, SavedItem(kind, id, _clock()));
    } else {
      _items.removeWhere((i) => i.kind == kind && i.id == id);
    }
    notifyListeners();
    await _save();
    return now;
  }

  Future<void> remove(SavedKind kind, String id) async {
    if (!isSaved(kind, id)) return;
    await toggle(kind, id);
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode([for (final i in _items) i.toJson()]));
  }
}

/// Makes the saved lessons and words available to every screen.
class SavedScope extends InheritedNotifier<SavedStore> {
  const SavedScope({super.key, required SavedStore store, required super.child})
    : super(notifier: store);

  /// The store, or null outside the app (a test that builds one screen alone).
  static SavedStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SavedScope>()?.notifier;
}
