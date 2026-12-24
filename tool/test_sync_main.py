#!/usr/bin/env python3
"""Tests for sync_main.py: python3 tool/test_sync_main.py"""
import json
import os
import unittest

import sync_main

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOOKS = 'assets/content/books.json'


def books(**died):
    records = [{'id': k, 'died': v} for k, v in died.items()]
    return json.dumps({'note': 'n', 'books': records}, ensure_ascii=False, indent=1) + '\n'


def merged(base, ours, theirs):
    return {b['id']: b['died'] for b in json.loads(sync_main.merge_text(BOOKS, base, ours, theirs))['books']}


class SyncMain(unittest.TestCase):
    def test_the_real_files_keep_their_layout(self):
        for path in [*sync_main.LISTS, sync_main.PREREQUISITES]:
            with open(os.path.join(ROOT, path), encoding='utf-8') as f:
                text = f.read()
            # Not assertEqual, which would print the whole file.
            self.assertTrue(
                sync_main.merge_text(path, text, text, text) == text,
                f'{path} has another layout: run "python3 tool/sync_main.py --tidy" and commit the result',
            )

    def test_new_records_of_both_sides_are_kept_mains_first(self):
        got = merged(books(a=1), books(a=1, mine=2), books(a=1, main=3))
        self.assertEqual(list(got.items()), [('a', 1), ('main', 3), ('mine', 2)])

    def test_a_change_on_one_side_wins_and_a_removal_stays_removed(self):
        self.assertEqual(merged(books(a=1, b=1), books(a=2, b=1), books(a=1)), {'a': 2})

    def test_the_same_new_id_keeps_mains_record(self):
        self.assertEqual(merged(books(a=1), books(a=1, x=2), books(a=1, x=3)), {'a': 1, 'x': 3})

    def test_a_real_disagreement_is_not_decided(self):
        with self.assertRaises(sync_main.Clash):
            merged(books(a=1), books(a=2), books(a=3))


if __name__ == '__main__':
    unittest.main()
