import hashlib
import importlib.util
import tempfile
import unittest
import zipfile
from pathlib import Path

spec = importlib.util.spec_from_file_location('signing', Path(__file__).resolve().parents[1] / 'tools/android/signing_continuity.py')
p = importlib.util.module_from_spec(spec); spec.loader.exec_module(p)
CERT = 'aa51170514adde5102cb667f0842e62d3fd13e923e8807342c93ce3f1b13afb9'
BADGING = "package: name='com.sire.aetherfall.installcheck' versionCode='4' versionName='0.4.0-installcheck'"
SIG = f'''Verifies
Verified using v2 scheme (APK Signature Scheme v2): true
Verified using v3 scheme (APK Signature Scheme v3): true
Number of signers: 1
V3.0 Signer: certificate SHA-256 digest: {CERT}
'''

class IdentityTests(unittest.TestCase):
    def check(self, badging=BADGING, sig=SIG, cert=CERT, target='4', prior='0'):
        p.verify_identity(badging, sig, cert, target, prior)
    def test_real_report_format(self): self.check()
    def test_input_package_preflight(self): p.verify_package_version(BADGING,'4','3')
    def test_input_package_wrong_version(self):
        with self.assertRaises(ValueError): p.verify_package_version(BADGING,'5','3')
    def test_input_package_wrong_name(self):
        with self.assertRaises(ValueError): p.verify_package_version(BADGING.replace('installcheck','autotour'),'4','3')
    def test_input_package_stale(self):
        with self.assertRaises(ValueError): p.verify_package_version(BADGING,'4','4')
    def test_older_report_format(self): self.check(sig=SIG.replace('V3.0 Signer:', 'Signer #1'))
    def test_changed_key(self):
        with self.assertRaises(ValueError): self.check(cert='a'*64)
    def test_missing_pin(self):
        with self.assertRaises(ValueError): self.check(cert='')
    def test_same_version(self):
        with self.assertRaises(ValueError): self.check(prior='4')
    def test_downgrade(self):
        with self.assertRaises(ValueError): self.check(prior='5')
    def test_wrong_package(self):
        with self.assertRaises(ValueError): self.check(badging=BADGING.replace('installcheck','autotour'))
    def test_wrong_version(self):
        with self.assertRaises(ValueError): self.check(target='5')
    def test_v2_required(self):
        with self.assertRaises(ValueError): self.check(sig=SIG.replace('v2): true','v2): false'))
    def test_v3_required(self):
        with self.assertRaises(ValueError): self.check(sig=SIG.replace('v3): true','v3): false'))
    def test_multiple_signers(self):
        with self.assertRaises(ValueError): self.check(sig=SIG.replace('signers: 1','signers: 2'))
    def test_duplicate_cert(self):
        with self.assertRaises(ValueError): self.check(sig=SIG+f'Signer #2 certificate SHA-256 digest: {CERT}\n')
    def test_invalid_version(self):
        with self.assertRaises(ValueError): self.check(target='04')

class ArchiveTests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(); self.addCleanup(self.tmp.cleanup)
        self.dir=Path(self.tmp.name); self.archive=self.dir/'artifact.zip';self.output=self.dir/'input.apk'
        self.source='1'*40; self.repo='owner/repo'; self.data=b'fixture bytes only, not an Android package'
        self.evidence=f'source_pr_head={self.source}\nsource_checkout_commit={self.source}\npackage={p.PACKAGE}\nsigning_mode=disposable-debug-key-no-upgrade-guarantee\n'
        self.run=dict(repository={'full_name':self.repo},head_repository={'full_name':self.repo},path=p.WORKFLOW,status='completed',conclusion='success',head_sha=self.source,event='workflow_dispatch',head_branch='main',id=123)
        self.artifact=dict(name=p.ARTIFACT,expired=False,workflow_run={'id':123,'head_sha':self.source,'head_branch':'main'})
        self.write()
    def write(self, extra=None):
        with zipfile.ZipFile(self.archive,'w') as z:
            z.writestr(p.APK,self.data);z.writestr('BUILD_EVIDENCE.txt',self.evidence)
            if extra: z.writestr(*extra)
        self.zip_sha=hashlib.sha256(self.archive.read_bytes()).hexdigest();self.artifact['digest']='sha256:'+self.zip_sha
    def check(self, **kw):
        opts=dict(repo=self.repo,source=self.source,archive_sha=self.zip_sha,apk_sha=hashlib.sha256(self.data).hexdigest(),output=self.output);opts.update(kw)
        p.verify_archive(self.archive,self.artifact,self.run,**opts)
    def test_expected_archive(self): self.check();self.assertEqual(self.output.read_bytes(),self.data)
    def test_archive_hash_mismatch(self):
        with self.assertRaises(ValueError): self.check(archive_sha='a'*64)
    def test_apk_hash_mismatch(self):
        with self.assertRaises(ValueError): self.check(apk_sha='a'*64)
    def test_expired(self):
        self.artifact['expired']=True
        with self.assertRaises(ValueError): self.check()
    def test_wrong_run(self):
        self.artifact['workflow_run']['id']=456
        with self.assertRaises(ValueError): self.check()
    def test_fork(self):
        self.run['head_repository']['full_name']='fork/repo'
        with self.assertRaises(ValueError): self.check()
    def test_wrong_source(self):
        with self.assertRaises(ValueError): self.check(source='2'*40)
    def test_failed_run(self):
        self.run['conclusion']='failure'
        with self.assertRaises(ValueError): self.check()
    def test_wrong_workflow(self):
        self.run['path']='.github/workflows/other.yml'
        with self.assertRaises(ValueError): self.check()
    def test_malformed_evidence(self):
        self.evidence+='source_pr_head=duplicate\n';self.write()
        with self.assertRaises(ValueError): self.check()
    def test_wrong_signing_mode(self):
        self.evidence=self.evidence.replace('disposable-debug-key-no-upgrade-guarantee','stable');self.write()
        with self.assertRaises(ValueError): self.check()
    def test_no_untrusted_extraction(self):
        self.write(('../escape',b'not extracted'));self.check();self.assertFalse((self.dir.parent/'escape').exists())
    def test_pull_request_rejected(self):
        self.run['event']='pull_request'
        with self.assertRaises(ValueError): self.check()
    def test_feature_branch_rejected(self):
        self.run['head_branch']='feature/review'
        with self.assertRaises(ValueError): self.check()
    def test_artifact_feature_branch_rejected(self):
        self.artifact['workflow_run']['head_branch']='feature/review'
        with self.assertRaises(ValueError): self.check()
    def test_merge_checkout_rejected(self):
        self.evidence=self.evidence.replace('source_checkout_commit='+self.source,'source_checkout_commit='+'2'*40);self.write()
        with self.assertRaises(ValueError): self.check()
    def test_missing_checkout_rejected(self):
        self.evidence=self.evidence.replace('source_checkout_commit='+self.source+'\n','');self.write()
        with self.assertRaises(ValueError): self.check()
    def test_no_overwrite(self):
        self.output.write_bytes(b'untouched')
        with self.assertRaises(FileExistsError): self.check()
        self.assertEqual(self.output.read_bytes(),b'untouched')

if __name__=='__main__':unittest.main()
