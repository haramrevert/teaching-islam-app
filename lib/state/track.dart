import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/content.dart';

/// Branches whose school of law and theology are fixed by the branch itself.
const branchSchools = {
  'twelver': (madhab: 'jafari', aqeedah: 'twelver'),
  'zaydi': (madhab: 'zaydi', aqeedah: 'zaydi'),
  'ismaili': (madhab: 'ismaili', aqeedah: 'ismaili'),
};

/// Everything the learner has told the app and done in it. Saved on the device.
class Track extends ChangeNotifier {
  /// 'yes', 'no' or 'skip'. Null until the starting questions are answered.
  String? muslim;

  /// 'new', 'basics' or 'advanced'.
  String knowledge = 'new';

  /// 'sunni', 'shia' or 'other'. Null until chosen.
  String? family;

  /// 'sunni', 'twelver', 'zaydi', 'ismaili', or 'compare' when nothing is chosen.
  String tradition = 'compare';
  String? madhab;
  String? aqeedah;

  /// 'mine' shows only the learner's own school in rulings; 'all' lists every school, theirs first.
  String? rulingsView;

  /// Sunni learners: whether Sufi material is part of their path. Null until chosen.
  bool? sufism;

  final Set<String> done = {};

  bool get onboarded => muslim != null;
  bool get onlyMine => rulingsView == 'mine';

  static const _key = 'profile.v1';

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final list = p.getStringList(_key);
    if (list == null) return;
    final m = {
      for (final e in list) e.split('=').first: e.substring(e.indexOf('=') + 1),
    };
    String? s(String k) => (m[k] == null || m[k]!.isEmpty) ? null : m[k];
    muslim = s('muslim');
    knowledge = s('knowledge') ?? 'new';
    family = s('family');
    tradition = s('tradition') ?? 'compare';
    madhab = s('madhab');
    aqeedah = s('aqeedah');
    rulingsView = s('rulingsView');
    sufism = s('sufism') == null ? null : s('sufism') == 'true';
    done
      ..clear()
      ..addAll((s('done') ?? '').split(',').where((e) => e.isNotEmpty));
    notifyListeners();
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_key, [
      'muslim=${muslim ?? ''}',
      'knowledge=$knowledge',
      'family=${family ?? ''}',
      'tradition=$tradition',
      'madhab=${madhab ?? ''}',
      'aqeedah=${aqeedah ?? ''}',
      'rulingsView=${rulingsView ?? ''}',
      'sufism=${sufism ?? ''}',
      'done=${done.join(',')}',
    ]);
    notifyListeners();
  }

  /// Sets the tradition family and clears choices that depended on the old one.
  void setFamily(String? value) {
    if (value == family) return;
    family = value;
    madhab = null;
    aqeedah = null;
    tradition = value == 'sunni' ? 'sunni' : 'compare';
  }

  /// Sets a Shia branch, which also fixes school of law and theology.
  void setBranch(String? branch) {
    final schools = branchSchools[branch];
    family = 'shia';
    tradition = schools == null ? 'compare' : branch!;
    madhab = schools?.madhab;
    aqeedah = schools?.aqeedah;
  }

  Future<void> reset() async {
    muslim = null;
    knowledge = 'new';
    family = null;
    tradition = 'compare';
    madhab = null;
    aqeedah = null;
    rulingsView = null;
    sufism = null;
    done.clear();
    await save();
  }

  Future<void> toggleDone(String lessonId) async {
    if (!done.remove(lessonId)) done.add(lessonId);
    await save();
  }

  /// Whether a roadmap `when` condition holds for this learner.
  bool matches(Map<String, dynamic>? when) {
    if (when == null) return true;
    for (final e in when.entries) {
      final actual = switch (e.key) {
        'family' => family,
        'tradition' => tradition,
        'madhab' => madhab,
        'aqeedah' => aqeedah,
        _ => null,
      };
      if (actual != e.value) return false;
    }
    return true;
  }

  /// How closely a group matches this learner: higher is listed first.
  int matchScore(Group g) {
    var score = 0;
    // A Shia branch fixes both school of law and theology, so matching it counts
    // as much as matching a Sunni learner's madhab or aqeedah.
    if (g.tradition != null && g.tradition == tradition) {
      score += branchSchools.containsKey(tradition) ? 2 : 1;
    }
    if (g.madhab != null && g.madhab == madhab) score += 2;
    if (g.aqeedah != null && g.aqeedah == aqeedah) score += 2;
    return score;
  }

  /// Whether a block limited by `showFor` is visible to this learner.
  bool canSee(List<Group> showFor) {
    if (showFor.isEmpty || tradition == 'compare') return true;
    return showFor.any(
      (g) =>
          (g.tradition == null ||
              g.tradition == tradition ||
              g.tradition == 'all') &&
          (g.madhab == null || g.madhab == madhab) &&
          (g.aqeedah == null || g.aqeedah == aqeedah),
    );
  }
}

/// Makes the learner's profile available to every screen.
class TrackScope extends InheritedNotifier<Track> {
  const TrackScope({super.key, required Track track, required super.child})
    : super(notifier: track);

  static Track of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TrackScope>()!.notifier!;
}
