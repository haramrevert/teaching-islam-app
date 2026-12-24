import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/features/update/update_service.dart';

/// A GitHub release as the releases list returns it.
Map<String, Object?> build(int n, {required bool test}) => {
  'tag_name': 'build-$n',
  'name': 'Build $n',
  'body': '',
  'prerelease': test,
  'assets': [
    {
      'name': 'learn-islam-build$n.apk',
      'browser_download_url': 'https://example.org/$n.apk',
      'size': 10,
      'digest': 'sha256:ABC123',
    },
  ],
};

void main() {
  final releases = [
    build(30, test: true),
    build(29, test: true),
    build(27, test: false),
    build(25, test: false),
  ];

  test('everyone gets only approved builds', () {
    final u = pickNewestBuild(releases, 20);
    expect(u?.build, 27);
    expect(u?.testBuild, isFalse);
  });

  test('with test versions on, the newest build of any kind', () {
    final u = pickNewestBuild(releases, 20, testBuilds: true);
    expect(u?.build, 30);
    expect(u?.testBuild, isTrue);
  });

  test('leaving test versions never offers an older build', () {
    // On test build 29, the newest approved build (27) is older: nothing is offered.
    expect(pickNewestBuild(releases, 29), isNull);
    // Once a newer build is approved, it is offered.
    expect(
      pickNewestBuild([build(31, test: false), ...releases], 29)?.build,
      31,
    );
  });

  test('an approved build is offered as approved, not as a test version', () {
    final u = pickNewestBuild(releases, 26, testBuilds: true);
    expect(u?.build, 30);
    expect(
      pickNewestBuild(releases.sublist(2), 26, testBuilds: true)?.testBuild,
      isFalse,
    );
  });

  test('keeps the checksum from GitHub and names the file after the build', () {
    final u = pickNewestBuild(releases, 20);
    expect(u?.sha256, 'abc123');
    expect(u?.fileName, 'learn-islam-build27.apk');
  });
}
