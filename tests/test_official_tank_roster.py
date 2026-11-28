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
        for rel in (guard.ROSTER, guard.SOURCE):
            dst = self.root / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / rel, dst)
    def tearDown(self):
        self.tmp.cleanup()
    def mutate(self, fn):
        f = self.root / guard.ROSTER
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
        self.mutate(lambda d: d["active_tanks"][7].update(name="Mawbriar"))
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

if __name__ == "__main__":
    unittest.main()
