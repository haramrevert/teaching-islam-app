import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the learner wants the knowledge map drawn or as a list. The list says the same in
/// words, and is where people with large text start, because names on a map need room.
class MapOrList extends StatefulWidget {
  const MapOrList({super.key, required this.builder});

  final Widget Function(
    BuildContext context,
    bool asList,
    void Function(bool asList) choose,
  )
  builder;

  @override
  State<MapOrList> createState() => _MapOrListState();
}

class _MapOrListState extends State<MapOrList> {
  static const _key = 'map.asList';

  /// Shared, so that the subject's page and the main map always agree. Null: not chosen.
  static final _chosen = ValueNotifier<bool?>(null);

  @override
  void initState() {
    super.initState();
    unawaited(() async {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) _chosen.value = prefs.getBool(_key);
    }());
  }

  void _choose(bool asList) {
    _chosen.value = asList;
    unawaited(() async {
      await (await SharedPreferences.getInstance()).setBool(_key, asList);
    }());
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _chosen,
    builder: (context, chosen, _) => widget.builder(
      context,
      chosen ?? MediaQuery.textScalerOf(context).scale(1) > 1.25,
      _choose,
    ),
  );
}
