"""Synthetic-key attacks against separate commit AND job-specific review signatures."""
import base64
import json

import pytest
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from tools import sire_e2e_hardened as sire

COMMIT = "209a816ba1e27e9e50ec9fd6c3c9f2a905e39663"
SECRET = bytes(range(32))
MODULE = "def improved(v):\n    return v+2\n"
TEST = "from kinetic_wall_bounce import improved\ndef test_improved():\n    assert improved(1)==3\n"

def setup(tmp):
    conn = sire.create_db(tmp / "attest.sqlite")
    private = Ed25519PrivateKey.generate()
    pub = base64.b64encode(private.public_key().public_bytes(
        serialization.Encoding.Raw, serialization.PublicFormat.Raw)).decode()
    review = f"APPROVE_STAGING|{COMMIT}|builder|auditor".encode()
    sig = base64.b64encode(private.sign(review)).decode()
    sire.register_independent_review(conn, commit=COMMIT, author="builder",
        reviewer="auditor", signature=sig,
        trusted_reviewer_public_key=pub,trusted_reviewer_id="auditor")
    spec={"module_sha256":sire.sha256(MODULE.encode()),
          "test_sha256":sire.sha256(TEST.encode())}
    return conn,private,pub,spec

def sign(priv, commit, job, spec):
    body=sire.job_review_message(commit,job,spec)
    return base64.b64encode(priv.sign(body)).decode()

def enqueue(conn,pub,job,spec,signature):
    sire.enqueue_job(conn,job,COMMIT,spec,trusted_reviewer_public_key=pub,
                     trusted_reviewer_id="auditor",job_approval_signature=signature)

def test_approval_message_has_binary_domain_separator():
    spec={"module_sha256":"a"*64,"test_sha256":"b"*64}
    msg=sire.job_review_message(COMMIT,"test-domain",spec)
    assert msg.startswith(b"SIRE_JOB_APPROVAL_V1"+bytes([0]))
    assert b"\\x00" not in msg[:32]

def test_unsigned_job_cannot_enter_queue(tmp_path):
    conn,private,pub,spec=setup(tmp_path)
    with pytest.raises((TypeError,PermissionError),match="approval|signature|missing|required"):
        enqueue(conn,pub,"job-unsigned",spec,"")
    assert conn.execute("SELECT count(*) FROM jobs").fetchone()[0] == 0

def test_reviewer_signature_binds_job_id_and_spec(tmp_path):
    conn,private,pub,spec=setup(tmp_path)
    stamp=sign(private,COMMIT,"job-alpha",spec)
    with pytest.raises(PermissionError,match="signature|approval|review"):
        enqueue(conn,pub,"job-bravo",spec,stamp)
    changed={**spec,"module_sha256":"0"*64}
    with pytest.raises(PermissionError,match="signature|approval|review"):
        enqueue(conn,pub,"job-alpha",changed,stamp)
    assert conn.execute("SELECT count(*) FROM jobs").fetchone()[0] == 0
    enqueue(conn,pub,"job-alpha",spec,stamp)
    assert conn.execute("SELECT count(*) FROM jobs").fetchone()[0] == 1

def test_commit_is_signed_and_staging_does_not_authorize_other_commit(tmp_path):
    conn,private,pub,spec=setup(tmp_path)
    stamp=sign(private,"a"*40,"job-commit",spec)
    with pytest.raises(PermissionError):
        enqueue(conn,pub,"job-commit",spec,stamp)
    assert conn.execute("SELECT count(*) FROM jobs").fetchone()[0] == 0

def test_mutated_stored_job_review_blocks_before_writing(tmp_path):
    conn,private,pub,spec=setup(tmp_path)
    enqueue(conn,pub,"job-tamper",spec,sign(private,COMMIT,"job-tamper",spec))
    job=conn.execute("SELECT * FROM job_reviews WHERE job_id=?",("job-tamper",)).fetchone()
    assert job is not None
    conn.execute("UPDATE job_reviews SET reviewer_sig_b64=? WHERE job_id=?",("AA==","job-tamper"))
    claim=sire.claim_job(conn,"worker-test",lease_seconds=60)
    workspace=tmp_path/"isolated"
    with pytest.raises(PermissionError,match="signature|approval|review"):
        sire.execute_fenced_test_job(conn,claim,workspace,module_source=MODULE,
                                    test_source=TEST,secret=SECRET)
    assert not workspace.exists()

def test_separately_signed_valid_job_executes_as_local_fixture(tmp_path):
    conn,private,pub,spec=setup(tmp_path)
    enqueue(conn,pub,"job-authorized",spec,sign(private,COMMIT,"job-authorized",spec))
    claim=sire.claim_job(conn,"worker-valid",lease_seconds=60)
    evidence=sire.execute_fenced_test_job(conn,claim,tmp_path/"local",secret=SECRET,
                                           module_source=MODULE,test_source=TEST)
    assert "1 passed" in evidence["test_summary"]
    assert evidence["status"] == "LOCAL_PYTEST_NOT_OS_SANDBOX"
    row=conn.execute("SELECT * FROM job_reviews WHERE job_id=?",("job-authorized",)).fetchone()
    assert row["commit_sha"]==COMMIT
