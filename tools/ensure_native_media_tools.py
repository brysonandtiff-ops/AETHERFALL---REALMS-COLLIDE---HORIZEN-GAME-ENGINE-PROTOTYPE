#!/usr/bin/env python3
"""Provide FFmpeg only on a disposable hosted runner, using its Ubuntu sources.

The existing source file and archive keyring are never changed. APT receives a
byte-identical source copy, an empty source-parts directory and private indexes
for both commands. Other preconfigured vendor repositories are not queried.
"""
from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
from urllib.parse import urlsplit


UBUNTU_SOURCES = Path('/etc/apt/sources.list.d/ubuntu.sources')
UBUNTU_KEYRING = Path('/usr/share/keyrings/ubuntu-archive-keyring.gpg')
OS_RELEASE = Path('/etc/os-release')
TOOLS = ('ffmpeg', 'ffprobe')


class BootstrapError(RuntimeError):
    pass


def ubuntu_codename(path: Path) -> str:
    values = {}
    for line in path.read_text(encoding='utf-8').splitlines():
        key, separator, value = line.partition('=')
        if not separator or key not in ('ID', 'VERSION_CODENAME'):
            continue
        tokens = shlex.split(value, comments=True)
        if key in values or len(tokens) != 1:
            raise BootstrapError('Ambiguous Ubuntu OS identity')
        values[key] = tokens[0]
    codename = values.get('VERSION_CODENAME', '')
    if values.get('ID') != 'ubuntu' or not re.fullmatch(r'[a-z][a-z0-9]*', codename):
        raise BootstrapError('Missing media tools may be installed only on Ubuntu')
    return codename


def validate_sources(data: bytes, codename: str, keyring: Path) -> None:
    """Validate the existing Deb822 bytes; do not rewrite or invent repositories."""
    allowed = {'types', 'uris', 'suites', 'components', 'signed-by', 'architectures', 'enabled'}
    stanzas = []
    stanza = {}
    previous = None
    for line in data.decode('utf-8').splitlines() + ['']:
        if not line.strip():
            if stanza:
                stanzas.append(stanza)
            stanza, previous = {}, None
        elif line.startswith('#'):
            continue
        elif line[0].isspace():
            if previous is None:
                raise BootstrapError('Invalid Ubuntu source continuation')
            stanza[previous] += ' ' + line.strip()
        else:
            field, separator, value = line.partition(':')
            field = field.lower()
            if not separator or field not in allowed or field in stanza:
                raise BootstrapError('Unsupported or repeated Ubuntu source field')
            stanza[field] = value.strip()
            previous = field
    enabled = 0
    base_archive = False
    for stanza in stanzas:
        if stanza.get('enabled', 'yes').lower() not in ('yes', 'no'):
            raise BootstrapError('Invalid source Enabled value')
        types = set(stanza.get('types', '').split())
        if 'deb' not in types or not types <= {'deb', 'deb-src'}:
            raise BootstrapError('Ubuntu binary package sources are required')
        if stanza.get('signed-by', '').split() != [str(keyring)]:
            raise BootstrapError('Ubuntu sources must retain the Ubuntu archive keyring')
        uris = stanza.get('uris', '').split()
        if not uris:
            raise BootstrapError('Ubuntu source has no URI')
        for uri in uris:
            parsed = urlsplit(uri)
            host = parsed.hostname or ''
            archive_host = host == 'archive.ubuntu.com' or host.endswith('.archive.ubuntu.com')
            allowed_host = archive_host or host in ('security.ubuntu.com', 'ports.ubuntu.com')
            expected_path = '/ubuntu-ports' if host == 'ports.ubuntu.com' else '/ubuntu'
            if (parsed.scheme not in ('http', 'https') or not allowed_host
                    or parsed.username is not None or parsed.password is not None
                    or parsed.port is not None or parsed.query or parsed.fragment
                    or parsed.path.rstrip('/') != expected_path):
                raise BootstrapError('Only the existing official Ubuntu archive URIs are allowed')
        suites = set(stanza.get('suites', '').split())
        expected_suites = {codename, codename + '-updates', codename + '-security', codename + '-backports'}
        if not suites or not suites <= expected_suites:
            raise BootstrapError('Ubuntu source suite does not match the running OS')
        components = set(stanza.get('components', '').split())
        if not components or not components <= {'main', 'restricted', 'universe', 'multiverse'}:
            raise BootstrapError('Invalid Ubuntu archive components')
        if stanza.get('enabled', 'yes').lower() == 'yes':
            enabled += 1
            base_archive |= codename in suites and {'main', 'universe'} <= components
    if not enabled or not base_archive:
        raise BootstrapError('An enabled Ubuntu base archive with main and universe is required')


