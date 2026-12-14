"""Adversarial orchestration tests. Fixtures/mocked media are not game runtime proof."""
import copy
import importlib.util
import json
from pathlib import Path
import re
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
        (folder / 'boot.log').write_text(groups.BOOT_MARKER+'\n')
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
        self.assertEqual(len(plan),53)
        self.assertEqual((len(cases['Damage']),sum(cases['Damage'].values())),(12,53))
        self.assertEqual((len(cases['Tank']),sum(cases['Tank'].values())),(11,52))
        self.assertEqual(sum(len(o['images']) for t in plan for o in t['operations']),89)
        self.assertEqual(sum(bool(o['video']) for t in plan if not t.get('role') for o in t['operations'])+2,8)
        self.assertEqual(len(groups.HEADLESS),31)

    def test_integration_regressions_are_sealed_before_capture(self):
        self.assertEqual(groups.HEADLESS['private_lan'], 'PRIVATE_LAN_TWO_PROCESS_PASS')
        self.assertIn('starfall_intent_order', groups.HEADLESS)
        self.assertIn('reach_controller_ownership', groups.HEADLESS)
        script = (ROOT / 'tools/unbound_reach_evidence.sh').read_text()
        self.assertLess(script.index('tools/verify_private_lan.py --project'), script.index('seal-prepared'))
        workflow=(ROOT/'.github/workflows/foundation-check.yml').read_text()
        self.assertNotIn('--import',workflow)
        self.assertNotIn('--quit-after 5',workflow)
        self.assertEqual(script.count('--import 2>&1'),1)
        self.assertLess(script.index('unzip -q "$source_zip"'),script.index('--import 2>&1'))
        self.assertLess(script.index('--import 2>&1'),script.index('--quit-after 5'))
        self.assertLess(script.index('--quit-after 5'),script.index('res://tests/xbox_range_test.gd'))
        self.assertLess(script.index('AETHERFALL_IMPORT_BOOT_PASS'),script.index('seal-prepared'))
        self.assertIn('"$OUT/boot.log"; then exit 1; fi',script)
        shard=(ROOT/'tools/unbound_reach_evidence_shards.py').read_text()
        for source in (script,shard):
            self.assertNotIn('filesystem/import/use_multiple_threads',source)
            self.assertNotIn('editor_settings-4.7.tres',source)
            for key in ('XDG_DATA_HOME','XDG_CONFIG_HOME','XDG_CACHE_HOME'):
                self.assertIn(key,source)
        self.assertIn("run_logged([godot,'--headless','--path',str(project),'--import']",shard)

    def test_prepared_boot_receipt_is_mandatory_even_if_resealed(self):
        folder,data=self.prepared()
        groups.read_prepared(folder)
        boot=folder/'boot.log'
        for contents in (None,'No successful boot\n',groups.BOOT_MARKER+'\nERROR: bad boot\n'):
            with self.subTest(contents=contents):
                if contents is None:
                    boot.unlink(missing_ok=True)
                else:
                    boot.write_text(contents)
                data['native_artifacts']=[f for f in groups.file_manifest(folder,exclude=('prepared-source.json',)) if f['path']!=groups.SOURCE_ZIP]
                groups.write_json(folder/'prepared-source.json',data)
                self.assertRaises(groups.EvidenceError,groups.read_prepared,folder)

    def test_audio_shutdown_regression_is_required_by_preparation(self):
        self.assertEqual(groups.HEADLESS['capture_audio_shutdown'],'CAPTURE_AUDIO_SHUTDOWN_PASS:')
        shell=(groups.ROOT/'tools/unbound_reach_evidence.sh').read_text()
        self.assertIn('res://tests/capture_audio_shutdown_test.gd',shell)
        self.assertIn('"$OUT/capture_audio_shutdown.log"',shell)
        self.assertIn("if grep -Eiq '(SCRIPT ERROR|ERROR|FATAL):'",shell)

    def test_every_graphical_exit_awaits_audio_teardown(self):
        # Follow the real plan and GDScript inheritance, including Tank -> Damage.
        # A newly added capture driver cannot silently reintroduce bare quit().
        suites={op['suite'] for target in groups.plan() for op in target['operations']}
        for suite in sorted(suites):
            with self.subTest(suite=suite):
                path=ROOT/'game/tests'/(suite+'.gd')
                source=path.read_text()
                self.assertNotRegex(source,r'\bquit\s*\(')
                calls=list(re.finditer(r'\bShutdown\.finish\(',source))
                self.assertTrue(calls,'Every capture driver must finalize explicitly')
                for call in calls:
                    self.assertRegex(source[:call.start()],r'\bawait\s*$')
                inherited=source
                seen={path}
                while not re.search(r'^const Shutdown := preload\("res://tests/capture_audio_shutdown.gd"\)',inherited,re.M):
                    parent=re.search(r'^extends "res://([^\"]+)"',inherited,re.M)
                    self.assertIsNotNone(parent,'Capture finalizer must resolve to the real helper')
                    path=ROOT/'game'/parent.group(1)
                    self.assertNotIn(path,seen,'GDScript inheritance must not cycle')
                    seen.add(path)
                    inherited=path.read_text()

    def test_async_failure_and_shard_callers_are_awaited(self):
        helpers={
            'unified_playtest_capture': ['fail'],
            'thorndell_motion_capture': ['_fail'],
            'tank_reach_views_test': ['configure_capture_shard'],
            'damage_reach_views_test': ['configure_capture_shard'],
            'reach_hero_playtest_test': ['open_hub_and_picker'],
        }
        for suite,names in helpers.items():
            source=(ROOT/'game/tests'/(suite+'.gd')).read_text()
            for line in source.splitlines():
                if line.lstrip().startswith(('func ','#')):
                    continue
                for name in names:
                    for call in re.finditer(r'\b'+name+r'\(',line):
                        with self.subTest(suite=suite,call=line.strip()):
                            self.assertRegex(line[:call.start()],r'\bawait\s*$')

    def test_sequential_touch_ui_contract_is_preserved(self):
        targets={t['id']:t for t in groups.plan()}
        self.assertEqual(targets['thorndell-trial']['operations'][0]['values']['AF_FORCE_TOUCH_UI'],'1')
        self.assertEqual(targets['thorndell-motion']['operations'][0]['values']['AF_FORCE_TOUCH_UI'],'0')
        self.assertEqual(targets['unified-startup']['operations'][0]['values']['AF_FORCE_TOUCH_UI'],'1')
        for key in ['lockjaw-trial','kumbralo-trial','hero-roster','dreadhull-drill','roster-practice']:
            op=targets[key]['operations'][0]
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
        op=next(t for t in groups.plan() if t['id']=='kraitor-motion')['operations'][0]
        self.assertRaises(groups.EvidenceError,groups.expected_video_frames,op,'')
        self.assertRaises(groups.EvidenceError,groups.expected_video_frames,op,'KRAITOR_V5_MOTION_PASS: 0 ')
        self.assertRaises(groups.EvidenceError,groups.expected_video_frames,op,'KRAITOR_V5_MOTION_PASS: 177 ',177)
        self.assertEqual(groups.expected_video_frames(op,'KRAITOR_V5_MOTION_PASS: 178 ',178),178)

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


    def test_every_semantic_phase_is_mandatory_and_has_its_own_marker(self):
        required={
            'kraitor_trial_test': {'third_person','first_person','motion'},
            'nyxara_trial_test': {'combat','motion'},
            'syphra_trial_test': {'model_sonar','perch','beacon_return','beacon_expiry','combat'},
            'command_menu_test': {'gallery','practice','aimdash','escort','portals','compact'},
            'reach_hero_playtest_test': {'hub','roster_tank_damage','roster_support_archive','controls'},
        }
        found={key:set() for key in required}
        for target in groups.plan():
            for op in target['operations']:
                phase=op['values'].get('AF_SECONDARY_CAPTURE_PHASE')
                if phase is None:
                    continue
                self.assertIn(op['suite'],required)
                self.assertIn(phase,required[op['suite']])
                self.assertNotIn(phase,found[op['suite']])
                found[op['suite']].add(phase)
                self.assertIn(op['suite'].upper().removesuffix('_TEST')+'_PHASE_PASS: phase='+phase,op['markers'])
                self.assertNotIn(op['suite'].upper().removesuffix('_TEST')+'_PASS:',op['markers'])
        self.assertEqual(found,required)

    def test_all_six_secondary_movie_frame_contracts_are_intact(self):
        actual={op['video']['file']:op['video']['count'] for target in groups.plan()
                if not target.get('role') for op in target['operations'] if op['video']}
        self.assertEqual(actual,{
            'Nyxara_V4_Reach.mp4':150,'Kraitor_V5_Motion.mp4':178,
            'Syphra_V4_Motion.mp4':152,'range-interactions.mp4':180,
            'unified-startup-drills.mp4':240,'ThornDell_Motion.mp4':168,
        })
        self.assertEqual(sum(actual.values())+53*14+52*14,2538)

    def test_matrix_prioritizes_long_jobs_without_mutating_canonical_plan(self):
        before=groups.plan()
        rows=groups.capture_matrix()['include']
        self.assertEqual([r['job_timeout'] for r in rows],sorted((r['job_timeout'] for r in rows),reverse=True))
        self.assertEqual(rows[0]['target'],'unified-startup')
        self.assertLess([r['target'] for r in rows].index('range-interactions'),23)
        self.assertEqual(groups.plan(),before)
        self.assertTrue(before[0]['id'].startswith('damage-CHR_'))

    def test_scheduling_is_bounded_and_matches_every_capture_target(self):
        plan=groups.plan();matrix=groups.capture_matrix()
        self.assertEqual(set(matrix),{'include'})
        self.assertEqual(len(matrix['include']),53)
        self.assertEqual({x['target'] for x in matrix['include']},{t['id'] for t in plan})
        for row in matrix['include']:
            budget=groups.capture_budget(row['target'])
            self.assertEqual(row['job_timeout'],budget['job_minutes'])
            self.assertLessEqual(row['job_timeout'],50)
            self.assertGreater(row['job_timeout'],0)
            if row['target']=='damage-CHR_Syphra':
                self.assertEqual(row['job_timeout'],20)
            elif row['target'].startswith(('tank-CHR_','damage-CHR_','command-')):
                self.assertEqual(row['job_timeout'],14)
        self.assertEqual(groups.capture_budget('range-interactions')['job_minutes'],45)
        self.assertEqual(groups.capture_budget('unified-startup')['job_minutes'],50)
        for target in plan:
            self.assertEqual(len(target['operations']),1)
            self.assertEqual(target['operations'][0]['timeout'],groups.capture_budget(target['id'])['operation_seconds'])

    def test_unknown_nonpositive_and_excessive_budgets_fail_closed(self):
        self.assertRaises(groups.EvidenceError,groups.capture_budget,'unknown')
        for units in [0,-1,True,100000]:
            with self.subTest(units=units),mock.patch.dict(groups.SECONDARY_BUDGET_UNITS,{'command-gallery':units}):
                self.assertRaises(groups.EvidenceError,groups.capture_budget,'command-gallery')

    def test_a_missing_semantic_phase_cannot_be_replaced_by_other_passes(self):
        folder,_=self.prepared();lanes=self.root/'lanes';lanes.mkdir()
        for target in groups.plan():
            if target['id']=='syphra-beacon-expiry':continue
            p=lanes/target['id'];p.mkdir();groups.write_json(p/'lane.json',{'target':target['id']})
        out=self.root/'out'
        with self.assertRaisesRegex(groups.EvidenceError,'syphra-beacon-expiry'):
            groups.collect(folder,lanes,out)
        self.assertEqual(json.loads((out/'collection.json').read_text())['state'],'INCOMPLETE')

    def test_full_or_wrong_phase_markers_cannot_stand_in_for_the_required_phase(self):
        log=self.root/'phase.log'
        for text in ['SYPHRA_TRIAL_PASS: full fixture',
                     'SYPHRA_TRIAL_PHASE_PASS: phase=perch',
                     'SYPHRA_TRIAL_PHASE_PASS: phase=beacon_expiry_fake']:
            log.write_text(text+'\n')
            self.assertRaises(groups.EvidenceError,groups.validate_log,log,['SYPHRA_TRIAL_PHASE_PASS: phase=beacon_expiry'])
        log.write_text('SYPHRA_TRIAL_PHASE_PASS: phase=beacon_expiry\n')
        groups.validate_log(log,['SYPHRA_TRIAL_PHASE_PASS: phase=beacon_expiry'])

    def test_capture_budget_changes_cannot_expand_hero_or_total_work_silently(self):
        hero=[target for target in groups.plan() if target.get('role')]
        self.assertEqual(len(hero),23)
        self.assertEqual({t['id']:t['operations'][0]['timeout'] for t in hero
                          if t['operations'][0]['timeout']!=620},{'damage-CHR_Syphra':960})
        self.assertEqual(sum(t['casts'] for t in hero if t['role']=='Damage'),53)
        self.assertEqual(sum(t['casts'] for t in hero if t['role']=='Tank'),52)
        workflow=(ROOT/'.github/workflows/foundation-check.yml').read_text()
        self.assertIn('max-parallel: 12',workflow)
        self.assertIn('timeout-minutes: '+chr(36)+'{{ matrix.job_timeout }}',workflow)
        self.assertNotIn('retention-days: 14',workflow)
        self.assertIn('test "'+chr(36)+'CAPTURE_RESULT" = success',workflow)

    def test_syphra_tail_exception_changes_no_other_hero_budget_or_contract(self):
        heroes=[target for target in groups.plan() if target.get('role')]
        for target in heroes:
            with self.subTest(target=target['id']):
                budget=groups.capture_budget(target['id'])
                expected=(960,20) if target['id']=='damage-CHR_Syphra' else (620,14)
                self.assertEqual((budget['operation_seconds'],budget['job_minutes']),expected)
                self.assertEqual(target['operations'][0]['timeout'],expected[0])
                self.assertEqual(target['operations'][0]['video']['count'],target['casts']*14)
        syphra=next(t for t in heroes if t['id']=='damage-CHR_Syphra')
        self.assertEqual(syphra['casts'],6)
        self.assertEqual(syphra['operations'][0]['resolution'],'854x480')
        self.assertEqual(syphra['operations'][0]['fps'],60)
        self.assertIn('casts=6 rendered_frames=84',syphra['operations'][0]['markers'][0])

if __name__=='__main__':
    unittest.main()
