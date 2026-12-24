#!/usr/bin/env python3
"""Tests for collect_notes.py, and for the notes waiting now: python3 tool/test_collect_notes.py"""
import glob
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

import collect_notes as c

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOG = '# Changelog\n\n## [Unreleased]\n\n### App\n- old\n\n## [0.1.0]\n\n### Lessons\n- first\n'


class CollectNotes(unittest.TestCase):
    def test_every_waiting_note_can_be_collected(self):
        for name in glob.glob(os.path.join(ROOT, 'notes', '*.md')):
            if os.path.basename(name) == 'README.md':
                continue
            with self.subTest(name), open(name, encoding='utf-8') as f:
                c.read_note(f.read())

    def test_a_note_is_split_into_changes_and_initiative(self):
        groups, initiative = c.read_note('### App\n- a\n  more\n\n### Lessons\n- b\n\n## Initiative\n### Why\n- c\n')
        self.assertEqual(groups, {'App': '- a\n  more\n', 'Lessons': '- b\n'})
        self.assertEqual(initiative, '### Why\n- c')

    def test_a_note_without_a_heading_or_a_line_is_refused(self):
        for text in ['- a\n', '', '### App\n', '### App\ntext\n']:
            with self.assertRaises(ValueError):
                c.read_note(text)

    def test_lines_go_under_their_heading_in_the_unreleased_part_only(self):
        got = c.add_changes(LOG, {'App': '- new\n', 'Lessons': '- fresh\n'})
        self.assertEqual(
            got,
            '# Changelog\n\n## [Unreleased]\n\n### Lessons\n- fresh\n\n### App\n- new\n- old\n\n'
            '## [0.1.0]\n\n### Lessons\n- first\n')

    def test_the_initiative_log_gets_a_new_day_or_adds_to_it(self):
        log = '# Log\nText.\n\n## 2026-12-23\n\n### Old\n- x\n'
        once = c.add_initiative(log, '### A\n- a', '2026-12-24')
        twice = c.add_initiative(once, '### B\n- b', '2026-12-24')
        self.assertEqual(twice.count('## 2026-12-24'), 1)
        self.assertLess(twice.index('### B'), twice.index('### A'))
        self.assertLess(twice.index('### A'), twice.index('## 2026-12-23'))

    def test_an_option_changes_nothing(self):
        script = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'collect_notes.py')
        with tempfile.TemporaryDirectory() as root:
            for folder in ('tool', 'notes', 'docs'):
                os.mkdir(os.path.join(root, folder))
            shutil.copy(script, os.path.join(root, 'tool'))
            note = os.path.join(root, 'notes', 'a.md')
            for path in (note, os.path.join(root, 'CHANGELOG.md'), os.path.join(root, 'docs', 'INITIATIVE-LOG.md')):
                with open(path, 'w', encoding='utf-8') as f:
                    f.write('### App\n- A change.\n' if path == note else LOG)
            subprocess.run([sys.executable, 'tool/collect_notes.py', '--help'], cwd=root, capture_output=True)
            self.assertTrue(os.path.exists(note))


if __name__ == '__main__':
    unittest.main()
