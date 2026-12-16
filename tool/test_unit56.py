#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Regression tests for the Unit 56 deduplicated parity manifest."""
import unittest
from collections import Counter
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import unit56


class Unit56ManifestTest(unittest.TestCase):
    def test_manifest_keeps_each_action_and_menu_and_deduplicates_keyed_preferences(self):
        # Prevents accidental loss of the frozen denominator or inclusion of
        # keyless preference containers as user preference keys.
        rows = list(unit56.rows())
        counts = Counter(row['kind'] for row in rows)
        self.assertEqual(counts, {'command': 128, 'menu': 189, 'preference': 237})
        pref_keys = [row['identifier'] for row in rows if row['kind'] == 'preference']
        self.assertEqual(len(pref_keys), len(set(pref_keys)))
        self.assertTrue(any(';' in row['source'] for row in rows if row['kind'] == 'preference'))

    def test_every_row_carries_classification_and_evidence_pointers(self):
        # Prevents a regenerated table from silently reverting to bare counts.
        for row in unit56.rows():
            self.assertTrue(row['classification'])
            self.assertTrue(row['note'])
            self.assertTrue(row['persistence'])


    def test_pre_switch_dispatch_and_unverified_settings(self):
        rows = {(x['kind'], x['identifier']): x for x in unit56.rows() if 'PreviewerAction' not in x['source']}
        for command in ['TOGGLE_FLAG_RED', 'UNSET_FLAG', 'RECORD_VOICE', 'SAVE_VOICE']:
            self.assertEqual(rows['command', command]['classification'], 'unreachable-from-settings')
        self.assertEqual(rows['command', 'FLAG_RED']['classification'], 'missing-binding')
        for key in ['sync_status_badge_key', 'pref_notifications_minimum_cards_due_key']:
            self.assertEqual(rows['preference', '@string/' + key]['classification'], 'unverified')


if __name__ == '__main__':
    unittest.main()
