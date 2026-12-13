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
UBUNTU_MIRRORS = Path('/etc/apt/apt-mirrors.txt')
UBUNTU_MIRROR_URI = 'mirror+file:/etc/apt/apt-mirrors.txt'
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


def safe_uri_identity(uri: str) -> str:
    """Describe the rejected representation without leaking URI credentials."""
    try:
        parsed = urlsplit(uri)
        host = parsed.hostname or ''
        path = parsed.path
        if path not in ('/ubuntu', '/ubuntu/', '/ubuntu-ports', '/ubuntu-ports/',
                        str(UBUNTU_MIRRORS)):
            path = '<unapproved-path>'
        identity = {'scheme': parsed.scheme, 'host': host, 'path': path,
                    'userinfo_redacted': parsed.username is not None or parsed.password is not None,
                    'query_redacted': bool(parsed.query), 'fragment_redacted': bool(parsed.fragment)}
    except ValueError:
        identity = {'representation': 'unparseable'}
    identity['uri_sha256'] = hashlib.sha256(uri.encode()).hexdigest()
    return json.dumps(identity, sort_keys=True)


def validate_archive_uri(uri: str) -> None:
    try:
        parsed = urlsplit(uri)
        host = parsed.hostname or ''
        archive_host = host == 'archive.ubuntu.com' or host.endswith('.archive.ubuntu.com')
        allowed_host = archive_host or host in ('security.ubuntu.com', 'ports.ubuntu.com')
        expected_path = '/ubuntu-ports' if host == 'ports.ubuntu.com' else '/ubuntu'
        valid = (parsed.scheme in ('http', 'https') and allowed_host
                 and parsed.username is None and parsed.password is None
                 and parsed.port is None and not parsed.query and not parsed.fragment
                 and parsed.path.rstrip('/') == expected_path)
    except ValueError:
        valid = False
    if not valid:
        raise BootstrapError('Only official Ubuntu HTTP(S) archive URIs are allowed: '
                             + safe_uri_identity(uri))


def validate_mirrors(data: bytes) -> list[dict]:
    """Accept the released runner's network mirrors and optional numeric priority."""
    mirrors = []
    for number, line in enumerate(data.decode('utf-8').splitlines(), 1):
        if not line.strip() or line.lstrip().startswith('#'):
            continue
        uri, separator, metadata = line.partition('\t')
        validate_archive_uri(uri)
        fields = metadata.split() if separator else []
        if fields and (len(fields) != 1 or not re.fullmatch(r'priority:[0-9]{1,9}', fields[0])):
            raise BootstrapError(f'Unsupported Ubuntu mirror metadata at line {number}')
        mirrors.append({'uri': uri, 'priority': int(fields[0].split(':')[1]) if fields else None})
    if not mirrors:
        raise BootstrapError('The existing Ubuntu mirror list is empty')
    return mirrors


def validate_sources(data: bytes, codename: str, keyring: Path) -> list[str]:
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
    selected_uris = []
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
            if uri != UBUNTU_MIRROR_URI:
                validate_archive_uri(uri)
            if uri not in selected_uris:
                selected_uris.append(uri)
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
    return selected_uris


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
                       mirror_path=UBUNTU_MIRRORS,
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
    source_uris = validate_sources(source_bytes, codename, keyring_path)
    mirror_path = Path(mirror_path)
    mirror_bytes = mirror_path.read_bytes() if UBUNTU_MIRROR_URI in source_uris else None
    mirrors = validate_mirrors(mirror_bytes) if mirror_bytes is not None else []
    selection = {'source_uris': source_uris, 'source_sha256': hashlib.sha256(source_bytes).hexdigest(),
                 'archive_keyring_sha256': hashlib.sha256(keyring_bytes).hexdigest(),
                 'mirror_list': {'uri': UBUNTU_MIRROR_URI,
                                 'sha256': hashlib.sha256(mirror_bytes).hexdigest(),
                                 'mirrors': mirrors} if mirror_bytes is not None else None}
    print('AETHERFALL_MEDIA_SOURCE_SELECTION: ' + json.dumps(selection, sort_keys=True), flush=True)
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

    def check_unchanged_sources():
        if (source_path.read_bytes() != source_bytes or keyring_path.read_bytes() != keyring_bytes
                or (mirror_bytes is not None and mirror_path.read_bytes() != mirror_bytes)):
            raise BootstrapError('The original Ubuntu source, mirror list or keyring changed during bootstrap')

    try:
        check_unchanged_sources()
        run(['sudo', '-n', 'apt-get', *options, '--error-on=any', 'update'], check=True)
        check_unchanged_sources()
        run(['sudo', '-n', 'apt-get', *options, 'install', '-y',
             '--no-install-recommends', '--no-remove', 'ffmpeg'], check=True)
        versions = verify_tools(which, run)
    finally:
        check_unchanged_sources()
    return {'status': 'installed_from_existing_ubuntu_sources', 'versions': versions,
            'ubuntu_codename': codename,
            **selection}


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
