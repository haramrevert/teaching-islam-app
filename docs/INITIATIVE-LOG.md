# Initiative log

Changes Claude made on its own initiative (or at another Claude thread's
suggestion) while the owner was away, and the judgment calls behind them.
Newest first. The owner can reverse any of these.

## 2026-12-24

### The Library: six lessons on scholars and books
- Judgment calls: the app ranks nobody. Every strength and weakness is a named scholar's, and harsh verdicts between
  rivals or from pupils (al-Subki on al-Dhahabi) stay in. Whether Twelver books say that the Quran was altered is
  left for a lesson of its own.
### History from the Umayyads to the modern states
- The lesson on the later empires was too full and became two. Judgment calls: events are told from Muslim
  chronicles. Where only one side's book could be opened (the Safavids, Akbar), the lesson says so. The attack on
  al-Ta'if in 1217 AH is shown from three sides.
### Three debated questions
- Judgment calls: the passages on striking in 4:34 are quoted whole, both the harshest and the most limiting. The
  modern "scientific miracle" claims are described with their supporters and opponents, and the lesson takes no side.

## 2026-12-23

### The story stage: nine lessons
- Owner asked for as much as possible at high quality, and not to repeat what textbooks smooth over. So the four
  lessons planned for "The story" became nine, in smaller steps, and episodes that school books shorten (the Banu
  Qurayza, the end of the Jewish tribes, 'A'isha's age, those left out of the pardon at Mecca, the threat at
  Fatima's door) are told with the quote and its book.
- Judgment calls: conflicting early reports stand side by side and the lesson says whose account it follows;
  Sunni and Twelver views each come from their own books; translations may leave out the blessing formulas that
  the Arabic shows. The brown of the Sira section is a shade darker, because the section label in its quizzes
  was just under the readable contrast. Twelver, Zaydi and Ibadi books without page links are named in each lesson's open issues.
### Hadith lessons, and two that test famous stories
- Owner suggested checking the chain of a well-known but false story about Muhammad. The lesson uses "the greater
  jihad" as its main case, because its chain and its critics can be quoted. The story of the neighbour who threw
  rubbish at him has no chain in the collections searched, and the lesson says exactly that.
- Judgment call: a second lesson puts an unflattering report (the "satanic verses") through the same test, so the
  method is seen to work in both directions. It names those who reject it, those who say it has a basis, and
  whether each argues from the chain or from doctrine.
### Quranic sciences and tafsir lessons
- Judgment calls: the lesson on kinds of tafsir uses one verse (2:115) for all five commentators, so the difference
  in method is what the learner sees. Hard content on abrogation (the sword verse, stoning) stays whole. Al-Majlisi's
  gradings of two al-Kafi reports could not be checked and are left out.
### Classical Arabic path, stage 1
- Owner asked for "a learning classical Arabic path". The plan is in `docs/arabic-path.md`: six stages, about 40
  short lessons, compared with Jones, Thackston, the Madinah books and al-Ajurrumiyya.
- Judgment calls: nouns before verbs, as those courses do; the path lives in the Arabic section and stays optional,
  with only the five lessons that were already planned on My path; examples are real Quran words, cut by script; the
  l of "the" is always written (al-shams) as elsewhere in the app, with the spoken form in a note; endings are
  written in the Arabic lessons and dropped at stops. No sound yet, because it needs a new package or recordings.

### Dark mode for OLED, AMOLED and QLED
- Owner asked for a better dark mode on these screens and liked having both a soft dark and a true black. True black
  is a switch under Settings > Reading.
- The owner then asked to detect the screen from the phone model. Android has no direct question for it, so
  `phone_screen.dart` combines three clues: Pixel phones, a list of Samsung codes, and Android's own always-on display
  setting for all other makers. Recognised phones start in true black; an unknown phone keeps soft dark. The learner's
  own choice always wins. The model is read on the phone only and never sent. New OLED phones by Samsung need a line in
  the list only if they don't report the always-on display.
- Judgment calls: soft dark also changed, for all screens (page tint 22% to 6%, top bars 60% of the subject colour),
  because large coloured areas glow on QLED too. The light mode and the subject colours themselves are unchanged.
  The switch promises only "some battery": Purdue measured 3 to 9% from dark mode at normal brightness, 39 to 47% at full
  brightness, and black against dark grey differs by far less.
### Old problem reports are deleted
- Owner agreed that solved reports are deleted after 90 days. Judgment calls: the receiver does it, because it already
  holds the key; at most 20 a day; reports closed without a change stay, because the owner's yes was for solved ones.

### Feedback on experiments: how answers travel and are used
- Owner asked for feedback on experimental options in the test app, sent in the background, readable by Claude and
  used for development. The answers use the receiver for problem reports but stay a separate kind of entry.
- Judgment calls: choices are short names, so they can be counted without reading free text; a changed answer
  replaces the earlier one; fewer than five phones is called a hint, not a result; feedback alone never changes a
  lesson, the stance, what is sent or a setting that protects the learner.

### Problem reports from inside the app
- Owner asked for a "report a problem" button with the form inside the app, turned into something usable for
  development in the background, without users seeing anything about GitHub, and asked whether a branch is the right place.
- Judgment calls: private issues instead of a branch; a small receiver, because a key inside a public app can be
  copied; no contact field and nothing about the learner's choices; the lesson can be left out; reports wait on
  the phone without internet; the button stays hidden until the receiver exists. The licence (GPL v3) promises
  users the source code, so the About page keeps it as a direct download without naming or opening the project's page.
- Owner asked for an automatic reply when a complaint is solved, by email through a login. The login has its own plan;
  until then, and for people without an account, the app itself asks once a day and shows the answer.
### Memorizing the Quran
- The day has the three parts many Quran schools use (in the Indian subcontinent: sabaq, sabqi, manzil): a new
  portion, recent revision, old revision. New verses are recited daily for 7 days; after that the app's review
  algorithm (FSRS) picks the day, never more than 30 days ahead. A verse with a slip goes back to daily for 3 days.
- The app cannot hear the learner, so the learner judges their own recital. The screen says so, and says that Muslims
  traditionally learn recitation from a teacher.
- Default: al-Fatiha, then from the last sura backwards, at most 3 verses a day. Nothing is locked, missed days cost
  nothing, and at most 250 old verses come up in one day.
- No recitation audio: no recording was found whose licence clearly allows shipping it, and it would make the app
  large. It needs a reciter's or publisher's written permission.

### The Quran text for memorizing
- Owner asked for a mode for memorizing the Quran. Tanzil's Uthmani text was chosen: it is widely used, may be
  copied freely with credit, and is in the spelling of printed copies. Its licence forbids changing it, so it ships as
  a separate, unchanged data file next to the GPL code. `tool/check_quran.py` stops any change to it.
- The verse text the app already had (MASAQ, on word pages) was not used: it spells some endings in a way no printed
  copy does (كُفُوَاً for كُفُوًا). Word pages still use it, because their word numbers depend on it.
- English: Pickthall (1930), because it is out of copyright. Saheeh International, planned earlier, belongs to its
  publisher and needs permission before it can be shipped. Pickthall's English is old-fashioned ("begetteth").
- No page numbers: two editions of the Medina printing start 25 of the 604 pages at different verses.
### Sounds and vibrations for the moments something is achieved
- Owner liked the idea of a soft sound or short vibration, off by default, and asked for several variants and research
  into what feels satisfying. Built six sound sets and four vibration styles: `docs/sounds-and-vibrations.md`.
- Judgment calls: every sound is calculated by `tool/make_sounds.py`, so there is no licence to clear; three sets sound
  like things and three like instruments; nothing plays for a single right answer or for a wrong one; no new package,
  only a small Android class; a new Android permission, VIBRATE, which Android grants without asking.
- Owner then asked for a place in the test app to rate such options, for everything experimental, with the answers going
  to GitHub in the background. Built as "Feedback on new options" (`docs/EXPERIMENTS.md`): questions live in one content
  file and show only with "Get test versions" on. Ratings from 1 to 5 instead of one favourite, because several can be
  liked. Until the receiver runs, answers stay on the phone and can be copied.
- In silent mode nothing plays or vibrates; in the phone's vibrate mode only the vibration does.
### One voice recorder for all speaking exercises
- Owner asked for speaking tests and a tajweed trainer, and said speaking should not hold learners up much. The
  tajweed trainer, the Arabic path and the memorizing mode share this recorder (`lib/features/voice/`).
- Judgment calls: the learner compares and rates themselves, because no pronunciation check that works offline has
  been shown to be reliable; the recording is deleted on leaving the page; reading aloud without recording, and "I
  can't speak right now", are always offered. Written for Android directly, without adding a package.
- New Android permission: the microphone. Android shows its question only when the learner taps "Record yourself".

### Quran lessons, with the prophets' stories as a new one
- "The prophets' stories in the Quran" is new (asked for in the forum and textbook reports). It sits right after
  the themes lesson on My path.
- Judgment calls: al-Tabari (Isaac) and Ibn Kathir (Ishmael) are both quoted on the son of the sacrifice; English
  translations under copyright are quoted only by a phrase. The owner's upload "Hadiths.zip" holds English Quran
  translations scraped from quran.com, most of them under copyright, so nothing from it was used.
### Game layer, part 1: XP, levels and a weekly goal
- Owner asked to gamify the app after proper research, with commitment first. Sources, effect sizes and the reasons
  for each choice are in docs/gamification-research.md.
- Judgment calls: most XP comes from questions recalled when they are due, and same-day repeats earn nothing; a weekly
  goal with spare days replaces a streak, because the owner ruled out streaks that punish; earlier work is credited
  once; XP does not depend on the chosen school; the layer is on by default and can be hidden, and keeps counting then.

### App icons
- Owner asked for an icon that fits the topic, and agreed to a choice of icons in "all" styles with variants.
- Judgment calls: the default is the star-and-book mix, because it still reads at the smallest size; no crescent,
  Arabic text, people or anything that looks like a country's or school's emblem; tile colours are not in
  rainbow order; nine icons are free and three are earned (1, 3 and 6 branch tests, agreed with the game layer),
  hidden until branch tests exist; an earned icon stays earned after "Start over".
- How it works: Android has one home screen entry per icon and one is on. The default entry keeps the old name
  `.MainActivity`, so the app does not vanish from home screens with this update. Entries may never be removed.
- Known limit: some home screens drop the shortcut when the icon changes; the screen says so beforehand.

### Lessons on tajweed
- Owner asked for a tajweed trainer. These six lessons give the rules behind it, in a new module of Quranic sciences.
- Judgment calls: whether tajweed is a duty is shown as six attributed views (Ibn al-Jazari, two groups reported by
  al-Shirazi, the editor of the poem, Ibn Taymiyya, al-Yazdi), none called right. Lengths are given as the range in al-Dabba's notes, plus
  al-Marsafi's figure for Hafs. Hafs is compared with Warsh only, from al-Dani. Example words in Warsh's reading were
  spelled from al-Dani's rules, which the lesson says. The halves of a poem's line are parted by a stroke, because
  three dots would look like something left out.
- The lessons are not on My path yet: the path thread decides where they fit. They are open in Explore.

### Textbook research and an earlier "first look" stage on My path
- Owner asked for research into Islamic textbooks (school and university) and an idea for the learning path based on it,
  and then handed over control for 48 hours. Report: `docs/textbooks-report.md`.
- Judgment calls: converts' and university introductions weighted most for the first stages (owner agreed); books from
  six countries compared. Applied only the part of the proposal that the prerequisite graph allows: three lessons
  (`aqeedah.unseen.1`, `aqeedah.eschatology.1`, `fiqh.akhlaq.1`) moved into a new stage after "The story". The school
  debates on prophethood, destiny and faith stay later. Progress is per lesson, so nothing is lost; reverting the pull
  request restores the old order.

### Test versions before everyone gets them
- Owner asked for "a separate test branch for new updates" to check them before users get them. Built it as two
  update channels on one `main` instead of a second git branch: every signed build is a test version, a Settings
  switch (off by default) lets a phone receive test versions, and the owner approves one with a button on GitHub.
- Judgment calls: approval promotes the same APK the owner tried, with no rebuild; the switch is visible to every
  learner (labelled as test versions), not hidden; approving an older build than one already approved is refused,
  because phones cannot install a lower version code.

## 2026-12-11

### In-app updates
- Owner asked to install updates from inside the app instead of downloading a zip from GitHub. Each signed `main`
  build is now a "Build N" pre-release; the app checks GitHub's release list, downloads the APK into its cache and
  opens Android's installer (FileProvider + `REQUEST_INSTALL_PACKAGES`, plus `INTERNET`, which release builds
  did not have).
