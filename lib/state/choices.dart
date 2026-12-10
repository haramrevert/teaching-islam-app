import 'track.dart';

class Option {
  const Option(this.id, this.label, this.description);
  final String id;
  final String label;
  final String description;
}

/// One decision on the roadmap: what is asked, the options, and how an answer is stored.
class ChoiceDef {
  const ChoiceDef({
    required this.key,
    required this.title,
    required this.intro,
    required this.options,
    required this.current,
    required this.apply,
    this.note,
  });

  final String key;
  final String title;
  final String intro;
  final List<Option> Function(Track t) options;
  final String? Function(Track t) current;
  final void Function(Track t, String id) apply;

  /// Extra explanation for a selected option, such as how it pairs with other choices.
  final String? Function(Track t, String id)? note;

  bool isMade(Track t) => current(t) != null;

  String? currentLabel(Track t) {
    final id = current(t);
    if (id == null) return null;
    return labelOf(options(t), id);
  }
}

String labelOf(List<Option> options, String id) =>
    options.firstWhere((o) => o.id == id, orElse: () => Option(id, id, '')).label;

const familyOptions = [
  Option('sunni', 'Sunni Islam', 'The majority tradition, about 85 to 90 percent of Muslims.'),
  Option('shia', 'Shia Islam', 'The second largest tradition, centred on the imamate of Ali and his descendants.'),
  Option('other', 'Keep comparing', 'Stay outside both for now. Every group is shown equally.'),
];

const branchOptions = [
  Option('twelver', 'Twelver Shia', 'The largest Shia branch. Ja\'fari law and Twelver (Imami) theology.'),
  Option('zaydi', 'Zaydi Shia', 'Mainly in Yemen. Zaydi law and a theology close to the Mu\'tazila.'),
  Option('ismaili', 'Ismaili Shia', 'Followers of a line of living imams. Ismaili law and doctrine.'),
];

const sunniAqeedahOptions = [
  Option('ashari', 'Ash\'ari', 'Most Maliki and Shafi\'i scholars historically, and many Hanafis.'),
  Option('maturidi', 'Maturidi', 'Most Hanafi scholars historically, especially in Central Asia, Turkey and South Asia.'),
  Option('athari', 'Athari', 'Most Hanbali scholars historically, and today\'s Salafi movement.'),
  Option('mutazili', 'Mu\'tazili',
      'A rationalist school. Most Sunni scholars do not count it as Sunni, but it was held by many early Hanafis and shaped Zaydi and Twelver theology.'),
];

const sunniMadhabOptions = [
  Option('hanafi', 'Hanafi', 'The largest madhab: Turkey, the Balkans, Central and South Asia.'),
  Option('maliki', 'Maliki', 'North and West Africa.'),
  Option('shafii', 'Shafi\'i', 'East Africa, Yemen, Southeast Asia, parts of Egypt and the Levant.'),
  Option('hanbali', 'Hanbali', 'Saudi Arabia and Qatar.'),
  Option('non-madhhab', 'No madhab (Salafi approach)', 'Rulings taken directly from the evidence, without binding loyalty to one school.'),
];

const _usualMadhabs = {
  'ashari': ['maliki', 'shafii', 'hanafi'],
  'maturidi': ['hanafi'],
  'athari': ['hanbali', 'non-madhhab'],
  'mutazili': ['hanafi'],
};

const _labels = {
  'ashari': 'Ash\'ari',
  'maturidi': 'Maturidi',
  'athari': 'Athari',
  'mutazili': 'Mu\'tazili',
};

final choices = <String, ChoiceDef>{
  'family': ChoiceDef(
    key: 'family',
    title: 'Sunni or Shia',
    intro: 'Choose which tradition your path follows. You can still open every lesson about the others, and change this later.',
    options: (_) => familyOptions,
    current: (t) => t.family,
    apply: (t, id) => t.setFamily(id),
  ),
  'branch': ChoiceDef(
    key: 'branch',
    title: 'Shia branch',
    intro: 'Each branch has its own school of law and theology, so this choice settles both.',
    options: (_) => branchOptions,
    current: (t) => branchSchools.containsKey(t.tradition) ? t.tradition : null,
    apply: (t, id) => t.setBranch(id),
  ),
  'aqeedah': ChoiceDef(
    key: 'aqeedah',
    title: 'School of theology (aqeedah)',
    intro: 'Choose the aqeedah school your path follows. Your choice is not tied to a madhab, but some pairings are far more common than others.',
    options: (_) => sunniAqeedahOptions,
    current: (t) => t.family == 'sunni' ? t.aqeedah : null,
    apply: (t, id) => t.aqeedah = id,
  ),
  'madhab': ChoiceDef(
    key: 'madhab',
    title: 'School of law (madhab)',
    intro: 'Choose the madhab your path follows. Rulings will be shown for it first, or only for it if you prefer.',
    options: (_) => sunniMadhabOptions,
    current: (t) => t.family == 'sunni' ? t.madhab : null,
    apply: (t, id) => t.madhab = id,
    note: (t, id) {
      final a = t.aqeedah;
      if (a == null) return null;
      final usual = _usualMadhabs[a] ?? const [];
      return usual.contains(id)
          ? 'A common pairing with ${_labels[a]} aqeedah.'
          : 'Less common with ${_labels[a]} aqeedah, but not ruled out: Sunni madhabs and aqeedah schools are not formally tied.';
    },
  ),
  'rulingsView': ChoiceDef(
    key: 'rulingsView',
    title: 'How rulings are shown',
    intro: 'When a lesson compares rulings, do you want to see the other schools too?',
    options: (_) => const [
      Option('mine', 'Only my school', 'Other schools are hidden behind a "show other views" button.'),
      Option('all', 'My school first, then the others', 'Every school is listed, yours at the top.'),
    ],
    current: (t) => t.rulingsView,
    apply: (t, id) => t.rulingsView = id,
  ),
  'sufism': ChoiceDef(
    key: 'sufism',
    title: 'Sufism on your path',
    intro: 'Sunni scholars have both practised and criticised Sufism. Should your path include Sufi teachings and orders?',
    options: (_) => const [
      Option('yes', 'Include Sufism', 'Lessons on Sufi practice and the orders are added to your path.'),
      Option('no', 'Leave it out', 'Sufism stays available in Explore, but not on your path.'),
    ],
    current: (t) => t.sufism == null ? null : (t.sufism! ? 'yes' : 'no'),
    apply: (t, id) => t.sufism = id == 'yes',
  ),
};
