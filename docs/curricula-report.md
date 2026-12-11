# How established Islamic curricula are built, and what the app can borrow

Research for the owner's request of 11 December 2026: look at official Islamic courses and school curricula, see how
they are built, and work out what the app could improve, while keeping the app neutral and informative and leaving
out the indoctrination these curricula contain.

The app borrows **structure and teaching method only**. Every curriculum below is confessional except the academic
ones and part of the UK exam. They aim to produce believers, practitioners or scholars of one tradition. The app aims
to produce someone who can describe all of them accurately. Part 3 lists where the curricula indoctrinate, so the
app can avoid the same moves.

Facts marked *(not checked)* come from general knowledge of these institutions and were not confirmed against a
current document in this research. Everything else is checked against the sources listed at the end.

---

## Summary: what to change, in order

| # | Suggestion | Kind | Effort |
|---|---|---|---|
| 1 | Put the 40 lessons that are not on My path onto it: Arabic woven in from lesson 2, Quranic sciences with the other source-criticism lessons, and three new stages at the end ("Law beyond worship", "Ethics and the inner life", "From empires to today"). A full proposed order is in part 5 and passes the content check. | Path | Small (one JSON file) |
| 2 | Add a "How this app describes Islam" lesson near the start, as academic courses do in week 1: who is speaking, attribution ("Hanafis hold..."), insider terms, no position assumed true. | New lesson | Small |
| 3 | Add "How scholars are trained": madrasa, hawza, Azhar, ijaza, ijtihad, marja'. This research is its raw material. It also explains why certain books are used, which was in the owner's first brief. | New lesson | Small |
| 4 | Show **book ladders** in the Library: the order in which each tradition reads its books (for example Quduri, then Kanz, then Hidaya). Every traditional curriculum is built this way. | Feature + data | Medium |
| 5 | Pace new Arabic terms: at most about 6 new terms per lesson. `foundations.vocabulary.1` brings in 18 and `core-beliefs.3` 13. Put the rest into the daily review deck instead. | Path + review | Small |
| 6 | Add three question types inspired by curricula, all knowledge-only: "Who holds this?", "Explain it back" (choose the reasoning a school gives) and "Which kind of book is this?". | Checks | Medium |
| 7 | An optional **stage review** at the end of each stage, like the end-of-level exams of the madrasa boards and SeekersGuidance. It is drawn from the stage's existing checks and never locks anything. | Feature | Small |
| 8 | Make the spiral explicit: tag each lesson as *overview*, *core* or *specialist* depth, as al-Sadr's three graded *Halaqat* and Indonesia's phases A to F do. | Data | Small |
| 9 | Write down a "never" list for lesson writers, drawn from part 3: never grade belief or practice, never use a single school's word for others as the neutral word, describe a group from its own texts before its opponents'. | Convention | Small |
| 10 | Support the forum report's open owner call on academic dating, option (b): every academic introduction teaches it, and none of the confessional curricula do. | Owner call | — |

Suggestions 1, 2, 3, 5 and 8 touch only the path or new lessons and do not rewrite existing lessons.

---

## 1. What was looked at

### Traditional and seminary curricula

