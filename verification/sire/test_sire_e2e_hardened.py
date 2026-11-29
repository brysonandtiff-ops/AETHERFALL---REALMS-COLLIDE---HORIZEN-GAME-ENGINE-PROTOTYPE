"""Adversarial checks. Synthetic identities are explicitly NOT independent human reviews."""
from __future__ import annotations
import base64
import multiprocessing as mp
import os
import sqlite3
import struct
import time
import zlib
from pathlib import Path

import pytest
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey

from tools import sire_e2e_hardened as sire

COMMIT = "209a816ba1e27e9e50ec9fd6c3c9f2a905e39663"
SECRET = bytes(range(32))
DUMMY_SPEC = {"module_sha256": sire.sha256(b"fenced-only-module"),
              "test_sha256": sire.sha256(b"fenced-only-test")}


def keypair():
    private = Ed25519PrivateKey.generate()
    public = base64.b64encode(private.public_key().public_bytes(
        serialization.Encoding.Raw, serialization.PublicFormat.Raw)).decode()
    return private, public


def signature(priv, message):
    return base64.b64encode(priv.sign(message)).decode()


@pytest.fixture
def station(tmp_path):
    conn = sire.create_db(tmp_path / "evidence.sqlite")
    reviewer, pub = keypair()
    sire.register_independent_review(conn, commit=COMMIT, author="sire_builder",
                                     reviewer="external_auditor", trusted_reviewer_id="external_auditor",
                                     trusted_reviewer_public_key=pub,
                                     signature=signature(reviewer, f"APPROVE_STAGING|{COMMIT}|sire_builder|external_auditor".encode()))
    return conn, pub, reviewer


def paired(station):
    conn, pub, reviewer = station
    phone_key, phone_pub = keypair()
    token = sire.create_pairing_challenge(conn, "test-phone", now=1000)
    sire.pair_phone(conn, "test-phone", token, phone_pub,
                    signature(phone_key, f"PAIR_BIND|{token}|test-phone".encode()), now=1001)
    return conn, pub, phone_key, phone_pub, token


def envelope(phone_key, *, time_value=1010, action="VERIFY_BUILD", nonce="nonce-123456789012", payload=None):
    e = {"device_id": "test-phone", "timestamp": time_value, "nonce": nonce,
         "commit_sha": COMMIT, "action": action, "payload": {} if payload is None else payload}
    return {**e, "signature_b64": signature(phone_key, sire.command_signing_input(e))}


def test_canonical_and_hmac_fail_closed(monkeypatch):
    monkeypatch.delenv("SIRE_HMAC_SECRET", raising=False)
    with pytest.raises(RuntimeError, match="FAIL-CLOSED"):
        sire.hmac_secret()
    body = {"data": {"b": 1, "a": 2}, "event": "tested"}
    receipt = sire.sign_receipt(SECRET, body)
    sire.verify_receipt(SECRET, receipt)
    with pytest.raises(PermissionError):
        sire.verify_receipt(SECRET, {**receipt, "event": "forged"})
    assert sire.canonical_json({"b": 3, "a": 2}) == b'{"a":2,"b":3}'


def test_only_trusted_external_reviewer_can_unlock(tmp_path, station):
    conn, pub, reviewer = station
    sire.check_staging(conn, COMMIT, trusted_reviewer_public_key=pub,
                       trusted_reviewer_id="external_auditor")
    fake_private, fake_pub = keypair()
    with pytest.raises(PermissionError):
        sire.register_independent_review(conn, commit="a"*40, author="self", reviewer="self",
                                         trusted_reviewer_public_key=pub, trusted_reviewer_id="self",
                                         signature=signature(fake_private, b"invalid"))
    with pytest.raises(PermissionError):
        sire.check_staging(conn, COMMIT, trusted_reviewer_public_key=fake_pub,
                           trusted_reviewer_id="external_auditor")
    with pytest.raises(PermissionError):
        sire.check_staging(conn, "f"*40, trusted_reviewer_public_key=pub,
                           trusted_reviewer_id="external_auditor")


