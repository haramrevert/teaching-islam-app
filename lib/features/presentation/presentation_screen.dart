import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'presentation_prefs.dart';
import '../../widgets/one_line.dart';

/// The line shown once when the starting questions turn the stricter choices on.
/// Names only what the app really changes.
String muslimPresetNotice() {
  final avoided = [
    if (PresentationPrefs.musicInUse) 'music',
    if (PresentationPrefs.imagesInUse) 'pictures of living beings',
  ];
  return [
    if (avoided.isNotEmpty)
      'Some Muslims avoid ${avoided.join(' and ')}, so the app leaves that out.',
    if (PresentationPrefs.celebrationsInUse)
      'Celebrations are quiet: nothing moves.',
    'You can change this in Settings > Sounds and pictures.',
  ].join(' ');
}

/// Settings for sounds, pictures and celebrations.
class PresentationScreen extends StatelessWidget {
  const PresentationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = PresentationScope.maybeOf(context)!;
    final colors = AppColors.of(context);
    return Scaffold(
      appBar: AppBar(title: const OneLine('Sounds and pictures')),
      body: ListenableBuilder(
        listenable: prefs,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Stricter choices about ${PresentationPrefs.topics}, which some '
              'Muslims prefer. They change only how the app sounds and looks; '
              'the lessons are the same for everyone.',
              style: TextStyle(fontSize: 14, height: 1.4, color: colors.body),
            ),
            const SizedBox(height: 8),
            if (PresentationPrefs.musicInUse)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'No music',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Sounds are natural ones, such as a pen, a page or a tile, and '
                  'never like a musical instrument.',
                ),
                value: prefs.noMusic,
                onChanged: (v) => prefs.set(noMusic: v),
              ),
            if (PresentationPrefs.imagesInUse)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'No pictures of people or animals',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Pictures and avatars use patterns, plants and objects only.',
                ),
                value: prefs.noLivingImages,
                onChanged: (v) => prefs.set(noLivingImages: v),
              ),
            if (PresentationPrefs.celebrationsInUse)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Quiet celebrations',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Nothing moves when you reach a level or a goal; it is simply '
                  'shown.',
                ),
                value: prefs.quietCelebrations,
                onChanged: (v) => prefs.set(quiet: v),
              ),
          ],
        ),
      ),
    );
  }
}