- Judgment calls: the version code is the workflow run number (always rising, no manual bumping); builds are
  pre-releases so a `vX.Y.Z` release stays "Latest" on the Releases page; only the five newest builds are kept;
  debug-signed builds are never published, because they cannot install over a signed app. The automatic check is
  on by default, at most once a day, and can be switched off; it is the app's only network use. Claude generated
  the signing key and gave it to the owner privately to add as Actions secrets; no third party holds it.

### All Dart code formatted
- With no other pull request open and no other thread working, ran `dart format lib test` once over the whole
  codebase (layout only; eleven one-line `if` statements got braces, because once split over two lines the analyzer requires them), and the
  build check now fails on unformatted Dart files. Branches made before this should merge `main` and run
  `dart format lib test`, then keep their own version of each conflict.

### Written conventions and a conventions check
- Owner asked for one agent to make sure git procedure and coding conventions are followed. Wrote the conventions
  that the first 40 pull requests already followed into `CONTRIBUTING.md`, and added `tool/check_conventions.py`
  with a fast **conventions** check on every pull request, `.gitattributes` (LF endings, also from Windows), more
  analyzer rules, and a format check for new Dart files.
- Judgment calls: only rules the existing code and recent pull requests already met are errors, so no open work
  breaks. The existing Dart files are not reformatted now, because a whole-file reformat would conflict with every
  parallel branch; that is left for one formatting-only pull request at a quiet moment. The new check is not yet
  in the ruleset's required checks: it only exists on branches made after this merges, so requiring it at once
  would block older open pull requests.

### Prerequisite path (lesson links and path order)
- Owner asked for "an incremental path where knowledge builds upon knowledge". Added a prerequisite
  graph for all 100 lessons (`assets/content/prerequisites.json`, direct prerequisites only), "Builds on"
  and "Leads to" links in each lesson, and checks in `tool/check_content.py`.
- Judgment calls: the graph is a separate file rather than the lessons' own `prerequisites` field, so the
  lesson-writing thread never conflicts with it (a lesson that uses the field gets a warning). Prerequisites
  advise and never lock, because Explore stays open (owner decision). The History stage moved to the front
  as "The story", before the Sunni/Shia choice, because that choice rests on the succession dispute; it is
  optional for learners who know the basics. "Continue with" now skips unwritten lessons, which also fixes
  the path pointing at a placeholder that cannot be marked done. The graph itself is Claude's judgment
  and is easy to edit (one line per lesson). Details: `docs/forum-questions-report.md`, part 4.

### Forum-questions research and lesson gaps (report)
- Owner asked for research on what people ask about Islam on forums and how lessons could fill those gaps.
  Report: `docs/forum-questions-report.md` (20 question clusters, 18 common mistakes, coverage map, 14 proposed
  lessons, prerequisite path).
- Judgment calls: Stack Exchange and Quora could not be reached (network policy / robots), so frequency rests
  on curated FAQ lists, view counts and Pew items; ratings from forum snapshots are marked "inferred".
  New lessons are proposals only; the lesson-writing thread picks ids and writes them. Two owner calls are left
  open in the report: "You may have heard..." misconception blocks, and whether to describe academic dating.

### Word records for the new foundation lessons (audit F21)
- Added 31 terms.json records for words the new foundation lessons list (pillars,
  articles of faith, vocabulary, map lessons), taken from each lesson's own Arabic
  phrase block. Where a word appears in two lessons, the single-word form was used
  (for example ٱلْإِيمَان rather than أَرْكَانُ ٱلْإِيمَانِ for "iman").
- Judgment call: the content check keeps a missing word as a warning, not an error,
  while lessons are still being written in parallel, so a writer's PR is not blocked
  by a word record. Worth switching to an error once lesson writing slows down.
### Merging pull requests overnight (merge steward)
- **What:** at the owner's request, one Claude thread merged the overnight pull requests so
  they did not pile up. Rule followed: squash-merge only when the "build" check is green;
  before merging, bring the branch up to date with `main` by a merge (never a force-push),
  then run `flutter analyze` and `flutter test` locally.
- **Merged so far (in order):** #11, #12, #10, #22, #13, #20, #24, #14, #21, #15, #18, #16, #23.
  The running list with times is in the project folder (`overnight/merge-log.md`).
- **Judgment calls:**
  - The fixer's stacked PRs (#12 to #19) were merged one at a time in the fixer's order,
    so each fix stays its own commit on `main`.
  - Conflicts in `CHANGELOG.md` and this log: both sides' lines kept.
  - The al-Shahrastani quote in `fiqh.madhabs.7` had been corrected twice with different
    spellings. Kept the one that matches the linked Shamela page (book 11812, page 191):
    a comma after بالقذة and الاعتزال without a hamza.
  - **Mistake, fixed here:** an automatic conflict resolution while updating #15 and #16
    repeated the line "Collection accepted by: ..." under hadith blocks, so it showed
    three times. This PR removes the copies and adds a test that fails if it happens again.
    Code conflicts are now resolved by hand only.
  - **Second merge slip, fixed:** #27 (fixer) and #29 (lesson writer) both added glossary
    records for hadith, hajj, tasawwuf, usul-al-fiqh and zakat, so `terms.json` held five
    ids twice after both merged (the app silently kept one). Kept one record each: the
    plain form without the article, and for hadith and tasawwuf the fuller meaning
    ("a report of what Muhammad (or, for the Shia, an imam) said, did or approved";
    "Sufism: the discipline of the inner life"). `tool/check_content.py` (run in CI) now
    fails on a repeated id in `books.json` or `terms.json`.
- **Merged later:** #25, #26, #27, #17, #19, #29.

### Build: cache Gradle downloads
- Two APK builds failed tonight because Maven Central answered "429 Too Many Requests"
  while Gradle downloaded its plugins. The build now caches Gradle downloads
  (`cache: gradle` in setup-java), so later builds reuse them instead of fetching again.

### Audit fixes (FIXES.md from the audit thread, PR #10)
Each entry names the audit item it closes.

- **F1, quote page links:** every quote now shows an "Open page · shamela.ws" (or
  ketabonline.com, lib.eshia.ir, ...) link under it that opens the cited page in the
  browser. A quote without its own link falls back to the book's link. Added the
  `url_launcher` package and the Android entry that lets the app open https links on
  Android 11 and later. The About page's GitHub address uses the same link. Follow-up
  from the audit's review: hadith blocks (sunnah.com) and plain "Source:" lines in
  comparisons link to their page too.
- **F2, italics and headings:** lesson text now renders `*italic*` (book titles),
  `## ` headings and `- ` lists instead of showing the raw marks. Checked every
  markdown field in all lessons: no stray `*` is left after rendering.
- **F3, shahada as "first pillar for all groups":** reworded `foundations.core-beliefs.1`
  to say it comes first in the best-known Sunni list, that Shia collections list the
  pillars differently, and to point to the next lesson ("The five pillars").
- **F13:** restored the dropped و ("وأما في الأصول") in the al-Shahrastani quote in
  `fiqh.madhabs.7`.
- **F14:** Khalil ibn Ishaq's death date now reads "d. 776 AH; some sources give 767"
  in `fiqh.madhabs.2`. `books.json` keeps 776 (the field holds one number).
