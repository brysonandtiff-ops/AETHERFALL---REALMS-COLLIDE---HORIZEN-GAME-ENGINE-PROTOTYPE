#!/usr/bin/env python3
"""Bounded native capture groups and a fail-closed, same-source evidence collector.

No result here certifies a physical device, production frame rate or visual canon.
The default shell runner still performs the original complete sequential capture.
"""
from __future__ import annotations
import argparse
import copy
import math
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import time
import zipfile

ROOT = Path(__file__).resolve().parents[1]
CASES = ROOT / 'game/tests/reach_capture_cases.json'
SCHEMA = 'aetherfall.capture-groups.v1'
SOURCE_ZIP = 'Unbound-Reach-Godot-Project.zip'
BOOT_MARKER = 'AETHERFALL_IMPORT_BOOT_PASS'
ERROR = re.compile(r'(SCRIPT ERROR|ERROR|FATAL):')
SCOPE = 'Native Godot 4.8 Linux software-rendered scripted capture; not physical-device, human-input, production-FPS or release acceptance.'
HEADLESS = {
    'capture_audio_shutdown': 'CAPTURE_AUDIO_SHUTDOWN_PASS:',
    'xbox': 'XBOX_RANGE_NATIVE_PASS:', 'startup': 'AETHERFALL_UNIFIED_STARTUP_PASS:',
    'native': 'UNBOUND_REACH_NATIVE_PASS:', 'thorndell': 'THORNDELL_TRIAL_PASS:',
    'lockjaw': 'LOCKJAW_TRIAL_PASS:', 'kumbralo': 'KUMBRALO_TRIAL_PASS:',
    **{x: x.upper() + '_PASS:' for x in ('hero_roster', 'dreadhull_drill', 'roster_practice',
       'reach_hero_playtest', 'command_menu', 'reach_ui', 'reach_environment', 'syphra_trial',
       'kraitor_trial', 'nyxara_trial', 'tank_reach_views', 'damage_reach_views')},
    **{x: x.upper() + '_PASS' for x in ('starfall_match', 'starfall_alpha', 'starfall_kit',
       'starfall_team', 'starfall_feel', 'starfall_arrival', 'starfall_light', 'starfall_routes',
       'starfall_input_recovery', 'starfall_intent_order', 'reach_controller_ownership',
       'starfall_feedback', 'starfall_teamplay', 'starfall_gap')},
    'private_lan': 'PRIVATE_LAN_TWO_PROCESS_PASS',
}

class EvidenceError(RuntimeError):
    pass

def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()

def canonical(value) -> bytes:
    return json.dumps(value, sort_keys=True, separators=(',', ':')).encode()

def write_json(path: Path, value) -> None:
    path.write_text(json.dumps(value, indent=2) + '\n', encoding='utf-8')

def require(condition: bool, message: str) -> None:
    if not condition:
        raise EvidenceError(message)

def load_cases() -> dict:
    data = json.loads(CASES.read_text())
    require(set(data) == {'Damage', 'Tank'}, 'Unexpected capture roles')
    for role, heroes, casts in [('Damage', 12, 53), ('Tank', 11, 52)]:
        require(len(data[role]) == heroes, f'{role}: complete hero coverage required')
        require(all(re.fullmatch(r'CHR_[A-Za-z0-9_]+', k) and type(v) is int and v > 0
                    for k, v in data[role].items()), f'{role}: invalid capture case')
        require(sum(data[role].values()) == casts, f'{role}: all original action slots required')
    return data

def operation(suite, timeout, resolution, fps, paths, images, markers=None,
              video=None, values=None, copies=None, log=None):
    return dict(suite=suite, timeout=timeout, resolution=resolution, fps=fps,
                paths=paths, images=images, markers=markers or [suite.upper().replace('_TEST', '') + '_PASS:'],
                video=video, values=values or {}, copies=copies or {}, log=log or suite + '-graphics.log')

def film(name, directory, count=None, marker=None):
    return dict(file=name, directory=directory, count=count, count_marker=marker, fps=24)

