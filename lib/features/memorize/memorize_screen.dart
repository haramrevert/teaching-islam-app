import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../screens/lesson_screen.dart';
import '../../theme/app_colors.dart';
import '../../widgets/one_line.dart';
import '../quran/quran_data.dart' show suraNames;
import '../voice/voice.dart';
import 'learn_screen.dart';
import 'memorize_plan.dart';
import 'memorize_store.dart';
import 'mushaf.dart';
import 'revise_screen.dart';
import 'sura_screen.dart';
import 'verse_view.dart';

Future<void> openMemorize(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const MemorizeScreen()));

String count(int n, String one, [String? many]) =>
    '$n ${n == 1 ? one : many ?? '${one}s'}';

/// Loads the Quran text, then builds [builder] with it.
class WithMushaf extends StatelessWidget {
  const WithMushaf({super.key, required this.builder});

  final Widget Function(BuildContext context, Mushaf mushaf) builder;

  @override
  Widget build(BuildContext context) {
    final mushaf = MushafScope.of(context);
    if (mushaf.isLoaded) return builder(context, mushaf);
    return FutureBuilder<void>(
      future: mushaf.load(),
      builder: (context, snapshot) => snapshot.hasError
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('The Quran text could not be opened.'),
              ),
            )
          : mushaf.isLoaded
          ? builder(context, mushaf)
          : const Center(child: CircularProgressIndicator()),
    );
  }
}

/// Memorizing the Quran: what today asks for, and every sura.
class MemorizeScreen extends StatelessWidget {
  const MemorizeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const OneLine('Memorize the Quran'),
      actions: [
        IconButton(
          tooltip: 'Memorizing settings',
          icon: const Icon(Icons.tune),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const MemorizeSettings()),
          ),
        ),
      ],
    ),
    body: WithMushaf(builder: (context, mushaf) => _Home(mushaf: mushaf)),
  );
}

class _Home extends StatelessWidget {
  const _Home({required this.mushaf});

  final Mushaf mushaf;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final store = MemorizeScope.of(context);
    final recent = store.recentDue();
    final old = store.oldDue();
    final portion = nextPortion(store, mushaf);
    final suras = store.shortFirst
        ? [1, for (var s = 114; s > 1; s--) s]
        : [for (var s = 1; s <= 114; s++) s];

    void open(Widget screen) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => screen));

    final header = [
      if (store.total > 0)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            '${count(store.total, 'verse')} memorized'
            '${store.wholeSuras > 0 ? ' · ${count(store.wholeSuras, 'whole sura')}' : ''}',
            style: TextStyle(fontSize: 14, color: c.muted),
          ),
        ),
      const _Heading('Today'),
      _Task(
        icon: Icons.replay,
        title: 'Recent revision',
        text: recent.isNotEmpty
            ? '${count(recent.length, 'verse')} from the last days'
            : 'Nothing to recite now. Verses you learn come here every day for '
                  '${MemorizeStore.recentDays} days.',
        onTap: recent.isEmpty
            ? null
            : () => open(
                ReviseScreen(
                  title: 'Recent revision',
                  refs: recent,
                  mushaf: mushaf,
                ),
              ),
      ),
      _Task(
        icon: Icons.history,
        title: 'Old revision',
        text: old.isNotEmpty
            ? '${count(old.length, 'verse')} whose turn it is'
            : 'Nothing to recite now. Older verses come back here, each at least once in '
                  '${MemorizeStore.longestGap} days.',
        onTap: old.isEmpty
            ? null
            : () => open(
                ReviseScreen(title: 'Old revision', refs: old, mushaf: mushaf),
              ),
      ),
      _Task(
        icon: Icons.add_circle_outline,
        title: 'New portion',
        text: portion.isEmpty
            ? 'You have memorized every verse.'
            : '${suraNames[portion.first.sura]}, '
                  '${portion.length == 1 ? 'verse ${portion.first.number}' : 'verses ${portion.first.number} to ${portion.last.number}'}'
                  '${store.learnedToday
                      ? '. Today\'s portion is done; this would be an extra one.'
                      : recent.isNotEmpty
                      ? '. Best after recent revision.'
                      : ''}',
        done: store.learnedToday,
        onTap: portion.isEmpty
            ? null
            : () => open(LearnScreen(portion: portion, mushaf: mushaf)),
      ),
      const SizedBox(height: 8),
      const _TeacherNote(),
      const SizedBox(height: 4),
      const _Tips(),
      const SizedBox(height: 16),
      const _Heading('Suras'),
      Text(
        'New portions follow this order. Tap a sura to start with it, or to say that you '
        'already know it.',
        style: TextStyle(fontSize: 13, height: 1.4, color: c.muted),
      ),
      const SizedBox(height: 8),
    ];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      itemCount: header.length + suras.length,
      itemBuilder: (context, i) => i < header.length
          ? header[i]
          : _SuraTile(sura: suras[i - header.length]),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.of(context).ink,
        ),
      ),
    ),
  );
}

