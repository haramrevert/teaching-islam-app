import 'package:material_ui/material_ui.dart';

import '../../widgets/blocks.dart';
import 'reading_prefs.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_look.dart';
import '../../widgets/one_line.dart';

/// Settings for how lessons read, with a live preview of the Arabic, transliteration
/// and English lines.
class ReadingScreen extends StatelessWidget {
  const ReadingScreen({super.key});

  static const _preview = {
    'arabic': 'أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا ٱللَّٰهُ',
    'transliteration': 'ashhadu an lā ilāha illā-llāh',
    'translation': 'I testify that there is no god but God',
  };

  String _percent(double v) => '${(v * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final prefs = ReadingScope.of(context);
    final followPhone = prefs.textScale == null;
    return Scaffold(
      appBar: AppBar(title: const Text('Reading')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.of(context).card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.of(context).line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Preview',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.of(context).muted,
                  ),
                ),
                SizedBox(height: 4),
                ArabicTriad(phrase: _preview),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _Heading('Arabic size', _percent(prefs.arabicScale)),
          Slider(
            value: prefs.arabicScale,
            min: ReadingPrefs.minArabic,
            max: ReadingPrefs.maxArabic,
            divisions: 8,
            label: _percent(prefs.arabicScale),
            semanticFormatterCallback: (v) => 'Arabic size ${_percent(v)}',
            onChanged: prefs.setArabicScale,
          ),
          Text(
            'Arabic script needs to be larger than English to be as easy to read. '
            'This changes only the Arabic lines.',
            style: TextStyle(fontSize: 13, color: AppColors.of(context).muted),
          ),
          const SizedBox(height: 24),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Text size follows my phone',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              "Uses the font size set in your phone's settings.",
            ),
            value: followPhone,
            onChanged: (v) => prefs.setTextScale(
              v ? null : MediaQuery.textScalerOf(context).scale(100) / 100,
            ),
          ),
          if (!followPhone) ...[
            _Heading('Text size', _percent(prefs.textScale!)),
            Slider(
              value: prefs.textScale!,
              min: ReadingPrefs.minText,
              max: ReadingPrefs.maxText,
              divisions: 13,
              label: _percent(prefs.textScale!),
              semanticFormatterCallback: (v) => 'Text size ${_percent(v)}',
              onChanged: prefs.setTextScale,
            ),
          ],
          const SizedBox(height: 24),
          const Text(
            'Space between letters and words',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          // Chips wrap to a new line instead of breaking a word on a small phone.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (level, label) in const [
                (0, 'Normal'),
                (1, 'Wider'),
                (2, 'Widest'),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: prefs.spacing == level,
                  onSelected: (_) => prefs.setSpacing(level),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'More space between letters makes English and transliteration easier to '
            'read for many people, including many with dyslexia. Arabic stays as it '
            'is, because its letters join.',
            style: TextStyle(fontSize: 13, color: AppColors.of(context).muted),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Calmer motion',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Screens change at once, without sliding or zooming.',
            ),
            value: prefs.calmMotion,
            onChanged: prefs.setCalmMotion,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Lessons in steps',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'A long lesson comes in short parts with Next and Back, and opens '
              'again where you left it.',
            ),
            value: prefs.lessonSteps,
            onChanged: prefs.setLessonSteps,
          ),
          const SizedBox(height: 24),
          const Text('Look', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            'The colours, letters and shapes of the whole app. Arabic always '
            'keeps the same letters.',
            style: TextStyle(fontSize: 13, color: AppColors.of(context).muted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final look in AppLook.all) _LookCard(look)],
          ),
          const SizedBox(height: 24),
          const Text(
            'Appearance',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: OneLine('Phone'),
                icon: Icon(Icons.brightness_auto),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: OneLine('Light'),
                icon: Icon(Icons.light_mode),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: OneLine('Dark'),
                icon: Icon(Icons.dark_mode),
              ),
            ],
            selected: {prefs.themeMode},
            onSelectionChanged: (s) => prefs.setThemeMode(s.single),
          ),
          const SizedBox(height: 4),
          Text(
            '"Phone" follows the light or dark setting of your phone.',
            style: TextStyle(fontSize: 13, color: AppColors.of(context).muted),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'True black in dark mode',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              prefs.oledScreen
                  ? 'Your phone seems to have an OLED or AMOLED screen, where '
                        'black parts switch off. That can save some battery. Turn '
                        'this off if text smears while you scroll.'
                  : 'For OLED and AMOLED screens, where black parts switch off. '
                        'That can save some battery. The app did not recognise '
                        'your screen as one of these.',
            ),
            value: prefs.trueBlack,
            onChanged: prefs.setTrueBlack,
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: prefs.reset,
              icon: const Icon(Icons.restart_alt),
              label: const Text('Back to the default sizes and spacing'),
            ),
          ),
        ],
      ),
    );
  }
}

/// A look drawn in its own colours and letters. Tapping it puts it on the app.
class _LookCard extends StatelessWidget {
  const _LookCard(this.look);

  final AppLook look;

  @override
  Widget build(BuildContext context) {
    final prefs = ReadingScope.of(context);
    final now = AppColors.of(context);
    final c = !now.isDark
        ? look.light
        : now.isBlack
        ? look.black
        : look.dark;
    final chosen = prefs.look == look;
    final shape = RoundedRectangleBorder(
      borderRadius: look.round(12),
      side: BorderSide(
        color: chosen ? now.ink : now.muted,
        width: chosen ? 3 : 1,
      ),
    );
    return Semantics(
      button: true,
      selected: chosen,
      label: look.name,
      excludeSemantics: true,
      onTap: () => prefs.setLook(look),
      child: Material(
        color: c.canvas,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => prefs.setLook(look),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  chosen ? Icons.check_circle : Icons.circle,
                  size: 20,
                  color: c.accentInk,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: OneLine(
                    look.name,
                    style: look.title(
                      TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, this.value);

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      Text(value, style: TextStyle(color: AppColors.of(context).muted)),
    ],
  );
}
