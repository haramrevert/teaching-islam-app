import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart'
    show AssetBundle, AssetManifest, rootBundle;

import '../../data/content_repository.dart';
import '../../models/content.dart';
import '../skills/skill_store.dart';

/// The section whose questions count toward the language skills.
const arabicSection = 'arabic';

/// Where in a lesson a question's answer is quoted: a block, and for a positions
/// block the position, then the index of the source or evidence item.
class QuestionRef {
  const QuestionRef({required this.block, this.position, this.source});

  factory QuestionRef.fromJson(Map<String, dynamic> json) => QuestionRef(
    block: json['block'] as int,
    position: json['position'] as int?,
    source: json['source'] as int?,
  );

  final int block;
  final int? position;
  final int? source;

  /// The citation this points at, or null if the lesson has changed and it no longer exists.
  Map<String, dynamic>? citationIn(Lesson lesson) {
    if (block < 0 || block >= lesson.blocks.length) return null;
    final b = lesson.blocks[block];
    List? list;
    if (position != null) {
      final positions = (b['positions'] as List?) ?? const [];
      if (position! >= positions.length) return null;
      list =
          (positions[position!] as Map<String, dynamic>)['evidence'] as List?;
    } else {
      list = b['sources'] as List?;
    }
    final i = source ?? 0;
    if (list == null || i >= list.length) return null;
    return list[i] as Map<String, dynamic>;
  }
}

/// How a question is answered.
enum QuestionKind {
  /// Pick one or more options.
  choose,

  /// Tap tiles in the right order to form a word or a sentence.
  build,

  /// Pair each Arabic item with its meaning or sound.
  match,

  /// Type a letter, a word or a sentence in Arabic.
  type,

  /// Read [Question.arabic] aloud, compare with [Question.reveal] and rate yourself.
  say,
}

/// A question about one lesson. Questions ask what a school, book or scholar holds,
/// never which view is correct. The Arabic lessons also use the kinds `build`, `match`,
/// `type` and `say`, which have no [options].
class Question {
  Question({
    required this.id,
    required this.lessonId,
    required this.prompt,
    required this.options,
    required this.answers,
    this.multiple = false,
    this.explain,
    this.ref,
    this.phrase,
    this.kind = QuestionKind.choose,
    this.arabic,
    this.arabicOptions = false,
    this.tiles = const [],
    this.target,
    this.joiner = '',
    this.pairs = const [],
    this.reveal,
    this.vowels = false,
    this.keys,
    this.personId,
  });

