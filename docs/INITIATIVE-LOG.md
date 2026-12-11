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
