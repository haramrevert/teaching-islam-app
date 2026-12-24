# Initiative log

Changes Claude made on its own initiative (or at another Claude thread's
suggestion) while the owner was away, and the judgment calls behind them.
Newest first. The owner can reverse any of these.

## 2026-12-24

### The smaller schools get their own lessons
- The app lets a learner choose Zaydi or Ismaili, but the law lessons quoted only the four Sunni schools and the
  Ja'fari one. Ibadi law was missing too.
- Judgment calls: two lessons for each school instead of extra rows everywhere, so the other lessons stay uncrowded.
  On My path the Zaydi and Ismaili lessons show only to learners who chose that branch; all six are in Explore.
- The quotes are cut from digital texts and compared with the machine-read text of a scan, not with the page images.
  The lessons say so, and give volume and page. Al-Hadi's Ahkam, al-Bahr al-Zakhkhar, Ibn Miftah's and Atfayyish's commentaries link to
  the passage itself on ketabonline.com; the other books link to the right volume of the scan.

### Working with sources
- The owner asked for "more skills". Three exercises are made from data that is checked already: comparing schools,
  finding a school's own book, and checking dates. No new claims were written. Rules: docs/cards.md, *Work with sources*.
- Decided: a round gives XP once a day for each skill, and the entry on My path stays hidden until enough lessons are
  finished. Judging a chain follows when the grading and narrator lessons are in.
- The testers' page now asks whether a lesson works better as one page or as cards.

### Known after two days, not two tries
- Two right answers within minutes say little about what stays. The count under "questions you know" can grow more
  slowly than before; nothing already counted is taken away.

### Verses in lessons use the text of the memorizing mode
- Lessons read the same three files as the memorizing mode, so there is one copy of the Quran in the app and `tool/check_quran.py` guards it.
- The English is Pickthall (1930), because it is free to share, and its name stands under every verse. The owner's first choice, Saheeh International, needs its publisher's permission. To change it, replace the English file and the name in `lib/features/quran/verse_text.dart`.
- Pickthall writes old-fashioned English ("Lo!", "thee"). Lessons that depend on one word of a verse explain it in their own text.

### A sitting that can be finished
- A sitting holds at most 15 questions, 15 flash cards and 20 older verses, and all verses learned in the last days.
  After a break hundreds of things can be due; a short sitting gets started, a long one is put off. The rest stays due.
- The box appears the day after the first lesson. On the first day there is nothing to recall yet, and it would only
  stand beside the next lesson.
- The kinds come one after the other rather than shuffled, because answering, judging yourself and reciting aloud
  each need another way of working.

### Testers rate whole lessons against steps
- Lessons in steps are off by default (Settings > Reading). The one-time offer to beginners was replaced by
  "Learn with cards" in PR 137, so the feedback page now asks testers which way is easier to follow, and the
  default can follow their answers.
- Each variant has a button that switches the Reading setting, so a tester reads a real lesson that way before
  rating it; the current way says "This is how lessons are shown now".
- The default stays as it is until enough testers answer (docs/EXPERIMENTS.md: two are not a trend).

### A simpler start
- Three agents used the whole app after a night with fourteen new features. They found nothing broken, but too much on
  the screen at once. These changes take things away or put them together. Nothing was removed for good.
### Wrong answers that share a word with the right one are left out
- Two lessons may translate one phrase in two ways, and then both answers would be right.

### Lessons batch 15: sects and Sufism (2026-12-24, planning thread, owner's 48-hour hand-over)
- **Why:** the owner asked for more content; these five placeholders were the open lessons in the planning
  thread's areas, and sects.modern.1 builds on the Sufism debate.
- **Judgment calls:**
  - Written by five writer agents, then read by two independent reviewers (2 severe points, both in the modern
    movements lesson: what al-Muhannad's question 23 asks, and a sentence the Ahmadi author quotes from another),
    which were fixed after a check on the page.
  - Groups known through opponents are quoted from their own texts first; a group's name for another ("Wahhabi",
    "Qadiani") appears only as that group's word. Takfir and killing rulings are kept whole with their conditions.
  - For the Ahmadiyya, the Druze and the Deobandis, whose texts are not on Shamela, the lessons quote their own
    websites or an archive.org copy via WebFetch, short and exact; the open issues say so. The Barelvi side is
    given only through the Deobandi replies, and the lesson says this plainly.
  - Founders' dates of the Sufi orders come from al-Zirikli's al-A'lam, labelled as a modern reference.
  - The Druze statement is cited as a page of the Mashyakhat al-'Aql's website (a Library record of its own), so
    the source line names who wrote it rather than showing the bare web address, which was too long for a small
    screen.
  - After both auditors (32 points, none severe): cuts extended to their conditions (takfir conditions, al-Muhannad's
    qualifications, Ibn 'Abd al-Wahhab's grounds beside his followers' account of his jihad), al-Baghdadi's twenty
    Rafidi sects, and the missing side of each Sufism dispute added from that side's own book (al-Sulami on
    al-Hallaj, al-Subki's counter-report, Ibn 'Arabi's own lines, the kinds of singing Ibn al-Jawzi allows). Where
    no defender's text could be reached (Ibn 'Arabi), an open issue says so.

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

### The map grows with the lessons
- Found by the checks of new law lessons (PRs 195 and 202). A new test draws the map with two and three times as many
  lessons as today.

