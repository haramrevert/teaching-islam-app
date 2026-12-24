### App
- With the widest letter spacing, words in the Arabic lessons and questions no longer split over two lines. The titles
  of "Report a problem" and the tajweed trainer shrink instead of being cut off, and a long lesson title stays whole
  while its bar closes.
- A progress file leaves out reports this phone still has to send, so they are not sent twice, and names flash cards,
  memorized verses, reciting practice and known people in its list.
- Tajweed trainer: "Read aloud" on every group of rules. Read five passages with the rule marked, record yourself if
  you like, listen, and rate yourself. Passages rated "Not yet" come back once at the end.
- Tajweed trainer: the first round of questions and the first round aloud each day, and every rule you come to know earn XP and count towards your
  weekly goal. "Start over" now clears the trainer's results too.
- Updates are never downloaded twice: a finished download of the same version is installed as it is (after
  checking its size and checksum), a cut-off one carries on where it stopped, and each version's file has its own
  name with the build number. Downloads of older versions are deleted once a newer one is installed.
- Backup: Android's own backup now copies your choices and progress to your Google account only when they are
  encrypted with your phone's screen lock. Settings > Backup says what is saved, where, and how to turn it off.
- Learn with cards: every written lesson can be studied as cards, one short thing at a time, with a question after every
  few and what you missed once more at the end. Nothing is shortened, sources stay one tap away, and the deck opens
  where you left it. The lesson page itself has not changed.
- Flash cards on My path: the words of the lessons you finished, and how each school answers a question. They come back
  on later days, sooner when you did not know them, with at most ten new ones a day.
- "Start over" also forgets where you stopped in lessons, and says that your notes and saved lessons stay.
- With large text and the widest letter spacing, words no longer split in two in the rulings grid, on Your map and in
  long lesson titles.
- A new "Map" tab, the knowledge map: every subject with its chapters and topics, what you have passed, what you still
  remember days later, and which other subjects a topic links to. A topic opens on the map when the ones before it are
  passed; every lesson can still be read at any time.
- "Check yourself" after a lesson now has a pass mark of 80%. If it does not work out, try again at once, with other
  questions as far as the lesson has them. If you already know a topic, a test lets you skip ahead.
- Each chapter ends with an optional, harder test that mixes in older topics and earns extra XP.
- A long daily review can be done in a short piece: "Just 5".
- "Your map" is now called "Your reading", so it is not mixed up with the knowledge map.
- Settings > "XP, levels and knowledge map" hides all of this.
- Settings > App icon: choose between nine icons, traditional, study-style and mixed. Three more are earned by
  passing chapter tests.
- Progress file (Settings): save all progress and settings to a file you choose, and load it on a new
  phone. The screen lists what the file holds; a file is checked before anything changes.
- Tajweed trainer (Explore): 20 rules for reciting the Quran in 7 groups, each explained in plain words and marked in
  real verses. Practise by naming the rule at a marked letter, saying what the reciter does there, or finding it in a
  verse. The rules you miss come back more often. Any sura can be read with the rules marked; tap a word to see why.

## Initiative
### Second app group, combined for one round of checks
- Pull requests 97, 99, 108, 111, 112, 116 and 127 all touch Settings and the app's start, so they were combined.
- Judgment calls: reports waiting to be sent stay out of the progress file, since both phones would send them; the
  closed bar of a lesson with a long title may be a line higher; the tajweed screens joined the small-phone test.

