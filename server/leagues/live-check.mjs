// Asks the server that is online whether it works: makes a private group, looks at it and
// deletes everything again. It never joins a league, so no learner meets it in a list.
import assert from 'node:assert/strict';

const base = 'https://leagues.learn-islam.workers.dev';
const secret = Buffer.from(crypto.getRandomValues(new Uint8Array(16))).toString('hex');
const call = (method, path, body) =>
  fetch(base + path, {
    method,
    headers: { authorization: `Bearer ${secret}`, 'content-type': 'application/json' },
    body: body && JSON.stringify(body),
  });

const today = new Date();
const daysSinceMonday = (today.getUTCDay() + 6) % 7;
const week = new Date(today - daysSinceMonday * 24 * 3600_000).toISOString().slice(0, 10);

assert.equal((await fetch(`${base}/me`, { method: 'PUT' })).status, 401);
try {
  const made = await call('POST', '/groups');
  assert.equal(made.status, 200);
  const { code } = await made.json();
  const sent = { week, points: 7, league: 0, name: [0, 0, 1], open: false };
  const answer = await call('PUT', '/me', sent);
  assert.equal(answer.status, 200);
  assert.deepEqual(await answer.json(), {
    groups: [{ code, board: [{ place: 1, name: [0, 0, 1], points: 7, you: true }] }],
  });
} finally {
  assert.equal((await call('DELETE', '/me')).status, 204);
}
console.log('The league server is online and works.');
