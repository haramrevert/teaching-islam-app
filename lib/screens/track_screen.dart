import 'package:material_ui/material_ui.dart';

import '../state/track.dart';

/// Lets the learner pick a tradition, then a madhab and an aqeedah,
/// and explains which of those choices are tied together.
class TrackScreen extends StatefulWidget {
  const TrackScreen({super.key});

  @override
  State<TrackScreen> createState() => _TrackScreenState();
}

class _TrackScreenState extends State<TrackScreen> {
  late String _tradition;
  String? _madhab;
  String? _aqeedah;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    final track = TrackScope.of(context);
    _tradition = track.tradition;
    _madhab = track.madhab;
    _aqeedah = track.aqeedah;
    _init = true;
  }

  void _pickTradition(String id) => setState(() {
        _tradition = id;
        _madhab = null;
        _aqeedah = null;
      });

  void _pickMadhab(String id) => setState(() {
        _madhab = id;
        if (tiedPairs.containsKey(id)) _aqeedah = tiedPairs[id];
      });

  @override
  Widget build(BuildContext context) {
    final madhabs = madhabsByTradition[_tradition] ?? const [];
    final aqeedahs = aqeedahsByTradition[_tradition] ?? const [];
    final tied = _madhab != null && tiedPairs.containsKey(_madhab);

    return Scaffold(
      appBar: AppBar(title: const Text('Your track')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const Text(
            'Your track decides which views are listed first and in most depth. '
            'Other views always stay one tap away. You can change it at any time.',
            style: TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF475569)),
          ),
          _heading('1. Tradition'),
          RadioGroup<String>(
            groupValue: _tradition,
            onChanged: (v) => _pickTradition(v!),
            child: Column(children: [
              for (final o in traditions)
                RadioListTile<String>(value: o.id, title: Text(o.label), subtitle: Text(o.description)),
            ]),
          ),
          if (madhabs.isNotEmpty) ...[
            _heading('2. Madhab (school of law)'),
            RadioGroup<String>(
              groupValue: _madhab,
              onChanged: (v) => _pickMadhab(v!),
              child: Column(children: [
                for (final o in madhabs)
                  RadioListTile<String>(value: o.id, title: Text(o.label), subtitle: Text(o.description)),
              ]),
            ),
            if (_madhab != null && pairingNotes[_madhab] != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E8FD),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(pairingNotes[_madhab]!, style: const TextStyle(fontSize: 13, height: 1.5)),
              ),
          ],
          if (aqeedahs.isNotEmpty) ...[
            _heading(tied ? '3. Aqeedah (set by your madhab)' : '3. Aqeedah (school of theology)'),
            RadioGroup<String>(
              groupValue: _aqeedah,
              onChanged: (v) {
                if (!tied) setState(() => _aqeedah = v);
              },
              child: Column(children: [
                for (final o in aqeedahs)
                  RadioListTile<String>(
                    value: o.id,
                    enabled: !tied || o.id == _aqeedah,
                    title: Text(o.label),
                    subtitle: Text(o.description),
                  ),
              ]),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              await TrackScope.of(context)
                  .set(tradition: _tradition, madhab: _madhab, aqeedah: _aqeedah);
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 4),
        child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      );
}
