# Initiative log

Changes Claude made on its own initiative (or at another Claude thread's
suggestion) while the owner was away, and the judgment calls behind them.
Newest first. The owner can reverse any of these.

## 2026-12-11

### Audit fixes (FIXES.md from the audit thread, PR #10)
Each entry names the audit item it closes.

- **F1, quote page links:** every quote now shows an "Open page · shamela.ws" (or
  ketabonline.com, lib.eshia.ir, ...) link under it that opens the cited page in the
  browser. A quote without its own link falls back to the book's link. Added the
  `url_launcher` package and the Android entry that lets the app open https links on
  Android 11 and later. The About page's GitHub address uses the same link.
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
