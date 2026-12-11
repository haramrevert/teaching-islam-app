# Initiative log

Changes Claude made on its own initiative (or at another Claude thread's
suggestion) while the owner was away, and the judgment calls behind them.
Newest first. The owner can reverse any of these.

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
