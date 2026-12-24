import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/blocks.dart';

/// The letters of Android's own Arabic keyboard, in its order, left to right
/// (rowkeys_arabic1 to 3 of the Android Open Source Project's LatinIME). What a learner
/// practises here is where the keys are on their phone.
const arabicKeyRows = ['ضصثقفغعهخحج', 'شسيبلاتنمكط', 'ذءؤرىةوزظد'];

/// Letters that a phone's keyboard shows when alif or yāʾ is held down.
const arabicHeldKeys = 'أإآئ';

/// The vowel signs, offered only when a question is about them.
const arabicMarkKeys = '\u064e\u0650\u064f\u0652\u0651\u064b\u064d\u064c';

const _markNames = {
  '\u064e': 'fatha, a',
  '\u0650': 'kasra, i',
  '\u064f': 'damma, u',
  '\u0652': 'sukun, no vowel',
  '\u0651': 'shadda, doubled',
  '\u064b': 'tanwin, an',
  '\u064d': 'tanwin, in',
  '\u064c': 'tanwin, un',
};

/// A small Arabic keyboard drawn by the app, so that typing needs no setting on the phone.
/// Letters the learner has not met yet leave their place empty: the known ones never move.
class ArabicKeyboard extends StatelessWidget {
  const ArabicKeyboard({
    super.key,
    required this.color,
    required this.onKey,
    required this.onBackspace,
    this.keys,
    this.marks = false,
    this.enabled = true,
  });

  final Color color;
  final ValueChanged<String> onKey;
  final VoidCallback onBackspace;

  /// The letters taught so far, or null for the whole keyboard.
  final String? keys;

  /// Whether to show the vowel signs.
  final bool marks;
  final bool enabled;

  bool _known(String letter) => keys == null || keys!.contains(letter);

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final held = [
      for (final k in arabicHeldKeys.split(''))
        if (_known(k)) k,
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.line.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          // Keys keep their size when the phone's text is enlarged: a wider letter
          // would not fit its key.
          child: MediaQuery.withNoTextScaling(
            child: Column(
              children: [
                if (marks)
                  Row(
                    children: [
                      for (final m in arabicMarkKeys.split(''))
                        _Key(
                          key: ValueKey('key-$m'),
                          // A sign needs something to sit on: the tatweel, a bare line.
                          label: '\u0640$m',
                          semantics: _markNames[m],
                          onTap: enabled ? () => onKey(m) : null,
                        ),
                    ],
                  ),
                if (held.isNotEmpty)
                  Row(
                    children: [
                      for (final k in held)
                        _Key(
                          key: ValueKey('key-$k'),
                          label: k,
                          onTap: enabled ? () => onKey(k) : null,
                        ),
                    ],
                  ),
                for (final (i, row) in arabicKeyRows.indexed)
                  Row(
                    children: [
                      for (final k in row.split(''))
                        if (_known(k))
                          _Key(
                            key: ValueKey('key-$k'),
                            label: k,
                            onTap: enabled ? () => onKey(k) : null,
                          )
                        else
                          const _EmptyKey(),
                      if (i == arabicKeyRows.length - 1)
                        _Key(
                          key: const ValueKey('key-backspace'),
                          icon: Icons.backspace_outlined,
                          semantics: 'Delete the last letter',
                          onTap: enabled ? onBackspace : null,
                        ),
                    ],
                  ),
                Row(
                  children: [
                    const Spacer(flex: 2),
                    _Key(
                      key: const ValueKey('key-space'),
                      label: '',
                      semantics: 'Space',
                      flex: 6,
                      onTap: enabled ? () => onKey(' ') : null,
                    ),
                    const Spacer(flex: 2),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    super.key,
    this.label,
    this.icon,
    this.semantics,
    this.flex = 1,
    required this.onTap,
  });

  final String? label;
  final IconData? icon;
  final String? semantics;
  final int flex;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.all(1.5),
        child: Semantics(
          button: true,
          enabled: onTap != null,
          label: semantics,
          excludeSemantics: semantics != null,
          onTap: onTap,
          child: Material(
            color: c.card,
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: onTap == null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      onTap!();
                    },
              child: SizedBox(
                height: 48,
                child: Center(
                  child: icon != null
                      ? Icon(icon, size: 20, color: c.ink)
                      : Text(
                          label!,
                          locale: ArabicText.locale,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: 'NotoNaskhArabic',
                            fontSize: 21,
                            height: 1.5,
                            color: c.ink,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The place of a letter that has not been taught yet.
class _EmptyKey extends StatelessWidget {
  const _EmptyKey();

  @override
  Widget build(BuildContext context) =>
      const Expanded(child: SizedBox(height: 51));
}