- **F15, references to lessons that did not exist:** added two placeholder lessons to the
  curriculum, "Shortening and combining prayers on a journey" (Fiqh > Prayer) and
  "Wash or wipe the feet? Quran 5:6 read two ways" (Tafsir > Comparing tafsirs), and
  the two notes now name them and say they are not written yet.
- **F5, raw ids on screen:** the hadith label now reads "Sahih al-Bukhari 8" (book title),
  graders and groups show as names ("al-Bukhari", "Sunni"), and library links show the
  book's title. New `assets/content/terms.json` gives every word listed under "Words in
  this lesson" (54 terms) its Arabic, transliteration and short English meaning; the word
  chips show the Arabic above the transliteration, and the word page opens with the
  three lines. The Arabic and meanings were written by Claude from the lessons' own
  phrases where they had one, otherwise from standard usage. A word a lesson lists
  without a record shows a readable name, and the content check warns about it. After the audit's review (F20), "mursal" and "hadath"
  were widened to match how the lessons use them. Shape for other threads: `{"terms": [{"id", "arabic",
  "transliteration", "translation"}]}`.
- **F6, contrast:** text drawn in a section colour on its tint (positions question line,
  subject chips, module headings in a section, "Read the texts" buttons) now uses a
  shade of the colour that the app darkens until it reaches 4.5:1. Colours that already
  pass are unchanged; quran, tafsir, hadith, hadith sciences and sira get slightly
  darker text. A test checks every section.
- **F7, Arabic read with an English voice:** all Arabic text (phrases, quotes, word
  chips) is now tagged as Arabic, so TalkBack switches to an Arabic voice. A test checks
  the tag reaches the screen reader.
- **F8, "Keep comparing" learners had no school lessons (judgment call):** their path now
  includes every tradition's lessons, Sunni first and then the Shia branches (the
  owner's Sunni-then-Shia order), but none of the choices that belong to one tradition
  (madhab, aqeedah, Shia branch, Sufism). Chosen over a "go to Explore" note because
  a comparing learner is exactly the one who wants every school side by side.
- **F17, "only my school" for Shia learners:** matching a Shia branch now counts as much
  as matching a Sunni learner's madhab or aqeedah (the branch fixes both), so theology
  rows tagged only "Twelver" are kept and the others hidden, as for Sunni learners.
- **F9, one broken lesson file blanked the app:** a lesson file that is missing or
  cannot be read now loads as a stand-in lesson ("This lesson could not be loaded")
  instead of stopping the app at start-up. New `tool/check_content.py` (trimmed from
  the audit's script) runs in the build check before the tests: it fails the build on
  schema errors, id mismatches with sections.json, unknown books, Shamela quotes
  without a page link, Arabic inside English text and impossible Quran references,
  and prints warnings for style points and for words missing from terms.json (a
  warning, not an error, so lessons written in parallel are not blocked).
- **F10, unsourced facts in the choice screens:** the option texts no longer state
  population shares ("85 to 90 percent") or modern regions ("Saudi Arabia and Qatar").
  Each now says only what a lesson quotes (for example "In Ibn Khaldun's day, North
  Africa and al-Andalus"; al-Subki on who follows al-Ash'ari) and names the lesson to
  read. The madhab/aqeedah pairing note now says "historically paired" and points to
  "Which choices are tied together"; Mu'tazili is listed as historically paired with
  Hanafis and Shafi'is, following al-Subki's quote. The Isma'ili option names al-Qadi
  al-Nu'man and points to "Ismaili fiqh" (kept general so it stays true once the
  Nizari material in the writer's PR lands; F12, F20).
- **F11, what "sourced" means (owner decision taken overnight, as the owner asked):**
  followed the audit's recommendation (a). A lesson is "sourced" when every quote is
  checked against its edition; overview paragraphs not yet backed by a quote are
  listed in its open issues. The app now shows those open issues at the end of each
  lesson under "Still being checked", and the banner explains the status. The
  alternative (b), relabelling 25 lessons as draft, would have blocked a public
  release under the rule that nothing draft ships. Easy to reverse in
  `schema/README.md`.
- **F16, consistency note box:** now shows the scholar's name, the standard / applied
  to / not applied to lines with a "Read the texts" button for their sources, and, when
  the scholar gives a reason for the difference (statedException), it is headed "A
  difference with a stated reason" with that reason, instead of a flag. No lesson uses
  the box yet.
- **F18, smaller UI issues:** the Android back button on the starting questions goes to
  the previous question; locked stages show a lock icon and muted but readable colours
  instead of 55% transparency; Explore's colour bar stretches with the card at large
  text sizes; the lesson header grows with the text size and allows three title lines;
  lessons that are not written yet have no "Mark as done" button; when only optional
  stages are left, the path offers the first optional step, and a finished path says so.
- **F19, "madhhab" vs "madhab" (judgment call):** left as it is. "madhhab" appears only
  on the transliteration line of the Arabic phrase مَذْهَب, where the dh + h spelling is
  the accurate transliteration; "madhab" is the everyday English spelling used in
  running text. If the transliteration lesson later picks one system, this line follows it.

### Audit of lessons and app (fix list in FIXES.md)
- **What:** a full check of `main` and the open branches, written up as a numbered,
  prioritised fix list (`FIXES.md`) for the fixing thread to work through. No app code
  or lesson was changed by the audit.
- **How:** every quote was cut again from the OpenITI copy of its book with a separate
  script (not the writer's tools), so the check is independent. Page links were checked
  against the OpenITI page markers and by opening sample pages online.
- **Judgment calls:**
  - lib.eshia.ir and sistani.org quotes were not re-checked: those sites only open from
    the owner's PC, and the writing thread already checked them there.
  - Placeholder lessons are not listed as missing; the writing thread is filling them in.
  - "Sourced" lessons that still have unsourced overview paragraphs are reported as one
    item for the owner to decide (F11), not as 25 separate errors. Recommended: keep the
    label and redefine it, since relabelling them "draft" would block a release.
  - Representing the Ash'ari view on the Quran only through al-Ibana is rated P1 (F4),
    because an Ash'ari learner would otherwise learn their own school's standard doctrine
    only from a Mu'tazili opponent. This follows the owner's rule that each school is
    quoted from its own books.
  - Inline transliterated terms inside English sentences (for example "the imama") are
    treated as allowed. The owner's separate-lines rule is read as applying to Arabic
    script and to quoted phrases, which every lesson follows.
  - The audit scripts were left in the project folder (`overnight/audit/`) rather than
    added to the repository, since the brief was not to change code. F9 suggests turning
    one of them into a CI check.

### "About this app" page (suggested by the lesson-writing thread)
- **What:** Settings now has an "About this app" entry. The page says in plain words
  what the app is (a description of the tradition from the inside, no position
  assumed true), how lessons are written (each school quoted from its own books with
  page links, views side by side, consistency notes only where a scholar applies a
  standard to others and drops it for his own view), that the content is open for
  correction (with the GitHub address), the licence (GPL v3), and the version.
- **Why:** a learner should know what kind of app this is before trusting it. The
  app had no page saying so.
- **Judgment calls:** the Quranic Arabic Corpus is not
  credited yet because the app does not use its data yet; add the credit when it does.
  Wording is the owner's to change.

### Lessons, batch 2 (lesson-writing thread, branch claude/lessons-batch-2)

- **Shia branches lesson.** The Isma'ili side is given in al-Shahrastani's account (an outsider), because
  no Isma'ili work on the imamate of Isma'il was available as a checkable text; this is an open issue
  in the lesson. al-Hadi ila al-Haqq is quoted for the Zaydi rule on the imam.
- **Surahs, verses and juz.** The thirty-part division is dated with Ibn Taymiyya (Majmu' al-Fatawa
  13/409), who places it in al-Hajjaj's time; his claim that al-Hajjaj ordered it is shown as a report,
  as he words it. The sentence that printed copies mark thirty parts has no source yet and is listed as
  an open issue (overview rule F11). Only al-Albani's grading of Abu Dawud 1393 was checked; that is
  stated in the lesson.
- **Twelver count.** al-Tabarsi's Majma' al-Bayan (10/212) is used for a Shia report of 114 surahs and
  6,236 verses; no grading of that report was checked, and the lesson says so.
- **Meccan and Medinan.** The app uses the first of al-Suyuti's definitions (by time: before or after the
  hijra) unless a lesson says otherwise. The lesson says this in a tip. Surah al-Insan is shown as a
  positions block because al-Tabarsi ties its date to the report about Ali's family.
- **New book records:** al-Itqan (Shamela 11728), Majmu' al-Fatawa (Shamela 7289), Sunan Abi Dawud
  (sunnah.com), Majma' al-Bayan (lib.eshia.ir 12023, A'lami edition 1415/1995, the same edition and page
  numbers as the OpenITI copy).
- **Page checks on the owner's PC.** lib.eshia.ir is only reachable from the owner's computer. The open
  Remote Control session checked every Majma' al-Bayan page used (1/47, 10/206, 10/209-212); the results
  are in D:\claude\eshia-check.md, rounds 5 and 6. Nothing else on the PC was changed.
- **Shara'i' al-Islam page.** The ketabonline page for the al-Duha/al-Sharh ruling (part 1, page 137,
  printed 138) was found and checked word for word.
- **A commit trailer slip.** Commit 833c59b names the wrong Claude session in its trailer (a Remote
  Control session id). Rewriting a pushed commit was not allowed, so it stays; the squash merge uses the
  PR text.

### Audit fixes F4 and F12 (lesson-writing thread, PRs #20 and #21)

- **F4.** In the Ash'ari row of "Is the Quran created?", al-Baqillani's al-Insaf (pp. 23, 27, checked on
  ketabonline 9816) now leads, with al-Ash'ari's al-Ibana second, because al-Insaf states the later
  school position on the Quran as eternal speech (kalam nafsi) directly.
- **F12.** The Nizari Isma'ili present-day imamate is sourced from the IIS and from the Nizari
  constitution's preamble (both web sources), not from memory.
- **Independent review of batch 2.** One reviewer agent read every quote of the four lessons in context.
  I checked each finding against the sources before changing anything. Applied: the Shia are now defined
  by al-Shahrastani and from the inside by al-Mufid (Awa'il al-Maqalat p. 35, checked on the owner's PC;
  the printed "لا تباع" is noted in the translation), with al-Shahrastani's note that some Zaydis differ
  and his report that Zayd accepted Abu Bakr; Isma'il's death is reported, not asserted; al-Hadi's full
  list of conditions is restored; the Fil/Li-ilaf pairing and the Companion codex counts (112, 116) from
  al-Itqan are added; Ibn Hajar's hedge is kept; al-Tabarsi's "ahl al-'asabiyya" is translated without
  softening; the "apply to every believer" line is attributed to al-Qummi's tafsir (checked in the
  OpenITI copy), not to al-Tabarsi; al-Ri'aya's two views on athar are separated. Not applied yet: a
  Sunni author arguing in his own words that al-Insan is Meccan (listed as an open issue).

