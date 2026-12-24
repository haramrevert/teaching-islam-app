import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../theme/app_colors.dart';
import 'people.dart';
import 'people_store.dart';
import 'person_sheet.dart';

/// The one to three people a lesson turns on, introduced before the text names them,
/// and the promise that the other names need not be remembered.
class PeopleToKnow extends StatelessWidget {
  const PeopleToKnow({super.key, required this.people, required this.color});

  final List<Person> people;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: colors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.people_outline,
                  size: 18,
                  color: colors.readable(color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    people.length == 1 ? 'Person to know' : 'People to know',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: colors.muted,
                    ),
                  ),
                ),
              ],
            ),
            for (final p in people) PersonTile(person: p),
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 8),
              child: Text(
                '${people.length == 1 ? 'This name comes' : 'These names come'} '
                'back in your review once you mark the lesson as done. You need '
                'not remember any other name in it. '
                'Tap an underlined name to see who it is.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: colors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A person's name and role on one row, ticked once the learner knows them.
class PersonTile extends StatelessWidget {
  const PersonTile({super.key, required this.person, this.showDates = false});

  final Person person;
  final bool showDates;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final known =
        PeopleScope.maybeOf(context)?.known.contains(person.id) ?? false;
    final dates = showDates ? person.dates : null;
    return ListTile(
      contentPadding: const EdgeInsets.only(right: 8),
      minTileHeight: 48,
      leading: Icon(
        known ? Icons.check_circle : Icons.person_outline,
        color: known ? colors.readable(const Color(0xFF15803D)) : colors.muted,
        semanticLabel: known ? 'You know this person' : null,
      ),
      title: Text(
        person.name,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        dates == null ? person.role : '${person.role}\n$dates',
        style: TextStyle(fontSize: 13, height: 1.35, color: colors.muted),
      ),
      trailing: Icon(Icons.chevron_right, color: colors.muted),
      onTap: () => showPerson(context, person.id),
    );
  }
}

/// The circle's section, or the first section if the id is unknown.
extension CircleColor on PeopleCircle {
  Color colorIn(BuildContext context) =>
      ContentScope.of(context).section(section).color;
}