| Curriculum | Who it trains | How it is sequenced | Typical texts, in reading order |
|---|---|---|---|
| **Dars-i Nizami** (South Asia; Deobandi and Barelvi madrasas; Wifaq ul-Madaris exams in Pakistan) | Hanafi *'alim* | Tools first: Arabic morphology (*sarf*), grammar (*nahw*), logic (*mantiq*) and rhetoric fill the early years. Then Hanafi fiqh, usul, tafsir and hadith terminology. The final year, *Dawra-e-Hadith*, reads the six hadith books. About 8 years *(year count not checked)*. Created by Nizamuddin Sihalivi of Firangi Mahal around 1748 and deliberately mixed in Shafi'i, Maliki and some Shia authors. | **Fiqh:** Nur al-Idah, Quduri, Kanz al-Daqa'iq, Sharh al-Wiqaya, al-Hidaya. **Usul:** Usul al-Shashi, Nur al-Anwar, Husami, al-Tawdih wa-l-Talwih. **Hadith terminology:** Nukhbat al-Fikar. **Tafsir:** Jalalayn, then Baydawi. **Creed:** al-Tahawiyya, Sharh al-'Aqa'id al-Nasafiyya. **Logic:** Isaghuji, Mirqat, Sharh al-Tahdhib, Qutbi. |
| **Shia hawza** (Najaf, Qom) | Twelver *mujtahid* | Three levels. **Muqaddamat** (about 7 years, by one account): Arabic grammar, logic, rhetoric. **Sutuh** ("surfaces", about 8 years): fiqh and usul from set books. **Bahth al-kharij** ("outside the text"): open research lectures with no textbook, aiming at *ijtihad*. Students choose their own teachers; there is traditionally no fixed graduation date, and Qom has added registration and BA/MA/PhD tracks. Najaf limits philosophy for young students; Qom teaches more of it. | **Grammar:** Jami' al-Muqaddamat, Suyuti's commentary on the Alfiyya, Mughni al-Labib. **Rhetoric:** Mutawwal / Jawahir al-Balagha. **Usul:** Ma'alim al-Usul and al-Qawanin, now often replaced by al-Sadr's *Durus fi 'Ilm al-Usul* (*Halaqat*), then al-Ansari's Rasa'il and al-Khurasani's Kifayat al-Usul. **Fiqh:** al-Shahid al-Thani's Sharh al-Lum'a, then al-Ansari's al-Makasib. |
| **Al-Azhar** (pre-university institutes and faculties, Egypt) | Sunni scholars and teachers | Historically taught all four Sunni schools, each with its own chief and students, and both Ash'ari and Maturidi creed. The school network (about two million pupils) gives fiqh books per school by grade: Hanafi texts in grades 7, 9 and 10, Shafi'i in 7, 8 and 11, Maliki in 9 and 10. In 2013 the classical manuals were replaced by "simplified" versions (for example *Taysir al-Iqna'*, based on al-Shirbini's commentary on Abu Shuja'). | Abu Shuja''s *Matn al-Ghaya wa-l-Taqrib* and al-Shirbini's *al-Iqna'* (Shafi'i); a commentary of al-Nasafi in creed. |
| **Islamic University of Madinah** | Sunni scholars, mostly Salafi in creed | Arabic institute first for non-Arabs, then faculties of Shari'a, Da'wa and Usul al-Din, Hadith, Quran. Fiqh is taught comparatively with evidence (*fiqh muqaran*), ending in the view the teacher judges strongest *(not checked)*. Creed follows Ibn Taymiyya and Ibn 'Abd al-Wahhab *(texts not checked)*. | Kitab al-Tawhid, al-'Aqida al-Wasitiyya, al-Tahawiyya with Ibn Abi al-'Izz's commentary, Bulugh al-Maram, Zad al-Mustaqni' *(not checked)*. Also the "Madinah Arabic" book series. |

### Online academies (Western, English-language)

| Academy | Structure | Assessment |
|---|---|---|
| **SeekersGuidance** (traditional Sunni, Hanafi/Shafi'i, Ash'ari/Maturidi) | Modelled on mosque circles: beginner, intermediate and advanced. **Step 1:** eight courses of "personally essential" knowledge plus basic Arabic. **Step 2:** fifteen courses, *one per Islamic science*, each built on a translated traditional primer (*matn*), covering its terms, key questions, history and contemporary issues. **Steps 3 and 4:** the commentaries on those same primers, in Arabic. **Step 5:** specialisation. Arabic is not needed for Steps 1 and 2 and is required for 3 and 4. | Automated quizzes; comprehensive exams between steps; certificates. Step 1 completion also requires "a commitment to praying the five daily prayers on time". |
| **AlMaghrib** (Salafi-leaning) | Courses coded 101 to 403 in Theology, Fiqh, Usul, Quranic sciences, Hadith, History, Ethics, Da'wa, often taught as weekend seminars. A degree is a count of credits per subject. | Exams per seminar *(format not checked)*. |
| **Bayyinah** | Arabic first, taught through the Quran from the start: morphology, grammar and rhetoric in a ten-month full-time "Dream" programme, with memorisation and a tajwid certificate. | Grammatical analysis of Quranic verses; aims at ACTFL "superior". |

