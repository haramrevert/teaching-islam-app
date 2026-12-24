import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teaching_islam/features/icons/app_icons.dart';

/// The icon list, the drawings and Android's entries must agree: a missing entry means an
/// icon that cannot be chosen, and none switched on means an app without a way to open it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const res = 'android/app/src/main/res';
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();
  final entries = {
    for (final m in RegExp(
      '<activity-alias(.*?)</activity-alias>',
      dotAll: true,
    ).allMatches(manifest))
      RegExp('android:name="([^"]+)"').firstMatch(m[1]!)![1]!: m[1]!,
  };

  test('every icon has an Android entry that opens the app, and no more', () {
    expect(
      entries.keys.map((n) => n.split('.').last),
      unorderedEquals(appIcons.map((i) => i.entry)),
    );
    for (final i in appIcons) {
      final e = entries.entries
          .singleWhere((e) => e.key.split('.').last == i.entry)
          .value;
      expect(e, contains('android:icon="@mipmap/ic_${i.id}"'));
      expect(e, contains('android:targetActivity=".AppActivity"'));
      expect(e, contains('android:exported="true"'));
      expect(e, contains('android.intent.action.MAIN'));
      expect(e, contains('android.intent.category.LAUNCHER'));
    }
  });

  test('only the first icon is on after installing, under its old name', () {
    final on = entries.entries.where(
      (e) => e.value.contains('android:enabled="true"'),
    );
    // Home screens that have the app from before the choice of icons point to this name.
    expect(on.single.key, '.MainActivity');
    expect(defaultIcon.branchTests, 0);
  });

  test('icon entries that were ever released are still there', () {
    // Add new icons to this list; never take one out (see AndroidManifest.xml).
    expect(
      entries.keys,
      containsAll([
        '.MainActivity',
        for (final id in [
          'star_book_green',
          'star_book_light',
          'woven_star',
          'arch',
          'reed_pen',
          'open_book',
          'many_subjects',
          'learning_path',
          'lamp',
          'golden_star_book',
          'sunburst',
        ])
          '.icon.$id',
      ]),
    );
  });

  test('the app may forget the icon it was opened with', () {
    // Without these two, Android closes the app a second after its icon changes.
    final activity = RegExp('<activity\\s(.*?)>', dotAll: true)
        .allMatches(manifest)
        .map((m) => m[1]!)
        .singleWhere((a) => a.contains('android:name=".AppActivity"'));
    expect(activity, contains('android:relinquishTaskIdentity="true"'));
    expect(activity, contains('android:launchMode="singleTop"'));
  });

  test('every icon has all its pictures', () {
    for (final i in appIcons) {
      for (final path in [
        i.asset,
        '$res/mipmap-xxxhdpi/ic_${i.id}.png',
        '$res/mipmap-anydpi-v26/ic_${i.id}.xml',
        '$res/drawable/ic_${i.id}_front.xml',
        '$res/drawable/ic_${i.id}_single.xml',
      ]) {
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
  });

  test('an icon once earned stays earned', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await AppIconService.bestBranchTests(3), 3);
    expect(await AppIconService.bestBranchTests(0), 3);
  });
}
