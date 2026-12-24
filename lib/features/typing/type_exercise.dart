import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/blocks.dart';
import '../practice/question.dart';
import '../skills/skill_store.dart';
import 'arabic_keyboard.dart';
import 'phone_keyboard.dart';
import 'typed_text.dart';

const _right = Color(0xFF047857);
const _rightTint = Color(0xFFE6F4EF);
const _wrong = Color(0xFFB91C1C);
const _wrongTint = Color(0xFFFCE9E9);

/// Typing a letter, a word or a sentence in Arabic: on the app's keyboard, or on the
/// phone's own once the learner knows every letter and has chosen it.
class TypeExercise extends StatefulWidget {
  const TypeExercise({
    super.key,
    required this.question,
    required this.color,
    required this.onChecked,
  });

  final Question question;
  final Color color;

  /// Called once, with whether the typed text is right.
  final ValueChanged<bool> onChecked;

  @override
  State<TypeExercise> createState() => _TypeExerciseState();
}

class _TypeExerciseState extends State<TypeExercise> {
  final _phoneText = TextEditingController();
  String _text = '';
  bool _checked = false;

  Question get q => widget.question;

  /// The phone's keyboard is only for learners who know all letters, and few of them type
  /// vowel signs on it.
  bool get _phonePossible => q.keys == null && !q.vowels;

  bool get _isRight => typedRight(_text, q.target!, vowels: q.vowels);

  @override
  void dispose() {
    _phoneText.dispose();
    super.dispose();
  }

  void _set(String text) => setState(() => _text = text);

  void _check() {
    if (_checked || _text.trim().isEmpty) return;
    setState(() => _checked = true);
    widget.onChecked(_isRight);
  }

  Future<void> _useAppKeyboard(SkillStore skills) async {
    _phoneText.clear();
    _set('');
    await skills.setPhoneKeyboard(false);
  }

  Future<void> _usePhoneKeyboard(SkillStore skills) async {
    _phoneText.clear();
    _set('');
    await skills.setPhoneKeyboard(true);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final skills = SkillScope.maybeOf(context);
    final phone = _phonePossible && (skills?.phoneKeyboard ?? false);
    final fill = !_checked
        ? c.card
        : _isRight
        ? c.tint(_right, _rightTint)
        : c.tint(_wrong, _wrongTint);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: widget.color, width: 1.5),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (phone)
          ArabicField(
            controller: _phoneText,
            enabled: !_checked,
            decoration: InputDecoration(
              filled: true,
              fillColor: fill,
              enabledBorder: border,
              focusedBorder: border,
              disabledBorder: border,
            ),
            onChanged: _set,
            onSubmitted: (_) => _check(),
          )
        else
          Container(
            constraints: const BoxConstraints(minHeight: 76),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: widget.color, width: 1.5),
            ),
            child: Semantics(
              liveRegion: true,
              label: _text.isEmpty ? 'Your answer, still empty' : null,
              child: _text.trim().isEmpty
                  ? const SizedBox(height: 51)
                  : ArabicText(_text, fontSize: 30, height: 1.7),
            ),
          ),
        const SizedBox(height: 12),
        if (!_checked) ...[
          if (!phone)
            ArabicKeyboard(
              color: widget.color,
              keys: q.keys,
              marks: q.vowels,
              onKey: (k) => _set(_text + k),
              onBackspace: () {
                if (_text.isNotEmpty) {
                  _set(_text.substring(0, _text.length - 1));
                }
              },
            ),
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: widget.color,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _text.trim().isEmpty ? null : _check,
              child: const Text('Check'),
            ),
          ),
          if (_phonePossible && skills != null) ...[
            const SizedBox(height: 4),
            TextButton(
              onPressed: () =>
                  phone ? _useAppKeyboard(skills) : _usePhoneKeyboard(skills),
              child: Text(
                phone ? "Use the app's keyboard" : "Use my phone's keyboard",
              ),
            ),
            if (phone)
              TextButton(
                onPressed: () => openPhoneKeyboardGuide(context),
                child: const Text('No Arabic letters? How to switch them on'),
              ),
          ],
        ],
      ],
    );
  }
}
