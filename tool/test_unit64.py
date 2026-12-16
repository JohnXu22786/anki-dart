import unittest

import unit64 as audit


class InventoryTest(unittest.TestCase):
    def test_snapshot(self):
        self.assertEqual(audit.OUTPUT.read_bytes(),
                         audit.build(audit.load(audit.AUDIT), audit.load(audit.OVERLAY)))

    def test_reject_invalid_locators(self):
        rows = audit.load(audit.AUDIT)
        commands = audit.load(audit.OVERLAY)
        for a, c in [(rows[:-1], commands), (rows[:-1] + rows[:1], commands),
                     (rows, commands[:-1] + commands[:1]),
                     (rows, commands[:-1] + [dict(commands[-1], source="other")]),
                     ([dict(rows[0], anchor="tool/unit64.py#nonexistent")] + rows[1:], commands)]:
            with self.assertRaises(ValueError):
                audit.build(a, c)
