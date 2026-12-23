# How Islamic textbooks build a learning path, from primary school to university

Research for the owner's request of 23 December 2026: look at the actual Islamic textbooks used in primary and
secondary schools and at university, work out how their learning paths build up from level to level, and base a
proposal for the app on that.

This follows `docs/curricula-report.md` (courses and curricula). That report already lists the ways these courses
steer belief, and the app avoids them; this one adds what the **textbooks themselves** show about order, and turns
it into a proposed change to My path and a list of next lessons.

Two rules shaped the comparison. The owner agreed to both on 23 December:

- **For the first stages, books for converts and introductory university books count most.** Schoolbooks are
  written for children who are raised Muslim and already pray and fast. Converts' courses and university
  introductions are written for adults starting from zero, like the app's learners.
- **Books from several countries are compared,** so that no single state or school sets the path.

Facts marked *(not checked)* come from general knowledge and were not confirmed against a document in this research.

---

## Summary

1. **The Prophet's life comes early in every series.** Converts' courses teach it with the articles of faith in
   their first level, university introductions teach it right after the setting (Denny, Part Two), and schoolbooks
   start it in the primary years. On My path the four lessons of "The story" are all still placeholders, so a
   learner reaches the Sunni/Shia split without the history behind it. **Writing these four is the most useful
   next step.**
2. **University introductions start with Arabia before Islam.** The app has no lesson on it. Proposed new lesson:
   *Arabia before Islam*, first in "The story".
3. **Each article of faith gets its own plain lesson early, before any school debate.** Turkey teaches God (grade 5),
   prophets and books (6), angels and the afterlife (7), destiny (8). Indonesia and Pakistan do the same.
   The app's angels and afterlife lessons need only the six-articles overview, so they can move up into a new early
   stage, "Beliefs and ethics, a first look". The prophethood, destiny and faith lessons are about the theology
   schools' debates, so they stay later.
4. **Ethics runs through every school series, from grade 1.** Indonesia calls it the "crown" of all strands. The
   app has its one ethics lesson near the very end. It needs only the five pillars, so it can move into the early
   stage too.
5. **Lived practice has its own units:** festivals, the sacrifice, funerals and life events (Turkey grades 7 and 11;
   Denny ch. 12; the UK GCSE). The app has none yet. Proposed: the forum report's calendar lesson, and a new
   *Funerals* lesson placed where the fiqh manuals put it, straight after prayer.
6. **Quran content comes before Quranic sciences.** School series teach what the Quran says (themes, the prophets'
   stories) years before how it was compiled or abrogated. The app's `quran.themes.1` is a placeholder; the forum
   report's *Jesus and the earlier prophets in the Quran* is not yet written.
7. **University introductions end with the modern period, and upper-secondary books end with current issues**
   (Turkey grade 11 to 12: new religious movements, atheism, medical ethics). The app's "From empires to today"
   stage is all placeholders.

The path change for points 3 and 4 is **applied in the same pull request**. The owner handed over control for 48 hours on 23 December. `tool/check_content.py` reports 0 errors and 0 warnings. Learners keep their progress, because progress is stored per lesson, not per stage. To go back to the old order, revert the pull request; no lesson is deleted.

---

## 1. The books compared

### Books written for adults with no background (weighted most for the first stages)

| Book or course | Audience | Order of topics |
|---|---|---|
| **Denny, *An Introduction to Islam*** (Routledge, 4th ed.), a standard university textbook | First-year students, no background assumed | 1 The Near East before Islam, 2 pre-Islamic Arabia, 3 Muhammad and the first community, 4 the conquests and the struggle for one community, 5 basic beliefs and worship, 6 the Quran, 7 Sunna and hadith, 8 creeds and theologies, 9 law and the state, 10 to 11 Sufism and the orders, 12 life cycle and family, 13 community life, 14 to 16 the modern period. A pronunciation guide to Arabic terms comes first. |
| **Daniel Brown, *A New Introduction to Islam*** (Wiley-Blackwell, 3rd ed.) | Same | Four parts: the formation of the tradition, its expansion, its institutions, crisis and renewal (chapters not checked). |
| **University of Florida, *Introduction to Islam*** (syllabus, see the curricula report) | Same | History, sources (Quran, hadith, law), beliefs and practices with Shia Islam, then about half on the modern period. |
| **Darul Arqam Singapore** (the converts' association) | Adults before and after conversion | **Foundation:** beginners' course on Islam; *Let's pray*; Quran phonetics; purification and manners; *Journey of Faith* (the pillars of faith **and** the Prophet's life); reflections on Quran and hadith. **Intermediate:** prayer 2; Quran reading; *Journey of Faith 2* (the pillars of faith and the Prophet in Medina); manners 2. **Advanced:** tajwid. |
| **islamicfiqh.net, *New Muslims*** | Adult converts | 16 levels in the fiqh manuals' own order: pillars, what fiqh is, purification, prayer, fasting, zakat, pilgrimage, jihad, trade, marriage, inheritance, offences, hudud, oaths, food, courts. |
| **Basira Education, adult seminary** | Adults, confessional | Level 1 opens with "Why Islam is True" and "The Prophet's proofs". Included as an example of apologetics the app avoids, not as a model. |

