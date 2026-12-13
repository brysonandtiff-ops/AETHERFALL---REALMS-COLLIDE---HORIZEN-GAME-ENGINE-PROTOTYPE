"""Check linked GLB geometry, animation channels and material exports. Run with Python and numpy."""
from pathlib import Path
import hashlib
import json
import struct

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
ART = json.loads((ROOT / 'docs/art/proposals/REACH_ARTISANS.json').read_text())['heroes']
LOADED = ROOT / 'game/assets'
DTYPES = {5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}
COLUMNS = {'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}


def inspect(path, slots=0):
    raw = path.read_bytes()
    magic, version, size, length, kind = struct.unpack_from('<4sIII4s', raw)
    assert (magic,version,size,kind) == (b'glTF',2,len(raw),b'JSON')
    gltf = json.loads(raw[20:20+length])
    assert raw[24+length:28+length] == b'BIN\0'

    def values(index):
        a = gltf['accessors'][index]
        v = gltf['bufferViews'][a['bufferView']]
        start = length + 28 + v.get('byteOffset',0) + a.get('byteOffset',0)
        dtype = np.dtype(DTYPES[a['componentType']])
        n = COLUMNS[a['type']]
        stride = v.get('byteStride',n*dtype.itemsize)
        rows = np.ndarray((a['count'],n), dtype, raw, start, strides=(stride,dtype.itemsize))
        assert np.isfinite(rows).all()
        return rows

    triangles = 0
    verts = 0
    bones = len(gltf['skins'][0]['joints']) if slots else 0
    textures = [m['name'] for m in gltf['materials']
                if 'normalTexture' in m and 'occlusionTexture' in m
                and {'baseColorTexture','metallicRoughnessTexture'} <= set(m['pbrMetallicRoughness'])]
    # Reliefs use a shared Godot shader with metal and normal maps. Check
    # their exported UV and pigment attributes instead of embedded textures.
    carved = path.stem=='Reliefs'
    assert textures or carved, path
    for mesh in gltf['meshes']:
        for p in mesh['primitives']:
            a = p['attributes']
            positions = values(a['POSITION'])
            assert len(values(a['NORMAL'])) == len(positions)
            if carved:
                assert len(values(a['COLOR_0'])) == len(positions)
            if carved or gltf['materials'][p['material']]['name'] in textures:
                uv = values(a['TEXCOORD_0'])
                assert len(uv) == len(positions) and np.ptp(uv) > 0, path
            indices = values(p['indices']).ravel()
            assert len(indices)%3 == 0 and indices.max() < len(positions)
            triangles += len(indices)//3
            verts += len(positions)
            if slots:
                assert np.allclose(values(a['WEIGHTS_0']).sum(axis=1),1,atol=.001)
                assert values(a['JOINTS_0']).max() < bones
    clips = {}
    for anim in gltf.get('animations', []):
        moving = 0
        for channel in anim['channels']:
            target = channel['target']['node']
            assert target in gltf['skins'][0]['joints']
            sampler = anim['samplers'][channel['sampler']]
            times = values(sampler['input']).ravel()
            assert (np.diff(times) > 0).all()
            moving += int(np.ptp(values(sampler['output']),axis=0).max() > 1.e-5)
        assert moving, (path,anim['name'])
        clips[anim['name']] = moving
    if slots:
        assert {'Idle','March',*(f'Cast{i+1}' for i in range(slots))} <= set(clips)
        assert bones == 2 if path.stem == 'Artisan_View' else bones >= 7
    return dict(path=str(path.relative_to(ROOT)),sha256=hashlib.sha256(raw).hexdigest(),
                triangles=triangles,vertices=verts,bones=bones,pbr=textures,moving_channels=clips)


if __name__ == '__main__':
    records = []
    for name, spec in ART.items():
        for rig in ['World','View']:
            path = LOADED/'characters/heroes'/('CHR_'+name)/('Artisan_'+rig+'.glb')
            records.append(inspect(path,len(spec['actions'])))
    for name in ['Citadel','Sentry','Bracer','Realm','Reliefs']:
        records.append(inspect(LOADED/'worlds/realms'/(name+'.glb')))
    print(json.dumps(records,indent=2))
