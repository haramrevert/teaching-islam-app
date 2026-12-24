import 'dart:convert';

/// Stands in for server/leagues: remembers what was sent and answers like it does.
class FakeLeagueServer {
  bool down = false;
  final requests = <(String, String, Object?)>[];
  final secrets = <String>{};

  /// Codes of the groups that exist, and those the learner is in.
  final groups = <String>{};
  final joined = <String>{};

  /// Other people in the league: name, points and league.
  List<(List<int>, int, int)> others = [];
  bool wide = false;

  Future<({int status, Object? body})> call(
    String method,
    Uri url,
    String secret,
    Object? json,
  ) async {
    if (down) throw Exception('No internet');
    requests.add((method, url.path, json));
    secrets.add(secret);
    // Through JSON, as over the network.
    ({int status, Object? body}) answer(int status, [Object? body]) =>
        (status: status, body: jsonDecode(jsonEncode(body)));
    final code = url.pathSegments.last;
    switch ((method, url.pathSegments.first)) {
      case ('POST', 'groups'):
        groups.add('BCDFGHJK');
        joined.add('BCDFGHJK');
        return answer(200, {'code': 'BCDFGHJK'});
      case ('PUT', 'groups') when groups.contains(code):
        joined.add(code);
        return answer(200, {'code': code});
      case ('DELETE', 'groups'):
        joined.remove(code);
        return answer(204);
      case ('DELETE', 'me'):
        joined.clear();
        return answer(204);
      case ('PUT', 'me'):
        final sent = json! as Map<String, dynamic>;
        final me = {
          'name': sent['name'],
          'points': sent['points'],
          'you': true,
        };
        List<Map<String, Object?>> board(List<Map<String, Object?>> rows) {
          rows.sort((a, b) => (b['points']! as int) - (a['points']! as int));
          return [
            for (final (i, row) in rows.indexed) {'place': i + 1, ...row},
          ];
        }
        return answer(200, {
          if (sent['open'] == true) ...{
            'league': sent['league'],
            'wide': wide,
            'board': board([
              {...me, 'league': sent['league']},
              for (final (name, points, league) in others)
                {'name': name, 'points': points, 'league': league},
            ]),
          },
          'groups': [
            for (final c in joined)
              {
                'code': c,
                'board': board([me]),
              },
          ],
        });
      default:
        return answer(404);
    }
  }
}
