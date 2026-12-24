import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teaching_islam/features/start/path_picture.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/theme/app_look.dart';

/// The picture's drawing alone, without the words beside it.
Future<List<int>> _drawing(WidgetTester tester) async {
  final paint = tester.renderObject<RenderCustomPaint>(
    find.descendant(
      of: find.byType(PathPicture),
      matching: find.byType(CustomPaint),
    ),
  );
  final recorder = ui.PictureRecorder();
  paint.painter!.paint(Canvas(recorder), paint.size);
  final bytes = await tester.runAsync(() async {
    final image = await recorder.endRecording().toImage(
      paint.size.width.ceil(),
      paint.size.height.ceil(),
    );
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return bytes!;
}

void main() {
  // As long as the real path, with stages of different lengths.
  const lengths = [12, 9, 4, 7, 21, 1, 2, 1, 18, 14, 30, 22, 16, 9, 20, 8];
  final total = lengths.reduce((a, b) => a + b);

  for (final look in AppLook.all) {
    if (look.startPicture == StartPicture.none ||
        look.startPicture == StartPicture.map) {
      continue;
    }
    testWidgets('every finished step shows in the picture of ${look.name}', (
      tester,
    ) async {
      List<int>? before;
      for (var done = 0; done <= total; done++) {
        var left = done;
        await tester.pumpWidget(
          MaterialApp(
            theme: appTheme(look.light, look: look),
            home: Scaffold(
              body: PathPicture(
                stages: [
                  for (final n in lengths)
                    [
                      for (var i = 0; i < n; i++)
                        (done: left-- > 0, color: const Color(0xFF0F766E)),
                    ],
                ],
                current: 0,
                title: 'Starting out',
              ),
            ),
          ),
        );
        // The theme changes over a moment in the first frame only.
        await tester.pumpAndSettle();
        final now = await _drawing(tester);
        expect(now, isNot(before), reason: 'step $done of $total');
        if (done == 1) {
          var changed = 0;
          for (var i = 0; i < now.length; i += 4) {
            final far = [
              for (var j = 0; j < 4; j++) (now[i + j] - before![i + j]).abs(),
            ].any((d) => d > 60);
            if (far) changed++;
          }
          expect(changed, greaterThan(15), reason: 'the first step is seen');
        }
        before = now;
      }
    });
  }
}
