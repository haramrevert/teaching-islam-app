import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/skills/skill_store.dart';
import 'package:teaching_islam/features/tracing/trace_screen.dart';
import 'package:teaching_islam/features/tracing/trace_target.dart';
import 'package:teaching_islam/main.dart';

import '../support/app_driver.dart';

const _join = '\u200d';

/// A finger that goes over all of [target] row by row, as patient as a finger can be.
List<List<Offset>> over(TraceTarget target) => [
  for (final part in target.parts)
    for (final i in part)
      [
        Offset(
          (i % target.size + 0.5) / target.size,
          (i ~/ target.size + 0.5) / target.size,
        ),
      ],
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final font = FontLoader('NotoNaskhArabic')
      ..addFont(rootBundle.load('assets/fonts/NotoNaskhArabic.ttf'));
    await font.load();
  });

  testWidgets('every shape of every letter can be traced', (tester) async {
    await tester.runAsync(() async {
      for (final letter in 'ابتثجحخدذرزسشصضطظعغفقكلمنهوي'.split('')) {
        final joins = !'ادذرزو'.contains(letter);
        for (final shape in [
          letter,
          '$_join$letter',
          if (joins) ...['$letter$_join', '$_join$letter$_join'],
        ]) {
          final target = await TraceTarget.of(shape);
          final reason = '$letter as ${shape.length} signs';
          expect(target.check(over(target)).right, isTrue, reason: reason);
          // The letter stays inside the area.
          for (final part in target.parts) {
            for (final i in part) {
              expect(i % target.size, inInclusiveRange(10, 89), reason: reason);
              expect(
                i ~/ target.size,
                inInclusiveRange(10, 89),
                reason: reason,
              );
            }
          }
          final all = TraceTarget(size: target.size, ink: target.ink).check([
            for (var y = 0.05; y < 1; y += 0.06)
              [Offset(0.02, y), Offset(0.98, y)],
          ]);
          expect(all.right, isFalse, reason: 'scribbling over $reason');
        }
      }
    });
  });

  testWidgets('a letter without its dots is not done', (tester) async {
    await tester.runAsync(() async {
      for (final (letter, parts) in [('ا', 1), ('ب', 2), ('خ', 2)]) {
        final target = await TraceTarget.of(letter);
        expect(target.parts, hasLength(parts), reason: letter);
        if (parts == 1) continue;
        final body = target.parts.reduce((a, b) => a.length > b.length ? a : b);
        final result = target.check(
          over(target).where((s) {
            final i =
                (s.first.dy * target.size).floor() * target.size +
                (s.first.dx * target.size).floor();
            return body.contains(i);
          }).toList(),
        );
        expect(result.partMissing, isTrue, reason: letter);
        expect(result.right, isFalse, reason: letter);
      }
    });
  });

  testWidgets('dots are asked for only once the body is drawn', (tester) async {
    await tester.runAsync(() async {
      for (final letter in ['ا', 'ب']) {
        final target = await TraceTarget.of(letter);
        final body = target.parts.reduce((a, b) => a.length > b.length ? a : b);
        final some = body.take(body.length ~/ 5).toSet();
        final result = target.check([
          for (final i in some)
            [
              Offset(
                (i % target.size + 0.5) / target.size,
                (i ~/ target.size + 0.5) / target.size,
              ),
            ],
        ]);
        expect(result.partMissing, isFalse, reason: letter);
        expect(result.right, isFalse, reason: letter);
        expect(target.check(const []).right, isFalse, reason: letter);
      }
    });
  });

  testWidgets('tracing a letter in all its shapes counts for writing', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await startApp(
      tester,
      profile: (t) => t
        ..muslim = 'yes'
        ..setFamily('sunni'),
    );
    final context = tester.element(find.byType(AppShell));
    final skills = SkillScope.maybeOf(context)!;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const TraceScreen(
          letters: [
            {'letter': 'ا', 'name': 'alif', 'joins': false},
            {'letter': 'ب', 'name': 'bāʾ'},
          ],
          color: Colors.indigo,
        ),
      ),
    );
    Future<void> settle() async {
      // The letter is drawn outside the test's clock, in a few steps.
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    final area = find.byKey(const ValueKey('trace-area'));
    Future<void> trace(String text) async {
      final target = (await tester.runAsync(() => TraceTarget.of(text)))!;
      final box = tester.getRect(area);
      // Along the ink, in every third row.
      final rows = <int, List<int>>{};
      for (final i in target.parts.single) {
        (rows[i ~/ target.size] ??= []).add(i % target.size);
      }
      final path = [
        for (final (n, y) in (rows.keys.toList()..sort()).indexed)
          if (n % 3 == 0 || n == rows.length - 1)
            for (final x in [rows[y]!.reduce(max), rows[y]!.reduce(min)])
              box.topLeft +
                  Offset(x + 0.5, y + 0.5) * (box.width / target.size),
      ];
      final finger = await tester.startGesture(path.first);
      for (final p in path.skip(1)) {
        await finger.moveTo(p);
      }
      await finger.up();
      await tester.pump();
    }

    await settle();
    // A stroke beside the letter is told apart.
    final box = tester.getRect(area);
    await tester.dragFrom(
      box.topLeft + const Offset(20, 20),
      Offset(0, box.height - 40),
    );
    await tester.pump();
    await tester.tap(find.text('Check'));
    await tester.pump();
    expect(find.text('Well traced.'), findsNothing);
    await tester.tap(find.text('Clear'));
    await tester.pump();

    await trace('ا');
    await tester.tap(find.text('Check'));
    await tester.pump();
    expect(find.text('Well traced.'), findsOneWidget);
    expect(skills.levelOf(Skill.writing).right, 0);
    await tester.tap(find.text('Next shape'));
    await settle();
    expect(find.text('at the end (2 of 2)'), findsOneWidget);
    await trace('$_joinا');
    await tester.tap(find.text('Check'));
    await tester.pump();
    expect(find.text('Well traced.'), findsOneWidget);
    expect(skills.levelOf(Skill.writing).right, 1);
    await tester.tap(find.text('Next letter: bāʾ'));
    await settle();
    expect(find.text('on its own (1 of 4)'), findsOneWidget);
    // Nothing forces the learner to trace.
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Skip'));
      await settle();
    }
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(TraceScreen), findsNothing);
  });
}