### Schoolbooks (for the later stages, and for how a topic deepens)

| Country | Books | How the path builds up |
|---|---|---|
| **Turkey**, *Din Kültürü ve Ahlak Bilgisi* (compulsory state course, grades 4 to 12) | Ministry programme 2024 (grades 4 to 8), 2018 (grades 9 to 12) | Grade 4: daily life and religion, love of God, love of the prophets, values. **5:** belief in God, prayer, the Quran, the prophets' stories. **6:** prophets and books, Ramadan and fasting, Muhammad before prophethood. **7:** angels and the afterlife, hajj and sacrifice, *interpretations in Islamic thought*, Muhammad as prophet, living world religions. **8:** destiny, zakat, the Quran and humanity, Muslims in science. **9:** knowledge and belief, religion and Islam, worship, youth and values. **10:** God and humans, Muhammad, *doctrinal, political and legal interpretations* (Ash'ari, Maturidi, Imami, Zaydi, the four Sunni schools and Ja'fari). **11:** this world and the next, concepts in the Quran, belief issues (new movements, atheism), Judaism and Christianity. **12:** Islam and science, Islam in Anatolia, Sufi interpretations (including Alevi-Bektashi), current issues (medical ethics, economics), Indian and Chinese religions. |
| **Indonesia**, *Pendidikan Agama Islam dan Budi Pekerti* (national textbooks, Kurikulum Merdeka) | Grade 7 pupil's book | Ten chapters, alternating strands: Quran and Sunna as guidance; God's names; prayer and remembrance; obeying God's commands; **Damascus (Umayyads)**; the universe as a sign; self-examination; avoiding backbiting; **concessions in worship (*rukhsa*)**; **Andalusia**. Every chapter shows verses in Arabic with a word-by-word table and translation, and uses a fixed transliteration standard. |
| **Pakistan**, Single National Curriculum *Islamiyat* (2020) | Grades 1 to 5 described | Grades 1 to 2: Quran reading, short suras, one or two hadith; tawhid, creation, prophethood; the prophets from Adam to Muhammad. Grade 3: sira as its own module; rights of people; purity, wudu, the call to prayer. Grade 4: zakat and fasting. Grade 5: the hereafter, the hijra, 'Ali, the Sufis. |
| **Egypt**, *Islamic Religious Education* (state schools) | Grades 1 to 5 rewritten after 2019 | Topics are not ordered in a published list; the reform review cites the Charter of Medina in grade 5, the people of Medina in grade 4. A separate shared course, *Values and Respect for the Other*, is taken by Muslim and Christian pupils. |
| **Saudi Arabia** (state schools) | Separate books per discipline | From grade 4 pupils have four religion books: Tawhid, Hadith, Fiqh, Quran. Upper secondary: Fiqh and its principles, Tawhid, Tafsir, Hadith and Islamic culture. Revised heavily since 2016. |
| **Iran** (state schools) | *Heavenly Gifts* (grade 2), Religious Studies (6 to 8), *Religion and Life* (10 to 12) | Lower grades teach religious themes through stories and feeling, high school states the doctrines (the five roots of religion) explicitly *(order inside the books not checked)*. |
| **Israel**, Islam curriculum for Arab state schools (2018) | Grades 2 to 12 | Six strands (creed, Quran, Sunna, fiqh, sira, self-discipline), designed as a spiral: grade 2 starts with tawhid and the angels; later grades add the pillars, particular suras, hadith terminology, the Prophet's life. |

