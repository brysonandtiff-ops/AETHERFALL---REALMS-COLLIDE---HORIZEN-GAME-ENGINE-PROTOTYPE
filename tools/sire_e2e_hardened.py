#!/usr/bin/env python3
"""S.I.R.E. isolated E2E security and render verifier.

This is a hardened integration module derived from the user's E2E specification,
not a claim that an external reviewer approved anything or a phone was operated.
No remote command is executed without an injected, explicit allowlisted executor.
"""
from __future__ import annotations

import base64
import hashlib
import hmac
import json
import os
import re
import sqlite3
import struct
import subprocess
import time
import zlib
from pathlib import Path
from typing import Any, Callable

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey

SHA40 = re.compile(r"^[0-9a-f]{40}$")
IDENT = re.compile(r"^[A-Za-z0-9._:-]{3,64}$")
NONCE = re.compile(r"^[A-Za-z0-9._:-]{12,128}$")
MAX_CLOCK_SKEW = 60
ALLOWED_COMMANDS = frozenset({"DISPATCH_BUILD", "VERIFY_BUILD", "OPEN_GAME"})


def canonical_json(value: Any) -> bytes:
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False,
                      allow_nan=False).encode("utf-8")


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_file(path: Path) -> str:
    with path.open("rb") as file:
        digest = hashlib.sha256()
        for chunk in iter(lambda: file.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def hmac_secret() -> bytes:
    value = os.environ.get("SIRE_HMAC_SECRET")
    if value is None or len(value.encode("utf-8")) < 32:
        raise RuntimeError("FAIL-CLOSED: SIRE_HMAC_SECRET requires at least 32 UTF-8 bytes")
    return value.encode("utf-8")


def sign_receipt(secret: bytes, body: dict[str, Any]) -> dict[str, Any]:
    if len(secret) < 32:
        raise ValueError("HMAC secret too short")
    return {**body, "hmac_sha256": hmac.new(secret, canonical_json(body), hashlib.sha256).hexdigest()}


def verify_receipt(secret: bytes, receipt: dict[str, Any]) -> None:
    if len(secret) < 32:
        raise ValueError("HMAC secret too short")
    expected = receipt.get("hmac_sha256", "")
    if not isinstance(expected, str) or len(expected) != 64:
        raise PermissionError("Missing receipt HMAC")
    body = {k: v for k, v in receipt.items() if k != "hmac_sha256"}
    actual = hmac.new(secret, canonical_json(body), hashlib.sha256).hexdigest()
    if not hmac.compare_digest(actual, expected):
        raise PermissionError("FAIL-CLOSED: Receipt HMAC mismatch")


def parse_public_key(b64: str) -> Ed25519PublicKey:
    key = base64.b64decode(b64, validate=True)
    if len(key) != 32:
        raise ValueError("Ed25519 public key must be 32 bytes")
    return Ed25519PublicKey.from_public_bytes(key)


def verify_ed25519(pub_b64: str, sig_b64: str, msg: bytes) -> None:
    try:
        signature = base64.b64decode(sig_b64, validate=True)
        if len(signature) != 64:
            raise ValueError("Bad Ed25519 signature length")
        parse_public_key(pub_b64).verify(signature, msg)
    except (InvalidSignature, ValueError) as exc:
        raise PermissionError("FAIL-CLOSED: Ed25519 signature rejected") from exc


def create_db(path: Path) -> sqlite3.Connection:
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.is_symlink():
        raise PermissionError("Refuse symlink-backed state DB")
    conn = sqlite3.connect(str(path), timeout=12, isolation_level=None)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys=ON")
    conn.execute("PRAGMA journal_mode=WAL")
    conn.execute("PRAGMA synchronous=FULL")
    conn.execute("PRAGMA busy_timeout=10000")
    conn.executescript("""
      CREATE TABLE IF NOT EXISTS staging_reviews(
        commit_sha TEXT PRIMARY KEY,author_id TEXT NOT NULL,reviewer_id TEXT NOT NULL,
        pubkey_b64 TEXT NOT NULL,sig_b64 TEXT NOT NULL,reviewed_at INTEGER NOT NULL);
      CREATE TABLE IF NOT EXISTS pairing_challenges(
        digest TEXT PRIMARY KEY,device TEXT NOT NULL,expires INTEGER NOT NULL,used INTEGER NOT NULL DEFAULT 0);
      CREATE TABLE IF NOT EXISTS paired_devices(
        device TEXT PRIMARY KEY,pubkey_b64 TEXT NOT NULL,paired_at INTEGER NOT NULL,revoked INTEGER NOT NULL DEFAULT 0);
      CREATE TABLE IF NOT EXISTS nonces(
        device TEXT NOT NULL,nonce TEXT NOT NULL,expires INTEGER NOT NULL,PRIMARY KEY(device,nonce));
      CREATE TABLE IF NOT EXISTS jobs(
        job_id TEXT PRIMARY KEY,commit_sha TEXT NOT NULL,state TEXT NOT NULL,
        fencing_token INTEGER NOT NULL DEFAULT 0,lease_owner TEXT,lease_expires INTEGER NOT NULL DEFAULT 0,
        checkpoint_json TEXT NOT NULL DEFAULT '{}',evidence_json TEXT);
      CREATE TABLE IF NOT EXISTS job_reviews(
        job_id TEXT PRIMARY KEY,
        commit_sha TEXT NOT NULL,
        reviewer_id TEXT NOT NULL,
        reviewer_sig_b64 TEXT NOT NULL,
        module_sha256 TEXT NOT NULL,
        test_sha256 TEXT NOT NULL,
        FOREIGN KEY (job_id) REFERENCES jobs(job_id));
    """)
    if os.name == "posix":
        os.chmod(path, 0o600)
    return conn


def register_independent_review(conn: sqlite3.Connection, *, commit: str, author: str,
                                reviewer: str, signature: str, trusted_reviewer_public_key: str,
                                trusted_reviewer_id: str, now: int | None = None) -> None:
    """Trusted key must originate OUTSIDE this service, not from an untrusted registration endpoint."""
    if not SHA40.fullmatch(commit):
        raise ValueError("Invalid commit SHA")
    if reviewer != trusted_reviewer_id or reviewer.casefold() == author.casefold():
        raise PermissionError("FAIL-CLOSED: untrusted or self reviewer")
    message = f"APPROVE_STAGING|{commit}|{author}|{reviewer}".encode()
    verify_ed25519(trusted_reviewer_public_key, signature, message)
    conn.execute("BEGIN IMMEDIATE")
    try:
        conn.execute("INSERT OR REPLACE INTO staging_reviews VALUES (?,?,?,?,?,?)",
                     (commit, author, reviewer, trusted_reviewer_public_key, signature,
                      int(time.time()) if now is None else now))
        conn.execute("COMMIT")
    except BaseException:
        if conn.in_transaction: conn.execute("ROLLBACK")
        raise


def check_staging(conn: sqlite3.Connection, commit: str, *, trusted_reviewer_public_key: str,
                  trusted_reviewer_id: str) -> None:
    row = conn.execute("SELECT * FROM staging_reviews WHERE commit_sha=?", (commit,)).fetchone()
    if not row or row["reviewer_id"] != trusted_reviewer_id or row["pubkey_b64"] != trusted_reviewer_public_key:
        raise PermissionError("FAIL-CLOSED: staging has no trusted independent review")
    if row["author_id"].casefold() == row["reviewer_id"].casefold():
        raise PermissionError("FAIL-CLOSED: staging self approval")
    verify_ed25519(row["pubkey_b64"], row["sig_b64"],
                   f"APPROVE_STAGING|{commit}|{row['author_id']}|{row['reviewer_id']}".encode())


def create_pairing_challenge(conn: sqlite3.Connection, device: str, ttl: int = 120,
                             now: int | None = None) -> str:
    if not IDENT.fullmatch(device) or not 1 <= ttl <= 600:
        raise ValueError("Invalid pairing device or TTL")
    import secrets
    token = secrets.token_urlsafe(32)
    deadline = (int(time.time()) if now is None else now) + ttl
    conn.execute("INSERT INTO pairing_challenges VALUES (?,?,?,0)", (sha256(token.encode()), device, deadline))
    return token


def pair_phone(conn: sqlite3.Connection, device: str, token: str, pubkey_b64: str,
               signature_b64: str, now: int | None = None) -> None:
    if not IDENT.fullmatch(device):
        raise ValueError("Invalid device")
    verify_ed25519(pubkey_b64, signature_b64, f"PAIR_BIND|{token}|{device}".encode())
    now = int(time.time()) if now is None else now
    conn.execute("BEGIN IMMEDIATE")
    try:
        cur = conn.execute("UPDATE pairing_challenges SET used=1 WHERE digest=? AND device=? AND used=0 AND expires>=?",
                           (sha256(token.encode()), device, now))
        if cur.rowcount != 1:
            raise PermissionError("FAIL-CLOSED: invalid, expired or replayed pairing")
        existing = conn.execute("SELECT pubkey_b64,revoked FROM paired_devices WHERE device=?", (device,)).fetchone()
        if existing and (existing["revoked"] or existing["pubkey_b64"] != pubkey_b64):
            raise PermissionError("FAIL-CLOSED: rekey/revocation needs explicit separately authorised rotation")
        conn.execute("INSERT OR IGNORE INTO paired_devices VALUES (?,?,?,0)", (device, pubkey_b64, now))
        conn.execute("COMMIT")
    except BaseException:
        if conn.in_transaction: conn.execute("ROLLBACK")
        raise


def command_signing_input(envelope: dict[str, Any]) -> bytes:
    digest = sha256(canonical_json(envelope["payload"]))
    return (f"SIRE_CMD_V2|{envelope['device_id']}|{envelope['timestamp']}|{envelope['nonce']}|"
            f"{envelope['commit_sha']}|{envelope['action']}|{digest}").encode()


def verify_remote_command(conn: sqlite3.Connection, envelope: dict[str, Any], *,
                          trusted_reviewer_public_key: str, trusted_reviewer_id: str,
                          secret: bytes, now: int | None = None) -> dict[str, Any]:
    """Verifies and burns nonce. Does NOT send a command or claim an action executed."""
    required = {"device_id", "timestamp", "nonce", "commit_sha", "action", "payload", "signature_b64"}
    if set(envelope) != required:
        raise ValueError("Command envelope must contain exactly the documented fields")
    device, nonce, commit, action = (envelope[k] for k in ("device_id", "nonce", "commit_sha", "action"))
    if not all(isinstance(x, str) for x in (device, nonce, commit, action)):
        raise ValueError("Malformed command fields")
    if not IDENT.fullmatch(device) or not NONCE.fullmatch(nonce) or not SHA40.fullmatch(commit):
        raise PermissionError("FAIL-CLOSED: invalid device, nonce or commit")
    if action not in ALLOWED_COMMANDS:
        raise PermissionError("FAIL-CLOSED: action is not allowlisted")
    if not isinstance(envelope["timestamp"], int) or isinstance(envelope["timestamp"], bool):
        raise PermissionError("FAIL-CLOSED: noninteger timestamp")
    if not isinstance(envelope["payload"], dict) or len(canonical_json(envelope["payload"])) > 8192:
        raise ValueError("Invalid or oversized command payload")
    now = int(time.time()) if now is None else now
    if abs(now-envelope["timestamp"]) > MAX_CLOCK_SKEW:
        raise PermissionError("FAIL-CLOSED: clock skew")
    check_staging(conn, commit, trusted_reviewer_public_key=trusted_reviewer_public_key,
                  trusted_reviewer_id=trusted_reviewer_id)
    row = conn.execute("SELECT * FROM paired_devices WHERE device=?", (device,)).fetchone()
    if not row or row["revoked"]:
        raise PermissionError("FAIL-CLOSED: unknown or revoked device")
    signed_input = command_signing_input(envelope)
    verify_ed25519(row["pubkey_b64"], envelope["signature_b64"], signed_input)
    conn.execute("BEGIN IMMEDIATE")
    try:
        conn.execute("DELETE FROM nonces WHERE expires<?", (now,))
        conn.execute("INSERT INTO nonces VALUES (?,?,?)", (device, nonce, now+240))
        conn.execute("COMMIT")
    except sqlite3.IntegrityError as exc:
        conn.execute("ROLLBACK")
        raise PermissionError("FAIL-CLOSED: replayed nonce") from exc
    except BaseException:
        if conn.in_transaction: conn.execute("ROLLBACK")
        raise
    return sign_receipt(secret, {"schema": "sire.remote_command_receipt.v3",
                                 "device_id": device, "commit_sha": commit, "action": action,
                                 "nonce": nonce, "command_digest": sha256(signed_input),
                                 "verified_at": now, "status": "VERIFIED_NOT_EXECUTED"})


def dispatch_verified_command(verified_receipt: dict[str, Any], secret: bytes,
                              executor: Callable[[str, dict[str, Any]], Any] | None,
                              action: str, payload: dict[str, Any]) -> Any:
    """Must pass a separately authorized executor; caller must bind payload digest independently."""
    verify_receipt(secret, verified_receipt)
    if executor is None:
        raise PermissionError("FAIL-CLOSED: no authorized remote executor connected")
    if action not in ALLOWED_COMMANDS or action != verified_receipt["action"]:
        raise PermissionError("FAIL-CLOSED: action mismatch")
    raise NotImplementedError("Remote transport not integrated: authenticated envelope-to-executor binding required")


def job_review_message(commit: str, job_id: str, spec: dict[str, Any]) -> bytes:
    """Domain-separated canonical approval of ONE job at ONE Git commit."""
    if not SHA40.fullmatch(commit) or not IDENT.fullmatch(job_id):
        raise ValueError("Invalid commit or job identity")
    if not isinstance(spec, dict) or set(spec) != {"module_sha256", "test_sha256"} or any(
        not isinstance(spec[k], str) or re.fullmatch(r"[0-9a-f]{64}", spec[k]) is None
        for k in ("module_sha256", "test_sha256")
    ):
        raise ValueError("FAIL-CLOSED: job spec requires exact SHA-256 source hashes")
    return b"SIRE_JOB_APPROVAL_V1\x00" + canonical_json(
        {"commit_sha": commit, "job_id": job_id,
         "source": {"module_sha256": spec["module_sha256"],
                    "test_sha256": spec["test_sha256"]}}
    )


def verify_approved_job(conn: sqlite3.Connection, job_id: str) -> dict[str, Any]:
    """Re-verify the staged reviewer and separately signed job before any execution."""
    row = conn.execute(
        "SELECT jobs.commit_sha, jobs.checkpoint_json, job_reviews.commit_sha AS review_commit, "
        "job_reviews.reviewer_id, job_reviews.reviewer_sig_b64, "
        "job_reviews.module_sha256, job_reviews.test_sha256 "
        "FROM jobs JOIN job_reviews ON job_reviews.job_id=jobs.job_id WHERE jobs.job_id=?",
        (job_id,),
    ).fetchone()
    if row is None:
        raise PermissionError("FAIL-CLOSED: missing independent job approval")
    staging = conn.execute(
        "SELECT author_id, reviewer_id, pubkey_b64, sig_b64 FROM staging_reviews WHERE commit_sha=?",
        (row["commit_sha"],),
    ).fetchone()
    if staging is None or staging["reviewer_id"] != row["reviewer_id"]:
        raise PermissionError("FAIL-CLOSED: job reviewer not trusted for staged commit")
    if staging["reviewer_id"].casefold() == staging["author_id"].casefold():
        raise PermissionError("FAIL-CLOSED: self approval")
    verify_ed25519(staging["pubkey_b64"], staging["sig_b64"],
                   f"APPROVE_STAGING|{row['commit_sha']}|{staging['author_id']}|{staging['reviewer_id']}".encode())
    if row["review_commit"] != row["commit_sha"]:
        raise PermissionError("FAIL-CLOSED: job approval commit mismatch")
    spec = {"module_sha256": row["module_sha256"], "test_sha256": row["test_sha256"]}
    checkpoint = json.loads(row["checkpoint_json"])
    if checkpoint.get("approved_source") != spec:
        raise PermissionError("FAIL-CLOSED: independent job approval source mismatch")
    verify_ed25519(staging["pubkey_b64"], row["reviewer_sig_b64"],
                   job_review_message(row["commit_sha"], job_id, spec))
    return spec


def enqueue_job(conn: sqlite3.Connection, job_id: str, commit: str, spec: dict[str, Any], *,
                trusted_reviewer_public_key: str, trusted_reviewer_id: str,
                job_approval_signature: str = "") -> None:
    """Require separate Ed25519 job-spec signature, in addition to staged commit review."""
    check_staging(conn, commit, trusted_reviewer_public_key=trusted_reviewer_public_key,
                  trusted_reviewer_id=trusted_reviewer_id)
    message = job_review_message(commit, job_id, spec)
    if not job_approval_signature:
        raise PermissionError("FAIL-CLOSED: missing independent job approval signature")
    verify_ed25519(trusted_reviewer_public_key, job_approval_signature, message)
    bound = {"approved_source": {"module_sha256": spec["module_sha256"],
                                  "test_sha256": spec["test_sha256"]}}
    conn.execute("BEGIN IMMEDIATE")
    try:
        conn.execute(
            "INSERT INTO jobs(job_id,commit_sha,state,checkpoint_json) VALUES (?,?,'QUEUED',?)",
            (job_id, commit, canonical_json(bound).decode("utf-8")),
        )
        conn.execute(
            "INSERT INTO job_reviews VALUES (?,?,?,?,?,?)",
            (job_id, commit, trusted_reviewer_id, job_approval_signature,
             spec["module_sha256"], spec["test_sha256"]),
        )
        conn.execute("COMMIT")
    except BaseException:
        if conn.in_transaction: conn.execute("ROLLBACK")
        raise

def claim_job(conn: sqlite3.Connection, worker: str, lease_seconds: int = 5,
              now: int | None = None) -> dict[str, Any] | None:
    if not IDENT.fullmatch(worker) or not 1 <= lease_seconds <= 3600:
        raise ValueError("Invalid worker/lease")
    now = int(time.time()) if now is None else now
    conn.execute("BEGIN IMMEDIATE")
    try:
        row = conn.execute("SELECT * FROM jobs WHERE state NOT IN ('PROVEN','QUARANTINED') "
                           "AND lease_expires<=? ORDER BY rowid LIMIT 1", (now,)).fetchone()
        if not row:
            conn.execute("COMMIT")
            return None
        token = row["fencing_token"] + 1
        updated = conn.execute("UPDATE jobs SET fencing_token=?,lease_owner=?,lease_expires=?,state='LEASED' "
                               "WHERE job_id=? AND fencing_token=?", (token, worker, now+lease_seconds,
                                                                       row["job_id"], row["fencing_token"]))
        if updated.rowcount != 1:
            raise PermissionError("Lease fencing failure")
        conn.execute("COMMIT")
        return {"job_id": row["job_id"], "fencing_token": token, "worker": worker}
    except BaseException:
        if conn.in_transaction: conn.execute("ROLLBACK")
        raise


def fenced_update(conn: sqlite3.Connection, job_id: str, worker: str, token: int,
                  checkpoint: dict[str, Any], *, state: str = "PATCHED", now: int | None = None) -> None:
    if state not in {"PATCHED", "TESTED", "QUARANTINED", "PROVEN"}:
        raise ValueError("Invalid state")
    now = int(time.time()) if now is None else now
    conn.execute("BEGIN IMMEDIATE")
    try:
        row = conn.execute("SELECT checkpoint_json FROM jobs WHERE job_id=?", (job_id,)).fetchone()
        if not row:
            raise PermissionError("FAIL-CLOSED: missing source job spec")
        bound = json.loads(row["checkpoint_json"]).get("approved_source")
        if not isinstance(bound, dict) or set(bound) != {"module_sha256", "test_sha256"}:
            raise PermissionError("FAIL-CLOSED: missing approved source spec")
        if "approved_source" in checkpoint and checkpoint["approved_source"] != bound:
            raise PermissionError("FAIL-CLOSED: approved source spec cannot be replaced")
        checkpoint = {**checkpoint, "approved_source": bound}
        result = conn.execute("UPDATE jobs SET checkpoint_json=?,state=? WHERE job_id=? "
                              "AND lease_owner=? AND fencing_token=? AND lease_expires>? AND state NOT IN ('PROVEN','QUARANTINED')",
                              (canonical_json(checkpoint).decode(), state, job_id, worker, token, now))
        if result.rowcount != 1:
            raise PermissionError("FAIL-CLOSED: stale fencing token, expired lease, or final state")
        conn.execute("COMMIT")
    except BaseException:
        if conn.in_transaction: conn.execute("ROLLBACK")
        raise


def write_valid_glb(path: Path) -> str:
    """Real glTF 2.0 tetrahedron; a test fixture, never a game environment asset."""
    vertices = struct.pack("<12f", 0, 1.1, 0, -0.9, -0.5, 0.8, 0.9, -0.5, 0.8, 0, -0.5, -0.9)
    indices = struct.pack("<12H", 0, 1, 2, 0, 2, 3, 0, 3, 1, 1, 3, 2)
    binary = vertices + indices
    binary += bytes((-len(binary)) % 4)
    spec = {"asset": {"version": "2.0", "generator": "SIRE isolated test fixture"},
            "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": "VerificationTetra", "mesh": 0}],
            "meshes": [{"primitives": [{"attributes": {"POSITION": 0}, "indices": 1}]}],
            "buffers": [{"byteLength": len(binary)}],
            "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": len(vertices), "target": 34962},
                            {"buffer": 0, "byteOffset": len(vertices), "byteLength": len(indices), "target": 34963}],
            "accessors": [{"bufferView": 0, "componentType": 5126, "count": 4, "type": "VEC3",
                           "min": [-.9, -.5, -.9], "max": [.9, 1.1, .8]},
                          {"bufferView": 1, "componentType": 5123, "count": 12, "type": "SCALAR"}]}
    raw = json.dumps(spec, separators=(",", ":")).encode()
    raw += b" " * ((-len(raw)) % 4)
    data = struct.pack("<III", 0x46546C67, 2, 12+8+len(raw)+8+len(binary))
    data += struct.pack("<II", len(raw), 0x4E4F534A)+raw
    data += struct.pack("<II", len(binary), 0x004E4942)+binary
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    return sha256_file(path)


