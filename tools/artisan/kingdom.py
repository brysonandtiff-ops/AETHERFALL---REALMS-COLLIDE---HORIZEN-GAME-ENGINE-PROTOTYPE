"""Rose-lit sanctuary. Kit origins at the base for instancing in both Godot scenes."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from forge import *


def capital(m):
    profile=[(0,.67),(.12,.68),(.18,.62),(.35,.54),(.395,.52),(.48,.46),
             (1,.407),(3.9,.389),(4.19,.421),(4.42,.61),(4.56,.645),(4.70,.713),(4.8,.73)]
    m.section((0,0,0),[(z,r,r) for z,r in profile],0,count=12,faceted=True,repeat=2)
    for z,r,h in [(.12,.669,.053),(.39,.56,.06),(.57,.49,.04),(1,.47,.09),(3.85,.463,.048),
                  (4.152,.47,.078),(4.435,.679,.064),(4.653,.735,.068)]:
        m.rod(UP*z,UP*(z+h),r,1,n=12,flat=True)
    for i in range(8):
        d=Vector((cos(i*pi/4),sin(i*pi/4),0))
        m.rod(.414*d+.53*UP,.395*d+4.18*UP,.053,2,end=.038,n=7)
        m.rod(.45*d+1.07*UP,.436*d+3.847*UP,.011,1,n=5)
        m.ribbon([.422*d+3.934*UP,.58*d+4.227*UP,.734*d+4.353*UP,.767*d+4.539*UP],
                 [.037,.088,.069,.005],1,n=6,flat=True)
        if i%2==0:
            m.ball(.464*d+1.54*UP,(.074,.074,.168),3,n=6,k=4,flat=True)
    m.mesh('Corinth')


def tower(m):
    m.section((0,0,0),[(z,r,r) for z,r in [(-6,1.82),(.1,1.82),(.67,1.36),(7,1.32),
              (7.6,1.53),(7.91,1.53),(8.12,1.27),(10.83,1.23),(11.12,1.56)]],0,count=12,faceted=True,repeat=4)
    for h,r in [(.7,1.44),(3.5,1.42),(7.01,1.41),(7.62,1.66),(7.92,1.6),(10.82,1.33),(11.17,1.68)]:
        m.rod(h*UP,(h+.109)*UP,r,1,n=12,flat=True)
    for j in range(12):
        a=j*pi/6
        d=Vector((cos(a),sin(a),0))
        face=Vector((cos(a+pi/12),sin(a+pi/12),0))
        m.rod(d*1.456-.8*UP,d*1.29+8.65*UP,.193,2,end=.117,n=5,flat=True)
        m.rod(d*1.29+8.43*UP,d*1.29+9.57*UP,.163,1,end=.001,n=5,flat=True)
        for z,r,height in [(1.42,1.321,1.39),(4.14,1.302,2.17),(8.32,1.214,1.935)]:
            origin=face*r+UP*z
            m.section(origin,[(0,.079,.079),(.14,.119,.119),(height*.771,.109,.109),(height,.001,.001)],
                      3 if (j+int(z))%4 else 4,count=5,faceted=True)
    m.section((0,0,11.25),[(0,1.714,1.714),(.37,1.51,1.51),(2.03,.785,.785),(5.01,.256,.256),
               (6.04,.081,.081)],2,count=12,faceted=True,repeat=3)
    for j in range(6):
        d=Vector((cos(j*pi/3),sin(j*pi/3),0))
        m.ribbon([UP*z+d*r for z,r in [(11.25,1.723),(11.62,1.531),(13.28,.808),(16.26,.278),(17.29,.088)]],
                  [.065,.049,.039,.028,.012],1,n=5)
        m.rod(UP*11.19+d*1.52,UP*13.65+d*1.52,.166,1,end=.001,n=5,flat=True)
    m.ball(17.24*UP,(.193,.193,.265),4,n=10,k=6)
    m.rod(17.412*UP,18.677*UP,.105,1,end=.001,n=5,flat=True)
    m.mesh('Belfry')


def lantern(m):
    m.section((0,0,0),[(0,.298,.298),(.11,.305,.305),(.176,.248,.248),(.371,.184,.184),
              (.649,.174,.174),(.72,.295,.295),(.86,.309,.309)],0,count=8,faceted=True)
    for z,r in [(.084,.314),(.611,.207),(.83,.334),(1.374,.34)]:
        m.rod(z*UP,(z+.065)*UP,r,1,n=8,flat=True)
    m.ball(1.152*UP,(.18,.18,.349),3,n=8,k=6,flat=True)
    for j in range(6):
        d=Vector((cos(j*pi/3),sin(j*pi/3),0))
        m.ribbon([d*.285+.882*UP,d*.231+1.17*UP,d*.321+1.405*UP,d*.382+1.683*UP],
                  [.027,.036,.041,.002],1,n=5)
    m.rod(1.429*UP,1.907*UP,.298,2,end=.001,n=8,flat=True)
    m.mesh('Reliquary')


def rose(m):
    for radius,thick,mat in [(2.02,.119,0),(2.12,.041,1),(1.93,.038,1),(1.56,.023,4),(.548,.057,1),(.41,.034,3)]:
        m.hoop((0,0,0),radius,thick,mat,n=64)
    for j in range(12):
        a=j*pi/6
        d=X*cos(a)+UP*sin(a)
        tangent=UP*cos(a)-X*sin(a)
        m.hoop(d*1.162,.529,.033,1,v=tangent*.456,u=d,n=16)
        m.hoop(d*1.162,.438,.026,3 if j%2 else 4,v=tangent*.347,u=d,n=16)
        m.rod(d*1.734,d*2.535,.132,1,end=.001,n=6,flat=True)
    m.mesh('Rosette')


def garden(m):
    for j in range(11):
        d=X*cos(j*2.4)+FRONT*sin(j*2.4)
        h=.45+.10*(j%6)
        m.ribbon([d*.13,d*.393+UP*h*.68,d*.611+UP*h,d*.816+UP*h*.874],
                 [.021,.117,.082,.001],5,n=5,flat=True)
        if j%2:continue
        p=d*.423+UP*h*1.27
        m.rod(d*.18,p,.017,5,n=5)
        for i in range(6):
            v=X*cos(i*pi/3)+FRONT*sin(i*pi/3)
            m.ribbon([p,p+.142*v+UP*.055,p+.196*v+UP*.204],
                     [.017,.073,.002],6 if j%3 else 2,n=5)
        m.ball(p+UP*.116,(.058,)*3,4,n=7,k=4)
    m.mesh('Nightbloom')


def main():
    reset()
    materials=[surface('Basalt','onyx'),surface('Gilt','brass'),surface('Blue slate','ashlar','686490'),
               surface('Violet glass',None,'f589ff',light=1.6),surface('Candle',None,'ffcc80',light=2.1),
               surface('Ivy','moss'),surface('Rose',None,'dc549c',light=.23)]
    for item in [capital,tower,lantern,rose,garden]:item(Loft(materials))
    out=ROOT/'game/assets/worlds/realms/Citadel.glb'
    out.parent.mkdir(parents=True,exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_animations=False)
    tint_export(out,{'Blue slate':rgb('686490')})
    for i,obj in enumerate(bpy.context.scene.objects):
        obj.location.x=(i-2)*5.1
    save(ROOT/'art/blender/environments/Reach/Citadel.blend')


if __name__=='__main__':main()
