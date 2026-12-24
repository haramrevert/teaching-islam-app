# How the app is tested

The aim is that nobody has to test by hand. Cheap tests run first; the expensive ones
start only when the cheap ones have passed.

| Step | What it answers | Where | When | Time | Tokens |
|---|---|---|---|---|---|
| 1. Unit tests | Does each rule and data file work on its own? | `test/unit/` | every pull request | seconds | none |
| 2. Integration tests | Do the real screens, lessons and saved progress work together? | `test/integration/` | after step 1 | under a minute | none |
| 3. End-to-end scripts | Does the finished APK work on a real Android system? | `e2e/flows/` | after steps 1 and 2 and the APK build, when the app changed | several minutes | none |
| 4. End-to-end agent | Does it look right and make sense to a learner? | `.claude/agents/e2e-tester.md` | after step 3, once per finished feature | several minutes | many |

Steps 1 to 3 run by themselves in `.github/workflows/build.yml`. Claude starts step 4.

## The rule for step 4

> After every change to the app's behaviour, once the unit and integration tests and the
> scripted end-to-end tests are green on the pull request, run the `e2e-tester` agent.
> Never before they are green, and not for lesson-only changes.

- "Finished feature" means the pull request is ready to merge, not every push to it.
- Give the agent the pull request number and what changed. If this session does not list
  `e2e-tester`, start a general agent and tell it to follow `.claude/agents/e2e-tester.md`.
- Put its verdict and commit in the pull request under *How it was checked*.
- `FAIL`: fix it, add the cheapest test that would have caught it, wait for green, and run
  the agent again on the fixed parts only. After two failed rounds, ask the owner.
- Problems marked "already there" go in their own pull request.

The agent uses the web build in a phone-sized browser, because Claude's container cannot
run Android. The Dart code is the same. What differs (installing, the back gesture, a
phone's speed) is for step 3 or a real phone.

## How urgent is it? Severe problems first

Sort a problem by what it does to a learner, not by how hard it is to fix.

| | Severe | Medium | Low |
|---|---|---|---|
| **What it is** | The app does not open, progress is lost, an update cannot be installed, or a quote or ruling is false or credited to the wrong source | A feature fails or misses its purpose, but the learner can go on | Looks, wording, small annoyances |
| **When** | At once, before all other work | In the next pull request | Collected in a list, fixed together with the next feature |
| **Pull request** | Its own, with nothing but the fix | Its own, or with related fixes | Several in one |
| **Unit, integration, end-to-end scripts** | all | all | all |
| **Agent** | The broken part only, right away | The changed screens | Once for the whole batch |
| **Owner tries it before users get it** | Not needed (see below) | About a day | With the feature, about three days |

Not sure between two? Take the more severe one.

**What may reach users without the owner's approval** (the owner's decision, 23 December 2026)

- **Severe app failure** (does not open, loses progress, cannot be updated): any fix for it.
- **Severe lesson error** (a quote or ruling is false or credited to the wrong source):
  hiding the wrong passage. A line "This passage is being checked" takes its place, never a
  silent gap (an ordinary text block will do). What replaces it waits for the owner's yes, because a quote
  written in a hurry can be wrong too.
- In both cases the update holds only that fix, every check is green, and the owner is told
  at once. If it is unclear whether a problem is severe, ask.

**Severe, step by step**

1. **Tell the owner** what is wrong and who is affected, in one or two sentences.
2. **Undo or repair?** If a recent change caused it and the repair is not obvious within
   about 15 minutes, undo that change (`git revert`) and repair it later without hurry.
3. **Show the problem in a test** that fails now, at the cheapest level that can. While
   repairing, run only that test file; it takes seconds.
4. **Open the pull request.** The checks take about 12 minutes (build 4, emulator 8), or
   about 4 for a lesson. None is skipped: a rushed fix is the likeliest to break something else.
5. **Start the agent as soon as the checks are green**, and tell it this is a severe fix.
6. **Release it.** A phone cannot go back to an older version, so an undo also ships as a
   new build. The rules above say whether it needs the owner's approval first.
7. **Afterwards**, write in the pull request why the tests missed it.

Most of the time goes to noticing the problem and to phones that look for updates only now
and then, not to the tests.

