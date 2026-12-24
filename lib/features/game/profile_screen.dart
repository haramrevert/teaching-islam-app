import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';
import '../../widgets/one_line.dart';
import 'emblem.dart';
import 'game_store.dart';
import 'rewards.dart';
import 'skill_tree.dart';

/// Where the learner puts together a name, a title and an emblem. All of it stays on the
/// phone, and what is not earned yet says what earns it.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  TextEditingController? _name;

  @override
  void dispose() {
    _name?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = GameScope.maybeOf(context)!;
    final content = ContentScope.of(context);
    final c = AppColors.of(context);
    final look = Look(game, content);
    final done = Achieved(game);
    final color = content.section(look.color).color;
    _name ??= TextEditingController(text: look.name);

    void choose(String kind, Reward r) {
      if (r.earned(done)) {
        unawaited(game.setLook(kind, r.id));
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('${r.name}: ${r.need}.')));
    }

    Widget emblems(
      String kind,
      List<Reward> list,
      String chosen,
      Emblem Function(Reward r) draw,
    ) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final r in list)
          _Choice(
            reward: r,
            earned: r.earned(done),
            chosen: r.id == chosen,
            onTap: () => choose(kind, r),
            child: draw(r),
          ),
      ],
    );

    final titles = titlesOf(content, TreesScope.maybeOf(context));
    final earnedTitles = [
      for (final t in titles)
        if (t.earned(done)) t,
    ];
    final laterTitles = [
      for (final t in titles)
        if (!t.earned(done)) t,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Your profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Center(child: Emblem.own(context, game, size: 120)),
          const SizedBox(height: 12),
          // One item of the list, with or without a name: the field below would lose the
          // keyboard if items came and went above it.
          Column(
            children: [
              if (look.name != null)
                OneLine(
                  look.name!,
                  alignment: Alignment.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              Text(
                look.title.name,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: c.muted),
              ),
            ],
          ),
          const _Heading('Name'),
          TextField(
            controller: _name,
            maxLength: 24,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: 'Any name you like',
              helperText: 'Optional. It stays on this phone.',
              helperMaxLines: 3,
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => unawaited(game.setLook('name', v)),
          ),
          const _Heading('Title'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final t in earnedTitles)
                ChoiceChip(
                  label: Text(t.name),
                  selected: t.id == look.title.id,
                  onSelected: (_) => choose('title', t),
                ),
            ],
          ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            title: Text(
              '${laterTitles.length} more to earn',
              style: TextStyle(fontSize: 15, color: c.ink),
            ),
            children: [
              for (final t in laterTitles)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(Icons.lock_outline, size: 20, color: c.muted),
                  title: Text(
                    t.name,
                    style: TextStyle(fontSize: 15, color: c.ink),
                  ),
                  subtitle: Text(
                    t.need!,
                    style: TextStyle(fontSize: 13, color: c.muted),
                  ),
                ),
            ],
          ),
          const _Heading('Pattern'),
          emblems(
            'pattern',
            patterns,
            look.pattern,
            (r) => Emblem(pattern: r.id, color: color, size: 52),
          ),
          const _Heading('Frame'),
          emblems(
            'frame',
            frames,
            look.frame,
            (r) => Emblem(
              pattern: look.pattern,
              frame: r.id,
              color: color,
              size: 52,
            ),
          ),
          const _Heading('Colour'),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Each colour is a subject. Yours: ${content.section(look.color).title}.',
              style: TextStyle(fontSize: 14, height: 1.4, color: c.muted),
            ),
          ),
          emblems(
            'color',
            colorsOf(content),
            look.color,
            (r) => Emblem(
              pattern: look.pattern,
              color: content.section(r.id).color,
              size: 52,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'These are only for show. Every lesson is open to everyone, whatever is '
            'earned here.',
            style: TextStyle(fontSize: 13, height: 1.4, color: c.muted),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.of(context).ink,
      ),
    ),
  );
}

/// One pattern, frame or colour. Tapping one that is not earned yet says what earns it.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.reward,
    required this.earned,
    required this.chosen,
    required this.onTap,
    required this.child,
  });

  final Reward reward;
  final bool earned;
  final bool chosen;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      selected: chosen,
      label: earned ? reward.name : '${reward.name}. Locked: ${reward.need}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: c.card,
        shape: RoundedRectangleBorder(
          borderRadius: AppLook.of(context).round(14),
          side: BorderSide(
            color: chosen ? c.ink : c.line,
            width: chosen ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: AppLook.of(context).round(14),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 72,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(opacity: earned ? 1 : 0.3, child: child),
                if (!earned)
                  Positioned(
                    right: 5,
                    bottom: 5,
                    child: Icon(Icons.lock_outline, size: 16, color: c.muted),
                  ),
                if (chosen)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Icon(Icons.check_circle, size: 16, color: c.ink),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
