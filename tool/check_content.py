"""Checks the bundled lesson content before it ships.

Usage: python3 tool/check_content.py
Needs: pip install jsonschema

Errors (the build fails): files that do not match schema/content.schema.json, ids that
do not match sections.json, prerequisites that loop, name a missing lesson or come
after the lesson on My path (tool/curriculum_order.py), citations of unknown books, Shamela quotes without a page
link, Arabic script inside English text, impossible Quran references, people cards
without a source or with a name two people share, more than three people to know in a lesson.
Warnings (printed only): style points such as em dashes, markdown the app does not
render, words missing from terms.json, and "reviewed" lessons that still list open
issues.

Based on the audit script of 2026-12-11 (FIXES.md, item F9).
"""
import collections
import glob
import json
import os
import re
import sys

from jsonschema import Draft202012Validator

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import arabic_translit  # noqa: E402
import curriculum_order  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, "assets", "content")
ARABIC = re.compile(r"[؀-ۿݐ-ݿﭐ-﷿ﹰ-﻿]")
WHEN_KEYS = {"family", "tradition", "madhab", "aqeedah"}
# Verses per surah, for checking Quran references.
AYAT = [7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128, 111, 110, 98, 135,
        112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53,
        89, 59, 37, 35, 38, 29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12,
        12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19, 26,
        30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6]
# Markdown that the app's lesson text renderer does not understand.
UNSUPPORTED_MD = [
    (re.compile(r"\[[^\]]+\]\([^)]+\)"), "markdown link"),
    (re.compile(r"(?<![A-Za-z])_[^_\n]+_(?![A-Za-z])"), "underscore italics"),
    (re.compile(r"`"), "code"),
]

errors = collections.defaultdict(list)
warnings = collections.defaultdict(list)


def load(name):
    with open(os.path.join(CONTENT, name), encoding="utf-8") as f:
        return json.load(f)


books = {b["id"]: b for b in load("books.json")["books"]}
terms = {t["id"] for t in load("terms.json")["terms"]} if os.path.exists(os.path.join(CONTENT, "terms.json")) else None
sections = load("sections.json")
roadmap = load("roadmap.json")
with open(os.path.join(ROOT, "schema", "content.schema.json"), encoding="utf-8") as f:
    validator = Draft202012Validator(json.load(f))


# On a small phone with large text a longer word, such as the file name of a digital copy, breaks
# in the middle. Give the short number of the copy instead.
LONGEST_WORD = 26


def check_long_words(lid, where, text):
    for word in (text or "").split():
        if len(word) > LONGEST_WORD:
            errors[lid].append(f'{where}: "{word}" is too long for one line on a small phone; shorten it')


# Letters that only end a word, or a hamza before the article: a space is missing. Digital copies
# leave it out now and then, and a quote cut from them takes the fault along.
ARABIC_MARKS = re.compile("[\u064b-\u065f\u0670\u0640]")
JOINED_WORDS = re.compile("[ء-ي]*(?:ة(?=[ء-ي])|ى(?=[ا-هوي])|[ءأ](?=ال))[ء-ي]+")


def check_joined_words(lid, value, where=""):
    if isinstance(value, dict):
        for k, v in value.items():
            check_joined_words(lid, v, f"{where}.{k}" if where else k)
    elif isinstance(value, list):
        for i, v in enumerate(value):
            check_joined_words(lid, v, f"{where}[{i}]")
    elif isinstance(value, str):
        for m in JOINED_WORDS.finditer(ARABIC_MARKS.sub("", value)):
            errors[lid].append(f'{where}: a space is missing in "{m[0]}"')


def check_ayah(lid, where, surah, ayah):
    if not isinstance(surah, int) or not 1 <= surah <= 114:
        errors[lid].append(f"{where}: no surah {surah}")
        return
    for part in re.split(r"[,;]\s*", str(ayah)):
        nums = [int(x) for x in re.findall(r"\d+", part)]
        if not nums:
            errors[lid].append(f'{where}: cannot read ayah "{ayah}"')
        elif max(nums) > AYAT[surah - 1]:
            errors[lid].append(f"{where}: ayah {ayah} is past the end of surah {surah} ({AYAT[surah - 1]} verses)")


