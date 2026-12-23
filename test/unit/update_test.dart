import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/features/update/update_service.dart';

Map<String, Object?> release(
  String tag, {
  bool apk = true,
  bool draft = false,
}) => {
  'tag_name': tag,
  'name': 'Build ${tag.replaceAll('build-', '')}',
  'body': 'Notes for $tag',
  'draft': draft,
  'assets': [
    if (apk)
      {
        'name': 'learn-islam-$tag.apk',
        'browser_download_url': 'https://example.org/$tag.apk',
        'size': 1000,
      },
  ],
};

void main() {
  test('picks the newest build newer than the installed one', () {
    final u = pickNewestBuild([
      release('build-12'),
      release('v0.1.0'),
      release('build-15'),
      release('build-14'),
    ], 12);
    expect(u?.build, 15);
    expect(u?.apkUrl, 'https://example.org/build-15.apk');
    expect(u?.title, 'Build 15');
    expect(u?.notes, 'Notes for build-15');
  });

  test('offers nothing when the installed build is the newest', () {
    expect(
      pickNewestBuild([release('build-12'), release('build-9')], 12),
      isNull,
    );
  });

  test('skips drafts, releases without an APK and odd answers', () {
    expect(
      pickNewestBuild([
        release('build-20', draft: true),
        release('build-19', apk: false),
        release('build-18'),
      ], 1)?.build,
      18,
    );
    expect(pickNewestBuild({'message': 'rate limited'}, 1), isNull);
    expect(pickNewestBuild(null, 1), isNull);
  });
}
