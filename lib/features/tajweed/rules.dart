import 'package:material_ui/material_ui.dart';

/// Rules that belong together. Each group has its own colour and its own line, so colour
/// is never the only sign.
enum RuleGroup {
  nun(
    'The letter n without a vowel',
    'n and the endings -un, -an, -in: five rules, depending on the next letter',
    Color(0xFF1D4ED8),
    TextDecorationStyle.solid,
    'quranic-sciences.tajweed.2',
    short: 'n',
  ),
  mim(
    'The letter m without a vowel',
    'Three rules, depending on the next letter',
    Color(0xFF7E22CE),
    TextDecorationStyle.dashed,
    'quranic-sciences.tajweed.3',
    short: 'm',
  ),
  ghunna(
    'Doubled n and m',
    'A sound held in the nose',
    Color(0xFFBE185D),
    TextDecorationStyle.double,
    'quranic-sciences.tajweed.3',
    short: 'Doubled n, m',
  ),
  qalqala(
    'The bounce',
    'Five letters that end with a small echo',
    Color(0xFFC2410C),
    TextDecorationStyle.dotted,
    'quranic-sciences.tajweed.4',
    short: 'Bounce',
  ),
  weight(
    'Heavy and light',
    'The letter r, and the l in the name of God',
    Color(0xFF854D0E),
    TextDecorationStyle.solid,
    'quranic-sciences.tajweed.4',
    short: 'Heavy, light',
    thick: true,
  ),
  long(
    'Long vowels',
    'Which long vowels are held longer, and why',
    Color(0xFF047857),
    TextDecorationStyle.wavy,
    'quranic-sciences.tajweed.5',
    short: 'Long vowels',
  ),
  letters(
    'Letters that run together',
    'Other letters that merge into the next one',
    Color(0xFF0E7490),
    TextDecorationStyle.dashed,
    'quranic-sciences.tajweed.3',
    short: 'Merging',
    thick: true,
  );

  const RuleGroup(
    this.title,
    this.summary,
    this.color,
    this.line,
    this.lesson, {
    required this.short,
    this.thick = false,
  });

  final String title;
  final String summary;
  final Color color;
  final TextDecorationStyle line;

  /// The lesson that quotes the books on these rules.
  final String lesson;

  /// A name for the small buttons that switch a group on and off.
  final String short;

  /// Two groups share a line with another one and draw it thicker.
  final bool thick;

  List<TajweedRule> get rules => [
    for (final r in TajweedRule.values)
      if (r.group == this) r,
  ];
}