### Lessons, batch 3 (lesson-writing thread, branch claude/lessons-batch-3)
- **Order.** Continued along the path: sources of law and how each madhab ranks them (usul al-fiqh),
  Sufi vocabulary, then the fiqh of zakat. Each school is quoted from its own book, as before.
- **Zakat lesson scope.** Limited to who owes zakat, a child's or insane person's wealth, and the
  figures for gold and silver. The Hanbali position on children is quoted from Ibn Qudama's al-Kafi,
  because 'Umdat al-Fiqh only implies it (it names Islam and freedom as conditions, not adulthood).
  Ibn Qudama's own note that the hadith's chain is criticised is kept in the quote.
- **Quote checker extended.** The word-for-word checker now also covers al-Hidaya, Mukhtasar Khalil,
  Minhaj al-Talibin, 'Umdat al-Fiqh and Ibn Abi Zayd's Risala. It found one slip in an older lesson:
  in "The Zaydi school", al-Shahrastani's sentence read "أما" for "وأما" and "الإعتزال" for "الاعتزال".
  Both now match the Shamela page (11812/191, fetched); the fixer had made the same fix on main.
- **Independent review of batch 3.** One reviewer agent read every quote of the five lessons in context
  and reported 4 must-fix and 14 should-consider points. I checked each against the source before
  changing anything. Applied:
  - Ibn al-Qayyim's definition of Ahmad's "weak" hadith (close to hasan) and his statement that every
    imam put some weak reports ahead of analogy, with his Abu Hanifa and al-Shafi'i examples, now in
    the ranking lesson.
  - The Abu Hanifa report is now credited to the unnamed man who spoke, and Sufyan's reply and
    al-Khatib's own comment are quoted.
  - The opening says some orders come from outside reporters.
  - The 'Umda quote now includes its rule that a missed 'Arafa loses the hajj.
  - Smaller fixes: al-Shafi'i's athar (Risala p. 508), the editor's heading removed from an I'lam quote,
    "al-qawm" marked as an interpretation, "Al-Shafi'i's list" heading, a Qushayri translation,
    al-Hidaya's report of al-Shafi'i on the silver excess, the Minhaj's "the two views", the hajj
    summary, and al-Muhaqqiq's warning against claiming consensus from five or ten jurists.
  - Not applied: the suggestion that "أخرجه الترمذي وفي إسناده مقال" in Ibn Qudama's al-Kafi may be an
    editor's insertion. Both other OpenITI copies (al-Maktab al-Islami edition, and JK000254) carry it
    in the running text, so it stays as Ibn Qudama's.
  - Not applied yet: the printing year of al-Mu'tabar (1407 AH on lib.eshia.ir, 1364 Sh. in the
    OpenITI metadata); left as the lib.eshia.ir record, whose pages we link.
### Learning features (improvements thread, PR #23)
- **What:** built the top proposals from the improvements page
  (https://claude.ai/artifact/4oUesdv9CuoQ1cP5itL6S9) after the owner said "do it": Check
  yourself questions, a daily review, a rulings grid for wudu, root and Quran data on word pages,
  spelling-tolerant search, a progress map, and Reading settings.
- **Why:** the app could only be read. These let a learner test and keep what they read, compare
  schools at a glance, and find things, without changing how lessons are written.
- **Judgment calls:**
  - Questions are optional, shown as a card before "Done". Finishing a lesson never needs them.
  - Questions ask what a named book or school says, never which view is right. Every hand-written
    question points at the quote that answers it, and the answer screen shows that quote. 80 were
    written by hand for 26 lessons; each lesson's Arabic phrases also give a "What does this mean?"
    question automatically.
  - Review is a card on My path, not a third tab, to keep the two-tab structure the owner chose.
  - Review grades itself from the answer (right = remembered, wrong = forgot) instead of asking the
    learner to rate themselves, which the mock-up had proposed. It is one tap less and harder to fool.
  - Schedule: FSRS (package `fsrs`, MIT), no learning steps, at most 20 new questions a day. A wrong
    answer in a review session comes back once at the end of that session.
  - No streaks, no daily goals, no reminders. The progress map counts lessons read and questions
    known (answered right at least twice), nothing about days in a row.
  - Rulings grid: marks are words plus a symbol, never colour alone. "–" means the school's manual,
    as quoted in the lesson, does not list the item; it does not claim the school has no view. Every
    cell was taken from the lesson's own quotes, and tapping it shows that quote. Only the wudu
    lesson has a grid so far.
  - Quran data: first built from the Quranic Arabic Corpus morphology 0.4 (from a GitHub mirror),
    then taken back out before merging. The corpus calls itself GPL, but its FAQ limits use to
    non-commercial research and the file's terms forbid changing it; a non-commercial limit is not
    compatible with the app's GPL v3 (raised by the coordinator). The root-card code stays and hides
    itself when the data files are absent. The coordinator decided overnight (the owner was asleep and can change it): find an openly
    licensed dataset, and don't ask the corpus for permission. Best candidate so far: MASAQ (Mendeley
    Data 9yvrzxktmr, version 5, CC BY 4.0), built from the Tanzil text rather than the corpus, with
    roots and stems for each morpheme. data.mendeley.com is blocked from the build machine, so the
    owner needs to allow that host before it can be checked and added in a new PR.
    Word-form transliterations are generated by a script and short root meanings were written for
    the app.
  - Search shows a word only once the glossary gives its Arabic and meaning, so it never shows a
    bare transliteration.
  - Check questions store the words they were matched on, and a test fails if a lesson edit moves
    the quote. This caught a real shift when the Ash'ari lesson gained al-Baqillani's quotes.
  - Deferred: dark mode (touches every screen's colours; better after the fix PRs merge), more grids,
    lessons in steps, audio.

## 2026-12-11 (lesson-writing thread, branch claude/overnight-lessons)

### Lessons written in path order
- **What:** the Foundations lessons that were placeholders: the five pillars, the six
  articles of faith, twenty core words, the map of Sunni/Shia/Ibadi, and the
  disciplines of Islamic learning.
- **Judgment calls:**
  - *Five pillars:* the Twelver side is not forced into the Sunni five. al-Kafi's
    chapter on the pillars has a five-item list with walaya, a three-item list and a
    list with the testimonies; all three are shown with al-Majlisi's gradings rather
    than picking one.
  - *Six articles:* the Twelver counterpart is the five "roots of religion" from
    al-'Allama al-Hilli's creed, with the commentator's own note that al-Hilli's
    "consensus of all scholars" means the Twelver community.
  - *Map:* the Ibadis are described twice, once by the outsider al-Shahrastani and once
    by the Ibadi theologian al-Warjalani. The claim that Ibadis reject the label
    "Khawarij" was left out until an Ibadi text saying so is found (open issue).
  - *Vocabulary* is marked "draft", not "sourced": the word meanings are not yet backed
    by a classical dictionary.
  - Population figures come from Pew Research (2009), the only figures used.

### Independent review before the PR
- **What:** a separate reviewer agent re-read every quote of the first four lessons in
  its full context and checked translations and neutrality. Its findings were checked
  against the sources and applied (commit "Apply independent review…").
- **Why:** the owner asked for quality over speed; a reviewer that did not write the
  lesson catches cut-off qualifiers and wrong speakers that the writer misses.

### Corrected a quote in an earlier lesson
- "Zaydi fiqh": al-Shahrastani's sentence had lost a "wa-" and a spelling; now exact.

### Page checks through the owner's PC
- lib.eshia.ir only answers from the owner's PC, so the Remote Control session there
  checked al-Kafi (book 11005) and al-Hilli (12178) page by page. The Mahdi Muhaqqiq
  edition of al-Bab al-Hadi 'Ashar with its commentaries is not on the site, so the
  commentary quote has no page link yet (open issue in the lesson).

## Lessons batch 4 (2026-12-11, overnight)

- **What:** four lessons: "Compilation under Abu Bakr and Uthman", "Isnad and matn",
  "Khawarij, Murji'a and Mu'tazila", "How the schools read God's attributes", with 13 new
  terms.json records and a book record for al-Juwayni's Luma' al-Adilla.
- **Judgment calls:**
  - *Compilation:* the Twelver side is labelled "al-Murtada, as reported by al-Tabarsi",
    not "the Twelver view", because al-Tabarsi gives the completed-in-his-lifetime
    argument as al-Murtada's, while his school-level claim is only that nothing is missing.
  - *Early sects:* no Murji'i text is quoted (the lesson says so); the Murji'a appear as
    al-Shahrastani and the Mu'tazili handbook describe them. al-Shahrastani files the
    Ibadiyya among the Khawarij, al-Warjalani lists them apart; both are shown. Both
    stories of how the Mu'tazila got their name are shown in a "disputed" note.
  - *Attributes:* Ibn Qudama's tafwid and Ibn Taymiyya's "meaning known, how unknown" are
    shown as two Athari readings; al-Ibana and al-Juwayni as two Ash'ari layers. Ibn
    Taymiyya's consistency argument against those who affirm some attributes and
    interpret others is reported as his argument, beside al-Juwayni's own stated reason,
    not as the app's own consistency flag.
  - al-Albani's footnote to al-Tahawi §62 is quoted from the Shamela page (footnotes are
    not in the digital text), first sentence only.
