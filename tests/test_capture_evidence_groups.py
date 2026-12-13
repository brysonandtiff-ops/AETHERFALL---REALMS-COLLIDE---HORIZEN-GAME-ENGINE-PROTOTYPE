"""Adversarial orchestration tests. Fixtures/mocked media are not game runtime proof."""
import copy
import importlib.util
import json
from pathlib import Path
import struct
import tempfile
import unittest
from unittest import mock
import zipfile

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('capture_groups', ROOT / 'tools/unbound_reach_evidence_shards.py')
groups = importlib.util.module_from_spec(spec)
spec.loader.exec_module(groups)

class CaptureEvidenceGroupsTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    def prepared(self):
        folder = self.root / 'prepared'; folder.mkdir()
        for stem, marker in groups.HEADLESS.items():
            (folder / (stem + '.log')).write_text(marker + '\n')
        (folder / 'import.log').write_text('Fixture import log\n')
        (folder / 'engine.txt').write_text('4.7.2.stable.official.ed1daf0bf\n')
        with zipfile.ZipFile(folder / groups.SOURCE_ZIP, 'w') as z:
            z.comment = b'a' * 40
            z.writestr('game/project.godot', '; unit fixture, never run\n')
        data = dict(schema=groups.SCHEMA, state='PREPARED_NATIVE_PASS',
            tested_commit='a'*40, source_head='b'*40, tree='c'*40,
            source_zip_sha256=groups.digest((folder / groups.SOURCE_ZIP).read_bytes()),
            plan_sha256=groups.digest(groups.canonical(groups.plan())),
            engine='4.7.2.stable.official.ed1daf0bf', source_artifact_name='fixture-source',
            native_artifacts=[f for f in groups.file_manifest(folder) if f['path'] != groups.SOURCE_ZIP])
        groups.write_json(folder/'prepared-source.json',data)
        return folder, data

    def lane(self, prepared, source_ref):
        folder = self.root/'lane'; folder.mkdir()
        target=groups.plan()[0];op=target['operations'][0]
        (folder/'import.log').write_text('Fixture import log\n')
        (folder/'engine.txt').write_text(prepared['engine']+'\n')
        (folder/op['log']).write_text('\n'.join(op['markers'])+'\n')
        for name in op['images']+[op['video']['file']]:
            p=folder/name;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b'explicit non-runtime fixture')
        probe=dict(width=854,height=480,nb_read_frames='56',duration=str(56/24))
        data=dict(schema=groups.SCHEMA,state='PASS',error=None,target=target['id'],
          source_ref_sha256=source_ref,tested_commit=prepared['tested_commit'],source_head=prepared['source_head'],
          plan_sha256=prepared['plan_sha256'],target_contract_sha256=groups.digest(groups.canonical(target)),
          videos={op['video']['file']:probe},artifacts=groups.file_manifest(folder))
        groups.write_json(folder/'lane.json',data)
        return folder,target,data,probe

    def test_original_full_media_and_action_coverage_is_explicit(self):
        plan=groups.plan();cases=groups.load_cases()
        self.assertEqual(len(plan),31)
        self.assertEqual((len(cases['Damage']),sum(cases['Damage'].values())),(12,53))
        self.assertEqual((len(cases['Tank']),sum(cases['Tank'].values())),(11,52))
        self.assertEqual(sum(len(o['images']) for t in plan for o in t['operations']),89)
        self.assertEqual(sum(bool(o['video']) for t in plan if not t.get('role') for o in t['operations'])+2,8)
        self.assertEqual(len(groups.HEADLESS),27)

    def test_sequential_touch_ui_contract_is_preserved(self):
        targets={t['id']:t for t in groups.plan()}
        self.assertEqual(targets['thorndell']['operations'][0]['values']['AF_FORCE_TOUCH_UI'],'1')
        self.assertEqual(targets['thorndell']['operations'][1]['values']['AF_FORCE_TOUCH_UI'],'0')
        self.assertEqual(targets['startup']['operations'][1]['values']['AF_FORCE_TOUCH_UI'],'1')
        for op in targets['trials']['operations']+targets['roster']['operations']:
            self.assertEqual(op['values']['AF_FORCE_TOUCH_UI'],'0')

    def test_zero_exit_media_decoder_error_is_rejected(self):
        completed=groups.subprocess.CompletedProcess(['ffprobe'],0,'metadata looks complete','decoder error')
        with mock.patch.object(groups.subprocess,'run',return_value=completed):
            self.assertRaises(groups.EvidenceError,groups.media_command,['ffprobe','fixture.mp4'])

    def test_missing_or_reduced_hero_case_is_rejected(self):
        for mutation in ['missing','lower','bool']:
            cases=groups.load_cases()
            if mutation=='missing':cases['Damage'].pop('CHR_Lockjaw')
            elif mutation=='lower':cases['Damage']['CHR_Lockjaw']=3
            else:cases['Damage']['CHR_Lockjaw']=True
            p=self.root/(mutation+'.json');groups.write_json(p,cases)
            with self.subTest(mutation=mutation),mock.patch.object(groups,'CASES',p):
                self.assertRaises(groups.EvidenceError,groups.load_cases)

    def test_native_markers_cannot_be_substrings_or_wrong_prefixes(self):
        p=self.root/'test.log'
        for text in ['','prefix STARFALL_ALPHA_PASS','STARFALL_ALPHA_PASS_FAKE','ERROR: failed\nSTARFALL_ALPHA_PASS']:
            p.write_text(text)
            self.assertRaises(groups.EvidenceError,groups.validate_log,p,['STARFALL_ALPHA_PASS'])
        p.write_text('STARFALL_ALPHA_PASS\n')
        groups.validate_log(p,['STARFALL_ALPHA_PASS'])

    def test_prepared_archive_and_all_native_logs_are_bound(self):
        folder,_=self.prepared()
        data,_=groups.read_prepared(folder)
        self.assertEqual(data['source_head'],'b'*40)
        (folder/'starfall_input_recovery.log').write_text('STARFALL_INPUT_RECOVERY_PASS\nchanged\n')
        self.assertRaises(groups.EvidenceError,groups.read_prepared,folder)

    def test_omitted_native_receipt_is_not_accepted(self):
        folder,data=self.prepared()
        data['native_artifacts'].pop()
        groups.write_json(folder/'prepared-source.json',data)
        self.assertRaises(groups.EvidenceError,groups.read_prepared,folder)

    def test_wrong_source_zip_commit_is_rejected_even_with_resealed_hash(self):
        folder,data=self.prepared()
        with zipfile.ZipFile(folder/groups.SOURCE_ZIP,'a') as z:z.comment=b'd'*40
        data['source_zip_sha256']=groups.digest((folder/groups.SOURCE_ZIP).read_bytes())
        groups.write_json(folder/'prepared-source.json',data)
        self.assertRaises(groups.EvidenceError,groups.read_prepared,folder)

    def test_workflow_expected_sha_must_match_archive(self):
        folder,_=self.prepared()
        with mock.patch.dict(groups.os.environ,{'EXPECTED_TESTED_SHA':'f'*40}):
            self.assertRaises(groups.EvidenceError,groups.read_prepared,folder)

    def test_traversal_and_symlink_paths_are_rejected(self):
        for name in ['/tmp/escape','../escape','nested/../../escape']:
            self.assertRaises(groups.EvidenceError,groups.safe_child,self.root,name)
        other=self.root/'outside';other.write_text('x')
        (self.root/'link').symlink_to(other)
        self.assertRaises(groups.EvidenceError,groups.safe_child,self.root,'link')

    def test_zip_slip_and_zip_symlink_are_rejected(self):
        for name,mode in [('../escape',0),('game/link',0o120777<<16)]:
            source=self.root/'bad.zip'
            with zipfile.ZipFile(source,'w') as z:
                item=zipfile.ZipInfo(name);item.external_attr=mode;z.writestr(item,'outside')
            self.assertRaises(groups.EvidenceError,groups.extract_game,source,self.root/'unpack')

    def test_invalid_png_fails_before_external_decoder(self):
        p=self.root/'not.png';p.write_bytes(b'not a PNG')
        with mock.patch.object(groups,'media_command') as call:
            self.assertRaises(groups.EvidenceError,groups.verify_png,p)
            call.assert_not_called()

    def test_video_frame_resolution_and_duration_must_all_match(self):
        expected=dict(width=854,height=480,nb_read_frames='56',duration=str(56/24))
        for key,value in [('nb_read_frames','55'),('width',426),('duration','1.0')]:
            wrong=dict(expected);wrong[key]=value
            with self.subTest(key=key),mock.patch.object(groups,'media_command',return_value=json.dumps({'streams':[wrong]})):
                self.assertRaises(groups.EvidenceError,groups.verify_video,self.root/'fixture.mp4',56,'854x480')
        with mock.patch.object(groups,'media_command',return_value=json.dumps({'streams':[expected]})):
            groups.verify_video(self.root/'fixture.mp4',56,'854x480')

    def test_rendered_frame_count_cannot_omit_raw_frames(self):
        op=groups.plan()[0]['operations'][0]
        self.assertRaises(groups.EvidenceError,groups.expected_video_frames,op,'',55)
        self.assertEqual(groups.expected_video_frames(op,'',56),56)

    def test_dynamic_motion_requires_native_count_marker(self):
        op=next(t for t in groups.plan() if t['id']=='kraitor')['operations'][0]
        self.assertRaises(groups.EvidenceError,groups.expected_video_frames,op,'')
        self.assertRaises(groups.EvidenceError,groups.expected_video_frames,op,'KRAITOR_V5_MOTION_PASS: 0 ')
        self.assertEqual(groups.expected_video_frames(op,'KRAITOR_V5_MOTION_PASS: 150 ',150),150)

    def test_lane_requires_same_source_and_unchanged_files(self):
        folder,_=self.prepared();prepared,ref=groups.read_prepared(folder)
        lane,target,data,probe=self.lane(prepared,ref)
        with mock.patch.object(groups,'verify_png'),mock.patch.object(groups,'verify_video',return_value=probe):
            groups.validate_lane(lane,target,prepared,ref)
        data['source_head']='e'*40;groups.write_json(lane/'lane.json',data)
        self.assertRaises(groups.EvidenceError,groups.validate_lane,lane,target,prepared,ref)
        data['source_head']=prepared['source_head'];groups.write_json(lane/'lane.json',data)
        (lane/'extra.txt').write_text('unrecorded')
        self.assertRaises(groups.EvidenceError,groups.validate_lane,lane,target,prepared,ref)

    def test_failed_or_inconsistent_lane_never_becomes_pass(self):
        folder,_=self.prepared();prepared,ref=groups.read_prepared(folder)
        lane,target,data,_=self.lane(prepared,ref)
        for change in [{'state':'FAILED'},{'error':'process cancelled'}]:
            changed=dict(data);changed.update(change);groups.write_json(lane/'lane.json',changed)
            self.assertRaises(groups.EvidenceError,groups.validate_lane,lane,target,prepared,ref)

    def test_resealed_log_with_error_is_rejected(self):
        folder,_=self.prepared();prepared,ref=groups.read_prepared(folder)
        lane,target,data,_=self.lane(prepared,ref)
        p=lane/target['operations'][0]['log'];p.write_text(p.read_text()+'SCRIPT ERROR: test failed\n')
        data['artifacts']=groups.file_manifest(lane);groups.write_json(lane/'lane.json',data)
        self.assertRaises(groups.EvidenceError,groups.validate_lane,lane,target,prepared,ref)

    def test_collector_rejects_missing_groups_and_records_incomplete(self):
        folder,_=self.prepared();lanes=self.root/'lanes';lanes.mkdir();out=self.root/'collected'
        self.assertRaises(groups.EvidenceError,groups.collect,folder,lanes,out)
        self.assertEqual(json.loads((out/'collection.json').read_text())['state'],'INCOMPLETE')

    def test_collector_rejects_duplicate_groups(self):
        folder,_=self.prepared();lanes=self.root/'lanes';lanes.mkdir();target=groups.plan()[0]['id']
        for name in ['one','two']:
            p=lanes/name;p.mkdir();groups.write_json(p/'lane.json',{'target':target})
        self.assertRaises(groups.EvidenceError,groups.collect,folder,lanes,self.root/'out')

    def test_unknown_group_cannot_launch_engine(self):
        with mock.patch.object(groups,'read_prepared') as source,mock.patch.object(groups.subprocess,'run') as run:
            self.assertRaises(groups.EvidenceError,groups.capture,self.root,self.root/'out','unknown')
            source.assert_not_called();run.assert_not_called()

if __name__=='__main__':
    unittest.main()
