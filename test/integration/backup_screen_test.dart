import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/backup/backup_screen.dart';

import '../support/app_driver.dart';

/// Stands in for Android's file screens.
class FakeFiles extends FileChannel {
  String? saved;
  String? savedName;
  String? toOpen;

  @override
  Future<bool?> save(String name, String text) async {
    savedName = name;
    saved = text;
    return true;
  }

  @override
  Future<String?> open() async => toOpen;
}

void main() {
  testWidgets('progress saved to a file loads again on another phone', (
    tester,
  ) async {
    final app = await startApp(tester, profile: (t) => t.muslim = 'yes');
    app.track.done.add('foundations.shahada.1');
    await tester.runAsync(app.track.save);
    final files = FakeFiles();

    await tester.pumpWidget(MaterialApp(home: BackupScreen(files: files)));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Lessons marked as done: 1'), findsOne);
    expect(find.textContaining('whether you said you are Muslim'), findsOne);

    await tester.runAsync(() async {
      await tester.tap(find.text('Save my progress to a file'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(files.saved, contains('learn-islam-progress'));
    expect(files.savedName, startsWith('learn-islam-progress-'));

    // The "new phone" has nothing yet.
    SharedPreferences.setMockInitialValues({});
    files.toOpen = files.saved;
    await tester.runAsync(() async {
      await tester.tap(find.text('Load progress from a file'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.text('Load this progress?'), findsOne);
    expect(find.textContaining('Lessons marked as done: 1'), findsWidgets);
    await tester.runAsync(() async {
      await tester.tap(find.text('Load it'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.text('Progress loaded'), findsOne);
    final p = await tester.runAsync(SharedPreferences.getInstance);
    expect(
      p!.getStringList('profile.v1'),
      contains('done=foundations.shahada.1'),
    );
  });

  testWidgets('a file that is not a progress file is refused with a reason', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'profile.v1': ['muslim=no'],
    });
    final files = FakeFiles()..toOpen = 'just some text';
    await tester.pumpWidget(MaterialApp(home: BackupScreen(files: files)));
    await tester.runAsync(() async {
      await tester.tap(find.text('Load progress from a file'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(
      find.text('This file is not a progress file from this app.'),
      findsOne,
    );
    expect(find.text('Load this progress?'), findsNothing);
    final p = await tester.runAsync(SharedPreferences.getInstance);
    expect(p!.getStringList('profile.v1'), ['muslim=no']);
  });
}
