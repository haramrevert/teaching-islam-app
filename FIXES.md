# Fix list from the audit

Audit of `main` at commit 1cc6544 (2026-12-10), plus the open branches named below.
Last updated 2026-12-11 05:20 Berlin.

## Status board

| Item | Fix | State |
| --- | --- | --- |
| F1 | #11 (merged), follow-up #22 | merged; #22 reviewed, covers the two gaps |
| F2 | #11 | merged |
| F3, F13, F14, F15 | #12 | merged; F3 rewording checked on main |
| F4 | #20 (writer) | reviewed: al-Baqillani's al-Insaf now leads the Ash'ari row; all 14 new quotes found on the linked ketabonline pages |
| F5 | #13 | reviewed: terms.json entries correct; two definitions to refine (F20) |
| F6, F7 | #14 | open, CI green |
| F8, F17 | #15 | reviewed: "Keep comparing" path and Shia scoring logic correct |
| F9 | #16 | open, CI green; adds tool/check_content.py to CI |
| F10, F11 | #17 | reviewed; F11 decided overnight as recommended (a), logged as reversible; **owner to confirm** |
| F12 | #21 (writer) | reviewed: the Nanji (IIS) quotes are confirmed on the PDF; the Nizari constitution quotes can't be read word for word from here (simerg.com is blocked; the fetch tool only paraphrases it) |
| F16, F18 | #19 | open, CI green |
| F19 | #19 | left as is (judgment call, logged) |
| F20 | #13, #17 | fixed (mursal, hadath reworded; Isma'ili option text no longer goes stale after #21) |

New lessons on #18 (pillars, articles of faith, vocabulary, map 1 and 2): schema valid; every quote
from a book in OpenITI matches, including new books al-Bab al-Hadi 'Ashar and Miftah al-Bab (9),
al-Dalil wa-l-Burhan (2) and Tahrim al-Nazar (1).
Each item has an id (F1, F2, ...) so the fixer can refer to it in commits. Tick an item
(`[x]`) in the pull request that fixes it, with the PR number.

**Priority**
- **P1**: the learner sees something wrong or broken, or an owner rule is not met.
- **P2**: should be fixed before a public release.
- **P3**: polish, or a risk that has not caused a problem yet.

**Who** says which overnight thread should take it: *fixer* (app code and already-written
lessons) or *writer* (lesson content that needs new sources).

## What was checked, and what passed