### Other sources used in part 5
- [AQA GCSE Religious Studies A specification (8062)](https://filestore.aqa.org.uk/resources/rs/specifications/AQA-8062-SP-2016.PDF)
- [Al-Azhar's approach to tajdid: fiqh textbooks (IIUM)](https://journals.iium.edu.my/at-tajdid/index.php/tajdid/article/view/1114)

### University (confessional)

Saudi universities require all students to take a series of *Islamic Culture* courses. King Saud University's
*Contemporary Issues* course, for example, teaches each issue in two parts: the texts and scholars' rulings first,
then a contemporary analysis that takes up more than half the course. The faculty programmes (Al-Azhar, Medina, the
hawza) are described in the curricula report.

---

## 2. How the paths build up

These patterns hold across countries and traditions that otherwise disagree.

### a. Overview first, then each part, then the debates

Every series names the whole first (the five pillars, the six articles of faith), then takes the parts one at a
time, and only later shows that schools disagree about them. Turkey is the clearest: one article of faith per
grade from 5 to 8, then the schools of theology and law in grade 10. The Israeli curriculum calls itself a spiral;
Indonesia's phases do the same.

**In the app:** the overview exists (`foundations.core-beliefs.2` and `.3`). The middle step, a plain lesson per
article, is missing or comes late: angels and the afterlife sit in "Belief in depth", after the schools and the
worship rulings. The school debates (prophets' protection from sin, destiny and free will, what counts as faith)
are correctly late.

### b. The Prophet's life sits next to the beliefs, not after them

Converts' courses teach the articles of faith and the Prophet's life together (*Journey of Faith*), Mecca first and
Medina in the next level. Turkey splits it the same way: Muhammad before prophethood (grade 6), as prophet (grade 7).
University books put the life right after the setting.

**In the app:** "The story" is in the right place (second stage), but empty.

### c. Setting before story

University introductions start with Arabia before Islam (Denny, chapters 1 to 2). Schoolbooks skip this, because
their readers already know the story. For adults with no background, it is the frame for everything that follows:
Mecca's shrine and trade, the tribes, the Jews and Christians of Arabia.

**In the app:** missing.

### d. Practice before law, and law in the manuals' order

Converts' courses start practice at once (*Let's pray*), and fiqh courses for converts follow the classical order of
the manuals. Schoolbooks spread one act of worship per grade (prayer in 5, fasting in 6, hajj in 7, zakat in 8) and
add the *concessions* (travel prayer, illness) next to them.

**In the app:** the worship stage already follows the manuals. Two gaps: funerals, which the manuals put straight
after prayer, and festivals and the sacrifice, which every school series has.

### e. Ethics in every year

Indonesia (*akhlak*), Malaysia (*adab*), Pakistan (manners), Turkey (values, moral behaviour) and converts' courses
(*Code of a Muslim*: purification and manners) all teach ethics from the first year.

**In the app:** one ethics lesson, at the end of the path.

### f. What the Quran says, before how it was transmitted

School series teach the content (short suras, the prophets' stories, the Quran's main themes) for years before
Quranic sciences appear, if they appear at all before university.

**In the app:** the Quran stage teaches structure and translations; themes and the prophets' stories are not
written yet. The Quranic sciences are correctly later.

### g. Other religions and other Muslims, described

Turkey teaches living world religions in grade 7, Judaism and Christianity in 11, Indian and Chinese religions in 12,
"according to their own texts". Egypt has a shared values course with Christians. The app already describes how the
schools classify other religions (`aqeedah.religions.1`, not yet written).

### h. Finishing with today

University books and upper-secondary books end with renewal, reform, new movements, unbelief and modern ethics.
The app's last stage covers the history, but nothing yet on the current debates (for example medical ethics or
finance in the schools' fatwas).

### How the books teach Arabic

| Approach | Where | For the app |
|---|---|---|
| A pronunciation guide before chapter 1 | Denny | The app has this in the alphabet lessons; keep them near the start (they are). |
| Arabic verse, word-by-word table, translation | Indonesia | The same idea as `arabic.reading.1` and the word pages. |
| Short texts heard (official audio), read aloud, explained, restated in the learner's own words; understanding rather than memorising | Turkey | A model for term checks: "say what this means" rather than recite. |
| A fixed national transliteration standard | Indonesia (1987 decree) | The app already uses one system (`tool/translit.py`); state it on the method lesson. |

### How the books assess

Indonesia's grade 7 book shows the full range in each chapter: knowledge questions (multiple choice and short
answer), recitation graded from "very fluent" to "not fluent", projects, and an **attitude self-assessment** about
the pupil's own spiritual behaviour. Turkey's programme says pupils must not be made to express religious feelings
or perform practices. The app keeps to knowledge questions only, as before; the attitude checklist is one more
example of grading belief, which the curricula report already rules out.

---

## 3. Where the textbooks indoctrinate

Additions to the list in `docs/curricula-report.md`, part 3:

| Move | Example | What the app does |
|---|---|---|
| Apologetics as the first lesson | Basira's Level 1 opens with "Why Islam is True" and "The Prophet's proofs". | The app never argues for or against truth. |
| Belief taught through feeling first | Iran's lower grades teach through stories and emotion before stating doctrine (Freedom House). | Stories are told as the sources tell them, attributed, without asking the learner to feel anything. |
| Afterlife as a threat to outsiders | Egypt grades 2 and 4: unbelievers doomed to hell, without context (IMPACT-se). | Each school's doctrine on salvation is described as that school's doctrine, in the afterlife and other-religions lessons. |
| "Science in the Quran" claims | Iran grade 7 Quran book: the Quran foretold the lack of oxygen at altitude. Turkey grade 12 unit "Islam and science" *(content not checked)*. | Already a consistency-flag topic in the forum report's inimitability lesson. |
| A state's own tradition as the frame | Turkey's "Islam in Anatolia" and its focus on Maturidi/Hanafi and Alevi-Bektashi traditions; Saudi Tawhid; Iran's Twelver usul. | Several countries are compared, and no school is the default. |
| Grading one's own piety | Indonesia's *Diriku* self-assessment of spiritual behaviour. | Knowledge checks only. |

---

## 4. Proposal

### 4.1 Change to My path (applied)

Applied in `roadmap.json` in this pull request. `tool/check_content.py` reports 0 errors and 0 warnings.

| Stage | Change |
|---|---|
| The story | Unchanged now. Put the new *Arabia before Islam* lesson first once it is written. |
| **New: Beliefs and ethics, a first look** (after "The story", before "Sunni and Shia"; optional, like the first two stages, for learners who say they know the basics) | `aqeedah.unseen.1` (angels and jinn, already written), `aqeedah.eschatology.1` (death, judgement, heaven and hell), `fiqh.akhlaq.1` (akhlaq and adab). Moved here from "Belief in depth" and "Ethics and the inner life". |
| Belief in depth | Loses those two lessons; keeps the school debates. |
| Ethics and the inner life | Keeps the Sufi orders and the Sufism debate. |

Why only these three: they need nothing beyond the overview lessons in "Starting out". The prophethood, destiny and
faith lessons build on what an aqeedah school is, so moving them earlier would break the prerequisite check, and
their content (the schools' debates) belongs later anyway.

### 4.2 Next lessons, in order

| # | Lesson | Status | Why now |
|---|---|---|---|
| 1 | `sira.mecca.1` Mecca | placeholder | All the books put the Prophet's life early; first lesson of "The story". |
| 2 | `sira.medina.1` Medina | placeholder | Same; converts' courses give Medina its own level. |
| 3 | `history.rashidun.1` The first caliphs | placeholder | Needed before the Sunni/Shia stage. |
| 4 | `history.fitna.1` The first civil war | placeholder | Same. |
| 5 | **new** `history.arabia.1` Arabia before Islam | new | University introductions start here; builds on `foundations.core-beliefs.1`, leads to `sira.mecca.1`. |
| 6 | `aqeedah.eschatology.1` Death, judgement, heaven and hell | placeholder | One plain lesson per article of faith, early (Turkey grade 7, Pakistan grade 5). |
| 7 | `fiqh.akhlaq.1` Akhlaq and adab | placeholder | Ethics from the first year in every school series. |
| 8 | `quran.themes.1` Key themes, then the forum report's `quran.prophets.1` | placeholder / proposed | Quran content before Quranic sciences. |
| 9 | **new** `fiqh.funerals.1` Dying, the funeral prayer and burial | new | Where the manuals put it, after prayer; Denny ch. 12 and Turkey grade 11 cover the life cycle. |
| 10 | the forum report's `foundations.calendar.1` The Islamic year | proposed | Festivals and the sacrifice are in every school series (Turkey grade 7). |

Ids are suggestions; the lesson-writing threads decide. This ranked list was sent to both of them.

### 4.3 Smaller suggestions

- **Turkey's "understand, then say it in your own words"** for short Arabic texts suggests a check type: given a short
  phrase in Arabic, choose the paraphrase that keeps its meaning.
- **Indonesia's word-by-word verse tables** match the planned word pages; the first verse table could go into
  `arabic.reading.1` when it is written.
- **A "current questions" lesson** at the end of "From empires to today", built like the King Saud course: the
  schools' rulings first, then how modern fatwa bodies apply them (for example organ transplants), all attributed.

---

## 5. What the textbooks leave out or soften, and where the path fills it in

The owner asked (23 December) that the app should not sugarcoat, and should slowly undo the sugarcoating learners may
already carry with them. One way to do this is to check the chain (*isnad*) of a famous story with the tradition's own
hadith critics. The textbooks above show where softening happens. Each gap is listed with the place it was seen and
the stage of My path that should fill it. "Seen in" names the textbook and gives its page where the review quotes
one. The textbooks were not opened page by page for this report; the reviews are IMPACT-se and the AQA specification.

### What the books changed or left out

| What was softened | Seen in | Fill it in at |
|---|---|---|
| The verse on men's authority over women and on striking a wife (4:34) | Saudi *Tafsir 2*: in the 2017 edition, removed in 2019 (IMPACT-se, *KSA's Winding Road*, 2016-19) | "Law beyond worship": `fiqh.family.1` and the forum report's `tafsir.comparing.3`, with the verse and each school's commentary in full |
| Jihad material cut down | Saudi *Hadith and Islamic Culture 3*, 2017 vs 2019 (same report); Egypt's reformed grade 5 *Islamic Religious Education* has no jihad or martyrdom examples (IMPACT-se, *Egypt's Quest*, 2023) | `fiqh.jihad.1`, with the manuals' own chapter on *siyar* |
| The hadith on the children of polytheists in the afterlife | Saudi grade 4 *Tawhid*: footnote removed between 2018 and 2019 (*KSA's Winding Road*) | "Beliefs and ethics, a first look": `aqeedah.eschatology.1`, with the schools' different views on the fate of children |
| Medina's Jewish tribes: the Qaynuqa' lesson was removed, and the Charter of Medina is taught as giving Jews "freedom of religion and equal rights" | Egypt grade 4 (Qaynuqa', removed) and grade 5 vol. 1, pp. 71-76 (Charter), in *Egypt's Quest* | "The story": `sira.medina.1`. Give the Charter, and the Qaynuqa', Nadir and Qurayza episodes, as Ibn Ishaq and al-Waqidi tell them (the forum report already asks for Qurayza) |
| A comparison of the 1973 war with the victory over the Banu Nadir, removed | Egypt grade 5 (*Egypt's Quest*) | Not a gap in the sources. Shows that textbooks retell sira for present-day politics; the method lesson can mention this |
| "Greater and lesser jihad" taught as two kinds of jihad | AQA GCSE specification 8062, Islam, practices: "Jihad (greater and lesser)" | The chain check (below). The report behind "greater jihad" is graded weak by hadith critics *(to be confirmed from al-Bayhaqi's* al-Zuhd *and the critics who graded it; not checked here)* |
| Unsupported "science in the Quran" claims | Iran grade 7 Quran textbook (Freedom House, 2008) | The forum report's inimitability lesson (`quranic-sciences.ijaz.1`), with al-Shatibi's consistency point |
| The four caliphs not all covered, while 'Ali gets his own unit | Pakistan SNC *Islamiyat*, grade 5 (PIDE working paper) | "The story": `history.rashidun.1` covers all four, and each tradition's view of them |
| The classical manuals swapped for simplified versions | Al-Azhar, 2013 (*Taysir al-Iqna'*, IIUM study) | Nothing to fill. This is why lessons quote the classical manuals themselves, not school abridgments |

### A chain check of a famous story (owned by the Quran, hadith and history thread)

The step-by-step way to undo a softened story, in the order the path already teaches the tools:

1. **"The story" stage:** tell each episode as the sira sources tell it, hard parts included, with who reports it.
   Where a popular version has no source, a "You may have heard..." box says so and names who said so.
2. **"How the sources are judged" stage**, after isnad and grading: one lesson takes a famous story and checks its
   chain with the critics' own books. Who transmits it, which critic graded it, and how, with sources quoted. Where
   critics disagree, all of them are shown.
3. **Later lessons:** each time a well-known report comes up, its grading is given next to it.

Candidates for the chain check, to be sourced by the lesson writer (from general knowledge, **not checked here**):
the "greater jihad" report; "seek knowledge even unto China"; "the disagreement of my community is a mercy"; and the
story of the woman who threw rubbish on the Prophet's path, which is often said to have no source at all. The
gradings must be cut from the critics' books (for example Ibn al-Jawzi's *al-Mawdu'at* or al-Sakhawi's
*al-Maqasid al-Hasana*), not from memory or modern websites.

This stays inside the app's stance. It uses the tradition's own tools and names who graded each report. It does not
use outside historians' dating, which the owner ruled out.

## Sources

### Adults with no background
- F. Denny, *An Introduction to Islam*, 4th ed.: [Routledge, contents](https://www.routledge.com/Introduction-to-Islam-4th-Edition/Denny/p/book/9780138144777)
- D. Brown, *A New Introduction to Islam*, 3rd ed.: [Perlego, parts](https://www.perlego.com/book/998964/a-new-introduction-to-islam-pdf)
- [Darul Arqam Singapore, modules](https://www.darul-arqam.org.sg/modules/)
- [islamicfiqh.net, New Muslims levels](https://www.islamicfiqh.net/en/newmuslims/levels)
- [Basira Education, seminary for adults](https://www.basiraeducation.org/curriculum-seminary-for-adults)

### Schools
- Turkey: [DKAB programme grades 4-8 (2024)](https://tymm.meb.gov.tr/upload/program/2024programdin45678Onayli.pdf);
  [DKAB programme grades 9-12 (2018)](https://mufredat.meb.gov.tr/Dosyalar/20221229134742302-DKAB_%289-12.%20S%C4%B1n%C4%B1f%29_DOP_%202018.pdf)
- Indonesia: [Pendidikan Agama Islam dan Budi Pekerti, grade 7 pupil's book](https://static.buku.kemdikbud.go.id/content/pdf/bukuteks/kurikulum21/Islam-BS-KLS-VII.pdf)
- Pakistan: [PIDE working paper on the SNC Islamiat curriculum](https://file.pide.org.pk/uploads/wp-0220-assessing-the-quality-of-the-single-national-curriculum-a-case-study-of-islamiat-curriculum.pdf)
- Egypt: [IMPACT-se, Egypt's Quest to Reform its Curriculum (2023)](https://www.inss.org.il/wp-content/uploads/2023/05/Egypts-Quest-to-Reform-its-Curriculum-IMPACT-se-Report-April-2023.pdf)
- Saudi Arabia: [IMPACT-se, KSA's winding road to new identity, 2016-19](https://www.impact-se.org/wp-content/uploads/KSAs-Winding-Road-to-New-Identity_2016-19-Curriculum_Final-.pdf)
- Iran: [Freedom House, Discrimination and Intolerance in Iran's Textbooks (2008)](https://www.refworld.org/reference/countryrep/freehou/2008/en/58927)
- Israel: [Ministry of Education, Islam curriculum (2018)](https://meyda.education.gov.il/files/Mazkirut_Pedagogit/AgafMoreshet/IslamCurrirulum_2018.pdf)

IMPACT-se is an Israeli advocacy organisation and Freedom House an American one; their quotes from the textbooks are
used here, not their framing.

### University (confessional)
- [King Saud University, Contemporary Issues (Islamic Culture requirement)](https://faculty.ksu.edu.sa/ar/malkhaderi/course/145500)

### The app
- `assets/content/roadmap.json`, `assets/content/prerequisites.json`, lesson statuses on `main` at commit `1728aa8`.
