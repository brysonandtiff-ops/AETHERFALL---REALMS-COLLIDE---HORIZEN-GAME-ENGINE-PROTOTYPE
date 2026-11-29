"""Fail-closed binding: accepted job specs must match exactly what the worker executes."""
import base64
from pathlib import Path

import pytest
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from tools import sire_e2e_hardened as sire

COMMIT = "209a816ba1e27e9e50ec9fd6c3c9f2a905e39663"
SECRET = bytes(range(32))
SOURCE = "def secure_add(v):\n    return v+1\n"
TEST = "from kinetic_wall_bounce import secure_add\ndef test_add():\n    assert secure_add(1)==2\n"

def bound_station(tmp):
    db = sire.create_db(tmp / "job.sqlite")
    priv = Ed25519PrivateKey.generate()
    pub = base64.b64encode(priv.public_key().public_bytes(
        serialization.Encoding.Raw, serialization.PublicFormat.Raw)).decode()
    message = f"APPROVE_STAGING|{COMMIT}|author|reviewer".encode()
    sig = base64.b64encode(priv.sign(message)).decode()
    sire.register_independent_review(db, commit=COMMIT, author="author",
        reviewer="reviewer", signature=sig,
        trusted_reviewer_id="reviewer",trusted_reviewer_public_key=pub)
    return db, pub, priv

def review_signature(reviewer, job_id, spec):
    payload = sire.job_review_message(COMMIT, job_id, spec)
    return base64.b64encode(reviewer.sign(payload)).decode()

def test_enqueue_requires_source_hashes(tmp_path):
    conn,pub,reviewer = bound_station(tmp_path)
    with pytest.raises((ValueError, PermissionError), match="spec|hash|source"):
        sire.enqueue_job(conn, "job-empty", COMMIT, {},
                         trusted_reviewer_public_key=pub,
                         trusted_reviewer_id="reviewer")
    assert conn.execute("SELECT count(*) FROM jobs").fetchone()[0] == 0

def test_worker_rejects_swapped_source_before_running(tmp_path):
    conn,pub,reviewer = bound_station(tmp_path)
    spec={"module_sha256": sire.sha256(SOURCE.encode()),
          "test_sha256": sire.sha256(TEST.encode())}
    sire.enqueue_job(conn, "job-swapped", COMMIT, spec,
                     trusted_reviewer_public_key=pub,
                     trusted_reviewer_id="reviewer",
                     job_approval_signature=review_signature(reviewer, "job-swapped", spec))
    claim = sire.claim_job(conn, "worker-a",lease_seconds=60)
    assert claim is not None
    workspace = tmp_path / "work"
    with pytest.raises(PermissionError, match="spec|hash|source"):
        sire.execute_fenced_test_job(conn, claim, workspace, secret=SECRET,
            module_source="def secure_add(v):\n    return 999\n",
            test_source=TEST)
    assert not (workspace / "job-swapped").exists()
    assert conn.execute("SELECT state FROM jobs WHERE job_id='job-swapped'").fetchone()[0] == "LEASED"

def test_bound_source_runs_and_retains_binding(tmp_path):
    conn,pub,reviewer = bound_station(tmp_path)
    spec={"module_sha256": sire.sha256(SOURCE.encode()),
          "test_sha256": sire.sha256(TEST.encode())}
    sire.enqueue_job(conn, "job-bound", COMMIT, spec,
                     trusted_reviewer_public_key=pub,trusted_reviewer_id="reviewer",
                     job_approval_signature=review_signature(reviewer, "job-bound", spec))
    claim = sire.claim_job(conn, "worker-b", lease_seconds=60)
    out = sire.execute_fenced_test_job(conn,claim,tmp_path / "work",secret=SECRET,
                                      module_source=SOURCE,test_source=TEST)
    assert "1 passed" in out["test_summary"]
    assert out["module_sha256"]==spec["module_sha256"]
    assert out["test_sha256"]==spec["test_sha256"]
    saved = conn.execute("SELECT checkpoint_json FROM jobs WHERE job_id='job-bound'").fetchone()[0]
    assert spec["module_sha256"] in saved and spec["test_sha256"] in saved

def test_checkpoint_preserves_approved_spec_and_rejects_override(tmp_path):
    import json
    conn,pub,reviewer = bound_station(tmp_path)
    spec={"module_sha256": sire.sha256(SOURCE.encode()),
          "test_sha256": sire.sha256(TEST.encode())}
    sire.enqueue_job(conn, "job-sealed", COMMIT, spec,
                     trusted_reviewer_public_key=pub, trusted_reviewer_id="reviewer",
                     job_approval_signature=review_signature(reviewer, "job-sealed", spec))
    claim = sire.claim_job(conn, "worker-c",lease_seconds=60)
    sire.fenced_update(conn, "job-sealed", "worker-c",claim["fencing_token"],
                       {"phase":"PATCHED"},state="PATCHED")
    row = conn.execute("SELECT checkpoint_json FROM jobs WHERE job_id='job-sealed'").fetchone()
    assert json.loads(row[0])["approved_source"] == spec
    with pytest.raises(PermissionError,match="approved|spec|source"):
        sire.fenced_update(conn, "job-sealed", "worker-c",claim["fencing_token"],
                           {"approved_source":{"module_sha256":"0"*64,
                                               "test_sha256":"1"*64}},state="PATCHED")
    row = conn.execute("SELECT checkpoint_json FROM jobs WHERE job_id='job-sealed'").fetchone()
    assert json.loads(row[0])["approved_source"] == spec
