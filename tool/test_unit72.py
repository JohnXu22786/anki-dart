import csv
import unittest

import unit72


class Unit72Test(unittest.TestCase):
    def test_full_snapshot_has_one_row_per_locator(self):
        payload = unit72.build(unit72.read(unit72.INVENTORY), unit72.read(unit72.GAPS), unit72.read(unit72.OVERLAY))
        rows = list(csv.DictReader(payload.decode().splitlines(), delimiter="\t"))
        self.assertEqual(3242, len(rows))
        self.assertEqual(3242, len({unit72.key(r) for r in rows}))
        self.assertEqual(46, sum(r["evidence"] == "UNIT64 identifier-routed" for r in rows))
        for identifier in ("@string/search_preference_key", "@string/disable_hardware_render_key"):
            self.assertTrue(any(r["identifier"] == identifier and r["area"] == "options" for r in rows))

    def test_explicit_overlay_evidence_overrides_inventory_classification(self):
        inv = unit72.read(unit72.INVENTORY)
        gap = unit72.read(unit72.GAPS)
        overlay = unit72.read(unit72.OVERLAY)
        rows = list(csv.DictReader(unit72.build(inv, gap, overlay).decode().splitlines(), delimiter="\t"))
        index = {unit72.key(r): r for r in rows}
        for evidence in overlay:
            self.assertEqual(evidence["classification"], index[unit72.key(evidence)]["classification"])
            self.assertEqual("UNIT71 command overlay", index[unit72.key(evidence)]["evidence"])
        for evidence in unit72.read(unit72.GAPS):
            if evidence["anchor"] != "-":
                for locator in unit72.evidence_keys(evidence):
                    self.assertEqual(evidence["anchor"], index[locator]["anchor"])

    def test_identifier_routing_avoids_substring_collisions(self):
        for identifier in ("Flag.PINK", "DayTheme.EINK", "LinkAction.ANALYTICS"):
            self.assertNotEqual("ink", unit72.infer_area({"kind": "enum-candidate", "identifier": identifier, "source": "source.kt"}))
        for identifier in ("ACCESS_NETWORK_STATE", "HideSystemBars.STATUS_BAR", "MutableStateFlow"):
            self.assertNotEqual("stats", unit72.infer_area({"kind": "enum-candidate", "identifier": identifier, "source": "source.kt"}))
        self.assertEqual("stats", unit72.infer_area({"kind": "source", "identifier": "BackendStats", "source": "source.kt"}))
        self.assertEqual("test", unit72.infer_area({"kind": "test-source", "identifier": "EInkThemeTest", "source": "test.kt"}))
        for identifier in ("AsyncDialogFragment", "FlagRenameDialog"):
            area = unit72.infer_area({"kind": "source", "identifier": identifier, "source": "source.kt"})
            self.assertNotIn(area, {"sync", "media"})

    def test_delta_and_missing_locator(self):
        gaps = unit72.read(unit72.GAPS)
        overlay = unit72.read(unit72.OVERLAY)
        changes = unit72.delta(unit72.read(unit72.BASE), gaps, overlay)
        self.assertEqual(142, len(changes))
        self.assertEqual(30, sum(r[-1] == 'wired' for r in changes))
        row = next(r for r in gaps if ';' in r['source'])
        for field in ('source', 'occurrence'):
            row[field] = row[field].split(';')[0]
        with self.assertRaises(ValueError):
            unit72.build(unit72.read(unit72.INVENTORY), gaps, overlay)
