"""The prerequisite graph: which lessons each lesson builds on.

Usage: python3 tool/curriculum_order.py

Prints every lesson's level (the longest chain of prerequisites under it; level 0
needs nothing), then any problems. tool/check_content.py runs the same checks in CI.

The graph lives in assets/content/prerequisites.json, one line per lesson, listing only
its direct prerequisites. Prerequisites advise; the app never locks a lesson.
"""
import collections
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, "assets", "content")


def load_graph():
    with open(os.path.join(CONTENT, "prerequisites.json"), encoding="utf-8") as f:
        return json.load(f)["lessons"]


def find_cycle(graph):
    """Returns one loop as a list of ids, or None."""
    state = {}

    def visit(node, stack):
        state[node] = 1
        stack.append(node)
        for p in graph.get(node, []):
            if state.get(p) == 1:
                return stack[stack.index(p):] + [p]
            if p not in state:
                found = visit(p, stack)
                if found:
                    return found
        stack.pop()
        state[node] = 2
        return None

    for node in sorted(graph):
        if node not in state:
            found = visit(node, [])
            if found:
                return found
    return None


def levels(graph):
    memo = {}

    def level(node):
        if node not in memo:
            memo[node] = 1 + max((level(p) for p in graph.get(node, []) if p in graph), default=-1)
        return memo[node]

    return {n: level(n) for n in graph}


def check(graph, lesson_ids, path_ids):
    """Returns (errors, warnings) as lists of strings."""
    errors, warnings = [], []
    for lid, prereqs in sorted(graph.items()):
        if lid not in lesson_ids:
            errors.append(f"{lid} has no lesson file")
        for p in prereqs:
            if p not in lesson_ids:
                errors.append(f"{lid} builds on {p}, which has no lesson file")
            if p == lid:
                errors.append(f"{lid} lists itself")
        if len(set(prereqs)) != len(prereqs):
            errors.append(f"{lid} lists a prerequisite twice")
    for lid in sorted(set(lesson_ids) - graph.keys()):
        warnings.append(f"{lid} is not in prerequisites.json yet")
    cycle = find_cycle(graph)
    if cycle:
        errors.append("loop: " + " -> ".join(cycle))
        return errors, warnings
    pos = {lid: i for i, lid in enumerate(path_ids)}
    for lid in path_ids:
        for p in graph.get(lid, []):
            if p in pos and pos[p] > pos[lid]:
                errors.append(f"My path puts {lid} before {p}, which it builds on")
            elif p not in pos:
                warnings.append(f"{lid} is on My path but {p}, which it builds on, is not")
    return errors, warnings


def main():
    graph = load_graph()
    with open(os.path.join(CONTENT, "roadmap.json"), encoding="utf-8") as f:
        roadmap = json.load(f)
    path_ids = [s["lesson"] for st in roadmap["stages"] for s in st["steps"] if "lesson" in s]
    lesson_ids = {f[:-5] for f in os.listdir(os.path.join(CONTENT, "lessons")) if f.endswith(".json")}
    errors, warnings = check(graph, lesson_ids, path_ids)
    if not any(e.startswith("loop") for e in errors):
        by_level = collections.defaultdict(list)
        for lid, n in levels(graph).items():
            by_level[n].append(lid)
        for n in sorted(by_level):
            print(f"Level {n} ({len(by_level[n])}): " + ", ".join(sorted(by_level[n])))
    for title, found in (("Warnings", warnings), ("Errors", errors)):
        print(f"\n{title}: {len(found)}")
        for msg in found:
            print("  " + msg)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
