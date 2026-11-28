"""Roster membership regression: source selection only, not runtime certification."""
import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EXPECTED = ["Vellaris", "ThornDell", "Murkfin", "Dreadhull", "K.R.A.I.T.O.R", "MAWBROOD", "Nyxara", "Kumbralo", "Zul’Kari", "Tidebreaker"]

class TestOfficialTankRoster(unittest.TestCase):
    def setUp(self):
        self.data = json.loads((ROOT / "docs/characters/OFFICIAL_TANK_ROSTER.json").read_text(encoding="utf-8"))
        self.manifest = json.loads((ROOT / "evidence/roster/2026-11-29/EVIDENCE_MANIFEST.json").read_text(encoding="utf-8"))
    def test_exact_owner_order_and_count(self):
        rows = self.data["active_tanks"]
        self.assertEqual([r["name"] for r in rows], EXPECTED)
        self.assertEqual([r["slot"] for r in rows], list(range(1,11)))
        self.assertEqual(self.data["tank_target"], len(rows))
        self.assertEqual(self.data["selected_count"], len(rows))
        self.assertEqual(len({r["asset_id"] for r in rows}), 10)
        self.assertTrue(all(r["role"] == "tank" and r["roster_owner_approved"] for r in rows))
    def test_kraitor_alias_and_reserve_do_not_add_slots(self):
        rows = self.data["active_tanks"]
        self.assertEqual(rows[4]["asset_id"], "CHR_KRAIT")
        self.assertEqual(rows[4]["name"], "K.R.A.I.T.O.R")
        self.assertNotIn("Korvex", [r["name"] for r in rows])
        self.assertNotIn("Jesterlock", [r["name"] for r in rows])
        self.assertEqual(self.data["latest_owner_revision"]["poster_reserve"][0]["name"], "Jesterlock")
        self.assertEqual(self.data["latest_owner_revision"]["maximus_role"], "support")
    def test_mawbrood_owner_rename_preserves_identity(self):
        rows = self.data["active_tanks"]
        self.assertEqual(rows[5]["name"], "MAWBROOD")
        self.assertEqual(rows[5]["asset_id"], "CHR_Mawbriar")
        self.assertIn("Mawbriar", rows[5]["previous_display_names"])
        self.assertNotIn("Mawbriar", [r["name"] for r in rows])
    def test_no_legacy_roster_drift(self):
        self.assertTrue(set(EXPECTED).isdisjoint(self.data["outside_active_tank_roster"]))
        self.assertTrue(self.data["preserve_excluded_assets"])
        self.assertTrue(self.data["do_not_reassign_roles"])
    def test_approval_is_not_production_proof(self):
        self.assertEqual(self.data["approval_scope"], "ACTIVE_TANK_ROSTER_SELECTION_ONLY")
        self.assertTrue(all(not r["production_verified"] and not r["gameplay_verified"] for r in self.data["active_tanks"]))
    def test_source_hash_agrees_with_evidence_manifest(self):
        src = self.data["source"]
        entry = next(r for r in self.manifest["files"] if r["hero"] == "ROSTER")
        self.assertEqual(src["sha256"], entry["sha256"])
        self.assertEqual(src["bytes"], entry["bytes"])
        self.assertEqual(src["sha256"], "97d93133495e55a33466853499be9e113c194a1f35be547b23ba0750835b370a")
        self.assertEqual(src["archive_state"], "ORIGINAL_INSPECTED_AND_HASHED_BINARY_CHECKIN_PENDING")
        for item in self.manifest["files"]:
            self.assertRegex(item["sha256"], r"^[0-9a-f]{64}$")
            self.assertGreater(item["bytes"], 0)

if __name__ == "__main__":
    unittest.main()