def plan() -> list[dict]:
    result = []
    for role, cases in load_cases().items():
        for hero, casts in cases.items():
            low = role.lower(); target = low + '-' + hero
            images = [f'{low}-views/{hero}-third-person.png', f'{low}-views/{hero}-first-person.png']
            if role == 'Damage' and hero == 'CHR_Lockjaw': images += ['damage-views/Reach_Twilight_Hub.png']
            if role == 'Damage' and hero == 'CHR_Syphra': images += ['damage-views/Reach_Twilight_Arena.png']
            op = operation(low + '_reach_views_test', capture_budget(target)['operation_seconds'], '854x480', 60,
                 {f'AF_{role.upper()}_CAPTURE_DIR': low + '-views', f'AF_{role.upper()}_FRAME_DIR': 'frames/' + low},
                 images, [f'{role.upper()}_REACH_VIEWS_SHARD_PASS: hero={hero} casts={casts} rendered_frames={casts * 14}'],
                 film(role + '_' + hero + '.mp4', 'frames/' + low, casts * 14),
                 {'AF_REACH_CAPTURE_HERO': hero}, log=low + '-graphics.log')
            result.append(dict(id=target, role=role, hero=hero, casts=casts, operations=[op]))
    result += [
      dict(id='nyxara', operations=[operation('nyxara_trial_test',215,'960x540',60,
        {'AF_NYXARA_CAPTURE_DIR':'.','AF_NYXARA_MOTION_DIR':'frames/nyxara'},
        ['Nyxara_'+x+'.png' for x in ['Profile','Umbra_Screen','Total_Eclipse','Void_Grasp']],
        ['NYXARA_TRIAL_PASS:', 'NYXARA_V4_MOTION_PASS:'], film('Nyxara_V4_Reach.mp4','frames/nyxara',150), log='nyxara-graphics.log')]),
      dict(id='kraitor', operations=[operation('kraitor_trial_test',215,'960x540',60,
        {'AF_KRAITOR_CAPTURE_DIR':'.','AF_KRAITOR_MOTION_DIR':'frames/kraitor'},
        ['Kraitor_'+x+'.png' for x in ['Profile','Intercept','V5_First_Person','V5_Portrait']],
        ['KRAITOR_TRIAL_PASS:', 'KRAITOR_V5_MOTION_PASS:'],
        film('Kraitor_V5_Motion.mp4','frames/kraitor',marker=r'KRAITOR_V5_MOTION_PASS: (\d+) '), log='kraitor-graphics.log')]),
      dict(id='syphra', operations=[
        operation('syphra_trial_test',215,'960x540',60,{'AF_SYPHRA_CAPTURE_DIR':'.'},
          ['Syphra_'+x+'.png' for x in ['Profile','Dominion','Perch']], log='syphra-graphics.log'),
        operation('syphra_motion_capture',175,'960x540',24,{'AF_SYPHRA_MOTION_DIR':'frames/syphra'},
          ['Syphra_V4_In_Game.png'], ['SYPHRA_V4_MOTION_PASS:'],
          film('Syphra_V4_Motion.mp4','frames/syphra',marker=r'SYPHRA_V4_MOTION_PASS: (\d+) '),
          copies={'frames/syphra/frame-000.png':'Syphra_V4_In_Game.png'},log='syphra-motion.log')]),
      dict(id='reach-ui', operations=[
        operation('command_menu_test',110,'1280x720',60,{'AF_COMMAND_MENU_CAPTURE_DIR':'.'},
          ['Command_'+x+'.png' for x in ['Home','Heroes','Practice_Lab','Compact']],log='command-menu-graphics.log'),
        operation('reach_hero_playtest_test',170,'960x540',60,{'AF_REACH_HERO_CAPTURE_DIR':'.'},
          ['Reach_050_'+x+'.png' for x in ['Hub','Hero_Trials','Lockjaw','Cupcake','ThornDell_Root']],log='reach-hero-graphics.log')]),
      dict(id='startup', operations=[
        operation('unbound_reach_capture',220,'960x540',24,{'AF_CAPTURE_DIR':'frames/range'},
          ['hub.png','arena-hit.png','sniper.png','support.png'], ['UNBOUND_REACH_GRAPHICAL_CAPTURE:'],
          film('range-interactions.mp4','frames/range',180),
          copies={f'frames/range/frame-{a}.png':b+'.png' for a,b in [('015','hub'),('059','arena-hit'),('077','sniper'),('132','support')]},log='graphics.log'),
        operation('unified_playtest_capture',280,'960x540',24,{'AF_UNIFIED_CAPTURE_DIR':'frames/unified'},[],
          ['AETHERFALL_UNIFIED_VISUAL_PASS:'],film('unified-startup-drills.mp4','frames/unified',240),
          {'AF_FORCE_TOUCH_UI':'1'},log='unified-graphics.log')]),
      dict(id='thorndell', operations=[
        operation('thorndell_trial_test',180,'960x540',30,{'AF_THORNDELL_CAPTURE_DIR':'.'},
          ['ThornDell.png','ThornDell_Abilities.png'],values={'AF_FORCE_TOUCH_UI':'1'},log='thorndell-graphics.log'),
        operation('thorndell_motion_capture',180,'960x540',24,{'AF_THORNDELL_MOTION_DIR':'frames/thorndell'},[],
          ['THORNDELL_MOTION_CAPTURE_PASS:'],film('ThornDell_Motion.mp4','frames/thorndell',168),
          {'AF_FORCE_TOUCH_UI':'0'},log='thorndell-motion.log')]),
      dict(id='trials', operations=[
        operation('lockjaw_trial_test',180,'960x540',30,{'AF_LOCKJAW_CAPTURE_DIR':'.'},
          ['Lockjaw.png','Lockjaw_Rend.png'],values={'AF_FORCE_TOUCH_UI':'0'},log='lockjaw-graphics.log'),
        operation('kumbralo_trial_test',180,'960x540',30,{'AF_KUMBRALO_CAPTURE_DIR':'.'},
          ['Kumbralo.png','Kumbralo_Transport.png','Kumbralo_Mist.png'],values={'AF_FORCE_TOUCH_UI':'0'},log='kumbralo-graphics.log')]),
      dict(id='roster', operations=[
        operation('hero_roster_test',100,'960x540',30,{'AF_ROSTER_CAPTURE_DIR':'.'},
          ['Hero_Roster.png','Murkfin_Roster.png','Cupcake_Roster.png','Dreadhull_Roster.png'],values={'AF_FORCE_TOUCH_UI':'0'},log='hero_roster-graphics.log'),
        operation('dreadhull_drill_test',100,'960x540',30,{'AF_ROSTER_CAPTURE_DIR':'.'},
          ['Dreadhull_Model.png','Dreadhull_Drill.png'],values={'AF_FORCE_TOUCH_UI':'0'},log='dreadhull_drill-graphics.log'),
        operation('roster_practice_test',100,'960x540',30,{'AF_ROSTER_CAPTURE_DIR':'.'},
          ['Tidebreaker_Practice.png','Temporis_Practice.png','Cupcake_Practice.png'],values={'AF_FORCE_TOUCH_UI':'0'},log='roster_practice-graphics.log')]),
    ]
    result = split_secondary_targets(result)
    require(len(result)==53 and len({x['id'] for x in result})==53, 'All 53 capture groups are mandatory')
    return result

