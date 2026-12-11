# What beginners ask about Islam, and where the lessons fall short

Research report, 11 December 2026. Written by Claude at the owner's request ("see what questions people are
asking on forums about Islam, and how the app could incorporate this lack of knowledge into lessons ... make
learning an incremental path where knowledge builds upon knowledge").

The report has four parts:

1. What people ask: 20 recurring question clusters and 18 common factual mistakes.
2. How the current 100 lessons cover them.
3. New lessons and changes to existing placeholders that would close the gaps.
4. How the curriculum is ordered as a prerequisite path. A separate pull request carries the code for this part.

The app's stance applies to every proposal here. Lessons describe what each school and source holds. They never
say which view is right. A question that forums frame as "is Islam right about X?" becomes a lesson on "what the
schools say about X, and on what grounds".

---

## 1. What people ask

### How the questions were gathered

**Sources reached:**

- **r/islam:** the wiki and its FAQ (31 topics), plus its "Collection of FAQs" post.
- **Other subreddits:** the r/Quraniyoon FAQ, front-page snapshots of r/AcademicQuran and r/exmuslim, a
  moderator post on repeat questions in r/AcademicQuran, and one comment chain from the r/exmuslim "Why we left
  Islam" megathread.
- **Q&A and da'wa sites:** AboutIslam's "50 common questions new Muslims ask", NewMuslims.com lesson 26, the ING
  "Top 100 FAQ" categories, IslamReligion.com's most-viewed list (with real view counts) and al-islam.org's
  question list on the Shia.
- **Surveys:** the Pew religious knowledge surveys of 2007, 2009, 2010, 2017 and 2019, and the Ipsos "Perils of
  Perception" survey of 2016.

**Not reached:**

- islam.stackexchange.com and its API (the network policy blocks them)
- Quora (it blocks automated readers)
- r/progressive_islam, r/AskMiddleEast and r/converts
- any IslamQA popularity list

So there are no Stack Exchange vote or view counts here. If the owner allows `api.stackexchange.com`, a
per-question ranking can be added later.

**How frequency is judged.** Each cluster's rating rests on whether the question appears in curated FAQ lists,
which shows moderators saw it often. Where they exist, it also uses view counts and Pew items. A rating that rests
only on a one-day forum snapshot is marked *inferred*.

### Who asks

Four groups ask, and they need different things from the same lesson:

| Group | Typical need |
|---|---|
| Newcomers and converts | Orientation and practice: what is required, how to pray, what words mean |
| Born Muslims | Why their family's practice differs from what they read online; "do I have to follow a madhab?" |
| Sceptics and ex-Muslims | The textual basis of contested rulings (Aisha's age, apostasy, slavery, women's testimony) |
| Academically curious | How the Quran and hadith were transmitted; how the tradition's own account compares with manuscript evidence |

### The 20 question clusters

The Rating column gives the frequency (H = high, M = medium) and the evidence behind it.

