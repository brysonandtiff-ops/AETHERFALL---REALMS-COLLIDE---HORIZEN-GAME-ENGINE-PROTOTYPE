import importlib.util
import json
import shutil
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('map_guard', ROOT / 'tools/verify_map_canon.py')
guard = importlib.util.module_from_spec(spec)
spec.loader.exec_module(guard)


class MapCanonTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        shutil.copytree(ROOT / 'docs/maps', self.root / 'docs/maps')
        self.folder = self.root / guard.BASE

    def test_exact_originals(self):
        self.assertEqual(guard.check(self.root), [])

    def test_each_missing_source(self):
        for name in guard.PINS:
            path = self.folder / name
            data = path.read_bytes()
            path.unlink()
            self.assertTrue(guard.check(self.root), name)
            path.write_bytes(data)

    def test_each_changed_source(self):
        for name in guard.PINS:
            path = self.folder / name
            data = path.read_bytes()
            path.write_bytes(bytes([data[0] ^ 1]) + data[1:])
            self.assertTrue(guard.check(self.root), name)
            path.write_bytes(data)

    def test_extra_reference(self):
        (self.folder / 'replacement.png').write_bytes(b'not approved')
        self.assertTrue(guard.check(self.root))

    def test_symlink(self):
        path = self.folder / next(iter(guard.PINS))
        other = self.root / 'copy.png'
        path.rename(other)
        path.symlink_to(other)
        self.assertTrue(guard.check(self.root))

    def test_metadata_self_approval(self):
        path = self.root / 'docs/maps/CANON_LOCK.json'
        data = json.loads(path.read_text())
        data['gameplay_verified'] = True
        path.write_text(json.dumps(data))
        self.assertTrue(guard.check(self.root))

    def test_map_roster_drift(self):
        path = self.folder / 'AETHERFALL_Tank_First_Map_Blueprint_v0.3.json'
        data = json.loads(path.read_text())
        data['maps'].reverse()
        path.write_text(json.dumps(data))
        self.assertIn('Map roster/order drift', guard.check(self.root))


if __name__ == '__main__':
    unittest.main()
