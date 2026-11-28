"""AF-TANK-CANON-002: exact owner roster and source integrity only."""
from pathlib import Path
import hashlib
import json
import sys

ROOT = Path(__file__).resolve().parents[1]
ROSTER = "docs/characters/OFFICIAL_TANK_ROSTER.json"
SOURCE = "evidence/roster/2026-11-29/originals/42142.webp"
LOCK_ID = "AF-TANK-CANON-002"
SHA = "516d994b36a5f60bb4cbed7157b5dc0f7539b3ce73153b77b712febc07f6ef2d"
EXPECTED = [
    [
        "ThornDell",
        "CHR_ThornDell",
        [
            "Antlered ancient tree titan",
            "Gnarled bark, moss and massive roots",
            "Bright lime-green cores"
        ]
    ],
    [
        "Dreadhull",
        "CHR_Dreadhull",
        [
            "Hooded bone-brine shipwreck guardian",
            "Cyan lanterns and soul energy",
            "Ossuary Dredge, wreck rigging, chains and torn burgundy cloth"
        ]
    ],
    [
        "K.R.A.I.T.O.R",
        "CHR_KRAIT",
        [
            "Black graphite and crimson dragon armour",
            "Cyan reactor and dragon-head shoulder armour",
            "Owner-approved poster dragon mask, crimson cape and gold detailing"
        ]
    ],
    [
        "Nyxara",
        "CHR_Nyxara",
        [
            "Pale silver hair and dark violet armour",
            "Eclipse-themed purple shield and violet magic"
        ]
    ],
    [
        "Zul’Kari",
        "CHR_ZulKari",
        [
            "Curved layered purple chitin",
            "Cyan and teal bioluminescence",
            "Mantis-like claws and insectoid body"
        ]
    ],
    [
        "Murkfin",
        "CHR_Murkfin",
        [
            "Low four-legged aquatic predator",
            "Large tooth-lined maw",
            "Dark scales with cyan and magenta fins"
        ]
    ],
    [
        "Kumbralo",
        "CHR_Kumbralo",
        [
            "Broad blue toad, gold eyes and moss",
            "Purple mushrooms and leather harness",
            "Spiral-marked belly; poster emission distinct from raw model"
        ]
    ],
    [
        "MAWBROOD",
        "CHR_Mawbriar",
        [
            "Carnivorous plant-spider",
            "Wooden articulated legs, red trap blooms and vines",
            "Cyan eyes and red/cyan glowing veins"
        ]
    ],
    [
        "Tidebreaker",
        "CHR_Tidebreaker",
        [
            "Crustacean reef titan",
            "Large orange pincers, blue shell and cyan veins",
            "Pink coral and barnacles"
        ]
    ],
    [
        "Jesterlock",
        "CHR_Jesterlock",
        [
            "Bulky stitched harlequin puppet",
            "Magenta, purple and blue patchwork",
            "Gold bells, X-eye grin mask and belt"
        ]
    ]
]
ROLES = {"Vellaris":"damage","Maximus":"support","Korvex":"excluded"}

