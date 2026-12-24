import 'memorize_store.dart';
import 'mushaf.dart';

/// Some words of a verse: the whole verse, or one part of a long one.
class Passage {
  const Passage(this.verse, this.from, this.to);

  Passage.whole(this.verse) : from = 0, to = verse.words.length;

  final Verse verse;

  /// First word, and the word after the last one.
  final int from;
  final int to;

  bool get isWhole => from == 0 && to == verse.words.length;
}

enum StepKind {
  /// Everything is shown; read it aloud a few times.
  read,

  /// Some words are hidden; say them from memory.
  someHidden,

  /// Only the first word is shown.
  mostHidden,

  /// Nothing is shown: say it, then look.
  recall,

  /// Nothing is shown: say all verses of the portion so far, joined together.
  join,
}

/// One step of learning a new portion.
class LearnStep {
  const LearnStep(this.kind, this.passages);

  final StepKind kind;
  final List<Passage> passages;

  bool get fromMemory => kind == StepKind.recall || kind == StepKind.join;
}

/// A word that ends in a sign for a pause. The sign that advises against one (a small
/// lam-alif) is left out.
final _stop = RegExp('[\u06d6\u06d7\u06d8\u06da\u06db]\$');

/// The longest stretch that is learned at once.
const longestPart = 9;

/// Cuts a long verse into parts of at most about [longestPart] words, at its pause signs
/// where there are some.
List<Passage> partsOf(Verse verse) {
  final words = verse.words;
  if (words.length <= longestPart + 3) return [Passage.whole(verse)];
  final parts = <Passage>[];
  var from = 0;
  while (words.length - from > longestPart + 3) {
    var to = from + longestPart;
    // The last pause sign that leaves a part of at least three words.
    for (var i = from + longestPart + 2; i >= from + 3; i--) {
      if (words.length - i >= 3 && _stop.hasMatch(words[i - 1])) {
        to = i;
        break;
      }
    }
    parts.add(Passage(verse, from, to));
    from = to;
  }
  parts.add(Passage(verse, from, words.length));
  return parts;
}

/// The next new verses: at most [MemorizeStore.newPerDay], fewer when they are long. They
/// follow each other, starting at the first verse of the sura that is not known yet.
List<Verse> nextPortion(MemorizeStore store, Mushaf mushaf) {
  final sura = store.nextSura();
  if (sura == null) return const [];
  final portion = <Verse>[];
  var words = 0;
  for (final v in mushaf.sura(sura)) {
    if (store.knows(v.ref)) {
      if (portion.isEmpty) continue;
      break;
    }
    words += v.words.length;
    if (portion.isNotEmpty && words > store.newPerDay * 12) break;
    portion.add(v);
    if (portion.length == store.newPerDay) break;
  }
  return portion;
}

/// The steps for a new portion: each verse is read, then said with fewer and fewer words
/// shown, then from memory, then joined to the verses before it.
List<LearnStep> stepsFor(List<Verse> portion) {
  final steps = <LearnStep>[];
  for (final (i, verse) in portion.indexed) {
    final parts = partsOf(verse);
    for (final part in parts) {
      steps.add(LearnStep(StepKind.read, [part]));
      if (part.to - part.from > 2) {
        steps.add(LearnStep(StepKind.someHidden, [part]));
      }
      if (part.to - part.from > 1) {
        steps.add(LearnStep(StepKind.mostHidden, [part]));
      }
      steps.add(LearnStep(StepKind.recall, [part]));
    }
    if (parts.length > 1) {
      steps.add(LearnStep(StepKind.join, [Passage.whole(verse)]));
    }
    if (i > 0) {
      steps.add(
        LearnStep(StepKind.join, [
          for (final v in portion.take(i + 1)) Passage.whole(v),
        ]),
      );
    }
  }
  return steps;
}

/// The words of a passage that stay visible at a step.
bool isShown(StepKind kind, int index) => switch (kind) {
  StepKind.read => true,
  StepKind.someHidden => index % 3 != 2,
  StepKind.mostHidden => index == 0,
  StepKind.recall || StepKind.join => false,
};

/// Splits due verses into stretches to recite in one go: verses that follow each other
/// in one sura, at most [atMost] together.
List<List<Verse>> stretchesOf(
  List<String> refs,
  Mushaf mushaf, {
  int atMost = 5,
}) {
  final out = <List<Verse>>[];
  var words = 0;
  for (final ref in refs) {
    final v = mushaf.verse(ref);
    final last = out.isEmpty ? null : out.last.last;
    final follows =
        last != null && last.sura == v.sura && last.number + 1 == v.number;
    if (follows && out.last.length < atMost && words + v.words.length <= 60) {
      out.last.add(v);
      words += v.words.length;
    } else {
      out.add([v]);
      words = v.words.length;
    }
  }
  return out;
}
