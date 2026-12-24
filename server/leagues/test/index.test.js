import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { DatabaseSync } from 'node:sqlite';
import { beforeEach, mock, test } from 'node:test';

import worker, { deleteOld, isThisWeek, leagueFor, readUpdate } from '../src/index.js';

// A real SQLite database behind the few D1 calls the receiver uses.
function database() {
  const db = new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  const prepare = (sql, values = []) => ({
    bind: (...next) => prepare(sql, next),
    all: async () => ({ results: db.prepare(sql).all(...values) }),
    first: async () => db.prepare(sql).get(...values) ?? null,
    run: async () => db.prepare(sql).run(...values),
  });
  return { prepare, batch: (list) => Promise.all(list.map((s) => s.run())), sqlite: db };
}

const allow = { limit: async () => ({ success: true }) };
const deny = { limit: async () => ({ success: false }) };
const WEEK = '2026-12-21';
const WEDNESDAY = Date.parse('2026-12-23T12:00:00Z');
let env;
beforeEach(() => {
  mock.timers.reset();
  mock.timers.enable({ apis: ['Date'], now: WEDNESDAY });
  env = { DB: database(), SENDER_LIMIT: allow, TOTAL_LIMIT: allow };
});

const secret = (n) => n.toString(16).padStart(32, '0');
const call = (n, method, path, body) =>
  worker.fetch(
    new Request(`https://leagues.example${path}`, {
      method,
      headers: { authorization: `Bearer ${secret(n)}` },
      ...(body === undefined ? {} : { body: JSON.stringify(body) }),
    }),
    env,
  );
const update = (over = {}) => ({
  week: WEEK, points: 10, league: 0, name: [1, 2, 3], open: true, ...over,
});
async function put(n, over) {
  const response = await call(n, 'PUT', '/me', update(over));
  assert.equal(response.status, 200);
  return response.json();
}
const count = (table) => env.DB.sqlite.prepare(`SELECT COUNT(*) AS n FROM ${table}`).get().n;

test('points come back as a list, with places and without who is who', async () => {
  await put(1, { points: 30 });
  await put(2, { points: 50, name: [4, 5, 6] });
  const { league, board, groups } = await put(3, { points: 30, name: [7, 8, 9] });
  assert.equal(league, 0);
  assert.deepEqual(groups, []);
  assert.deepEqual(board.map((r) => [r.place, r.points, r.you ?? false]), [
    [1, 50, false], [2, 30, true], [2, 30, false],
  ]);
  assert.deepEqual(Object.keys(board[0]).sort(), ['league', 'name', 'place', 'points']);
});

test('sending again replaces the points and never adds a second row', async () => {
  await put(1, { points: 30 });
  const { board } = await put(1, { points: 45 });
  assert.equal(board.length, 1);
  assert.equal(board[0].points, 45);
});

test('points have a ceiling for the week and for the days so far', () => {
  const points = (now) => readUpdate(update({ points: 99999 }), Date.parse(now)).points;
  assert.equal(points('2026-12-21T01:00:00Z'), 200);
  assert.equal(points('2026-12-22T09:00:00Z'), 400);
  assert.equal(points('2026-12-27T12:00:00Z'), 500);
});

test('only the week it is now somewhere on earth is accepted', () => {
  assert.ok(isThisWeek(WEEK, Date.parse('2026-12-20T10:00:00Z')));
  assert.ok(!isThisWeek(WEEK, Date.parse('2026-12-20T09:59:00Z')));
  assert.ok(isThisWeek(WEEK, Date.parse('2026-12-28T11:59:00Z')));
  assert.ok(!isThisWeek(WEEK, Date.parse('2026-12-28T12:00:00Z')));
  assert.ok(!isThisWeek('2026-12-22', WEDNESDAY));
  assert.ok(!isThisWeek('2026-99-99', WEDNESDAY));
});

test('anything the app could not have sent is refused', async () => {
  const wrong = [
    { points: -1 }, { points: 1.5 }, { points: '5' }, { league: 5 }, { open: 1 },
    { name: [40, 0, 1] }, { name: [0, 0, 0] }, { name: ['a', 'b', 1] }, { name: [1, 2] },
    { week: '2026-12-14' },
  ];
  for (const over of wrong) {
    assert.equal((await call(1, 'PUT', '/me', update(over))).status, 400, JSON.stringify(over));
  }
  for (const body of [null, [], 'x']) {
    assert.equal((await call(1, 'PUT', '/me', body)).status, 400);
  }
  assert.equal(count('entry'), 0);
});

