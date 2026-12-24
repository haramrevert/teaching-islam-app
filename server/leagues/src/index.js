// The weekly leagues and private groups of the app. The phone sends a made-up name and the
// points of this week; it gets back the list it belongs to. See docs/LEAGUES.md.
//
// The app is public, so anyone can send made-up points. What limits that: a ceiling for
// points, leagues worked out here from earlier weeks, and nothing to win.

const HOUR = 3600_000;
const DAY = 24 * HOUR;

// These have twins in lib/features/leagues/league.dart; a test there compares them.
export const WEEK_CAP = 500;
export const LEAGUE_FROM = [0, 50, 120, 220, 350];
export const NAME_WORDS = 40;

const DAY_CAP = 200;
const ROOM_SIZE = 20;
const FEW = 5;
const GROUP_SIZE = 30;
const MAX_GROUPS = 5;
const KEEP_WEEKS = 5;

// No vowels, so that a code never spells a word, and nothing that looks alike.
const CODE_LETTERS = 'BCDFGHJKMNPQRSTVWXZ2346789';
const CODE = new RegExp(`^[${CODE_LETTERS}]{8}$`);

const monday = (week) => Date.parse(`${week}T00:00:00Z`);
const weekKey = (time) => new Date(time).toISOString().slice(0, 10);

/** The Monday `weeks` weeks before `week`. */
export const weeksBefore = (week, weeks) => weekKey(monday(week) - weeks * 7 * DAY);

/** Whether it is `week` somewhere on earth right now; weeks start on Monday. */
export function isThisWeek(week, now) {
  if (typeof week !== 'string' || !/^\d{4}-\d\d-\d\d$/.test(week)) return false;
  const start = monday(week);
  if (Number.isNaN(start) || new Date(start).getUTCDay() !== 1) return false;
  return now >= start - 14 * HOUR && now < start + 7 * DAY + 12 * HOUR;
}

export const leagueFor = (points) => LEAGUE_FROM.findLastIndex((from) => points >= from);

/** Returns what the phone sent in a safe form, or null if the app could not have sent it. */
export function readUpdate(data, now) {
  if (data === null || typeof data !== 'object' || Array.isArray(data)) return null;
  const { week, points, league, name, open } = data;
  const whole = (value, min, max) => Number.isInteger(value) && value >= min && value <= max;
  if (!isThisWeek(week, now)) return null;
  if (!whole(points, 0, 1_000_000)) return null;
  if (!whole(league, 0, LEAGUE_FROM.length - 1)) return null;
  if (typeof open !== 'boolean') return null;
  if (!Array.isArray(name) || name.length !== 3) return null;
  if (!whole(name[0], 0, NAME_WORDS - 1) || !whole(name[1], 0, NAME_WORDS - 1)) return null;
  if (!whole(name[2], 1, 99)) return null;
  const daysSoFar = Math.floor((now + 14 * HOUR - monday(week)) / DAY) + 1;
  return {
    week,
    points: Math.min(points, WEEK_CAP, DAY_CAP * daysSoFar),
    league,
    name: name.join('.'),
    open,
  };
}

/**
 * Rows with their place; equal points share a place, and the learner comes first among
 * equals. Never contains who `member` is.
 */
export function toBoard(rows, member) {
  const isMe = (row) => Number(row.member === member);
  const sorted = [...rows].sort((a, b) => b.points - a.points || isMe(b) - isMe(a));
  return sorted.map((row) => ({
    place: sorted.findIndex((other) => other.points === row.points) + 1,
    name: row.name.split('.').map(Number),
    points: row.points,
    ...(row.league === null || row.league === undefined ? {} : { league: row.league }),
    ...(isMe(row) ? { you: true } : {}),
  }));
}

/** Saves this week's points and returns the learner's league and lists. */
async function update(db, member, sent) {
  const { results: earlier } = await db
    .prepare('SELECT week, name, points, league, room FROM entry WHERE member = ?')
    .bind(member)
    .all();
  const saved = earlier.find((row) => row.week === sent.week);
  let { league, room } = saved ?? { league: null, room: null };
  if (!sent.open) {
    league = room = null;
  } else if (league === null) {
    // Fixed for the week. The phone knows weeks from before the learner joined; what is
    // known here can only raise the league, so nobody can pick an easier one.
    const from = weeksBefore(sent.week, 4);
    const known = earlier.filter((row) => row.week >= from && row.week < sent.week);
    league = Math.max(sent.league, leagueFor(Math.max(0, ...known.map((row) => row.points))));
    const last = await db
      .prepare(
        'SELECT room, COUNT(*) AS size FROM entry WHERE week = ? AND league = ? ' +
          'GROUP BY room ORDER BY room DESC LIMIT 1',
      )
      .bind(sent.week, league)
      .first();
    room = last === null ? 0 : last.size < ROOM_SIZE ? last.room : last.room + 1;
  }
  const changed =
    !saved ||
    saved.points !== sent.points ||
    saved.name !== sent.name ||
    saved.league !== league;
  if (changed) {
    await db
      .prepare(
        'INSERT INTO entry (member, week, name, points, league, room) VALUES (?, ?, ?, ?, ?, ?) ' +
          'ON CONFLICT (member, week) DO UPDATE SET name = excluded.name, ' +
          'points = excluded.points, league = excluded.league, room = excluded.room',
      )
      .bind(member, sent.week, sent.name, sent.points, league, room)
      .run();
  }
  return {
    ...(league === null ? {} : await leagueBoard(db, member, sent.week, league, room)),
    groups: await groupBoards(db, member, sent.week),
  };
}