/// The rules of recitation the trainer marks. [code] is the letter used in
/// assets/quran/tajweed.txt, which tool/build_tajweed.py writes.
enum TajweedRule {
  izhar(
    'z',
    RuleGroup.nun,
    'Izhar',
    'إِظْهَار',
    'iẓhār',
    'making clear',
    'Say the n clearly, without holding it',
    'The next letter is one of the six throat letters below. Inside a single word, n '
        'also stays clear before w and y.',
    letters: 'ء ه ع ح غ خ',
  ),
  idghamGhunna(
    'g',
    RuleGroup.nun,
    'Idgham with ghunna',
    'إِدْغَام بِغُنَّة',
    'idghām bi-ghunna',
    'merging, with the nasal sound',
    'Merge the n into the next letter and hold the sound in the nose',
    'The next word begins with one of these four letters.',
    letters: 'ي ن م و',
  ),
  idgham(
    'd',
    RuleGroup.nun,
    'Idgham without ghunna',
    'إِدْغَام بِغَيْرِ غُنَّة',
    'idghām bi-ghayr ghunna',
    'merging, without the nasal sound',
    'Drop the n and double the next letter, with nothing in the nose',
    'The next word begins with one of these two letters.',
    letters: 'ل ر',
  ),
  iqlab(
    'b',
    RuleGroup.nun,
    'Iqlab',
    'إِقْلَاب',
    'iqlāb',
    'turning',
    'Say m instead of n, and hold it in the nose',
    'The next letter is b. Printed copies often show a small mim here.',
    letters: 'ب',
  ),
  ikhfa(
    'k',
    RuleGroup.nun,
    'Ikhfa',
    'إِخْفَاء',
    'ikhfāʾ',
    'hiding',
    'Hide the n: neither clear nor merged, held in the nose',
    'The next letter is one of the fifteen that are left.',
    letters: 'ت ث ج د ذ ز س ش ص ض ط ظ ف ق ك',
  ),
  mimIkhfa(
    'K',
    RuleGroup.mim,
    'Ikhfa of m',
    'إِخْفَاء شَفَوِيّ',
    'ikhfāʾ shafawī',
    'hiding on the lips',
    'Hide the m lightly and hold it in the nose',
    'The next letter is b.',
    letters: 'ب',
  ),
  mimIdgham(
    'G',
    RuleGroup.mim,
    'Idgham of m',
    'إِدْغَام شَفَوِيّ',
    'idghām shafawī',
    'merging on the lips',
    'Merge the two m sounds and hold them in the nose',
    'The next letter is another m.',
    letters: 'م',
  ),
  mimIzhar(
    'Z',
    RuleGroup.mim,
    'Izhar of m',
    'إِظْهَار شَفَوِيّ',
    'iẓhār shafawī',
    'making clear on the lips',
    'Say the m clearly, without holding it',
    'The next letter is anything other than b or m.',
  ),
  ghunna(
    'n',
    RuleGroup.ghunna,
    'Ghunna',
    'غُنَّة',
    'ghunna',
    'nasal sound',
    'Hold the doubled letter in the nose',
    'The letter is a doubled n or a doubled m.',
    letters: 'نّ مّ',
  ),
  qalqala(
    'q',
    RuleGroup.qalqala,
    'Qalqala',
    'قَلْقَلَة',
    'qalqala',
    'shaking',
    'End the letter with a small bounce, but no vowel',
    'The letter is one of these five and has no vowel. When the reader stops on it, '
        'its written vowel is dropped, and the bounce is plainer.',
    letters: 'ق ط ب ج د',
  ),
  raHeavy(
    'R',
    RuleGroup.weight,
    'Heavy r',
    'رَاء مُفَخَّمَة',
    'rāʾ mufakhkhama',
    'full r',
    'Say the r with a full mouth',
    'The r has the vowel a or u, or has no vowel and comes after a or u.',
    note:
        'Two cases stay heavy after i: when one of the seven heavy letters follows in the '
        'same word (qirtas, mirsad), and when the i is only a passing one that joins two '
        'words (am irtabu) or begins a word after a joining hamza (irjiʿu). At a stop the last vowel is dropped, so look back to the vowel '
        'before it, past a silent letter if there is one (al-qadr). In firq (26:63) '
        'both ways are passed down, so it is not marked.',
  ),
  raLight(
    'r',
    RuleGroup.weight,
    'Light r',
    'رَاء مُرَقَّقَة',
    'rāʾ muraqqaqa',
    'thin r',
    'Say the r thinly',
    'The r has the vowel i, or has no vowel and comes after the word\'s own i, with no '
        'heavy letter after it in the word. When the reader stops on an r, it is also '
        'light after ī and ay.',
    note:
        'At a stop it is light after i even with a silent letter between (hijr, adh-dhikr). '
        'In 11:41 Hafs bends an a towards i, so the r there is light. '
        'Stopping on wa-nudhur (sura 54) and yasr (89:4) is open to both, so those are '
        'not marked.',
  ),
  lamHeavy(
    'L',
    RuleGroup.weight,
    'Heavy l in Allah',
    'لَام مُفَخَّمَة',
    'lām mufakhkhama',
    'full l',
    'Say the l of the name with a full mouth',
    'The sound just before the name is a or u, or the reader begins with it.',
  ),
  lamLight(
    'j',
    RuleGroup.weight,
    'Light l in Allah',
    'لَام مُرَقَّقَة',
    'lām muraqqaqa',
    'thin l',
    'Say the l of the name thinly',
    'The sound just before the name is i.',
  ),
  maddMuttasil(
    'c',
    RuleGroup.long,
    'Joined madd',
    'مَدّ مُتَّصِل',
    'madd muttaṣil',
    'joined lengthening',
    'Hold the vowel for 4 or 5 counts: every reader lengthens it here',
    'A hamza follows the long vowel in the same word.',
  ),
  maddMunfasil(
    's',
    RuleGroup.long,
    'Separate madd',
    'مَدّ مُنْفَصِل',
    'madd munfaṣil',
    'separate lengthening',
    'Hold the vowel for 4 or 5 counts, though some readers keep it at 2',
    'The word ends in a long vowel and the next word begins with a hamza. The '
        'calling word yā counts as a word of its own, and so does the hā of hāʾulāʾ '
        'and hāʾantum.',
    note:
        'Readers differ here, and that is what sets it apart. Warsh and Hamza hold it '
        'longest, and Ibn Kathir keeps it short. The 4 or 5 counts are for Hafs in the '
        'line of al-Shatibi. Some other lines from Hafs keep it at 2.',
  ),
  maddLazim(
    'l',
    RuleGroup.long,
    'Necessary madd',
    'مَدّ لَازِم',
    'madd lāzim',
    'necessary lengthening',
    'Hold the vowel at its longest, 6 counts',
    'The long vowel is followed by a letter that never has a vowel here, often a '
        'doubled letter. It also occurs in the names of the letters that open some suras.',
    note:
        'For the letter ʿayn in 19:1 and 42:2 shorter lengths are passed down too. '
        'Other rules inside the opening letters are not marked.',
  ),
  maddArid(
    'a',
    RuleGroup.long,
    'Madd before a stop',
    'مَدّ عَارِض لِلسُّكُون',
    'madd ʿāriḍ li-s-sukūn',
    'lengthening for a passing stop',
    'You may hold the vowel for 2, 4 or 6 counts, because you stop on the next letter',
    'The reader stops on the letter after the long vowel, so that letter loses its '
        'vowel. Reading on, the vowel has its usual length.',
  ),
  maddLin(
    'i',
    RuleGroup.long,
    'Soft madd',
    'مَدّ لِين',
    'madd līn',
    'soft lengthening',
    'You may stretch the aw or ay, because you stop on the next letter',
    'The reader stops on the letter after aw or ay.',
  ),
  idghamLetters(
    'D',
    RuleGroup.letters,
    'Idgham of like letters',
    'إِدْغَام المِثْلَيْن وَالمُتَقَارِبَيْن',
    'idghām al-mithlayn wa-l-mutaqāribayn',
    'merging of the same or close letters',
    'Merge the letter into the next one',
    'A letter without a vowel meets the same letter, or one formed in the same place or '
        'close to it.',
    note:
        'In basatta (5:28), ahattu (27:22) and farrattu (39:56) the heavy t merges only '
        'partly and stays heavy. In 77:20 the q may merge fully or keep some of its '
        'heaviness. A long vowel never merges.',
  );

  const TajweedRule(
    this.code,
    this.group,
    this.title,
    this.arabic,
    this.transliteration,
    this.meaning,
    this.action,
    this.when, {
    this.letters,
    this.note,
  });

  final String code;
  final RuleGroup group;

  /// The name used in English sentences.
  final String title;
  final String arabic;
  final String transliteration;
  final String meaning;

  /// What the reciter does, in one line.
  final String action;

  /// Where the rule applies.
  final String when;

  /// The Arabic letters [when] speaks of, shown on a line of their own.
  final String? letters;

  /// Exceptions and disagreements, shown on the page of the rule.
  final String? note;

  static final Map<String, TajweedRule> byCode = {
    for (final r in values) r.code: r,
  };
}
