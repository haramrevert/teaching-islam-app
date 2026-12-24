# Lesson format

Every piece of content in the app is a small file kept apart from the code. Four kinds of file exist:

| Kind | One file per | Example id |
| --- | --- | --- |
| Lesson | lesson | `foundations.core-beliefs.1` |
| Scholar | scholar in the Library | `ibn-kathir` |
| Book | book in the Library | `tafsir-ibn-kathir` |
| Term | glossary entry | `shahada` |

The exact rules are in `content.schema.json`. The app checks every file against it, so a lesson missing a source or a translation is caught before it ships.

## What a lesson is made of

A lesson has a title, a one-line summary, the step of the learning path it belongs to, and a list of **blocks** shown top to bottom:

| Block | What the learner sees |
| --- | --- |
| text | A paragraph, with sources |
| arabic | Arabic script on its own line, then the transliteration on a new line, then the English on a new line (never run together); each word links to the glossary |
| quran | A verse (`"ayah": "30"`) or range (`"30-39"`), shown from `assets/quran/mushaf` in Arabic, transliteration and Pickthall's English. A range of more than four verses starts folded |
| hadith | Arabic, transliteration and translation, each on its own line, then the reference, who graded it and how, and which traditions accept the collection |
| positions | A side-by-side table of views on one question: who holds each, their evidence and reasoning. The learner's own track is listed first |
| consistencyNote | The consistency flag box: the standard, who it was applied to, where it was not applied, and the sources for each. If the scholar gave a reason for the difference, that is shown instead of a flag |
| note | A marked aside: disputed point (`disputed`), historical context (`historical`), tip (`tip`), or a "You may have heard..." box (`myth`). A myth box has `claim`, the commonly heard statement, and `markdown`, what the sources actually say, and must cite `sources` |
| letters, words, table, reading | Only in the Arabic lessons: letter cards, word lists, grammar tables, and passages read word by word. A word with `ref` is compared with that Quran verse. See `docs/arabic-path.md` |
| libraryLink | A link to a scholar or book profile |

Any block can carry `showFor`, so it only appears to learners on a given track (for example a Twelver-only phrase). Everything else is shown to everyone.

Every lesson also has a **review status**: placeholder, draft, sourced or reviewed, plus a list of open issues. The app skeleton will use placeholder lessons, and nothing marked draft ships in a public release.

## Scholar and book profiles

A **scholar** profile holds the name in Arabic, transliteration and common English form; birth and death years in both calendars (marked when disputed); tradition, madhab and aqeedah; fields; and an **importance** rating per field (foundational, major, notable, minor) with the reason, and within which tradition that holds.

A **book** profile holds the author, field, genre, method and focus; a **usage** rating (standard, widely used, specialist, rarely used) with the reason; **strengths** and **weaknesses**, each credited to named scholars who made the assessment; and **comparisons** with peer books (this is where Tabari vs. Ibn Kathir vs. Qurtubi lives).

## People

`assets/content/people.json` holds short cards on the people the lessons name most, so a learner can tap a name and see who it is. `assets/content/lesson_people.json` lists the people each lesson turns on.

- **people:** `id`, `name` (the one short name used everywhere), `arabic`, `transliteration`, `died` (AH; `diedNote` for a second date), `role` (who this is, 65 characters at most), `why` (why the learner meets them, 190 at most), `also` (other spellings the lessons use), `nameMeaning`, `notToConfuse` (someone with a similar name) and `sources`.
- **links:** how two people are connected, stored once with a wording for each card (`fromText`, `toText`) and at least one source.
- **circles:** groups of at most five people with a two- or three-sentence story. Every person is in exactly one.
- Every card and every link has a source with a quote. A connection nobody's book states is left out.
- `notWhen` lists phrases in which the name is someone else, so it is not underlined there: "al-Qadi Abu Bakr" is al-Baqillani, not the caliph.
- Leave a name out of `also` when several people share it (plain "Muslim", "Ahmad" or "al-Hilli").

## Key words

A lesson with more than six `terms` shows six of them first and the rest behind "more words". `assets/content/key_words.json` names those six per lesson, in the order to learn them: the words the lesson cannot be understood without, not ones taught earlier. `showAll` lists lessons whose point is the whole list. Without a line, the first six of `terms` are shown and the content check warns.

## The example

`example-lesson.json` is the shahada lesson. Read as the app would show it:

> **The shahada: the declaration of faith**
>
> The shahada (testimony) is the sentence by which a person declares that they are Muslim...
>
> أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا ٱللَّٰهُ، وَأَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ ٱللَّٰهِ
>
> *Ashhadu an lā ilāha illā-llāh, wa ashhadu anna Muḥammadan rasūlu-llāh*
>
> I testify that there is no god but God, and I testify that Muhammad is the messenger of God.
>
> Quran 47:19 and 48:29 (where each half echoes the Quran)
>
> Hadith: "Islam is built on five..." (al-Bukhari 8, graded sahih by inclusion in al-Bukhari's collection; accepted by Sunnis)
>
> **Is anything added to the shahada?** Sunni: no. Twelver Shia: often adds a line about Ali; jurists differ on its status.
>
> *(Twelver track only)* أَشْهَدُ أَنَّ عَلِيًّا وَلِيُّ ٱللَّٰهِ

It is marked **draft** because three references still need checking; those are listed in the file.

## Quoting sources

- A citation can carry `quote` (the exact words, cut from the named edition, never typed from memory), `quoteTranslation` (required for Arabic) and, for short phrases, `quoteTransliteration`. The app shows the source line, then the Arabic, transliteration and English, each on its own line.
- Book citations use an id from `assets/content/books.json`, which holds the author, death date, school and edition used.
- In a `positions` block the quotes sit behind a "Read the texts" button under each view, so the views stay easy to compare.
- A lesson is `sourced` when every quote in it has been checked word for word against its named edition (and linked to its page where one exists). Overview paragraphs that are not yet backed by a quote, and anything else still unchecked, are listed in `openIssues`, which the app shows at the end of the lesson. A lesson with an unchecked quote stays `draft`. `reviewed` means sourced with no open issues left. (Owner decision pending; adopted overnight 2026-12-11 from the audit, item F11.)
