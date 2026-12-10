# Learn Islam

A free, open-source Android app that teaches Islam to people starting from zero: Quran, hadith, fiqh, usul al-fiqh, aqeedah, sects, Sufism, history, and a library of scholars and books.

The app describes the tradition from within. It reports what each group, school and scholar holds and on what evidence, without asserting that any position is true. The one judgement it makes is about internal consistency: where a scholar applies a standard of reasoning to others and drops it for their own position, the lesson carries a consistency note.

## What is in this version

This is the skeleton: every section and module exists, with placeholder lessons, so the structure can be tried on a phone before content is written.

- First launch asks a few questions (Muslim or not, tradition, branch, madhab, aqeedah, how much you know) and places you on your path
- **My path**: stages in order, split by choices: Sunni or Shia, Shia branch, aqeedah (Ash'ari, Maturidi, Athari, Mu'tazili), madhab, how rulings are shown, and Sufism. Stages after an open choice wait until it is made; stages you probably know are marked optional
- **Explore**: all 15 sections in colour-coded families (Quran green, hadith amber, law blue, belief purple, history red), open to everyone whatever their path
- Rulings can show only your own school (others one tap away) or every school with yours first
- Lesson screen with Arabic, transliteration and English on separate lines, Quran and hadith references, side-by-side positions and consistency notes where a lesson has one
- Word pages (layout only for now)
- Everything is bundled in the app, so it works offline

## Getting the app on a phone

**Tested versions:** download the APK from the [Releases](../../releases) page and open it on the phone (Android asks you to allow installs from that source).

**Latest work in progress:** every merge to `main` and every pull request also builds an APK. Open the **Actions** tab, pick a **Build app** run, and download **learn-islam-apk** from its Artifacts.

How changes, reviews and releases work: see [CONTRIBUTING.md](CONTRIBUTING.md). What changed in each version: see [CHANGELOG.md](CHANGELOG.md).

Until a permanent signing key is set up, each build is signed differently, so uninstall the previous version before installing a new one.

## Content

Lessons are JSON files in `assets/content/lessons/`, one per lesson, described in [`schema/README.md`](schema/README.md) and checked against [`schema/content.schema.json`](schema/content.schema.json). The path is defined in `assets/content/roadmap.json`. The list of sections and modules lives in `tool/curriculum.py`; after changing it run:

```
python3 tool/generate_content.py
```

That rewrites `assets/content/sections.json` and adds a placeholder for any new lesson. It never overwrites a written lesson.

## Development

```
flutter pub get
flutter test
flutter run
```

## Licence

GNU General Public License v3.0, see [LICENSE](LICENSE). The Arabic font is Noto Naskh Arabic under the SIL Open Font License (`assets/fonts/OFL.txt`).