def inspect_png(path: Path) -> dict[str, Any]:
    """Validate PNG CRC and actual pixels. Never claim this proves the correct scene alone."""
    from PIL import Image, ImageStat
    with Image.open(path) as im:
        im.verify()
    with Image.open(path) as im:
        if im.width < 64 or im.height < 64:
            raise ValueError("Insufficient image dimensions")
        image = im.convert("RGB")
        stats = ImageStat.Stat(image)
        if max(stats.stddev) < 7:
            raise ValueError("FAIL-CLOSED: nearly blank image")
        return {"width": image.width, "height": image.height,
                "stddev_rgb": [round(x, 3) for x in stats.stddev],
                "sha256": sha256_file(path), "meaning": "PIXELS_NONUNIFORM_ONLY"}


def execute_native_godot(godot_bin: str, script: Path, project: Path, *,
                         timeout: int = 90, env: dict[str, str] | None = None) -> subprocess.CompletedProcess[str]:
    if not Path(godot_bin).is_file() or not script.is_file() or not project.is_dir():
        raise FileNotFoundError("Missing Godot, script or project")
    args = [godot_bin, "--headless", "--path", str(project), "--script", str(script)]
    done = subprocess.run(args, capture_output=True, text=True, timeout=timeout, env=env)
    if done.returncode != 0 or any(k in done.stdout+done.stderr for k in ("SCRIPT ERROR:", "ERROR:")):
        raise RuntimeError(f"Godot test failed: {done.returncode}\n{done.stdout[-3000:]}\n{done.stderr[-3000:]}")
    return done


