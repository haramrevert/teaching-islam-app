import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'presentation_prefs.dart';

/// The line shown once when the starting questions turn the stricter choices on.
const muslimPresetNotice =
    'Because you said you are Muslim, the app uses no music and no pictures of '
    'people or animals. You can change this in Settings > Sounds and pictures.';

/// Settings for sounds, pictures and celebrations.
class PresentationScreen extends StatelessWidget {
  const PresentationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = PresentationScope.maybeOf(context)!;
    final colors = AppColors.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Sounds and pictures')),
      body: ListenableBuilder(
        listenable: prefs,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Many Muslims avoid musical instruments and pictures of living '
              'beings. These choices change only how the app sounds and looks; '
              'the lessons are the same for everyone.',
              style: TextStyle(fontSize: 14, height: 1.4, color: colors.body),
            ),
            const SizedBox(height: 8),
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
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Quiet celebrations',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'No confetti or bursts when you finish something; a plain line '
                'instead.',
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
