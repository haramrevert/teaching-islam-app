### Build
- The emulator script "Change the app icon" also passes when a run repeats every script: it first chooses another
  icon, because Android keeps the chosen one when the app's data is cleared.

## Initiative
### Does staying open after an icon change ever keep the app from opening?
- Measured on the emulator with the fix in place: 294 of 294 starts from the home screen, after a force-stop, and
  after clearing the data and waiting. Only opening the app within the same second as clearing its data sometimes
  fails, and that also happened without the fix.
