#!/usr/bin/env python3
"""Moves the notes of merged pull requests (notes/*.md) into CHANGELOG.md and docs/INITIATIVE-LOG.md.

  python3 tool/collect_notes.py

Run it on an up-to-date branch when no other pull request edits those two files, and before
a named release. The layout of a note is in notes/README.md. Needs only Python 3.
"""
import datetime
import glob
import os
import re
import sys

UNRELEASED = '## [Unreleased]\n'


def read_note(text):
    """The note's changes as {heading: lines}, and its part for the initiative log."""
    changes, _, initiative = ('\n' + text).partition('\n## Initiative\n')
    parts = re.split(r'^### (.+)\n', changes, flags=re.M)
    if parts[0].strip() or len(parts) < 3:
        raise ValueError('a note starts with a heading such as "### App"')
    groups = {}
    for heading, body in zip(parts[1::2], parts[2::2]):
        if not re.search(r'^- \S', body, re.M):
            raise ValueError(f'no line starting with "- " under "### {heading}"')
        groups[heading.strip()] = groups.get(heading.strip(), '') + body.strip('\n') + '\n'
    return groups, initiative.strip('\n')


def add_changes(changelog, groups):
    """[changelog] with each group's lines first under its heading in the unreleased part."""
    start = changelog.index(UNRELEASED) + len(UNRELEASED)
    end = changelog.find('\n## ', start)
    end = len(changelog) if end < 0 else end
    part = changelog[start:end]
    for heading, lines in groups.items():
        title = f'### {heading}\n'
        at = ('\n' + part).find('\n' + title)
        if at < 0:
            part = f'\n{title}{lines}' + part
        else:
            at += len(title)
            part = part[:at] + lines + part[at:]
    return changelog[:start] + part + changelog[end:]


def add_initiative(log, entry, day):
    title = f'## {day}\n'
    if title not in log:
        first = re.search(r'^## ', log, re.M)
        at = first.start() if first else len(log)
        log = log[:at] + title + '\n' + log[at:]
    return log.replace(title, f'{title}\n{entry}\n', 1)


def main():
    if len(sys.argv) > 1:
        # Even "--help" would otherwise collect and delete the notes.
        sys.exit(__doc__)
    os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    names = sorted(n for n in glob.glob('notes/*.md') if n != 'notes/README.md')
    files = {}
    for path in ('CHANGELOG.md', 'docs/INITIATIVE-LOG.md'):
        with open(path, encoding='utf-8') as f:
            files[path] = f.read()
    for name in names:
        with open(name, encoding='utf-8') as f:
            try:
                groups, initiative = read_note(f.read())
            except ValueError as problem:
                sys.exit(f'{name}: {problem}. Nothing was changed.')
        files['CHANGELOG.md'] = add_changes(files['CHANGELOG.md'], groups)
        if initiative:
            files['docs/INITIATIVE-LOG.md'] = add_initiative(
                files['docs/INITIATIVE-LOG.md'], initiative, datetime.date.today().isoformat())
    for path, text in files.items():
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(text)
    for name in names:
        os.remove(name)
    print(f'{len(names)} notes collected.')


if __name__ == '__main__':
    main()
