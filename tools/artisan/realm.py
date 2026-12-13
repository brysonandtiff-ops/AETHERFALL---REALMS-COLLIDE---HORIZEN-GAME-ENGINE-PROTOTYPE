"""Source for AF-STRUCT/PROP/ENV/FX-017. Run from Blender 4.3 in background mode."""
import sys
from math import copysign, exp
from pathlib import Path
from random import Random
sys.path.insert(0,str(Path(__file__).resolve().parent))
from forge import ROOT, Loft, UP, X, FRONT, Vector, bpy, cos, sin, tau, pi, reset, surface, save, tint_export

reset()
rng = Random(1709)
mats = [
    surface("Star slate","onyx","acaacf"),
    surface("Moon limestone","ashlar","efe1ff"),
    surface("Wind gold","filigree","ffe5a6"),
    surface("Patina","verdigris","a2eacb"),
    surface("Chased bronze",None,"efa455",.76,.29),
    surface("Pearl",None,"ffd7a0",.39,.24),
    surface("Aether",None,"54f1ff",.33,.22,.86),
    surface("Amethyst",None,"b37fff",.23,.26,.48),
    surface("Wild plum","moss","743249"),
    surface("Rose","moss","ff79b4",light=.21),
]
INK, STONE, GOLD, COPPER, RIM, PEARL, ICE, STAR, BARK, ROSE = range(len(mats))
m = Loft(mats)
zero = Vector((0,0,0))


def finish(name, size=(1,1,1)):
    global m
    if size:
        for axis, span in enumerate(size):
            values = [p[axis] for p in m.verts]
            lo, hi = min(values), max(values)
            for p in m.verts:
                p[axis] = span*((p[axis]-lo)/(hi-lo)-.5)
    m.mesh(name)
    m = Loft(mats)


def lathe(rows, slot, power=1., count=32, flute=0., depth=1.):
    """Reeded stone, with a continuous bevel profile around an oval or cushion footprint."""
    base = len(m.verts)
    m.section(zero, [(h,r,r*depth) for h,r in rows],slot,count=count)
    for i in range(count):
        a = tau*i/count
        f = 1+flute*cos(a*12)
        x,y = sin(a),cos(a)
        for j,(_,r) in enumerate(rows):
            p = m.verts[base+j*count+i]
            p.x = r*f*copysign(abs(x)**power,x) if abs(x) > 1.e-6 else 0
            p.y = r*f*depth*copysign(abs(y)**power,y) if abs(y) > 1.e-6 else 0


def foot(z, r, power=1.):
    lathe([(z,r*.97),(z+.018,r),(z+.066,r),(z+.11,r*.9),(z+.13,r*.9)],INK,power)
    lathe([(z+.034,r),(z+.042,r*1.01),(z+.052,r*1.01),(z+.06,r)],RIM,power)


def plaque():
    # Curved edge with rolled trim and nested face, used for the four station names.
    for y,rx,rz,mat in [(0,1,.59,INK),(-.043,.966,.557,GOLD),(-.062,.954,.54,INK)]:
        start = len(m.verts)
        m.section((0,y,0),[(-.035,rx*.97,rz*.98),(-.024,rx,rz),(.022,rx,rz),(.033,rx*.98,rz*.96)],
                  mat,count=64,rot=FRONT.to_track_quat('Z','Y'))
        for p in m.verts[start:]:
            p.x = copysign(abs(p.x)**.51,p.x)*rx**.49
            p.z = copysign(abs(p.z)**.61,p.z)*rz**.39 + .094*(1-abs(p.x))
    for sign in [-1,1]:
        m.ribbon([(sign*(.63+.30*t),-.095,-.46+.26*t*t) for t in [j/12 for j in range(13)]],.012,RIM)
        m.ball((sign*.914,-.096,-.215),(.036,.02,.051),ICE)
    finish('Cartouche')


