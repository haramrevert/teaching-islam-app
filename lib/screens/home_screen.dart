import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/content.dart';
import '../state/track.dart';
import 'section_screen.dart';
import 'track_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final content = ContentScope.of(context);
    final track = TrackScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Learn Islam', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: const Color(0xFFF8FAFC),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _TrackCard(label: track.label),
          for (final family in content.families) ...[
            Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 8),
              child: Text(
                family.name.toUpperCase(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
            for (final s in content.sections.where((s) => s.family == family.id))
              _SectionTile(section: s),
          ],
        ],
      ),
    );
  }
}

class _TrackCard extends StatelessWidget {
  const _TrackCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: const Text('Your track', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
        subtitle: Text(label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))),
        trailing: const Icon(Icons.tune),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const TrackScreen())),
      ),
    );
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.section});

  final Section section;

  @override
  Widget build(BuildContext context) {
    final lessons = section.modules.fold<int>(0, (n, m) => n + m.lessonIds.length);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => SectionScreen(section: section))),
          child: Row(
            children: [
              Container(width: 8, height: 88, color: section.color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                          child: Text(section.title,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        ),
                        SubjectChip(section: section),
                      ]),
                      const SizedBox(height: 4),
                      Text(section.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
                      const SizedBox(height: 4),
                      Text('${section.modules.length} modules · $lessons lessons',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small rounded label in the subject's colour. Always carries the name, so colour is never the only cue.
class SubjectChip extends StatelessWidget {
  const SubjectChip({super.key, required this.section, this.onDark = false});

  final Section section;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: onDark ? Colors.white : section.tint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(section.short,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: section.color)),
    );
  }
}