- **Page checks through the owner's PC:** Majma' al-Bayan 1/42-43, al-Ri'aya 1/50, 52, 53,
  al-Kafi 1/10 (with its Mir'at al-'Uqul footnote) and al-I'tiqadat 27 and 45.
  al-I'tiqadat p. 45 reads "al-'arsh" where the OpenITI copy has the slip "al-'ard".
- **Independent review:** a reviewer agent re-read every quote in context and raised 21
  points. All were checked against the texts and applied, among them: the Throne's second
  meaning (knowledge) restored in al-Saduq; al-Ibana's explicit rejection of "took
  control" added; al-Saduq's sentence on originated attributes of action quoted; Ibn
  Taymiyya's Tadmuriyya named for 3/25-26; al-Tahawi's grave sinner described as a
  believer, with §61 and the rest of §68; the Ibadi view tied to the Fire; al-Shahid
  al-Thani's "sanad and isnad are two things" and "hadith from the imam" passages added;
  'Ali's "'an mala' minna" translated as "in consultation with a group of us".
- **Tools:** qcheck.py now also covers al-Ibana, Lum'at al-I'tiqad, Kitab al-Tawhid,
  Luma' al-Adilla, al-I'tiqadat and Sharh al-Usul al-Khamsa, ignores HTML and markdown
  markup in the digital texts, and treats hamza-seat spellings as equal.

## Audit F22: each school's own usul on weak reports and analogy (2026-12-11)

- **What:** in "How each madhab ranks its sources", the Hanafi, Maliki and Shafi'i rows now quote
  al-Sarakhsi's Usul (1/144, 341, 360), al-Qarafi's Sharh Tanqih al-Fusul (pp. 379, 387) and
  al-Shafi'i's Risala (p. 464) beside Ibn al-Qayyim. Two new book records.
- **Judgment call:** the schools' own books qualify Ibn al-Qayyim's picture, and the lesson now
  says so: al-Sarakhsi lets sound analogy win against a non-jurist narrator such as Abu Hurayra
  when the community has not accepted the report, and al-Qarafi reports Malik as putting analogy
  ahead of a solitary report, with two views in the school (Qadi 'Iyad, Ibn Rushd). The tip note
  was rewritten to match instead of keeping "every imam agrees in broad terms" unqualified.
- al-Risala p. 465 ("I know none of them whose mursal is accepted") was left out: the Shamela page
  reads "a'laman" where the digital text has "a'lamu", and it was not needed for the row.

## Lessons batch 5 (2026-12-11, overnight)

- **What:** three lessons: "Mutawatir and ahad" (hadith sciences), "Wash or wipe the feet?
  Quran 5:6 read two ways" (tafsir) and "Istihsan and maslaha" (usul al-fiqh), with nine
  new terms.json records (mutawatir, ahad, mashhur, mash, ghasl, nasb, jarr, khuff,
  maslaha) and book records for al-Mustasfa, al-Tusi's al-'Udda and Ibn Idris's al-Sara'ir.
  The tip in "Choosing a tradition 3" now points to the Quran 5:6 lesson.
- **Judgment calls:**
  - *Mutawatir:* al-Murtada's condition on the hearer is quoted from the editor's footnote
    in al-Ri'aya (p. 64, citing al-Dhari'a 2/491-492). The footnote is not in the OpenITI
    copy, so qcheck can't confirm it; it was read on the owner's PC and is listed in
    openIssues.
  - *Quran 5:6:* al-Tabari's view is shown in his own words, and a separate note shows how
    al-Qurtubi, al-Tusi and al-Tabarsi each report it differently. "al-Tabarsi" is spelled
    as in books.json and the earlier lessons.
  - *Istihsan:* no Twelver istihsan or maslaha section was found in al-Tusi's al-'Udda or
    al-Murtada's al-Dhari'a (both scanned in full on the owner's PC). The Twelver row uses
    al-Tusi's rejection of analogy (al-'Udda 1/8) and Ibn Idris's sentence naming istihsan
    as void (al-Sara'ir 2/170), and the gap is in openIssues.
  - al-Qarafi's edition prints "وليس كذلكن", an evident slip for "كذلك" (Shamela page
    checked). It is quoted as printed, with a note in the translation.
- **Page checks through the owner's PC (rounds 16-20):** al-Ri'aya 62-71, al-Khilaf 1/89-92,
  Majma' al-Bayan 3/281-289, al-'Udda (vol. 1 and the istihsan/qiyas chapters),
  al-Dhari'a 2/199 and al-Sara'ir 2/170. Shamela offsets for al-Sarakhsi (vol. 1 -8,
  vol. 2 +371), Tadrib vol. 2 (-23), al-Tabari vol. 10 (+5268), al-Qurtubi vol. 6 (+2097,
  also checked at 6/94), al-Mustasfa (-2), Sharh Tanqih al-Fusul (-2) and the Risala
  (+85) were confirmed with WebFetch.
- **Independent review:** a reviewer agent re-read every quote in context and raised 17
  points. All were checked against the texts and applied. The three that changed meaning:
  al-Qarafi's "but it is not so" restored (he rejects al-Baji's definition; his own is
  Abu l-Husayn's); the Risala sentence against istihsan is the interlocutor's, agreeing
  with al-Shafi'i, and is now labelled so; al-Tabarsi's reply to the hadith evidence
  (solitary reports can't override the plain Quran; opposing reports; the heels hadith
  was about urine) added. Others: al-Qurtubi's own list of those who held wiping, al-Nahhas's
  rejection of case by proximity and al-Qurtubi's "decisive" argument from the soles;
  al-Tabari's wiping-side reports; the closing paragraphs narrowed to what each author
  says; "God accepts no prayer" instead of "invalidates"; "our group is agreed on it";
  al-Zajjaj named for "not allowed in the Quran"; al-Sarakhsi's strength-of-effect rule
  and the case where analogy beats istihsan; al-Ghazali's "or close to certain"; the
  mashhur contrast redrawn as Hanafi usul against hadith terminology (Ibn Hajar and
  al-Bulqini in the Tadrib), with al-Jassas's dissent and the mashhur's use to add to a
  Quranic ruling; al-Shahid al-Thani's tawatur of meaning; "no fixed number" attributed to
  al-Suyuti and al-Shahid al-Thani; the istihsan glossary entry made neutral.
- **Tools:** qcheck.py now covers al-Mustasfa, al-Tabari, al-Qurtubi and al-Khilaf, drops
  «N» footnote markers and a space before a closing bracket.

### Library: book pages and comparing two books (improvements thread)
- **What:** Library > All books lists the 61 books in books.json, oldest first, with school filters;
  each book has a page; any two can be compared side by side, with the lessons that quote both or
  only one of them.
- **Why:** owner asked overnight to continue on what can be done without them; this was on the
  improvements list. The Library section had no way to see the books the lessons rest on.