def masonry():
    lathe([(-.5,.86),(-.46,.87),(-.38,.89),(-.30,.94),(-.25,.94),(-.19,.965),
           (-.04,.974),(.08,.99),(.19,1),(.41,1),(.5,.999)],STONE,count=128)
    finish("Terrace",(2,2,1))
    for name,power in [('Viaduct',.095),('Frieze',.36),('Dais',.72)]:
        foot(-.50,.96,power)
        lathe([(-.39,.84),(-.31,.90),(-.15,.90),(-.12,.92),(.14,.92),(.21,.98),
               (.28,.98),(.36,1),(.46,1),(.50,.998)],STONE if name=='Viaduct' else INK,power,64)
        lathe([(.17,.941),(.21,.99),(.235,1),(.255,.99)],GOLD,power)
        finish(name)
    foot(-.5,.5,.56)
    lathe([(-.38,.433),(-.32,.42),(-.29,.37),(-.22,.361),(.23,.320),(.32,.38),(.38,.46)],STONE,1,48,.074)
    for z,r in [(-.31,.413),(-.25,.385),(.27,.378),(.33,.432)]:
        lathe([(z-.017,r*.92),(z-.012,r),(z+.012,r),(z+.017,r*.92)],RIM)
    lathe([(.35,.436),(.41,.485),(.47,.5),(.50,.485)],INK,.48)
    for i in range(8):
        d = X*cos(i*pi/4)+FRONT*sin(i*pi/4)
        m.ribbon([d*r+UP*h for r,h in [(.336,.13),(.39,.245),(.48,.324),(.50,.401)]],[.004,.035,.066,.012],GOLD)
    finish('Pilaster')
    for name,shape in [('Bastion',.42),('Medical',.58),('Pulpit',.69)]:
        foot(-.50,.51,shape)
        lathe([(-.39,.458),(-.31,.456),(-.08,.409),(.22,.426),(.34,.48),(.397,.48),(.44,.43)],
              COPPER if name=='Medical' else STONE,shape)
        lathe([(.27,.441),(.301,.478),(.321,.48),(.341,.479)],GOLD,shape)
        lathe([(.40,.45),(.432,.473),(.46,.46),(.49,.41),(.5,.37)],INK,shape)
        for side in [-1,1]:
            d = FRONT*side if name!='Medical' else X*side
            t = d.cross(UP)
            for s in [-1,1]:
                m.ribbon([d*r+t*s*w+UP*h for r,w,h in [(.447,.315,-.416),(.42,.345,-.32),
                          (.397,.316,-.13),(.422,.29,.01),(.42,.20,.151),(.45,.0,.306)]],
                         [.044,.059,.052,.043,.034,.015],GOLD)
            m.hoop(d*.441-UP*.042,.137,.019,RIM,u=t,n=24)
            for j in range(8):
                v=t*cos(j*pi/4)+UP*sin(j*pi/4)
                m.rod(d*.443-UP*.042+.057*v,d*.439-UP*.042+.18*v,.027,PEARL,end=.004,n=6)
            m.ball(d*.45-UP*.042,(.061,.062,.083),ICE if name=='Medical' else STAR)
        finish(name,(1,4.2,2.8) if name=='Medical' else (1,1,1))
    plaque()