def verify_tools(which, run) -> dict[str, str]:
    versions = {}
    for tool in TOOLS:
        executable = which(tool)
        if not executable:
            raise BootstrapError(f'Required media tool is unavailable: {tool}')
        result = run([executable, '-version'], check=True, text=True,
                     stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        first_line = result.stdout.splitlines()[0] if result.stdout else ''
        if not first_line.startswith(tool + ' version '):
            raise BootstrapError(f'Unexpected {tool} version response')
        versions[tool] = first_line
    return versions


def ensure_media_tools(*, environment=None, source_path=UBUNTU_SOURCES,
                       keyring_path=UBUNTU_KEYRING, os_release_path=OS_RELEASE,
                       which=shutil.which, run=subprocess.run, temporary_parent=None) -> dict:
    environment = os.environ if environment is None else environment
    if all(which(tool) for tool in TOOLS):
        return {'status': 'already_present', 'versions': verify_tools(which, run)}
    if (environment.get('GITHUB_ACTIONS') != 'true'
            or environment.get('RUNNER_ENVIRONMENT') != 'github-hosted'):
        raise BootstrapError('FFmpeg and ffprobe are required; no software is installed on a developer or self-hosted machine')
    codename = ubuntu_codename(Path(os_release_path))
    source_path, keyring_path = Path(source_path), Path(keyring_path)
    source_bytes = source_path.read_bytes()
    keyring_bytes = keyring_path.read_bytes()
    if not keyring_bytes:
        raise BootstrapError('Ubuntu archive keyring is empty')
    validate_sources(source_bytes, codename, keyring_path)
    # APT's sandbox user must be able to read the unchanged public source copy.
    # Keep its private indexes for diagnostics until this disposable runner ends.
    temporary = Path(tempfile.mkdtemp(prefix='aetherfall-media-', dir=temporary_parent))
    temporary.chmod(0o755)
    source_copy = temporary / 'ubuntu.sources'
    source_copy.write_bytes(source_bytes)
    source_copy.chmod(0o644)
    parts, lists = temporary / 'empty-source-parts', temporary / 'lists'
    parts.mkdir(mode=0o755)
    lists.mkdir(mode=0o755)
    options = [
        '-o', f'Dir::Etc::sourcelist={source_copy}',
        '-o', f'Dir::Etc::sourceparts={parts}',
        '-o', f'Dir::State::lists={lists}',
        '-o', 'Dir::Cache::pkgcache=',
        '-o', 'Dir::Cache::srcpkgcache=',
    ]
    try:
        run(['sudo', '-n', 'apt-get', *options, '--error-on=any', 'update'], check=True)
        run(['sudo', '-n', 'apt-get', *options, 'install', '-y',
             '--no-install-recommends', '--no-remove', 'ffmpeg'], check=True)
        versions = verify_tools(which, run)
    finally:
        if source_path.read_bytes() != source_bytes or keyring_path.read_bytes() != keyring_bytes:
            raise BootstrapError('The original Ubuntu source or keyring changed during bootstrap')
    return {'status': 'installed_from_existing_ubuntu_sources', 'versions': versions,
            'ubuntu_codename': codename,
            'source_sha256': hashlib.sha256(source_bytes).hexdigest(),
            'archive_keyring_sha256': hashlib.sha256(keyring_bytes).hexdigest()}


def main() -> int:
    try:
        result = ensure_media_tools()
    except subprocess.CalledProcessError as error:
        print(f'Media bootstrap command failed with exit {error.returncode}', file=sys.stderr)
        return error.returncode if 0 < error.returncode < 256 else 1
    except (BootstrapError, OSError, UnicodeError, ValueError) as error:
        print(f'Media bootstrap failed: {error}', file=sys.stderr)
        return 2
    print('AETHERFALL_MEDIA_TOOLS_READY: ' + json.dumps(result, sort_keys=True))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
