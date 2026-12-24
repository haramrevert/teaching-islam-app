import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/game_store.dart';
import '../game/rhythm.dart';
import '../update/update_service.dart';
import 'league.dart';

/// Where lists are kept: the server in server/leagues. Not a secret. While it is empty the
/// app only compares the learner with their own earlier weeks.
const _leagueUrl = String.fromEnvironment('LEAGUE_URL');

/// Sends one request and returns the status and the decoded answer. Throws without internet.
typedef LeagueCall = Future<({int status, Object? body})> Function(
  String method,
  Uri url,
  String secret,
  Object? json,
);

/// What came of something that needs the server. After [later] it holds on this phone, and
/// the server hears of it as soon as it can be reached. After the ones below, nothing changed.
enum LeagueResult { done, later, noConnection, unknownCode, full, failed }

/// Whether and as whom the learner takes part, and the latest lists.
///
/// Nothing is sent before the learner joins a league or a group. What is sent then:
/// a random secret, the made-up name, this week's points and the league.
class LeagueStore extends ChangeNotifier {
  LeagueStore({
    this._url = _leagueUrl,
    this._call = _http,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const _key = 'leagues.v1';

  final String _url;
  final LeagueCall _call;
  final DateTime Function() _clock;

  /// Known only to this phone and, as a hash, to the server. Whoever has it is this learner.
  String? _secret;
  Nickname _name = Nickname.random();
  bool _open = false;
  List<String> _groups = [];

  /// Secrets whose data is still to be deleted, because there was no internet.
  List<String> _leaving = [];
  Standings? _standings;
  bool _offline = false;
  bool _testBuilds = false;
  Future<void>? _loaded;

  /// The current request; the next one starts after it.
  Future<void> _last = Future.value();

  DateTime get now => _clock();

  /// Whether other learners can be compared with at all.
  bool get online => _url.isNotEmpty;

  /// Leagues are being tried out: only test versions offer them, and whoever takes part
  /// keeps them.
  bool get offered => currentBuild == 0 || _testBuilds || joined;

  bool get joined => _open || _groups.isNotEmpty;

  /// Whether the learner is in the league, and not only in private groups.
  bool get open => _open;
  Nickname get name => _name;
  List<String> get groups => List.unmodifiable(_groups);

  /// The latest lists of this run of the app; null before the first answer.
  Standings? get standings => _standings;

  /// Whether the last try did not reach the server.
  bool get offline => _offline;

  /// Reads what was saved, once, and whether the learner gets test versions, every time.
  Future<void> load() async {
    await (_loaded ??= _load());
    final testBuilds = await UpdateService.testBuildsEnabled();
    if (testBuilds == _testBuilds) return;
    _testBuilds = testBuilds;
    notifyListeners();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    try {
      final j = jsonDecode(p.getString(_key) ?? '{}') as Map<String, dynamic>;
      // Read before anything is kept, so a damaged save is all or nothing.
      final name = j['name'] == null ? _name : Nickname.fromJson(j['name']);
      final groups = ((j['groups'] as List?) ?? const []).cast<String>();
      final leaving = ((j['leaving'] as List?) ?? const []).cast<String>();
      final secret = j['secret'] as String?;
      final open = j['open'] == true;
      _groups = groups.toList();
      _leaving = leaving.toList();
      _name = name;
      _secret = secret;
      _open = open;
    } on Object {
      // Not taking part is the safe reading; the server forgets by itself.
    }
    notifyListeners();
  }

  Future<void> _save() async {
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode({
        'secret': _secret,
        'name': _name.toJson(),
        'open': _open,
        'groups': _groups,
        'leaving': _leaving,
      }),
    );
  }

  Future<T> _inTurn<T>(Future<T> Function() work) {
    final result = _last.then((_) => load()).then((_) => work());
    _last = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Sends this week's points and fetches the lists, if the learner takes part.
  Future<void> sync(GameStore game) => _inTurn(() async {
    if (!online) return;
    await _finishLeaving();
    if (joined) await _update(game);
  });

  Future<LeagueResult> joinLeague(GameStore game) => _inTurn(() async {
    _open = true;
    return _update(game);
  });

  /// Leaves the league. Private groups stay.
  Future<LeagueResult> leaveLeague(GameStore game) => _inTurn(() async {
    _open = false;
    return _groups.isEmpty ? _forgetMe() : _update(game);
  });

  /// Another made-up name.
  Future<LeagueResult> rename(GameStore game) => _inTurn(() async {
    _name = Nickname.random();
    if (joined) return _update(game);
    await _save();
    return LeagueResult.done;
  });

  Future<LeagueResult> createGroup(GameStore game) =>
      _inTurn(() => _enterGroup('POST', '/groups', game));

  Future<LeagueResult> joinGroup(String code, GameStore game) => _inTurn(() {
    final clean = cleanCode(code);
    return clean.length != 8
        ? Future.value(LeagueResult.unknownCode)
        : _enterGroup('PUT', '/groups/$clean', game);
  });

  /// A code as people type it: small letters, spaces and dashes are fine.
  static String cleanCode(String text) =>
      text.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  Future<LeagueResult> _enterGroup(
    String method,
    String path,
    GameStore game,
  ) async {
    final reply = await _ask(method, path);
    if (reply == null) return LeagueResult.noConnection;
    if (reply.status == 404) return LeagueResult.unknownCode;
    if (reply.status == 409) return LeagueResult.full;
    if (reply.status != 200) return LeagueResult.failed;
    final code = (reply.body! as Map)['code'] as String;
    if (!_groups.contains(code)) _groups.add(code);
    return _update(game);
  }

  /// Leaves a group. Without internet the learner is still in it.
  Future<LeagueResult> leaveGroup(String code, GameStore game) =>
      _inTurn(() async {
        final reply = await _ask('DELETE', '/groups/$code');
        if (reply == null) return LeagueResult.noConnection;
        if (reply.status != 204) return LeagueResult.failed;
        _groups.remove(code);
        await (joined ? _update(game) : _forgetMe());
        return LeagueResult.done;
      });

  /// Leaves everything and deletes what the server knows, now or when there is internet.
  Future<LeagueResult> leaveAll() => _inTurn(_forgetMe);

  Future<LeagueResult> _forgetMe() async {
    if (_secret case final secret?) _leaving.add(secret);
    _secret = null;
    _open = false;
    _groups = [];
    _standings = null;
    _offline = false;
    // A new name as well, so that nobody recognises the learner if they come back.
    _name = Nickname.random();
    await _save();
    await _finishLeaving();
    return _leaving.isEmpty ? LeagueResult.done : LeagueResult.later;
  }

  Future<void> _finishLeaving() async {
    for (final secret in _leaving.toList()) {
      final reply = await _ask('DELETE', '/me', secret: secret);
      if (reply?.status != 204) return;
      _leaving.remove(secret);
      await _save();
    }
  }

  Future<LeagueResult> _update(GameStore game) async {
    _secret ??= _newSecret();
    await _save();
    final weeks = LeagueWeeks(game, now);
    final reply = await _ask(
      'PUT',
      '/me',
      json: {
        'week': dayKey(mondayOf(now)),
        'points': weeks.points(),
        'league': weeks.league.index,
        'name': _name.toJson(),
        'open': _open,
      },
    );
    _offline = reply == null;
    if (reply != null && reply.status == 200) {
      try {
        _standings = Standings.fromJson(reply.body! as Map<String, dynamic>);
        // A phone set up from a backup, or a group that no longer exists.
        _groups = _standings!.groups.keys.toList();
        await _save();
        return LeagueResult.done;
      } on Object {
        // An answer this version of the app cannot read: keep the lists it has.
      }
    }
    notifyListeners();
    return reply == null ? LeagueResult.later : LeagueResult.failed;
  }

  /// Null when the server was not reached.
  Future<({int status, Object? body})?> _ask(
    String method,
    String path, {
    String? secret,
    Object? json,
  }) async {
    try {
      return await _call(
        method,
        Uri.parse(_url).replace(path: path),
        secret ?? (_secret ??= _newSecret()),
        json,
      );
    } on Object {
      return null;
    }
  }

  static String _newSecret() {
    final random = Random.secure();
    return [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }

  static Future<({int status, Object? body})> _http(
    String method,
    Uri url,
    String secret,
    Object? json,
  ) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..userAgent = 'learn-islam-app';
    try {
      return await () async {
        final request = await client.openUrl(method, url);
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $secret');
        if (json != null) {
          request.headers.contentType = ContentType.json;
          request.write(jsonEncode(json));
        }
        final response = await request.close();
        final body = await response.transform(utf8.decoder).join();
        return (
          status: response.statusCode,
          body: response.statusCode == 200 ? jsonDecode(body) : null,
        );
      }().timeout(const Duration(seconds: 20));
    } finally {
      client.close(force: true);
    }
  }
}

/// The app's one league store. Tests replace it.
LeagueStore leagueStore = LeagueStore();