def test_pairing_replay_and_rekey_prevention(station):
    conn, pub, phone_private, phone_pub, token = paired(station)
    with pytest.raises(PermissionError, match="pairing"):
        sire.pair_phone(conn, "test-phone", token, phone_pub,
                        signature(phone_private, f"PAIR_BIND|{token}|test-phone".encode()), now=1001)
    malicious, malicious_pub = keypair()
    next_token = sire.create_pairing_challenge(conn, "test-phone", now=1002)
    with pytest.raises(PermissionError, match="rekey"):
        sire.pair_phone(conn, "test-phone", next_token, malicious_pub,
                        signature(malicious, f"PAIR_BIND|{next_token}|test-phone".encode()), now=1003)


def test_command_nonce_action_and_no_phantom_execution(station):
    conn, pub, phone_private, phone_pub, token = paired(station)
    msg = envelope(phone_private)
    receipt = sire.verify_remote_command(conn, msg, trusted_reviewer_public_key=pub,
                                          trusted_reviewer_id="external_auditor", secret=SECRET, now=1011)
    assert receipt["status"] == "VERIFIED_NOT_EXECUTED"
    sire.verify_receipt(SECRET, receipt)
    with pytest.raises(PermissionError, match="replayed"):
        sire.verify_remote_command(conn, msg, trusted_reviewer_public_key=pub,
                                   trusted_reviewer_id="external_auditor", secret=SECRET, now=1011)
    with pytest.raises(PermissionError, match="no authorized remote executor"):
        sire.dispatch_verified_command(receipt, SECRET, None, "VERIFY_BUILD", {})
    bad = envelope(phone_private, nonce="freshnonce-123456", action="SHELL_EXEC")
    with pytest.raises(PermissionError, match="allowlisted"):
        sire.verify_remote_command(conn, bad, trusted_reviewer_public_key=pub,
                                   trusted_reviewer_id="external_auditor", secret=SECRET, now=1011)
    old = envelope(phone_private, nonce="oldnonce-123456", time_value=900)
    with pytest.raises(PermissionError, match="clock"):
        sire.verify_remote_command(conn, old, trusted_reviewer_public_key=pub,
                                   trusted_reviewer_id="external_auditor", secret=SECRET, now=1011)
    altered = {**envelope(phone_private, nonce="changed-1234567", payload={"x": 1}), "payload": {"x": 2}}
    with pytest.raises(PermissionError, match="Ed25519"):
        sire.verify_remote_command(conn, altered, trusted_reviewer_public_key=pub,
                                   trusted_reviewer_id="external_auditor", secret=SECRET, now=1011)


def test_fencing_reclaims_expired_worker_and_blocks_stale(station):
    conn, pub, reviewer = station
    sire.enqueue_job(conn, "job-01", COMMIT, DUMMY_SPEC, trusted_reviewer_public_key=pub,
                     trusted_reviewer_id="external_auditor",
                     job_approval_signature=signature(
                         reviewer, sire.job_review_message(COMMIT, "job-01", DUMMY_SPEC)))
    a = sire.claim_job(conn, "worker-a", lease_seconds=2, now=100)
    assert a["fencing_token"] == 1
    sire.fenced_update(conn, "job-01", "worker-a", 1, {"phase": "PATCHED"}, now=101)
    assert sire.claim_job(conn, "worker-b", now=101) is None
    b = sire.claim_job(conn, "worker-b", lease_seconds=10, now=103)
    assert b["fencing_token"] == 2
    with pytest.raises(PermissionError, match="stale"):
        sire.fenced_update(conn, "job-01", "worker-a", 1, {"phase": "PROVEN"}, now=104)
    sire.fenced_update(conn, "job-01", "worker-b", 2, {"phase": "PROVEN"}, state="PROVEN", now=104)
    assert sire.claim_job(conn, "worker-c", now=120) is None


def killed_worker(path, event):
    conn = sire.create_db(Path(path))
    claim = sire.claim_job(conn, "worker-died", lease_seconds=2)
    sire.fenced_update(conn, claim["job_id"], "worker-died", claim["fencing_token"],
                       {"hash": "checkpoint-after-reboot"})
    event.set()
    time.sleep(120)