### Root decisions for the words of lesson batch 17
- 20 roots were checked by hand from MASAQ's stems, tags and glosses. Totals agree with the Quranic Arabic Corpus
  for ṭ-w-ʿ 129, ʿ-r-ḍ 79, s-ḥ-r 63 and ẓ-h-r 59.
- MASAQ gives one stem ("ʿd") to words of ʿ-d-d (count, number, ʿidda), ʿ-d-w (transgress), w-ʿ-d (promise) and
  ʿ-w-d (return), so they are told apart by tag and gloss. ʿ-d-d gets 48 words here and ʿ-d-w 115; the QAC
  figures I recall (57 and 106) differ, so these two totals are not confirmed.
- Left out: yaṣifūn (w-ṣ-f) under ṣ-f-f; khalā, nakhl, khawwala (other roots) under kh-y-l; ʿan "from" and
  maʿīn (root disputed) under ʿ-y-n; ṭaʿn under ṭ-w-ʿ.
- No card: six phrases (qudra ḥāditha, kharq al-ʿāda, dār al-kufr...) and khandaq (from Persian). wabāʾ, rasm,
  naqṭ and muṣannaf have roots with no Quran word; their cards show the meaning only.

### Root decisions for the words of lesson batch 16
- 18 roots were checked by hand from MASAQ's stems, tags and glosses. Totals agree with the Quranic Arabic Corpus:
  n-ẓ-r 129, f-ḍ-l 104, ʾ-dh-n 102, w-j-h 78, ḥ-m-l 64, w-q-ʿ 24, b-q-y 21, ḥ-j-r 21.
- Left out because MASAQ's stems also catch other roots: nakasa "turn over" (n-k-s) under k-s-w; qāʿ "plain"
  (q-w-ʿ) and naqʿ "dust" (n-q-ʿ) under w-q-ʿ; sabaqa (s-b-q) under b-q-y; fitna (f-t-n) under f-n-y; aṣāba
  (ṣ-w-b) under ṣ-b-ʾ.
- No card: four phrases (qubbat al-ṣakhra, al-maqām al-maḥmūd, ahl al-istiqāma, fanāʾ al-nār) and al-Majūs (from
  Persian). jadhr and shaṭḥ have roots with no Quran word; their cards show the meaning only.

### Root decisions for the words of lesson batch 15
- 27 roots were checked by hand from MASAQ's stems, tags and glosses. Totals agree with the Quranic Arabic Corpus:
  q-w-l 1721 (QAC 1722), s-m-ʿ 185, k-th-r 167, n-f-q 111, kh-l-d 87, f-r-q 72, q-d-m 48, k-r-m 47, q-s-m 33.
- MASAQ files words of other roots under these stems, so they are left out: qāʾilūn "sleeping at noon" (7:4, q-y-l)
  and al-qālīn (26:168, q-l-y) under q-w-l; ghayth "rain" (gh-y-th) and yughāthu (12:49) under gh-w-th; ghall
  "defraud, shackle" (gh-l-l) under gh-l-w; marīd "rebellious" (m-r-d) and radda (r-d-d) under r-w-d.
- No card, with the reason in tool/quran_roots_reviewed.json: 16 phrases (ahl al-qibla, khatm al-nubuwwa, ḥadīth
  qudsī...), budd (from Persian), tadwīn (made from dīwān, from Persian) and sijjīl (origin disputed).
- falta and tahāfut have roots with no Quran word; their cards show the meaning only.

### Root decisions for the words of lessons PR 177
- Six roots were checked by hand from MASAQ's stems, tags and glosses: k-sh-f, sh-m-l, ḥ-s-b, ẓ-l-m, d-ʿ-w, and
  r-f-ḍ (no Quran word). Under d-ʿ-w, MASAQ also files three words of d-ʿ-ʿ ("thrust, repulse": 52:13, 107:2) and
  33:48 "wa-daʿ" (w-d-ʿ, "leave"), so these are left out by their gloss.
- No card, with the reason in tool/quran_roots_reviewed.json: four phrases (waḥdat al-wujūd, kufr al-niʿma, mā
  malakat aymānukum, ziyādat al-thiqa), the loanwords baqṭ (Greek) and qahramāna (Persian), the people's names
  Ifranj and Tatar, the school name Muṭarrifiyya, and tārīkh, whose root is disputed.

### Hand-checked roots for the new glossary words
- Every stem in MASAQ was matched to its root by hand from the stem, its grammar tag and its English gloss, and each
  root's total was compared with what the stem lists suggest. Totals agree with the Quranic Arabic Corpus where they
  were known: kh-l-q 261, kh-y-r 196, ṣ-d-q 155, h-d-y 316, k-s-b 67, ʿ-j-z 26, w-q-y 258.
- MASAQ errors worked around: 4:92 "fa-diyatun" is filed as fidya, so it goes to w-d-y by its gloss; the crescent
  and "dedicated" words (2:189, 2:173...) are filed under ahl, so h-l-l takes them by gloss; 51:29 aqbalat has a
  cut stem.
- Left out as disputed: wa-qarna (33:33, q-r-r or w-q-r), al-bariyya (98:6-7, b-r-ʾ or b-r-y), fiʾa ("a company"),
  and names: Tubbaʿ, al-Naṣārā. khattār (31:32, "traitor") is kh-t-r, not kh-y-r.
