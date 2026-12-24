import '../../models/content.dart';
import '../../widgets/blocks.dart' show groupNames;

/// Something to recall from memory: the learner answers in their head, turns the card and
/// judges themselves. Made from the glossary and the lessons, word for word.
sealed class Flash {
  const Flash();

  /// Stays the same across updates of the app, so the card keeps its history.
  String get id;
}

/// A glossary word: its Arabic and its meaning.
class WordFlash extends Flash {
  const WordFlash(this.term);

  final Term term;

  @override
  String get id => 'w:${term.id}';
}

/// How one school or scholar answers a question from a lesson. Always asked as "what do
/// *they* say", never as what is right.
class ViewFlash extends Flash {
  ViewFlash({
    required this.lessonId,
    required this.question,
    required this.view,
  }) : who = heldByText([
         for (final g in view['heldBy'] as List)
           Group.fromJson(g as Map<String, dynamic>),
       ]);

  final String lessonId;
  final String question;

  /// The position as it stands in the lesson, with its evidence.
  final Map<String, dynamic> view;
  final String who;

  /// Made from the question and who answers it, not from their place in the lesson:
  /// adding a passage to a lesson must not give this card another card's history.
  @override
  String get id => 'v:$lessonId:${_mark('$question|$who').toRadixString(36)}';

  /// A number that is the same on every phone, unlike `hashCode`.
  static int _mark(String text) =>
      text.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x3fffffff);
}

/// Who holds a position, for example "Sunni · Hanafi".
String heldByText(List<Group> groups) => [
  for (final g in groups)
    [
      g.tradition,
      g.madhab,
      g.aqeedah,
      g.label,
    ].whereType<String>().map((v) => groupNames[v] ?? v).join(' · '),
].join(', ');

/// Every flash card a lesson brings: its words, then each view on its disputed questions.
List<Flash> flashesOf(Lesson lesson, Map<String, Term> terms) => [
  for (final id in lesson.terms)
    if (terms[id] case final term?) WordFlash(term),
  for (final b in lesson.blocks)
    if (b['type'] == 'positions' && (b['positions'] as List).length > 1)
      for (final p in b['positions'] as List)
        ViewFlash(
          lessonId: lesson.id,
          question: b['question'] as String,
          view: p as Map<String, dynamic>,
        ),
];
