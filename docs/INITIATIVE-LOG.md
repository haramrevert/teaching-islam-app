# Initiative log

Changes Claude made on its own initiative (or at another Claude thread's
suggestion) while the owner was away, and the judgment calls behind them.
Newest first. The owner can reverse any of these.

## 2026-12-11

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