| # | Cluster | Typical questions (verbatim where quoted) | Rating | The missing concept |
|---|---|---|---|---|
| 1 | What is Islam at all? | "What are the Five Pillars?", "Who is Allah?" | **H**: top of the r/islam FAQ; "Who is Allah?" 1.3M views on IslamReligion | Basic map of beliefs, practices and vocabulary |
| 2 | Is Allah the same God? Jesus? | "Do Muslims believe in Jesus?", "Do Muslims celebrate Christmas?" | **H**: r/islam wiki, AboutIslam; only 53% of Americans knew "Allah" (Pew 2009) | "Allah" is the Arabic word for God; Islam's claim of continuity with earlier prophets |
| 3 | Sects: Sunni, Shia, Ibadi, Sufi, Quranist | "What is the difference between Shia and Sunni and do I have to choose one?" | **H**: in every list | How a succession dispute grew into separate theology, law and hadith; Ibadis are almost never mentioned |
| 4 | Madhab, taqlid, fatwa: who is right? | "What is taqleed?", "Is there a clergy class in Islam?" | **H**: its own section of the r/islam FAQ | No central authority for Sunnis; fatwas are non-binding; disagreement is built in |
| 5 | What is sharia? | "What is Shariah?", "What about Muslims wanting Shari'ah law?" | **H**: r/islam, AboutIslam, ING | Sharia vs fiqh, sources of law, classical doctrine vs modern state law |
| 6 | Hadith and the Quran-only view | "Why do Muslims have to follow Muhammad? Isn't the Qur'an enough?" | **H**: r/islam; the whole r/Quraniyoon FAQ | What a hadith is, how it is graded, Sunni and Shia corpora |
| 7 | Compilation and preservation | "How do you know the Qur'an hasn't been changed?", "What was the fuss about the Sana'a manuscript?" | **H**: 3 of 13 Quran FAQ items in r/islam | Uthmanic codex, readings, manuscripts |
| 8 | Translations and Arabic | "What translation should I read?", "Do I have to know Arabic?" | **H**: both convert lists | A translation is an interpretation; tafsir |
| 9 | Science and contradictions | "What are these alleged 'scientific miracles'?", "I think I found a contradiction" | **H**: r/islam wiki; IslamReligion science pages about 600K views each | The i'jaz (inimitability) doctrine and its modern "scientific" form |
| 10 | Jihad and violence | "Why does the Qur'an order Muhammad to fight?", "Where did ISIS come from?" | **H**: about 8 of 31 r/islam FAQ items | Jihad in fiqh, the "sword verse", abrogation, modern movements |
| 11 | Aisha's age, Muhammad's marriages | "Why did Prophet Muhammad marry a nine-year-old?" | **H**: in every list; named in r/exmuslim | The reports, how fiqh treats marriage age, modern re-datings |
| 12 | Women: hijab, testimony, 4:34, inheritance, polygyny | "Is the opinion of a woman really worth half that of a man's?", "Are men allowed to hit their wives?" | **H** | How the schools differ; how 4:34 and 2:282 were read |
| 13 | Slavery, Banu Qurayza, apostasy | "Questions about slavery in Shari'ah", "Why do they always threaten apostates" | **M-H** | Classical fiqh on slavery and ridda; modern positions |
| 14 | Halal and haram in daily life | music, tattoos, images, seafood, interest, pork | **H**: dominates r/islam topics; "Why Pork is Forbidden" 670K views | The five rulings (obligatory to forbidden); which rulings are disputed |
| 15 | How to pray, wudu, ghusl, fasting | "How do I pray?", "What is the difference between wudu and ghusl?" | **H** | Step-by-step practice and school differences |
| 16 | Converting | "Can I say the shahada by myself?", "Do I have to change my name?" | **H**: top IslamReligion page, 10.5M views | What is required vs custom |
| 17 | The unseen: jinn, angels, afterlife, qadar | "Do Muslims believe in angels?", "Black magic, evil eye, jinn" | **H**: "The World of the Jinn" about 1M views | Eschatology, the unseen, predestination by school |
| 18 | Images of Muhammad, blasphemy | "Why are pictures of Prophet Muhammad forbidden?" | **M-H** | Images in fiqh and in history (Persian and Ottoman miniatures); veneration vs worship |
| 19 | Academic origins | "Is there pre-Islamic poetry in the Quran?", "Dhul Qarnayn and the Alexander legend" | **M** (*inferred*) | How historians study early Islam |
| 20 | Identity and politics | "Islam is not a race", "What is taqiyya?" | **M-H** | Demography; what taqiyya actually is |

### 18 common factual mistakes

Each one is a good candidate for a "You may have heard..." item (see part 3).

1. **"Allah is a different god."** "Allah" is Arabic for "God" and Arab Christians use it too. Whether the
   concepts are the same is a theological debate the app can report.
2. **"Muslims are mostly Arabs."** About 20% of Muslims live in the Middle East and North Africa and 62% in
   Asia-Pacific. Indonesia has the most Muslims (Pew 2017). Only 27% of Americans knew this (Pew 2010).