/// One of the three parts of a day.
class _Task extends StatelessWidget {
  const _Task({
    required this.icon,
    required this.title,
    required this.text,
    required this.onTap,
    this.done = false,
  });

  final IconData icon;
  final String title;
  final String text;
  final VoidCallback? onTap;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final active = onTap != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: c.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: c.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  done ? Icons.check_circle : icon,
                  color: active || done ? c.readable(memorizeColor) : c.muted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: active ? c.ink : c.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.4,
                          color: c.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (active)
                  Icon(Icons.arrow_forward, color: c.readable(memorizeColor)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TeacherNote extends StatelessWidget {
  const _TeacherNote();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.tint(memorizeColor, memorizeTint),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.hearing_disabled_outlined,
            color: c.readable(memorizeColor, memorizeTint),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'This app cannot hear you. Muslims traditionally learn to recite from a '
              'teacher, who says the words first and corrects the student. The lines in '
              'Latin letters only come close to the sound.',
              style: TextStyle(fontSize: 13.5, height: 1.45, color: c.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tips extends StatelessWidget {
  const _Tips();

  static const _lessons = ['quran.memorizing.1', 'quran.memorizing.2'];

  static const _tips = [
    (
      'Revise first, then learn',
      'Many Quran schools hear the old lessons before they give a new one. A new portion on '
          'top of a shaky one is soon lost.',
    ),
    (
      'Little, and every day',
      'A few verses every day stay better than many on one day. Studies of memory find the '
          'same: practice that is spread out lasts longer.',
    ),
    (
      'Say it before you look',
      'Trying to recall strengthens memory more than reading again does. That is why this '
          'app covers the words first.',
    ),
    (
      'Join each verse to the one before',
      'Verses learned one by one are hard to recite in a row. Say the end of one and the '
          'start of the next together.',
    ),
    (
      'Always use the same copy',
      'Many people remember where on the page a verse stands. Changing between printed '
          'copies takes that help away.',
    ),
    (
      'Know what it means',
      'Read the English before you start, so that the words have something to hold on to.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final content = ContentScope.of(context);
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 4),
        childrenPadding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        leading: Icon(
          Icons.lightbulb_outline,
          color: c.readable(memorizeColor),
        ),
        title: Text(
          'Tips for memorizing',
          style: TextStyle(fontWeight: FontWeight.w700, color: c.ink),
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (title, text) in _tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontWeight: FontWeight.w600, color: c.ink),
                  ),
                  Text(
                    text,
                    style: TextStyle(fontSize: 14, height: 1.45, color: c.body),
                  ),
                ],
              ),
            ),
          Text(
            'More about it, with sources:',
            style: TextStyle(fontSize: 13, color: c.muted),
          ),
          for (final id in _lessons)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.menu_book_outlined,
                color: c.readable(memorizeColor),
              ),
              title: Text(content.lessonNow(id).title),
              trailing: Icon(Icons.chevron_right, color: c.muted),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LessonScreen(
                    section: content.sectionOfLesson(id),
                    lesson: content.lessonNow(id),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SuraTile extends StatelessWidget {
  const _SuraTile({required this.sura});

  final int sura;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final store = MemorizeScope.of(context);
    final known = store.knownIn(sura);
    final all = suraLengths[sura];
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: known == all
          ? Icon(
              Icons.check_circle,
              color: c.readable(memorizeColor),
              semanticLabel: 'Memorized',
            )
          : SizedBox(
              width: 32,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$sura',
                  style: TextStyle(fontSize: 14, color: c.muted),
                ),
              ),
            ),
      title: Text(
        suraNames[sura],
        style: TextStyle(fontWeight: FontWeight.w600, color: c.ink),
      ),
      subtitle: Text(
        known == 0
            ? count(all, 'verse')
            : known == all
            ? 'All ${count(all, 'verse')} memorized'
            : '$known of $all verses memorized',
        style: TextStyle(color: c.muted),
      ),
      trailing: Icon(Icons.chevron_right, color: c.muted),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => MemorizeSura(sura: sura))),
    );
  }
}