def metalwork():
    for name, width in [('Seal',.008),('Gate',.043)]:
        m.hoop(zero,1,width,ICE,v=FRONT,n=96)
        m.hoop(zero,1-width*1.8,width*.43,GOLD,v=FRONT,n=96)
        for i in range(8):
            t = tau*i/8
            d = X*cos(t)+FRONT*sin(t)
            m.ball(d*(1-width*.83),(width*1.55,width*2.4,width*1.33),RIM,n=8,k=4,tilt=(0,0,-t))
            if name=='Gate':
                m.ribbon([(X*cos(a)+FRONT*sin(a))*(1.047+.047*sin(j*pi/16))
                          for j in range(17) for a in [t+j*pi/64]],.013,PEARL,n=6)
        finish(name,None)
    m.section(zero,[(-.50,.02,.02),(-.35,.26,.29),(-.20,.46,.45),(.08,.44,.45),(.28,.23,.22),(.51,.01,.012)],ICE,
              count=12,faceted=True)
    for p in m.verts:
        a = p.z*.67
        p.x,p.y = p.x*cos(a)-p.y*sin(a),p.y*cos(a)+p.x*sin(a)
    for i in range(5):
        d = X*cos(tau*i/5)+FRONT*sin(tau*i/5)
        m.ribbon([d*r+UP*h for r,h in [(.1,-.42),(.39,-.25),(.49,-.05),(.44,.14),(.12,.41)]],
                 [.014,.042,.053,.036,.007],GOLD)
    finish("Moonstone")
    for name in ['Familiar','Firefly']:
        m.ball(zero,(.37,.42,.46),COPPER)
        m.hoop(zero,.46,.044,RIM,v=FRONT)
        for side in [-1,1]:
            d=FRONT*side
            m.ball(d*.388,(.19,.11,.20),ICE)
            m.hoop(d*.41,.213,.035,GOLD)
            m.ribbon([d*r+UP*z for r,z in [(.17,.33),(.25,.43),(.35,.49),(.38,.59)]],[.09,.06,.039,.004],PEARL)
            if name=='Familiar':
                m.ball(X*side*.35+UP*.23,(.19,.26,.21),GOLD)
                m.ribbon([X*side*r+UP*h for r,h in [(.37,.24),(.42,.03),(.45,-.26),(.396,-.48)]],[.14,.13,.122,.035],INK)
        if name=='Familiar':
            lathe([(-.82,.29),(-.78,.42),(-.59,.335),(-.36,.29),(-.28,.315)],INK)
            m.hoop(-UP*.77,.411,.033,RIM,v=FRONT)
        finish(name)
    for j in range(4):
        points = [(t*(1-j*.105),j*.15+t*t*.244,.21*t*t+.026*j) for t in (0,.25,.51,.73,.91,1)]
        m.ribbon(points,[.04,.089,.098,.072,.039,.003],GOLD if j==0 else INK)
        m.ribbon([Vector(p)+UP*.087 for p in points[1:-1]],.014,ICE,n=6)
    finish("Pinion",(.95,.19,.48))
    m.rod((0,-.5,0),(0,.5,0),.045,ICE,end=.5,n=8)
    finish("Comet")


def scenery():
    for key,sizes,width in [('Basalt',[.04,.29,.44,.62,.81,.77,.92,1,.98],2),
                            ('Escarpment',[.23,.51,.67,.75,.77,.93,.91,.93,.86],1),
                            ('Ridge',[1,.94,.85,.76,.55,.51,.34,.22,.095],1)]:
        for k in range(3):
            n = 18 if k==0 else 11
            r = [.7,.38,.35][k]
            center = Vector(([0,-.44,.41][k],k*.13,0))
            first = len(m.verts)
            m.section(center,[(i*.125-.5,r*s,r*s) for i,s in enumerate(sizes)],STONE,
                      count=n,faceted=True)
            noise = [rng.uniform(.75,1.15) for _ in range(n)]
            for i,p in enumerate(m.verts[first:]):
                row = i//n
                scale = noise[i%n]*rng.uniform(.89,1.12)
                p.x = center.x+(p.x-center.x)*scale + .08*sin(row*.72+k)
                p.y = center.y+(p.y-center.y)*scale
                p.z = p.z*(1-.12*k)+rng.uniform(-.054,.054)*(1 if row!=8 or key=='Ridge' else .22)
        finish(key,(width,width,1))
    m.ribbon([(0,0,0),(-.05,.03,.28),(.037,0,.51),(.09,.02,.71),(.03,.06,1)],
             [.118,.076,.064,.047,.005],BARK)
    for i in range(8):
        d = X*cos(i*2.4)+FRONT*sin(i*2.4)
        m.ribbon([UP*.38,UP*.51+d*.14,UP*.64+d*.26,UP*(.94+.11*sin(i))+d*.321],[.052,.041,.027,.006],BARK,n=5)
        m.ribbon([UP*.29,UP*.05+d*.08,d*.26],[.047,.06,.004],BARK,n=5)
    finish("Wildwood")
    for i in range(15):
        a = i*2.4
        p = (cos(a)*.089*i**.6,sin(a)*.08*i**.6,.27-.025*i)
        m.ball(p,(.236,.199,rng.uniform(.09,.17)),ROSE if i<10 else BARK,n=8,k=4)
    finish("Blossom")