3. **"Muslims are a large share of Western populations."** Americans guessed about 17 times the real share
   (Ipsos 2016).
4. **"Sharia is one fixed code."** Sharia is the ideal law. Fiqh is human, school-by-school jurisprudence, and
   modern states codify selectively.
5. **"Hadith are like the Quran."** Hadith are graded reports. Sunni and Shia corpora differ, and Quranists
   reject hadith as a source of law.
6. **"Islam has a pope or binding clergy."** Sunni Islam has no central authority and a fatwa is an opinion.
   Twelvers follow a marja' (lesson `fiqh.madhabs.9`).
7. **"Jihad means holy war."** The word means striving. Fiqh regulates armed jihad, and ethical works use the word
   for inner struggle.
8. **"Muslims worship Muhammad."** He is venerated as the last prophet. The tradition rejects "Mohammedan".
9. **"Muslims don't believe in Jesus."** He is a major prophet, born of Mary, expected to return; his divinity is
   denied, and in the mainstream reading so is the crucifixion.
10. **"Sunni vs Shia is purely political."** It began over succession but produced separate theology, law and
    hadith. Ibadis are a third surviving branch.
11. **"Sufism is a sect."** It runs inside both Sunni and Shia Islam, organised in orders.
12. **"All Muslim women must wear niqab."** The schools differ on what must be covered.
13. **"Every halal/haram ruling is agreed."** Music, images, seafood and some contracts are disputed.
14. **"The Quran is in chronological order."** It is roughly ordered by length. Its chronology is reconstructed.
15. **"Taqiyya means Muslims must lie to non-Muslims."** It is mainly a Shia doctrine of concealing belief under
    threat.
16. **"You need Arabic to be Muslim."** Arabic is used in ritual prayer; convert guides say it is not required.
17. **"Islam is a race."** It is a religion practised across ethnic groups.
18. **"There are several competing Qurans."** The Uthmanic text is near-uniform. There are canonical readings and
    early manuscript variants.

Full source list with links: see the appendix at the end.

---

## 2. How the current lessons cover these questions

Of the 100 lessons, 48 are sourced or drafted and 52 are placeholders ("Not written yet").

| Cluster | Covered by | Status |
|---|---|---|
| 1 What is Islam | `foundations.core-beliefs.1-3`, `foundations.vocabulary.1`, `foundations.map.1-2` | **Covered** |
| 2 Allah, Jesus, earlier religions | `aqeedah.religions.1`, `quran.themes.1` | Placeholders; **no lesson on Jesus and the prophets** |
| 3 Sects | `foundations.map.1`, `choosing-tradition.1-3`, `sects.shia-branches.1`, `sects.early.1` | **Covered**; Ibadi (`choosing-tradition.4`) and Quranists are gaps |
| 4 Madhab, taqlid, fatwa | `schools-intro.1-3`, `fiqh.madhabs.5`, `fiqh.madhabs.9` | Mostly covered; **no lesson on what a fatwa is and who may give one** |
| 5 What is sharia | `usul-al-fiqh.sources.1-2` | Sources covered; **"sharia vs fiqh" and the five rulings missing** |
| 6 Hadith | `hadith-collections.basics.1`, `hadith-sciences.isnad.1` (+ placeholders) | Partly covered; grading and the Quran-only debate are gaps |
| 7 Compilation | `quranic-sciences.compilation.1`, `qiraat.1` | Traditional accounts covered; **manuscripts missing** |
| 8 Translations | `quran.translations.1`, `arabic.*` | Placeholders |
| 9 Science, contradictions | none | **Gap** |
| 10 Jihad | `fiqh.jihad.1`, `quranic-sciences.naskh.1` | Placeholders |
| 11 Aisha, marriages | `sira.medina.1`, `fiqh.family.1` | Placeholders; topic not named in either |
| 12 Women | `fiqh.family.1` | Placeholder; **dress, inheritance, testimony, 4:34 missing** |
| 13 Slavery, apostasy | `fiqh.apostasy.1` | Apostasy placeholder; **slavery missing** |
| 14 Halal/haram daily | `fiqh.food.1` | Placeholder; **five rulings and disputed matters missing** |
| 15 Practice | `fiqh.purity.1`, `fiqh.prayer.1`, `fiqh.fasting.1` | Rulings covered; **how to perform the prayer missing**, ghusl missing |
| 16 Converting | `foundations.core-beliefs.1` | Partly (shahada); "what is required" not stated |
| 17 Unseen, afterlife, qadar | `aqeedah.eschatology.1`, `aqeedah.qadar.1` | Placeholders; **angels and jinn missing** |
| 18 Images, blasphemy | `fiqh.apostasy.1` | Images missing |
| 19 Academic origins | `sira.sources.1` | Placeholder (see owner call 2 in part 3) |
| 20 Identity, taqiyya | `foundations.map.1` | Demography covered; taqiyya missing |

