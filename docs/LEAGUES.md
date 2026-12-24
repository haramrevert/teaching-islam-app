# Leagues and leaderboards

The owner asked for a leaderboard and leagues on 23 December 2026. *Your progress > Open leagues*
shows them, for now only on phones that get test versions (and in development builds).

```
lib/features/leagues/   ->   server/leagues (Cloudflare Worker)   ->   D1 database in the EU
```

## The rules, and why

| Rule | Why |
|---|---|
| Points are the XP for remembering something on a later day. Reading and first checks give none. | Nobody can climb by tapping through lessons, and the league rewards what makes knowledge stay. |
| At most 500 points count in a week. | Studying without end brings nothing, and a cheat gains little. |
| The league is that of the best of the last four weeks. Nobody is "relegated". | One quiet week, illness or a holiday changes nothing. People of a similar pace still end up together, because old weeks fall out. |
| A list opens on the three people above and below the learner. | A top ten discourages the lower ranks; see below. |
| Place in a list gives nothing: no XP, title or icon. | Expected prizes lower later interest, and there is nothing to cheat for. |
| Off until the learner joins. Private groups work without joining the league. | It helps some people and puts others off, so it is their choice. |
| With few people, the list says so and shows the other leagues too. Nobody is ever invented. | Honesty. The learner's own earlier weeks are always there to beat, also offline. |

Leagues: Bronze from 0, Silver from 50, Gold from 120, Platinum from 220, Diamond from 350 points in
the best week. These numbers are guesses until real learners have used them.

## What the research says

"Seen" says how far each source was read: *summary* means a machine summary of the page.

| Finding | Source (seen) |
|---|---|
| Duolingo reports 17% more learning time, and three times as many very active learners, after adding weekly leagues. What worked was matching people by how active they had been the week before; an older leaderboard with friends and family did little. | [Former head of product](https://www.lennysnewsletter.com/p/how-duolingo-reignited-user-growth) (summary). A company's own numbers on time, not on learning. |
| 400 students in teams of up to ten: being in the top three motivated strongly. Lower down, men took part less when their names were not anonymous. | [Felkey, Dziadula & Chiang 2023](https://ideas.repec.org/a/aea/apandp/v113y2023p508-13.html) (summary of the abstract) |
| With one list for all, the bottom third of a class was less motivated than the top third (4.70 against 5.71 out of 7). With a list showing only the neighbours there was no such difference. | [Bai and others](https://opus.bibliothek.uni-augsburg.de/opus4/files/109038/109038.pdf) (summary). Two groups of 24 and 26 students, so a hint and no more. |
| A course with compulsory badges and a leaderboard ended with lower motivation and grades. | Hanus & Fox 2015, see `docs/gamification-research.md` (second-hand) |

So: optional, anonymous, small lists of similar people, neighbours first, no prizes. What is still
unknown is whether it helps people learn, and not only spend time.

## What is sent, and when

Nothing before the learner joins a league or a group. After that, when the app opens and when the page is
opened: a random number made on the phone (its secret), the made-up name, the Monday of the week, this
week's points, the league, and whether they are in the league or only in groups. Never add what they study,
their choices (tradition, madhab, whether they are Muslim), or anything that identifies a person. If this
changes, change the text under *Compare with others* in the same pull request.

- **Names** come from two fixed word lists and a number. There is no free text, so nothing to moderate.
- **Others see** the name, points and place, and the league in a mixed list. Never the secret or its hash.
- **Kept:** the secret only as a hash. Cloudflare sees the internet address, as any website does; the
  server uses it to count requests per minute and does not store it.
- **Deleted:** *Leave and delete my data* removes everything at once, or when there is internet again.
  Weeks older than five weeks are deleted every night, and with the last one the group memberships.
- **App stores** will want this declared, like problem reports (`docs/REPORTS.md`).

## Cheating

The app's code is public, so a changed app can send any number. That cannot be prevented without
sending all answers to the server, which we don't want. It is made pointless instead: the ceiling of 500 a week and
200 for each day so far, leagues the server works out itself from earlier weeks, and nothing to win. A cheat
can take first place in one list of twenty, no more.

## The server

`server/leagues`, tested with `node --test` (Node 22). It must stay within Cloudflare's free plan. There, going
over a daily limit (100,000 requests or rows written) gives errors until midnight UTC and costs nothing, but the request limit is
shared with the receiver for problem reports.

Merging does not update the server. To put it online by hand, in `server/leagues`: `npx wrangler deploy`, then
`node live-check.mjs`, which the pull request check runs too. A new,
empty database needs `schema.sql` first. The app finds it through `LEAGUE_URL` in `build.yml`; without that value
the app offers only the learner's own weeks.

`WEEK_CAP`, `LEAGUE_FROM` and the number of words in a name are in the app and on the server;
`test/unit/league_test.dart` fails when they differ. Never remove or reorder the words: other phones look them up by position.