| Check | Result |
| --- | --- |
| All 98 lesson files against `schema/content.schema.json` (Draft 2020-12) | all valid |
| Lesson id, section, module and order match `sections.json`; every roadmap lesson exists | all match |
| Every book or hadith citation names a record in `books.json` | all do |
| Every quote from a book that is on Shamela carries a shamela.ws page link | all do |
| 245 Arabic quotes in the 27 written lessons, re-cut word for word from the OpenITI copy of each book (independently of the writer's tools) | 243 exact; 1 dropped word (F13); 1 differs only by an edition footnote mark (al-I'tiqadat, fine) |
| Shamela page ids, compared with the OpenITI page markers for every quote | consistent within each book; 4 pages opened on shamela.ws, all show the quoted text on the cited volume/page |
| ketabonline.com quotes (Shara'i' al-Islam, 10 quotes) | all on the linked pages |
| thaqalayn.com ('Umar ibn Hanzala report and gradings) and iis.ac.uk (3 Poonawala quotes) | match |
| Arabic, transliteration and English kept in separate fields; no Arabic script inside English text | all lessons pass |
| Colour contrast of every section colour (white on colour, colour on tint) | pass WCAG AA, except F6 |
| lib.eshia.ir and sistani.org quotes | not re-checked: these sites don't open from the cloud. The writer checked them from the owner's PC |

The quoting is in very good shape. Most items below concern the app code, how text is displayed,
and a few content claims.

---

## P1

### F1. Page links are stored but never shown in the app (fixer) [x] PR #11
Done in #11 ("Open page" under each quote, url_launcher, Android `<queries>`). Two places still show no link: the hadith block (`_Hadith` ignores `source.url`, e.g. sunnah.com/bukhari:8) and the one-line "Source: ..." summary in a positions view when no evidence has a quote. Smaller remainder, P3.

Original finding:
Every quote carries a `url` (Shamela, ketabonline, lib.eshia.ir, thaqalayn, sunnah.com), and the
owner asked that every Shamela quote link to its page. But `CitationView` in
`lib/widgets/blocks.dart` never displays `url`, and the app has no way to open a link
(`url_launcher` is not a dependency). `Book.url` in `lib/models/content.dart` is loaded and unused.
- Add `url_launcher`; in `CitationView`, add a small "Open page" link (icon + text, 48 dp tap area)
  under the source line when `citation['url']` is set, falling back to the book's `url`.
- Android 11+ needs a `<queries>` entry for https intents in `AndroidManifest.xml`, or
  `launchUrl` silently fails.
- Add a widget test: a citation with a url shows "Open page".
- Note: PR #9 (About page) already tells learners that quotes link to their pages. That is only true
  once this is done.

### F2. Italics and headings in lessons show raw `*` and `##` (fixer) [x] PR #11
Done in #11 (also `- ` lists). Small leftover: a heading followed by text after a single line break (`## Title\nText`) turns the whole paragraph into a heading; lessons so far always leave a blank line, so this is only a note for writers.

Original finding:
`RichMarkdown` (`lib/widgets/blocks.dart`) only understands `**bold**`. Book titles are written in
`*italics*` in 23 text blocks across 16 written lessons (for example `*al-Kafi*`, `*Muqaddima*`), so the
learner sees the asterisks. The new five pillars lesson on `claude/overnight-lessons` also uses
`## ` headings (blocks 2, 7, 13), which would show as "## The Sunni list".
- Extend `RichMarkdown` to handle `*italic*` and lines starting with `## ` (render as a bold,
  slightly larger heading). Keep it small; no new package needed.
- Add a widget test that `*al-Kafi*` renders without asterisks.
- Until this ships, the writer could avoid `##` and `*...*` (writer told).

### F3. Wrong claim: "all major groups" call the shahada the first of five pillars (fixer, content)
`foundations.core-beliefs.1`, block 0: "Muslim scholars of all major groups describe it as the first of
the five pillars of Islam." The app's own lessons contradict this: the Twelver list in al-Kafi is
prayer, zakat, fasting, hajj and walaya (no shahada), and the Isma'ili Da'a'im has seven pillars with
walaya first (`aqeedah.schools.7`, and the new `foundations.core-beliefs.2`).
- Reword to something the sources support, e.g. "In the Sunni list of the five pillars it comes first.
  Shia lists count the pillars differently; the next lesson compares them." and point to
  `foundations.core-beliefs.2`.

### F4. The Ash'ari answer on "Is the Quran created?" is quoted only from al-Ibana (writer)
The same positions block appears in `aqeedah.schools.1` to `.4` (and is compared against in `.5`, `.6`).
The Ash'ari row rests only on al-Ibana, whose place in the school is debated (the lesson's own open
issue says so), and it reads almost the same as the Athari row. The standard later Ash'ari position,
that God's speech is an eternal attribute (kalam nafsi) while the recited and written expressions are
created, appears only in a Mu'tazili opponent's words (block 6 of `.1`). An Ash'ari learner would get
their own school's doctrine from its opponent. Under the project rule "each school quoted from its own
books", this should be fixed before the theology lessons are called sourced.
- Add a quote from an Ash'ari manual for the Ash'ari row (al-Juwayni's al-Irshad, al-Baqillani's
  al-Insaf or al-Ghazali's al-Iqtisad; all on Shamela and OpenITI), keeping al-Ibana as a second,
  labelled source.

## P2

### F5. Raw ids shown instead of names (fixer)
- Hadith block pill: "Hadith · sahih-bukhari 8"; grading line: "Graded sahih by al-bukhari". Use
  `content.books[id].title` (as `citationLabel` already does) and a display name for graders.
- Library link block: "Library: sahih-bukhari". Use the book title.
- "Words in this lesson" chips and the word page title show term ids such as `mut-a`, `bila-kayf`,
  `naqid`. The owner's rule is that a word chip is never a bare transliteration. Until a glossary file
  exists, show at least a display form (add a small `assets/content/terms.json` with Arabic,
  transliteration and English per id; the word page shows those three lines).

### F6. Positions header text fails contrast on four colours (fixer)
The question line in a positions block is the section colour, 14 px bold, on the same colour at 14%
over white. Contrast: quran 4.49, tafsir 4.42, hadith-collections 4.14, hadith-sciences 4.21, sira
4.09 (AA needs 4.5 for this size). The sira subject chip (colour on tint, 12 px) is 4.44.
- Use a darker shade of the section colour for text on tinted backgrounds (or `_ink` text with the
  colour only in the background/border).

### F7. Arabic is read by the screen reader with an English voice (fixer)
Arabic `Text` widgets (`ArabicTriad`, `CitationView`) set RTL direction but no locale, so TalkBack
reads them with the English voice. Add `locale: Locale('ar')` to the Arabic `Text` styles (or wrap in
`Semantics` with `attributedLabel` using a locale span).

### F8. "Keep comparing" learners skip every school lesson (fixer)
Choosing "Keep comparing" sets `family: 'other'`. Every school lesson and both hadith-collection
lessons in `roadmap.json` are limited by `when: {family: sunni|shia}` or `{tradition: ...}`, so this
learner's path has no school lessons at all, and nothing tells them where to find them. Either show all
school lessons for `other` (a `when` value meaning "not chosen", or step lists without `when` for that
case), or add a note card pointing to Explore.

### F9. One broken lesson file blanks the whole app; CI does not run the schema (fixer)
- `ContentRepository.load()` loads every lesson before `runApp`. A malformed file throws in `main()`
  and the learner sees a blank screen. Catch per-lesson errors, log them, and show such a lesson as
  "This lesson could not be loaded" instead.
- CI runs `flutter test`, which checks that lessons parse, but never validates against
  `schema/content.schema.json`. Add a CI step that runs a Python checker (jsonschema is preinstalled on
  ubuntu-latest via pip). The audit script used here, `static.py`, is in the project folder
  (`overnight/audit/`) and can be trimmed into `tool/check_content.py`: schema, ids, book ids, Shamela
  links, Arabic in English text, unsupported markdown.

### F10. Unsourced facts in the app's own choice screens (fixer)
`lib/state/choices.dart` states facts with no source, against the project rule that claims need one:
"about 85 to 90 percent of Muslims", the regions for each madhab ("Saudi Arabia and Qatar"), the
Mu'tazili option ("held by many early Hanafis"), and the usual madhab/aqeedah pairings. Either move
these into a sourced lesson and link to it, or soften them to what the lessons already quote (Ibn
Khaldun on where each school spread, al-Subki and al-Saffarini on pairings).

### F11. "Sourced" is used for lessons that the README says are "draft" (owner decision)
`schema/README.md`: "A lesson whose claims are all quoted is sourced; one with unsourced overview
paragraphs stays draft." All 25 lessons marked sourced have overview paragraphs without sources (for
example the founders' death dates in `foundations.schools-intro.1`) and 1 to 4 open issues each. The
README also says nothing marked draft ships in a public release, so relabelling them would block a
release. Needs the owner's choice: either (a) redefine "sourced" as "every quote checked against its
edition; overview paragraphs listed in openIssues", or (b) relabel these lessons as draft.
Recommendation: (a), and keep the open issues visible.

### F12. Isma'ili lessons cover only the Fatimid/Musta'li line (writer)
The branch option describes Isma'ilis as "followers of a line of living imams", which fits the Nizari
community (the larger one today), but `aqeedah.schools.7` and `fiqh.madhabs.8` quote only Fatimid
works and say Nizaris are not covered. A Nizari learner chooses a branch whose lessons do not describe
them. Already an open issue; listed here so it is not forgotten before release.

## P3

### F13. Dropped word in a Shahrastani quote (fixer) [x] fixed on claude/overnight-lessons (3b5bf4f)
`fiqh.madhabs.7`, block 4: the quote reads "أما في الأصول"; the edition has "وأما في الأصول" (the
same sentence is quoted correctly in `aqeedah.schools.6`). Add the و.

### F14. Khalil's death date (fixer)
`books.json` gives Khalil ibn Ishaq d. 776 AH; OpenITI files him under 767. Both dates are found in the
sources. Mark it as disputed in the future Library profile, or write "d. 767 or 776 AH" in
`fiqh.madhabs.2`.

### F15. References to lessons that do not exist (fixer)
- `fiqh.prayer.1`, block 10: "Shortening has its own lesson." There is no qasr lesson in
  `tool/curriculum.py`.
- `foundations.choosing-tradition.3`, block 4: "A planned lesson on that verse [5:6]". Not in the
  curriculum.
Add both to the curriculum or reword. Related improvement: lesson titles mentioned in notes (in bold)
could become tappable links (e.g. a `lessonLink` block, or `[[lesson-id]]` in markdown).

### F16. Consistency note box ignores half its fields (fixer)
`_ConsistencyNote` shows only standard / applied to / not applied to. It ignores `scholar`, the
`sources` of each part, and `statedException` (which, per the schema, should replace the flag). No
lesson uses this block yet, so nothing is wrong on screen today; fix before the first one is written.

### F17. "Only my school" does not filter theology positions for Shia learners (fixer)
`Track.matchScore` gives 1 point for a tradition match and 2 for madhab or aqeedah. Theology
positions are tagged `{tradition: twelver}` only, so they score 1 and the "only mine" filter (score 2
or more) never applies to them. Either tag those rows with `aqeedah: twelver/zaydi` too, or count a
Shia branch match as 2.

### F18. Smaller UI issues (fixer)
- Onboarding: the Android back button closes the app instead of going to the previous question
  (wrap in `PopScope`).
- Locked stages use 55% opacity, which drops their text below readable contrast; use a lock icon and
  muted colours instead.
- Explore: the colour bar has a fixed height of 88, so with large system text the bar is shorter than
  its card (use `IntrinsicHeight`).
- Lesson header: the title (max 2 lines) can be clipped at large text sizes in the 196 px header.
- Placeholder lessons can be marked as done and count towards "x of y steps done". Hide the button
  on placeholders.
- When every remaining stage is optional, the "Continue with" card disappears with no message.

### F19. Transliteration spelled two ways (fixer)
`foundations.schools-intro.1` shows "madhhab" in the Arabic phrase line; the app uses "madhab"
everywhere else. Pick one for display (the README of `arabic.alphabet.2` will define the system).

---

### F20. Two glossary definitions narrower than the lessons' use (fixer, P3; terms.json from #13)
- `mursal`: "a report whose chain skips the Companion" is the hadith scholars' definition. The
  tafsir lesson uses it as al-Qurtubi does, for a chain with a gap anywhere (Habib to 'Urwa), so the
  definition contradicts that lesson. Suggest: "a report with a gap in its chain (for hadith scholars,
  specifically a missing Companion)".
- `hadath`: "ritual impurity that wudu removes" covers only the minor kind; major hadath (janaba)
  needs ghusl. Suggest: "a state of ritual impurity (minor: removed by wudu; major: by ghusl)".
- When #21 merges, the Isma'ili option text from #17 ("the lessons so far quote the Fatimid line ...
  not the Nizari community") becomes out of date.

### F21. 34 lesson words have no glossary record (fixer + writer, P2) [fix in #27 for main (31 records, reviewed: Arabic and meanings correct); batch 2 and 3 words come with the writer's batch-3 PR]
After #13, a word listed under "Words in this lesson" needs a record in `assets/content/terms.json`,
or its chip falls back to the bare id. Missing on main plus PR #25 (11:00 UTC check):
- foundations.core-beliefs.2: arkan-al-islam, zakat, hajj
- foundations.core-beliefs.3: iman, arkan-al-iman, malaika, qadar, usul-al-din, maad
- foundations.map.1: ahl-al-sunna, ibadi; foundations.map.2: ulum-al-hadith, usul-al-fiqh, fiqh, tasawwuf
- foundations.vocabulary.1: allah, islam, iman, quran, sura, aya, hadith, sharia, fiqh, halal, haram,
  fard, nabi, ahl-al-bayt, ulama
- PR #25: surah, ayah, juz, hizb (quran.structure.1); makki, madani, hijra (quran.structure.2);
  ghayba (sects.shia-branches.1); hadith, khabar, athar, masum (hadith-collections.basics.1)
Also pick one id per word: `sura`/`surah` and `aya`/`ayah` are both in use. Suggest the writer adds
a terms.json record with every new term from now on, and `tool/check_content.py` (#16) turns the
missing-term warning into an error once the backlog is filled.

### F22. Three schools' views on weak reports come from a Hanbali author only (writer, P2)
`usul-al-fiqh.sources.2`, positions block "Where does a weak or broken-chained report stand against
analogy?": the Hanafi, Maliki and Shafi'i rows all rest on Ibn al-Qayyim (a Hanbali). The lesson says
so in a tip, but the project rule is that each school is quoted from its own books. Add at least one
source from each school's own usul (for example al-Sarakhsi's Usul or al-Jassas's al-Fusul for the
Hanafis, al-Qarafi's Sharh Tanqih al-Fusul for the Malikis, al-Shafi'i's al-Risala for the Shafi'is,
which the lesson already cites elsewhere).

**Status: fixed in PR #35 (batch 5, commit cb335eb).** Checked: the
lesson now quotes al-Sarakhsi's Usul (1/144, 1/341, 1/360), al-Qarafi's Sharh Tanqih al-Fusul (pp.
379, 387) and al-Risala (p. 464). All 30 quotes in the lesson match the OpenITI copies word for word.
The page links follow fixed offsets (Sarakhsi -8, Qarafi -2, Risala +85), and shamela 6301/352 = 1/360
and 21813/385 = p. 387 were opened and confirmed. The lesson keeps 4 open issues while marked
`sourced` (the Hanafi general order still rests on a report about Abu Hanifa; Maliki general order
via Ibn Khaldun and Ibn al-Qayyim); that matches the F11 definition, which allows listed open issues.

### F23. A consistency case in usul-al-fiqh.methods.1 is reported but not flagged (writer, P3)
The lesson reports al-Qarafi's charge that al-Juwayni and al-Ghazali condemned the Malikis for the
unrestricted benefit (al-maslaha al-mursala) yet went further than the Malikis in their own books. That
fits the project's consistency-flag rule (a standard applied to others and dropped for one's own
school). Suggest a consistencyNote naming al-Qarafi as the source of the charge, with al-Ghazali's own
necessity passage beside it. Al-Sarakhsi's use of al-Shafi'i's own "I deem it better" can stay as
reported, since that usage may be the "stronger proof" sense al-Ghazali accepts. A judgment call for the
writer, not a correctness problem.