  /// The files list the right answer first more often than not, so the options are
  /// put in another order here: always the same one for the same question.
  ///
  /// [keyboard] holds the letters the lesson's typing questions offer, or null for all.
  factory Question.fromJson(
    String lessonId,
    Map<String, dynamic> json, {
    String? keyboard,
    String idPrefix = 'q',
  }) {
    final id = '$idPrefix:$lessonId:${json['id']}';
    final kind = QuestionKind.values.byName(
      json['kind'] as String? ?? QuestionKind.choose.name,
    );
    final reveal = json['reveal'] as Map<String, dynamic>?;
    final ref = json['ref'] == null
        ? null
        : QuestionRef.fromJson(json['ref'] as Map<String, dynamic>);
    if (kind == QuestionKind.build) {
      final parts = (json['tiles'] as List).cast<String>();
      final extra = ((json['extra'] as List?) ?? const []).cast<String>();
      return Question(
        id: id,
        lessonId: lessonId,
        prompt: json['prompt'] as String,
        options: const [],
        answers: const {},
        explain: json['explain'] as String?,
        ref: ref,
        kind: kind,
        tiles: _shuffled([...parts, ...extra], parts, id),
        target: parts.join(json['joiner'] as String? ?? ''),
        joiner: json['joiner'] as String? ?? '',
        reveal: reveal,
      );
    }
    if (kind == QuestionKind.type) {
      return Question(
        id: id,
        lessonId: lessonId,
        prompt: json['prompt'] as String,
        options: const [],
        answers: const {},
        explain: json['explain'] as String?,
        ref: ref,
        kind: kind,
        arabic: json['arabic'] as String?,
        target: json['answer'] as String,
        vowels: json['vowels'] as bool? ?? false,
        keys: keyboard,
        reveal: reveal,
      );
    }
    if (kind == QuestionKind.say) {
      return Question(
        id: id,
        lessonId: lessonId,
        prompt: json['prompt'] as String,
        options: const [],
        answers: const {},
        explain: json['explain'] as String?,
        ref: ref,
        kind: kind,
        arabic: reveal!['arabic'] as String,
        reveal: reveal,
      );
    }
    if (kind == QuestionKind.match) {
      return Question(
        id: id,
        lessonId: lessonId,
        prompt: json['prompt'] as String,
        options: const [],
        answers: const {},
        explain: json['explain'] as String?,
        ref: ref,
        kind: kind,
        pairs: [
          for (final p in (json['pairs'] as List).cast<List<dynamic>>())
            (p[0] as String, p[1] as String),
        ],
      );
    }
    final options = (json['options'] as List).cast<String>();
    final answers = (json['answers'] as List).cast<int>();
    final order = [for (var i = 0; i < options.length; i++) i]
      ..shuffle(Random(_seed(id)));
    return Question(
      id: id,
      lessonId: lessonId,
      prompt: json['prompt'] as String,
      options: [for (final i in order) options[i]],
      answers: {for (final a in answers) order.indexOf(a)},
      multiple: json['multiple'] as bool? ?? false,
      explain: json['explain'] as String?,
      ref: ref,
      arabic: json['arabic'] as String?,
      arabicOptions: json['arabicOptions'] as bool? ?? false,
      reveal: reveal,
    );
  }

  /// The tiles in an order that stays the same for the same question and does not
  /// already spell the answer.
  static List<String> _shuffled(
    List<String> tiles,
    List<String> answer,
    String id,
  ) {
    final random = Random(_seed(id));
    final out = [...tiles];
    for (var i = 0; i < 20; i++) {
      out.shuffle(random);
      if (out.take(answer.length).join() != answer.join()) break;
    }
    return out;
  }

  /// A number made from the id. Unlike `hashCode` it is the same on every platform.
  static int _seed(String id) =>
      id.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x3fffffff);

  /// Unique across the app, e.g. `q:fiqh.purity.1:laughter`, `p:fiqh.purity.1:1` or
  /// `w:foundations.schools-intro.1:malik` ("Who is this?").
  final String id;
  final String lessonId;
  final String prompt;
  final List<String> options;
  final Set<int> answers;

  /// Whether more than one option is right ("pick all that apply").
  final bool multiple;
  final String? explain;
  final QuestionRef? ref;

  /// For questions about an Arabic phrase: the phrase, shown in its three lines.
  final Map<String, dynamic>? phrase;

  final QuestionKind kind;

  /// An Arabic word or sentence the question is about, shown large above the answers.
  final String? arabic;

  /// Whether the options are in Arabic script.
  final bool arabicOptions;

  /// For `build`: the tiles to tap, the text they must form, and what goes between them.
  /// For `type`: [target] is the text to type.
  final List<String> tiles;
  final String? target;
  final String joiner;

  /// For `match`: each Arabic item with what it goes with.
  final List<(String, String)> pairs;

  /// Arabic, transliteration and English shown once the question is answered.
  final Map<String, dynamic>? reveal;

  /// For `type`: whether the vowel signs must be typed too.
  final bool vowels;

  /// For `type`: the letters the app's keyboard shows, or null for all of them.
  final String? keys;

  /// Whether this is an exercise from "Work with sources". It is about books and reports,
  /// even when it was made from a lesson of the Arabic section.
  bool get aboutSources => id.startsWith('s:');

  /// The language skill this question trains, if it belongs to an Arabic lesson.
  Skill get skill => switch (kind) {
    QuestionKind.choose || QuestionKind.match => Skill.reading,
    QuestionKind.build || QuestionKind.type => Skill.writing,
    QuestionKind.say => Skill.speaking,
  };

  /// Whether the learner may put this question off: it asks for something that not
  /// everyone can do at every moment.
  bool get canWait => kind == QuestionKind.type || kind == QuestionKind.say;

  /// The seed for anything about this question that is put in a random but fixed order.
  int get seed => _seed(id);

  /// For "Who is this?": the person asked for.
  final String? personId;

  bool isRight(Set<int> picked) =>
      picked.length == answers.length && picked.every(answers.contains);
}

