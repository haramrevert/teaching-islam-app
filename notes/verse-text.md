### App
- Where a lesson points to a verse of the Quran, the lesson and its card now show the verse itself: Arabic, how it sounds, and English, each on its own line. Before, only the number was shown. A long passage shows its first three verses, and the rest after a tap.

## Initiative
### Verses in lessons use the text of the memorizing mode
- Lessons read the same three files as the memorizing mode, so there is one copy of the Quran in the app and `tool/check_quran.py` guards it.
- The English is Pickthall (1930), because it is free to share, and its name stands under every verse. The owner's first choice, Saheeh International, needs its publisher's permission. To change it, replace the English file and the name in `lib/features/quran/verse_text.dart`.
- Pickthall writes old-fashioned English ("Lo!", "thee"). Lessons that depend on one word of a verse explain it in their own text.