### School curricula

| Country | Structure | Assessment |
|---|---|---|
| **Indonesia** (*Pendidikan Agama Islam dan Budi Pekerti*, 2022) | Five strands for all 12 grades: Quran and Hadith, Creed (*akidah*), Ethics (*akhlak*), Law (*fikih*), History of Islamic civilisation. Phases A to F revisit the same strands at rising depth: creed starts at "the pillars of faith and God through His names" (grades 1 to 2) and ends at "analysing how faith, islam and ihsan relate" (grades 11 to 12). Grades 7 to 9 "get to know several fiqh schools". Ethics is called the "crown" that runs through every strand. | Inquiry, discussion and projects are recommended. Goals include "correct belief based on Ahl al-Sunna wa-l-Jama'a" and avoiding "radicalism or liberalism". |
| **Malaysia** (KSSR / KSSM *Pendidikan Islam*) | Seven strands: Quran, Hadith, Creed, Worship (*ibadah*), Sira, Manners (*adab*), Jawi script. | Six performance levels: 1 knowledge, 2 practical, 3 practice in daily life, 4 commitment, 5 inner conviction and consistency, 6 "behavioural change ... as a pious role model". |
| **Saudi Arabia** (state schools) | A separate *Tawhid* subject from grade 1, plus Hadith, Fiqh and Quran. Revised heavily since 2016. | Textbook tests. |
| **UAE** | Islamic Education revised from 2011 onwards around tolerance, national identity and projects. | Projects and community service. |
| **UK, GCSE Religious Studies (AQA)** | Not confessional. Islam's beliefs (the six articles of faith in Sunni Islam *and* the five roots of Shia Islam), authority (prophethood, books, the imamate) and practices (the Five Pillars *and* the Ten Obligatory Acts of Shia Islam, khums, Ashura). Sunni and Shia differences are compulsory. | Two objectives, weighted equally: **AO1** know and understand, **AO2** analyse and evaluate. Questions are worth 1, 2, 4, 5 and 12 marks; the 12-mark question asks for a reasoned evaluation of different views. |
| **Netherlands** (state-funded Islamic primary schools, about 50 under the ISBO umbrella) | Islamic religious education next to the national curriculum. Research describes the schools as "typically Dutch" and active in citizenship teaching. The *Al Amana* method (grades 3 to 8) was criticised in 2025 for passages about Jews and homosexuality in its part 2; ISBO says those passages are not used and the method is being rewritten. | — |

### Academic introductions (secular universities)

A typical "Introduction to Islam" (for example the University of Florida syllabus): history first (2 to 3 weeks),
then the sources (the Quran, hadith, law), beliefs and practices including Shia Islam, then about half the course on
the modern period: colonialism, reform, religious authority, Sufism, Salafism, media and politics. Readings are
academic introductions (Cook's *The Koran: A Very Short Introduction*, Brown's *Hadith*, Hallaq on law, Ernst,
Esposito). The stated method is "historical-critical", together with understanding traditions "in terms that make
sense to those who practice them". Assessment is quizzes, short essays, presentations and a midterm.

---

## 2. Patterns worth borrowing

These recur across traditions that otherwise disagree on almost everything. They are about how people learn, so
they carry over to a neutral app.

1. **Tools before content.** Dars-i Nizami and the hawza both spend years on grammar and logic before law. The app
   cannot do that, but it can teach a little Arabic *before* the lessons that need it, and teach how arguments in the
   tradition work (certain vs probable evidence, single vs mass-transmitted reports) before the rulings.
2. **One short primer per science, then depth.** SeekersGuidance Step 2 has one course per discipline covering "its
   terms, key questions, history and contemporary issues". The app's sections each lack a single overview lesson of
   that kind; some (`foundations.map.2`) cover several disciplines at once.