/// Questions for each lesson: the hand-written ones in `assets/content/checks/`, and one
/// generated for each Arabic phrase in the lesson ("what does this mean?").
class QuestionBank {
  QuestionBank(this.content, {AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  final ContentRepository content;
  final AssetBundle _bundle;
  final Map<String, List<Question>> _written = {};
  final Map<String, Question> _byId = {};

  /// The translations of the Arabic phrases in each lesson, used as wrong options.
  late final Map<String, List<String>> _translations = {
    for (final s in content.sections)
      for (final m in s.modules)
        for (final id in m.lessonIds)
          id: [
            for (final b in content.lessonNow(id).blocks)
              if (b['type'] == 'arabic')
                (b['phrase'] as Map<String, dynamic>)['translation'] as String,
          ],
  };

  Future<void> load() async {
    final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
    const dir = 'assets/content/checks/';
    final files = manifest.listAssets().where(
      (a) => a.startsWith(dir) && a.endsWith('.json'),
    );
    await Future.wait([...files.map(_loadWritten), _loadChains()]);
  }

  /// Exercises in judging a chain, for "Work with sources". They are not part of a
  /// lesson's own questions.
  final List<Question> chains = [];

  Future<void> _loadChains() async {
    final json = jsonDecode(
      await _bundle.loadString('assets/content/chains.json'),
    ) as Map<String, dynamic>;
    chains
      ..clear()
      ..addAll([
        for (final q
            in (json['questions'] as List).cast<Map<String, dynamic>>())
          Question.fromJson(q['lesson'] as String, q, idPrefix: 's:chain'),
      ]);
  }

  Future<void> _loadWritten(String path) async {
    final json =
        jsonDecode(await _bundle.loadString(path)) as Map<String, dynamic>;
    final lessonId = json['lesson'] as String;
    _written[lessonId] = [
      for (final q in (json['questions'] as List).cast<Map<String, dynamic>>())
        Question.fromJson(lessonId, q, keyboard: json['keyboard'] as String?),
    ];
  }

  /// All questions for a lesson: hand-written first, then the phrase questions.
  List<Question> forLesson(String lessonId) {
    final lesson = content.lessonNow(lessonId);
    if (lesson.isPlaceholder) return const [];
    final list = [...?_written[lessonId], ..._phraseQuestions(lesson)];
    for (final q in list) {
      _byId[q.id] = q;
    }
    return list;
  }

  /// Questions for a lesson, or none if the lesson is not part of the app's content.
  List<Question> questionsIfAny(String lessonId) {
    try {
      return forLesson(lessonId);
    } catch (_) {
      return const [];
    }
  }

  /// A question by its id, or null if its lesson or the question no longer exists.
  Question? byId(String id) {
    final cached = _byId[id];
    if (cached != null) return cached;
    final parts = id.split(':');
    if (parts.length < 3) return null;
    parts[0] == 'w' ? peopleOf(parts[1]) : questionsIfAny(parts[1]);
    return _byId[id];
  }

  /// "Who is this?" for each person [lessonId] introduces. Only for the review on later
  /// days: right after the lesson the answer would still be on the screen.
  List<Question> peopleOf(String lessonId) {
    final people = content.people;
    final out = <Question>[];
    for (final person in people.toKnowIn(lessonId)) {
      final id = 'w:$lessonId:${person.id}';
      final group = people.circles
          .where((c) => c.people.contains(person.id))
          .expand((c) => c.people)
          .where((other) => other != person.id)
          .toSet()
          .toList();
      final random = Random(Question._seed(id));
      final options = [person.id, ...(group..shuffle(random)).take(3)]
        ..shuffle(random);
      if (options.length < 3) continue;
      final dates = person.dates;
      out.add(
        _byId[id] = Question(
          id: id,
          lessonId: lessonId,
          prompt:
              'Who is this?\n${person.role}.${dates == null ? '' : ' $dates.'}',
          options: [for (final o in options) people.byId[o]!.name],
          answers: {options.indexOf(person.id)},
          explain: person.why,
          personId: person.id,
        ),
      );
    }
    return out;
  }

  List<Question> _phraseQuestions(Lesson lesson) {
    final out = <Question>[];
    for (final (i, b) in lesson.blocks.indexed) {
      if (b['type'] != 'arabic') continue;
      final phrase = b['phrase'] as Map<String, dynamic>;
      final right = phrase['translation'] as String;
      final wrong = _distractors(
        lesson.id,
        right,
        seed: '${lesson.id}:$i'.hashCode,
      );
      if (wrong.length < 2) continue;
      final options = [right, ...wrong];
      // Shuffle the right answer into a stable place, so it isn't always first.
      final at = ('${lesson.id}:$i'.hashCode & 0x7fffffff) % options.length;
      options
        ..removeAt(0)
        ..insert(at, right);
      out.add(
        Question(
          id: 'p:${lesson.id}:$i',
          lessonId: lesson.id,
          prompt: 'What does this mean?',
          options: options,
          answers: {at},
          phrase: phrase,
        ),
      );
    }
    return out;
  }

  /// Up to three other translations, picked the same way every time for the same phrase.
  /// They come from what the learner has most likely read: the lesson itself and those it
  /// builds on, then its module, its section, and only then the rest of the app.
  List<String> _distractors(
    String lessonId,
    String right, {
    required int seed,
  }) {
    final read = {lessonId};
    for (var more = [lessonId]; more.isNotEmpty;) {
      more = [
        for (final id in more)
          for (final p in content.prerequisitesOf(id))
            if (read.add(p)) p,
      ];
    }
    final section = content.sectionOfLesson(lessonId);
    final module = section.modules.firstWhere(
      (m) => m.lessonIds.contains(lessonId),
    );
    final random = Random(seed);
    final out = <String>[];
    final near = [
      read,
      module.lessonIds,
      section.modules.expand((m) => m.lessonIds),
    ];
    // First those of a similar length: one sentence among three single words would give
    // itself away.
    for (final (tiers, anyLength) in [
      (near, false),
      ([...near, _translations.keys], true),
    ]) {
      for (final tier in tiers) {
        final pool = {for (final id in tier) ...?_translations[id]}.toList()
          ..sort()
          ..shuffle(random);
        for (final t in pool) {
          if (out.length == 3) return out;
          if (!anyLength && !similarLength(right, t)) continue;
          // Two lessons may translate one phrase in two ways, and both would be right.
          if (![right, ...out].any((o) => _alike(o, t))) out.add(t);
        }
      }
    }
    return out;
  }

  /// Whether neither text stands out as much longer than the other.
  static bool similarLength(String a, String b) =>
      max(a.length, b.length) <= 2 * min(a.length, b.length) + 6;

  static final _word = RegExp(r"[\p{L}']{4,}", unicode: true);

  /// Whether two translations share a word that carries meaning.
  static bool _alike(String a, String b) {
    if (a == b) return true;
    Set<String> words(String t) => {
      for (final m in _word.allMatches(t.toLowerCase()))
        if (!_small.contains(m[0])) m[0]!,
    };
    return words(a).intersection(words(b)).isNotEmpty;
  }

  static const _small = {
    'that', 'this', 'with', 'from', 'what', 'which', 'there', 'their', //
    'they', 'them', 'those', 'then', 'when', 'have', 'into', 'upon', 'your',
  };
}
