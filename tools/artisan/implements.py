"""Blender accessories for the hub and the trial court. Never add collision."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from forge import *


def bracer(m):
    m.section((0,0,0),[(z,r,r) for z,r in [(-.417,.153),(-.342,.151),(-.247,.142),
              (-.109,.119),(.091,.099),(.196,.088),(.24,.094)]],0,count=18)
    for k in range(4):
        z=-.29+.129*k
        r=.156-.015*k
        m.rod(z*UP,(z+.123)*UP,r,1,end=r*.858,n=12,flat=True)
        m.rod(z*UP,(z+.016)*UP,r*1.01,2,end=r,n=12,flat=True)
        m.rod((z+.026)*UP,(z+.031)*UP,r*.989,3,n=12,flat=True)
    for i in range(6):
        a=i*pi/3
        d=X*cos(a)+FRONT*sin(a)
        m.ribbon([d*r+UP*z for z,r in [(-.277,.155),(-.094,.133),(.103,.109),(.238,.095)]],
                 [.011,.008,.006,.002],2,n=6)
        for j in [-1,1]:
            side=d.cross(UP)*j
            m.ribbon([.181*UP+.082*d,.274*UP+.127*d+.023*side,.37*UP+.096*d,.476*UP+.043*d],
                     [.026,.032,.017,.001],2,n=6,flat=True)
        m.rod(d*.108+.216*UP,d*.128+.293*UP,.019,3,end=.009,n=6,flat=True)
    m.rod(.164*UP,.229*UP,.11,1,end=.122,n=12)
    m.hoop(.22*UP,.126,.008,2,v=FRONT)
    m.section((0,0,.25),[(0,.042,.042),(.087,.08,.08),(.25,.001,.001)],3,count=6,faceted=True)
    m.hoop(.38*UP,.109,.005,3,v=FRONT)
    for j in [-1,1]:
        m.ribbon([(.14*j,-.065,-.267),(.075*j,-.126,-.151),(.079*j,-.101,-.068),
                  (.022*j,-.114,.066)],[.013,.021,.012,.001],2,n=6)
    m.ball((0,-.137,-.146),(.043,.016,.064),3,n=8,k=6,flat=True)


def sentry(m):
    m.section((0,0,0),[(z,r,r*.92) for z,r in [(-1.1,.46),(-1.01,.481),(-.92,.361),
              (-.672,.211),(-.341,.32),(-.228,.217),(.043,.371),(.483,.439),(.635,.25)]],
              1,count=12,faceted=True)
    for z,r in [(-1.081,.49),(-.899,.357),(-.394,.338),(-.106,.302),(.521,.405)]:
        m.rod(UP*z,UP*(z+.056),r,2,n=12,flat=True)
    m.ball(.747*UP,(.232,.193,.262),0,n=14,k=9)
    for s in [-1,1]:
        f=FRONT*s
        m.ball(.749*UP+.18*f,(.139,.035,.023),3,n=10,k=6)
        core=UP*.221+.418*f
        m.ball(core,(.183,.077,.206),3,n=8,k=6,flat=True)
        m.hoop(core,.243,.026,2)
        m.hoop(core+f*.027,.312,.009,3)
        for j in range(8):
            radial=X*cos(j*pi/4)+UP*sin(j*pi/4)
            m.rod(core+.276*radial,core+.364*radial,.026,2,end=.002,n=5,flat=True)
        side=X*s
        m.rod(.302*side+.221*UP,.461*side-.567*UP,.125,0,end=.087)
        for j in range(3):
            a=.39*side+(.201+j*.099)*UP
            m.rod(a,a+UP*.157,.182-j*.008,1,end=.151-j*.012,n=8,flat=True)
            m.rod(a,a+.026*UP,.187-j*.008,2,n=8,flat=True)
        m.rod(.443*side-.532*UP,.431*side-.054*UP,.092,1,end=.126,n=10)
        m.ball(.447*side-.561*UP,(.116,.12,.118),2)
        m.rod(.386*side+.526*UP,.563*side+.848*UP,.116,2,end=.001,n=6,flat=True)
        m.rod(.109*side+.896*UP,.204*side+1.095*UP,.053,2,end=.002,n=6,flat=True)
        for j in range(3):
            x=.161*side
            m.ribbon([x+.416*UP+.35*f,x-.093*UP+.197*f,.343*side-.406*UP+.208*f],
                     [.012,.033,.002],2,n=6)
            side=side*.791


def build(name,make,glow):
    reset()
    materials=[surface('Cuff',None,'1d142c',.16,.47),surface('Enamel','filigree','453766'),
               surface('Fillet',None,'dfa35b',.72,.29),surface('Heart',None,glow,light=1.16)]
    m=Loft(materials)
    make(m)
    m.mesh(name)
    dest=ROOT/'game/assets/worlds/realms'/(name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(dest),export_format='GLB',export_animations=False)
    tint_export(dest,{'Enamel':rgb('453766')})
    save(ROOT/'art/blender/environments/Reach'/(name+'.blend'))


if __name__=='__main__':
    build('Bracer',bracer,'4be4ff')
    build('Sentry',sentry,'ff4729')
