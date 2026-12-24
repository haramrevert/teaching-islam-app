### App
- The people a lesson introduces come back in your daily review from the next day ("Who is this?"), only for lessons
  you marked as done and once per person.
- Lessons with many Arabic words show the six to learn first; the others open with one tap. Nothing was removed.
- More phones are recognised as OLED or LCD (OnePlus, Xiaomi, Redmi, Sony, Nothing). With a connection the app fetches
  the newest list of screens once a week, unless "Look for updates by itself" is off. Your phone's model is never sent.
- True black now also covers the glossary, and the bars of Saved, the glossary and Memorizing are dimmed in dark mode.
- Long lessons as cards are cut into shorter sittings: several big disagreements in a row, or the flash cards at the
  end, no longer make one very long part.
- The subject labels in Search and in the daily questions are a little darker where they were hard to read.

### Build
- The emulator check waits until Android has closed the old app before it opens it again, and prints Android's own notes
  when an app does not open.

## Initiative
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
