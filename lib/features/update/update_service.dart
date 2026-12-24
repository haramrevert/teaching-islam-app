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
    this.sha256,
  });

  final int build;
  final String title;
  final String notes;
  final String apkUrl;

  /// In bytes; 0 if GitHub did not say.
  final int size;

  /// A test version: built from `main` but not yet approved for everyone.
  final bool testBuild;

  /// The APK's SHA-256 as GitHub reports it (lowercase hex), or null if it did not.
  final String? sha256;

  /// The file name on the phone, the same as on GitHub: one name per build.
  String get fileName => 'learn-islam-build$build.apk';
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
        final digest = a['digest'];
        best = AvailableUpdate(
          build: build,
          title: r['name'] is String ? r['name'] as String : 'Build $build',
          notes: r['body'] is String ? (r['body'] as String).trim() : '',
          apkUrl: url,
          size: size is int ? size : 0,
          testBuild: isTest,
          sha256: digest is String && digest.startsWith('sha256:')
              ? digest.substring(7).toLowerCase()
              : null,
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

  /// The build number in an update file's name, or null for other files.
  static int? buildOfFile(String name) {
    final m = RegExp(r'^learn-islam-build(\d+)\.apk(\.part)?$')
        .firstMatch(name);
    return m == null ? null : int.parse(m.group(1)!);
  }

  /// Deletes downloaded updates for this build or older: they are installed, or
  /// were overtaken. Runs at every launch on Android.
  static Future<void> removeInstalledUpdates() async {
    if (!supported) return;
    try {
      final dirPath = await _channel.invokeMethod<String>('updateDir');
      await for (final f in Directory(dirPath!).list()) {
        final build = buildOfFile(f.uri.pathSegments.last);
        if (build == null || build <= currentBuild) {
          await f.delete(recursive: true);
        }
      }
    } on Object {
      // A leftover file only costs space; never stop the app over it.
    }
  }

  /// Whether [file] is the whole of [update]: the right size and, where GitHub
  /// gave one, the right checksum.
  static Future<bool> isComplete(File file, AvailableUpdate update) async {
    if (!await file.exists()) return false;
    if (update.size > 0 && await file.length() != update.size) return false;
    if (update.sha256 == null) return true;
    final String? hash;
    try {
      hash = await _channel.invokeMethod<String>('sha256', {'path': file.path});
    } on PlatformException {
      // Could not read the file to hash it: download it again.
      return false;
    } on MissingPluginException {
      return true;
    }
    // No answer means this Android side cannot hash; the size check stands.
    // (Android also refuses an APK that is not signed with the app's key.)
    return hash == null || hash.toLowerCase() == update.sha256;
  }

  /// Gets the APK into the app's cache and returns its path. An earlier complete
  /// download of the same build is used as it is; a cut-off one is continued.
  /// Files of other builds are deleted. [onProgress] gets a value from 0 to 1
  /// (or null while the size is unknown).
  static Future<String> download(
    AvailableUpdate update,
    void Function(double? progress) onProgress,
  ) {
    // If the learner closes the box and starts again, join the download that is
    // still running instead of writing the same file twice.
    final running = _running;
    if (running != null && _runningBuild == update.build) {
      _progressListeners.add(onProgress);
      return running;
    }
    _progressListeners = [onProgress];
    _runningBuild = update.build;
    final job = _download(update, (p) {
      for (final listener in List.of(_progressListeners)) {
        listener(p);
      }
    });
    _running = job;
    return job.whenComplete(() {
      if (identical(_running, job)) {
        _running = null;
        _runningBuild = null;
      }
    });
  }

  static Future<String>? _running;
  static int? _runningBuild;
  static List<void Function(double?)> _progressListeners = [];

  static Future<String> _download(
    AvailableUpdate update,
    void Function(double? progress) onProgress,
  ) async {
    final dirPath = await _channel.invokeMethod<String>('updateDir');
    final dir = Directory(dirPath!);
    final target = File('${dir.path}/${update.fileName}');
    final part = File('${target.path}.part');
    await for (final f in dir.list()) {
      if (f.path != target.path && f.path != part.path) {
        await f.delete(recursive: true);
      }
    }
    if (await target.exists()) {
      if (await isComplete(target, update)) {
        onProgress(1);
        return target.path;
      }
      await target.delete();
    }
    await _fetch(update, part, onProgress);
    if (!await isComplete(part, update)) {
      await part.delete();
      throw const HttpException('The download was damaged');
    }
    await part.rename(target.path);
    return target.path;
  }

  /// Downloads into [part], continuing from what is already there when the
  /// server allows it.
  static Future<void> _fetch(
    AvailableUpdate update,
    File part,
    void Function(double? progress) onProgress,
  ) async {
    var have = await part.exists() ? await part.length() : 0;
    if (update.size > 0 && have >= update.size) {
      if (have == update.size) return;
      await part.delete();
      have = 0;
    }
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..userAgent = 'learn-islam-app';
    try {
      final request = await client.getUrl(Uri.parse(update.apkUrl));
      if (have > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$have-');
      }
      final response = await request.close();
      final resumed = response.statusCode == HttpStatus.partialContent;
      if (!resumed && response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        if (have > 0 &&
            response.statusCode == HttpStatus.requestedRangeNotSatisfiable) {
          // The saved part does not fit this file: start again.
          await part.delete();
          return await _fetch(update, part, onProgress);
        }
        throw HttpException('Download failed (${response.statusCode})');
      }
      var received = resumed ? have : 0;
      final length = response.contentLength;
      final total = update.size > 0
          ? update.size
          : (length > 0 ? received + length : 0);
      final sink = part.openWrite(
        mode: resumed ? FileMode.append : FileMode.write,
      );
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
        // Kept, so the next try continues from here.
        throw const HttpException('The download was cut off');
      }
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
