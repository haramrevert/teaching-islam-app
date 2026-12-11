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
  Both now match the Shamela page (11812/191, fetched).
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
