#!/usr/bin/env python3
"""Merges the newest main into the current branch, and joins the shared lists by itself.

    python3 tool/sync_main.py            # fetch origin/main and merge it
    python3 tool/sync_main.py --ref X    # merge another branch or commit

Almost every pull request adds records at the end of books.json and terms.json, or lines
to prerequisites.json, CHANGELOG.md and docs/INITIATIVE-LOG.md. Git calls that a conflict
although nothing disagrees. Here the JSON lists are merged record by record (main's order,
then this branch's new ones), and the two logs keep the lines of both sides.
When both sides added the same new id, main's record is kept, as CONTRIBUTING.md asks, and named.
A record that both sides changed differently stays a normal conflict for you to solve.
"""
import argparse
import json
import subprocess
import sys

LISTS = {
    'assets/content/books.json': ('books', 1),
    'assets/content/terms.json': ('terms', 2),
}
PREREQUISITES = 'assets/content/prerequisites.json'
LOGS = ['CHANGELOG.md', 'docs/INITIATIVE-LOG.md']


class Clash(Exception):
    """Both sides changed the same record in different ways."""


def pick(base, ours, theirs, name):
    """Three-way choice for one value; None means it is not there."""
    if ours == theirs or theirs == base:
        return ours
    if ours == base:
        return theirs
    if base is None:
        print(f"Both sides added {name}: kept main's version. Check that it fits your lessons.")
        return theirs
    raise Clash(name)


def merge_records(base, ours, theirs):
    """Merges three {id: record} dicts: theirs' order first, then what only ours has."""
    merged = {}
    for key in [*theirs, *(k for k in ours if k not in theirs)]:
        value = pick(base.get(key), ours.get(key), theirs.get(key), key)
        if value is not None:
            merged[key] = value
    return merged


def by_id(records):
    out = {r['id']: r for r in records}
    if len(out) != len(records):
        raise Clash('an id that is there twice')
    return out


def merge_list(base, ours, theirs, key, indent):
    base, ours, theirs = (json.loads(t) for t in (base, ours, theirs))
    top = merge_records(*({k: v for k, v in d.items() if k != key} for d in (base, ours, theirs)))
    records = merge_records(*(by_id(d[key]) for d in (base, ours, theirs)))
    result = {k: list(records.values()) if k == key else top[k] for k in theirs if k == key or k in top}
    result.update({k: v for k, v in top.items() if k not in result})
    return json.dumps(result, ensure_ascii=False, indent=indent) + '\n'


def write_prerequisites(data):
    """One lesson per line, as the file is written by hand."""
    dump = lambda v: json.dumps(v, ensure_ascii=False)
    parts = []
    for key, value in data.items():
        if key != 'lessons':
            parts.append(f'  {dump(key)}: {dump(value)}')
            continue
        lines = ',\n'.join(f'    {dump(k)}: {dump(v)}' for k, v in value.items())
        parts.append(f'  "lessons": {{\n{lines}\n  }}')
    return '{\n' + ',\n'.join(parts) + '\n}\n'


def merge_prerequisites(base, ours, theirs):
    base, ours, theirs = (json.loads(t) for t in (base, ours, theirs))
    top = merge_records(*({k: v for k, v in d.items() if k != 'lessons'} for d in (base, ours, theirs)))
    lessons = merge_records(*(d['lessons'] for d in (base, ours, theirs)))
    # The file is in alphabetical order; keep it so when both sides had it so.
    if all(list(d['lessons']) == sorted(d['lessons']) for d in (ours, theirs)):
        lessons = dict(sorted(lessons.items()))
    return write_prerequisites({**top, 'lessons': lessons})


def merge_text(path, base, ours, theirs):
    if path in LISTS:
        return merge_list(base, ours, theirs, *LISTS[path])
    return merge_prerequisites(base, ours, theirs)


def git(*args, check=True):
    done = subprocess.run(['git', *args], capture_output=True, text=True, encoding='utf-8')
    if check and done.returncode:
        sys.exit(f'git {" ".join(args)} failed:\n{done.stdout}{done.stderr}')
    return done


def tidy():
    for path in [*LISTS, PREREQUISITES]:
        with open(path, encoding='utf-8') as f:
            text = f.read()
        neat = merge_text(path, text, text, text)
        if neat != text:
            with open(path, 'w', encoding='utf-8', newline='\n') as f:
                f.write(neat)
            print(f'Layout corrected: {path}')


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--ref', help='what to merge (default: the newest origin/main)')
    parser.add_argument('--tidy', action='store_true', help="only put the shared lists in their usual layout")
    options = parser.parse_args()
    if options.tidy:
        tidy()
        return
    ref = options.ref
    if git('status', '--porcelain', '--untracked-files=no').stdout.strip():
        sys.exit('There are uncommitted changes. Commit them first.')
    if not ref:
        git('fetch', 'origin', 'main:refs/remotes/origin/main')
        ref = 'origin/main'
    git('merge', '--no-commit', '--no-ff', ref, check=False)
    if git('rev-parse', '-q', '--verify', 'MERGE_HEAD', check=False).returncode:
        print(f'Nothing to merge: {ref} is already in this branch.')
        return

    conflicts = git('diff', '--name-only', '--diff-filter=U').stdout.split('\n')
    left = []
    for path in filter(None, conflicts):
        stages = [git('show', f':{n}:{path}', check=False) for n in (1, 2, 3)]
        if path not in [*LISTS, PREREQUISITES, *LOGS] or any(s.returncode for s in stages):
            left.append(path)
            continue
        if path in LOGS:
            git('checkout', '--conflict=merge', '--', path)
            with open(path, encoding='utf-8') as f:
                lines = f.read().split('\n')
            text = '\n'.join(l for l in lines if not l.startswith(('<<<<<<< ', '>>>>>>> ')) and l != '=======')
        else:
            try:
                text = merge_text(path, *(s.stdout for s in stages))
            except (Clash, ValueError, KeyError) as problem:
                left.append(f'{path} ({problem})')
                continue
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(text)
        git('add', path)
        print(f'Joined both sides: {path}')
    if left:
        print('Still to solve by hand, then "git commit":\n  ' + '\n  '.join(left))
        sys.exit(1)
    git('commit', '--no-edit')
    print(f'Merged {ref}. Now run the checks before pushing.')


if __name__ == '__main__':
    main()