3. **The same subject at three depths.** Primer (*matn*), commentary (*sharh*), super-commentary (*hashiya*) in the
   madrasa. Al-Sadr wrote his usul textbook as three *Halaqat* of rising depth, because the older books "were
   scholarly works, not textbooks" and mixed advanced material into the basics. Indonesia's phases A to F do the
   same with one strand list. The app's forum report already asks for a spiral; the curricula show how to label it.
4. **Book ladders.** Every tradition reads its books in a fixed order: Quduri before Kanz before Hidaya; Sharh
   al-Lum'a before Makasib; Bayquniyya before Nukhba before Ibn al-Salah. This *is* the answer to the owner's first
   brief, "why certain books are used often", and the app does not show it yet.
5. **The classical order of law.** Fiqh manuals all run purity, prayer, alms, fasting, pilgrimage, then trade,
   marriage, crimes, war, judgeship. The app's "Worship in your school" stage follows the first half. The second
   half is not on the path at all.
6. **Ethics as its own strand.** Indonesia, Malaysia, AlMaghrib and the madrasas all treat *akhlaq*/*adab* as a
   subject. The app has `fiqh.akhlaq.1` but it is not on the path.
7. **Both main traditions, side by side.** The UK exam requires Sunni and Shia differences at every point (articles
   vs roots, pillars vs obligatory acts, zakat vs khums). The app already does this well, and better than any
   confessional curriculum.
8. **Explaining back to a peer.** In the hawza, students discuss a lesson with a partner afterwards and re-teach it
   *(practice common in hawza accounts; not confirmed in the sources above)*. Students choose their teachers and
   debate is encouraged. This suggests checks that ask *why* a school holds a view, not only *what*.
9. **End-of-level exams.** Wifaq ul-Madaris, Azhar and SeekersGuidance close each level with a comprehensive exam.
   For a voluntary app, an optional review at the end of a stage gives the same consolidation without a gate.
10. **Method stated first.** Academic courses open with how they study religion. No confessional curriculum does,
    because its method is assumed. The app's method is unusual, so it needs saying.
11. **Modern period.** Academic introductions give about half their time to the modern period. Confessional curricula
    mostly avoid it, or teach it through a state's agenda. The app has `history.modern.1` and `sects.modern.1`, but
    neither is on the path.

### How the curricula teach Arabic terms

| Approach | Who | Fit for the app |
|---|---|---|
| Arabic as a full tool subject for years | Dars-i Nizami, hawza, Medina | Too heavy for the app; the app is not training readers of Arabic. |
| Grammar taught through Quranic verses from day one | Bayyinah | Good: the app's `arabic.reading.1` (a verse word by word) is this idea. |
| A national script (Jawi) as a strand | Malaysia | Not relevant. |
| Transliterated key terms in a glossary; Arabic script optional | UK GCSE | Close to the app's terms list, but the app keeps the Arabic, as the owner decided. |
| English-only primers before Arabic; Arabic needed only at level 3 | SeekersGuidance | Good model: the app's path should not require Arabic, but should offer it early. |

---

## 3. Where curricula indoctrinate, and what the app does instead

These are the moves the app must not copy. Each comes from a curriculum document or a published review.

| Move | Example | What the app does |
|---|---|---|
| **Grading belief or behaviour** | Malaysia's performance levels 3 to 6 measure practice in daily life, commitment, inner conviction and becoming "a pious role model". SeekersGuidance Step 1 requires a commitment to pray. | Checks test knowledge only. No question asks what the learner believes or does, and no progress depends on it. |
| **One school's view presented as "Islam"** | Saudi *Tawhid* books (2016-17) call grave visiting and intercession *shirk* and Sufism "a perverse path"; Indonesia requires "correct belief" according to Ahl al-Sunna; Malaysia gives no school name at all, so its default reads as Islam itself. | Every claim is attributed to a school or scholar. Where schools disagree, all are shown (the owner's rulings-view choice only changes the order). |
| **Opponents' description of a group used as the description** | Al-Azhar's grade 11 sects book says the Isma'ilis aim "to destroy Islam in nine stages". | Describe a group from its own texts first, then what its opponents said, labelled as polemic. `sects.heresiography.1` should teach heresiography as a genre. |
| **Picking the winner** (*tarjih*) | Comparative fiqh that ends in "the strongest view is..." *(Medina; not checked)*. | Show each school's evidence and reasoning; never rank them. The consistency flag is the only judgement, and it is about internal consistency. |
| **Hard rulings taught to children as norms** | Azhar grade 9 Maliki text: whoever insults the Prophet is killed, even after repenting; grade 7 Hanafi text on beating a child over 10 who does not pray (both from the INSS/IMPACT-se review). | These rulings are described, attributed and quoted in full, in lessons for adults, without being softened or presented as the reader's duty. |
| **Hostility to other religions or groups** | Saudi grade 5: whoever doubts that Jews and Christians are unbelievers "is himself an unbeliever" (since revised); Dutch *Al Amana* part 2 on Jews and homosexuality. | `aqeedah.religions.1` describes how each school classifies other religions, quoting the texts, as a doctrine held by those schools. |
| **Leaving out internal disagreement** | Al-Sadr's *Halaqat* deliberately "avoid differing views" to keep the textbook simple. | The app simplifies by cutting detail, never by cutting the other side. |
| **Leaving out how outsiders date the sources** | No confessional curriculum mentions it. | Owner call 2 in the forum report: Claude recommends describing it, option (b). |
| **A state's political agenda** | UAE "tolerance and national identity in every lesson"; Indonesia's "neither radicalism nor liberalism"; Saudi revisions after 2016. | The app has no national or political aim. Where a modern state shaped a curriculum, a lesson may describe that as history. |
| **Devotional language in the narration** | Honorifics and blessings in the narrating voice; fear of hell as motivation. | The app's narration has none (checked: no honorific in any lesson's own text; they appear only inside quoted sources, where they belong). |
| **Memorisation without understanding** | Recitation drills and memorised matns tested by recall alone. | Memorising terms is fine and the review deck does it, but every term opens a word page with its meaning, root and how the schools read it. |

---

## 4. How the app compares today

Checked against `main` on 11 December 2026 (104 lessons: 49 sourced, 3 draft, 52 placeholders).

**Already in line with the best of the curricula:**

- Sunni and Shia side by side at every step, like the UK exam, and the four Sunni law schools plus Ja'fari, Zaydi
  and Isma'ili fiqh in the rulings, which no confessional curriculum does.
- Quoting each school from its own manual (Minhaj al-Talibin, Shara'i' al-Islam, al-Hidaya...), the same books the
  madrasas and hawza use.
- History before doctrine ("The story" stage), as in academic courses.
- A prerequisite graph and spaced review, which none of the curricula have in this explicit form.
- Choosing a law school after an overview of all of them, which is close to Al-Azhar's practice of studying one
  school's manual while knowing the others exist.

**Gaps:**

1. **40 of the 104 lessons are not on My path.** Among them: all five Arabic lessons; four of the five Quranic
   sciences lessons (asbab, naskh, qira'at); the whole second half of the law (trade, food, family, crime, jihad,
   non-Muslims, apostasy, governance); usul methods and maxims; ethics; the Sufi orders and the Sufism debate; the
   later empires and the modern period; `aqeedah.religions.1`; `sira.sources.1`. A learner who follows only
   My path never meets them.
2. **Arabic comes nowhere on the path,** while the lessons use Arabic terms from the first lesson. Every curriculum
   that uses Arabic terms teaches the script before or alongside them.
3. **New terms are front-loaded.** Along the current path, `foundations.core-beliefs.3` brings in 13 new terms and
   `foundations.vocabulary.1` 18, in the first five lessons. Later lessons average about two. Curricula, and
   learning research on cognitive load, introduce a few terms at a time and come back to them.
4. **No method lesson.** Nothing tells the learner, at the start, how the app speaks: who "holds" a view, why it
   never says which is right, what a consistency note is.
5. **No lesson on how scholars are trained or why some books dominate,** though the owner's first brief asked for
   exactly that and the Library has the book data.
6. **The law path stops after worship.** The classical manuals, and every madrasa ladder, go on to transactions,
   marriage, crimes and war. These are the topics outsiders ask about most (see the forum report).
7. **Checks ask mostly "which school says X".** Useful, but the curricula also test explaining reasons (AO2 in the
   UK; re-teaching in the hawza).
8. **No end-of-stage consolidation.**

---

## 5. Proposals in detail

### 5.1 A fuller My path (priority 1)

This order puts 103 of the 104 lessons on My path. It was tested by applying it to `roadmap.json` locally:
`tool/check_content.py` reports 0 errors and 0 warnings, so no lesson comes before one it builds on. It is not
applied in this pull request. The file is ready in the project folder (`curricula/roadmap.proposed.json`).

| Stage | Change |
|---|---|
| Starting out | Insert `arabic.alphabet.1` after the shahada lesson and `arabic.alphabet.2` after the vocabulary lesson, so the script arrives with the first terms. Add the new method lesson (5.2) as the second lesson. |
| The story | Unchanged. |
| Sunni and Shia | Unchanged (`foundations.choosing-tradition.4`, Ibadis and others, could follow as an optional step). |
| The sources | After the two Quran structure lessons add `arabic.roots.1`, `quran.themes.1`, `quran.translations.1`. Before the sources of law add `library.how-to.1` (how the app rates scholars and books) and `arabic.roots.2`. Add the new "How scholars are trained" lesson after them (5.2); it also explains how the books are built (primer, commentary, super-commentary). |
| Worship | Add `fiqh.prayer.2` (travel and shortened prayer) after how prayer is performed. |
| Belief in depth | Add `aqeedah.religions.1` and `sects.heresiography.1` at the end. |
| How the sources are judged | Becomes the full source-criticism stage: isnad, transmission, grading, narrator criticism, criteria, hadith genres (Sunni learners), sira sources, compilation, qira'at, occasions of revelation, abrogation, tafsir types 1 and 2, `arabic.reading.1` (a verse word by word), then the two tafsir comparisons. |
| **New: Law beyond worship** | In the manuals' own order: sources of law 2, trade, food, family, crime, jihad, non-Muslims, apostasy, governance; then usul methods 1 and 2 and the legal maxims. The madrasa order is cases first, theory after, so the methods come at the end. |
| **New: Ethics and the inner life** | `fiqh.akhlaq.1`, `tasawwuf.orders.1`, `tasawwuf.debate.1`. |
| **New: From empires to today** | `history.empires.1`, `history.empires.2`, `aqeedah.quran-created.1` (the createdness trial belongs to Abbasid history), `history.modern.1`, `sects.modern.1`. |

The Arabic steps should be **skippable without leaving a gap**. Today only whole stages can be optional. A small app
change would let a single step carry `"optional": true`, shown as "optional" on My path and skipped by "Continue
with" if the learner turns Arabic off.

### 5.2 Two new lessons (priority 1 to 2)

Ids are suggestions; the lesson-writing thread decides.

| Proposed id | Title | Builds on | Content |
|---|---|---|---|
| `foundations.method.1` | How this app describes Islam | `foundations.core-beliefs.1` | Attribution ("the Shafi'is hold", never "Islam says"); insider terms kept in Arabic; why no school is called right; what a consistency note is and isn't; the difference between a school's claim about its history and a historian's dating. Short; the academic week-1 lesson. |
| `foundations.authority.2` | How scholars are trained | `foundations.authority.1`, `library.how-to.1` | The madrasa (Dars-i Nizami), the hawza levels, Al-Azhar, Medina; the *ijaza*; *taqlid* vs *ijtihad*; why the marja' system needs the hawza. How the books are built (*matn*, *sharh*, *hashiya*, *mukhtasar*) and the book ladders as examples. Each described from its own documents. |

The forum report's `foundations.calendar.1` (Ramadan, the Eids, Ashura, Mawlid) matches the UK exam's festivals
topic and Indonesia's history strand. It belongs in "Starting out" once written.

### 5.3 Book ladders in the Library (priority 2)

A small data file, for example `assets/content/ladders.json`, listing for each tradition and discipline the books
in the order they are read, with the level (primer, intermediate, advanced) and the curriculum that uses it:

- Hanafi fiqh: Nur al-Idah, Quduri, Kanz al-Daqa'iq, Sharh al-Wiqaya, al-Hidaya (Dars-i Nizami)
- Shafi'i fiqh: Matn Abi Shuja', al-Iqna', Minhaj al-Talibin (Azhar; the Minhaj is already in the app)
- Twelver fiqh: Sharh al-Lum'a, al-Makasib (hawza)
- Hanafi usul: Usul al-Shashi, Nur al-Anwar, al-Tawdih (Dars-i Nizami)
- Twelver usul: al-Halaqat (three levels), al-Rasa'il, Kifayat al-Usul (hawza)
- Hadith terminology: Nukhbat al-Fikar, Muqaddimat Ibn al-Salah, Tadrib al-Rawi (the app has Tadrib)
- Tafsir: Jalalayn, Baydawi (Dars-i Nizami)
- Creed: al-Tahawiyya, Sharh al-'Aqa'id al-Nasafiyya (Hanafi-Maturidi); al-Wasitiyya, Kitab al-Tawhid (Salafi)

Maliki and Hanbali ladders (for example al-Akhdari, al-Risala, Mukhtasar Khalil; 'Umdat al-Fiqh, Zad al-Mustaqni')
are standard but were not checked here, so they need a source before going in. A book page would then show "Read
after X, before Y, in these curricula", and the Library could show each ladder as a row. `books.json` already has a
`level` field (standard, widely-used, specialist, rarely-used); ladders add the order.

### 5.4 New question types (priority 2)

All test knowledge of what the schools hold and why, never the learner's own view.

- **Who holds this?** A position, quoted or paraphrased; choose the school(s). Already the main type; keep it.
- **Explain it back** (from the hawza's re-teaching and the UK's AO2): "Why does the Hanafi manual allow this, though
  analogy points the other way?" Choose the reasoning the school itself gives. Built from `positions` blocks that
  carry evidence.
- **Which kind of book?** "A short text meant for memorising, with a longer commentary written on it" → *matn*.
  Teaches the Library.
- **Stage review:** an optional set of 8 to 10 questions drawn from the stage's existing checks, offered when the
  stage is done. A result is shown, nothing is locked.

### 5.5 Term pacing and depth tags (priority 3)

- Content check warning (not error) when a lesson introduces more than about 6 new terms along My path. Terms
  above the limit go into the review deck instead of the lesson, so `foundations.vocabulary.1` becomes partly a deck.
- A `depth` field per lesson (*overview*, *core*, *specialist*), separate from the existing `stage` field, shown as
  a small label. It makes the spiral visible: the same topic at overview depth in Foundations, core depth in the
  sources stage, specialist depth in the comparison lessons.

### 5.6 A "never" list for lesson writers (priority 2)

To add to `schema/README.md` or `CONTRIBUTING.md` under Lessons:

- Never grade or ask about the learner's belief or practice.
- Never use one school's word for another school as the neutral word (for example *shirk* for grave visiting);
  quote it as that school's word.
- Describe a group from its own texts before its opponents' texts.
- Never say which view is strongest; give each school's own reasons.
- Keep hard rulings whole and attributed; don't soften them and don't present them as the reader's duty.
- No honorifics, blessings or appeals to reward and punishment in the app's own voice; inside quotes they stay.

---

## Sources

### Traditional and seminary
- Dars-i Nizami: [Wikipedia](https://en.wikipedia.org/wiki/Darse_Nizami); book list by subject:
  [The Wise Word](https://thewiseword.co.uk/?p=4146); volumes by year on the
  [Internet Archive](https://archive.org/details/DarsENizamiDarjaSabeaaMaoqoofAlai7thYear01/BAHJAH_TUN_NAZAR_ARABIC_SHARH_SHARH_E_NUKHBAH/mode/1up).
- Hawza: [islamic-laws.com, Howza education system](https://www.islamic-laws.com/howzasystem.htm);
  R. Gleave, [British Academy Review 19](https://www.thebritishacademy.ac.uk/documents/629/BAR19-02-Gleave.pdf);
  al-Sadr's *Halaqat*: [WikiShia](https://en.wikishia.net/view/Durus_fi_ilm_al-usul);
  a Level 2 course on the first *Halqa*: [Al-Mahdi Institute](https://ami.eu-west.catalog.canvaslms.com/browse/hawza/level-two/courses/usl2hal).
- Al-Azhar: [Wikipedia](https://en.wikipedia.org/wiki/Azhari);
  [Al-Azhar's approach to tajdid: fiqh textbooks (IIUM)](https://journals.iium.edu.my/at-tajdid/index.php/tajdid/article/view/1114);
  O. Winter and Y. Negev, [Between Conservatism and Reforms (INSS / IMPACT-se, 2023)](https://www.inss.org.il/wp-content/uploads/2023/11/Between-Conservatism-and-Reforms-The-Dual-Nature-of-Al-Azhars-School-Curriculum-A-Report-by-Ofir-Winter-and-Yonatan-Negev.pdf).
  IMPACT-se is an Israeli advocacy organisation; its quotes from the textbooks are used here, not its framing.
- Islamic University of Madinah: [university site](https://iu.edu.sa/en-us); course-level texts were not found online.

### Online academies
- [SeekersGuidance Steps curriculum](https://seekersguidance.org/articles/teaching/seekershub-steps-curriculum)
- [AlMaghrib curriculum (PDF)](https://assets.almaghrib.org/docs/almaghrib-curriculum.pdf)
- [Bayyinah Dream programme (MuslimMatters, 2010)](https://muslimmatters.org/2010/04/14/bayyinah-institute-first-full-time-classical-arabic-on-campus-program-in-the-us/)

### Schools
- Indonesia: [Capaian Pembelajaran PAI dan Budi Pekerti, phases A-F (Kemendikbudristek, 2022)](https://kurikulum.kemdikbud.go.id/file/cp/dasmen/1.%20CP%20Pendidikan%20Agama%20Islam%20dan%20Budi%20Pekerti.pdf)
- Malaysia: [DSKP Pendidikan Islam Tahun 1 (KSSR)](https://asiemodel.net/wp-content/uploads/2022/08/DSKP-TAHUN-1_-PEND-ISLAM-13Jan2016.pdf);
  [Inter-religious elements in Pendidikan Islam KSSM (APJEE, 2024)](https://ejournal.usm.my/apjee/article/view/apjee_vol39-no-2-2024_8)
- Saudi Arabia: [Human Rights Watch, 2017](https://www.hrw.org/news/2017/09/13/saudi-arabia-religion-textbooks-promote-intolerance);
  [IMPACT-se, updated review 2023-24](https://impact-se.org/?p=3381)
- UAE: [The National, Islamic education and tolerance (2011)](https://www.thenationalnews.com/uae/education/islamic-education-to-include-greater-priority-for-tolerance-1.431491)
- UK: [AQA GCSE Religious Studies A specification (8062)](https://filestore.aqa.org.uk/resources/rs/specifications/AQA-8062-SP-2016.PDF)
- Netherlands: [Leiden University, Islamic primary schools (2021)](https://www.universiteitleiden.nl/en/news/2021/05/210526-islamic-primary-schools);
  [VU Amsterdam, citizenship education at Islamic primary schools](https://vu.nl/en/news/2026/citizenship-education-at-islamic-primary-schools-in-the-netherlands);
  [NOS Nieuwsuur, schools' responses on the Al Amana method (29 Sep 2025)](https://nos.nl/nieuwsuur/artikel/2584483-reacties-scholen-naar-aanleiding-van-onderzoek-botsende-boodschappen-in-religieus-onderwijs)

### Academic
- [University of Florida, Introduction to Islam syllabus](https://religion.ufl.edu/wp-content/uploads/sites/194/Intro-to-Islam-Syllabus-A.pdf)

### The app
- `assets/content/roadmap.json`, `assets/content/prerequisites.json`, `assets/content/lessons/`, `assets/content/checks/`,
  `docs/forum-questions-report.md`; numbers computed on `main` at commit `90658f0`.
