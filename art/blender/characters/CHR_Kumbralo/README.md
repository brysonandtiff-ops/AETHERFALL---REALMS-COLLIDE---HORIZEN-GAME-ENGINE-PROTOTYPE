# Kumbralo trial mesh

Build the editable prototype geometry and export its five rigid groups in Blender 4.3.2. Run from the project root.

```sh
blender -b -t 3 --disable-autoexec --python-exit-code 1 --python tools/build_kumbralo_trial.py -- \
  --reference art/concepts/characters/CHR_Kumbralo/Kumbralo_Viewer_41996.webp \
  --output /tmp/Kumbralo_Trial.glb --views /tmp/kumbralo-views
```

The script verifies the approved viewer image hash before creating the body and four limb groups. Each group uses named Blender materials. The playable export uses 56,532 triangles, metal and roughness values at the material level and rigid limb motion. The model is pending production UVs, painted textures and a skeletal rig.

The owner-approved raw sculpt from `export_Meshy_AI_2026-11-28_c18e7d` is pending transfer. The Blender script is the editable source for this prototype.
