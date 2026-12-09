#!/usr/bin/env python3
"""AF-MAP-CANON-001: exact source-byte protection, not artistic/runtime proof."""
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE = "docs/maps/canon/v0.3/"
PINS = {
    "AETHERFALL_Master_Tank_First_Infographic_v0.3.png": (2882345, "22d63108e4efafde402dea233f6fc644285a9bc64600b7bfd4ee51f3ec1703a7"),
    "AETHERFALL_Tank_First_Map_Blueprint_v0.3.md": (15322, "b3dfb00b58343def3ca9c5ed8ff366ff80c7a87b97c02bf5ce739a9521760694"),
    "AETHERFALL_Tank_First_Map_Blueprint_v0.3.json": (25503, "17f5ab4b9f027becf1d346218e09656fc978c361143b3c1c9a897659b310040c"),
}
ROSTER = ("MAP_ATLANTIS", "MAP_SPHINX", "MAP_VEIL_MANOR", "MAP_RIFT_CARNIVAL", "MAP_VERDANT_MAZE", "MAP_GRAVEFALL", "MAP_STARFALL", "MAP_OSSUARY", "MAP_GILDED_COLOSSUS", "MAP_FORBIDDEN_ARCHIVE")
LOCK = {
    "law_id": "AF-MAP-CANON-001",
    "owner_decision_date": "2026-12-01",
    "approval_scope": "EXACT_V0_3_MASTER_ART_AND_TEN_MAP_CONCEPT_BASELINE",
    "owner_decision": "Lock this in to repo conoicaly seal it in with sire and make sure there id no drift what so ever in the art refs from here on while we build the l3v3ls",
    "source_folder": BASE,
    "files": {name: {"bytes": size, "sha256": digest} for name, (size, digest) in PINS.items()},
    "map_ids": list(ROSTER),
    "native_geometry_verified": False,
    "gameplay_verified": False,
    "release_verified": False,
    "tank_roster_source": "09760cac3c8c338aeb54fe65ce051c8052772586",
}


def safe(root, rel):
    path = root
    for part in Path(rel).parts:
        path = path / part
        if path.is_symlink():
            raise ValueError("symlink forbidden: " + rel)
    return path


def check(root=ROOT):
    root = Path(root)
    errors = []
    try:
        folder = safe(root, BASE)
        if set(p.name for p in folder.iterdir()) != set(PINS):
            errors.append("Canonical directory has missing or unexpected entries")
    except (OSError, ValueError) as exc:
        errors.append(str(exc))
    for name, (size, digest) in PINS.items():
        try:
            data = safe(root, BASE + name).read_bytes()
            if len(data) != size or hashlib.sha256(data).hexdigest() != digest:
                errors.append("Canonical source changed: " + name)
        except (OSError, ValueError) as exc:
            errors.append("Canonical source unavailable: " + name + ": " + str(exc))
    try:
        actual = json.loads(safe(root, "docs/maps/CANON_LOCK.json").read_text(encoding="utf-8"))
        if actual != LOCK:
            errors.append("Owner lock metadata drift")
        plan = json.loads(safe(root, BASE + "AETHERFALL_Tank_First_Map_Blueprint_v0.3.json").read_text(encoding="utf-8"))
        if tuple(m["proposed_asset_id"] for m in plan["maps"]) != ROSTER:
            errors.append("Map roster/order drift")
    except (OSError, ValueError, KeyError, TypeError) as exc:
        errors.append("Map lock/plan invalid: " + str(exc))
    return errors


if __name__ == "__main__":
    failures = check()
    if failures:
        print("\n".join("FAIL: " + item for item in failures), file=sys.stderr)
        sys.exit(1)
    print("PASS: exact canonical map source bytes and roster; visual/runtime fidelity NOT tested")