def check_citation(lid, c, where):
    kind = c.get("kind")
    check_long_words(lid, f"{where}: edition", c.get("edition"))
    if kind == "book":
        b = c.get("book")
        if b not in books:
            errors[lid].append(f'{where}: book "{b}" is not in books.json')
        else:
            book_url = books[b].get("url") or ""
            if c.get("quote") and "shamela.ws" in book_url and "shamela.ws" not in (c.get("url") or ""):
                errors[lid].append(f"{where}: quote from {b} (on Shamela) has no shamela.ws page link")
    elif kind == "hadith":
        if c.get("collection") not in books:
            errors[lid].append(f'{where}: hadith collection "{c.get("collection")}" is not in books.json')
    elif kind == "quran":
        check_ayah(lid, where, c.get("surah"), c.get("ayah", ""))
    if c.get("quote") and ARABIC.search(c["quote"]) and not c.get("quoteTranslation"):
        errors[lid].append(f"{where}: Arabic quote without an English translation")
    for key in ("quoteTranslation", "quoteTransliteration"):
        if c.get(key) and ARABIC.search(c[key]):
            errors[lid].append(f"{where}: Arabic script inside {key}")


def check_prose(lid, where, text):
    if not isinstance(text, str):
        return
    if ARABIC.search(text):
        errors[lid].append(f'{where}: Arabic script inside English text ("{text[:50]}")')
    if text.count("**") % 2:
        errors[lid].append(f"{where}: unbalanced ** bold markers")
    for rx, name in UNSUPPORTED_MD:
        if rx.search(text):
            warnings[lid].append(f"{where}: {name} is shown literally")
    if "—" in text:
        warnings[lid].append(f"{where}: em dash")


# The app shows these fields as they stand, so *italics* and **bold** would appear as asterisks.
# Lesson text ("markdown"), quoteTranslation and the text of a consistency note may use them.
MARKS = re.compile(r"\*\*(?=\S).+?\*\*|(?<![\w*])\*(?=\S).+?(?<=\S)\*(?![\w*])")
MARKED_UP = {"markdown", "quoteTranslation", "text"}


def check_marks(lid, value, where="", key=""):
    if isinstance(value, dict):
        for k, v in value.items():
            check_marks(lid, v, f"{where}.{k}" if where else k, k)
    elif isinstance(value, list):
        for i, v in enumerate(value):
            check_marks(lid, v, f"{where}[{i}]", key)
    elif isinstance(value, str) and key not in MARKED_UP and MARKS.search(value):
        errors[lid].append(f'{where}: the app would show the asterisks in "{MARKS.search(value)[0][:40]}"; take them out')


def load_verses():
    path = os.path.join(ROOT, "assets", "quran", "verses.tsv")
    with open(path, encoding="utf-8") as f:
        # The dataset writes the ending -an on its silent alif; the lessons write it before the
        # alif, as printed books do.
        return {f"{s}:{a}": re.sub("\u064e([اى])\u064b", "\u064b\\1", text) for s, a, text in (line.rstrip("\n").split("\t") for line in f)}


verses = load_verses()


def check_arabic_word(lid, where, w):
    """A word of the Arabic lessons: real Quran text where it says so, and a transliteration
    that says what the vowels say."""
    if not ARABIC.search(w["arabic"]):
        errors[lid].append(f"{where}: the arabic line has no Arabic script")
    for key in ("transliteration", "translation", "label", "note"):
        check_prose(lid, f"{where} {key}", w.get(key))
    if "ref" in w and f' {w["arabic"]} ' not in f' {verses.get(w["ref"], "")} ':
        errors[lid].append(f'{where}: "{w["arabic"]}" is not in Quran {w["ref"]}')
    words = w["arabic"].split()
    said = arabic_translit.plain(w["transliteration"])
    reads = []
    # The first word may start with up to three attached particles (and, for, the like of).
    for lead in range(4):
        try:
            reads.append(arabic_translit.sentence(words, [lead] + [0] * (len(words) - 1)))
        except (ValueError, KeyError, IndexError):
            break
    if reads and said not in {arabic_translit.plain(r) for r in reads}:
        warnings[lid].append(f'{where}: the vowels read "{reads[0]}", the transliteration "{w["transliteration"]}"')


