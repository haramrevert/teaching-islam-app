import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';
import 'people.dart';
import 'people_quiz.dart';
import 'people_store.dart';
import 'people_to_know.dart';
import 'person_sheet.dart';

/// Every person with a card, in small groups to be learned one at a time.
class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final circles = ContentScope.of(context).people.circles;
    final colors = AppColors.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.canvas,
        title: const OneLine("Who's who"),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Text(
            'The people the lessons name most, in groups of at most five. '
            'Take one group at a time, in any order.',
            style: TextStyle(fontSize: 14, height: 1.45, color: colors.muted),
          ),
          const SizedBox(height: 12),
          for (final (i, c) in circles.indexed)
            _CircleTile(circle: c, number: i + 1),
        ],
      ),
    );
  }
}

class _CircleTile extends StatelessWidget {
  const _CircleTile({required this.circle, required this.number});

  final PeopleCircle circle;
  final int number;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final known = PeopleScope.maybeOf(context)?.known ?? const <String>{};
    final n = circle.people.where(known.contains).length;
    final accent = colors.readable(circle.colorIn(context));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
          leading: n == circle.people.length
              ? Icon(Icons.check_circle, color: accent)
              : Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
          title: Text(
            circle.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            'You know $n of ${circle.people.length}',
            style: TextStyle(fontSize: 13, color: colors.muted),
          ),
          trailing: Icon(Icons.chevron_right, color: colors.muted),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CircleScreen(circle: circle),
            ),
          ),
        ),
      ),
    );
  }
}

/// One group: its story, its people from earliest to latest as listed, and under each
/// person the ties to people already introduced.
class CircleScreen extends StatelessWidget {
  const CircleScreen({super.key, required this.circle});

  final PeopleCircle circle;

  /// Ties of [id] to people who come before it, here or in an earlier group. Later
  /// ones are left out, so no name appears before it is introduced.
  static List<PeopleLink> earlierTies(
    PeopleIndex index,
    PeopleCircle circle,
    String id,
  ) {
    final before = <String>{
      for (final c in index.circles.takeWhile((c) => c.id != circle.id))
        ...c.people,
      ...circle.people.takeWhile((p) => p != id),
    };
    return [
      for (final l in index.linksOf(id))
        if (before.contains(l.otherThan(id))) l,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final index = ContentScope.of(context).people;
    final colors = AppColors.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.canvas,
        title: const OneLine("Who's who"),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Semantics(
            header: true,
            child: Text(
              circle.title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            circle.story,
            style: TextStyle(fontSize: 15, height: 1.5, color: colors.ink),
          ),
          const SizedBox(height: 16),
          for (final id in circle.people)
            if (index.byId[id] case final person?)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: colors.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: colors.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 2, 6, 4),
                    child: Column(
                      children: [
                        PersonTile(person: person, showDates: true),
                        for (final l in earlierTies(index, circle, id))
                          ConnectionTile(
                            link: l,
                            from: id,
                            onTap: () => showPerson(context, l.otherThan(id)),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PeopleQuizScreen(circle: circle),
              ),
            ),
            icon: const Icon(Icons.quiz_outlined),
            label: const Text('Check: who is this?'),
          ),
        ],
      ),
    );
  }
}