# The first e923 hosted run saved frame000 at14:20:54Z and frame018 at14:23:44Z.
# ZIP times have two-second precision. This170/18 sec/frame observation is a
# scheduling reference, not a claim that all scenes render at the same speed.
REFERENCE_SECONDS_PER_FRAME = 170.0 / 18.0
MAX_GROUP_MINUTES = 50
# Units are conservative source wait/frame estimates. Video frame contracts
# remain authoritative below; projected seconds are never evidence of completion.
SECONDARY_BUDGET_UNITS = {
    'kraitor-third-person': 137, 'kraitor-first-person': 147, 'kraitor-motion': 191,
    'nyxara-combat': 187, 'nyxara-motion': 206,
    'syphra-model-sonar': 52, 'syphra-perch': 194, 'syphra-beacon-return': 68,
    'syphra-beacon-expiry': 223, 'syphra-combat': 143, 'syphra-motion': 155,
    'command-gallery': 26, 'command-practice': 13, 'command-aimdash': 12,
    'command-escort': 12, 'command-portals': 12, 'command-compact': 21,
    'reach-hub': 26, 'reach-roster-tank-damage': 221,
    'reach-roster-support-archive': 122, 'reach-controls': 212,
    'range-interactions': 180, 'unified-startup': 240,
    'thorndell-trial': 139, 'thorndell-motion': 170,
    'lockjaw-trial': 148, 'kumbralo-trial': 151,
    'hero-roster': 20, 'dreadhull-drill': 96, 'roster-practice': 269,
}


