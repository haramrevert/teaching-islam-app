import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/app_colors.dart';

/// The learner's own notes, one per lesson, kept on the device only.
class LessonNotes {
  LessonNotes._();

  static const maxLength = 4000;
  static String _key(String lessonId) => 'notes.lesson.$lessonId';

  static Future<String> read(String lessonId) async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_key(lessonId)) ?? '';
  }

  /// Saves the note; an empty note is removed.
  static Future<void> write(String lessonId, String text) async {
    final p = await SharedPreferences.getInstance();
    final t = text.trim();
    if (t.isEmpty) {
      await p.remove(_key(lessonId));
    } else {
      await p.setString(
        _key(lessonId),
        t.length > maxLength ? t.substring(0, maxLength) : t,
      );
    }
  }
}

/// A card at the end of a lesson where the learner writes a note for themselves.
class LessonNoteCard extends StatefulWidget {
  const LessonNoteCard({
    super.key,
    required this.lessonId,
    required this.color,
  });

  final String lessonId;
  final Color color;

  @override
  State<LessonNoteCard> createState() => _LessonNoteCardState();
}

class _LessonNoteCardState extends State<LessonNoteCard> {
  String _note = '';
  bool _loaded = false;
  bool _editing = false;
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    LessonNotes.read(widget.lessonId).then((n) {
      if (!mounted) return;
      setState(() {
        _note = n;
        _loaded = true;
      });
    });
  }

  @override
  void dispose() {
    // Leaving the lesson while writing keeps what was typed, so nothing is lost.
    final text = _controller.text.trim();
    if (_editing && text.isNotEmpty && text != _note) {
      LessonNotes.write(widget.lessonId, text);
    }
    _controller.dispose();
    super.dispose();
  }

  void _edit() {
    _controller.text = _note;
    setState(() => _editing = true);
  }

  Future<void> _save() async {
    final text = _controller.text.trim();
    final nothing = text.isEmpty && _note.isEmpty;
    await LessonNotes.write(widget.lessonId, text);
    if (!mounted) return;
    setState(() {
      _note = text;
      _editing = false;
    });
    if (nothing) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text.isEmpty ? 'Note removed.' : 'Note saved.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final accent = colors.readable(widget.color);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: colors.card,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.edit_note, color: accent),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'My note',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (_editing) ...[
                TextField(
                  controller: _controller,
                  autofocus: true,
                  minLines: 3,
                  maxLines: 10,
                  maxLength: LessonNotes.maxLength,
                  decoration: const InputDecoration(
                    hintText: 'What you want to remember or ask about',
                    border: OutlineInputBorder(),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => setState(() => _editing = false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: widget.color,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _save,
                      child: const Text('Save note'),
                    ),
                  ],
                ),
              ] else if (_note.isEmpty) ...[
                Text(
                  'Write down a question or what you want to remember. '
                  'Notes stay on this phone.',
                  style: TextStyle(fontSize: 14, color: colors.muted),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    // Until the note is read, the card already takes its place, so
                    // nothing below it moves just as the learner taps.
                    onPressed: _loaded ? _edit : null,
                    icon: const Icon(Icons.add),
                    label: const Text('Add a note'),
                  ),
                ),
              ] else ...[
                SelectableText(
                  _note,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    color: colors.body,
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _edit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit note'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