### Update downloads reused, not repeated
- Owner asked to check the download location before downloading, to avoid double downloads, and to give every
  version a unique name. Updates were already named `learn-islam-buildN.apk` on GitHub and on the phone; now a
  complete download of the same build (size and GitHub's SHA-256) is installed without downloading again, a
  cut-off `.part` file is continued with an HTTP range request, and files of other builds go.
- Judgment calls: the app looks only in its own update folder, not the phone's Downloads folder, which would need a
  broad storage permission. The checksum is computed on the Android side (`MessageDigest`), so no new package.

### Android's backup only when encrypted
- Android's own backup was on by default and could copy a learner's answers (Muslim or not, tradition, madhab) to
  their Google account without screen-lock encryption. It now needs that encryption; Settings says so.
- Judgment call by the coordinating Claude thread, not the owner, who had asked not to be depended on: phones without
  a screen lock, and Android 8.1 or older, get no Google backup. Copying straight to a new phone still works by rule.
  To go back, remove the two backup attributes in `AndroidManifest.xml`.
- `tool/e2e/backup.sh` checks both sides on the emulator in every `e2e` run.

### Game layer, part 2: knowledge checks and the knowledge map
- Owner: advancing must not be too easy, quizzes and checks added, an optional mixed test at the end of each part, links
  between subjects shown. "Tree" was only a way of describing it, and the look must be grown-up, so learners see a
  "knowledge map" with subjects, chapters and topics, and no plants. In the code it is still called a skill tree.
- Judgment calls: 8 questions with 80% right, first tries only (7 of 8); an immediate retry with other questions, because
  waiting times punish; a topic opens on the map once the topics before it in the same subject are passed, while links to
  other subjects inform and never lock; a skip test for people who already know something; the chapter test has 12
  questions, at least 4 of them from older topics, and stands in nobody's way.
- Every lesson stays readable at all times, also from a locked topic. "Your map" became "Your reading".

### Lessons as cards, and flash cards
- Owner asked to make learning more card oriented, with flash cards, learning from Duolingo. Research and rules: docs/cards.md.
- Judgment calls: cards are made from the lesson files word for word, so there is no second text that can be wrong; the
  lesson page stays the default until the owner has tried the cards; flash cards give no XP, because learners judge
  themselves; at most ten new ones a day; no card can be removed from the pile, because dropping cards hurts learning.
- The one-time offer "Read in short steps?" is gone: a beginner's first lesson showed it right above "Learn with cards",
  two similar choices with no hint how they differ. "Lessons in steps" stays in Settings > Reading.

### Reading aloud in the tajweed trainer
- Self-ratings do not count towards "known" rules, because the app cannot check them. A passage rated "Not yet"
  comes back once in the same round. "I can't speak right now" opens the exercises by eye instead, at no cost.
- No reciter to compare with yet: no recording was found whose licence can be relied on. The page says that a
  teacher can hear what the app cannot.

### Tajweed trainer
- Owner asked for a tajweed trainer. It marks the reading of Hafs from Asim, because the bundled text is in that
  reading. Where other readings differ is told in the lessons, not marked in the verses.
- The marks come from the app's own script (`tool/build_tajweed.py`), not from a ready-made list, so every mark can be
  traced to a rule. The whole Quran was compared with Quran.com's marks; `assets/quran/README.md` lists what differed.
- Every verse is marked as read in one breath with a stop at its end. A letter that may be read in two ways is left
  unmarked and never asked about.
- Each group has its own kind of line as well as a colour, for people who don't see colours well.
- No sound yet: no recording was found whose licence can be relied on. The app does not judge anyone's pronunciation.

### Progress file for a new phone
- **What:** Settings > Progress file: "Save my progress to a file" and "Load progress from a file".
- **Judgment calls:**
  - No new package: Android's own "save as" and "open" screens through a small channel in
    MainActivity, so the app needs no storage permission and the learner picks the place.
  - The file holds every saved value (all stores use shared preferences), so new features such as
    levels or memorising are included without changes. Only device-only values are left out
    (`ProgressFile.deviceOnly`; today the last update check).
  - Loading replaces, never merges: two phones' progress cannot be combined safely. The file is
    checked first; on any write error the phone's own progress is put back. The app then asks to
    be closed and reopened, because every screen read its progress at start.
  - The screen says plainly that the file shows whether the learner is Muslim and their school.
