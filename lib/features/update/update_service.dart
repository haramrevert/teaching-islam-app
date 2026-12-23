import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where new versions are published: every signed build of `main` becomes a
/// GitHub pre-release tagged `build-N` with one APK (see .github/workflows/build.yml).
/// A pre-release is a test version. Once the owner approves it (the "Approve a
/// build" workflow), it stops being a pre-release and everyone is offered it.
const _releasesUrl =
    'https://api.github.com/repos/haramrevert/teaching-islam-app/releases?per_page=30';

/// The build number of this APK, set by the build (`--dart-define=APP_BUILD`).
/// 0 for local and test builds, which never offer updates.
const currentBuild = int.fromEnvironment('APP_BUILD');

/// A newer build found on GitHub.
class AvailableUpdate {
  const AvailableUpdate({
    required this.build,
    required this.title,
    required this.notes,
    required this.apkUrl,
    required this.size,
    this.testBuild = false,
  });

  final int build;
  final String title;
  final String notes;
  final String apkUrl;

  /// In bytes; 0 if GitHub did not say.
  final int size;

  /// A test version: built from `main` but not yet approved for everyone.
  final bool testBuild;
}

/// Picks the newest `build-N` release with an APK that is newer than [current].
/// [releases] is GitHub's JSON list of releases. Only approved builds count,
/// unless [testBuilds] is on. Never offers an older build than [current]: Android
/// refuses to install one, so someone who leaves test versions waits for the next
/// approved build that is newer than what they have.
AvailableUpdate? pickNewestBuild(
  Object? releases,
  int current, {
  bool testBuilds = false,
}) {
  if (releases is! List) return null;
  AvailableUpdate? best;
  for (final r in releases) {
    if (r is! Map) continue;
    if (r['draft'] == true) continue;
    final isTest = r['prerelease'] == true;
    if (isTest && !testBuilds) continue;
    final tag = r['tag_name'];
    if (tag is! String) continue;
    final match = RegExp(r'^build-(\d+)$').firstMatch(tag);
    if (match == null) continue;
    final build = int.parse(match.group(1)!);
    if (build <= current || (best != null && build <= best.build)) continue;
    final assets = r['assets'];
    if (assets is! List) continue;
    for (final a in assets) {
      if (a is! Map) continue;
      final name = a['name'];
      final url = a['browser_download_url'];
      if (name is String && name.endsWith('.apk') && url is String) {
        final size = a['size'];
        best = AvailableUpdate(
          build: build,
          title: r['name'] is String ? r['name'] as String : 'Build $build',
          notes: r['body'] is String ? (r['body'] as String).trim() : '',
          apkUrl: url,
          size: size is int ? size : 0,
          testBuild: isTest,
        );
        break;
      }
    }
  }
  return best;
}

/// Checks GitHub for a newer build, downloads it and hands it to Android's installer.
class UpdateService {
  static const _channel = MethodChannel('org.teachingislam/updates');
  static const _lastCheckKey = 'updates.lastCheck';
  static const _autoKey = 'updates.auto';
  static const _testKey = 'updates.testBuilds';

  /// How long to wait between automatic checks: short enough that an urgent fix
  /// reaches phones the same day, and one small request to GitHub per check.
  static const _checkEvery = Duration(hours: 4);

  /// True on Android builds made by the build workflow.
  static bool get supported => currentBuild > 0 && Platform.isAndroid;

  /// Whether the app looks for updates by itself (at most every 4 hours). On by default.
  static Future<bool> autoCheckEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_autoKey) ?? true;

  static Future<void> setAutoCheck(bool on) async =>
      (await SharedPreferences.getInstance()).setBool(_autoKey, on);

  /// Whether this phone also gets test versions (not yet approved). Off by default.
  static Future<bool> testBuildsEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_testKey) ?? false;

  static Future<void> setTestBuilds(bool on) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_testKey, on);
    // Look again at the next launch instead of waiting a day.
    await prefs.remove(_lastCheckKey);
  }

  /// Looks for an update if automatic checks are on and the last look was over 4
  /// hours ago. Returns null when there is none, or on any error (no internet).
  static Future<AvailableUpdate?> autoCheck() async {
    if (!supported || !await autoCheckEnabled()) return null;
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    final last = prefs.getInt(_lastCheckKey) ?? 0;
    if (now - last < _checkEvery.inMilliseconds) return null;
    try {
      final update = await check();
      await prefs.setInt(_lastCheckKey, now);
      return update;
    } on Object {
      return null;
    }
  }

  /// Asks GitHub for the newest build. Throws when GitHub can't be reached.
  static Future<AvailableUpdate?> check() async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..userAgent = 'learn-islam-app';
    try {
      final request = await client.getUrl(Uri.parse(_releasesUrl));
      request.headers.set('Accept', 'application/vnd.github+json');
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      if (response.statusCode != 200) {
        await response.drain<void>();
        throw HttpException('GitHub answered ${response.statusCode}');
      }
      final body = await response.transform(utf8.decoder).join();
      return pickNewestBuild(
        jsonDecode(body),
        currentBuild,
        testBuilds: await testBuildsEnabled(),
      );
    } finally {
      client.close();
    }
  }

  /// Downloads the APK into the app's cache, replacing any earlier download.
  /// [onProgress] gets a value from 0 to 1 (or null while the size is unknown).
  static Future<String> download(
    AvailableUpdate update,
    void Function(double? progress) onProgress,
  ) async {
    final dirPath = await _channel.invokeMethod<String>('updateDir');
    final dir = Directory(dirPath!);
    await for (final old in dir.list()) {
      await old.delete(recursive: true);
    }
    final target = File('${dir.path}/learn-islam-build${update.build}.apk');
    final part = File('${target.path}.part');
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..userAgent = 'learn-islam-app';
    try {
      final request = await client.getUrl(Uri.parse(update.apkUrl));
      final response = await request.close();
      if (response.statusCode != 200) {
        await response.drain<void>();
        throw HttpException('Download failed (${response.statusCode})');
      }
      final total = response.contentLength > 0
          ? response.contentLength
          : update.size;
      var received = 0;
      final sink = part.openWrite();
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          received += chunk.length;
          onProgress(total > 0 ? received / total : null);
        }
      } finally {
        await sink.close();
      }
      if (total > 0 && received != total) {
        throw const HttpException('The download was cut off');
      }
      await part.rename(target.path);
      return target.path;
    } finally {
      client.close();
    }
  }

  /// Whether Android lets this app install updates (asked once, in system settings).
  static Future<bool> canInstall() async =>
      await _channel.invokeMethod<bool>('canInstall') ?? false;

  /// Opens the system page "Install unknown apps" for this app.
  static Future<void> openInstallSettings() =>
      _channel.invokeMethod<void>('openInstallSettings');

  /// Opens Android's installer for a downloaded APK. Android asks the learner to confirm.
  static Future<void> install(String path) =>
      _channel.invokeMethod<void>('install', {'path': path});
}
