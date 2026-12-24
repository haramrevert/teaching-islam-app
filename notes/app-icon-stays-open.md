### App
- Changing the app icon no longer closes the app about a second later (Android 10 and newer). Android 9 and
  older still close it, and the App icon page says so.

## Initiative
### Changing the icon closed the app
- Cause, read in Android's source: a running app remembers the icon entry it was opened with, and Android removes
  it from the screen once that entry is switched off. The first emulator script ended before that second was over.
- Judgment call: the app re-opens itself in place under its own name before the switch, instead of waiting until the
  learner leaves the app. Waiting would have closed it while they were only reading a source in the browser or
  picking a file.
- The script "Change the app icon" now waits, and changes the icon twice.