**Status: deferred by the writer.** The note would rest on al-Qarafi's summary alone, since al-Ghiyathi
and Shifa' al-Ghalil aren't quoted yet. The charge is already reported as his claim and listed in
openIssues. The writer will add the note once those passages are cut and checked.

### F24. Four prerequisite links to add or reorder (writer, P3) [1 and 4 done; 2 and 3 not needed]
Checked again on 24 Dec. 2: My path has since moved the theological schools before the early sects. 3: both
lessons are written, and the one on grades explains what it needs of the narrators itself.

`assets/content/prerequisites.json` passes its own checks (every id exists, no loops, My path never puts
a lesson before one it builds on; `tool/check_content.py` 0 errors, 0 warnings). Read for sense against
each lesson's text, the order holds up, with four suggestions. Each one keeps the stage rule, so the
check still passes:
1. `usul-al-fiqh.sources.2` talks about "solitary" reports and mursal reports but builds on neither
   hadith lesson. Add `hadith-sciences.isnad.1` (same stage, no change of level), and add `ahad` to the
   lesson's `terms` so the word opens its glossary page. `hadith-sciences.transmission.1` can't be a
   prerequisite, because it is a specialist lesson.
2. `aqeedah.schools.4` (Mu'tazili theology) does not list `sects.early.1`, the sourced lesson on how
   the Mu'tazila began. Add it (level 5 to 6; nothing below moves past its stage).
3. `hadith-sciences.grading.1` comes before `hadith-sciences.rijal.1`, but grading a report (sahih,
   hasan, da'if) rests on judging its narrators (jarh wa ta'dil). Both are placeholders, so swapping
   them costs nothing now: rijal.1 <- isnad.1, grading.1 <- rijal.1.
4. `aqeedah.quran-created.1` (placeholder, the mihna) lists the Mu'tazili lesson but not
   `aqeedah.schools.3` (Athari), the side Ahmad ibn Hanbal stood for. Add it when the lesson is written.

### F25. Ten small slips in lessons on main (writer, P2) [items 1-10 fixed in #82 and #88, re-checked; item 11 with the second writer]
Each was checked against the Arabic it cites. Block numbers count from 0.
1. `fiqh.hajj.1` b12: "the duty is the standing there after dawn". The Hidaya quote gives no time. Write
   "For the Hanafis the standing there is a duty, and missing it without an excuse costs a sacrifice".
   The final clause, "can even stand in for a missed 'Arafa", leaves out the Shara'i' limit "ناسيا". Cut it:
   the parenthesis earlier in the block already says it correctly.
2. `fiqh.dress.1` b7: drop "at once". The quote has only "وجب عليها ستر رأسها".
3. `fiqh.music.1` b10-11: say where each places the break. Ibn Hazm puts it between al-Bukhari and Sadaqa
   ibn Khalid; Ibn al-Salah reports the claim as a break between al-Bukhari and Hisham. Block 10 also
   leaves out Ibn Hazm's "وكل ما فيه فموضوع".
4. `fiqh.zakat.1` b11: Shara'i' limits the recommended zakat to what is measured by volume or weight,
   "عدا الخضر كالقت والباذنجان والخيار". Add the exception.
5. `foundations.core-beliefs.3` b20: "He adds..." reads as Ibn Makhdum, but both quotes are al-Hilli's;
   write "Al-Hilli adds". Also keep "واستحق العقاب الدائم", which is now left out. In b0, the previous
   lesson does not "end with" the hadith of Jibril (it is in its blocks 4-6): write "quoted".
6. `foundations.method.1` b1: in the Minhaj, "في الأظهر" qualifies only the exception for a close
   relative. Write "skin contact between a man and a woman does, except, on the more evident view, with a
   close relative (mahram)". "Apart from intimate contact" for al-Mabsut is not in its quote: source it or
   cut it.
7. `foundations.schools-intro.3` b3: al-Subki's "فضلاء" qualifies only the Hanbalis. Write "The Hanafis,
   Shafi'is and Malikis, and the best of the Hanbalis, are Ash'ari in creed." In b1, "a few ... drawn to the
   Mu'tazila" softens "رعاع ... لحقوا" (riff-raff who joined): keep his wording.
8. `usul-al-fiqh.rulings.1` b0 says "all the schools quoted here" count five rulings. The only Hanafi
   quoted, al-Sarakhsi, divides prescribed acts into four. Name the four schools that count five, and
   mention al-Sarakhsi's four.
9. `sects.early.1` openIssues[0] refers to an Ibadi sentence that is no longer in the lesson. Leave only
   "The opening paragraph is an overview, not yet quoted from a source."
10. `foundations.map.1` b2: "the Ibadis themselves reject, as shown below", but nothing below shows it.
    Add al-Warjalani's two-groups quote from sects.early.1, or soften the sentence.
11. `quranic-sciences.compilation.1` b9: "did only only" in a quoteTranslation (the second writer's area).

### F26. The word pages' Quran text drops two words and marks a few wrong words (fixer, P3)
`assets/quran/verses.tsv` comes from MASAQ. Compared with the Tanzil text, its consonants differ in 84
verses. 82 of them are spelling differences, such as للذين for الذين. Two verses lose a word after
the vocative يا:
- 40:38 reads يَا اتَّبِعُونِ and is missing قَوْمِ.
- 37:102 reads يَا افْعَلْ and is missing أَبَتِ.

Root cards also mark the wrong word in a few verses where MASAQ's word numbers and the verse text
fall out of step: 3:75 (word 21), 40:38 (word 5), 2:144, 2:148 and 5:13. Root counts are right; only
the highlight moves. Fix in `tool/build_quran.py`: rebuild the verse text so it has one entry per
MASAQ word number. Add a test that compares the word count of each verse with MASAQ's last word
number. The root-cards thread is taking this.

## Open branches checked

- Second reader, 24 Dec. A reader who had not seen the first reader's report opened every quote on its
  page and read on past each cut. Corrections were then read again, in as many rounds as it took.
  - Passed first: #101, #102, #105, #124, #128, #130 to #132, #134, #135, #144, #145, #147, #150,
    #151, #156, #161, #164, #165, #168, #170, #171, #173 to #176, #178 to #180 and #183.
  - Then: #185, #186, #190 to #193, #195, #196, #201, #202, #211, #212, #215, #219 to #221, #226,
    #230 to #233 and #235 to #238. Some went into `main` inside a combined pull request.
  - #129 and #146 put twelve hidden passages back with their full quotes. Their content passes. They
    wait for the owner's yes.
  - What was found, most often first. Read for these before anything else:
    1. A cut that stops just before an exception, the author's own answer or a harsher sentence. Nearly
       every severe point was one of these.
    2. "Every", "always", "only" or "not at all" in the lesson, where the page has a condition.
    3. A handbook's bare text given as the school's view, where its commentary calls that view weak
       («ضعيف») and another one relied on («المعتمد»).
    4. A sentence credited to a commentator who only copies it, or "he" and "it" that point to the wrong
       man after a sentence was put in between.
    5. An Arabic quote made longer without its English, or the other way round.
    6. A correction proposed by a reader that was itself too short or too wide. Proposed wording is
       checked on the page like any other text, and re-read after it is in.
  - Not checked: printed editions behind the digital copies, and most Shia books outside those copies.
    Each lesson's `review.openIssues` names its own gaps.

- Round of 23-24 Dec (reports in the project's audit folder). Every quote was opened on its Shamela page
  or on thaqalayn/sunnah.com. Narrators were checked on the page where the chain is printed.
  - PR #94 (tajweed trainer): 47 هؤلاء marks were labelled as a joined madd. The cause was the
    "attached" test in build_tajweed.py. That was fixed, along with three rule texts. Passed at 5aaae40.
  - PR #100 (batch 11): two suspected errors were myths that a myth box quotes so it can correct them,
    not lesson claims. Small fixes. Passed at 1d6aa86.
  - PRs #101, #102 and #105 (story, hadith, Quranic sciences): all 636 quotes are on their pages. Fixes
    asked for before merge:
    - #101: name Sayf ibn 'Umar where he narrates; the app made its own chain judgements; tell
      al-Irshad's account beside al-Tabari's; drop value words; restore al-Mufid's wording.
    - #102: «فيما بلغني» is Ibn Ishaq's, not Ibn Hisham's; the Layth and Yahya ibn al-'Ala' gradings;
      al-'Awfi's chain.
    - #105: the Twelver view of abrogation (al-Khu'i); al-Tusi's four-way division; al-Wahidi's verdict.
    A second reader checks the Shia, Zaydi and Ibadi quotes.
  - PR #103 (Quran themes, prophets, translations, muhkam): passed.
  - PR #104 (six tajweed lessons): every quote matched by script, including al-Dabba's notes outside
    the main text. Passed.
  - PR #106 (179 quiz questions): no wrong key. Six small fixes were sent back. Nine of the ten lesson
    sentences its writers flagged were confirmed and are fixed in #113 (passed).
  - PR #110 (calendar): five fixes, then passed.
  - PR #114 (root cards): w-z-n missed mawāzīn and zinū (14 of 23), and q-w-m missed 33:33 wa-aqimna.
    Both were fixed (23 and 660). Older word-position problems: F26.
  - Arabic stages 2 to 6 (classical Arabic path): 31 grammar errors were fixed and re-checked, among
    them the dropped lā, 2:96, 2:17 mā and the Jalalayn reading of maliki. All quotes are word for
    word, including al-Bugha's notes on Bukhari 12 and 13. Every quiz reference resolves.

- PRs #82 and #88 (F25 items 1-10): every new sentence was checked against the quote in its block,
  including core-beliefs.3 b20 "Al-Hilli adds". Passed.
- PR #81 (batch 10: marriage and divorce, afterlife): nothing severe. Six wording fixes were applied and
  re-checked: consensus establishes the abrogation of mut'a rather than causing it; "not valid at all";
  "three count as three" was the lesson's own inference; the Mu'tazili view on the timing of the grave;
  the closing summary claimed every creed agreed; and the Ash'ari "No". Passed.
- PR #84 (memorizing the Quran 1-2): both al-Kafi reports and their gradings match thaqalayn; all Shamela,
  ketabonline and study quotes are present. Fixed: "major sin" for كبيرة; the Twelver view now says the
  reports differ, instead of leading with the one report graded majhul; the reason is credited to
  al-Juwayni, whom al-Suyuti quotes. Passed.
- PR #86 (people cards, 60 people): 22 Shamela pages opened. Fixed: Wasil was sent away by al-Hasan;
  Hanbal is Ahmad's grandfather; claims resting on "it is said" now say so; "great" in the app's own
  voice; Ibn Taymiyya's card is now sourced. Passed.
- Arabic stages 2-4 (before their PRs): 16 + 41 Shamela quotes confirmed. Every word item occurs in its
  cited verse. Found before the PRs open: twelve rules that said "always" where the lessons' own verses
  break them, two cuts that dropped the "lā" of a prohibition, a verse cited for a word that means
  something else there (2:96 law, 2:17 mā, 2:48 ʿan, 2:31 hāʾulāʾi), and two contested readings given as
  the only meaning (lan "never", nazzala "step by step"). Full lists:
  project files overnight/audit-reports/.

- PR #76 (Arabic path stage 1, nine lessons and their questions): content check 0 errors. Letter
  sounds, joining, vowels, shadda, hamza, tanwin, sun and moon letters, the joining hamza and pausing are
  all described correctly. Every gloss fits its verse, and every question has the right answers marked.
  All four Shamela quotes were confirmed on their pages (al-Shafiya 122235/38 = p. 96; al-Ajurrumiyya
  11371/1 = p. 5; Shadha al-'Arf 11243/162 = p. 146 and 11243/127 = p. 120). Sent to the writer to fix
  before merging: the sun-letter phonetics sentence is set under al-Hamalawi but isn't on his page; the
  Ajurrumiyya cut drops the fourth sign of a noun (prepositions); the silent wāw of ulāʾika needs a
  note; and one match question uses a word the lesson doesn't teach.
- PR #78 (299 quiz questions for 30 lessons): no answer marked wrongly, no pick-all question missing a
  right answer, and no question taking a side. Six small proof or wording fixes were sent to the
  gamification thread.

- Full re-check of main (23 Dec, 108 lessons): `tool/check_content.py` 0 errors, 0 warnings. 1,003 quotes
  were re-cut: 964 match OpenITI word for word, and all 73 ketabonline quotes match (kverify 0 bad). The
  14 OpenITI misses are the copy differences already recorded above: a verse reference inside al-Ibana,
  a split word in Luma', "العرض" and a footnote in al-I'tiqadat, the Ri'aya editor's footnote,
  al-Albani's footnote, and al-Risala's mid-sentence page marker. The rest were checked earlier by their
  own sites: al-Insaf on ketabonline, al-Sistani on sistani.org, and Irshad al-Fuhul on Shamela.
  Every Shamela link was compared with its book's offset. All the breaks are known drifts inside a book
  (al-Milal, al-Risala, Ibn Kathir, al-Hidaya), or pages confirmed one by one; this time al-Itqan
  11728/39 = 1/46 and al-Risala 8180/132 = p. 39 were opened. Death dates agree across lessons and
  books.json, and the three Hillis (Ibn Idris 598, al-Muhaqqiq 676, al-'Allama 726) are told apart
  everywhere. No new fix items.

- PR #60 (lessons batch 9: fiqh.prayer.2, fiqh.food.1, sources for foundations.core-beliefs.1):
  `tool/check_content.py` 0 errors. All 90 book quotes match OpenITI, including the Faqih passage on the
  adhan. The 15 Shara'i' quotes match ketabonline (kverify 0 bad). The part 5 links follow the rule label
  = page - 1999 (2058 = 5/59, 2060 = 5/61, 2090 = 5/91, 2092 = 5/93, 2093 = 5/94). On the web: al-Sistani's
  mas'ala on the testimony to Ali matches sistani.org 23720/4636, al-Kafi 2/25 matches thaqalayn
  2/1/15/1 with both gradings as given (al-Majlisi muwaththaq, al-Behbudi sahih), and Bukhari 8 matches
  sunnah.com. The Maliki rows on horses and predators say what Khalil and the Risala say. Two optional
  wording points: "Ibn Abi Zayd reports the prohibition" could read "reports the Prophet's prohibition",
  since the Risala quotes the hadith rather than ruling in its own words. And al-Hidaya's horse passage
  credits Malik with "disliked" ("وهو قول مالك"), while Khalil says forbidden, which the Maliki row could
  mention. No new fix items.

- PR #54 (myth boxes in fiqh.dress.1 and fiqh.music.1, and the music summary fix): `tool/check_content.py`
  0 errors. Every quote in the four boxes is one the lessons already used. All 85 quotes in the two
  lessons match OpenITI, and the Shara'i' quotes match ketabonline. One kverify run showed 3 misses
  from slow page loads; a re-run gave 0 bad. Each box's answer says only what its quotes say: the death
  dates are right, the face-veil box marks what later manuals are not yet quoted on, and the summary no
  longer credits al-Hidaya with the frame drum. No new fix items.

- PR #53 (foundations.method.1, foundations.authority.2): `tool/check_content.py` 0 errors. All 13
  book quotes match their OpenITI copies, and their page links follow each book's offset. The Sistani
  quote (mas'ala 8, with its elision) matches sistani.org 23720/3600; it was already confirmed in batch
  6, so the open issue asking for that check can be closed. All 15 web quotes were found on their pages
  (Wikipedia "Darse Nizami" and "Al-Azhar University", islamic-laws.com on the hawza, WikiShia on
  Durus fi 'Ilm al-Usul), and the year counts are given to the right hawza levels. One small wording
  point, not a fix item: "goes back to Nizamuddin Sihalivi ... (1161 AH / 1748 CE)" gives his death
  year. "(d. 1161 AH / 1748 CE)" would stop the date reading as the syllabus's founding year.

- PR #48 (lessons batch 7: fiqh.dress.1, fiqh.music.1): `tool/check_content.py` 0 errors; schema valid.
  All 62 quotes match: every OpenITI book word for word, including the new books Fath al-Bari and
  Mawahib al-Jalil, and the 12 Shara'i' quotes against the ketabonline pages (kverify: 0 bad, including
  parts 2, 3 and 6). Page links follow each book's offset. Opened and confirmed: Fath al-Bari 1673/5813 =
  10/52 (Shamela ids run about 122 ahead of the OpenITI markers here) and al-Hidaya 11820/1022 = 4/365
  (+9 in this stretch, against +8 two pages later). Prose reports each school's view without
  judgement. No new fix items.

- PR #42 (lessons batch 6: usul-al-fiqh.rulings.1, foundations.authority.1, fiqh.prayer.3,
  aqeedah.unseen.1): `tool/check_content.py` 0 errors, 0 warnings; schema valid. 140 quotes checked:
  all 135 from OpenITI books match word for word, including the new books al-Kashshaf, Maqalat
  al-Islamiyyin, Rawdat al-Nazir and Mabadi' al-Wusul. The other 5 are al-Sistani's Minhaj (mas'ala 1, 2
  and 8), all confirmed on sistani.org (book 23720/3600). Page links follow one offset per stretch of
  each book, including the drifts the writer noted (Hidaya prayer chapter, Minhaj, Khalil p. 33 over two
  ids). Opened and confirmed: Ibn Kathir 23604/3049 = 7/71 (the offset jumps there, the link is right),
  Rawdat al-Nazir 12010/1053 = 2/347, al-Kashshaf 23627/323 = 1/320. Not checkable from here: the
  al-Tabarsi links on lib.eshia.ir (vol. 2 of the OpenITI copy is paginated differently, so the page
  numbers can't be confirmed from it; already in openIssues) and Mabadi' al-Wusul, which has no page
  link yet (in openIssues). No slanted wording found. No new fix items.

- PR #35 (lessons batch 5: hadith-sciences.transmission.1, tafsir.comparing.2, usul-al-fiqh.methods.1,
  plus the F22 fix): schema valid, no missing glossary terms. 166 quotes checked against OpenITI: 162
  match word for word. The other 4 are copy differences, not lesson errors: the al-Murtada footnote on
  al-Ri'aya p. 64 (an editor's note missing from the OpenITI text, already in openIssues) twice, and
  al-Risala pp. 504-505 twice, where the OpenITI copy has a "[ص: 505]" page marker mid-sentence.
  New books mapped: al-Mustasfa (Shamela 5459, offset -2), al-'Udda and al-Sara'ir (OpenITI Shia
  copies; their lib.eshia.ir page numbers were read on the owner's PC and can't be opened from here).
  Page links follow fixed offsets per book; shamela 5459/171 = p. 173 and 6301/571 = 2/200 were opened
  and match. The prose is descriptive throughout. One suggestion: F23.

- Batches 3 and 4 (#29, #31, merged): schema valid; every term has a glossary record. All quotes from
  OpenITI books match, including the new books al-Risala of al-Shafi'i, al-Muhalla, al-Kafi of Ibn
  Qudama, Zad al-Mustaqni', al-Mu'tabar, Tarikh Baghdad, al-Risala al-Qushayriyya and Luma' al-Adilla.
  Four showed small differences and were checked one by one: all are differences in the copy, not in
  the lesson (a verse reference inside al-Ibana's text, a split word in the OpenITI Luma', "العرض" for
  "العرش" in the OpenITI copy of al-I'tiqadat). al-Albani's footnote in `sects.early.1` was confirmed
  on its Shamela page (p. 62, note 2), and the lesson correctly credits it to al-Albani, not al-Tahawi.


- PR #25 (lessons batch 2: Shia branches, Quran structure 1 and 2, hadith terms): schema valid; all 73
  quotes from books in OpenITI match word for word, including new books al-Itqan (25), Tadrib al-Rawi
  (11), Majma' al-Bayan (11), al-Ri'aya (4) and Majmu' al-Fatawa (1); the one Irshad al-Fuhul quote
  was confirmed on its Shamela page (1/95). Only open point: missing glossary words (F21).
- PR #23 (learning features) is app code from the improvements thread; not audited here.


- `claude/overnight-lessons`, commit 1bcb019 (five pillars lesson): schema valid; all 7 book quotes
  match OpenITI word for word. Uses `##` headings and `*italics*` (see F2).
- PR #9 (About page): fine as code. Its text promises page links that the app does not yet show (F1).

## How to re-run the checks

Scripts in the project folder `overnight/audit/`:
- `static.py <repo>`: schema, ids, citations, Arabic in English, markdown, status vs open issues.
- `cits.py` (run inside `assets/content/`) then `qv.py`: re-cut every quote from the OpenITI copies
  (needs the sparse OpenITI clones under `/home/user/iti`; `found.json` maps book ids to files).