def sign_reopen_bundle(secret: bytes, *, glb: Path, png: Path, video: Path,
                       state: dict[str, Any]) -> dict[str, Any]:
    return sign_receipt(secret, {"schema": "sire.local_reopen_bundle.v3",
                                 "glb_sha256": sha256_file(glb), "png_sha256": sha256_file(png),
                                 "video_sha256": sha256_file(video), "state": state,
                                 "status": "LOCAL_STATE_ATTESTATION_ONLY"})


def verify_local_reopen(secret: bytes, bundle: dict[str, Any]) -> dict[str, Any]:
    verify_receipt(secret, bundle)
    return {"local_bundle_valid": True, "physical_phone_reopened": False,
            "explanation": "No device renderer or user interaction executed by this function"}


def execute_fenced_test_job(conn: sqlite3.Connection, claim: dict[str, Any], workspace: Path,
                            *, module_source: str, test_source: str, secret: bytes,
                            test_timeout: int = 30) -> dict[str, Any]:
    """Local demonstration of fencing and pytest execution, NOT an OS sandbox.

    Caller supplies a trusted spec; test code can execute as the current user.
    Do not run user-supplied, network-sourced or tenant code without a sandbox.
    """
    import sys
    if not 1 <= test_timeout <= 120:
        raise ValueError("Invalid test timeout")
    job_id, token, worker = claim["job_id"], claim["fencing_token"], claim["worker"]
    if not IDENT.fullmatch(job_id) or not IDENT.fullmatch(worker):
        raise ValueError("Invalid job identifiers")
    # Fetch binding from the trusted database (never from worker-supplied arguments).
    # Verify before writing even a single untrusted module byte to a workspace.
    row = conn.execute(
        "SELECT checkpoint_json,commit_sha,state,lease_owner,fencing_token,lease_expires "
        "FROM jobs WHERE job_id=?", (job_id,)
    ).fetchone()
    if not row or row["state"] != "LEASED" or row["lease_owner"] != worker or (
        row["fencing_token"] != token or row["lease_expires"] <= int(time.time())
    ):
        raise PermissionError("FAIL-CLOSED: lease missing or stale before source validation")
    approved_job_spec = verify_approved_job(conn, job_id)
    checkpoint_before = json.loads(row["checkpoint_json"])
    approved = checkpoint_before.get("approved_source")
    if approved != approved_job_spec:
        raise PermissionError("FAIL-CLOSED: approved job source drift")
    supplied = {"module_sha256": sha256(module_source.encode("utf-8")),
                "test_sha256": sha256(test_source.encode("utf-8"))}
    if not isinstance(approved, dict) or set(approved) != set(supplied) or any(
        not isinstance(approved[key], str) or not hmac.compare_digest(approved[key], supplied[key])
        for key in supplied
    ):
        raise PermissionError("FAIL-CLOSED: source spec hash mismatch; refused execution")
    scope = workspace / job_id / f"attempt_{token}"
    scope.mkdir(parents=True, exist_ok=False)
    module_file = scope / "kinetic_wall_bounce.py"
    test_file = scope / "test_kinetic_wall_bounce.py"
    for path, value in ((module_file, module_source), (test_file, test_source)):
        if path.exists() or path.is_symlink():
            raise PermissionError("Unexpected prior workspace file")
        with path.open("xb") as f:
            data = value.encode("utf-8")
            f.write(data)
            f.flush()
            os.fsync(f.fileno())
    checkpoint = {"approved_source": approved,
                  "module_sha256": sha256_file(module_file), "test_sha256": sha256_file(test_file),
                  "workspace": str(scope)}
    fenced_update(conn, job_id, worker, token, checkpoint, state="PATCHED")
    local_env = {"PATH": os.environ.get("PATH", ""), "HOME": str(scope),
                 "PYTHONDONTWRITEBYTECODE": "1", "PYTEST_DISABLE_PLUGIN_AUTOLOAD": "1",
                 "PYTHONPATH": str(scope)}
    proc = subprocess.run([sys.executable, "-m", "pytest", "-q", "--tb=short", test_file.name],
                          cwd=scope, env=local_env, capture_output=True, text=True,
                          timeout=test_timeout)
    if sha256_file(module_file) != checkpoint["module_sha256"] or sha256_file(test_file) != checkpoint["test_sha256"]:
        raise PermissionError("FAIL-CLOSED: file digest changed during pytest")
    if proc.returncode:
        fenced_update(conn, job_id, worker, token, {**checkpoint, "result": "PYTEST_FAILED"},
                      state="QUARANTINED")
        raise RuntimeError("Pytest failed: " + (proc.stdout + proc.stderr)[-1500:])
    row = conn.execute("SELECT commit_sha FROM jobs WHERE job_id=?", (job_id,)).fetchone()
    if row is None:
        raise PermissionError("Missing job")
    evidence = sign_receipt(secret, {"schema": "sire.worker_test_receipt.v3",
                                      "job_id": job_id, "commit_sha": row["commit_sha"],
                                      "fencing_token": token, "worker": worker,
                                      "module_sha256": checkpoint["module_sha256"],
                                      "test_sha256": checkpoint["test_sha256"],
                                      "test_summary": proc.stdout.strip(),
                                      "status": "LOCAL_PYTEST_NOT_OS_SANDBOX"})
    fenced_update(conn, job_id, worker, token, {**checkpoint, "receipt": evidence}, state="PROVEN")
    return evidence

