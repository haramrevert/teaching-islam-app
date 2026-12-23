import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/state/choices.dart';
import 'package:teaching_islam/state/track.dart';

void main() {
  test('every option of every choice is stored and read back', () {
    for (final def in choices.values) {
      for (final option in def.options(Track())) {
        final t = Track()..setFamily(def.key == 'branch' ? 'shia' : 'sunni');
        def.apply(t, option.id);
        expect(def.current(t), option.id, reason: '${def.key}/${option.id}');
        expect(def.currentLabel(t), option.label);
        expect(def.isMade(t), isTrue);
      }
    }
  });

  test('the Sunni/Shia choice clears schools only when it changes', () {
    final t = Track()
      ..setFamily('sunni')
      ..madhab = 'maliki';
    choices['family']!.apply(t, 'sunni');
    expect(t.madhab, 'maliki');
    choices['family']!.apply(t, 'other');
    expect(t.madhab, isNull);
  });

  test('every aqeedah and madhab pairing has an explanation', () {
    for (final a in sunniAqeedahOptions) {
      for (final m in sunniMadhabOptions) {
        final t = Track()
          ..setFamily('sunni')
          ..aqeedah = a.id;
        expect(
          choices['madhab']!.note!(t, m.id),
          contains('istorically paired with ${a.label}'),
        );
      }
    }
  });
}