- No card, with the reason in tool/quran_roots_reviewed.json: 34 phrases (farḍ kifāya, maqāṣid al-sharīʿa, ʿilm
  al-rijāl...), loanwords (zindīq and bīmāristān from Persian, Janissaries from Turkish, falsafa from Greek, the name al-Andalus), isrāʾīliyyāt (made from a name),
  gharānīq (origin disputed) and taḥaddī (ḥ-d-w or ḥ-d-y).
- Twenty-four roots have no word in the Quran (for example ṣ-ḥ-ḥ for ṣaḥīḥ, ʿ-l-l for ʿilla, h-d-n for hudna); their cards show the
  meaning only.

### Root decisions for the words of the law lessons
- 60 roots were checked by hand from MASAQ's stems, tags and glosses. Totals agree with the Quranic Arabic Corpus
  where known: ʾ-m-r 248, n-dh-r 130, ʾ-j-r 108, b-l-gh 77, y-m-n 71, w-k-l 70, ḍ-r-b 58, r-w-ḥ 57, ʿ-h-d 46,
  l-ʿ-n 41.
- MASAQ's shared stems were split by tag and gloss: ʾ-j-r from j-w-r (protect) and j-r-y (flow); w-z-r from z-w-r
  (visit); w-h-b from habāʾ (dust); s-q-y from s-w-q (drive); q-l-l from q-w-l (say); y-m-n from ʾ-m-n; and
  wakkala, which MASAQ files under the stem "kull".
- No card: 21 phrases (khiyār al-majlis, mafhūm al-mukhālafa, laylat al-qadr...), zunnār (from Greek), barīd
  (borrowed, origin disputed), al-Akdariyya (the name of one case) and ʿāriyya (root disputed). 9 roots have no
  Quran word (such as ḥ-ḍ-n, ḍ-m-n, m-h-r, r-w-y); their cards show the meaning only.

### Second reading joined with the memorizing changes already on main
- Both this pull request and the one before it on main rewrote the same memorizing passages. The two were joined:
  main's order of quotes and its wording were kept, and the longer quotes from here were added to them. The Rawda
  quotes now follow the Shamela page letter for letter, without the vowel marks the earlier version had, and the
  quote on what the author of al-'Udda added comes before the one on hesitation, as in the book.

### People in the review, and six key words first
- One "Who is this?" card per person, from the day after the lesson, so that the learner has to recall the name instead
  of reading it off the screen. The lesson's own check is unchanged. The wrong options come from the person's own group
  and may include people not met yet.
- Nine lessons listed 7 to 11 Arabic words. The six shown first are the ones the lesson turns on; words taught in an
  earlier lesson, synonyms and side terms wait behind a tap. "Twenty words every learner meets first" still shows all
  twenty, because the list is the lesson.

### An online list of phone screens
- Owner asked to look the phone's screen up online by default when there is a connection. No free official database was
  found, and the big ones seem copied from GSMArena without a licence for reuse. So the app fetches our own list
  (`assets/content/screens.json` on `main`) and looks the phone up in it on the phone. That gives the same answer
  without sending the model anywhere.
- Judgment calls: once a week, from GitHub like the updates, and only while "Look for updates by itself" is on. The
  list holds only screens seen in a source (named in `tool/build_screen_list.py`). Where sources disagreed (Redmi Note
  10 and 11) the phone was left out. IMEI is not used: normal apps cannot read it since Android 10.

### Namesakes in lessons
- A test reads the lessons with namesakes and fails if one of them opens another man's card.

