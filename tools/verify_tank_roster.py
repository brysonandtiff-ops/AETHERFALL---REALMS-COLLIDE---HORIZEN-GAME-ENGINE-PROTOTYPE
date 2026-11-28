"""AF-TANK-CANON-002: exact owner roster and source integrity only."""
from pathlib import Path
import hashlib
import json
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
ROSTER = "docs/characters/OFFICIAL_TANK_ROSTER.json"
SOURCE = "evidence/roster/2026-11-29/originals/42142.webp"
LOCK_ID = "AF-TANK-CANON-003"
SHA = "516d994b36a5f60bb4cbed7157b5dc0f7539b3ce73153b77b712febc07f6ef2d"
EXPECTED = [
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
        "ThornDell",
        "CHR_ThornDell",
        [
            "Antlered ancient tree titan",
            "Gnarled bark, moss and massive roots",
            "Bright lime-green cores"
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
        "Dreadhull",
        "CHR_Dreadhull",
        [
            "Hooded bone-brine shipwreck guardian",
            "Cyan lanterns and soul energy",
            "Ossuary Dredge, wreck rigging, chains and torn burgundy cloth"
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
        "Tidebreaker",
        "CHR_Tidebreaker",
        [
            "Crustacean reef titan",
            "Large orange pincers, blue shell and cyan veins",
            "Pink coral and barnacles"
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
        "Kumbralo",
        "CHR_Kumbralo",
        [
            "Broad blue toad, gold eyes and moss",
            "Purple mushrooms and leather harness",
            "Spiral-marked belly; poster emission distinct from raw model"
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
    ],
    [
        "Zul’Kari",
        "CHR_ZulKari",
        [
            "Curved layered purple chitin",
            "Cyan and teal bioluminescence",
            "Mantis-like claws and insectoid body"
        ]
    ]
]
ROLES = {"Vellaris":"damage","Maximus":"support","Korvex":"excluded"}

ORDER_SOURCE = "evidence/roster/2026-11-29/originals/image-1795895585521.webp"
ORDER_SHA = "b4321c3ffc6ac224fcd05dfe440fe525efcfd98132330e1e49e1a119a2c04132"
ORDER_BYTES = 73076
WHITEBOARD_LABELS = ["K.R.A.I.T.O.R","THORDELL","NYXARA","DREADHULL","MERKFIN","TIDE BREAKER","MAWBROOD","KUMBRALO","JESTERLOCK","ZUL’KARI"]
DOSSIER = "docs/characters/TANK_MODEL_DOSSIERS.json"
ARCHIVE_PINS = [
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_01.zip",
        540530,
        "3f190244fa6915766d220ea6bc5b414e1b691c12ead5a6e899eada5f39ff38db"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_02.zip",
        586689,
        "ab6a8061df69ce8a093c2ddae518e28582754cd7e7ca91161949469a0564b6ae"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_03.zip",
        593316,
        "eee690e9e77fdd3d01f0d8fe6bf90689a971ba3f2a56273c327bb217af80f1f3"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_04.zip",
        528430,
        "1cd5162b7c32fa2ff5fc6035cf9b849080f075f64edec55414d5770732a04e2b"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_05.zip",
        548108,
        "802208584063a986346aa2c133df5b84c7316215fc179c04146621cd681b2988"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_06.zip",
        460716,
        "51f654ef9115b9580c99ad688dc62a7758b7c6211129c621bf193671e71be206"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_ThornDell_GLB_candidate.zip",
        101501,
        "6f82222ca783a3a2814a49a72e992e2724242d1b5e2fe3e6b66983afa1e16f28"
    ]
]
MEMBER_PINS = [
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_01.zip",
        "originals/Historical_whiteboard/image-1795889462437.webp",
        72562,
        "97d93133495e55a33466853499be9e113c194a1f35be547b23ba0750835b370a"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_ThornDell_GLB_candidate.zip",
        "CHR_Thorndell_Venomroot.glb",
        374836,
        "89a8510215b9a187735afb12129a89a1880729057cca6460c6a30c973691a935"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_03.zip",
        "originals/Murkfin/42007.webp",
        69582,
        "8a001aba28848133d99662d421e20d37c748eb227c0990efad046ceac9443da9"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_03.zip",
        "originals/Murkfin/42005.webp",
        53560,
        "30483c01cdea289d423415cdf5b67d707e85600782064acc0e9511a5701d97d8"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_04.zip",
        "originals/MAWBROOD/42043.webp",
        73076,
        "7d3043ad995fedc88fa28396f94ed2e5bd9d6ec0f5fb108c710df276681b598c"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_04.zip",
        "originals/MAWBROOD/42046.webp",
        105294,
        "aa368ddc24944b06a233743489760b0e76b09f1f6c4bb018fac38c78af44dfb9"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_02.zip",
        "originals/Nyxara/41863.webp",
        59276,
        "835dee7f68ee16f268cdc8ecbdaab2e494319475ca1726f9abdefb5ebda06535"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_03.zip",
        "originals/Kumbralo/41996.webp",
        95590,
        "3eee059988ac49f3a4ca11a4081832f6679cb5ec00451f03993cd89f27b242e0"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_04.zip",
        "originals/Kumbralo/41998.webp",
        71794,
        "54431e2b7ab4cd2d1da35fe285a4db7ef7a2d9a0cf516852cce0a3b4c0d9f443"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_02.zip",
        "originals/ZulKari/41976.webp",
        96020,
        "5833f03f7752c621b0f9183158063e4219b3c9e78c383acb9c6ec69e52cf9d2f"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_02.zip",
        "originals/ZulKari/41969.webp",
        58098,
        "47dbc0692b7b27526e278fec22d12b4daf39b9d283aeb4336152493a05e08219"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_05.zip",
        "originals/Tidebreaker/42027.webp",
        151104,
        "837e5ff994a5c787d2a74985662014ca8b8cf28e1494bf98aab4f29dd56da3dd"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_05.zip",
        "originals/Tidebreaker/42029.webp",
        72196,
        "7d96cf27f54ff46cc7d806b7c7ea731bacab3dfd3ac2e19a21f05b4a020ff9e4"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_05.zip",
        "originals/Tidebreaker/42025.webp",
        265574,
        "db05604c5f28273ce65151237a5fe6794a76f0916619363d9da2b73fea8e0849"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_02.zip",
        "originals/K.R.A.I.T.O.R/41513.webp",
        90448,
        "d1df2d31341813ac4c68b6cad0e6f63ed6be87bd12f27897a1721e7170685287"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_02.zip",
        "originals/K.R.A.I.T.O.R/41511.webp",
        49474,
        "a889004338023da1995a78ea7357d3d7fe4d60160747422270555c6f6432a2da"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_02.zip",
        "originals/K.R.A.I.T.O.R/41509.webp",
        56490,
        "f7ec475ae00a14e569309cc098e30df40abf38559cb635772a01e0fc05080271"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_02.zip",
        "originals/K.R.A.I.T.O.R/41507.webp",
        43210,
        "9f4de87b84ec14288e251cf380d83dd51ccf5e5bc23f0da44b463848d3f96198"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_02.zip",
        "originals/K.R.A.I.T.O.R/41505.webp",
        67962,
        "9849f266408ac6b7bec4ec2a94f3bc13591e3d490259d8297f884074853b3933"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_04.zip",
        "originals/MAWBROOD/42023.webp",
        282742,
        "3278ea992b465842c3076578f69a00f5f7c8dda7d080c1a65f1e977c4460d062"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_01.zip",
        "originals/Dreadhull/41516.webp",
        105908,
        "7fcd7159eac969355875358ea68c576038f2c8d9697c284702dace0ce7586bd4"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_01.zip",
        "originals/Dreadhull/41518.webp",
        63608,
        "3023f8195408776e96c257b782f5a863217a0bb6448384ae9971570dae65fda2"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_01.zip",
        "originals/Dreadhull/41520.webp",
        85888,
        "072c0a9bfa6e852e1e3ded8a317863b135fa26cfe113424c78d140c0791ab5d9"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_01.zip",
        "originals/Dreadhull/41522.webp",
        61534,
        "186bfff9207eeadefca54b64b1885420eb195b89da65efb959f83d85d6d726f7"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_01.zip",
        "originals/Dreadhull/41524.webp",
        152402,
        "34a31f7c6dce8505c6940219d490c29b19c17d217e4e81e15ca646908b07f4da"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_02.zip",
        "originals/Dreadhull/41526.webp",
        74370,
        "46ae3f93ba060f930fc36511b9768951048d75e19c764db7447745aa8ecb7c03"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_05.zip",
        "originals/Jesterlock/42015.webp",
        63384,
        "37cda9268a68babefe1aea967d0af9cec392824348cedc79bdb4552dd98fff94"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_06.zip",
        "originals/Jesterlock/42018.webp",
        92344,
        "24eba3df1363651ae786b73879dab949ea30bee83a586aa547c8b4660d3900d8"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_06.zip",
        "originals/Jesterlock/41993.webp",
        369564,
        "5f3915e9c5e834ea5e1d40d648ee92f73ed084c7b23c689056081eb83e4a74ea"
    ],
    [
        "evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_03.zip",
        "originals/ZulKari/41945.webp",
        377362,
        "b937508ab8d3f354a97d3f890f30bf4b411eb46c9f16d5f998b6b06c83eef41d"
    ]
]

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
    # Latest owner-approved order and original evidence bytes, independent of the poster.
    order_src = r.get("order_source") or {}
    if (order_src.get("repo_path") != ORDER_SOURCE or order_src.get("sha256") != ORDER_SHA
            or order_src.get("bytes") != ORDER_BYTES or order_src.get("archive_state") != "EXACT_ORIGINAL_GIT_ARCHIVED"
            or [x.get("whiteboard_label") for x in rows] != WHITEBOARD_LABELS
            or lc.get("order_source_path") != ORDER_SOURCE or lc.get("order_source_sha256") != ORDER_SHA):
        errors.append("Whiteboard order source metadata drift")
    def verified_bytes(rel, size, sha):
        f = root / rel
        if f.is_symlink() or not f.resolve().is_relative_to(root):
            raise ValueError("unsafe reference")
        data = f.read_bytes()
        if len(data) != size or hashlib.sha256(data).hexdigest() != sha:
            raise ValueError("source checksum mismatch")
        return data
    try:
        raw = verified_bytes(ORDER_SOURCE, ORDER_BYTES, ORDER_SHA)
        if raw[:4] != b"RIFF" or raw[8:12] != b"WEBP":
            raise ValueError("unexpected original format")
    except (OSError, ValueError):
        errors.append("Whiteboard original missing or changed")
    for rel, size, sha in ARCHIVE_PINS:
        try:
            verified_bytes(rel, size, sha)
            with zipfile.ZipFile(root / rel) as archive:
                for ar, member, member_size, member_sha in MEMBER_PINS:
                    if ar != rel:
                        continue
                    raw = archive.read(member)
                    if len(raw) != member_size or hashlib.sha256(raw).hexdigest() != member_sha:
                        errors.append("Original archive member drift: " + member)
        except (OSError, ValueError, KeyError, zipfile.BadZipFile):
            errors.append("Original reference archive missing or changed: " + rel)
    ds = load(DOSSIER)
    models = ds.get("characters", [])
    if (ds.get("record_id") != LOCK_ID or not isinstance(models, list) or not all(isinstance(x, dict) for x in models)
            or [(x.get("slot"), x.get("name"), x.get("asset_id"), x.get("role"), x.get("design_anchors")) for x in models]
            != [(x.get("slot"), x.get("name"), x.get("asset_id"), "tank", x.get("design_anchors")) for x in rows]
            or lc.get("model_dossier_path") != DOSSIER):
        errors.append("Tank model dossier roster/identity drift")
    return errors

if __name__ == "__main__":
    errors = check()
    if errors:
        for e in errors:
            print("FAIL:", e, file=sys.stderr)
        sys.exit(1)
    print("PASS: exact ten tanks, owner-only change policy and original poster, whiteboard and evidence archives SHA-256; SOURCE ONLY")
