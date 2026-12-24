import 'package:material_ui/material_ui.dart';

import '../features/report/report_screen.dart';
import '../features/report/report_service.dart';
import '../widgets/blocks.dart' show OpenPageLink;
import 'settings_screen.dart' show appVersion;

const _repoUrl = 'https://github.com/haramrevert/teaching-islam-app';
const tanzilUrl = 'https://tanzil.net';
const masaqUrl = 'https://data.mendeley.com/datasets/9yvrzxktmr/5';

/// The source code of the app with this [version] (see [appVersion]) as a zip file.
/// The GPL asks for the source of the very version someone has, so this is a direct
/// download of that version, not a link to the project's page.
String sourceCodeUrl(String version) {
  final commit = RegExp(r'-dev\.([0-9a-f]{7,40})$').firstMatch(version);
  if (commit != null) return '$_repoUrl/archive/${commit.group(1)}.zip';
  if (RegExp(r'^\d+\.\d+\.\d+$').hasMatch(version)) {
    return '$_repoUrl/archive/refs/tags/v$version.zip';
  }
  return '$_repoUrl/archive/refs/heads/main.zip';
}

/// Explains plainly how the lessons are written, so a learner knows what kind
/// of app this is before trusting it.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 6),
      child: Text(
        text,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    Widget para(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: theme.textTheme.bodyLarge?.copyWith(height: 1.45),
      ),
    );
    Widget bullet(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('•  ', style: theme.textTheme.bodyLarge),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.45),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('About this app')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          heading('What this app is'),
          para(
            'This app teaches what the Islamic tradition says, starting from zero knowledge: '
            'the Quran, hadith, law, belief, history and the books and scholars behind them. '
            'It describes the tradition from the inside, school by school. It does not assume '
            'that any position, Islamic or otherwise, is true.',
          ),
          heading('How the lessons are written'),
          bullet(
            'Descriptive and source-based. Lessons report what scholars and schools hold; '
            'they do not tell you what to believe.',
          ),
          bullet(
            'Each school is quoted from its own books, in Arabic with an English translation, '
            'and with a link to the page of the edition used wherever an online copy exists.',
          ),
          bullet(
            'Where the sources disagree, the app shows each view side by side rather than '
            'picking a winner.',
          ),
          bullet(
            'A consistency note appears only where a scholar applies a standard of reasoning '
            'to others and drops it for his own view. A scholar\'s own stated exception is '
            'reported, not flagged.',
          ),
          bullet(
            'Anything not yet checked against its source is listed in the lesson\'s open issues.',
          ),
          heading('Corrections'),
          if (reportService.enabled) ...[
            para(
              'The content is open for correction. If a quote, page link, translation or '
              'summary is wrong, please report it so it can be checked against the source '
              'and fixed.',
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => openReport(context),
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Report a problem'),
              ),
            ),
          ] else
            para(
              'The content is open for correction. A way to report a mistake from inside '
              'the app is being prepared.',
            ),
          heading('Licence'),
          para(
            'The app\'s code is free software under the GNU General Public License, version 3 '
            '(GPL v3). You may use, study, share and change it under that licence.',
          ),
          OpenPageLink(
            url: sourceCodeUrl(appVersion),
            label: 'Download the source code',
            showHost: false,
          ),
          heading('Quran word data'),
          para(
            'The Quran text and word forms on word pages come from MASAQ, the '
            'Morphologically-Analyzed and Syntactically-Annotated Quran dataset, version 5, '
            'by Majdi Sawalha, Sane Yagi, Faisal Alshargi, Bassam Hammo and Abdallah '
            'Alshdaifat, under the Creative Commons Attribution 4.0 licence (CC BY 4.0). '
            'Changes: MASAQ does not list roots, so the roots of lesson words were matched '
            'to its word stems by hand for this app, and the data was reshaped.',
          ),
          const OpenPageLink(url: masaqUrl, label: 'MASAQ dataset'),
          heading('Quran text for memorizing'),
          para(
            'The Arabic text is the Uthmani text, version 1.1, of the Tanzil Project '
            '(CC BY 3.0), unchanged. It was compared word by word with the text the King '
            'Fahd Complex publishes for its Medina printing. The transliteration was made '
            'for this app. The English is Marmaduke Pickthall\'s translation of 1930, now '
            'in the public domain. The font is Amiri Quran (SIL Open Font License).',
          ),
          const OpenPageLink(url: tanzilUrl, label: 'Tanzil Project'),
          heading('Tajweed marks'),
          para(
            'The rules of recitation were marked for this app by a script that reads the '
            'letters and vowels of the Tanzil text, for the reading of Hafs from Asim. '
            'The result was compared with the tajweed marks of Quran.com for the whole '
            'Quran. Places where reciters pass down two ways are left unmarked.',
          ),
          heading('Letters'),
          para(
            'The looks under Settings > Reading use Commissioner, Libre Franklin, Lexend, '
            'Source Serif 4, EB Garamond and Work Sans, cut down to the letters the app '
            'needs. Arabic is in Noto Naskh Arabic. All are under the SIL Open Font '
            'License.',
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: 'Learn Islam',
                applicationVersion: appVersion,
              ),
              icon: const Icon(Icons.description_outlined),
              label: const Text('Licences'),
            ),
          ),
          heading('Version'),
          para(appVersion),
        ],
      ),
    );
  }
}
