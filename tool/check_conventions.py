"""Checks a branch or pull request against the conventions in CONTRIBUTING.md.

Usage (locally, before pushing):  python3 tool/check_conventions.py
                                  python3 tool/check_conventions.py --base origin/main
In CI (.github/workflows/conventions.yml) the pull request's title, body and branch
name arrive in the environment variables PR_TITLE, PR_BODY and PR_BRANCH; without
them only the changed files are checked.

Errors (the check fails):
  - branch names that are not lowercase words joined by - or / (claude/<topic>);
  - pull request titles with a "feat:"-style prefix, WIP/Draft markers, a trailing
    full stop, a lowercase first letter, or more than 100 characters;
  - pull request bodies without the template's three headings;
  - changes to the app, lessons or tests (lib/, assets/, test/, android/, pubspec.yaml)
    without a note in notes/ (a line in CHANGELOG.md, the older way, still counts);
  - committed build output, APKs, signing keys or local settings;
  - leftover merge-conflict markers, Windows (CRLF) line endings or a missing final
    newline in changed text files.
Warnings (printed only): titles over 72 characters, branches outside claude/,
a body without the project attribution line, files over 1 MB.

Needs only Python 3 and git; no packages.
"""
import argparse
import os
import re
import subprocess
import sys

APP_PATHS = ('lib/', 'assets/', 'test/', 'android/', 'pubspec.yaml')
TEMPLATE_HEADINGS = ('## What changes', '## How it was checked', '## Still open')
FORBIDDEN = [
    (re.compile(r'(^|/)build/'), 'build output'),
    (re.compile(r'\.(apk|aab|ipa)$'), 'an app package'),
    (re.compile(r'\.(jks|keystore|p12|pem)$'), 'a signing key'),
    (re.compile(r'(^|/)key\.properties$'), 'signing passwords'),
    (re.compile(r'(^|/)local\.properties$'), 'local machine settings'),
    (re.compile(r'(^|/)\.env(\..*)?$'), 'secrets'),
    (re.compile(r'(^|/)\.claude/settings\.local\.json$'), 'local Claude settings'),
    (re.compile(r'(^|/)\.dart_tool/'), 'Dart tool cache'),
]
TEXT_EXT = ('.dart', '.json', '.md', '.py', '.yaml', '.yml', '.txt', '.xml', '.gradle',
            '.kts', '.kt', '.html', '.css', '.js', '.arb')
CONVENTIONAL = re.compile(r'^(feat|fix|chore|docs|refactor|test|tests|ci|build|style|perf|revert)(\([^)]*\))?!?:', re.I)
CONFLICT = re.compile(rb'^(<<<<<<< |=======$|>>>>>>> )', re.M)

errors, warnings = [], []


def git(*args):
    return subprocess.run(['git', *args], check=True, capture_output=True).stdout.decode()


def changed_files(base):
    merge_base = git('merge-base', base, 'HEAD').strip()
    out = git('diff', '--name-status', '--no-renames', merge_base, 'HEAD')
    files = []
    for line in out.splitlines():
        status, path = line.split('\t', 1)
        files.append((status[0], path))
    return files


def check_branch(branch):
    if not branch:
        return
    if not re.fullmatch(r'[a-z0-9][a-z0-9._-]*(/[a-z0-9][a-z0-9._-]*)*', branch):
        errors.append(f'Branch "{branch}": use lowercase words joined by - and /, like claude/<topic>.')
    elif not branch.startswith('claude/'):
        warnings.append(f'Branch "{branch}" is outside claude/ (fine for the owner, unusual for Claude).')


def check_title(title):
    if title is None:
        return
    t = title.strip()
    if not t:
        errors.append('The pull request has no title.')
        return
    if CONVENTIONAL.match(t):
        errors.append(f'Title "{t}": drop the "feat:"-style prefix; write a plain sentence about what changes '
                      '(an area label such as "Library:" is fine).')
    if re.match(r'^\[?(wip|draft)\b', t, re.I):
        errors.append(f'Title "{t}": mark the pull request as a draft instead of writing WIP/Draft in the title.')
    if t.endswith('.'):
        errors.append(f'Title "{t}": no full stop at the end (it becomes the commit subject).')
    first = t.lstrip('"\'')[:1]
    if first.isalpha() and first.islower():
        errors.append(f'Title "{t}": start with a capital letter.')
    if len(t) > 100:
        errors.append(f'Title is {len(t)} characters; keep it under 100 (ideally 72).')
    elif len(t) > 72:
        warnings.append(f'Title is {len(t)} characters; 72 or fewer reads best in the history.')


def check_body(body):
    if body is None:
        return
    missing = [h for h in TEMPLATE_HEADINGS if not re.search('^' + re.escape(h) + r'\s*$', body, re.M)]
    if missing:
        errors.append('The description is missing the template heading(s) ' + ', '.join(f'"{h}"' for h in missing)
                      + ' (.github/pull_request_template.md).')
    if 'claude-projects-attribution' not in body:
        warnings.append('The description has no project attribution line at the top.')


def check_files(files):
    paths = [p for _, p in files]
    live = [p for s, p in files if s != 'D']
    noted = any(p.startswith('notes/') and p.endswith('.md') and p != 'notes/README.md' for p in live)
    if any(p.startswith(APP_PATHS) for p in paths) and 'CHANGELOG.md' not in paths and not noted:
        errors.append('App, lesson or test files changed without a note: '
                      'add notes/<topic>.md (see notes/README.md).')
    for p in live:
        for pattern, what in FORBIDDEN:
            if pattern.search(p):
                errors.append(f'{p}: looks like {what}; it must not be committed.')
        if not os.path.isfile(p):
            continue
        size = os.path.getsize(p)
        if size > 1_000_000:
            warnings.append(f'{p} is {size // 1000} KB; large files bloat the repository and the APK.')
        if not p.endswith(TEXT_EXT) and os.path.basename(p) not in ('.gitignore', '.gitattributes', '.metadata'):
            continue
        data = open(p, 'rb').read()
        if CONFLICT.search(data):
            errors.append(f'{p}: contains merge-conflict markers (<<<<<<<, =======, >>>>>>>).')
        if b'\r\n' in data:
            errors.append(f'{p}: Windows (CRLF) line endings; use LF.')
        if data and not data.endswith(b'\n'):
            errors.append(f'{p}: add a newline at the end of the file.')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--base', default='origin/main', help='branch or commit to compare with (default origin/main)')
    args = ap.parse_args()

    check_branch(os.environ.get('PR_BRANCH') or None)
    check_title(os.environ.get('PR_TITLE'))
    check_body(os.environ.get('PR_BODY'))
    check_files(changed_files(args.base))

    for w in warnings:
        print(f'::warning::{w}' if os.environ.get('GITHUB_ACTIONS') else f'warning: {w}')
    for e in errors:
        print(f'::error::{e}' if os.environ.get('GITHUB_ACTIONS') else f'ERROR: {e}')
    print(f'{len(errors)} error(s), {len(warnings)} warning(s).')
    sys.exit(1 if errors else 0)


if __name__ == '__main__':
    main()