def check(root=ROOT):
    root = Path(root).resolve()
    errors = []
    try:
        f = root / ROSTER
        if f.is_symlink() or not f.resolve().is_relative_to(root):
            raise ValueError("unsafe roster path")
        r = json.loads(f.read_text(encoding="utf-8"))
        if not isinstance(r, dict):
            raise ValueError("invalid roster object")
    except (OSError, ValueError, UnicodeError):
        return ["Missing, unsafe or malformed official roster"]
    rows = r.get("active_tanks")
    if not isinstance(rows, list) or not all(isinstance(x, dict) for x in rows):
        return ["Malformed active tanks"]
    names = [x[0] for x in EXPECTED]
    if [(x.get("name"), x.get("asset_id"), x.get("design_anchors")) for x in rows] != [(x[0], x[1], x[2]) for x in EXPECTED]:
        errors.append("Exact tank identity, order or design drift")
    if len(rows) != 10 or r.get("tank_target") != 10 or r.get("selected_count") != 10 or r.get("record_id") != LOCK_ID:
        errors.append("Ten-tank count or lock ID drift")
    if [x.get("slot") for x in rows] != list(range(1, 11)):
        errors.append("Tank slot drift")
    if any(x.get("role") != "tank" or x.get("roster_owner_approved") is not True or x.get("poster_design_owner_approved") is not True or x.get("visual_master_path") != SOURCE or x.get("visual_master_sha256") != SHA for x in rows):
        errors.append("Tank role, approval or visual source drift")
    if r.get("owner_authorization_required") is not True or (r.get("change_control") or {}).get("agent_self_approval") is not False or r.get("preserve_excluded_assets") is not True or r.get("do_not_reassign_roles") is not True or r.get("reserve_tanks") != []:
        errors.append("Owner-only authority or reserve policy drift")
    excluded = r.get("outside_active_tank_roster") or []
    if r.get("role_overrides") != ROLES or not {"Korvex", "Vellaris", "Maximus", "Mawbriar", "K.R.A.I.T."}.issubset(excluded) or set(names).intersection(excluded):
        errors.append("Excluded or reassigned hero drift")
    src = r.get("source") or {}
    if src.get("repo_path") != SOURCE or src.get("sha256") != SHA or src.get("bytes") != 344338 or src.get("archive_state") != "EXACT_ORIGINAL_GIT_ARCHIVED":
        errors.append("Canonical poster metadata drift")
    try:
        f = root / SOURCE
        if f.is_symlink() or not f.resolve().is_relative_to(root):
            raise ValueError("unsafe poster")
        b = f.read_bytes()
        if len(b) != 344338 or hashlib.sha256(b).hexdigest() != SHA or b[:4] != b"RIFF" or b[8:12] != b"WEBP":
            errors.append("Exact owner poster bytes do not match")
    except (OSError, ValueError):
        errors.append("Original owner poster missing or unsafe")
    # Keep the active roster and other canonical documents in agreement.
    def load(rel):
        try:
            path = root / rel
            if path.is_symlink() or not path.resolve().is_relative_to(root):
                raise ValueError("unsafe path")
            value = json.loads(path.read_text(encoding="utf-8"))
            if not isinstance(value, dict):
                raise ValueError("not an object")
            return value
        except (OSError, ValueError, UnicodeError):
            errors.append("Missing, unsafe or malformed canon document: " + rel)
            return {}
    c = load("docs/characters/CANON_LOCKS.json")
    a = load("art/asset_registry.json")
    p = load("docs/characters/plans/CHR_Vellaris_Bloodshield.json")
    lc = c.get("tank_roster_lock") or {}
    ids = [x[1] for x in EXPECTED]
    if lc.get("record_id") != LOCK_ID or lc.get("active_ids") != ids or lc.get("display_names") != names or lc.get("count") != 10 or lc.get("source_sha256") != SHA or lc.get("source_path") != SOURCE or lc.get("roster_path") != ROSTER or lc.get("owner_authorization_required") is not True or lc.get("role_overrides") != ROLES:
        errors.append("Canonical lock disagrees with exact roster")
    assets = a.get("assets", [])
    if not isinstance(assets, list):
        assets = []
        errors.append("Invalid asset registry")
    for asset in assets:
        if isinstance(asset, dict) and asset.get("type") == "character" and asset.get("active_tank_roster") is not (asset.get("id") in ids):
            errors.append("Asset registry membership drift: " + str(asset.get("id")))
    v = next((x for x in assets if isinstance(x, dict) and x.get("id") == "CHR_Vellaris_Bloodshield"), {})
    vd = p.get("design") or {}
    vi = (c.get("locked_characters") or {}).get("CHR_Vellaris_Bloodshield", {}).get("identity", {})
    if v.get("role") != "hero_damage_blood_manipulation" or p.get("registry_role") != v.get("role") or (p.get("identity") or {}).get("role_class") != "damage" or vi.get("role_class") != "damage" or vd.get("kit_status") != "pending" or vd.get("active_abilities") != [] or vd.get("passive") is not None or vi.get("active_ability_names") != [] or vi.get("passive_ability_name") is not None:
        errors.append("Vellaris current DPS role or unapproved kit drift")
    # Explicit later owner approval: same hero, additional immutable visual reference.
    wing = {
  "record_id": "AF-CHR-KRAITOR-WINGED-20261129",
  "owner_approval_date": "2026-11-29",
  "asset_id": "CHR_KRAIT",
  "display_name": "K.R.A.I.T.O.R",
  "role": "tank",
  "approval_scope": "OWNER_APPROVED_WINGED_VISUAL_REFERENCE",
  "source": {
    "upload": "42158.jpg",
    "format": "WEBP",
    "width": 1384,
    "height": 1536,
    "bytes": 252812,
    "sha256": "733a3ebd364907662dd4d6b70ca6f721d3929cf447622828ce5a34dcbc84726e",
    "git_blob_sha1": "1dcf16c15e878dd7f8b772a30bb4ff74cc815deb",
    "repo_path": "evidence/characters/CHR_KRAIT/originals/42158.webp",
    "archive_state": "EXACT_ORIGINAL_GIT_ARCHIVED"
  },
  "design_anchors": [
    "Articulated black and silver graphite dragon armour with crimson plates",
    "Swept horned helmet and cyan Y-shaped visor",
    "Paired dragon-head shoulders, luminous cyan chest and joint cores",
    "Large mechanically segmented wings with alternating cyan and crimson energy blades",
    "Clawed gauntlets, cyan forearm jets and torn crimson cape"
  ],
  "previous_sources_preserved": True,
  "base_or_ascension_stage": "UNSPECIFIED_PENDING_OWNER_STAGE_DECISION",
  "raw_mesh_verified": False,
  "rig_verified": False,
  "gameplay_verified": False
}
    kraitor = next((x for x in rows if x.get("asset_id") == "CHR_KRAIT"), {})
    if kraitor.get("current_winged_visual_revision") != wing or c.get("kraitor_winged_visual_revision") != wing:
        errors.append("K.R.A.I.T.O.R winged reference metadata drift")
    try:
        fp = root / wing["source"]["repo_path"]
        if fp.is_symlink() or not fp.resolve().is_relative_to(root):
            raise ValueError("unsafe reference")
        raw = fp.read_bytes()
        if len(raw) != wing["source"]["bytes"] or hashlib.sha256(raw).hexdigest() != wing["source"]["sha256"]:
            errors.append("K.R.A.I.T.O.R winged reference bytes drift")
    except (OSError, ValueError):
        errors.append("K.R.A.I.T.O.R winged reference missing or unsafe")
    return errors

if __name__ == "__main__":
    errors = check()
    if errors:
        for e in errors:
            print("FAIL:", e, file=sys.stderr)
        sys.exit(1)
    print("PASS: exact ten tanks, owner-only change policy and original poster SHA-256; SOURCE ONLY")
