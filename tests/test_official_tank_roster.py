"""Roster anti-drift and exact source tests."""
import importlib.util
import json
import shutil
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("tank_roster_guard", ROOT / "tools/verify_tank_roster.py")
guard = importlib.util.module_from_spec(spec)
spec.loader.exec_module(guard)

class TestOfficialTankRoster(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        for rel in (guard.ROSTER, guard.SOURCE, guard.ORDER_SOURCE, guard.DOSSIER, *(x[0] for x in guard.ARCHIVE_PINS), 'evidence/characters/CHR_KRAIT/originals/42158.webp', 'docs/characters/CANON_LOCKS.json', 'art/asset_registry.json', 'docs/characters/plans/CHR_Vellaris_Bloodshield.json'):
            dst = self.root / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / rel, dst)
    def tearDown(self):
        self.tmp.cleanup()
    def mutate(self, fn, path=guard.ROSTER):
        f = self.root / path
        d = json.loads(f.read_text(encoding="utf-8"))
        fn(d)
        f.write_text(json.dumps(d), encoding="utf-8")
    def reject(self, msg):
        self.assertTrue(any(msg in e for e in guard.check(self.root)), guard.check(self.root))
    def test_exact_owner_source(self):
        self.assertEqual(guard.check(self.root), [])
    def test_extra_tank(self):
        self.mutate(lambda d: d["active_tanks"].append(d["active_tanks"][0]))
        self.reject("Ten-tank count")
    def test_missing_tank(self):
        self.mutate(lambda d: d["active_tanks"].pop())
        self.reject("Ten-tank count")
    def test_rename(self):
        self.mutate(lambda d: d["active_tanks"][6].update(name="Mawbriar"))
        self.reject("identity, order or design drift")
    def test_reorder(self):
        self.mutate(lambda d: d["active_tanks"].reverse())
        self.reject("identity, order or design drift")
    def test_duplicate_alias(self):
        self.mutate(lambda d: d["active_tanks"][9].update(name="K.R.A.I.T.", asset_id="CHR_KRAIT"))
        self.reject("identity, order or design drift")
    def test_design_drift(self):
        self.mutate(lambda d: d["active_tanks"][2]["design_anchors"].append("new helmet"))
        self.reject("identity, order or design drift")
    def test_role_drift(self):
        self.mutate(lambda d: d["active_tanks"][9].update(role="damage"))
        self.reject("Tank role")
    def test_reserve_return(self):
        self.mutate(lambda d: d["reserve_tanks"].append("Jesterlock"))
        self.reject("reserve policy")
    def test_owner_only(self):
        self.mutate(lambda d: d.update(owner_authorization_required=False))
        self.reject("Owner-only authority")
    def test_korvex_return(self):
        self.mutate(lambda d: d["active_tanks"][9].update(name="Korvex", asset_id="CHR_Korvex"))
        self.reject("identity, order or design drift")
    def test_vellaris_tank_return(self):
        self.mutate(lambda d: d["role_overrides"].update(Vellaris="tank"))
        self.reject("Excluded or reassigned hero drift")
    def test_image_tampering(self):
        (self.root / guard.SOURCE).write_bytes(b"changed")
        self.reject("poster bytes do not match")
    def test_image_missing(self):
        (self.root / guard.SOURCE).unlink()
        self.reject("poster missing")
    def test_metadata_tampering(self):
        self.mutate(lambda d: d["source"].update(sha256="0"*64))
        self.reject("poster metadata drift")

    def test_other_canon_drift(self):
        self.mutate(lambda d: d["tank_roster_lock"].update(count=11), "docs/characters/CANON_LOCKS.json")
        self.reject("Canonical lock disagrees")
    def test_registry_drift(self):
        self.mutate(lambda d: next(x for x in d["assets"] if x["id"]=="CHR_Korvex").update(active_tank_roster=True), "art/asset_registry.json")
        self.reject("Asset registry membership drift")
    def test_vellaris_current_role_drift(self):
        self.mutate(lambda d: d["identity"].update(role_class="tank"), "docs/characters/plans/CHR_Vellaris_Bloodshield.json")
        self.reject("Vellaris current DPS role")
    def test_vellaris_unapproved_kit(self):
        self.mutate(lambda d: d["design"]["active_abilities"].append({"name":"Unapproved attack"}), "docs/characters/plans/CHR_Vellaris_Bloodshield.json")
        self.reject("unapproved kit drift")

    def test_kraitor_winged_reference_tampering(self):
        (self.root / "evidence/characters/CHR_KRAIT/originals/42158.webp").write_bytes(b"changed")
        self.reject("winged reference bytes drift")
    def test_kraitor_winged_metadata_tampering(self):
        self.mutate(lambda d: next(x for x in d["active_tanks"] if x["asset_id"] == "CHR_KRAIT")["current_winged_visual_revision"].update(role="damage"))
        self.reject("winged reference metadata drift")

    def test_whiteboard_original_tampering(self):
        (self.root / guard.ORDER_SOURCE).write_bytes(b"changed")
        self.reject("Whiteboard original missing or changed")

    def test_whiteboard_label_drift(self):
        self.mutate(lambda d: d["active_tanks"][1].update(whiteboard_label="Another name"))
        self.reject("Whiteboard order source metadata drift")

    def test_archive_tampering(self):
        (self.root / guard.ARCHIVE_PINS[0][0]).write_bytes(b"changed")
        self.reject("Original reference archive missing or changed")

    def test_model_dossier_order_drift(self):
        self.mutate(lambda d: d["characters"].reverse(), guard.DOSSIER)
        self.reject("Tank model dossier roster/identity drift")

if __name__ == "__main__":
    unittest.main()