Two findings matter more than any single gap:

- **The path is missing the story.** Newcomers meet "What makes someone Shia" before any lesson on who Muhammad
  was or who succeeded him. The succession dispute is the reason the Sunni/Shia choice exists, so the story
  should come before the choice. The code PR moves the sira and early-history lessons there (part 4).
- **The rulings vocabulary is missing.** Almost every daily-life question (cluster 14) is "is X haram?". The app
  never teaches the five rulings: obligatory, recommended, permitted, disliked and forbidden. Without them, a
  learner cannot read a fiqh lesson's answers, such as "disliked for Malikis, forbidden for Hanafis".

---

## 3. Proposals

### 3a. New lessons

These are ranked by how often the question is asked and how many later lessons depend on them. Ids are
suggestions; the lesson-writing thread decides the final ids and order.

| Rank | Proposed id | Title | Builds on | Answers clusters |
|---|---|---|---|---|
| 1 | `usul-al-fiqh.rulings.1` | The five rulings: obligatory to forbidden | `usul-al-fiqh.sources.1` | 5, 14 |
| 2 | `foundations.authority.1` | Sharia, fiqh and fatwa: who decides? | `foundations.map.2` | 4, 5 |
| 3 | `fiqh.prayer.3` | How the prayer is performed, school by school | `fiqh.prayer.1` | 15 |
| 4 | `aqeedah.unseen.1` | Angels, jinn and the unseen | `foundations.core-beliefs.3` | 17 |
| 5 | `fiqh.dress.1` | Awra and hijab across the schools | `usul-al-fiqh.rulings.1` | 12 |
| 6 | `fiqh.disputed.1` | Music, images and other disputed matters | `usul-al-fiqh.rulings.1`, `hadith-sciences.grading.1` | 14, 18 |
| 7 | `quran.prophets.1` | Jesus and the earlier prophets in the Quran | `quran.themes.1` | 2 |
| 8 | `fiqh.inheritance.1` | Inheritance shares | `fiqh.family.1` | 12 |
| 9 | `fiqh.slavery.1` | Slavery in the fiqh books | `fiqh.family.1`, `fiqh.jihad.1` | 13 |
| 10 | `quranic-sciences.ijaz.1` | Inimitability: classical and modern claims | `quranic-sciences.compilation.1`, `tafsir.types.1` | 9 |
| 11 | `quranic-sciences.manuscripts.1` | The early manuscripts | `quranic-sciences.qiraat.1` | 7 |
| 12 | `foundations.calendar.1` | The Islamic year: Ramadan, the Eids, Ashura, Mawlid | `foundations.core-beliefs.2`, `foundations.choosing-tradition.3` | 1, 3 |
| 13 | `tafsir.comparing.3` | 4:34 in the commentaries | `tafsir.comparing.1`, `fiqh.family.1` | 12 |
| 14 | `hadith-sciences.quran-only.1` | The Quran-only position and its critics | `hadith-sciences.grading.1` | 6 |

Notes on some of them:

- **Inimitability (10)** fits the app's consistency flags. In al-Muwafaqat, al-Shatibi argued that the Quran must
  be read as its first Arab audience understood it, which rules out reading modern science into it. Modern
  "scientific miracle" authors appeal to the same doctrine of inimitability while doing exactly that. Quote both
  sides and flag the inconsistency only where the texts show it.