def capture_budget(target_id: str) -> dict:
    hero_targets = {role.lower()+'-'+hero for role, cases in load_cases().items() for hero in cases}
    if target_id in hero_targets:
        if target_id == 'damage-CHR_Syphra':
            # Run49126520744 saved all84 frames by about529s; completion was
            # not reached by620s. Thirty required waits follow the last frame.
            # 529+30*(170/18)+120 projects933s;960s keeps a20min job margin.
            return dict(operation_seconds=960, job_minutes=20, observed_hero_group=True,
                        measured_tail_exception=True)
        return dict(operation_seconds=620, job_minutes=14, observed_hero_group=True)
    require(target_id in SECONDARY_BUDGET_UNITS, 'Unknown capture budget')
    units = SECONDARY_BUDGET_UNITS[target_id]
    require(type(units) is int and units > 0, 'Invalid capture scheduling units')
    projection = units * REFERENCE_SECONDS_PER_FRAME
    operation_seconds = math.ceil((projection + 120) / 60) * 60
    job_minutes = max(14, operation_seconds // 60 + 4)
    if target_id == 'range-interactions':
        operation_seconds, job_minutes = 2400, 45
    elif target_id == 'unified-startup':
        operation_seconds, job_minutes = 2760, 50
    require(0 < job_minutes <= MAX_GROUP_MINUTES, 'Capture budget exceeds50-minute ceiling')
    require(0 < operation_seconds <= job_minutes * 60 - 180, 'No capture setup/upload margin')
    require(operation_seconds >= math.ceil(projection + 120), 'Capture budget below recorded projection margin')
    return dict(operation_seconds=operation_seconds, job_minutes=job_minutes,
                scheduling_units=units, reference_seconds_per_frame=REFERENCE_SECONDS_PER_FRAME,
                projected_render_seconds=round(projection, 3), projection_only=True,
                scene_variation_and_warmup_seconds=120)


def capture_matrix() -> dict:
    rows = [dict(target=t['id'], job_timeout=capture_budget(t['id'])['job_minutes']) for t in plan()]
    # Schedule long recordings first without changing the canonical capture/collector order.
    return {'include': sorted(rows, key=lambda row: -row['job_timeout'])}


def split_secondary_targets(original: list[dict]) -> list[dict]:
    old = {t['id']: t for t in original}
    result = [t for t in original if t.get('role')]

    def add(target_id, parent, index=0, *, phase=None, images=None, path_keys=None,
            markers=None, video=True):
        op = copy.deepcopy(old[parent]['operations'][index])
        if images is not None:
            op['images'] = images
        if path_keys is not None:
            op['paths'] = {key: op['paths'][key] for key in path_keys}
        if phase is not None:
            op['values']['AF_SECONDARY_CAPTURE_PHASE'] = phase
        if markers is not None:
            op['markers'] = markers
        if not video:
            op['video'] = None
        op['timeout'] = capture_budget(target_id)['operation_seconds']
        result.append(dict(id=target_id, operations=[op]))

    add('nyxara-combat', 'nyxara', phase='combat',
        path_keys=['AF_NYXARA_CAPTURE_DIR'], video=False,
        markers=['NYXARA_TRIAL_PHASE_PASS: phase=combat'])
    add('nyxara-motion', 'nyxara', phase='motion', images=[],
        path_keys=['AF_NYXARA_MOTION_DIR'],
        markers=['NYXARA_TRIAL_PHASE_PASS: phase=motion', 'NYXARA_V4_MOTION_PASS:'])
    add('kraitor-third-person', 'kraitor', phase='third_person',
        images=['Kraitor_Profile.png', 'Kraitor_Intercept.png'],
        path_keys=['AF_KRAITOR_CAPTURE_DIR'], video=False,
        markers=['KRAITOR_TRIAL_PHASE_PASS: phase=third_person'])
    add('kraitor-first-person', 'kraitor', phase='first_person',
        images=['Kraitor_V5_First_Person.png', 'Kraitor_V5_Portrait.png'],
        path_keys=['AF_KRAITOR_CAPTURE_DIR'], video=False,
        markers=['KRAITOR_TRIAL_PHASE_PASS: phase=first_person'])
    add('kraitor-motion', 'kraitor', phase='motion', images=[],
        path_keys=['AF_KRAITOR_MOTION_DIR'],
        markers=['KRAITOR_TRIAL_PHASE_PASS: phase=motion', 'KRAITOR_V5_MOTION_PASS:'])
    # Native Godot4.7.2 imported lengths:178 and152. These preserve every
    # ceili(length*24) sample, including float-ceiling details in the GLB imports.
    result[-1]['operations'][0]['video']['count'] = 178
    syphra_images = {'model_sonar': ['Syphra_Profile.png'], 'perch': ['Syphra_Perch.png'],
                     'beacon_return': [], 'beacon_expiry': [], 'combat': ['Syphra_Dominion.png']}
    for phase, images in syphra_images.items():
        add('syphra-'+phase.replace('_', '-'), 'syphra', phase=phase, images=images,
            markers=['SYPHRA_TRIAL_PHASE_PASS: phase='+phase])
    add('syphra-motion', 'syphra', 1)
    result[-1]['operations'][0]['video']['count'] = 152
    menu_images = {'gallery': ['Command_Home.png', 'Command_Heroes.png'],
                   'practice': ['Command_Practice_Lab.png'], 'aimdash': [], 'escort': [],
                   'portals': [], 'compact': ['Command_Compact.png']}
    for phase, images in menu_images.items():
        add('command-'+phase, 'reach-ui', phase=phase, images=images,
            markers=['COMMAND_MENU_PHASE_PASS: phase='+phase])
    reach_images = {'hub': ['Reach_050_Hub.png', 'Reach_050_Hero_Trials.png'],
                    'roster_tank_damage': ['Reach_050_Lockjaw.png'],
                    'roster_support_archive': ['Reach_050_Cupcake.png'],
                    'controls': ['Reach_050_ThornDell_Root.png']}
    for phase, images in reach_images.items():
        add('reach-'+phase.replace('_', '-'), 'reach-ui', 1, phase=phase, images=images,
            markers=['REACH_HERO_PLAYTEST_PHASE_PASS: phase='+phase])
    for target, parent, index in [
        ('range-interactions', 'startup', 0), ('unified-startup', 'startup', 1),
        ('thorndell-trial', 'thorndell', 0), ('thorndell-motion', 'thorndell', 1),
        ('lockjaw-trial', 'trials', 0), ('kumbralo-trial', 'trials', 1),
        ('hero-roster', 'roster', 0), ('dreadhull-drill', 'roster', 1),
        ('roster-practice', 'roster', 2),
    ]:
        add(target, parent, index)
    require({t['id'] for t in result if not t.get('role')} == set(SECONDARY_BUDGET_UNITS),
            'Budget/semantic phase coverage differs')
    return result

def validate_log(path: Path, markers: list[str]) -> str:
    require(path.is_file() and not path.is_symlink(), f'Missing log: {path.name}')
    text=path.read_text(encoding='utf-8')
    require(bool(text.strip()) and not ERROR.search(text), f'Error or empty log: {path.name}')
    for marker in markers:
        boundary = '' if marker.endswith((':', ' ')) else r'(?=$|[ :])'
        require(any(re.match('^' + re.escape(marker) + boundary, line) for line in text.splitlines()), f'Missing native marker {marker}')
    return text

def safe_child(root: Path, name: str) -> Path:
    p=PurePosixPath(name)
    require(bool(name) and not p.is_absolute() and '..' not in p.parts, 'Unsafe artifact path')
    path=root.joinpath(*p.parts)
    require(not path.is_symlink() and root.resolve() in path.resolve().parents, 'Artifact escapes root')
    return path

def media_command(args: list[str]) -> str:
    proc=subprocess.run(args, capture_output=True, text=True)
    require(proc.returncode==0 and not proc.stderr.strip(), 'Media verification failed: '+proc.stderr[-800:])
    return proc.stdout

def verify_png(path: Path) -> dict:
    raw=path.read_bytes()
    require(len(raw)>24 and raw[:8]==b'\x89PNG\r\n\x1a\n' and raw[12:16]==b'IHDR', f'Invalid PNG: {path.name}')
    width,height=struct.unpack('>II',raw[16:24]);require(width>0 and height>0,'Empty PNG dimensions')
    media_command(['ffmpeg','-v','error','-xerror','-i',str(path),'-frames:v','1','-f','null','-'])
    return dict(width=width,height=height)

def verify_video(path: Path, frames: int, resolution: str) -> dict:
    require(type(frames) is int and frames>0,'Invalid required frame count')
    data=json.loads(media_command(['ffprobe','-v','error','-select_streams','v:0','-count_frames',
      '-show_entries','stream=width,height,nb_read_frames,duration','-of','json',str(path)]))
    require(len(data.get('streams',[]))==1,'Expected one video stream')
    stream=data['streams'][0];width,height=map(int,resolution.split('x'))
    require(int(stream.get('nb_read_frames',0))==frames,'Video frame coverage mismatch')
    require(int(stream['width'])==width and int(stream['height'])==height,'Video resolution changed')
    require(abs(float(stream['duration'])-frames/24)<0.05,'Video duration changed')
    media_command(['ffmpeg','-v','error','-xerror','-i',str(path),'-map','0:v:0','-f','null','-'])
    return stream

def expected_video_frames(op: dict, log: str, raw_count: int|None=None) -> int:
    spec=op['video'];count=spec['count']
    if spec['count_marker'] is not None:
        match=re.search(spec['count_marker'],log)
        require(match is not None,'Missing captured-frame marker')
        observed=int(match.group(1))
        require(count is None or observed==count,'Native imported motion frame count changed')
        count=observed
    require(count>0,'No rendered frames')
    if raw_count is not None: require(raw_count==count,'Raw frame count differs from native coverage')
    return count

def file_manifest(root: Path, exclude=('lane.json',)) -> list[dict]:
    rows=[]
    for p in sorted(root.rglob('*')):
        require(not p.is_symlink(),'Symlink in evidence output')
        if p.is_file() and p.relative_to(root).as_posix() not in exclude:
            d=p.read_bytes();rows.append(dict(path=p.relative_to(root).as_posix(),bytes=len(d),sha256=digest(d)))
    return rows

def read_prepared(folder: Path, verify_zip=True) -> tuple[dict,str]:
    raw=(folder/'prepared-source.json').read_bytes(); data=json.loads(raw)
    require(data['schema']==SCHEMA and data['state']=='PREPARED_NATIVE_PASS','Source is not prepared')
    require(data['plan_sha256']==digest(canonical(plan())),'Capture plan differs from prepared source')
    for key in ['tested_commit','source_head','tree']:
        require(re.fullmatch(r'[a-f0-9]{40}',data[key]) is not None,'Invalid source identity')
    for env,key in [('EXPECTED_TESTED_SHA','tested_commit'),('PR_HEAD_SHA','source_head')]:
        if os.getenv(env): require(os.environ[env]==data[key],f'{env} differs from prepared source')
    if verify_zip:
        source=folder/SOURCE_ZIP;require(digest(source.read_bytes())==data['source_zip_sha256'],'Source ZIP hash mismatch')
        with zipfile.ZipFile(source) as z:require(z.comment.decode()==data['tested_commit'],'Source archive commit mismatch')
    actual_native=[f for f in file_manifest(folder,exclude=('prepared-source.json',)) if f['path']!=SOURCE_ZIP]
    require(data['native_artifacts']==actual_native,'Native preparation files omitted, added or changed')
    for f in data['native_artifacts']:
        p=safe_child(folder,f['path']);require(p.stat().st_size==f['bytes'] and digest(p.read_bytes())==f['sha256'],'Native preparation file changed')
    for stem,marker in HEADLESS.items():validate_log(folder/(stem+'.log'),[marker])
    validate_log(folder/'import.log',[])
    validate_log(folder/'boot.log',[BOOT_MARKER])
    require((folder/'engine.txt').read_text().startswith('4.8.stable.'),'Wrong prepared engine')
    return data,digest(raw)

def seal_prepared(folder: Path) -> None:
    for stem,marker in HEADLESS.items():validate_log(folder/(stem+'.log'),[marker])
    validate_log(folder/'import.log',[])
    validate_log(folder/'boot.log',[BOOT_MARKER])
    tested=(folder/'tested-commit.txt').read_text().strip(); head=(folder/'source-head.txt').read_text().strip()
    tree=subprocess.check_output(['git','rev-parse',tested+'^{tree}'],text=True).strip()
    require(subprocess.run(['git','diff','--quiet','HEAD','--','tools','game/tests','.github/workflows']).returncode==0,'Evidence tooling has uncommitted changes')
    source=folder/SOURCE_ZIP
    with zipfile.ZipFile(source) as z:require(z.comment.decode()==tested,'Archived source differs from checkout')
    write_json(folder/'prepared-source.json',dict(schema=SCHEMA,state='PREPARED_NATIVE_PASS',
      tested_commit=tested,source_head=head,tree=tree,source_zip_sha256=digest(source.read_bytes()),
      plan_sha256=digest(canonical(plan())),engine=(folder/'engine.txt').read_text().strip(),
      scope=SCOPE,source_artifact_name='aetherfall-source-'+tested,
      run_id=os.getenv('GITHUB_RUN_ID'),native_artifacts=[f for f in file_manifest(folder) if f['path']!=SOURCE_ZIP]))
    read_prepared(folder)
    print(f'AETHERFALL_PREPARED_SOURCE_PASS: {len(HEADLESS)} native suites; shared immutable source archive',flush=True)

def run_logged(command: list[str], path: Path, env: dict) -> None:
    print('CAPTURE_STAGE_START '+path.name,flush=True); started=time.monotonic()
    with path.open('w') as log:
        code=subprocess.run(command,env=env,stdout=log,stderr=subprocess.STDOUT).returncode
    print(f'CAPTURE_STAGE_END {path.name} exit={code} seconds={time.monotonic()-started:.3f}',flush=True)
    require(code==0,f'{path.name}: native process exited {code}')

def extract_game(source: Path, destination: Path) -> Path:
    with zipfile.ZipFile(source) as z:
        for info in z.infolist():
            name=PurePosixPath(info.filename)
            require(not name.is_absolute() and '..' not in name.parts and not (info.external_attr>>16)&0o170000==0o120000,'Unsafe source ZIP member')
            if name.parts and name.parts[0]=='game':z.extract(info,destination)
    require((destination/'game/project.godot').is_file(),'Source ZIP has no Godot project')
    return destination/'game'

def capture(source: Path, out: Path, target_id: str) -> None:
    targets={t['id']:t for t in plan()};require(target_id in targets,'Unknown capture group')
    target=targets[target_id];prepared,source_ref=read_prepared(source)
    out.mkdir(parents=True,exist_ok=False);status='FAILED';error=None;video_results={}
    try:
        godot=os.environ.get('GODOT','godot')
        env=os.environ.copy()
        for key in list(env):
            if key.startswith('AF_') and (key.endswith('_DIR') or key in ['AF_REACH_CAPTURE_HERO','AF_FORCE_TOUCH_UI','AF_SECONDARY_CAPTURE_PHASE']):env.pop(key)
        env['LIBGL_ALWAYS_SOFTWARE']='1'
        version=subprocess.check_output([godot,'--version'],text=True).strip();require(version==prepared['engine'] and version.startswith('4.8.stable.'),'Wrong native engine')
        (out/'engine.txt').write_text(version+'\n');(out/'scope.txt').write_text(SCOPE+'\n')
        for file,key in [('tested-commit.txt','tested_commit'),('source-head.txt','source_head')]: (out/file).write_text(prepared[key]+'\n')
        with tempfile.TemporaryDirectory(prefix='aetherfall-capture-') as tmp:
            project=extract_game(source/SOURCE_ZIP,Path(tmp))
            # Match preparation: fresh state with no seeded editor settings.
            for key, child in (('XDG_DATA_HOME','user-data'),
                               ('XDG_CONFIG_HOME','editor-config'),
                               ('XDG_CACHE_HOME','editor-cache')):
                directory=Path(tmp)/child; directory.mkdir()
                env[key]=str(directory)
            run_logged([godot,'--headless','--path',str(project),'--import'],out/'import.log',env)
            validate_log(out/'import.log',[])
            for op in target['operations']:
                call_env=env.copy();call_env.update(op['values'])
                for key,folder in op['paths'].items():
                    path=out/folder;path.mkdir(parents=True,exist_ok=True);call_env[key]=str(path.resolve())
                command=['xvfb-run','-a','timeout',str(op['timeout']),godot,'--display-driver','x11','--audio-driver','Dummy',
                  '--rendering-method','gl_compatibility','--resolution',op['resolution'],'--fixed-fps',str(op['fps']),
                  '--path',str(project),'--script','res://tests/'+op['suite']+'.gd']
                run_logged(command,out/op['log'],call_env);log=validate_log(out/op['log'],op['markers'])
                for old,new in op['copies'].items():shutil.copyfile(safe_child(out,old),safe_child(out,new))
                for name in op['images']:verify_png(safe_child(out,name))
                if op['video']:
                    spec=op['video'];frames=sorted((out/spec['directory']).glob('frame-*.png'))
                    count=expected_video_frames(op,log,len(frames))
                    require([p.name for p in frames]==[f'frame-{i:03d}.png' for i in range(count)],'Missing/reordered raw frames')
                    media_command(['ffmpeg','-v','error','-xerror','-framerate','24','-start_number','0','-i',
                      str(out/spec['directory']/'frame-%03d.png'),'-frames:v',str(count),'-c:v','libx264','-pix_fmt',
                      'yuv420p','-movflags','+faststart',str(out/spec['file'])])
                    video_results[spec['file']]=verify_video(out/spec['file'],count,op['resolution'])
        if (out/'frames').exists():
            write_json(out/'raw-frame-hashes.json',file_manifest(out/'frames',exclude=()))
            shutil.rmtree(out/'frames')
        status='PASS'
    except (Exception,KeyboardInterrupt) as exc:
        error=f'{type(exc).__name__}: {exc}';raise
    finally:
        write_json(out/'lane.json',dict(schema=SCHEMA,state=status,target=target_id,source_ref_sha256=source_ref,
          tested_commit=prepared['tested_commit'],source_head=prepared['source_head'],plan_sha256=prepared['plan_sha256'],
          target_contract_sha256=digest(canonical(target)),scope=SCOPE,error=error,videos=video_results,artifacts=file_manifest(out)))
    print('AETHERFALL_CAPTURE_GROUP_PASS: '+target_id,flush=True)

def validate_lane(folder: Path, target: dict, prepared: dict, source_ref: str) -> dict:
    data=json.loads((folder/'lane.json').read_text());require(data['schema']==SCHEMA and data['state']=='PASS' and data.get('error') is None,'Capture group did not pass')
    for key,expected in [('target',target['id']),('source_ref_sha256',source_ref),('tested_commit',prepared['tested_commit']),
                         ('source_head',prepared['source_head']),('plan_sha256',prepared['plan_sha256']),('target_contract_sha256',digest(canonical(target)))]:
        require(data.get(key)==expected,'Capture identity/contract mismatch: '+key)
    actual=file_manifest(folder);require(data['artifacts']==actual,'Capture files omitted, changed or added after receipt')
    validate_log(folder/'import.log',[])
    require((folder/'engine.txt').read_text().strip()==prepared['engine'],'Wrong capture engine')
    for op in target['operations']:
        log=validate_log(folder/op['log'],op['markers'])
        for name in op['images']:verify_png(safe_child(folder,name))
        if op['video']:
            count=expected_video_frames(op,log)
            actual=verify_video(safe_child(folder,op['video']['file']),count,op['resolution'])
            require(data['videos'].get(op['video']['file'])==actual,'Video probe receipt changed')
    return data

def collect(source: Path, lanes: Path, out: Path) -> None:
    out.mkdir(parents=True,exist_ok=False);summary=dict(schema=SCHEMA,state='INCOMPLETE',scope=SCOPE)
    try:
        prepared,source_ref=read_prepared(source);expected={t['id']:t for t in plan()};found={}
        for receipt in sorted(lanes.glob('*/lane.json')):
            item=json.loads(receipt.read_text());key=item.get('target')
            require(key in expected,'Unexpected capture group');require(key not in found,'Duplicate capture group')
            found[key]=receipt.parent
        require(set(found)==set(expected),'Missing capture groups: '+','.join(sorted(set(expected)-set(found))))
        receipts={}
        for key,target in expected.items():receipts[key]=validate_lane(found[key],target,prepared,source_ref)
        images=[];videos=[]
        for key,target in expected.items():
            for op in target['operations']:
                log_path=out/'logs'/key/op['log'];log_path.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(found[key]/op['log'],log_path)
                for name in op['images']:
                    require(name not in images,'Duplicate final screenshot');images.append(name)
                    dst=safe_child(out,name);dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(found[key]/name,dst)
                if op['video'] and not target.get('role'):
                    name=op['video']['file'];videos.append(name);shutil.copyfile(found[key]/name,out/name)
        for role,cases in load_cases().items():
            clips=[found[role.lower()+'-'+hero]/(role+'_'+hero+'.mp4') for hero in cases]
            concat=out/(role.lower()+'-concat.txt')
            concat.write_text(''.join("file '"+str(p.resolve()).replace("'","'\\''")+"'\n" for p in clips))
            name='Reach_'+('Damage' if role=='Damage' else 'Tanks')+'_Abilities.mp4'
            media_command(['ffmpeg','-v','error','-xerror','-f','concat','-safe','0','-i',str(concat),'-c','copy','-movflags','+faststart',str(out/name)])
            verify_video(out/name,sum(cases.values())*14,'854x480');videos.append(name);concat.unlink()
        require(len(images)==89 and len(videos)==8,'Original complete media coverage required')
        summary.update(state='COMPLETE_PASS',tested_commit=prepared['tested_commit'],source_head=prepared['source_head'],
          source_ref_sha256=source_ref,source_artifact=prepared['source_artifact_name'],source_artifact_id=os.getenv('SOURCE_ARTIFACT_ID'),
          groups=len(expected),headless_suites=len(HEADLESS),damage_casts=53,damage_frames=742,tank_casts=52,tank_frames=728,
          screenshots=images,videos=videos,group_receipts=receipts,artifacts=file_manifest(out,exclude=('collection.json',)))
    except Exception as exc:
        summary['error']=f'{type(exc).__name__}: {exc}';raise
    finally:write_json(out/'collection.json',summary)
    print('AETHERFALL_COMPLETE_CAPTURE_PASS: 53 groups, 89 screenshots, 8 videos; same-source coverage verified',flush=True)

def main() -> None:
    parser=argparse.ArgumentParser();sub=parser.add_subparsers(dest='command',required=True)
    sub.add_parser('matrix')
    seal=sub.add_parser('seal-prepared');seal.add_argument('folder',type=Path)
    cap=sub.add_parser('capture');cap.add_argument('source',type=Path);cap.add_argument('out',type=Path);cap.add_argument('target')
    col=sub.add_parser('collect');col.add_argument('source',type=Path);col.add_argument('lanes',type=Path);col.add_argument('out',type=Path)
    args=parser.parse_args()
    if args.command=='matrix':print(json.dumps(capture_matrix()))
    elif args.command=='seal-prepared':seal_prepared(args.folder.resolve())
    elif args.command=='capture':capture(args.source.resolve(),args.out.resolve(),args.target)
    else:collect(args.source.resolve(),args.lanes.resolve(),args.out.resolve())

if __name__=='__main__':
    try:main()
    except (EvidenceError,ValueError,KeyError,OSError,subprocess.SubprocessError) as exc:
        print('EVIDENCE_INCOMPLETE: '+str(exc),file=sys.stderr);sys.exit(1)