def check_people(files):
    """people.json (cards, circles, links) and lesson_people.json."""
    cards, lessons = load("people.json"), load("lesson_people.json")
    key = "people.json"
    ids = [p["id"] for p in cards["people"]]
    in_circles = [i for c in cards["circles"] for i in c["people"]]
    for i, n in collections.Counter(ids).items():
        if n > 1:
            errors[key].append(f"{i} has {n} cards")
        if in_circles.count(i) != 1:
            errors[key].append(f"{i} is in {in_circles.count(i)} circles, not 1")
    for i in set(in_circles) - set(ids):
        errors[key].append(f"circle names {i}, who has no card")
    section_ids = {s["id"] for s in sections["sections"]}
    for c in cards["circles"]:
        if len(c["people"]) > 5:
            errors[key].append(f"circle {c['id']} has {len(c['people'])} people; five is the most")
        if c["section"] not in section_ids:
            errors[key].append(f"circle {c['id']}: no section {c['section']}")
        for field in ("title", "story"):
            check_prose(key, f"circle {c['id']} {field}", c[field])
    owner = {}
    for p in cards["people"]:
        for name in [p["name"], *p.get("also", [])]:
            if owner.setdefault(name, p["id"]) != p["id"]:
                errors[key].append(f'"{name}" is given to both {owner[name]} and {p["id"]}')
        if len(p["role"]) > 65 or len(p["why"]) > 190:
            errors[key].append(f"{p['id']}: the card is too long (role 65, why 190 characters at most)")
        if not ARABIC.search(p["arabic"]) or ARABIC.search(p["transliteration"]):
            errors[key].append(f"{p['id']}: the Arabic or the transliteration is in the wrong field")
        for field in ("role", "why", "nameMeaning", "notToConfuse"):
            check_prose(key, f"{p['id']} {field}", p.get(field))
    for link in cards["links"]:
        for end in ("from", "to"):
            if link[end] not in ids:
                errors[key].append(f"link {link['from']} to {link['to']}: {link[end]} has no card")
            check_prose(key, f"link {link['from']} to {link['to']}", link[f"{end}Text"])
    for item in cards["people"] + cards["links"]:
        where = item.get("id") or f"link {item['from']} to {item['to']}"
        if not item.get("sources"):
            errors[key].append(f"{where} has no source")
        for j, c in enumerate(item.get("sources") or []):
            check_citation(key, c, f"{where} source {j}")
            if not c.get("quote"):
                errors[key].append(f"{where} source {j} has no quote")
    for lid, people in lessons["lessons"].items():
        if lid not in files:
            errors["lesson_people.json"].append(f"names {lid}, which has no lesson file")
        if not 1 <= len(people) <= 3:
            errors["lesson_people.json"].append(f"{lid}: {len(people)} people to know; one to three is the limit")
        for i in people:
            if i not in ids:
                errors["lesson_people.json"].append(f"{lid}: {i} has no card in people.json")



def check_key_words(terms_of):
    """key_words.json: which words a lesson with more than six shows first."""
    key = "key_words.json"
    data = load(key)
    for lid in [*data["lessons"], *data["showAll"]]:
        if lid not in terms_of:
            errors[key].append(f"names {lid}, which has no lesson file")
    for lid, words in data["lessons"].items():
        if not 1 <= len(words) <= 6:
            errors[key].append(f"{lid}: {len(words)} key words; one to six is the limit")
        if len(set(words)) != len(words):
            errors[key].append(f"{lid}: a word is listed twice")
        for w in words:
            if w not in terms_of.get(lid, []):
                errors[key].append(f"{lid}: {w} is not one of the lesson's words")
    for lid, terms in sorted(terms_of.items()):
        if len(terms) > 6 and lid not in data["lessons"] and lid not in data["showAll"]:
            warnings[lid].append(
                f"{len(terms)} words but no line in key_words.json; the first six are shown first")


