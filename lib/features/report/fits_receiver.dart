import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Stops typing where the receiver would refuse the text. `TextField.maxLength` counts a
/// letter with its vowel marks as one, but the receiver counts each mark.
class FitsReceiver extends TextInputFormatter {
  const FitsReceiver(this.limit);

  final int limit;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.length <= limit) return newValue;
    if (oldValue.text.length == limit && oldValue.selection.isCollapsed) {
      return oldValue;
    }
    // Cut between whole characters, never inside one.
    var end = 0;
    for (final character in newValue.text.characters) {
      if (end + character.length > limit) break;
      end += character.length;
    }
    final cursor = newValue.selection.end.clamp(0, end);
    return TextEditingValue(
      text: newValue.text.substring(0, end),
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}
