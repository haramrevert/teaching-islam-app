"""Writes assets/content/sections.json and any missing placeholder lessons.

Usage: python3 tool/generate_content.py
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from curriculum import FAMILIES, SECTIONS, SUBJECT_TERMS  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, "assets", "content")
LESSONS = os.path.join(CONTENT, "lessons")

FOUNDATION_STAGES = {"choosing-tradition": "choosing-tradition", "schools-intro": "schools-intro"}


def stage_for(section_id, module_index, module_id):
    if module_id in ("schools", "madhabs"):
        return "choosing-school"
    if section_id == "foundations":
        return FOUNDATION_STAGES.get(module_id, "foundations")
    return "sources" if module_index == 0 else "specialist"


def main():
    os.makedirs(LESSONS, exist_ok=True)
    sections = []
    created = 0
    for order, (sid, title, short, family, color, tint, desc, modules) in enumerate(SECTIONS, start=1):
        mods = []
        for mi, (mid, mtitle, lesson_titles) in enumerate(modules):
            ids = []
            for li, ltitle in enumerate(lesson_titles, start=1):
                lid = f"{sid}.{mid}.{li}"
                ids.append(lid)
                path = os.path.join(LESSONS, f"{lid}.json")
                if os.path.exists(path):
                    continue
                lesson = {
                    "kind": "lesson",
                    "id": lid,
                    "section": sid,
                    "module": mid,
                    "order": li,
                    "stage": stage_for(sid, mi, mid),
                    "title": ltitle,
                    "summary": f"Part of “{mtitle}” in {title}.",
                    "blocks": [{"type": "text", "markdown": "This lesson has not been written yet."}],
                    "review": {"status": "placeholder"},
                }
                with open(path, "w", encoding="utf-8") as f:
                    json.dump(lesson, f, ensure_ascii=False, indent=2)
                    f.write("\n")
                created += 1
            mods.append({"id": mid, "title": mtitle, "lessons": ids})
        arabic = dict(zip(("arabic", "transliteration"), SUBJECT_TERMS.get(sid, ())))
        sections.append({
            "id": sid, "order": order, "title": title, "short": short, **arabic, "family": family,
            "color": color, "tint": tint, "description": desc, "modules": mods,
        })
    with open(os.path.join(CONTENT, "sections.json"), "w", encoding="utf-8") as f:
        json.dump({"families": FAMILIES, "sections": sections}, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"{len(sections)} sections, {created} new placeholder lessons")


if __name__ == "__main__":
    main()