/// How much is new each day, in which order, and which lines are shown.
class MemorizeSettings extends StatelessWidget {
  const MemorizeSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MemorizeScope.of(context);
    const heading = TextStyle(fontWeight: FontWeight.w700);
    return Scaffold(
      appBar: AppBar(title: const OneLine('Memorizing settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const Text('New verses in a portion', style: heading),
          const Text('At most this many. Long verses make a portion shorter.'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final n in MemorizeStore.newPerDayChoices)
                ChoiceChip(
                  label: Text(count(n, 'verse')),
                  selected: store.newPerDay == n,
                  onSelected: (_) => store.choose(newPerDay: n),
                ),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Order of the suras', style: heading),
          RadioGroup<bool>(
            groupValue: store.shortFirst,
            onChanged: (v) => store.choose(shortFirst: v),
            child: const Column(
              children: [
                RadioListTile<bool>(
                  contentPadding: EdgeInsets.zero,
                  value: true,
                  title: Text('Short suras first'),
                  subtitle: Text(
                    'Al-Fatiha, then from the last sura backwards. Many children learn '
                    'it this way.',
                  ),
                ),
                RadioListTile<bool>(
                  contentPadding: EdgeInsets.zero,
                  value: false,
                  title: Text('From the beginning'),
                  subtitle: Text(
                    'Al-Fatiha, then al-Baqara, the longest sura.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text('Shown under the Arabic', style: heading),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Transliteration'),
            subtitle: const Text('How the words sound, in Latin letters'),
            value: store.showTransliteration,
            onChanged: (v) => store.choose(showTransliteration: v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('English'),
            subtitle: const Text('Pickthall\'s translation of 1930'),
            value: store.showEnglish,
            onChanged: (v) => store.choose(showEnglish: v),
          ),
          if (Voice.supported) ...[
            const SizedBox(height: 12),
            const Text('Reciting from memory', style: heading),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Offer to record me'),
              subtitle: const Text(
                'Listen to yourself while you compare. Recordings stay on this phone and '
                'are deleted when you go on.',
              ),
              value: store.offerRecording,
              onChanged: (v) => store.choose(offerRecording: v),
            ),
          ],
        ],
      ),
    );
  }
}

/// The way into memorizing: on Explore always, on My path once it was started.
class MemorizeEntryCard extends StatelessWidget {
  const MemorizeEntryCard({super.key, this.onlyWhenStarted = false});

  final bool onlyWhenStarted;

  @override
  Widget build(BuildContext context) {
    final store = MemorizeScope.of(context);
    if (onlyWhenStarted && !store.started) return const SizedBox.shrink();
    final c = AppColors.of(context);
    final due = store.recentDue().length + store.oldDue().length;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: c.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: c.tint(memorizeColor, const Color(0xFFBFE3D5)),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => openMemorize(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              children: [
                Icon(
                  Icons.auto_stories_outlined,
                  color: c.readable(memorizeColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Memorize the Quran',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: c.ink,
                        ),
                      ),
                      Text(
                        !store.started
                            ? 'A few verses a day, with revision, as Quran schools do it'
                            : due > 0
                            ? '${count(due, 'verse')} to revise today'
                            : store.learnedToday
                            ? 'Done for today'
                            : 'A new portion is ready',
                        style: TextStyle(fontSize: 13, color: c.muted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward, color: c.readable(memorizeColor)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
