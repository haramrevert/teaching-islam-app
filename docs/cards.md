# Learning with cards

The owner asked for learning that is "more card oriented, with flash cards and such", with lessons
taken from Duolingo and similar apps (23 December 2026). This is how it works and why.

## What the learner gets

- **Learn with cards**, a button at the top of every written lesson. It shows the same lesson one
  short thing at a time, with a question after every few cards. What was missed comes once more at
  the end. Long lessons have parts, each ending at "a good place to stop", and the deck opens where
  the learner left it.
- **Flash cards** in the *Today* box on My path: the words of finished lessons and of cards they judged in a deck, and "What do they say?" cards
  that ask how one school or scholar answers a question. The learner answers in their head, turns
  the card and says whether they knew it.
- The lesson page stays as it is. Nobody has to use cards.

## Where the cards come from

`lib/features/cards/deck.dart` makes them from the lesson file when a deck is opened. There is no
second text to write, check or keep up to date, and a new lesson has cards at once.

| In the lesson | As cards |
|---|---|
| Text | One card per paragraph or two (about 320 characters); a paragraph is never cut |
| Arabic phrase | A card to turn: Arabic and transliteration first, then the meaning |
| "You may have heard..." | A card to turn: the claim first, then what the sources say |
| A question with several views | The question and who answers it, then one card per view, the learner's own first |
| Verse, hadith, note, table | A card of its own, or with the text that introduces it |
| Check questions | After the passage they are about, at most one after every three cards |

**A short card must not change the meaning.** Nothing is shortened: `test/unit/deck_test.dart`
compares every paragraph, view and source of every lesson with its cards. A view always shows the
question, who holds it, "View 2 of 5", its sources and "All views on one page".

**Where cards fit badly.** Long arguments and comparisons. A few paragraphs are longer than a
small screen and scroll. For comparisons each view card links to the whole table. Words such as "quoted
above" in a text point to an earlier card. If learners lose the thread somewhere, the lesson's
paragraphs should be shortened there, not the card.

## What the research says

"Seen" says how far the source was read.

| Finding | Source (seen) | In the app |
|---|---|---|
| Material in short parts that the learner moves through is remembered and used better (small to medium effect) and is less tiring, but takes longer. | [Rey and others](https://is.tuebingen.mpg.de/publications/rey2018segmenting) (abstract) | Short cards, parts, a place to stop |
| Dropping cards you think you know hurts learning a little, in four experiments. | [Kornell & Bjork 2008](https://bjorklab.psych.ucla.edu/wp-content/uploads/sites/13/2016/07/Kornell_Bjork_2008_Memory.pdf) (summary of the article) | No "remove card" button; known cards come back later and later |
| Practising facts did not improve answers to questions that need more thought. Practising such questions did. | Agarwal, in [Learning Scientists](https://www.learningscientists.org/blog/2019/6/27-1) (second-hand) | "What do they say?" cards ask for a whole view, not only words |
| Writing an answer beat answering in one's head for definitions (g about 0.45), but silent recall gained more per minute. | [Rivers and others 2025](https://link.springer.com/article/10.1007/s10648-025-10040-4) (summary of the article) | Flash cards for speed, answered questions for checks |
| Guessing before learning helps with what was asked (g = 0.54), not with the rest (0.04). | [St. Hilaire and others](https://doi.org/10.3758/s13423-023-02353-8) (abstract) | Phrases ask for a guess before the meaning is shown |

**Taken from [Duolingo](https://blog.duolingo.com/duolingo-teaching-method):** sittings of a few
minutes, doing something from the start, and a second try for what was missed. **Left out:** lost hearts, streaks that break,
guilt messages and mascots (see `gamification-research.md`).

## Rules for the flash card pile

- At most ten new cards a day, counted over the whole day, so that reviews do not pile up. Due cards
  always come first.
- A word known three times is asked the other way round, from meaning to Arabic.
- "Only my school" also applies to the "What do they say?" cards.
- Learners judge themselves, so flash cards give no XP and do not count as passing anything. A
  sitting does count as a day of study.
- Kept in its own store (`flashcards.v1`), apart from the questions of the daily review.

## Work with sources

`lib/features/source_skills/` holds exercises that practise a skill, not one lesson's facts. They are
made from the lessons a learner finished, and from data that is checked already:

| Skill | Made from | Left out on purpose |
|---|---|---|
| Compare schools | the tables of rulings (`assets/content/grids/`) | manuals that are silent; "under conditions" as a wrong answer to yes or no |
| Find the right book | `books.json`: author and school | books whose record names no plain school; names that give the answer away |
| Check the dates | `books.json`: year of death | gaps of 31 to 149 years, where the dates alone settle nothing |

- "The dates leave it open" never means that two people met; the explanation says so.
- A round has up to eight questions and is passed with three out of four right. It gives XP once a
  day for each skill, and its questions do not go into the daily review, because they are made anew.
- To get more questions, add a table of rulings to a lesson, or complete a book's record.
- *Judge a chain* is written by hand, in `assets/content/chains.json`: the narrators are imagined, and each
  answer rests on a rule quoted in a lesson (`ref`). Name whose rule it is in the question.

## To add a kind of card

Add a class to `deck.dart` (or to `flash.dart` for something to recall), draw it in
`card_views.dart`, and make `deck_test.dart` prove that nothing from the lesson is lost.
