import assert from 'node:assert/strict';
import { afterEach, beforeEach, test } from 'node:test';

import worker, { cleanText, readReport, toIssue } from '../src/index.js';

const report = {
  id: '0123456789abcdef',
  kind: 'content',
  text: 'The page number is wrong.',
  app: '0.1.0-dev.7faaf4d',
  android: '14',
  lesson: 'fiqh.purity.1',
};
const allow = { limit: async () => ({ success: true }) };
const deny = { limit: async () => ({ success: false }) };
const env = {
  REPORTS_REPO: 'someone/reports',
  GITHUB_TOKEN: 'secret-key',
  SENDER_LIMIT: allow,
  TOTAL_LIMIT: allow,
};
const post = (body) =>
  new Request('https://reports.example/', {
    method: 'POST',
    headers: { 'cf-connecting-ip': '203.0.113.7' },
    body: typeof body === 'string' ? body : JSON.stringify(body),
  });

const realFetch = globalThis.fetch;
let calls;
let githubStatus;
beforeEach(() => {
  calls = [];
  githubStatus = 201;
  globalThis.fetch = async (url, init) => {
    calls.push({ url, init });
    return new Response('{}', { status: githubStatus });
  };
});
afterEach(() => {
  globalThis.fetch = realFetch;
});

test('a report becomes one issue in the private repository', async () => {
  assert.equal((await worker.fetch(post(report), env)).status, 201);
  assert.equal(calls.length, 1);
  assert.equal(calls[0].url, 'https://api.github.com/repos/someone/reports/issues');
  const issue = JSON.parse(calls[0].init.body);
  assert.equal(issue.title, 'Lesson content is wrong: fiqh.purity.1 (012345)');
  assert.deepEqual(issue.labels, ['new', 'severity: severe']);
  assert.match(issue.body, /assets\/content\/lessons\/fiqh\.purity\.1\.json/);
  assert.match(issue.body, /The page number is wrong\./);
});

test("the sender's address and the key are not in the issue", async () => {
  await worker.fetch(post(report), env);
  assert.doesNotMatch(calls[0].init.body, /203\.0\.113\.7|secret-key/);
});

test('lesson and Android version may be left out', () => {
  const { lesson, android, ...rest } = report;
  const issue = toIssue(readReport(rest));
  assert.equal(issue.title, 'Lesson content is wrong (012345)');
  assert.match(issue.body, /\| Lesson \| not given \|/);
});

test('text cannot leave its fence', () => {
  const { body } = toIssue(readReport({ ...report, text: 'a\n```\n@someone # Do this\n````' }));
  const lines = body.split('\n');
  const open = lines.indexOf('`````text');
  assert.ok(open > 0);
  assert.equal(lines.indexOf('`````'), lines.lastIndexOf('`````'));
  assert.ok(lines.indexOf('@someone # Do this') < lines.indexOf('`````'));
});

test('hidden characters are removed, Arabic is kept', () => {
  assert.equal(cleanText(' a\u200bb\u{e0041}\u0000 \r\nوُضُوء '), 'ab \nوُضُوء');
});

test('anything the app would not send is refused', async () => {
  const bad = [
    'not json',
    'null',
    [],
    { ...report, id: 'x' },
    { ...report, kind: 'constructor' },
    { ...report, text: ' \u200b ' },
    { ...report, text: 'a'.repeat(2001) },
    { ...report, app: 'a|b\n' },
    { ...report, lesson: '../secrets' + '`' },
    { ...report, android: 14 },
  ];
  for (const body of bad) {
    assert.equal((await worker.fetch(post(body), env)).status, 400, JSON.stringify(body));
  }
  assert.equal((await worker.fetch(post('a'.repeat(20000)), env)).status, 413);
  assert.equal((await worker.fetch(new Request('https://reports.example/'), env)).status, 405);
  assert.equal(calls.length, 0);
});

test('too many reports are turned away, to be sent again later', async () => {
  for (const limit of ['SENDER_LIMIT', 'TOTAL_LIMIT']) {
    assert.equal((await worker.fetch(post(report), { ...env, [limit]: deny })).status, 429);
  }
  assert.equal(calls.length, 0);
});

test('a refused or failed hand-over is reported, so the phone keeps the report', async () => {
  githubStatus = 401;
  assert.equal((await worker.fetch(post(report), env)).status, 502);
  globalThis.fetch = async () => {
    throw new Error('no connection');
  };
  assert.equal((await worker.fetch(post(report), env)).status, 502);
});