# Native Godot headless validates geometry import, not a visible frame.
GODOT_GLB_CHECK = '''extends SceneTree
func _initialize() -> void:
    call_deferred("verify")
func verify() -> void:
    var source: String = OS.get_environment("SIRE_GLB_PATH")
    var document := GLTFDocument.new()
    var state := GLTFState.new()
    var error: Error = document.append_from_file(source,state)
    if error != OK:
        push_error("GLB import failed: "+str(error))
        quit(1)
        return
    var scene: Node = document.generate_scene(state)
    if scene == null or scene.get_child_count() == 0:
        push_error("GLB generated empty scene")
        quit(2)
        return
    var models: int = 0
    var pending: Array[Node] = [scene]
    while pending.size() > 0:
        var item: Node = pending.pop_back()
        if item is MeshInstance3D and item.mesh != null:
            models += 1
        for child in item.get_children(): pending.push_back(child)
    if models < 1:
        push_error("GLB has no actual MeshInstance3D")
        quit(3)
        return
    print("SIRE_NATIVE_GLB_IMPORT_PASS meshes=",models)
    scene.free()
    state = null
    document = null
    await process_frame
    quit(0)
'''


def verify_glb_native(godot_binary: str, glb: Path, target_dir: Path) -> dict[str, Any]:
    """Run the genuine native Godot parser, never claim a rendered frame."""
    if not glb.is_file():
        raise FileNotFoundError(glb)
    target_dir.mkdir(parents=True, exist_ok=True)
    scene = target_dir / "sire_glb_import.gd"
    scene.write_text(GODOT_GLB_CHECK, encoding="utf-8")
    (target_dir / "project.godot").write_text('config_version=5\n[application]\nconfig/name="SIRE GLB Native Test"\n',
                                               encoding="utf-8")
    env = {**os.environ, "SIRE_GLB_PATH": str(glb.resolve())}
    report = execute_native_godot(godot_binary, scene, target_dir, env=env)
    if "SIRE_NATIVE_GLB_IMPORT_PASS" not in report.stdout:
        raise RuntimeError("Native Godot did not emit GLB pass marker")
    return {"native_glb_import": True, "engine": report.stdout.splitlines()[0],
            "glb_sha256": sha256_file(glb), "visual_rendered": False}


def verify_known_render_evidence(png: Path, mp4: Path) -> dict[str, Any]:
    """Checks existing, separately sourced render evidence; no fake render is generated."""
    if not mp4.is_file() or mp4.stat().st_size < 4096:
        raise ValueError("Missing or truncated MP4")
    import shutil
    ffprobe = shutil.which("ffprobe")
    if ffprobe is None:
        raise RuntimeError("ffprobe unavailable; cannot verify actual video codec")
    report = subprocess.run([ffprobe, "-v", "error", "-show_entries",
                             "stream=codec_name,width,height,nb_frames,duration", "-of", "json", str(mp4)],
                            capture_output=True, text=True, timeout=20, check=True)
    streams = json.loads(report.stdout).get("streams", [])
    videos = [stream for stream in streams if stream.get("codec_name") in {"h264", "vp9", "av1"}]
    if not videos or int(videos[0].get("width", 0)) < 64:
        raise RuntimeError("No valid video stream")
    return {"png": inspect_png(png), "mp4_sha256": sha256_file(mp4),
            "stream": videos[0], "source_identity": "UNVERIFIED_BY_PIXEL_AUDIT",
            "physical_device": False}
