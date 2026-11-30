"""Fail-closed evidence checks for the protected Android evaluation signer.

This module never accepts, reads or writes a private key. APK signature validity
is established by Android apksigner, not by parsing its output alone.
"""
import hashlib
import json
import re
import sys
import zipfile
from pathlib import Path

PACKAGE = 'com.sire.aetherfall.installcheck'
ARTIFACT = 'aetherfall-installcheck-arm64-debug'
APK = ARTIFACT + '.apk'
WORKFLOW = '.github/workflows/android-unified-evaluation.yml'
HEX = re.compile(r'[0-9a-f]{64}\Z')
SHA = re.compile(r'[0-9a-f]{40}\Z')
MAX_ARCHIVE = 128 * 1024 * 1024


def require(condition, message):
    if not condition:
        raise ValueError(message)


def checked_hex(value):
    require(isinstance(value, str) and HEX.fullmatch(value), 'Expected lowercase SHA-256')
    return value


def version(value, *, baseline=False):
    require(isinstance(value, str) and re.fullmatch(r'0|[1-9][0-9]{0,9}', value), 'Invalid version code')
    n = int(value)
    require((0 if baseline else 1) <= n <= 2100000000, 'Version out of range')
    return n


def verify_archive(archive, artifact, run, *, repo, source, archive_sha, apk_sha, output):
    require(SHA.fullmatch(source), 'Expected exact source SHA')
    checked_hex(archive_sha); checked_hex(apk_sha)
    require(run['repository']['full_name'] == repo and run['head_repository']['full_name'] == repo,
            'Source run must belong to this repository')
    require(run['path'].split('@')[0] == WORKFLOW and run['conclusion'] == 'success' and run['status'] == 'completed', 'Wrong or unsuccessful workflow')
    require(run['head_sha'] == source and run['event'] == 'workflow_dispatch' and run['head_branch'] == 'main',
            'Stable signing requires an exact manually built main commit')
    require(artifact['name'] == ARTIFACT and artifact['expired'] is False, 'Wrong or expired artifact')
    require(artifact['workflow_run']['id'] == run['id'] and artifact['workflow_run']['head_sha'] == source
            and artifact['workflow_run']['head_branch'] == 'main', 'Artifact/run mismatch')
    require(artifact['digest'] == 'sha256:' + archive_sha, 'GitHub artifact digest mismatch')
    require(0 < archive.stat().st_size <= MAX_ARCHIVE, 'Archive size out of bounds')
    require(hashlib.sha256(archive.read_bytes()).hexdigest() == archive_sha, 'Archive bytes mismatch')
    with zipfile.ZipFile(archive) as z:
        require(len(z.namelist()) == len(set(z.namelist())), 'Duplicate ZIP member')
        for name, limit in ((APK, MAX_ARCHIVE), ('BUILD_EVIDENCE.txt', 8192)):
            info = z.getinfo(name)
            require(0 < info.file_size <= limit, 'Artifact member size out of bounds')
        evidence = {}
        for line in z.read('BUILD_EVIDENCE.txt').decode('utf-8').splitlines():
            k, sep, v = line.partition('=')
            require(sep and k not in evidence, 'Malformed or duplicate evidence')
            evidence[k] = v
        require(evidence.get('source_pr_head') == source and evidence.get('source_checkout_commit') == source
                and evidence.get('package') == PACKAGE, 'Exact checkout or package evidence mismatch')
        require(evidence.get('signing_mode') == 'disposable-debug-key-no-upgrade-guarantee', 'Expected isolated test build')
        data = z.read(APK)
        require(hashlib.sha256(data).hexdigest() == apk_sha, 'APK bytes mismatch')
        with output.open('xb') as f:
            f.write(data)


def verify_package_version(badging, expected_version, prior_version):
    target = version(expected_version)
    require(target > version(prior_version, baseline=True), 'Version code must increase over approved baseline')
    rows = re.findall(r"^package: name='([^']+)' versionCode='([^']+)'", badging, re.M)
    require(rows == [(PACKAGE, expected_version)], 'Package or version mismatch')


def verify_identity(badging, signatures, expected_cert, expected_version, prior_version):
    checked_hex(expected_cert)
    verify_package_version(badging, expected_version, prior_version)
    for scheme in ('v2', 'v3'):
        require(re.findall(r'^Verified using ' + scheme + r' scheme \(APK Signature Scheme ' + scheme + r'\): (true|false)\s*$', signatures, re.M) == ['true'], 'Missing verified ' + scheme + ' signature')
    require(re.findall(r'^Number of signers: (\d+)\s*$', signatures, re.M) == ['1'], 'Expected exactly one signer')
    certs = re.findall(r'^(Signer #1|V3\.0 Signer:) certificate SHA-256 digest: ([0-9a-fA-F]{64})[ \t]*$', signatures, re.M)
    all_certs = re.findall(r'^.*certificate SHA-256 digest: .*$', signatures, re.M)
    require(len(all_certs) == len(certs) == 1 and certs[0][1].lower() == expected_cert, 'Signing certificate changed or is ambiguous')


def main(argv):
    if argv[1] == 'archive' and len(argv) == 10:
        _, _, z, artifact, run, repo, source, archive_sha, apk_sha, output = argv
        verify_archive(Path(z), json.loads(Path(artifact).read_text()), json.loads(Path(run).read_text()), repo=repo, source=source, archive_sha=archive_sha, apk_sha=apk_sha, output=Path(output))
    elif argv[1] == 'package' and len(argv) == 5:
        _, _, badging, target, prior = argv
        verify_package_version(Path(badging).read_text(), target, prior)
    elif argv[1] == 'identity' and len(argv) == 7:
        _, _, badging, signatures, cert, target, prior = argv
        verify_identity(Path(badging).read_text(), Path(signatures).read_text(), cert, target, prior)
    else:
        raise ValueError('Invalid command')
    print('AETHERFALL_SIGNING_POLICY_PASS')


if __name__ == '__main__':
    try:
        main(sys.argv)
    except (ValueError, KeyError, IndexError, TypeError, OSError, zipfile.BadZipFile) as exc:
        sys.exit('Signing policy rejected: ' + str(exc))
