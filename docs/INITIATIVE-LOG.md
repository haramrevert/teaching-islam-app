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
  Android 11 and later. The About page's GitHub address uses the same link. Follow-up
  from the audit's review: hadith blocks (sunnah.com) and plain "Source:" lines in
  comparisons link to their page too.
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