- **Disputed matters (6)** is the best place to show ikhtilaf (disagreement) at work. Each ruling rests on graded
  hadith, which is why it builds on grading.
- **The calendar (12)** answers two Pew items (Ramadan and Mecca). It also gives a concrete Sunni/Shia contrast in
  Ashura and Mawlid.

### 3b. What to fold into existing placeholders

| Placeholder | Add |
|---|---|
| `foundations.core-beliefs.1` (shahada) | What a person must do to count as Muslim, per school; that a name change and Arabic are not required |
| `sira.medina.1` | Banu Qurayza as the sira sources tell it; Aisha's marriage age as the reports give it |
| `fiqh.family.1` | Minimum marriage age in the fiqh books; polygyny conditions; women's testimony (2:282) as the schools apply it |
| `fiqh.jihad.1` | The "sword verse" (9:5) and whether it abrogates; who may declare jihad; rules of war (siyar) |
| `quranic-sciences.naskh.1` | Ibn Qutayba's *Ta'wil Mushkil al-Quran*: the tradition's own genre of "apparent contradictions" |
| `aqeedah.imamate.1` | Taqiyya: what Twelver sources say it is, and its limits |
| `foundations.map.1` | Where Muslims live (Asia-Pacific majority; Indonesia largest) |
| `foundations.map.2` | Sufism is a dimension inside both Sunni and Shia Islam, not a third branch |
| `sects.modern.1` | Modern jihadist movements as a 20th-century phenomenon, and how the schools describe them |
| `quran.translations.1` | Why translators disagree, with 4:34 and 2:282 as worked examples |

### 3c. "You may have heard..." items (owner call 1)

The 18 mistakes in part 1 could become a small block at the start of the lesson that corrects them. For example,
in `foundations.map.1`: *You may have heard that most Muslims are Arabs. In fact...*

Learning research on "refutation texts" finds that stating a misconception and then correcting it changes beliefs
more than presenting the facts alone. The same items can also feed the existing "Check yourself" questions as
true/false questions.

This needs a new block type in the schema, `misconception` with `claim`, `correction` and `sources`, so it is
proposed here, not built.

### 3d. Academic origins (owner call 2)

Cluster 19 is real but smaller. The project's stance is "within the Islamic tradition, not Western-critical as a
goal". There are two options:

- **(a) Leave it out.**
- **(b) Add it as a description.** The manuscripts lesson (3a, #11) would report what the manuscripts show, as
  data. One optional Library lesson, "How historians outside the tradition date the sources", would describe the
  methods without endorsing them.

Claude recommends (b), since the manuscripts are physical evidence the tradition's own scholars now discuss.

---

## 4. The prerequisite path

### Principles

1. **Every lesson names its direct prerequisites.** Only the lessons it directly relies on are listed, not
   everything before it. They are stored in `assets/content/prerequisites.json`, a separate file so the lesson
   writers never conflict with it.
2. **Prerequisites advise; they never lock.** Explore stays fully open (owner decision). A lesson shows "Builds
   on" with a tick for each prerequisite already done, and "Leads to" for the lessons it opens up.
3. **The path never contradicts the graph.** The content check (CI) fails if a prerequisite comes after the
   lesson that needs it on My path. It warns if a path lesson's prerequisite is missing from the path.
4. **Placeholders don't block.** "Next" on My path skips lessons that are not written yet.
5. **Spiral, not silo.** A concept is met three times at rising depth. For example:
   - "touching women" (4:43) is first a wudu ruling (`fiqh.purity.1`),
   - then a tafsir comparison (`tafsir.comparing.1`),
   - then a question of method (`usul-al-fiqh.methods.*`).

   The graph makes these links visible, which is what turns separate facts into connected knowledge: the
   "knowledge builds on knowledge" the owner asked for.

### The levels

The level is the longest chain of prerequisites under a lesson. Level 0 needs nothing. The current graph has 10
levels:

| Level | Lessons | Examples |
|---|---|---|
| 0 | 2 | The shahada; the Arabic alphabet |
| 1 | 5 | Pillars; articles of faith; Sunni, Shia and Ibadi; Mecca |
| 2 | 7 | Vocabulary; what makes someone Sunni / Shia; Medina |
| 3 | 6 | Sunni and Shia side by side; the disciplines; the first caliphs; surahs and verses |
| 4 | 10 | What is an aqeedah school; hadith, sunna and athar; the first fitna |
| 5 | 22 | The theology schools; isnad; compilation; sources of law |
| 6 | 13 | What is a madhab; attributes; grading; abrogation |
| 7 | 19 | The law schools; worship rulings; the createdness debate |
| 8 | 11 | Hajj; crime; comparing tafsirs; hadith criteria |
| 9 | 5 | Apostasy; travel prayer; modern movements |

Run `python3 tool/curriculum_order.py` to print the full table, the order and any problems.

### Changes to My path (in the code PR)

- **New stage "The story" between "Starting out" and "Sunni and Shia":** Mecca, Medina, the first caliphs and the
  first fitna. It is optional for learners who say they know the basics. These four lessons are placeholders
  today, so "Next" skips them until they are written.
- **Lessons added to the path because a path lesson builds on them:**
  - muhkam/mutashabih, before God's attributes
  - early sects, before faith and works
  - narrator criticism, before Sunni and Shia hadith criteria
- **Removed:** the old "History" stage at the end. Its lessons moved to "The story".

---

## Appendix: sources

### Forums and question lists

- r/islam wiki: <https://www.reddit.com/r/islam/wiki/index> (read through a mirror)
- r/islam FAQ: <https://www.reddit.com/r/islam/wiki/faq>
- r/islam "Collection of FAQs": <https://www.reddit.com/r/islam/comments/1j4wxw4/>
- r/Quraniyoon FAQ: <https://www.reddit.com/r/Quraniyoon/wiki/faq/>
- r/AcademicQuran moderator post on repeat questions: <https://www.reddit.com/r/AcademicQuran/comments/1ioqhl2/>
- r/exmuslim "Why we left Islam" megathread: <https://www.reddit.com/r/exmuslim/comments/m21trj/> (one comment
  chain read)
- AboutIslam, 50 common questions new Muslims ask:
  <https://aboutislam.net/reading-islam/understanding-islam/50-common-questions-new-muslims-ask/>
- NewMuslims.com, common questions by recent converts: <https://www.newmuslims.com/lessons/26/>
- ING Top 100 FAQ: <https://ing.org/top-100-frequently-asked-questions-about-muslims-and-their-faith/>
- IslamReligion.com most viewed: <https://www.islamreligion.com/content/most-viewed/total?page=1> (a da'wa site,
  so its counts reflect its own audience)
- al-islam.org questions on the Shia: <https://al-islam.org/ask/topics/4681>

### Surveys

- Pew 2019: <https://www.pewresearch.org/religion/2019/07/23/what-americans-know-about-religion/>
- Pew 2010: <https://www.pewresearch.org/religion/2010/09/28/u-s-religious-knowledge-survey-who-knows-what-about-religion/>
- Pew 2009: <https://www.pewresearch.org/short-reads/2009/09/28/know-muslim-name-for-god/>
- Pew 2007: <https://www.pewresearch.org/politics/2007/09/25/section-1-opinions-about-muslims-and-islam/>
- Pew 2017: <https://www.pewresearch.org/short-reads/2017/08/09/muslims-and-islam-key-findings-in-the-u-s-and-around-the-world/>
- Ipsos 2016, via NBC: <https://www.nbcnews.com/news/us-news/most-americans-overestimate-muslim-population-17x-poll-shows-n696071>

### Inferred, not seen

- Ratings that rest on Reddit front-page snapshots.
- Gaps judged from a topic's *absence* from beginner lists (Ibadis, Shia prayer differences).
- No Stack Exchange or Quora data was used.
