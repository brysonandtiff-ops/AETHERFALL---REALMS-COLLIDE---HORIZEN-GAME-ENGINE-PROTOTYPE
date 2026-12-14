"""Four studio angles of the exported models. Run in Blender with -- output_dir."""
from pathlib import Path
import json
import math
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from forge import *


def review(model, target):
    reset()
    bpy.ops.import_scene.gltf(filepath=str(model))
    # Workbench reads viewport colour, not the PBR graph.
    for mat in bpy.data.materials:
        if mat.use_nodes:
            for node in mat.node_tree.nodes:
                if node.type=='MIX' and node.blend_type=='MULTIPLY':
                    mat.diffuse_color=node.inputs[7].default_value
    objects=[ob for ob in bpy.context.scene.objects if ob.type=='MESH']
    if model.stem=='Realm':
        # The kit is exported with all 31 origins coincident. Lay out normalized
        # specimens in the review scene only, facing the studio camera.
        for i,ob in enumerate(objects):
            ob.rotation_mode="XYZ"
            ob.scale*=1.65/max(ob.dimensions)
            ob.location=(2.3*(i%6),0,-2.25*(i//6))
        bpy.context.view_layer.update()
    bounds=rigging.volume(ob.matrix_world@v.co for ob in objects for v in ob.data.vertices)
    lo,hi=bounds
    center=(lo+hi)*.5
    scene=bpy.context.scene
    bpy.ops.object.camera_add()
    camera=bpy.context.object
    camera.data.type='ORTHO'
    camera.data.ortho_scale=max(hi-lo)*1.24
    scene.camera=camera
    scene.render.engine='BLENDER_WORKBENCH'
    scene.display.shading.color_type='MATERIAL'
    scene.display.shading.light='STUDIO'
    scene.display.shading.show_cavity=True
    scene.display.shading.cavity_type='WORLD'
    scene.display.render_aa='8'
    scene.world=bpy.data.worlds.new('Blue')
    scene.world.color=(.025,.015,.054)
    scene.render.resolution_x=scene.render.resolution_y=960 if model.stem in ('Realm','Reliefs') else 384
    scene.render.resolution_percentage=100
    for i,a in enumerate([0,.63,pi/2,pi]):
        if model.stem=='Realm':
            # Turn each specimen about its own pivot, retaining the grid.
            for ob in objects:
                ob.rotation_euler.z=-a
            a=0
        camera.location=center+Vector((sin(a),-cos(a),.15))*max(hi-lo)*2.8
        camera.rotation_euler=(center-camera.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str(target/(model.parent.name+'-'+model.stem+'-'+str(i)+'.png'))
        bpy.ops.render.render(write_still=True)


if __name__=='__main__':
    path=Path(sys.argv[sys.argv.index('--')+1])
    path.mkdir(exist_ok=True,parents=True)
    if '--environment' in sys.argv:
        for key in ['Realm','Reliefs']:
            review(ROOT/("game/assets/worlds/realms/"+key+".glb"),path)
    else:
        for key in ["Citadel","Bracer","Sentry"]:
            review(ROOT/("game/assets/worlds/realms/"+key+".glb"),path)
        for model in sorted((ROOT/'game/assets/characters/heroes').glob('*/Artisan_*.glb')):
            review(model,path)
