/// Comparing what a learner typed with the answer.
library;

final _marks = RegExp('[\u064b-\u0652\u0670]');
final _cluster = RegExp('[\u064b-\u0652\u0670]{2,}');
final _spaces = RegExp(r'\s+');

/// The same letters under another code, as some phone keyboards (Persian, Urdu, or the
/// lām-alif key) send them.
const _sameLetter = {
  '\u06cc': 'ي',
  '\u06a9': 'ك',
  '\u06c1': 'ه',
  '\ufefb': 'لا',
  '\ufef7': 'لأ',
  '\ufef9': 'لإ',
  '\ufef5': 'لآ',
  '\u0640': '', // a stretched line between letters
};

/// [text] in one spelling. Vowel signs are dropped unless [vowels] is true; then the signs
/// on one letter are put in a fixed order, because either order looks the same.
String typedForm(String text, {bool vowels = false}) {
  var out = text;
  _sameLetter.forEach((from, to) => out = out.replaceAll(from, to));
  out = out.replaceAll(_spaces, ' ').trim();
  return vowels
      ? out.replaceAllMapped(_cluster, (m) => (m[0]!.split('')..sort()).join())
      : out.replaceAll(_marks, '');
}

/// Whether [typed] is the [answer]. Vowel signs count only if [vowels] is true.
bool typedRight(String typed, String answer, {bool vowels = false}) =>
    typedForm(typed, vowels: vowels) == typedForm(answer, vowels: vowels);