def main():
    # A file merged from two branches can hold the same id twice; the app keeps only one.
    for name, key in (("books.json", "books"), ("terms.json", "terms")):
        if os.path.exists(os.path.join(CONTENT, name)):
            ids = collections.Counter(x["id"] for x in load(name)[key])
            for i, n in sorted(ids.items()):
                if n > 1:
                    errors[name].append(f'id "{i}" appears {n} times')
    listed = {}
    for s in sections["sections"]:
        for m in s["modules"]:
            for i, lid in enumerate(m["lessons"], start=1):
                listed[lid] = (s["id"], m["id"], i)
    files = {os.path.basename(f)[:-5]: f for f in glob.glob(os.path.join(CONTENT, "lessons", "*.json"))}
    for bid, book in books.items():
        for key in ("title", "edition"):
            check_long_words("books.json", f"{bid}: {key}", book.get(key))

    for lid in listed.keys() - files.keys():
        errors["sections.json"].append(f"lists {lid}, which has no file")
    for lid in files.keys() - listed.keys():
        errors["sections.json"].append(f"{lid}.json is not listed")
    for sid, branches in load("trees.json")["trees"].items():
        known = {m["id"] for s in sections["sections"] if s["id"] == sid for m in s["modules"]}
        used = [m for b in branches for m in b["modules"]]
        if not known:
            errors["trees.json"].append(f"unknown section {sid}")
        for m in set(used) - known:
            errors["trees.json"].append(f"{sid}: no module {m} in sections.json")
        if len(used) != len(set(used)):
            errors["trees.json"].append(f"{sid}: a module is in two branches")
    path_ids = []
    for stage in roadmap["stages"]:
        for key in (stage.get("when") or {}):
            if key not in WHEN_KEYS:
                errors["roadmap.json"].append(f"stage {stage.get('id')}: unknown condition {key}")
        for step in stage["steps"]:
            if "lesson" in step:
                path_ids.append(step["lesson"])
                if step["lesson"] not in files:
                    errors["roadmap.json"].append(f"step {step['lesson']} has no lesson file")
            for key in (step.get("when") or {}):
                if key not in WHEN_KEYS:
                    errors["roadmap.json"].append(f"step {step}: unknown condition {key}")
    for lid, n in collections.Counter(path_ids).items():
        if n > 1:
            errors["roadmap.json"].append(f"{lid} appears {n} times on the path")
    graph_errors, graph_warnings = curriculum_order.check(
        curriculum_order.load_graph(), set(files), path_ids)
    if graph_errors:
        errors["prerequisites.json"].extend(graph_errors)
    if graph_warnings:
        warnings["prerequisites.json"].extend(graph_warnings)

    check_people(files)

    # Every glossary term needs a root decision: a root in term_roots.json (built by
    # tool/build_quran.py), or a reason in no_root of tool/quran_roots_reviewed.json.
    with open(os.path.join(ROOT, "assets", "quran", "term_roots.json"), encoding="utf-8") as f:
        with_root = set(json.load(f)["roots"])
    with open(os.path.join(ROOT, "tool", "quran_roots_reviewed.json"), encoding="utf-8") as f:
        no_root = set(json.load(f)["no_root"])
    for term in load("terms.json")["terms"]:
        if term["id"] not in with_root | no_root:
            warnings["terms.json"].append(
                f'{term["id"]}: no root decision (add its root to TERM_ROOTS in tool/build_quran.py '
                "after checking it, or a reason to no_root in tool/quran_roots_reviewed.json)")

    counts = collections.Counter()
    terms_of = {}
    for lid, path in sorted(files.items()):
        try:
            with open(path, encoding="utf-8") as f:
                d = json.load(f)
        except ValueError as e:
            errors[lid].append(f"not valid JSON: {e}")
            continue
        for e in validator.iter_errors(d):
            errors[lid].append(f"schema: {e.message[:160]} at {list(e.absolute_path)}")
        terms_of[lid] = d.get("terms") or []
        if d.get("id") != lid:
            errors[lid].append(f"id field is {d.get('id')}")
        if lid in listed:
            s, m, order = listed[lid]
            if (d.get("section"), d.get("module"), d.get("order")) != (s, m, order):
                errors[lid].append(f"section/module/order {d.get('section')}/{d.get('module')}/{d.get('order')}"
                                   f" differ from sections.json {s}/{m}/{order}")
        status = (d.get("review") or {}).get("status")
        counts[status] += 1
        if terms is not None:
            for t in d.get("terms") or []:
                if t not in terms:
                    warnings[lid].append(f'word "{t}" is not in terms.json (its chip shows a plain name)')
        if d.get("prerequisites"):
            warnings[lid].append("lists prerequisites in the lesson file; the app reads them from prerequisites.json")
        if status == "placeholder":
            continue
        # A check asks 8 questions, and a second try should have others to ask.
        check_marks(lid, d)
        check_joined_words(lid, d)
        try:
            quiz = load(f"checks/{lid}.json")
            check_marks(lid, quiz, "checks")
            check_joined_words(lid, quiz, "checks")
            questions = len(quiz["questions"])
        except FileNotFoundError:
            questions = 0
        if questions < 8:
            warnings[lid].append(f"has {questions} questions in checks/; write about 10")
        if status == "reviewed" and (d["review"].get("openIssues") or []):
            warnings[lid].append(f"marked {status} with {len(d['review']['openIssues'])} open issue(s)")
        check_prose(lid, "title", d.get("title"))
        check_prose(lid, "summary", d.get("summary"))
        for i, b in enumerate(d.get("blocks") or []):
            w = f"block {i} ({b.get('type')})"
            t = b.get("type")
            if t in ("text", "note"):
                check_prose(lid, w, b.get("markdown"))
            for j, c in enumerate(b.get("sources") or []):
                check_citation(lid, c, f"{w} source {j}")
            if t == "arabic":
                p = b["phrase"]
                if not ARABIC.search(p["arabic"]):
                    errors[lid].append(f"{w}: the arabic line has no Arabic script")
                if ARABIC.search(p["transliteration"]) or ARABIC.search(p["translation"]):
                    errors[lid].append(f"{w}: Arabic script in the transliteration or translation line")
            elif t == "quran":
                check_ayah(lid, w, b.get("surah"), b.get("ayah"))
                check_prose(lid, w + " comment", b.get("comment"))
            elif t == "hadith":
                check_citation(lid, b["source"], w + " source")
            elif t == "positions":
                check_prose(lid, w + " question", b.get("question"))
                for j, p in enumerate(b["positions"]):
                    check_prose(lid, f"{w} position {j}", p.get("position"))
                    check_prose(lid, f"{w} position {j} reasoning", p.get("reasoning"))
                    for k, c in enumerate(p.get("evidence") or []):
                        check_citation(lid, c, f"{w} position {j} evidence {k}")
            elif t == "consistencyNote":
                for key in ("standard", "appliedTo", "notAppliedTo", "statedException"):
                    if key in b:
                        check_prose(lid, f"{w} {key}", b[key].get("text"))
                        if not b[key].get("sources"):
                            errors[lid].append(f"{w}: {key} has no sources")
                        for j, c in enumerate(b[key].get("sources") or []):
                            check_citation(lid, c, f"{w} {key} source {j}")
            elif t == "letters":
                for j, letter in enumerate(b["letters"]):
                    for key in ("name", "transliteration", "sound"):
                        check_prose(lid, f"{w} letter {j} {key}", letter[key])
            elif t in ("words", "table"):
                check_prose(lid, w + " title", b.get("title"))
                cells = b["words"] if t == "words" else [c for r in b["rows"] for c in r["cells"]]
                for j, word in enumerate(cells):
                    check_arabic_word(lid, f"{w} word {j}", word)
            elif t == "reading":
                check_citation(lid, b["source"], w + " source")
                for key in ("title", "transliteration", "translation"):
                    check_prose(lid, f"{w} {key}", b.get(key))
                for j, word in enumerate(b["words"]):
                    check_arabic_word(lid, f"{w} word {j}", word)
            elif t == "libraryLink":
                kind, _, ref = b["ref"].partition(":")
                if kind == "book" and ref not in books:
                    errors[lid].append(f"{w}: library link to unknown book {ref}")

    check_key_words(terms_of)
    print(f"{len(files)} lessons: " + ", ".join(f"{n} {s}" for s, n in sorted(counts.items(), key=str)))
    for title, found in (("Warnings", warnings), ("Errors", errors)):
        n = sum(len(v) for v in found.values())
        print(f"\n{title}: {n}")
        for key in sorted(found):
            for msg in found[key]:
                print(f"  {key}: {msg}")
    return 1 if any(errors.values()) else 0


if __name__ == "__main__":
    sys.exit(main())
