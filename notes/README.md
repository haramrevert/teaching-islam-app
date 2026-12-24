# One note per pull request

Say here what a pull request changes, in a file of its own, such as `notes/dark-mode.md`. Nobody else edits
that file, so two pull requests never conflict over it. Do not edit `CHANGELOG.md` or `docs/INITIATIVE-LOG.md`
by hand: `python3 tool/collect_notes.py` moves the notes there, now and then and before every named release.

```
### App
- What the learner sees differently, in one or two sentences.

## Initiative
### A short title
- What Claude decided without the owner asking, and why. Leave this part out if there is nothing.
```

Headings for the first part: *Lessons*, *App*, *Build*, *Docs*.
