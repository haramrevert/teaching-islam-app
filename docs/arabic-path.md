# The classical Arabic path

The plan for the "Arabic for learners" section: from the alphabet to reading short suras, a hadith
and lines from the books the app quotes. Made on 23 December 2026 at the owner's request
("maybe also add a learning classical Arabic path").

## How established courses order it

| Course | Order | What we take |
|---|---|---|
| Alan Jones, *Arabic Through the Qur'an* (40 lessons) | Script; nouns, plurals, cases, prepositions, idafa; perfect verb (8), derived forms (15), imperfect (16), moods (18, 20); inna, relative clauses; weak verbs; conditionals | Nouns before verbs; every example is Quranic |
| W. M. Thackston, *An Introduction to Koranic and Classical Arabic* (40 lessons) | Script and pausal forms; article and cases (1); construct (3); plurals (4); perfect (6); imperfect (12); moods and imperative (18 to 20); passive; derived forms (24 on), with reading passages from lesson 12 | Few words that come back often (about 450 active in the whole book); readings early |
| Madinah books (*Durus al-Lugha*), book 1 handouts | Parts of speech, alphabet, cases, nominal sentence, prepositions, pronouns, idafa, adjectives, dual and plurals, numbers | The three cases right after the parts of speech |
| *Al-Ajurrumiyya* (Ibn Ajurrum, d. 723 AH), the first grammar in many madrasas | Kinds of word; what case is; its signs; verbs; the nominatives; the accusatives; the genitives | The learner can read this book itself at the end; it is quoted throughout |
| South Asian madrasas (*Mizan al-Sarf*, *Nahw Mir*) | Word patterns (*sarf*) and sentence grammar (*nahw*) as two subjects side by side | Roots and patterns get their own stage |

Our order: script, words and roots, nouns, verbs, sentences, passages. Each stage ends with something
real that the learner can now read, so stopping after any stage still leaves something useful.

## Stages and lessons

| Stage (module) | Lessons | At the end the learner can |
|---|---|---|
| 1. Alphabet and transliteration; Read the script | `alphabet.1-2`, `script.1-7` | read vowelled words aloud; read sura 112 |
| 2. Roots and patterns; The most frequent words | `roots.1-2`, `words.1-8` | find a word's root and recognise the most frequent words of the Quran |
| 3. The noun and its endings | `nouns.1-9` | say why a noun ends in -u, -a or -i |
| 4. The verb | `verbs.1-10` | tell who did what, and when |
| 5. The sentence | `sentences.1-7` | follow a verse or a legal rule clause by clause |
| 6. Read real passages | `reading.1-6` | read al-Fatiha, short suras, a hadith, and lines of grammar, law and tafsir |

Lessons are short: one idea, a table or a list of real words, one quote from a grammar book, and
10 to 13 questions. `arabic.alphabet.1-2`, `roots.1-2` and `reading.1` are also on My path, so those five
must make sense without the others.

## Where every form comes from

- **Example words and verses**: cut by script from the app's Quran text (`assets/quran/verses.tsv`,
  MASAQ). A word with a `ref` is compared with that verse by `tool/check_content.py`.
- **Case, mood and word class**: compared with MASAQ's tags. Where a tag and the grammar books disagree
  (MASAQ has some wrong tags), the lesson leaves that example out.
- **Rules**: *al-Ajurrumiyya* and Ibn Hisham for sentence grammar, al-Hamalawi's *Shadha al-'Arf* and Ibn
  al-Hajib's *al-Shafiya* for word forms, each quoted with its page.
- **Transliteration**: made from the vowels by `tool/arabic_translit.py`; the content check warns when a
  lesson's line and its vowels disagree.
- No explanation or exercise is taken from a modern textbook. Only the order of topics was compared.

## Exercises

Question files (`assets/content/checks/`) have five kinds, all answered and reviewed the same way:

| `kind` | What the learner does | Fields |
|---|---|---|
| `choose` (default) | Pick one or more answers | `options`, `answers`; `arabicOptions` for Arabic answers; `arabic` for a word shown above |
| `build` | Tap letters or words in the right order | `tiles` in the right order, `extra` wrong tiles, `joiner` (`" "` for sentences) |
| `match` | Pair Arabic with meaning or sound | `pairs` |
| `type` | Type a letter, a word or a sentence | `answer` without vowel signs, or with them and `vowels: true`; the file's top-level `keyboard` lists the letters taught so far (leave it out for all) |
| `say` | Read aloud, compare, and rate their own reading | `reveal`, whose Arabic is shown to read |

`reveal` shows Arabic, transliteration and English once the question is answered.

## Typing and skill levels

- **The app's keyboard** (`lib/features/typing/`) has the letters in the places of Android's own Arabic
  keyboard (`rowkeys_arabic1` to `3` in the Android Open Source Project's LatinIME). Letters not taught yet
  leave a gap, so known letters never move. Letters with a hamza get a row of their own, because on a phone
  they are hidden behind a long press.
- **Tracing** (`lib/features/tracing/`): the target is the letter as the app's own font draws it, so every shape
  is covered without hand-made stroke data. Limits are in `TraceResult`.
- **The phone's keyboard:** no Android app may switch a keyboard language on. "Your Arabic" has a guide, a
  button to the phone's keyboard settings, and a field to try it. Steps are from Google's and Samsung's help pages.
- **Typing tests have no other way to answer** (owner's decision). They can be put off for later or
  switched off in "Your Arabic"; nothing already earned is lost.
- **Speaking tests** use the shared recorder (`lib/features/voice/`). The learner judges the reading; the app does
  not listen to it. "Nearly" passes the question, only "Good" raises the speaking level. They too can wait or be
  switched off.
- **Levels** (`lib/features/skills/`): `choose` and `match` count for reading, `build` and `type` for writing.
  A level rises with the number of different questions answered right: 5, 15, 30, 50, 75 and so on.

## Not done, and why

- **Sound.** Recordings or a speech engine would help most with ḥ, ʿayn and the heavy letters. That needs
  a new package or licensed recordings, which is the owner's decision.