async function leagueBoard(db, member, week, league, room) {
  const read = async (where, ...values) =>
    (
      await db
        .prepare(`SELECT member, name, points, league FROM entry WHERE week = ? AND ${where}`)
        .bind(week, ...values)
        .all()
    ).results;
  let rows = await read('league = ? AND room = ?', league, room);
  let wide = false;
  if (rows.length < FEW) {
    // Too few people to compare with: a new room borrows the one before it, and a small
    // league shows the others too. Nobody is ever made up.
    if (room > 0) {
      rows = await read('league = ? AND room IN (?, ?)', league, room, room - 1);
    } else {
      rows = await read('league IS NOT NULL AND room = 0');
      wide = rows.some((row) => row.league !== league);
    }
  }
  return { league, wide, board: toBoard(rows, member) };
}

async function groupBoards(db, member, week) {
  const { results } = await db
    .prepare(
      'SELECT mine.code, entry.member, entry.name, entry.points FROM membership AS mine ' +
        'JOIN membership AS other ON other.code = mine.code ' +
        'JOIN entry ON entry.member = other.member AND entry.week = ? ' +
        'WHERE mine.member = ?',
    )
    .bind(week, member)
    .all();
  return Object.entries(Object.groupBy(results, (row) => row.code)).map(([code, rows]) => ({
    code,
    board: toBoard(rows, member),
  }));
}

/** Deletes everything about a learner. */
const forget = (db, member) =>
  db.batch([
    db.prepare('DELETE FROM entry WHERE member = ?').bind(member),
    db.prepare('DELETE FROM membership WHERE member = ?').bind(member),
  ]);

const newCode = () => {
  // 234 is the largest multiple of the 26 letters below 256, so each is equally likely.
  let code = '';
  while (code.length < 8) {
    const [byte] = crypto.getRandomValues(new Uint8Array(1));
    if (byte < 234) code += CODE_LETTERS[byte % CODE_LETTERS.length];
  }
  return code;
};

/** Puts the learner in a group; without `code`, in a new one. */
async function joinGroup(db, member, code) {
  const { results: mine } = await db
    .prepare('SELECT code FROM membership WHERE member = ?')
    .bind(member)
    .all();
  if (mine.some((row) => row.code === code)) return answer(200, { code });
  if (mine.length >= MAX_GROUPS) return answer(409);
  if (code !== undefined) {
    const { size } = await db
      .prepare('SELECT COUNT(*) AS size FROM membership WHERE code = ?')
      .bind(code)
      .first();
    if (size === 0) return answer(404);
    if (size >= GROUP_SIZE) return answer(409);
  }
  const joined = code ?? newCode();
  await db
    .prepare('INSERT OR IGNORE INTO membership (code, member) VALUES (?, ?)')
    .bind(joined, member)
    .run();
  return answer(200, { code: joined });
}

/** Old weeks go after five weeks, and with a learner's last week everything about them. */
export async function deleteOld(db, now) {
  const oldest = weekKey(now - KEEP_WEEKS * 7 * DAY);
  await db.batch([
    db.prepare('DELETE FROM entry WHERE week < ?').bind(oldest),
    db.prepare('DELETE FROM membership WHERE member NOT IN (SELECT member FROM entry)'),
  ]);
}

const answer = (status, data) =>
  data ? Response.json(data, { status }) : new Response(null, { status });

async function memberOf(request) {
  const secret = /^Bearer ([0-9a-f]{32})$/.exec(request.headers.get('authorization') ?? '')?.[1];
  if (!secret) return null;
  const hash = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(secret));
  return [...new Uint8Array(hash)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

async function handle(request, env) {
  // The address is only used to count requests; it is not stored.
  const sender = request.headers.get('cf-connecting-ip') ?? 'unknown';
  if (!(await env.SENDER_LIMIT.limit({ key: sender })).success) return answer(429);
  const member = await memberOf(request);
  if (!member) return answer(401);
  if (!(await env.TOTAL_LIMIT.limit({ key: 'all' })).success) return answer(429);

  const { method } = request;
  const path = new URL(request.url).pathname;
  if (path === '/me' && method === 'DELETE') {
    await forget(env.DB, member);
    return answer(204);
  }
  if (path === '/me' && method === 'PUT') {
    const raw = await request.text();
    let sent = null;
    if (raw.length <= 1000) {
      try {
        sent = readUpdate(JSON.parse(raw), Date.now());
      } catch {
        // Not JSON.
      }
    }
    return sent ? answer(200, await update(env.DB, member, sent)) : answer(400);
  }
  if (path === '/groups' && method === 'POST') return joinGroup(env.DB, member);
  const code = /^\/groups\/([^/]+)$/.exec(path)?.[1];
  if (code !== undefined && CODE.test(code)) {
    if (method === 'PUT') return joinGroup(env.DB, member, code);
    if (method === 'DELETE') {
      await env.DB.prepare('DELETE FROM membership WHERE code = ? AND member = ?')
        .bind(code, member)
        .run();
      return answer(204);
    }
  }
  return answer(404);
}

export default {
  async fetch(request, env) {
    try {
      return await handle(request, env);
    } catch {
      return answer(502);
    }
  },
  async scheduled(event, env) {
    await deleteOld(env.DB, event.scheduledTime);
  },
};
