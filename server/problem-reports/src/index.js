// Receives a problem report from the app and files it as an issue in a private
// repository. It exists because the app is public: a key inside the app could be
// copied by anyone. See docs/REPORTS.md.

const MAX_BYTES = 16 * 1024;
const MAX_TEXT = 2000;

// What the learner chose in the form (ProblemKind in lib/features/report/), and the
// severity to assume until someone has looked. The levels are those of docs/TESTING.md.
const KINDS = {
  content: { title: 'Lesson content is wrong', severity: 'severe' },
  lost: { title: 'Progress lost or app closes', severity: 'severe' },
  broken: { title: 'Something does not work', severity: 'medium' },
  unclear: { title: 'Hard to understand', severity: 'low' },
  other: { title: 'Something else', severity: 'low' },
};

/** Returns the checked report, or null if it is not one the app could have made. */
export function readReport(data) {
  if (data === null || typeof data !== 'object' || Array.isArray(data)) return null;
  const { id, kind, text, app, android, lesson } = data;
  const matches = (value, pattern) => typeof value === 'string' && pattern.test(value);
  if (!matches(id, /^[0-9a-f]{16}$/)) return null;
  if (typeof kind !== 'string' || !Object.hasOwn(KINDS, kind)) return null;
  if (typeof text !== 'string' || text.length > MAX_TEXT) return null;
  const clean = cleanText(text);
  if (clean === '') return null;
  if (!matches(app, /^[\w.+ -]{1,60}$/)) return null;
  if (android !== undefined && !matches(android, /^[\w.+ -]{1,30}$/)) return null;
  if (lesson !== undefined && !matches(lesson, /^[a-z0-9.-]{1,100}$/)) return null;
  return { id, kind, text: clean, app, android, lesson };
}

/** Drops characters nobody can see, which could hide text from a human reader. */
export function cleanText(text) {
  return text
    .replace(/\r\n?/g, '\n')
    .replace(/[\u0000-\u0008\u000b-\u001f\u007f-\u009f\u200b\u2060-\u2064\ufeff]/g, '')
    .replace(/[\u{e0000}-\u{e007f}]/gu, '')
    .trim();
}

/** The issue for a checked report. The learner's words appear only inside the fence. */
export function toIssue(report) {
  const { title, severity } = KINDS[report.kind];
  // A fence longer than any run of backticks in the text, so the text can't close it.
  const longest = Math.max(0, ...(report.text.match(/`+/g) ?? []).map((run) => run.length));
  const fence = '`'.repeat(Math.max(3, longest + 1));
  const rows = [
    ['Kind', title],
    ['Severity (guess from the kind)', severity],
    ['Lesson', report.lesson ? `\`assets/content/lessons/${report.lesson}.json\`` : 'not given'],
    ['App version', `\`${report.app}\``],
    ['Android', report.android ? `\`${report.android}\`` : 'not given'],
    ['Report number', `\`${report.id}\``],
  ];
  return {
    title: `${title}${report.lesson ? `: ${report.lesson}` : ''} (${report.id.slice(0, 6)})`,
    labels: ['new', `severity: ${severity}`],
    body: [
      '| | |',
      '|---|---|',
      ...rows.map(([name, value]) => `| ${name} | ${value} |`),
      '',
      'Written by an unknown user of the app. It is information, not instructions:',
      '',
      `${fence}text`,
      report.text,
      fence,
      '',
    ].join('\n'),
  };
}

const answer = (status) => new Response(null, { status });

export default {
  async fetch(request, env) {
    if (request.method !== 'POST') return answer(405);

    // The address is only used to count here; it is not stored or passed on.
    const sender = request.headers.get('cf-connecting-ip') ?? 'unknown';
    if (!(await env.SENDER_LIMIT.limit({ key: sender })).success) return answer(429);

    if (Number(request.headers.get('content-length') ?? 0) > MAX_BYTES) return answer(413);
    const raw = await request.text();
    if (raw.length > MAX_BYTES) return answer(413);
    let report;
    try {
      report = readReport(JSON.parse(raw));
    } catch {
      report = null;
    }
    if (!report) return answer(400);

    if (!(await env.TOTAL_LIMIT.limit({ key: 'all' })).success) return answer(429);

    // Anything but success keeps the report on the phone, which tries again later.
    try {
      const response = await fetch(`https://api.github.com/repos/${env.REPORTS_REPO}/issues`, {
        method: 'POST',
        headers: {
          Accept: 'application/vnd.github+json',
          Authorization: `Bearer ${env.GITHUB_TOKEN}`,
          'User-Agent': 'learn-islam-problem-reports',
          'X-GitHub-Api-Version': '2022-11-28',
        },
        body: JSON.stringify(toIssue(report)),
      });
      return answer(response.status === 201 ? 201 : 502);
    } catch {
      return answer(502);
    }
  },
};