### Twelve more people cards
- Why: the new Quran, hadith and history lessons name them, most of them in two or more lessons.
- One card per person who returns. People who appear in one lesson only (Abu Talib, Shah Isma'il, Khomeini) stay in the text;
  Muhammad 'Abduh has a card because he explains who Rashid Rida learned from.
- Yazid's and Mu'awiya's cards quote a Sunni and a Twelver source each, by name. Al-Husayn's card names
  both his Sunni and his Twelver standing. Masar al-Shi'a was read in the OpenITI copy and has no page link.
- Khadija's card gives her death relative to the move to Medina, because the calendar counts from there.
- The "al-Qushayri" whom al-Qurtubi quotes may be the son of the author of the Risala, so his name opens no card there.

### Start screens of the other looks
- The drawings stand still and replace the progress bar; the list of stages under them is the same in every look.
- The Manuscript mock-up listed the stage's lessons at the top. The stage cards already do that, so it has only the medallion.
- Every finished step changes the drawing, if only a little: a petal or a line is inked in part.
- Before a choice, at the end of the path, or with the game layer off there is no map: Graph then has the order of Classic.

### One note per pull request
- Every pull request added lines at the same place of `CHANGELOG.md` and `docs/INITIATIVE-LOG.md`, so each merge made
  all other open ones conflict, and a conflicting pull request gets no checks. Now each has its own file, and a script
  collects them. Lines in `CHANGELOG.md` still pass the check, for the pull requests that are open now.

### XP for memorizing
- A recital earns the same XP with or without a slip. The app cannot hear the learner, so paying less for a slip would
  reward hiding it, and a hidden slip comes back too late.
- XP is counted for each passage, not each verse, so that long revision does not dwarf everything else. A verse's 5 XP
  are given once, also when it is removed and learned again. Suras marked "I already know this" earn nothing at first.
- On the knowledge map no sura waits for another, because learners start at either end of the Quran. A sura only marked
  as known counts once it was recited here.
- Recording is offered on every recital from memory and can be hidden in Memorizing settings.

### Words run together in quotes
- Only spaces were added, and one split "من" was joined again (usul-al-fiqh.language.1); no letter was changed. The
  pages on Shamela have the same faults, so a comparison with Shamela will show these spots.

### A household, the caliphate, Arabs and non-Arabs, and books
- Judgment calls: slaves who were sold or given away are told as fully as those who were freed. The violence in Baghdad is told
  for both sides. 'Ali 'Abd al-Raziq is quoted through his opponents, and the lesson says so, because his own book could not be
  opened. Some quotes come from machine-read scans and are marked as such in the lessons.
- What each lesson could not check is in its own list of open points.

### Wine, purity, dreams, animals and money
- Judgment calls: Companions who drank before the ban are named as the Sunni books name them, with the critics' and the Twelver
  answers. Each school's rule on the bodies of non-Muslims comes from its own books, and the dispute inside the Twelver school is
  shown. The order to kill dogs stands beside the reports of kindness to animals.
- What each lesson could not check is in its own list of open points.

### 'Umar, three commanders, India and fatwa books
- Judgment calls: 'Umar's decisions are told as Sunni books explain them and as Twelver books blame them. The lesson on India
  rests on Muslim authors only, and says so. Ibn Khaldun's passages on Arabs and Black Africans are quoted whole.
- What each lesson could not check is in its own list of open points.

### Hadith about women, cures, and Christian belief
- Judgment calls: the argued hadith about women are quoted whole, with the Companions who corrected them, the commentators and
  the gradings, and the reports in the other direction. The lesson on cures says that it gives no medical advice. Christian
  groups are described in the words of Muslim authors, and labelled so.
- What each lesson could not check is in its own list of open points.

### The imams, two caliphates and the lives of scholars
- Judgment calls: "Muhammad's life on one page" is meant as the first lesson on his life and points to the longer ones. The
  twelve imams are told from Twelver books, with what Sunni writers say of the same men. Praise and blame of the great
  scholars stand side by side, each with its teller and the answer of their defenders.
- What each lesson could not check is in its own list of open points.

### Everyday Quran, everyday phrases and three suras
- Judgment calls: the lessons on daily use stay with what people meet first (recitation, amulets, oaths, reading for the dead)
  and give each school from its own book. Verses that correct Muhammad are explained by those who see a slip and by those who
  see none. The scandal around 'A'isha is told from the Sunni reports, with the Twelver reports beside it.
- What each lesson could not check is in its own list of open points.

### Khaybar, the last months and daily life
- Judgment calls: the reports on Kinana's torture are told with each teller and chain, and the critics' words on the chain.
  Sunni and Twelver accounts of the last days each come from their own books. Violence in the travellers' books is told briefly
  and without detail.

### Famous sayings and the written Quran
- Judgment calls: the famous sayings are a mix of pleasant and uncomfortable ones, rejected and accepted ones. Named critics
  give every verdict, and where they differ both are shown. The history of printing rests on one modern book, and the lesson says so.

### Ismailis, Mecca and Jerusalem
- Judgment calls: where only opponents of a group speak, the lesson says so. The story of the assassins' garden is left out
  because the Muslim books read here do not have it. The lesson on Jerusalem stops at the Ottoman age and leaves modern
  politics out.

### Hard verses and smaller hadith traditions
- Judgment calls: 65:4 is told with the commentators' own words and each school's whole rule, with the early dissent and a
  modern law beside them, in a factual tone and without a verdict. The app gives no judgement of its own on scientific
  readings of the Quran. Zaydis and Ibadis speak first about their own collections, outside critics after them.

### Succession, Ridda wars and minorities
- Judgment calls: Sunni and Twelver accounts of the succession each come from their own books, with the Shia authors who
  doubted the harshest reports beside those who tell them. Killings, forced conversions and protection letters are all told
  with their tellers. *Islamic history on one page* comes before the other history lessons on My path.

### Abraham, Adam and invented hadith
- Judgment calls: reports that blame Eve stand beside the scholars who rejected them and the verses that name both.
  The lesson on the sacrificed son gives both sides' arguments and no verdict. Critics of single hadith in al-Bukhari are
  Sunni scholars first, then Twelver authors, each from their own books.

### After Karbala, and how Islam spread
- Judgment calls: reports about the women of Medina at al-Harra are told with their tellers, and the lesson says that no
  witness is named. Raids, trade, preaching and marriage stand side by side as the authors tell them. The app makes no
  claim that Muslims were first in a science.

### Stories and the writing of hadith
- Judgment calls: famous sayings that critics reject are shown with their critics and with those who accept the meaning.
  Harsh passages about Christians stay whole and carry their author's name. The app adds no verdict.

### Reform movements and modern authors
- Judgment calls: Ibn 'Abd al-Wahhab's harsh rulings stand beside his own denials, and his opponents are named as opponents.
  Authors who could be read only through others are marked so in the lesson.

### Judging texts
- Judgment calls: critics, defenders and those who suspend judgement each speak from their own books. Whether Ibn Taymiyya
  wrote the treatise on the end of hell is shown as disputed. Harsh passages on both sides are quoted whole.

### Turning points in Muslim history
- Judgment calls: killings, captives and broken promises stand beside treaties and kindness, each with its book and
  transmitter. Zaydis and Ibadis are described from their own books, and opponents are named as opponents. Where a
  group's own books could not be read, the lesson says so.

### Deeper Quran and hadith lessons
- Judgment calls: the critics speak for themselves, also where they disagree about one man or one chain, and the lesson
  gives no verdict. The invented reports on the rewards of suras are told with the confessions of those who made them.
  A garbled Ibadi text about 'Ikrima was left out because it is not certain which man it means.

### Lessons on Ghadir, daily life, slavery and women
- Judgment calls: slavery and women became two lessons each. Hard passages (Ibn Khaldun on black Africans, the
  buyers' manual, limits on women going out) are quoted whole and attributed, beside the authors who objected.

### Lessons that set Sunni and Shia books side by side
- Judgment calls: each side's argument comes from its own books and neither gets the last word from the app. The early
  reports on Joseph and the king's wife are quoted plainly, with the scholars who reject them.

### Deeper Quran lessons
- Judgment calls: reports of lost or different verses are quoted with their gradings and with the answers of Sunni and
  Twelver scholars, and an opponent's charge is labelled as one. The commentators on dress are quoted whole, also
  where they set slave women apart. Outside dating of the text stays out, as the owner decided.

### Deeper lessons on the Prophet's life, hadith and history
- Owner asked for more content. Topics grow as deeper lessons instead of longer ones, so the marriages and the
  battles became two lessons each.
- Judgment calls: killings, captives and the age reports about 'A'isha are told from the early books with each
  critic's verdict, limited to the chain it speaks of. Al-Andalus is told from Muslim authors on both the good and
  the violent years; the lesson names what no Christian or Jewish author is quoted for.

### Three debated questions
- Judgment calls: the passages on striking in 4:34 are quoted whole, both the harshest and the most limiting. The
  modern "scientific miracle" claims are described with their supporters and opponents, and the lesson takes no side.

### Game layer, part 3: profile and rewards
- Owner asked for avatars, special names and statuses, unlocks, and special rewards for the optional chapter tests; the
  style must be grown-up.
- Judgment calls: the avatar is a geometric emblem, never a person or an animal; no six-pointed star, which people read
  as the Star of David; titles say how someone studies ("Regular reader", "Tested in Fiqh") and never claim religious
  learning; rewards hang on counts that only go up, so nothing earned is taken back; a locked item says what earns it;
  no lesson is behind a reward. Movement is kept to one short turn of the emblem at big moments, as the owner asked.
- When several things happen at once, only the biggest gets a sound. A new level takes 2.4 seconds, as long as its sound.

### Leaderboard and leagues
- Owner asked for "a leaderboard function and different leagues". This replaces Claude's earlier choice to have no
  leaderboards. Rules, research, privacy and the server: docs/LEAGUES.md.
- Judgment calls: only remembering on a later day gives points; the league follows the best of the last four weeks, so
  there is no relegation; nothing to win; joining is optional, under a made-up name from word lists; lists open on the
  learner's neighbours; with few people the list says so and is never filled up; familiar metal names for the leagues,
  because everyone knows their order. In test versions only, until the owner decides.

### Second layer of worship lessons
- Owner asked for more content. My path had one lesson each on purity, fasting and zakat, and none on the full bath,
  dry ablution, the Friday prayer, who is excused from fasting or who receives zakat.
- Judgment calls: rulings that introductions leave out are quoted whole with their book. Where al-Hidaya reports
  al-Shafi'i differently from the Shafi'i manual, both are shown. Twelver books without a page-by-page site are quoted
  from digital copies, without a link, and each lesson says so. The fasting lesson was split because it was long.

### The rest of everyday law
- These subjects were listed as "left for later" in the earlier law lessons.
- Judgment calls: debts and wills were each split in two, because one lesson would have been too long. The lesson on
  khums gives half its room to the Ja'fari school, where it is a yearly duty.

### Everyday law and how a school works
- The lessons on the four schools were the shortest on the law path, although every learner meets them.
- Judgment calls: pictures get a lesson of their own beside the one on music, because both are disputed matters.
  Hunting, being kept from finishing hajj, and hajj for someone else are left for later.

### Law lessons: quotes that stopped before an exception
- A second reading found quotes that were word for word right but ended just before an exception, a condition or a
  harsher sentence. The page was opened again for every point before changing it.
- Judgment calls: the lesson text says in plain words what the added part changes. The two passages hidden as severe
  are not here: their full wording comes in its own pull request and needs the owner's yes. Five lessons on the
  schools wait until the pull request that edits them now is merged.

### Husband and wife, non-Muslims and slavery
- Owner asked for more content, and learners ask about these three topics most (`docs/forum-questions-report.md`).
- Judgment calls: what modern introductions soften is quoted plainly with its book, and so are the limits and the
  scholars who disagreed. "Slavery" is a new module in Law, after "Non-Muslims", because the books' rules on it were
  spread over many lessons. That no quoted passage makes a slave woman's agreement a condition is stated as our
  observation, with an open issue.

### Six empty law lessons written
- Owner asked for more content in the lessons. The placeholders came first, because a learner on My path ran into them.
- Judgment calls: hard rulings (stoning, amputation, killing apostates, slaves as property, women's status) are quoted
  whole with their book, and early reports that differ stand beside the usual ruling with the books' replies.
  The lesson on punishments was split in two because it was long; every exception stays beside its rule.
  Twelver books that are not on a page-by-page site are quoted from digital copies, without a link, and each lesson
  says so.

### Judging a chain
- The narrators in these thirteen exercises are imagined, so that no real person or hadith is graded by the app. The rule
  that decides each one is quoted in a lesson and shown with the answer, and the question names whose rule it is.
- Two questions to testers about the form of a lesson became one, `lesson-steps` version 2. Earlier answers to either
  are not added to it.

### Lessons batch 13: jihad (2026-12-24, Plan thread, owner's 48-hour hand-over)
- **Why:** the textbook report found that school jihad material is cut down; the owner asked that
  sugarcoating be undone step by step. The lesson quotes the manuals' own chapter on war.
- **Judgment calls:**
  - Hard rulings are quoted whole and attributed, each with its school's reason: enslavement of captured
    women and children (al-Kafi's "they resemble livestock" kept with its stated reason), the Ja'fari ruling
    on adult men captured during battle, and night raids that kill women and children.
  - Where the schools limit or soften a rule, that is quoted too: the bans on killing women and children,
    the call before fighting, feeding captives, truces and safe conduct.
  - Dissent comes from al-Qurtubi's own report ('Ata', Sa'id ibn al-Musayyab, al-Thawri and Ibn 'Atiyya's
    reading of him), not from outside historians.
  - What happens to the enslaved, concubinage included, the jizya in detail, and the "greater jihad" report
    are left to later lessons and listed in open issues. The law writer has the first two.
  - An independent reviewer checked every quote; its five severe findings (a Hanafi captive rule, the
    individual duty, base text vs commentary in al-Hidaya, the Minhaj's chapter name, the verse on release)
    were checked against the Arabic and fixed before the pull request.

### Does staying open after an icon change ever keep the app from opening?
- Measured on the emulator with the fix in place: 294 of 294 starts from the home screen, after a force-stop, and
  after clearing the data and waiting. Only opening the app within the same second as clearing its data sometimes
  fails, and that also happened without the fix.

### The start screen of the Graph look
- First of the start screens drawn in the mock-up of looks. The others follow one by one.
- The window on the map is only looked at; dragging it would get in the way of scrolling the page.
- Passing a topic is celebrated where it was passed, not again on the start screen.
- The next lesson is never drawn with a lock, even if the map puts another topic before it: the button below opens it.

### Reading and passing stay two things
- A lesson marked as done still does not pass its topic on the map. Passing needs the check, because advancing
  should not be too easy. The map now names both, so that the two screens no longer seem to disagree.
- Flash cards, cards of a lesson and the quiz about people give a study day but no XP: learners judge themselves
  there, or can repeat it at once.

### Feedback answers are sent, and "No music" works
- Answers go out only when the tester taps *Send*. Answers saved by an earlier test version are sent once, as the page
  had announced.
- A sent answer can be changed but not emptied, because the receiver takes no empty answers.
- *Copy my answers* stays, so that the owner can say which answers are theirs.
- With *No music* on, the instrument-like sounds are also left out of the question about sounds.
- The line about the stricter choices stands at the top of My path until the learner taps OK. As a message at the bottom
  it followed them into Settings and covered "Save my choice". Found by the end-to-end script.
- The line is not repeated after the app is closed; the switch itself stays in Settings.
- That line and the Settings page name only the choices that change something in the app.

### Family law, inheritance, trade and courts, second layer
- Owner asked for more content. Inheritance and women's testimony were open gaps in `docs/forum-questions-report.md`.
- Judgment calls: rulings that introductions leave out are told plainly with their book, such as the waiting period of
  girls who have not yet menstruated. Divorce and family were split into four lessons, each complete in itself.

### The knowledge map, drawn
- Owner: not a real tree and not childish, but like the curriculum graph of the school 42; subjects that open into their
  own maps, quick jumps, zoom, faded topics, lines for real links between subjects, little movement. After the mock-ups:
  "All designs are good", with the letters of the app's looks. So the map has no look of its own: it reads `AppLook`.
- Judgment calls: tapping a subject first names what it builds on and leads to; only passing a topic or chapter test moves
  anything, once, when the learner is back on the map; the list stays one tap away and is where large text starts;
  topics of one subject lock each other, lines between subjects only inform.
- Plain English names: the short names in `sections.json` are now English everywhere, because "Ulum", "Mustalah" and
  "Usul" say nothing to a beginner. The long titles in Explore are unchanged. Arabic words sit beside them in the same
  file; Basics, Arabic, Sects, History and Library have none.
- A line between two topics is drawn only where `prerequisites.json` says that one builds on the other. Schools stand side
  by side under their chapter, never under each other. Lines of different topics may cross but never share a piece. Tests
  check both for every subject, and for made-up chapters that are far more tangled.
- Left for later: the web view of one topic, person or word with its neighbours.

### The connections view
- Owner: the interconnected view of the note program Obsidian "is also nice, we might use it in some capacity". A graph of
  everything at once would hold more than a thousand items and tell a learner little, so this shows one item with at most
  seven neighbours, two of each sort in turn. The rest is in the list.
- Every connection comes from a content file: prerequisites, people cards, quoted books and the words of a lesson. Nothing
  is guessed. Lessons that are not written yet are left out.
- Judgment calls: it stands still; each kind has its own icon, and words and books their own shape, so colour is not the
  only sign; with large text only the list is shown; a person, book or word counts as met once a topic with it is done.

### Readers' points checked on the page
- Each point from the second readers was checked on its Shamela page before it went in. The feet point was worded differently from what the page says. Al-Shirbini gives two readings joined by "or", following al-Rafi'i, not a "since". The lesson gives both readings.
- The day-of-doubt and 'Ashura grades come from al-Haskafi's al-Durr al-Mukhtar, the base text printed in Radd al-Muhtar, so the lesson names al-Durr, not Ibn 'Abidin.
- Al-Insaf's further reports, that fasting the day is prohibited and that all five legal rulings are found for it, were added so that the quote does not stop before them.
- Al-Insaf names one dissenter only as "al-Shaykh Taqi al-Din". The lesson does not say who he is, and this is listed as an open issue.
- New book records: Fath al-Qadir (Ibn al-Humam) and Mughni al-Muhtaj (al-Shirbini).

### Lessons batch 16: deeper belief, Sufism and Shia lessons (2026-12-24, planning thread, owner's 48-hour hand-over)
- **Why:** the owner asked for more content in basic, deeper and expert layers. aqeedah.religions.1 was the last
  open placeholder in the planning thread's areas; the four others are new second lessons in existing modules.
- **Judgment calls:**
  - Placed on My path where their prerequisites allow: the grave and intercession lesson after faith, the
    occultation after the imamate (Shia learners), the vision after the createdness trial, and the stations
    lesson after the Sufism debate.
  - Hard rulings kept whole and attributed: eternity in the fire for grave sinners (Mu'tazili and Ibadi books),
    the ruling that al-Hallaj could lawfully be killed and al-Ghazali's ruling on such sayings, the hadith that a
    Jew or Christian who hears of Muhammad and dies not believing is of the people of the Fire.
  - Texts known only in OpenITI copies (Sharh al-Usul al-Khamsa, Ibadi books, al-Ghayba) have no page link; the
    open issues say so.
  - After both auditors (2 severe points, both fixed before merge; about 38 fixes): the Ibadi eternity in the
    fire now carries al-Salimi's own limit to grave sins left unrepented; the Mu'tazili handbook's verdict of
    unbelief on those who say God is seen facing us is quoted whole; Ibn al-Qayyim's own section on the fire's
    end and the dispute over Ibn Taymiyya's view are quoted, matching tafsir.comparing.10; the groups among the
    eleventh imam's own followers who denied he had a son are quoted from al-Nawbakhti; al-Hallaj's own denial and
    his defenders are added beside the verdicts against him.

### Lessons batch 19: second lessons in five belief and Sufism modules (2026-12-24, planning thread, owner's 48-hour hand-over)
- **Why:** the owner asked for more content in deeper layers.
- **Judgment calls:**
  - Built on main, not on batches 17 and 18, so it can be audited and merged on its own.
  - Two book records (Khalq Af'al al-'Ibad, al-Mujaz) are also added by batches 18 and 17; this pull request uses the
    same records, so the merges join cleanly.
  - My path: each lesson after the first lesson of its module; the Sufi master-and-disciple lesson after the stations
    lesson it builds on; the imams' powers lesson only on the Shia path, like the first imamate lesson.

### Lessons batch 18: third lessons in five belief and sects modules (2026-12-24, planning thread, owner's 48-hour hand-over)
- **Why:** the owner asked for more content in deeper layers.
- **Judgment calls:**
  - Built on top of batch 17, because three of these lessons come third in modules whose second lesson is in batch 17.
  - My path: each third lesson right after the module's second lesson.
  - Death reports that differ (Ghaylan, al-Ja'd) are given side by side; the lessons do not say the men were killed for
    their teaching except where a source says so.
  - Glossary: the takfir lesson's nasibi and the loyalty lesson's nasib were one word; the loyalty lesson now uses
    nasibi. The duplicate al-Farq book record came back from an old copy and is removed again.

### Lessons batch 17: deeper belief and sects lessons (2026-12-24, planning thread, owner's 48-hour hand-over)
- **Why:** the owner asked for more content in deeper layers; these are second lessons in five belief and sects
  modules.
- **Judgment calls:**
  - My path: the takfir and magic lessons come after the apostasy lesson they build on, the miracles lesson after the
    inimitability lesson, and "Other groups: Ibadi and beyond" now stands on the path just before the Khawarij lesson.
  - Hard rulings kept whole with their conditions and their harsher halves: killing the magician, takfir of the named
    person once the proof is established, the Azariqa's rulings on other Muslims.
  - The Baghdadi heresiography had two Library records for the same edition (al-farq-bayn-al-firaq from batch 15 and
    the older al-farq-bayna-al-firaq); the batch 15 lesson now uses the older record and the duplicate is removed.

### Lessons batch 14: five belief lessons (2026-12-24, planning thread, owner's 48-hour hand-over)
- **Why:** the owner asked for more content in lessons. These five belief placeholders already had places on My
  path and prerequisite lines: predestination (qadar), prophets and messengers, what faith is (iman), the imamate in
  Twelver belief, and whether the Quran is created.
- **Judgment calls:**
  - Written by five writer agents in parallel, then read by two independent reviewers, who found 1 severe point
    (the Twelver summary on 'isma, now stated author by author), 28 to fix and 28 minor ones. All were applied
    after a check on the page, except where the page did not support the reviewer, as the open issues say.
  - Titles follow the questions the lessons answer; core-beliefs.3 and vocabulary.1 now link the new titles.
  - Each school is quoted from its own books. Where a school is known mostly from opponents (the Jabriyya, the
    early Qadariyya, the Khawarij), the description is labelled as al-Shahrastani's or al-Ash'ari's.
  - Disputed attributions (al-Ibana, al-Fiqh al-Akbar, al-Nukat al-I'tiqadiyya) are named as disputed.
  - The mihna is told from al-Tabari alone, with his own hedges ("it was reported"), including the plea of
    compulsion that al-Ma'mun rejected and al-Tabari's report on Ahmad ibn Nasr.
  - foundations.core-beliefs.3 is added as a prerequisite of four of them, so learners meet the articles and roots
    of faith first. People cards use only names already in people.json; al-Ma'mun has none yet.

### Classical Arabic path, stage 6
- Six reading lessons: al-Fatiha, two short suras, two hadith, and one line each of grammar (al-Ajurrumiyya), law and
  Quran commentary (al-Jalalayn).
- Judgment calls: the passages are short so that each fits one sitting; vowels that the edition does not print were
  added from the rules of the lessons, and the lesson says so; where a passage can be read in two ways, both are named.

### Classical Arabic path, stages 3 to 5
- Nine lessons on the noun, ten on the verb and seven on the sentence, with examples from real verses.
- Judgment calls: the three case endings come only after plurals, once learners know the words they mark; weak verbs
  are taught through the most frequent ones ("said", "was") instead of full tables; English names for grammar come
  first and the Arabic term follows.

### Classical Arabic path, stage 2
- Two lessons on roots and patterns and eight on the most frequent words. Eight instead of the five first planned,
  so that each lesson keeps to one idea (the owner asked for more topics rather than denser ones).
- Judgment calls: which words count as frequent was counted in the app's own word-by-word data; short glosses are
  ours, not quoted from a dictionary; where commentators read a word differently (al-dīn in 107:1) the lesson names
  both readings and leaves the discussion to tafsir.

### Speaking tests in the Arabic lessons
- Owner asked for speaking to be required in some tests without holding learners up.
- Judgment calls: one test in each reading lesson; the learner judges the reading, "Nearly" passes the question and only
  "Good" raises the speaking level; how it is read stays hidden until asked for, so that learners try first; "I can't
  speak right now" saves the test for later, and a switch turns all of them off.

### Tracing Arabic letters
- Owner said yes to tracing letters with a finger. Each letter card has a button; the letter's shapes follow one
  another.
- Judgment calls: the app checks how much of the printed letter is drawn over, whether every separate part (such as a
  dot) is there, and how far the finger strays. It does not judge the order or direction of strokes, and says so by
  only advising "from right to left, dots last". A letter counts for the writing level once all its shapes are done.

### Arabic keyboard, typing tests and skill levels (2026-12-23)

- **What:** the owner asked for an Arabic keyboard so that learners type early, for some tests that must be
  typed, and for levels in listening, reading, writing and speaking. Listening follows once
  there are recordings with a licence the app can use.
- **Judgment calls:**
  - *A keyboard drawn by the app,* because Android lets no app switch a keyboard language on. A guide with a
    button covers the phone's own keyboard, offered once all letters are known.
  - *Untaught letters leave a gap* instead of closing up, so the hand learns the real places.
  - *Vowel signs do not count* unless the question says so; a missing hamza does, because it is a letter key.
  - *Levels count different questions answered right,* so repeating an easy one does not raise them.
  - *A skill not started yet says so* instead of showing level 0.
  - *Tests can be put off inside a check:* the pass mark follows the questions that are left, and a check keeps at
    least five, so that nobody passes without answering.

### Looks for the whole app
- The owner said of the mock-ups: "All designs are good". So all five are built, in `lib/theme/app_look.dart`, and learners choose.
- The app still starts with Classic. Testers are asked which look a new learner should get.
- Only the colours, letters and shapes change so far, not the layout. The pictures in the question also show a new start
  screen with a map; those screens follow one by one. The question says so.
- Subject pages use the look's own background instead of the subject's tint; bars keep the subject's colour. XP and
  levels use the look's accent colour.
- Only typefaces with every transliteration letter (such as ḥ and ʿ), cut down to the letters needed, 0.7 MB together,
  under the SIL Open Font License. Arabic keeps its own typeface in every look.

### Changing the icon closed the app
- Cause, read in Android's source: a running app remembers the icon entry it was opened with, and Android removes
  it from the screen once that entry is switched off. The first emulator script ended before that second was over.
- Judgment call: the app re-opens itself in place under its own name before the switch, instead of waiting until the
  learner leaves the app. Waiting would have closed it while they were only reading a source in the browser or
  picking a file.
- The script "Change the app icon" now waits, and changes the icon twice.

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