## What a change needs

| Change | Unit | Integration | End-to-end script | Agent |
|---|---|---|---|---|
| Lesson text, terms, questions | runs, covers it | runs | skipped | no |
| A rule (path order, choices, search) | add one | if a screen shows it | runs | yes |
| A new screen or button | if it has rules | add one | add one if a learner would be stuck without it | yes |
| Android files, packages, Flutter version | runs | runs | runs | yes |
| Bug fix | add the cheapest test that fails without the fix | | | yes, if visible |

Prefer the cheapest test that can catch the mistake. Keep the end-to-end scripts few:
one per thing a learner must always be able to do.

## Unit tests: `test/unit/`

Plain `test(...)`: no screens. They cover the path logic, choices, review timing, search
spelling, the update check, colour contrast, and the lesson files (every quote has a
translation, every id exists).

## Integration tests: `test/integration/`

`testWidgets(...)`: real screens with the real lessons, on a simulated screen without
Android. `startApp` in `test/support/app_driver.dart` starts the whole app;
`journeys_test.dart` shows how to use it.

`every_screen_test.dart` and `every_question_test.dart` open every lesson, word, book, screen and question on a small phone
with the largest text and the widest spacing, in light and dark mode, and list each text that does not fit, is cut off,
splits a word in two, is too pale or has Arabic and English on one line. New lessons are included by themselves; add a new kind of screen to it.
Every question is opened in light mode. The dark modes change only colours, so there it opens one question for each
subject, kind of question and answer marked right or wrong.
It uses the look the app starts with. After changing `lib/theme/app_look.dart`, run it by hand for each look, with
`--dart-define=LOOK=desert` and so on.

## End-to-end scripts: `e2e/flows/`

[Maestro](https://docs.maestro.dev) scripts, readable without knowing code
(`tapOn: 'Next'`). The `e2e` job installs the APK that `build` made on an Android 14
emulator, opens it five times, runs every script, and fails if the app crashed or logged an error, even when all
scripts passed. Screenshots are under the run's **Summary > Artifacts > e2e-screenshots**.

Scripts find things by the text on the screen and must match all of it, so a changed
button label needs its script changed too. Texts are regular expressions: write `\?` for a
question mark and `.*` for "anything". Android joins the lines of one
card or button into one text, and adds "Tab 2 of 2" to a tab, so end such texts with `.*`.
When a script fails, the log lists every text that was on the screen and where.

`5-progress-file.yaml` saves and opens a progress file with Android's own file screens, the only
part of that feature the tests in `test/` cannot reach.

The last script changes the app icon; `run_android.sh` then checks that the home screen offers
the app exactly once, also after installing over it. Keep that script last.

## Running the tests

```
flutter test test/unit
flutter test test/integration
flutter build web --release --no-web-resources-cdn   # then see tool/e2e/drive.js
```

The job ends with `tool/e2e/backup.sh`: progress must come back after a reinstall from an encrypted Android backup,
and must not be copied without encryption.

Updating over an older version has its own job, `.github/workflows/update-test.yml`: every night it installs the oldest
signed build on the Releases page, finishes a lesson in it, installs the newest build over it and checks that choices and
progress are still there (`e2e/update/`). By hand: GitHub > Actions > Update test > Run workflow.

To run the emulator job by hand: GitHub > Actions > Build app > Run workflow.

Flutter in Claude's cloud container (tests and web build work; APKs do not, because
`dl.google.com` is blocked):

```
curl -sSo /tmp/f.tar.xz https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.2-stable.tar.xz
tar xf /tmp/f.tar.xz -C /home/user && rm /tmp/f.tar.xz
git config --global --add safe.directory /home/user/flutter
export PATH=$PATH:/home/user/flutter/bin
```

## A test that fails now and then

Never repeat a run until it is green, and never skip or delete the test. Find what it
should wait for and fix that. To check the fix, start the workflow by hand with
*How often to run each end-to-end script* set to 5. A failing test is changed only when the app was meant to
change, and the pull request says so.

## Not covered yet

- **Installing over an older build.** It needs published builds signed with the app's key.
- **A real phone.** Emulators do not show how fast the app feels on a cheap phone.
- **Screen readers.** The tests check labels, not a full TalkBack session.
