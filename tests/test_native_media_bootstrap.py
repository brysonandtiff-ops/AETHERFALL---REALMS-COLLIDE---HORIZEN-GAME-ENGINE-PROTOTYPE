"""Source/command fixtures, not an actual Ubuntu package installation."""
import importlib.util
from contextlib import redirect_stdout
import io
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest import mock


ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location('native_media_bootstrap', ROOT / 'tools/ensure_native_media_tools.py')
media = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(media)


class NativeMediaBootstrapTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        self.sources = self.root / 'ubuntu.sources'
        self.keyring = self.root / 'ubuntu-archive-keyring.gpg'
        self.mirrors = self.root / 'apt-mirrors.txt'
        self.os_release = self.root / 'os-release'
        self.os_release.write_text('ID=ubuntu\nVERSION_CODENAME=resolute\n')
        self.keyring.write_bytes(b'fixture keyring; not a genuine signing test')
        self.source_bytes = (
            '# Preserve these exact bytes, including this comment.\n'
            'Types: deb\nURIs: https://archive.ubuntu.com/ubuntu\n'
            'Suites: resolute resolute-updates resolute-backports\n'
            'Components: main restricted universe multiverse\n'
            f'Signed-By: {self.keyring}\n\n'
            'Types: deb\nURIs: https://security.ubuntu.com/ubuntu\n'
            'Suites: resolute-security\nComponents: main universe\n'
            f'Signed-By: {self.keyring}\n'
        ).encode()
        self.sources.write_bytes(self.source_bytes)
        self.environment = {'GITHUB_ACTIONS': 'true', 'RUNNER_ENVIRONMENT': 'github-hosted'}
        self.installed = False
        self.calls = []

    def which(self, tool):
        return '/fixture/bin/' + tool if self.installed else None

    def run_command(self, command, **kwargs):
        self.calls.append((command, kwargs))
        self.assertTrue(kwargs.get('check'))
        if command[:3] == ['sudo', '-n', 'apt-get']:
            if 'install' in command:
                self.installed = True
            return subprocess.CompletedProcess(command, 0)
        tool = Path(command[0]).name
        return subprocess.CompletedProcess(command, 0, tool + ' version fixture\n')

    def ensure(self, **kwargs):
        return media.ensure_media_tools(environment=self.environment,
            source_path=self.sources, keyring_path=self.keyring,
            mirror_path=self.mirrors,
            os_release_path=self.os_release, which=self.which, run=kwargs.pop('run', self.run_command),
            temporary_parent=self.root, **kwargs)

    def reject_source(self, data):
        self.sources.write_bytes(data)
        with self.assertRaises((media.BootstrapError, ValueError, UnicodeError)):
            self.ensure()
        self.assertEqual(self.calls, [])

    def test_existing_tools_work_locally_without_sources_or_install(self):
        self.installed = True
        self.environment = {}
        self.sources.unlink()
        self.keyring.unlink()
        result = self.ensure()
        self.assertEqual(result['status'], 'already_present')
        self.assertEqual([call[0][1] for call in self.calls], ['-version', '-version'])

    def test_scoped_update_and_install_preserve_source_and_keyring(self):
        original_key = self.keyring.read_bytes()
        result = self.ensure()
        self.assertEqual(result['status'], 'installed_from_existing_ubuntu_sources')
        update, install = (row[0] for row in self.calls[:2])
        self.assertEqual(update[:3], ['sudo', '-n', 'apt-get'])
        self.assertEqual(update[-2:], ['--error-on=any', 'update'])
        self.assertEqual(install[install.index('install'):],
                         ['install', '-y', '--no-install-recommends', '--no-remove', 'ffmpeg'])
        update_options = update[3:-2]
        install_options = install[3:install.index('install')]
        self.assertEqual(update_options, install_options)
        options = dict(item.split('=', 1) for item in update_options[1::2])
        copied_source = Path(options['Dir::Etc::sourcelist'])
        self.assertEqual(copied_source.read_bytes(), self.source_bytes)
        self.assertNotEqual(copied_source, self.sources)
        self.assertEqual(list(Path(options['Dir::Etc::sourceparts']).iterdir()), [])
        self.assertTrue(Path(options['Dir::State::lists']).is_dir())
        self.assertEqual(options['Dir::Cache::pkgcache'], '')
        self.assertEqual(options['Dir::Cache::srcpkgcache'], '')
        self.assertEqual(self.sources.read_bytes(), self.source_bytes)
        self.assertEqual(self.keyring.read_bytes(), original_key)
        self.assertFalse(any('allow-unauthenticated' in item or 'AllowInsecure' in item for item in install))

    def test_missing_tools_never_install_on_local_or_self_hosted(self):
        for environment in [{}, {'GITHUB_ACTIONS': 'true', 'RUNNER_ENVIRONMENT': 'self-hosted'},
                            {'GITHUB_ACTIONS': 'false', 'RUNNER_ENVIRONMENT': 'github-hosted'}]:
            with self.subTest(environment=environment):
                self.environment = environment
                with self.assertRaises(media.BootstrapError):
                    self.ensure()
                self.assertEqual(self.calls, [])

    def test_non_ubuntu_runner_rejected(self):
        self.os_release.write_text('ID=debian\nVERSION_CODENAME=trixie\n')
        with self.assertRaises(media.BootstrapError):
            self.ensure()
        self.assertEqual(self.calls, [])

    def test_missing_or_ambiguous_os_identity_rejected(self):
        for text in ['ID=ubuntu\n', 'ID=ubuntu\nVERSION_CODENAME=resolute\nVERSION_CODENAME=noble\n',
                     'ID=ubuntu\nVERSION_CODENAME="resolute; echo bad"\n']:
            with self.subTest(text=text):
                self.os_release.write_text(text)
                with self.assertRaises(media.BootstrapError):
                    self.ensure()
                self.assertEqual(self.calls, [])

    def test_missing_sources_rejected_before_apt(self):
        self.sources.unlink()
        with self.assertRaises(OSError):
            self.ensure()
        self.assertEqual(self.calls, [])

    def test_empty_or_disabled_sources_rejected(self):
        for data in [b'', b'# no entries\n', self.source_bytes.replace(b'Types: deb', b'Enabled: no\nTypes: deb')]:
            with self.subTest(data=data):
                self.reject_source(data)

    def test_missing_or_empty_keyring_rejected(self):
        self.keyring.unlink()
        with self.assertRaises(OSError):
            self.ensure()
        self.keyring.write_bytes(b'')
        with self.assertRaises(media.BootstrapError):
            self.ensure()
        self.assertEqual(self.calls, [])

    def test_vendor_and_deceptive_uris_rejected(self):
        for uri in ['https://packages.microsoft.com/ubuntu/26.04/prod',
                    'https://archive.ubuntu.com.evil.invalid/ubuntu',
                    'https://archive.ubuntu.com@evil.invalid/ubuntu',
                    'https://archive.ubuntu.com:443/ubuntu',
                    'https://archive.ubuntu.com/ubuntu?override=1',
                    'https://archive.ubuntu.com/ubuntu#fragment', 'file:///tmp/ubuntu']:
            with self.subTest(uri=uri):
                self.reject_source(self.source_bytes.replace(b'https://archive.ubuntu.com/ubuntu', uri.encode()))

    def test_trust_weakening_and_unknown_fields_rejected(self):
        for field in ['Trusted: yes', 'Allow-Insecure: yes', 'Allow-Weak: yes',
                      'Allow-Downgrade-To-Insecure: yes', 'Check-Valid-Until: no',
                      'Check-Date: no', 'Unknown-Source-Option: yes']:
            with self.subTest(field=field):
                self.reject_source(self.source_bytes.replace(b'Types: deb', (field + '\nTypes: deb').encode(), 1))

    def test_wrong_or_multiple_signing_keys_rejected(self):
        for value in ['/tmp/vendor.gpg', str(self.keyring) + ' /tmp/vendor.gpg', '']:
            with self.subTest(value=value):
                self.reject_source(self.source_bytes.replace(str(self.keyring).encode(), value.encode()))

    def test_wrong_suite_and_missing_universe_rejected(self):
        for data in [self.source_bytes.replace(b'resolute', b'noble'),
                     self.source_bytes.replace(b' universe', b''),
                     self.source_bytes.replace(b'Components: main', b'Components: unknown')]:
            with self.subTest(data=data):
                self.reject_source(data)

    def test_invalid_deb822_fields_rejected(self):
        for data in [b' continuation without a field\n' + self.source_bytes,
                     self.source_bytes.replace(b'Types: deb', b'Types: deb\nTypes: deb', 1),
                     self.source_bytes.replace(b'Types: deb', b'Types deb', 1), b'\xff' + self.source_bytes]:
            with self.subTest(data=data):
                self.reject_source(data)

    def test_existing_http_mirror_and_continuations_preserved(self):
        data = self.source_bytes.replace(b'https://archive.ubuntu.com/ubuntu', b'http://azure.archive.ubuntu.com/ubuntu')
        data = data.replace(b'Suites: resolute resolute-updates resolute-backports',
                            b'Suites: resolute\n resolute-updates resolute-backports')
        self.sources.write_bytes(data)
        self.ensure()
        self.assertEqual(self.sources.read_bytes(), data)
        args = self.calls[0][0]
        copied = next(x.split('=', 1)[1] for x in args if x.startswith('Dir::Etc::sourcelist='))
        self.assertEqual(Path(copied).read_bytes(), data)

    def use_released_image_mirrors(self, cloud='azure'):
        # Exact URI/priority bytes emitted by actions/runner-images tag
        # ubuntu26/20261129.15, configure-apt-sources.sh blob7821a5f.
        cloud_hosts = {'azure': 'azure.archive.ubuntu.com',
                       'aws': 'us-east-2.ec2.archive.ubuntu.com'}
        first = f'http://{cloud_hosts[cloud]}/ubuntu/\tpriority:1\n' if cloud else ''
        mirror_bytes = (first + 'https://archive.ubuntu.com/ubuntu/\tpriority:2\n'
                        'https://security.ubuntu.com/ubuntu/\tpriority:3\n').encode()
        self.mirrors.write_bytes(mirror_bytes)
        data = self.source_bytes.replace(b'https://archive.ubuntu.com/ubuntu',
                                        b'mirror+file:/etc/apt/apt-mirrors.txt')
        data = data.replace(b'https://security.ubuntu.com/ubuntu',
                            b'mirror+file:/etc/apt/apt-mirrors.txt')
        self.sources.write_bytes(data)
        return data, mirror_bytes

    def test_released_azure_aws_and_default_mirrors_preserve_sources_and_priority(self):
        for cloud in ('azure', 'aws', ''):
            with self.subTest(cloud=cloud):
                self.installed = False
                self.calls = []
                source_bytes, mirror_bytes = self.use_released_image_mirrors(cloud)
                keyring_bytes = self.keyring.read_bytes()
                output = io.StringIO()
                def observe_selection(command, **kwargs):
                    self.assertIn('AETHERFALL_MEDIA_SOURCE_SELECTION:', output.getvalue())
                    return self.run_command(command, **kwargs)
                with redirect_stdout(output):
                    result = self.ensure(run=observe_selection)
                self.assertEqual(self.sources.read_bytes(), source_bytes)
                self.assertEqual(self.mirrors.read_bytes(), mirror_bytes)
                self.assertEqual(self.keyring.read_bytes(), keyring_bytes)
                self.assertEqual(result['source_uris'], ['mirror+file:/etc/apt/apt-mirrors.txt'])
                self.assertEqual([item['priority'] for item in result['mirror_list']['mirrors']],
                                 [1, 2, 3] if cloud else [2, 3])
                selected = json.loads(output.getvalue().split(': ', 1)[1])
                self.assertEqual(selected['mirror_list'], result['mirror_list'])
                self.assertEqual(self.calls[0][0][3:-2],
                                 self.calls[1][0][3:self.calls[1][0].index('install')])
                copied = next(item.split('=', 1)[1] for item in self.calls[0][0]
                              if item.startswith('Dir::Etc::sourcelist='))
                self.assertEqual(Path(copied).read_bytes(), source_bytes)

    def test_only_exact_released_local_mirror_uri_is_allowed(self):
        data, _ = self.use_released_image_mirrors()
        for uri in ('mirror+file:/tmp/apt-mirrors.txt', 'mirror+file:///etc/apt/apt-mirrors.txt',
                    'mirror+http://archive.ubuntu.com/ubuntu/',
                    'mirror+file:/etc/apt/apt-mirrors.txt?override=1',
                    'mirror+file:/etc/apt/../apt/apt-mirrors.txt'):
            with self.subTest(uri=uri):
                self.reject_source(data.replace(b'mirror+file:/etc/apt/apt-mirrors.txt', uri.encode()))

    def test_missing_empty_or_invalid_mirror_file_fails_before_apt(self):
        self.use_released_image_mirrors()
        self.mirrors.unlink()
        with self.assertRaises(OSError):
            self.ensure()
        for data in (b'', b'# no network mirrors\n\n', b'\xff'):
            with self.subTest(data=data):
                self.mirrors.write_bytes(data)
                with self.assertRaises((media.BootstrapError, UnicodeError)):
                    self.ensure()
        self.assertEqual(self.calls, [])

    def test_every_mirror_rejects_vendor_local_recursive_and_deceptive_routes(self):
        _, good = self.use_released_image_mirrors()
        for uri in ('https://packages.microsoft.com/ubuntu/26.04/prod',
                    'file:/tmp/ubuntu', 'copy:/tmp/ubuntu',
                    'mirror+file:/etc/apt/apt-mirrors.txt',
                    'mirror+https://archive.ubuntu.com/ubuntu/',
                    'https://archive.ubuntu.com.evil.invalid/ubuntu/',
                    'https://archive.ubuntu.com:443/ubuntu/',
                    'https://archive.ubuntu.com/ubuntu/?override=1'):
            with self.subTest(uri=uri):
                self.mirrors.write_bytes(good + (uri + '\tpriority:4\n').encode())
                with self.assertRaises(media.BootstrapError):
                    self.ensure()
                self.assertEqual(self.calls, [])

    def test_unknown_repeated_or_invalid_mirror_metadata_rejected(self):
        self.use_released_image_mirrors()
        for metadata in ('priority:-1', 'priority:one', 'priority:1000000000',
                         'priority:1 priority:2', 'priority:1 arch:amd64',
                         'trusted:yes', 'arch:amd64'):
            with self.subTest(metadata=metadata):
                self.mirrors.write_text('https://archive.ubuntu.com/ubuntu/\t' + metadata + '\n')
                with self.assertRaises(media.BootstrapError):
                    self.ensure()
                self.assertEqual(self.calls, [])
        self.mirrors.write_text('https://archive.ubuntu.com/ubuntu/ priority:1\n')
        with self.assertRaises(media.BootstrapError):
            self.ensure()
        self.assertEqual(self.calls, [])

    def test_mirror_comments_blank_lines_and_optional_priority_preserved(self):
        self.use_released_image_mirrors()
        data = b'# runner comment\n\nhttps://archive.ubuntu.com/ubuntu/\nhttps://security.ubuntu.com/ubuntu/\t priority:3 \n'
        self.mirrors.write_bytes(data)
        result = self.ensure()
        self.assertEqual([entry['priority'] for entry in result['mirror_list']['mirrors']], [None, 3])
        self.assertEqual(self.mirrors.read_bytes(), data)

    def test_mirror_change_after_update_blocks_install(self):
        self.use_released_image_mirrors()
        def mutate_after_update(command, **kwargs):
            result = self.run_command(command, **kwargs)
            if 'update' in command:
                self.mirrors.write_bytes(b'https://packages.microsoft.com/ubuntu/26.04/prod\n')
            return result
        with self.assertRaises(media.BootstrapError):
            self.ensure(run=mutate_after_update)
        self.assertEqual(len(self.calls), 1)
        self.assertFalse(self.installed)

    def test_mirror_change_after_install_is_not_reported_ready(self):
        self.use_released_image_mirrors()
        def mutate_after_install(command, **kwargs):
            result = self.run_command(command, **kwargs)
            if 'install' in command:
                self.mirrors.write_bytes(b'changed during fixture command')
            return result
        with self.assertRaises(media.BootstrapError):
            self.ensure(run=mutate_after_install)

    def test_rejected_uri_identity_redacts_credentials_query_and_arbitrary_path(self):
        uri = 'https://private-user:private-password@archive.ubuntu.com/private-path?private-query#private-fragment'
        with self.assertRaises(media.BootstrapError) as error:
            media.validate_archive_uri(uri)
        message = str(error.exception)
        for private in ('private-user', 'private-password', 'private-path', 'private-query', 'private-fragment'):
            self.assertNotIn(private, message)
        self.assertIn('https', message)
        self.assertIn('archive.ubuntu.com', message)
        with self.assertRaises(media.BootstrapError) as error:
            media.validate_archive_uri('mirror+file:/etc/apt/apt-mirrors.txt')
        self.assertIn('mirror+file', str(error.exception))
        self.assertIn('/etc/apt/apt-mirrors.txt', str(error.exception))


    def test_update_failure_prevents_install_and_readiness(self):
        def fail_update(command, **kwargs):
            self.calls.append((command, kwargs))
            # Real child-process failure; it stands in for APT and installs nothing.
            return subprocess.run([sys.executable, '-c', 'raise SystemExit(100)'], check=True)
        with self.assertRaises(subprocess.CalledProcessError) as error:
            self.ensure(run=fail_update)
        self.assertEqual(error.exception.returncode, 100)
        self.assertEqual(len(self.calls), 1)
        self.assertEqual(self.sources.read_bytes(), self.source_bytes)

    def test_install_failure_is_not_reported_ready(self):
        def fail_install(command, **kwargs):
            if 'install' in command:
                self.calls.append((command, kwargs))
                return subprocess.run([sys.executable, '-c', 'raise SystemExit(100)'], check=True)
            return self.run_command(command, **kwargs)
        with self.assertRaises(subprocess.CalledProcessError):
            self.ensure(run=fail_install)
        self.assertEqual(len(self.calls), 2)

    def test_missing_tool_after_successful_install_rejected(self):
        def omit_tools(command, **kwargs):
            self.calls.append((command, kwargs))
            return subprocess.CompletedProcess(command, 0)
        with self.assertRaises(media.BootstrapError):
            self.ensure(run=omit_tools)
        self.assertEqual(len(self.calls), 2)

    def test_broken_existing_binary_is_not_accepted(self):
        self.installed = True
        def broken(command, **kwargs):
            raise subprocess.CalledProcessError(9, command)
        with self.assertRaises(subprocess.CalledProcessError):
            self.ensure(run=broken)

    def test_original_source_or_keyring_changes_fail_closed(self):
        for path in [self.sources, self.keyring]:
            with self.subTest(path=path):
                self.sources.write_bytes(self.source_bytes)
                self.keyring.write_bytes(b'fixture keyring; not a genuine signing test')
                self.installed = False
                def changed(command, **kwargs):
                    result = self.run_command(command, **kwargs)
                    if 'install' in command:
                        path.write_bytes(b'changed during fixture command')
                    return result
                with self.assertRaises(media.BootstrapError):
                    self.ensure(run=changed)

    def test_cli_preserves_dependency_failure_code(self):
        with mock.patch.object(media, 'ensure_media_tools', side_effect=subprocess.CalledProcessError(100, ['apt-get'])):
            self.assertEqual(media.main(), 100)

    def test_all_three_bootstrap_sites_use_the_shared_helper(self):
        workflow = (ROOT / '.github/workflows/foundation-check.yml').read_text()
        harness = (ROOT / 'tools/unbound_reach_evidence.sh').read_text()
        command = 'python3 tools/ensure_native_media_tools.py'
        self.assertEqual(workflow.count(command), 2)
        self.assertEqual(harness.count(command), 1)
        self.assertNotIn('apt-get', workflow)
        self.assertNotIn('apt-get', harness)


if __name__ == '__main__':
    unittest.main()
