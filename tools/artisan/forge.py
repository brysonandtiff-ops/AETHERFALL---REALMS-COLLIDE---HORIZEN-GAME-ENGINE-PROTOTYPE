"""Shared UV lofts and trim profiles for the Reach Blender sources. Units are metres."""
import sys
from pathlib import Path
from math import sin, cos, pi, tau
import bpy
from mathutils import Vector, Euler

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'tools'))
import build_tank_trial_models as rigging

UP = Vector((0,0,1))
FRONT = Vector((0,-1,0))
X = Vector((1,0,0))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.scene.render.fps = 30


def rgb(hexcode):
    return [((int(hexcode[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]+[1.]


def surface(label, maps=None, tint='ffffff', metallic=.12, roughness=.45, light=0):
    mat = bpy.data.materials.new(label)
    mat.use_nodes = True
    mat.use_backface_culling = False
    nodes, link = mat.node_tree.nodes, mat.node_tree.links.new
    shader = nodes.get('Principled BSDF')
    value = rgb(tint)
    mat.diffuse_color = value
    shader.inputs['Base Color'].default_value = value
    shader.inputs['Metallic'].default_value = metallic
    shader.inputs['Roughness'].default_value = roughness
    if light:
        shader.inputs['Emission Color'].default_value = value
        shader.inputs['Emission Strength'].default_value = light
    if maps:
        def image(suffix, y):
            node = nodes.new('ShaderNodeTexImage')
            node.location = (-930,y)
            path = ROOT/'game/assets/textures/Reach'/(maps+'_'+suffix+'.png')
            node.image = bpy.data.images.load(str(path), check_existing=True)
            if suffix != 'color':
                node.image.colorspace_settings.name='Non-Color'
            return node.outputs['Color']
        col = image('color',560)
        if tint!='ffffff':
            mix = nodes.new('ShaderNodeMixRGB')
            mix.location=(-540,510)
            mix.blend_type='MULTIPLY'
            mix.inputs[0].default_value=1
            mix.inputs[2].default_value=value
            link(col,mix.inputs[1])
            col=mix.outputs[0]
        link(col,shader.inputs['Base Color'])
        normal = nodes.new('ShaderNodeNormalMap')
        normal.location = (-540,-460)
        link(image('normal',-430),normal.inputs['Color'])
        link(normal.outputs[0],shader.inputs['Normal'])
        channels = nodes.new('ShaderNodeSeparateColor')
        channels.location=(-610,70)
        link(image('orm',70),channels.inputs[0])
        link(channels.outputs[1],shader.inputs['Roughness'])
        link(channels.outputs[2],shader.inputs['Metallic'])
        group = bpy.data.node_groups.get('glTF Material Output')
        if not group:
            group = bpy.data.node_groups.new('glTF Material Output','ShaderNodeTree')
            group.interface.new_socket(name='Occlusion',in_out='INPUT',socket_type='NodeSocketFloat')
        export = nodes.new('ShaderNodeGroup')
        export.node_tree=group
        export.location = (-330,180)
        link(channels.outputs[0],export.inputs['Occlusion'])
    return mat


class Loft:
    def __init__(self, materials):
        self.mats=materials
        self.verts=[]
        self.faces=[]
        self.slots=[]
        self.uv=[]
        self.bones={}

    def section(self, center, rings, material, bone='', count=16, rot=None, faceted=False, repeat=1):
        # Each ring has its own radius, offset and height. Split UVs at the rear seam.
        origin=Vector(center)
        base=len(self.verts)
        for row in rings:
            height,rx,ry,*offset=row
            for i in range(count):
                a=tau*i/count
                p=Vector((rx*sin(a),ry*cos(a),height))
                if offset:
                    p+=Vector((offset[0],offset[1],0))
                self.verts.append(origin+(rot@p if rot else p))
        if bone:
            self.bones.setdefault(bone,[]).extend(range(base,len(self.verts)))
        k=len(rings)
        for j in range(k-1):
            for i in range(count):
                a=base+j*count+i
                b=base+j*count+(i+1)%count
                self.faces.append((a,a+count,b+count,b))
                self.slots.append((material,not faceted))
                x,y=i/count*repeat,j/(k-1)*repeat
                self.uv.extend(((x,y),(x,y+repeat/(k-1)),(x+repeat/count,y+repeat/(k-1)),(x+repeat/count,y)))
        for row in (0,k-1):
            order=list(range(count))
            if row:order.reverse()
            self.faces.append(tuple(base+row*count+i for i in order))
            self.slots.append((material,False))
            self.uv.extend((.5+.48*sin(tau*i/count),.5+.48*cos(tau*i/count)) for i in order)

    def rod(self,a,b,r,mat,bone='',end=None,n=12,flat=False,lip=.055):
        a,b=Vector(a),Vector(b)
        h=(b-a).length
        if h<1.e-6:return
        t=r if end is None else max(end,.0005)
        m=min(h*.21,r*lip)
        self.section(a,[(0,r*.92,r*.92),(m,r,r),(h-m,t,t),(h,t*.92,t*.92)],mat,bone,n,(b-a).to_track_quat('Z','Y'),flat)

    def ball(self,p,r,mat,bone='',n=16,k=10,tilt=(0,0,0),flat=False):
        rings=[]
        for i in range(k+1):
            t=pi*i/k
            rings.append((-r[2]*cos(t),r[0]*max(.004,sin(t)),r[1]*max(.004,sin(t))))
        self.section(p,rings,mat,bone,n,Euler(tilt).to_matrix(),flat)

    def ribbon(self,points,radii,mat,bone='',n=8,flat=False,closed=False):
        # Sweep a contiguous tube along a fixed curve with parallel-transported normals.
        pts=list(map(Vector,points))
        last=len(pts)-1
        base=len(self.verts)
        v=None
        for i,p in enumerate(pts):
            d=(pts[0 if i==last and closed else min(i+1,last)]-pts[last if not i and closed else max(0,i-1)]).normalized()
            if v is None:v=d.cross(UP if abs(d.z)<.84 else FRONT).normalized()
            v=(v-v.dot(d)*d).normalized()
            u=d.cross(v)
            r=radii if isinstance(radii,(int,float)) else radii[i]
            for j in range(n):
                a=tau*j/n
                self.verts.append(p+(cos(a)*v+sin(a)*u)*r)
        if bone:self.bones.setdefault(bone,[]).extend(range(base,len(self.verts)))
        for i in range(last+int(closed)):
            for j in range(n):
                a=base+i*n
                b=base+((i+1)%len(pts))*n
                self.faces.append((a+j,a+(j+1)%n,b+(j+1)%n,b+j))
                self.slots.append((mat,not flat))
                self.uv.extend(((j/n,i/last),((j+1)/n,i/last),((j+1)/n,(i+1)/last),(j/n,(i+1)/last)))

    def hoop(self,p,r,width,mat,bone='',v=UP,u=X,n=32,facets=6):
        self.ribbon([Vector(p)+r*(cos(tau*i/n)*u+sin(tau*i/n)*v) for i in range(n)],width,mat,bone,facets,closed=True)

    def mesh(self,name):
        data=bpy.data.meshes.new(name)
        data.from_pydata(self.verts,[],self.faces)
        for material in self.mats:data.materials.append(material)
        for f,(idx,smooth) in zip(data.polygons,self.slots):
            f.material_index=idx
            f.use_smooth=smooth
        layer=data.uv_layers.new(name='Surface')
        layer.data.foreach_set('uv',[q for pair in self.uv for q in pair])
        data.update()
        obj=bpy.data.objects.new(name,data)
        bpy.context.collection.objects.link(obj)
        for name,indices in self.bones.items():
            obj.vertex_groups.new(name=name).add(indices,1,'REPLACE')
        return obj


def save(path):
    path.parent.mkdir(parents=True,exist_ok=True)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(path),compress=True)


def tint_export(path, materials):
    """Blender 4.3 drops a multiply node's constant input when gathering baseColorTexture."""
    import json
    import struct
    raw=path.read_bytes()
    offset=20+struct.unpack_from('<I',raw,12)[0]
    scene=json.loads(raw[20:offset])
    for material in scene['materials']:
        pbr=material.get('pbrMetallicRoughness',{})
        if 'baseColorTexture' in pbr and material['name'] in materials:
            pbr['baseColorFactor']=materials[material['name']]
    data=json.dumps(scene,separators=(',',':')).encode()
    data+=b' '*(-len(data)%4)
    path.write_bytes(raw[:8]+struct.pack('<II',20+len(data)+len(raw)-offset,len(data))+b'JSON'+data+raw[offset:])