def nightbloom():
    """Whorls of curved leaves and cupped blossoms. Origin at ground level."""
    def blade(base,direction,length,rise,width,slot):
        side = direction.cross(UP)
        points = []
        for i in range(7):
            t = i/6
            p = base + length*direction*t + UP*rise*(1.22*t-.22*t*t)
            if slot==COPPER:
                p += UP*sin(pi*t)*.29
            points.append(p)
        start = len(m.verts)
        m.ribbon(points,.01,slot,n=6)
        for i,point in enumerate(points):
            along = points[min(i+1,6)]-points[max(i-1,0)]
            normal = along.cross(side).normalized()
            r = width*(.037+sin(pi*i/6)**.73)
            for j in range(6):
                a = j*tau/6
                m.verts[start+i*6+j] = point + side*(r*cos(a)) + normal*(r*(.16*sin(a)-.28*cos(a)**2))

    for i in range(15):
        d = X*cos(i*2.4)+FRONT*sin(i*2.4)
        blade(.06*d,d,.53+.095*(i%4),.18+.083*(i%7),.084+.022*(i%3),COPPER)
        if i%3:
            continue
        bud = .48*d+UP*(.58+.06*(i%7))
        m.ribbon([zero,.16*d+UP*.34,bud-d*.08-UP*.15,bud],[.027,.022,.018,.013],COPPER,n=6)
        for j in range(10):
            ray = X*cos(j*pi/5)+FRONT*sin(j*pi/5)
            blade(bud,ray,.137 if j%2 else .245,.204 if j%2 else .118,
                  .071 if j%2 else .094,STAR if j%2 else ROSE)
        m.ball(bud+UP*.13,(.063,.063,.057),PEARL,n=9,k=5)
    finish('Waterlily',None)


def silk():
    for key in ['Drape','Falls','Veil','Dome','Sigil']:
        w,h = (24,14) if key not in ('Dome','Sigil') else (48,12)
        for i in range(w+1):
            for j in range(h+1):
                u,v = i/w,j/h
                x = u-.5
                if key=='Drape':
                    p = (x,.035*sin(7*pi*u)*(1+v),-v*(1-.88*x*x-.04*cos(6*pi*x)))
                elif key=='Falls':
                    p = (x*(1+.46*v),-.16-.62*(1-exp(-v*23))+.37*x*x+.061*sin(11*pi*u),-v)
                elif key=='Veil':
                    p = (x*(1-.18*(v-.5)**2),.36*x*x,(.5-v)*(1-.39*x*x))
                elif key=='Dome':
                    a = v*pi*.499
                    p = (cos(tau*u)*cos(a),sin(tau*u)*cos(a),sin(a))
                else:
                    r = .0001+.9999*v
                    p = (cos(tau*u)*r,sin(tau*u)*r,.017*(1-r*r))
                m.verts.append(Vector(p))
                if i and j:
                    a = i*(h+1)+j
                    indices = [a-h-2,a-1,a,a-h-1]
                    if key!='Dome':
                        indices.reverse()
                    m.faces.append(indices)
                    m.slots.append((STAR,True))
                    for k in indices:
                        if key=='Sigil':
                            m.uv.append((.5+.5*m.verts[k].x,.5+.5*m.verts[k].y))
                        else:
                            m.uv.append(((k//(h+1))/w,1-(k%(h+1))/h))
        finish(key,None)
    for s in [-1,1]:
        points = [(s*(.075+.14*sin(pi*j/20)),j/20,.19*sin(pi*j/20)) for j in range(21)]
        m.ribbon(points,[.008+.038*sin(pi*j/20) for j in range(21)],STAR if s<0 else ICE)
    finish('Tendrils',None)
    for name,size in [('Spore',(.17,)*3),('Spark',(.038,.041,.225)),('Mote',(.032,.032,.051))]:
        m.ball(zero,(.34,.36,.5),ICE,n=7,k=4)
        if name=='Spore':
            for i in range(6):
                m.ball((.27*cos(i),.27*sin(i),.18*sin(i*2)),(.17,.18,.21),STAR,n=6,k=3)
        finish(name,size)


masonry()
metalwork()
scenery()
nightbloom()
silk()
path = ROOT/'game/assets/worlds/realms/Realm.glb'
bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_animations=False)
tint_export(path,{mat.name:list(mat.diffuse_color) for mat in mats})
for i,obj in enumerate(bpy.context.scene.objects):
    obj.location = (3*(i%6),5*(i//6),0)
save(ROOT/'art/blender/environments/Reach/Realm.blend')