@pytest.mark.skipif(os.name != "posix", reason="POSIX SIGKILL proof")
def test_real_os_process_kill_and_recovery(tmp_path, station):
    conn, pub, reviewer = station
    sire.enqueue_job(conn, "job-kill", COMMIT, DUMMY_SPEC, trusted_reviewer_public_key=pub,
                     trusted_reviewer_id="external_auditor",
                     job_approval_signature=signature(
                         reviewer, sire.job_review_message(COMMIT, "job-kill", DUMMY_SPEC)))
    ctx = mp.get_context("spawn")
    event = ctx.Event()
    proc = ctx.Process(target=killed_worker, args=(str(tmp_path / "evidence.sqlite"), event))
    proc.start()
    try:
        assert event.wait(12)
        proc.kill()
        proc.join(5)
        assert proc.exitcode is not None and proc.exitcode != 0
        assert sire.claim_job(conn, "recovery", now=int(time.time())) is None
        time.sleep(2.1)
        next_job = sire.claim_job(conn, "recovery")
        assert next_job["fencing_token"] == 2
        with pytest.raises(PermissionError):
            sire.fenced_update(conn, "job-kill", "worker-died", 1,
                               {"tamper": "stale", "state": "PROVEN"})
        sire.fenced_update(conn, "job-kill", "recovery", 2,
                           {"recovered": True}, state="PROVEN")
    finally:
        if proc.is_alive(): proc.kill()
        proc.join(timeout=2)


def test_local_pytest_attestation_not_sandbox(station, tmp_path):
    conn, pub, reviewer = station
    module_text = "def rebound(v):\n    return v*1.1\n"
    test_text = "from kinetic_wall_bounce import rebound\ndef test_rebound():\n    assert rebound(20)==22\n"
    spec = {"module_sha256": sire.sha256(module_text.encode()),
            "test_sha256": sire.sha256(test_text.encode())}
    sire.enqueue_job(conn, "job-test", COMMIT, spec, trusted_reviewer_public_key=pub,
                     trusted_reviewer_id="external_auditor",
                     job_approval_signature=signature(
                         reviewer, sire.job_review_message(COMMIT, "job-test", spec)))
    claim = sire.claim_job(conn, "qa-worker", lease_seconds=45)
    result = sire.execute_fenced_test_job(conn, claim, tmp_path / "workspace", secret=SECRET,
                module_source=module_text,
                test_source=test_text)
    assert "1 passed" in result["test_summary"]
    assert result["status"] == "LOCAL_PYTEST_NOT_OS_SANDBOX"
    sire.verify_receipt(SECRET, result)
    assert conn.execute("SELECT state FROM jobs WHERE job_id='job-test'").fetchone()[0] == "PROVEN"


def test_glb_structure_and_local_reopen_truth(tmp_path):
    model = tmp_path / "tetra.glb"
    digest = sire.write_valid_glb(model)
    raw = model.read_bytes()
    magic, version, length = struct.unpack("<III", raw[:12])
    assert magic == 0x46546C67 and version == 2 and length == len(raw)
    json_len, json_type = struct.unpack("<II", raw[12:20])
    assert json_type == 0x4E4F534A
    import json
    assert json.loads(raw[20:20+json_len])["asset"]["version"] == "2.0"
    assert digest == sire.sha256_file(model)
    from PIL import Image
    image = Image.new("RGB", (128,128))
    for y in range(128):
        for x in range(128):image.putpixel((x,y), (x*2%256, y*2%256, (x+y)%255))
    screenshot = tmp_path / "valid.png"
    image.save(screenshot)
    audit = sire.inspect_png(screenshot)
    assert audit["meaning"] == "PIXELS_NONUNIFORM_ONLY"
    video = tmp_path / "video.mp4"
    video.write_bytes(b"test-only-video")
    bundle = sire.sign_reopen_bundle(SECRET, glb=model, png=screenshot, video=video,
                                    state={"camera_pos": [0,1,2]})
    proof = sire.verify_local_reopen(SECRET, bundle)
    assert proof["local_bundle_valid"] and proof["physical_phone_reopened"] is False
