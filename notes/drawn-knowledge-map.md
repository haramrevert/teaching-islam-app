### App
- The knowledge map is now a real map. The basics stand in the middle, the other subjects on a circle around them, and
  lines show which subjects build on each other. Tap a subject to open its own map, with every topic by name; what
  you have not reached yet is faded. Drag, pinch or use the buttons to zoom, and jump to any subject from the row on top.
- "What's next" on the map follows your own path, so your school's lessons come first there too.
- Subjects have plain English names on the map and on labels, such as "Law", "Belief" and "Quran commentary". The Arabic
  word and its transliteration stand above an opened subject, each on its own line.
- The map follows the look you use: its colours, letters and shapes. It stands still, except for a short light when you
  pass a topic, with your reward sound or vibration if you switched one on. "Show as a list" brings back the list, and
  the app starts with the list when your text is large.
- Test versions: two new questions under "Feedback on new options", about that light and about what the Map tab opens on.

## Initiative
### The knowledge map, drawn
- Owner: not a real tree and not childish, but like the curriculum graph of the school 42; subjects that open into their
  own maps, quick jumps, zoom, faded topics, lines for real links between subjects, little movement. After the mock-ups:
  "All designs are good", with the letters of the app's looks. So the map has no look of its own: it reads `AppLook`.
- Judgment calls: tapping a subject first names what it builds on and leads to; only passing a topic or chapter test moves
  anything, once, when the learner is back on the map; the list stays one tap away and is where large text starts;
  topics of one subject lock each other, lines between subjects only inform.
- Plain English names: the short names in `sections.json` are now English everywhere, because "Ulum", "Mustalah" and
  "Usul" say nothing to a beginner. The long titles in Explore are unchanged. Arabic words sit beside them in the same
  file; Basics, Arabic, Sects, History and Library have none.
- A line between two topics is drawn only where `prerequisites.json` says that one builds on the other. Schools stand side
  by side under their chapter, never under each other. Lines of different topics may cross but never share a piece. Tests
  check both for every subject, and for made-up chapters that are far more tangled.
- Left for later: the web view of one topic, person or word with its neighbours.
