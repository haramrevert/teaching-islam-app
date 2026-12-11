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

String labelOf(List<Option> options, String id) => options
    .firstWhere((o) => o.id == id, orElse: () => Option(id, id, ''))
    .label;

// Option descriptions only say what the lessons quote from sources; each points to its lesson.
const familyOptions = [
  Option(
    'sunni',
    'Sunni Islam',
    'Ahl al-sunna wa-l-jama\'a: the tradition of the four Sunni madhabs. See "What makes someone Sunni".',
  ),
  Option(
    'shia',
    'Shia Islam',
    'Holds that leadership after Muhammad belonged to Ali and his line of imams. See "What makes someone Shia".',
  ),
  Option(
    'other',
    'Keep comparing',
    'Stay outside both for now. Every group is shown equally.',
  ),
];

const branchOptions = [
  Option(
    'twelver',
    'Twelver Shia',
    'Twelve infallible imams. Ja\'fari law and Twelver (Imami) theology.',
  ),
  Option(
    'zaydi',
    'Zaydi Shia',
    'Zaydi law; al-Shahrastani, a Sunni outsider, describes the Zaydis as Mu\'tazili in belief. See "Zaydi fiqh".',
  ),
  Option(
    'ismaili',
    'Ismaili Shia',
    'Ismaili law and doctrine, set down by al-Qadi al-Nu\'man for the Fatimids. See "Ismaili fiqh".',
  ),
];

const sunniAqeedahOptions = [
  Option(
    'ashari',
    'Ash\'ari',
    'Named after al-Ash\'ari (d. 324 AH). Al-Subki, himself an Ash\'ari, says scholars of all four schools follow it. See "Ash\'ari theology".',
  ),
  Option(
    'maturidi',
    'Maturidi',
    'Named after Abu Mansur al-Maturidi (d. 333 AH). See "Maturidi theology".',
  ),
  Option(
    'athari',
    'Athari',
    'Keeps to the reports and affirms God\'s attributes "without how"; linked to Ahmad ibn Hanbal. See "Athari theology".',
  ),
  Option(
    'mutazili',
    'Mu\'tazili',
    'A rationalist school with five principles. Sunni creeds do not count it as Sunni; al-Subki names a few Hanafis and Shafi\'is drawn to it. See "Mu\'tazili theology".',
  ),
];

const sunniMadhabOptions = [
  Option(
    'hanafi',
    'Hanafi',
    'Abu Hanifa\'s school, born in Iraq: analogy and juristic preference. In Ibn Khaldun\'s day, the school of Iraq and the east.',
  ),
  Option(
    'maliki',
    'Maliki',
    'Malik\'s school of Medina, which counts the practice of Medina as a source. In Ibn Khaldun\'s day, North Africa and al-Andalus.',
  ),
  Option(
    'shafii',
    'Shafi\'i',
    'Al-Shafi\'i combined the Medinan and Iraqi methods. In Ibn Khaldun\'s day its heartland was Egypt.',
  ),
  Option(
    'hanbali',
    'Hanbali',
    'Ahmad ibn Hanbal\'s school, which prefers reports to analogy wherever it can.',
  ),
  Option(
    'non-madhhab',
    'No madhab (Salafi approach)',
    'Rulings taken directly from the evidence, without binding loyalty to one school. See "Following no madhab: the debate".',
  ),
];

const _usualMadhabs = {
  'ashari': ['maliki', 'shafii', 'hanafi'],
  'maturidi': ['hanafi'],
  'athari': ['hanbali', 'non-madhhab'],
  'mutazili': ['hanafi', 'shafii'],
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
          ? 'Historically paired with ${_labels[a]} aqeedah. See "Which choices are tied together".'
          : 'Not historically paired with ${_labels[a]} aqeedah, but not ruled out: Sunni madhabs and aqeedah '
                'schools are not formally tied. See "Which choices are tied together".';
    },
  ),
  'rulingsView': ChoiceDef(
    key: 'rulingsView',
    title: 'How rulings are shown',
    intro: 'When a lesson compares rulings, do you want to see the other schools too?',
    options: (_) => const [
      Option(
        'mine',
        'Only my school',
        'Other schools are hidden behind a "show other views" button.',
      ),
      Option(
        'all',
        'My school first, then the others',
        'Every school is listed, yours at the top.',
      ),
    ],
    current: (t) => t.rulingsView,
    apply: (t, id) => t.rulingsView = id,
  ),
  'sufism': ChoiceDef(
    key: 'sufism',
    title: 'Sufism on your path',
    intro: 'Sunni scholars have both practised and criticised Sufism. Should your path include Sufi teachings and orders?',
    options: (_) => const [
      Option(
        'yes',
        'Include Sufism',
        'Lessons on Sufi practice and the orders are added to your path.',
      ),
      Option(
        'no',
        'Leave it out',
        'Sufism stays available in Explore, but not on your path.',
      ),
    ],
    current: (t) => t.sufism == null ? null : (t.sufism! ? 'yes' : 'no'),
    apply: (t, id) => t.sufism = id == 'yes',
  ),
};
