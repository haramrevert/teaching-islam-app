import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which people the learner has ticked as known. Saved on the device.
class PeopleStore extends ChangeNotifier {
  static const _key = 'people.known';

  final Set<String> known = {};

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    known
      ..clear()
      ..addAll(p.getStringList(_key) ?? const []);
    notifyListeners();
  }

  /// Forgets every tick, for "Start over" in Settings.
  Future<void> reset() async {
    known.clear();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }

  Future<void> setKnown(String id, bool value) async {
    final changed = value ? known.add(id) : known.remove(id);
    if (!changed) return;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_key, known.toList()..sort());
  }
}

/// Makes the ticks available to every screen.
class PeopleScope extends InheritedNotifier<PeopleStore> {
  const PeopleScope({
    super.key,
    required PeopleStore store,
    required super.child,
  }) : super(notifier: store);

  /// The store, or null outside the app (a widget test that builds one block).
  static PeopleStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PeopleScope>()?.notifier;
}