test('a request needs a secret, a known path and room under the limits', async () => {
  const bare = new Request('https://leagues.example/me', { method: 'DELETE' });
  assert.equal((await worker.fetch(bare, env)).status, 401);
  assert.equal((await call(1, 'GET', '/me')).status, 404);
  assert.equal((await call(1, 'PUT', '/groups/lower')).status, 404);
  env.SENDER_LIMIT = deny;
  assert.equal((await call(1, 'PUT', '/me', update())).status, 429);
});

test('the league follows the best of the last four weeks and stays for the week', async () => {
  assert.deepEqual([0, 49, 50, 219, 220, 500].map(leagueFor), [0, 0, 1, 2, 3, 4]);
  const now = (time) => mock.timers.setTime(Date.parse(time));
  now('2026-11-25T12:00:00Z');
  await put(1, { week: '2026-11-23', points: 230 });
  now('2026-12-23T12:00:00Z');
  // The phone claims the lowest league; the server remembers better.
  assert.equal((await put(1, { points: 400 })).league, 3);
  assert.equal((await put(1, { points: 420, league: 4 })).league, 3);
  now('2026-12-30T12:00:00Z');
  assert.equal((await put(1, { week: '2026-12-28', points: 0 })).league, 4);
});

test('a room holds twenty, and a new one shows the room before it too', async () => {
  for (let n = 1; n <= 20; n++) await put(n, { points: n });
  const { board, wide } = await put(21, { points: 21 });
  assert.equal(board.length, 21);
  assert.equal(wide, false);
  for (let n = 22; n <= 25; n++) await put(n, { points: n });
  assert.equal((await put(21, { points: 21 })).board.length, 5);
});

test('a league with few people shows the others too', async () => {
  await put(1, { league: 0 });
  assert.equal((await put(1)).wide, false);
  const { board, wide } = await put(2, { league: 3 });
  assert.equal(wide, true);
  assert.deepEqual(board.map((r) => r.league).sort(), [0, 3]);
});

test('a private group is seen by its members only', async () => {
  await put(1, { open: false });
  const { code } = await (await call(1, 'POST', '/groups')).json();
  assert.match(code, /^[BCDFGHJKMNPQRSTVWXZ2346789]{8}$/);
  assert.equal((await call(2, 'PUT', `/groups/${code}`)).status, 200);
  assert.equal((await call(2, 'PUT', `/groups/${code}`)).status, 200);
  const second = await put(2, { points: 80 });
  assert.equal(second.groups[0].code, code);
  assert.equal(second.groups[0].board.length, 2);
  // The first is in no league, so the second sees only itself there.
  assert.equal(second.board.length, 1);
  const third = await put(3);
  assert.deepEqual(third.groups, []);
  assert.equal(third.board.length, 2);
  assert.equal((await put(1, { open: false })).board, undefined);

  assert.equal((await call(2, 'DELETE', `/groups/${code}`)).status, 204);
  assert.equal((await put(1, { open: false })).groups[0].board.length, 1);
  assert.equal((await call(1, 'DELETE', `/groups/${code}`)).status, 204);
  assert.equal((await call(3, 'PUT', `/groups/${code}`)).status, 404);
});

test('groups have a size, and a learner a number of them', async () => {
  const { code } = await (await call(1, 'POST', '/groups')).json();
  for (let n = 2; n <= 30; n++) await call(n, 'PUT', `/groups/${code}`);
  assert.equal((await call(31, 'PUT', `/groups/${code}`)).status, 409);
  for (let i = 0; i < 5; i++) assert.equal((await call(40, 'POST', '/groups')).status, 200);
  assert.equal((await call(40, 'POST', '/groups')).status, 409);
});

test('leaving the league, or everything', async () => {
  await put(1);
  await put(2);
  await call(1, 'POST', '/groups');
  assert.equal((await put(1, { open: false })).league, undefined);
  assert.equal((await put(2)).board.length, 1);
  assert.equal((await call(1, 'DELETE', '/me')).status, 204);
  assert.equal(count('entry'), 1);
  assert.equal(count('membership'), 0);
});

test('data is gone about five weeks after the last visit', async () => {
  await put(1);
  await call(1, 'POST', '/groups');
  await deleteOld(env.DB, Date.parse('2027-01-24T03:17:00Z'));
  assert.equal(count('entry'), 1);
  await deleteOld(env.DB, Date.parse('2027-01-26T03:17:00Z'));
  assert.equal(count('entry') + count('membership'), 0);
});
