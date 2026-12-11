# Quran data (not bundled)

Word pages can show a root card: the root, its word forms and counts, the suras where it is most
frequent, and every verse with the word marked. The app reads that from three files here:

- `roots.json`: every root with its word forms, their counts, and every occurrence (sura:verse:word).
- `verses.tsv`: the Arabic text of every verse.
- `term_roots.json`: the root of each glossary term.

**They are not in the repository.** They were built from the Quranic Arabic Corpus morphology 0.4
(Kais Dukes, corpus.quran.com). Its site calls it GNU GPL, but its FAQ also limits use to
non-commercial research, and the file's own terms forbid changing it. A non-commercial limit is not
compatible with the GPL v3 this app uses, and these files are changed (re-shaped) data. So they stay
out until the owner picks a source whose licence allows it, or gets permission.

Without the files the app works as before; word pages leave the root card out.

To build them from a dataset you are allowed to use: `python3 tool/build_quran.py <morphology file>`.
The word-form transliterations come from `tool/translit.py`; short root meanings are kept in
`tool/build_quran.py`.
