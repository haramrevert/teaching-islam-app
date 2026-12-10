import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/content.dart';

class Option {
  const Option(this.id, this.label, this.description);
  final String id;
  final String label;
  final String description;
}

const traditions = [
  Option('sunni', 'Sunni', 'The majority tradition. Main focus of this app.'),
  Option('twelver', 'Twelver Shia', 'The largest Shia branch.'),
  Option('compare', 'Compare all', 'No choice yet: every group is shown equally.'),
];

const madhabsByTradition = {
  'sunni': [
    Option('hanafi', 'Hanafi', 'Usually paired with Maturidi aqeedah.'),
    Option('maliki', 'Maliki', 'Usually paired with Ash\'ari aqeedah.'),
    Option('shafii', 'Shafi\'i', 'Usually paired with Ash\'ari aqeedah.'),
    Option('hanbali', 'Hanbali', 'Usually paired with Athari aqeedah.'),
    Option('non-madhhab', 'No madhab (Salafi approach)', 'Usually paired with Athari aqeedah.'),
  ],
  'twelver': [
    Option('jafari', 'Ja\'fari', 'Tied to Twelver theology.'),
  ],
};

const aqeedahsByTradition = {
  'sunni': [
    Option('ashari', 'Ash\'ari', 'Most Maliki and Shafi\'i scholars historically.'),
    Option('maturidi', 'Maturidi', 'Most Hanafi scholars historically.'),
    Option('athari', 'Athari', 'Most Hanbali scholars historically.'),
  ],
  'twelver': [
    Option('twelver', 'Twelver (Imami) theology', 'Tied to Ja\'fari fiqh.'),
  ],
};

/// Pairs that are tied, not just usual: choosing one fixes the other.
const tiedPairs = {
  'jafari': 'twelver',
};

/// Why the usual pairings exist, shown on the choice screen.
const pairingNotes = {
  'hanafi': 'Historically mostly Maturidi; Athari and earlier Mu\'tazili Hanafis also existed. You can combine it with any Sunni aqeedah.',
  'maliki': 'Mostly Ash\'ari since the classical period. You can combine it with any Sunni aqeedah.',
  'shafii': 'Mostly Ash\'ari; Athari Shafi\'is also existed. You can combine it with any Sunni aqeedah.',
  'hanbali': 'Mostly Athari; some Hanbalis took Ash\'ari positions. You can combine it with any Sunni aqeedah.',
  'non-madhhab': 'The approach rejects binding adherence to one madhab and in practice goes with Athari creed.',
  'jafari': 'Legal authority runs through the twelve Imams, which is itself a point of creed, so Ja\'fari fiqh and Twelver theology come together.',
};

/// The learner's chosen tradition, madhab and aqeedah. Saved on the device.
class Track extends ChangeNotifier {
  String tradition = 'compare';
  String? madhab;
  String? aqeedah;

  static const _kTradition = 'track.tradition';
  static const _kMadhab = 'track.madhab';
  static const _kAqeedah = 'track.aqeedah';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    tradition = prefs.getString(_kTradition) ?? 'compare';
    madhab = prefs.getString(_kMadhab);
    aqeedah = prefs.getString(_kAqeedah);
    notifyListeners();
  }

  Future<void> set({required String tradition, String? madhab, String? aqeedah}) async {
    this.tradition = tradition;
    this.madhab = madhab;
    this.aqeedah = madhab != null && tiedPairs.containsKey(madhab) ? tiedPairs[madhab] : aqeedah;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTradition, tradition);
    await _setOrRemove(prefs, _kMadhab, this.madhab);
    await _setOrRemove(prefs, _kAqeedah, this.aqeedah);
    notifyListeners();
  }

  static Future<void> _setOrRemove(SharedPreferences p, String key, String? value) =>
      value == null ? p.remove(key) : p.setString(key, value);

  String get label {
    if (tradition == 'compare') return 'Comparing all groups';
    final parts = [
      _labelOf(traditions, tradition),
      if (madhab != null) _labelOf(madhabsByTradition[tradition] ?? const [], madhab!),
      if (aqeedah != null) _labelOf(aqeedahsByTradition[tradition] ?? const [], aqeedah!),
    ];
    return parts.join(' · ');
  }

  static String _labelOf(List<Option> options, String id) =>
      options.firstWhere((o) => o.id == id, orElse: () => Option(id, id, '')).label;

  /// How closely a group matches this track: higher is listed first.
  int matchScore(Group g) {
    var score = 0;
    if (g.tradition != null && g.tradition == tradition) score += 1;
    if (g.madhab != null && g.madhab == madhab) score += 2;
    if (g.aqeedah != null && g.aqeedah == aqeedah) score += 2;
    return score;
  }

  /// Whether a block limited by `showFor` is visible on this track.
  bool canSee(List<Group> showFor) {
    if (showFor.isEmpty || tradition == 'compare') return true;
    return showFor.any((g) =>
        (g.tradition == null || g.tradition == tradition || g.tradition == 'all') &&
        (g.madhab == null || g.madhab == madhab) &&
        (g.aqeedah == null || g.aqeedah == aqeedah));
  }
}

/// Makes the track and content available to every screen.
class TrackScope extends InheritedNotifier<Track> {
  const TrackScope({super.key, required Track track, required super.child})
      : super(notifier: track);

  static Track of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TrackScope>()!.notifier!;
}