- **Judgment calls:**
  - Only facts already in books.json are shown (author, death year, school label, edition, link).
    The "why it matters / strengths and weaknesses" profile the curriculum calls for is left as
    "still to be written" rather than filled with unsourced text.
  - "Quoted in" counts quotes and hadith blocks that name the book; "see also" Library cards are not
    counted as quotes.
  - Death years show both CE years a hijri year can fall in (593 AH = 1196–97 CE), computed from
    the mean hijri year, so a date near the turn of a CE year can be off by a few days.
  - School filters match words in the existing school labels ("Shafi'i, Ash'ari" appears under
    both Shafi'i and Creed). The labels themselves were not changed.

### Scholars through time (improvements thread)
- **What:** a timeline in the Library of the 48 authors whose death year is in books.json, grouped
  by hijri century, with a filter by field.
- **Judgment calls:**
  - "Field" is worked out from where the lessons quote an author (the section of each quoting
    lesson), not from a label someone assigned. So al-Bukhari shows under the fields that quote
    him today; the picture grows as lessons are added. The dot colour is the field with the most
    quotes; the card lists every field, so colour is never the only signal.
  - Authors whose death year is not recorded are left off the timeline rather than placed by guess.
  - Only authors the app quotes are shown. A general timeline of scholars needs sourced dates for
    people the lessons do not cite yet, and is left for later.
### Rulings grid for hajj (improvements thread)
- **What:** a second grid, in "The rites of hajj": six rites by five schools, each cell from a quote
  already in the lesson.
- **Judgment calls:**
  - Grids were checked for the other comparison questions too. Most are a single yes/no question
    (forgetful eating, zakat on a child's wealth), which the school list already shows, or would be
    mostly dashes because the quoted texts don't address every row (combining prayers by reason).
    A grid that is mostly "not in the quoted text" would mislead more than help, so only hajj got one.
  - Ibn Abi Zayd (Maliki) says farida (obligatory), not rukn (pillar); the grid's "yes" reads
    "a pillar (or obligatory)" and each Maliki cell says which word he uses.
  - The Hanbali cells for ihram and sa'y are "depends" because the school's own books differ
    (Zad al-Mustaqni' vs Ibn Qudama's 'Umda and al-Kafi), as the lesson explains.
  - Grid cells may now point at a quote in another block of the lesson, and each cell stores the
    words it was matched on so a test catches a lesson edit that moves the quote.

### Dark mode (improvements thread)
- **What:** every screen now takes its neutral colours (page, card, text, lines) from one place,
  `lib/theme/app_colors.dart`, with a light and a dark set. Settings > Reading has an Appearance
  choice: Phone (default), Light, Dark.
- **Judgment calls:**
  - Default is to follow the phone, so nobody's app changes look unless their phone is in dark mode.
  - The subject colours the owner approved are kept as they are for bars, dots and buttons. Where a
    subject colour is used for text or icons in dark mode, it is lightened just enough to reach
    4.5:1 contrast; a test checks this for every subject.
  - App bars keep their subject colour with white text in both modes.
  - The setting sits under Reading rather than its own page, next to the other comfort settings.

### Quran root cards from MASAQ (improvements thread)
- **What:** the root card on word pages is back, built from MASAQ v5 (CC BY 4.0), which the owner
  downloaded because the site's download sits behind a browser check. Credit is on the About page
  and in assets/quran/README.md.
- **Owner's call:** MASAQ has no root column. Asked on a card; the owner chose hand-checked roots for
  lesson words only (over leaving cards off, or asking the QAC team).
- **Judgment calls:**
  - Candidate stems were found by rule, then every stem was accepted or rejected by its gloss. Where
    one stem spelling covers two roots, a rule narrows it by tag or by the vowelled word: ṣallā
    (pray, ṣ-l-w) vs yaṣlā (burn, ṣ-l-y) by the doubled l; sunna vs sana (year) and sinn (tooth) by
    the doubled n; awlā "nearer" (w-l-y) vs ūlā "first" (ʾ-w-l) by tag.
  - Totals were compared with the Quranic Arabic Corpus counts we had before: r-s-l 513, k-f-r 525,
    ʿ-m-l 360, ʾ-l-h 2851 match exactly; w-l-y is 232 against 233.
  - kāfūr (camphor) is kept under k-f-r, as the dictionaries list it.
  - Forms are shown as written in the Quran, without attached "and", "the" or pronouns, and verbs in
    the perfect where one occurs. Forms that read the same are merged.
  - New lesson terms whose root is already checked now get the card too (hadith, ijma, haram,
    masum, mujtahid, athar, quran). Other new terms (hajj, zakat, iman...) need their roots checked
    first; that is the next batch.

## Lessons batch 6 (2026-12-11, morning)

- **What:** four lessons drawn from the forum-questions report (docs/forum-questions-report.md):
  "The five rulings: obligatory to forbidden" (usul al-fiqh, new module "rulings"),
  "Sharia, fiqh and fatwa: who decides?" (foundations, new module "authority"), "How the
  prayer is performed, school by school" (fiqh, prayer) and "Angels, jinn and the unseen"
  (aqeedah, new module "unseen"). Each has a roadmap step and a prerequisites.json line.
  New terms.json records: hukm, mandub, mubah, makruh, nafl, mujtahid, fatwa, mufti, rakah,
  ruku, sujud, sadl, qabd, fatiha, basmala, amin, ghayb, malak, jinn, iblis. New book
  records: Rawdat al-Nazir, al-Hilli's Mabadi' al-Wusul, al-Kashshaf, al-Ash'ari's Maqalat
  al-Islamiyyin.
- **Judgment calls:**
  - *Order on My path:* the five rulings come right after the sources lesson, and the prayer
    lesson lists it as a prerequisite, because the prayer lesson uses the Hanafi fard/wajib
    split (the Fatiha is wajib, not a pillar). "Sharia, fiqh and fatwa" comes after the map
    of disciplines. The unseen lesson sits after prophethood in "Belief in depth".
  - *Twelver sources while the owner's PC is offline:* the Remote Control device did not
    answer this morning, so lib.eshia.ir pages could not be checked. Twelver usul is quoted
    from al-Hilli's Mabadi' al-Wusul (OpenITI, no page link yet), fiqh from Shara'i' on
    ketabonline, and the unseen lesson cites al-Tabarsi with lib.eshia links taken from the
    OpenITI copy of the same printing; all are listed in openIssues as unchecked.
  - *al-Tusi and al-Mufid on Iblis* are quoted through al-Tabarsi's report, not their own
    books; this is said in the position labels.
  - *Maliki raising of the hands at the bowing* is described from what Khalil and the
    Risala mention, without claiming they forbid it; a direct Maliki text is in openIssues.
  - *F23* (al-Qarafi's charge against al-Juwayni and al-Ghazali) is still held back: it rests
    on an opponent's summary until al-Ghiyathi and Shifa' al-Ghalil are quoted.
- **Shamela offsets drift:** al-Hidaya's prayer chapter is +11 (not +8), the Minhaj's prayer
  chapter has id = page (not -1), Khalil splits pages (p. 33 = ids 39 and 40), and the
  Risala's p. 146 is id 173. Every link in this batch was fetched; the ids are listed in
  project memory.
- **Independent review:** a reviewer agent re-read every quote in context. It found no
  mistranslation and raised 20 overclaim and wording points; all were checked against the
  texts and applied. The ones that changed meaning: al-Hilli allows a non-mujtahid to relay
  a living mujtahid's fatwa; al-Sistani's "invalid" means "cannot be relied on unless known
  to be correct", and his rule when mujtahids are equal; al-Qarafi's own consensus rule
  (any Muslim, not "a new Muslim") separated from al-Zanati, with his narrowing of "easy
  rulings"; Malik's layperson taqlid shown as an exception made out of necessity; al-Sarakhsi's
  "judged astray"; al-Ghazali's fourth meaning of makruh; al-Zamakhshari also allows a
  disconnected exception; al-Ash'ari's creed no longer counted as saying a jinni enters the
  body; the Ja'fari list of what one may prostrate on now includes paper and the heat
  exception. An unsourced line ("no single office whose fatwa binds everyone") was removed.
- **Tools:** qcheck.py now covers Rawdat al-Nazir, Mabadi' al-Wusul, al-Kashshaf, Maqalat
  al-Islamiyyin and Tafsir Ibn Kathir (the seven earlier Ibn Kathir quotes now pass a
  machine check too); it also accepts a footnote digit before "؛" or "." and ignores "-".

## "You may have heard..." boxes (2026-12-11, afternoon)

- **What:** the owner approved boxes that correct common myths. They are a new note kind,
  `myth`, with `claim` (the commonly heard statement) and `markdown` (what the sources say).
  The schema requires at least one source, and the app shows the box in indigo under the
  headings "You may have heard…" and "What the sources say". Claims are included in lesson
  search. First two uses: "Touching a woman always breaks wudu" (fiqh.purity.1) and "Every Sunni
  prays with the hands folded; praying with the arms at the sides is only a Shia practice"
  (fiqh.prayer.3). Both are answered only from quotes already in those lessons.
- **Judgment calls:**
  - *Rules for writing them* (CONTRIBUTING.md): only for a claim that is commonly made and
    that the lesson's own quotes settle; the correction describes the books school by school
    and takes no side; never about Muslims as people; no outside historians' dating (the
    owner declined that).
  - *Colour:* indigo, so the box does not clash with any subject colour or with the red
    "Disputed" and cyan "Tip" notes.
- **Next uses** (after batch 7, PR #48, merges): "Islam bans all music with no exceptions"
  (the manuals allow the frame drum at weddings) and "the schools agree a woman's face is awra"
  (in prayer every manual quoted excepts the face).

## Lessons batch 7 (2026-12-11, afternoon)

- **What:** two lessons from the forum-questions report: "Awra and hijab across the schools"
  (fiqh, new module "Dress and covering", on My path after the prayer lessons) and "Music and
  singing: a disputed matter" (fiqh, new module "Music and entertainment", on My path at the
  end of "How the sources are judged", since half of it is about judging one hadith's chain).
  New terms.json records: awra, khimar, ama, maazif, ghina, daff, muallaq. New book records:
  Fath al-Bari, Mawahib al-Jalil.
- **Judgment calls:**
  - *Scope of the music lesson:* the forum list grouped music with images and other disputed
    matters; this lesson covers music and singing only, and images are left for their own lesson.
  - *Ibn Hazm as a sixth position:* the four Sunni manuals and al-Hilli are joined by the Zahiri
    view, because the best-known dissent on instruments is his, and the hadith masters' replies
    to him (Ibn al-Salah, Ibn Hajar) show how a suspended (mu'allaq) report is judged.
  - *Ibn Taymiyya's "no dispute among the followers of the imams"* is reported as his claim, in
    a "disputed" note listing the differences the manuals themselves record.
  - *Ketabonline volumes:* the Shara'i' edition on ketabonline is split into six 500-page parts
    and its page labels restart in each part; quotes are cited as part/label (e.g. 6/13), with
    the part in the link.
- **Shamela ids:** every link was fetched; Fath al-Bari's ids do not follow the OpenITI index
  (10/52 = 5813), Muhalla and Mawahib are index -1. The ids are in project memory.
- **Independent review:** a reviewer agent re-read all 31 quotes in context and raised 6
  must-fix points and 11 others; all were checked against the texts and applied. The ones
  that changed meaning: al-Nawawi allows looking for a need and recommends it for a suitor;
  Ibn Qudama's two reports on hands and feet concern the suitor only; al-Hidaya's "even singing
  to the beat of a stick"; the Mawahib passage is Ibn Rushd quoted by al-Hattab; al-Hilli's
  book of testimony rules directly on singing and instruments (the frame drum is only disliked,
  at marriage contracts and circumcisions); Ibn Hazm's own conclusion that instruments are
  lawful is now quoted, not inferred from his sale rule (Abu Hanifa allows the sale too). Ja'fari
  and Maliki texts on looking were added, with Ibn Qudama's reports on the hands in prayer and on
  a man's awra.

## Lessons batch 8: method and scholars' training (2026-12-11, afternoon)

- **What:** the two lessons proposed in docs/curricula-report.md part 5.2, which the owner chose
  in the curricula thread. "How this app describes Islam" (foundations.method.1, new module "How
  the lessons work", on My path right after the shahada) and "How scholars are trained"
  (foundations.authority.2, after "Sharia, fiqh and fatwa", in "The sources" before the sources
  of law). New terms.json records: sharh, hashiya, mukhtasar, ijaza, hawza; the matn and marja
  glosses were widened. CONTRIBUTING.md gets the report's "What lessons never do" list.
- **Judgment calls:**
  - *Primary texts where possible:* the genres are shown from the books themselves (Khalil's
    own introduction and its codes, al-Marghinani on why he wrote al-Hidaya, al-Suyuti's
    commentary wrapped around al-Nawawi's base text, Ibn Khaldun on abridgements and on three
    passes of teaching). The institutions (Dars-i Nizami, hawza levels, al-Azhar) rest on
    encyclopedia and teaching-site pages for now, with short exact quotes; replacing them with
    the institutions' own syllabi is an open issue. Medina is left out until its texts can be checked.
  - *No outside historians' dating:* left out, as the owner decided.
  - *library.how-to.1 not a prerequisite:* the report suggested it, but that lesson is still a
    placeholder, so authority.2 builds on authority.1 only.
- **Independent review:** a reviewer agent checked all 25 citations (book quotes in OpenITI, web
  quotes on their pages). Its 8 must-fix points were applied: a Tadrib page (447, not 448), the
  method lesson's claims narrowed to match the About screen ("wherever an online copy exists",
  Ibn Qudama's excuse limited to points without decisive proof), Khalil's "a group" (not "students")
  and his disputed death date, unsupported wording on al-Azhar and the hawza removed, and a claim
  about a Library feature that does not exist replaced with Ibn Khaldun's account of graded teaching.

## More "You may have heard..." boxes (2026-12-11, afternoon)

- **What:** two boxes each in fiqh.music.1 and fiqh.dress.1, answered only from quotes the
  lessons already carry.
- **Judgment calls:**
  - *One myth from each direction.* A strict myth and a lenient one in each lesson ("all music is
    banned" / "the ban is modern"; "the face is awra for all" / "the hair was never required"), so
    the boxes correct claims on both sides and favour neither.
  - *No claim beyond the quotes.* The face box says later manuals that discuss covering the face
    are not yet quoted, instead of describing them from memory.
  - *Fix found while writing:* the music summary said all Sunni manuals allow the frame drum at a
    wedding; al-Hidaya's passage does not mention it (checked in the OpenITI copy), so the
    sentence now names the Maliki, Shafi'i and Hanbali manuals only.

## Lessons batch 10: marriage and the afterlife (2026-12-23, evening)

- **What:** fiqh.family.1 and aqeedah.eschatology.1, each with 14 check questions (the owner asked for
  quizzes; pass mark 80%), and five glossary terms (qiyama, sirat, mizan, adhab-al-qabr, shafaa).
- **Judgment calls:**
  - *Hard rulings kept whole.* Following the owner's note that school textbooks sugarcoat, the marriage
    lesson states plainly that the Maliki, Shafi'i and Hanbali manuals let a father marry off an adult
    virgin without her permission, and that minors may be married off; the afterlife lesson includes the
    creed that leaves the fate of dead children to God's will, a topic a Saudi textbook removed in 2019
    (textbooks report, PR 68). The striking in Quran 4:34 is left to a later lesson on the spouses' duties
    and listed as an open issue, so that it is quoted in full there, not in passing here.
  - *The Mu'tazila from their own book.* Al-Ash'ari reports that the Mu'tazila deny the punishment of the
    grave; their own manual says they affirm it. Both are quoted in a "disputed" note, and the position
    follows the Mu'tazili book.
  - *Names kept to three in the prose* (al-Tahawi, al-Ash'ari, al-Saduq), with others in the source
    labels, per the people-cards thread's rules.
  - *Stage left alone:* the eschatology lesson keeps its placeholder stage; the curricula thread's PR 68
    moves it into the new early belief stage.
- **Checks:** every quote matched in its OpenITI copy (qcheck) and the Shara'i' quotes on ketabonline; all
  Shamela page ids opened. The Twelver pages on lib.eshia.ir were checked from the owner's PC.
- **Independent review:** a reviewer agent found 17 points, mostly cuts that stopped before a qualifier
  (al-Hidaya's report that Abu Hanifa voided a marriage to an unequal husband and the minor's option at
  puberty; the Maliki executor and the orphan of ten; al-Tahawi's "he may punish them in the fire first";
  the Mu'tazili manual putting the grave punishment between the two trumpet blasts). Each was checked in
  the Arabic and fixed.

## Names and people (2026-12-23)

- **Why:** the owner gets lost in the number of Arabic and scholars' names, and asked that learners see how people are
  connected or why they matter, without too much at once. Some lessons name more than 20 people and titles.
- **What:** people.json (cards, connections, groups), lesson_people.json, tappable names, "People to know" in lessons,
  "Who's who" with a check, the lesson foundations.names.1, and naming rules for writers in CONTRIBUTING.md.
- **Basis:** learners do better when they meet the main names and what they do before the explanation (Mayer's
  pre-training principle), and when material comes in parts. A bare name is hard to remember because it means nothing
  by itself, so the cards tie it to one fact, one connection and, where a source gives it, the meaning of the name.
- **Judgment calls:**
  - *Three per lesson, five per group.* Everyone else is explicitly optional.
  - *The card stays short.* Arabic, sources and books are one tap further.
  - *A quiet dotted underline,* only at the first mention in a passage and never inside italics, where a name is part of a
    book title.
  - *Groups name no later people.* A tie is shown only once both people have been introduced.
  - *Sources:* al-Dhahabi's Siyar and al-Zirikli's al-A'lam for most cards. Twelver scholars rest on Twelver books
    (al-Najashi, al-Tusi's Fihrist, al-Hurr al-'Amili, Muhsin al-Amin, al-Kafi). Al-Dhahabi's hostile entry on
    al-Qadi al-Nu'man is not used.
  - *Separate files,* so that lesson writers and this feature do not edit the same files.
- **Same name, other person:** a card can list phrases where its name means someone else (`notWhen`), because two
  lessons mention a later Abu Bakr. The "al-Juwayni" whom al-Suyuti quotes on memorizing may be the father of
  Imam al-Haramayn, so that name is left without a card there. All underlined names in all lessons were read once against their sentence.
  lessons mention a later Abu Bakr. All underlined names in all lessons were read once against their sentence.
- **Names in the review:** one "Who is this?" card per person, from the day after the lesson, so that the learner has to
  recall the name instead of reading it off the screen. The lesson's own check is unchanged. The wrong options come
  from the person's own group and may include people not met yet.

## Quran roots, second batch (2026-12-23, improvements thread)
- **What:** 72 more hand-checked roots in tool/quran_roots_reviewed.json, for 77 glossary terms
  that had no root card. The owner's earlier call (hand-checked roots for lesson words) covers it.
- **Judgment calls:**
  - Left without a root card: phrases (ahl al-bayt, usul al-fiqh, arkan al-iman...), names of
    schools (Ashʿari, Maturidi, Zaydi, Ismaʿili, Ibadi), the coined word basmala, and words whose
    root is disputed: Iblis (Arabic b-l-s or a loan), ghinaʾ, hashiya. A wrong root card would
    mislead more than none.
  - Where one stem spelling covers two roots, a rule narrows it: ḥill "lawful" vs yuḥallawna
    "adorned"; yastakhiffūna "find light" vs yastakhfūna "hide"; ḥājja "argued" vs ḥāja "need";
    the verb ʿāda "returned" vs the people ʿĀd; madīna "city" vs Madyan; yaṣifūna "describe" vs
    ṣaff "row"; murjawna "deferred" vs maraja "released".
  - irjaʾ is given root r-j-ʾ, with murjawna (9:106) and turjī (33:51), which the dictionaries put
    there as the form without hamza.
  - One stem spells both jinn and janna (garden); the card lists them as separate forms by gloss.
  - Totals match the Quranic Arabic Corpus for ʿ-l-m 854, k-t-b 319, s-l-m 140, n-f-s 298,
    m-l-k 206, ṣ-l-ḥ 180 and ḥ-k-m 210; ʾ-m-n is 878 against 879.
  - Eight roots have no word in the Quran (n-d-b, b-w-ḥ, s-d-l, ʿ-z-f, d-f-f, kh-ṣ-r, besides
    q-y-s and w-ḍ-ʾ); their cards show the meaning only.
  - Shown forms: verbs keep their own prefix (ya-, tu-), and a dropped hamzat al-wasl is put back
    after "and"/"so" is removed (istakbarta, not stakbarta).
  - The content check now warns (not fails) when a glossary term has no root decision: either a
    root in TERM_ROOTS or a reason in no_root (tool/quran_roots_reviewed.json). The coordinator
    agreed to it as a warning.

## Lessons batch 9 (2026-12-23)

- **What:** fiqh.prayer.2 (travel prayer) and fiqh.food.1 (halal food) written from placeholders;
  foundations.core-beliefs.1 gets its two open Twelver sources and is marked sourced.
- **Judgment calls:**
  - *Gaps picked:* both topics come from the forum-questions report and were already on the roadmap
    as placeholders, so no new ids or path changes were needed.
  - *Zahiri column only where checked:* Ibn Hazm is quoted in the travel lesson; the food lesson
    leaves him out (the passage was not found reliably) and lists that as an open issue.
  - *Opponents' reports kept as reports:* where al-Hidaya reports Malik's or al-Shafi'i's view, the
    lesson shows the school's own manual next to it in a "disputed" note instead of choosing.
  - *Two myth boxes in the food lesson, one from each direction* ("never halal" for meat of Jews and
    Christians, "all seafood is halal").
  - *New terms:* rukhsa, azima, dhakat, tasmiya, mayta, ahl-al-kitab (records in terms.json). The
    `sunna` gloss now also gives its sense as a ruling (recommended, not required).
- **Independent review:** a reviewer agent read every quote in context. Its 6 must-fix points were
  applied after checking each one on Shamela: al-Hidaya's own verdict that the dislike of horse meat is
  prohibitive, the Ja'fari scaleless fish and shrimp, Khalil's water dog and pig, the food intro limited
  to land animals, Khalil's note that the Mudawwana requires being pressed to combine, and al-Hilli's
  report of the other view on shared prayer times. Its "consider" points were also applied.

## Lessons batch 11: character and funerals (2026-12-23, night)

- **What:** fiqh.akhlaq.1 written from its placeholder; new lesson fiqh.funerals.1 (new module
  "Death and funerals" in Fiqh, on My path after fiqh.prayer.2, built on fiqh.prayer.3 and
  aqeedah.eschatology.1). Both come from the textbook report's ranking.
- **Judgment calls:**
  - *Hard rulings kept whole (owner's no-sugarcoating rule):* al-Hidaya's washing of an unbelieving
    relative "the way an impure garment is washed" and throwing the body into a hole; al-Hidaya's
    reason for not greeting dhimmis first ("the dhimmi is humiliated"); Ahmad's refusal to attend a
    Jahmi's or a Rafidi's funeral, with his "whoever wishes may attend them".
  - *Both directions in the myth boxes:* answering a Jew's greeting ("not allowed" is a minority view
    al-Nawawi reports from Malik) and greeting them first (the schools quoted say no); women at funerals
    (disliked in the Hanbali manual, not forbidden) and the "24 hours" burial rule (no manual quoted sets
    hours).
  - *A dispute inside one collection:* 'Umar's "the dead are punished by their family's weeping" and
    'A'isha's reply are both shown from Sahih al-Bukhari, without choosing.
  - *Batch 10 still needs its people lines:* lesson_people.json is not on main yet (PR 86), so the
    lines for batches 10 and 11 wait for it.
  - *New terms:* khuluq, adab, riyada, salam, dhimmi, janaza, fard-kifaya, talqin, shahid, niyaha, taziya.
- **Independent review:** a reviewer agent read every quote in context and found 15 points. Each was
  checked in the Arabic and applied. The one severe point: the akhlaq myth box said every text
  explains how to answer a Jew's greeting, but al-Nawawi reports a group, and a transmission from
  Malik, who did not return it. Other fixes: "all manuals" claims narrowed to the manuals actually
  quoted, Ahmad's words given whole, al-Ghazali's exception for justice, and the Risala's rule on the
  reply quoted to its end.
## Saved lessons and words (2026-12-23, improvements thread, owner's 48-hour hand-over)
- **What:** a bookmark button on lesson and word pages, and a Saved screen from the top bar.
- **Judgment calls:**
  - One list for lessons and words, lessons first, newest first in each; no folders or notes
    yet, to keep it simple for a beginner. Notes can come later on the same store.
  - Saved items are kept on the phone only (shared preferences), like progress; nothing leaves it.
  - A saved lesson or word that a later version removes is hidden, not deleted, so it comes back
    if the item returns.
  - Removing shows Undo, in the list and on the page, so a stray tap loses nothing.

## Glossary A to Z (2026-12-23, improvements thread, owner's 48-hour hand-over)
- **What:** a Glossary screen at the top of Explore listing every term in terms.json.
- **Judgment calls:**
  - Words are filed by their transliteration, ignoring "al-", accents, ʿayn and hamza, so ʿaql
    is under A and al-fātiḥa under F. A beginner knows the sound, not the Arabic spelling.
  - The filter uses the same spelling-tolerant matching as search, over the transliteration,
    the meaning and the Arabic.

## Private notes per lesson (2026-12-23, improvements thread, owner's 48-hour hand-over)
- **What:** a "My note" card at the end of each written lesson, above Check yourself.
- **Judgment calls:**
  - Saved with an explicit "Save note" button, not on every keystroke, so a learner always knows
    what is kept. Emptying the note removes it.
  - Kept on the phone only (shared preferences), capped at 4,000 characters per lesson.
  - Not shown on lessons that are not written yet.

## Easier reading: spacing and calmer motion (2026-12-23, improvements thread, owner's 48-hour hand-over)
- **Why:** the owner asked what neurodivergent learners need. The research is in
  docs/gamification-research.md (gamification thread): wider letter spacing helped readers with
  dyslexia most clearly; autistic students asked for movement only where it helps.
- **Judgment calls:**
  - Ordinary settings under Reading, for anyone; no diagnosis is asked or stored.
  - Three steps (Normal, Wider, Widest); the widest is about the WCAG 1.4.12 amounts at body size.
  - Arabic is never spaced, because its letters join; every Arabic style sets spacing to 0.
  - No special dyslexia font: the studies for one were not checked.
  - Calmer motion also tells widgets that animations are off. "Back to the default sizes"
    resets spacing too, but not motion or appearance.

## Lessons in steps (2026-12-23, improvements thread, owner's 48-hour hand-over)
- **Why:** from the neurodivergent-learner research (docs/gamification-research.md): long text in
  sections, and finding one's place again. Lessons have no headings, so a heading list was not
  possible; steps give the same help.
- **Judgment calls:**
  - A setting, off by default; the full page stays the default.
  - A step closes after about 700 characters, at the next text or note block, so an Arabic line
    or verse stays with the text that introduces it. A school comparison is a step of its own.
  - The step is remembered per lesson on the phone; returning after the last step starts over,
    and a resumed lesson offers "Start from the beginning".
  - The end of the lesson (words, Leads to, note, Check yourself, Mark as done) comes on the last
    step only.
  - Off by default, as the coordinator decided (reversible): a beginner ("Little or nothing") is
    offered it once at the top of a long lesson, with "Try steps" and "Keep the whole page". Once the
    feedback page (PR 90) is on main, it asks "whole lesson or in steps" so testers settle the default.

## Sounds and pictures preset for Muslims (2026-12-23, improvements thread, owner's 48-hour hand-over)
- **Why:** the owner asked for a more restricted app for people who say they are Muslim, and agreed
  to one app with an openly shown preset that everyone can change and anyone can switch on.
- **Judgment calls:**
  - Three switches: no music, no pictures of people or animals, quiet celebrations. The sound,
    skill-tree and game threads read them through PresentationScope.
  - The preset is applied once, at the end of the starting questions, and only if the learner
    has not set these before, so a choice is never undone. One line says what was chosen and
    where to change it.
  - Lessons stay the same for everyone; the owner has not said otherwise.

## Six waiting features in one pull request (2026-12-23, failed-checks thread, owner's 48-hour hand-over)
- **Why:** the pull requests for Saved, Glossary, My note, reading comfort, lessons in steps, and sounds and
  pictures all touched the same files and got no checks any more after other work was merged.
- **Judgment calls:**
  - Combined into one, unchanged except for conflicts and one cut-off title ("Sounds and pictures").
  - CHANGELOG.md and this file keep both sides when branches are merged (`.gitattributes`).
  - The lesson title test dragged past the end of a short lesson, where Android stretches the whole
    screen for a moment. It now scrolls exactly to the end and checks the title at every step on the way.

## Seven finished features in one pull request, and fewer conflicts (2026-12-24, queue thread, owner's 48-hour hand-over)
- **Why:** each of them conflicted with the next in `lib/main.dart`, so every merge cost the others a full
  round of checks.
- **Judgment calls:**
  - `lib/main.dart` lists what every screen can reach one per line, instead of nesting it. Nothing changes in use.
  - The "My note" card takes its place at once. It used to appear a moment later and pushed "Mark as done" down
    just as the learner reached it. Found when two tests failed on the combined features.
  - `tool/sync_main.py` merges `main` and joins the shared book, word and prerequisite lists record by record.
    When two pull requests add the same new id, the one on `main` stays.
## Quran verses with a missing word (2026-12-23, improvements thread, owner's 48-hour hand-over)
- **Why:** the audit compared the verse text on the word pages with Tanzil and found 40:38 without
  yā qawmi and 37:102 without yā abati; checking every verse found 20:94 without lā as well.
- **Judgment calls:**
  - Fixed in tool/build_quran.py, not by editing the built file, so a rebuild keeps the fix: five
    words are moved to their right number and four are given MASAQ's own spelling from other verses.
  - The builder now stops if any shown word lacks a word MASAQ files under it, and a test checks
    that each of the 12,627 coloured words on the word pages carries its root's letters.
  - Where MASAQ writes two words as one (ḥaythumā) or one pair apart (mā dumta), the place of a
    word now counts the words as shown, so the colour no longer slips by one.
  - The remaining 16 differences in word count from Tanzil are spelling only (baʿdamā written as
    one word or two) and are left as MASAQ writes them.

## 2026-12-24: Twelve more people cards
- **Why:** the new Quran, hadith and history lessons name them, most of them in two or more lessons.
- **Judgment calls:**
  - One card per person who returns. People who appear in one lesson only (Abu Talib, Shah Isma'il, Khomeini) stay in the text;
    Muhammad 'Abduh has a card because he explains who Rashid Rida learned from.
  - Yazid's and Mu'awiya's cards quote a Sunni and a Twelver source each, by name. Al-Husayn's card names
    both his Sunni and his Twelver standing. Masar al-Shi'a was read in the OpenITI copy and has no page link.
  - Khadija's card gives her death relative to the move to Medina, because the calendar counts from there.
## Lessons batch 12: the calendar (2026-12-24, night)

- **What:** new lesson foundations.calendar.1 (new module "The Islamic calendar" in Foundations, on My
  path after foundations.vocabulary.1, built on foundations.core-beliefs.2), from the textbook
  report's ranking.
- **Judgment calls:**
  - *Starting out, but with the schools:* the textbooks teach the calendar early, so it sits in the first
    stage. The fiqh questions (the day of doubt, far-away sightings) are kept as short position tables
    rather than left for later, because they explain why Muslims start Ramadan on different days.
  - *General facts listed as open:* the month names, the year of about 354 days and the list of main dates
    are not quoted from a book; they are listed in openIssues instead of being given false sources.
  - *'Ashura from both sides:* the Sunni manuals' fast and the Ja'fari manual's fast "in the manner of
    grief" are shown side by side; the reason for the grief is not given, because the passage does not
    give it.
  - *New terms:* hilal, ashhur-hurum, nasi, yawm-al-shakk, ashura (root decisions asked of the Arabic
    path thread).
- **Independent review:** a reviewer agent found 12 points, none severe; all were checked and applied:
  the summary no longer says all manuals agree on thirty days (one report from Ahmad differs), the bans
  on fasting the Eids are credited to the two manuals quoted, al-Hidaya's ruling on intending Ramadan on
  the day of doubt is added, the Hanbali 'Ashura passage is added, and the 'Ashura report now names the
  Jews of Medina (al-Bukhari 2004).
