"""Standard-library-only regression tests for exact Godot Android binary manifest handling."""
import importlib.util
import struct
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "tools/android/harden_manifest.py"
spec = importlib.util.spec_from_file_location("aetherfall_apk_manifest", SCRIPT)
hard = importlib.util.module_from_spec(spec)
import sys
sys.modules[spec.name] = hard
spec.loader.exec_module(hard)

PACKAGE = "com.sire.aetherfall.installcheck"
NS = "http://schemas.android.com/apk/res/android"


def fixture(*, same_authority=True, launcher=True, permission=False, corrupt=False):
    values = [
        "manifest", "uses-sdk", "application", "activity", "activity-alias",
        "intent-filter", "action", "category", "provider", "uses-permission",
        "package", "versionCode", "minSdkVersion", "targetSdkVersion",
        "name", "exported", "targetActivity", "authorities", "allowBackup", "debuggable",
        PACKAGE, "com.godot.game.GodotApp", "com.godot.game.GodotAppLauncher",
        "android.intent.action.MAIN", "android.intent.category.LAUNCHER",
        "androidx.core.content.FileProvider", "androidx.startup.InitializationProvider",
        PACKAGE + ".fileprovider", PACKAGE + ".androidx-startup", NS,
        "android.permission.READ_CONTACTS",
    ]
    index = {value: i for i, value in enumerate(values)}
    texts = b""
    offsets = []
    for text in values:
        offsets.append(len(texts))
        texts += struct.pack("<H", len(text)) + text.encode("utf-16-le") + b"\x00\x00"
    while len(texts) % 4:
        texts += b"\x00"
    pool_len = 28 + len(values) * 4 + len(texts)
    pool = struct.pack("<HHIIIIII", 1, 28, pool_len, len(values), 0, 0, 28 + len(values) * 4, 0)
    pool += struct.pack("<" + "I" * len(offsets), *offsets) + texts

    def open_tag(name, attrs=()):
        raw = b""
        for key, value, kind in attrs:
            if kind == "string":
                data, typed = index[value], 3
            elif kind == "int":
                data, typed = value, 0x10
            elif kind == "bool":
                data, typed = int(value), 0x12
            else:
                raise ValueError(kind)
            raw += struct.pack("<IIIHBBI", index[NS] if key != "package" else 0xFFFFFFFF,
                               index[key], 0xFFFFFFFF, 8, 0, typed, data)
        ext = struct.pack("<IIHHHHHH", 0xFFFFFFFF, index[name], 20, 20, len(attrs), 0, 0, 0)
        return struct.pack("<HHIII", 0x102, 16, 36 + len(raw), 0, 0xFFFFFFFF) + ext + raw

    def close_tag(name):
        return struct.pack("<HHIIII", 0x103, 16, 24, 0, 0xFFFFFFFF, 0xFFFFFFFF) + struct.pack("<I", index[name])

    body = open_tag("manifest", [("package", PACKAGE, "string")])
    body += open_tag("uses-sdk", [("minSdkVersion", 24, "int"), ("targetSdkVersion", 36, "int")])
    body += close_tag("uses-sdk")
    if permission:
        body += open_tag("uses-permission", [("name", "android.permission.READ_CONTACTS", "string")])
        body += close_tag("uses-permission")
    body += open_tag("application", [("debuggable", True, "bool"), ("allowBackup", False, "bool")])
    body += open_tag("activity", [("name", "com.godot.game.GodotApp", "string"), ("exported", False, "bool")])
    body += close_tag("activity")
    body += open_tag("activity-alias", [
        ("name", "com.godot.game.GodotAppLauncher", "string"),
        ("targetActivity", "com.godot.game.GodotApp", "string"),
        ("exported", True, "bool")])
    if launcher:
        body += open_tag("intent-filter")
        body += open_tag("action", [("name", "android.intent.action.MAIN", "string")])
        body += close_tag("action")
        body += open_tag("category", [("name", "android.intent.category.LAUNCHER", "string")])
        body += close_tag("category")
        body += close_tag("intent-filter")
    body += close_tag("activity-alias")
    body += open_tag("provider", [
        ("name", "androidx.core.content.FileProvider", "string"),
        ("authorities", PACKAGE + ".fileprovider", "string")])
    body += close_tag("provider")
    body += open_tag("provider", [
        ("name", "androidx.startup.InitializationProvider", "string"),
        ("authorities", PACKAGE + (".fileprovider" if same_authority else ".androidx-startup"), "string")])
    body += close_tag("provider")
    body += close_tag("application")
    body += close_tag("manifest")
    xml = struct.pack("<HHI", 3, 8, 8 + len(pool) + len(body)) + pool + body
    return xml[:-3] if corrupt else xml


class ManifestSafetyTests(unittest.TestCase):
    def test_duplicate_provider_is_repaired_without_changing_launcher(self):
        blob, report = hard.repair_and_verify(fixture(), PACKAGE)
        self.assertEqual(report["status"], "REPAIRED")
        self.assertEqual(report["launcher_aliases"], ["com.godot.game.GodotAppLauncher"])
        self.assertEqual(report["requested_permissions"], [])
        self.assertEqual(report["min_sdk"], 24)
        self.assertEqual(report["target_sdk"], 36)
        self.assertEqual(len({p["authority"] for p in report["providers_after"]}), 2)
        _, details = hard.read_manifest(blob)
        self.assertEqual(details["providers"][1]["authority"], PACKAGE + ".androidx-startup")

    def test_repair_is_idempotent(self):
        blob, report = hard.repair_and_verify(fixture(same_authority=False), PACKAGE)
        self.assertEqual(report["status"], "ALREADY_CORRECT")
        self.assertEqual(blob, fixture(same_authority=False))

    def test_wrong_package_fails_closed(self):
        with self.assertRaises(hard.ManifestError):
            hard.repair_and_verify(fixture(), "com.different.example")

    def test_no_exported_launcher_fails_closed(self):
        with self.assertRaisesRegex(hard.ManifestError, "LAUNCHER"):
            hard.repair_and_verify(fixture(launcher=False), PACKAGE)

    def test_dangerous_permission_fails_closed(self):
        with self.assertRaisesRegex(hard.ManifestError, "permission"):
            hard.repair_and_verify(fixture(permission=True), PACKAGE)

    def test_truncated_binary_manifest_fails_closed(self):
        with self.assertRaises(hard.ManifestError):
            hard.repair_and_verify(fixture(corrupt=True), PACKAGE)


if __name__ == "__main__":
    unittest.main()
