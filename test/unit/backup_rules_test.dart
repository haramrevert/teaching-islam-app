import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The learner's choices can reveal their religion, so Android may copy them to a Google
/// account only when encrypted. tool/e2e/backup.sh checks the same on a real Android.
void main() {
  String read(String path) =>
      File('android/app/src/main/$path')
          .readAsStringSync()
          .replaceAll(RegExp('<!--.*?-->', dotAll: true), '');

  test('the app uses both sets of backup rules', () {
    final manifest = read('AndroidManifest.xml');
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
  });

  test('no copy to a Google account without encryption', () {
    expect(
      read('res/xml/data_extraction_rules.xml'),
      contains('<cloud-backup disableIfNoEncryptionCapabilities="true">'),
    );
    final includes = RegExp('<include[^>]*>')
        .allMatches(read('res/xml/backup_rules.xml'))
        .map((m) => m[0]!);
    expect(includes, isNotEmpty);
    for (final include in includes) {
      expect(include, contains('requireFlags='), reason: include);
    }
  });
}
