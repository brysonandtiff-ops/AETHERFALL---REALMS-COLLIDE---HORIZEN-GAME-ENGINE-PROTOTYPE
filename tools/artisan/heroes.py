"""Blender 4.3. Run with -b -P tools/artisan/heroes.py -- [hero names].

Schematic playtest sculpts from the 016 boards. Never overwrite the source Meshy files.
"""
import json
import sys
import hashlib
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from forge import *
import build_damage_trial_models as damage

ART=json.loads((ROOT/'docs/art/proposals/REACH_ARTISANS.json').read_text())['heroes']
MOVES={
    'Temporis':'fire brace haul release surge', 'Orion':'fire release cast surge',
    'Morrigan':'cast rush release surge', 'Pixi':'fire rush cast release',
    'Symbion':'strike pull lob brace surge','Korvex':'strike brace haul surge',
    'Noxis':'lob fire guard release', 'Maximus':'strike rush pull release',
}
SIDES=((-1,'Left'),(1,'Right'))
B='Body'
H='Crown'
A='Back'


def dial(m,p,r,bone,orbit=False):
    m.hoop(p,r,r*.041,2,bone)
    m.hoop(p,r*.86,r*.014,4,bone)
    for j in range(12):
        d=UP*cos(j*pi/6)+X*sin(j*pi/6)
        m.rod(p+d*r*.90,p+d*r*(1.14 if j%3==0 else 1.01),r*.032,3,bone,.002,5,True)
    if orbit:
        for s in [-1,1]:
            m.hoop(p,r*.73,r*.025,3,bone,v=(UP+FRONT*s).normalized())
            m.ball(p+s*.73*r*X,(r*.14,)*3,4,bone,10,6)
        m.ball(p,(r*.36,)*3,1,bone)
    else:
        m.rod(p,p+r*(.44*X+.66*UP),r*.04,3,bone,.002,6)
        m.rod(p,p+r*(-.55*X+.28*UP),r*.05,3,bone,.003,6)
        m.ball(p,(r*.14,)*3,4,bone,10,6)


def focus(m,parts,name,p,k,s,b,view=False):
    if name in damage.HEROES:
        if (name=='Solsera')==(s<0) or name=='Emberlyn':
            damage.equipment(parts,name,p,k,b,1 if view else -1,s)
        return
    if s<0 and name not in ('Symbion','Pixi','Noxis'):return
    c=p+UP*.21*k-FRONT*(.12*k if view else -.05*k)
    if name in ('Temporis','Orion'):
        dial(m,c,.172*k,b,name=='Orion')
        m.rod(p-UP*.20*k,c-UP*.16*k,.029*k,2,b)
    elif name=='Noxis':
        m.ball(c-UP*.09*k,(.093*k,.093*k,.114*k),4,b)
        for j in range(3):m.hoop(c-UP*(.04+.05*j)*k,.094*k,.012*k,2,b,v=FRONT)
        m.rod(c,c+UP*.089*k,.048*k,3,b)
    elif name=='Korvex':
        c+=UP*.086*k
        m.rod(p-UP*.63*k,c,.042*k,2,b)
        for j in (-1,0,1):
            a=c+j*.105*k*X
            m.rod(a-.14*k*UP,a+.14*k*UP,k*.079,1,b,n=8,flat=True)
            for z in [-1,1]:
                m.rod(a+z*.13*k*UP,a+z*.199*k*UP,.091*k,2,b,.014*k,6,True)
            m.ball(a+.075*k*(FRONT if not view else -FRONT),(.031*k,.031*k,.084*k),4,b)
    elif name=='Morrigan':
        m.ribbon([c+k*.182*(sin(t)*X+cos(t)*UP) for t in [pi*j/16 for j in range(33)]],
                 [.001+.036*k*sin(j*pi/32) for j in range(33)],2,b)
        m.ball(c,(.064*k,)*3,4,b)
    else:
        m.ball(c,(.059*k,)*3,4,b)
        for i in range(7):
            d=(X*cos(i*tau/7)+UP*sin(i*tau/7))*k
            m.rod(c+.076*d,c+.165*d,.042*k,2 if name=='Symbion' else 3,b,.002,6,True)


def glove(m,name,b,s,elbow,p,k):
    d=(p-elbow).normalized()
    m.rod(elbow,p,.105*k,0,b,.067*k)
    for j in range(3):
        o=elbow.lerp(p,.12+.245*j)
        r=(.119-.013*j)*k
        m.rod(o,o+d*.114*k,r,1,b,r*.83,10,True)
        m.rod(o,o+d*.018*k,r*1.022,3 if j!=1 else 2,b,n=10,flat=True)
    m.ball(p,(.084*k,.086*k,.082*k),0,b)
    for j in range(4):
        a=p+Vector(((j-1.5)*.034,.041 if d.y>0 else -.041,.018))*k
        m.rod(a,a-.065*UP*k,.024*k,2,b,.018*k,8)
    m.ball(p+X*s*.075*k,(.027*k,.036*k,.036*k),4,b,8,5)


def vambrace(m,name,p,s,b):
    """Dorsal profiles follow the sloping wrist toward the camera, clear of the aim line."""
    radial=Vector((s*.976,.218,0))
    distal=Vector((-.218*s,.976,.37)).normalized()
    normal=Vector((-.218*s*.37,.976*.37,-1)).normalized()*-1
    def at(x,y,z):
        return p+radial*x+distal*y+normal*z
    for j in range(3):
        y=-.064-.062*j
        radius=.102+.009*j
        # Back of the armored sleeve. Fillets enclose each band of enamel.
        m.rod(at(0,y-.055,0),at(0,y+.024,0),radius,1,b,radius-.009,12,True)
        m.rod(at(0,y-.055,0),at(0,y-.044,0),radius+.003,2,b,n=12,flat=True)
        m.rod(at(0,y-.042,0),at(0,y-.037,0),radius+.003,3,b,n=12,flat=True)
        for k in (-1,0,1):
            m.rod(at(k*.062,y-.033,radius-.012*abs(k)),at(k*.057,y+.021,radius-.008-.012*abs(k)),
                  .006 if k else .004,3 if k else 4,b,.001,6)
    for j in range(4):
        finger=(j-1.5)*.041
        h=.065-.006*abs(j-1.5)
        base=at(finger,.041,h)
        joint=at(finger,.113,h*.77)
        m.ball(base,(.024,.034,.027),2,b,10,7)
        m.rod(base,joint,.023,1,b,.019,8,True)
        m.rod(joint,at(finger,.123,-.004),.02,0,b,.016,8)
        m.ball(joint,(.019,.021,.021),3,b,8,6)
    m.rod(at(-.063,-.015,.015),at(-.105,.026,.048),.032,2,b,.023,10)
    m.rod(at(-.105,.026,.048),at(-.094,.082,.046),.024,1,b,.017,10)
    gem=at(0,-.049,.112)
    count={'Temporis':12,'Korvex':6,'Pixi':4,'Noxis':8,'Symbion':7,'Solsera':9,
           'Rookbite':4,'Morrigan':3,'Emberlyn':5,'Hexmire':7,'Orion':8,'Vandalisk':3}.get(name,6)
    m.rod(gem-normal*.044,gem,.079,2,b,.069,count,True)
    m.rod(gem,gem+normal*.009,.062,0,b,.058,count,True)
    m.hoop(gem+normal*.009,.055,.0038,3,b,v=distal,u=radial,n=count*2)
    for j in range(count):
        d=radial*sin(tau*j/count)+distal*cos(tau*j/count)
        m.rod(gem+d*.028+normal*.014,gem+d*.048+normal*.012,.004,3,b,.001,5)
    m.rod(gem+normal*.009,gem+normal*.026,.029,4,b,.014,count,True)
    for k in (-1,1):
        m.ribbon([at(k*.068,.052,.041),at(k*.092,-.018,.067),at(k*.085,-.102,.079),
                  at(k*.067,-.166,.113)],[.003,.009,.006,.002],2,b,6,True)


def companion(m,view):
    if view:
        for s,b in SIDES:
            p=Vector((s*.31,.73,-.218))
            m.rod(p+Vector((s*.11,-.45,-.27)),p,.103,1,b,.071)
            m.ball(p,(.097,.117,.08),3,b)
            for i in range(3):m.ball(p+Vector((.046*(i-1),.033,.047)),(.027,.054,.034),1,b)
            m.rod(p-X*.226,p+X*.226,.034,2,b)
            m.rod(p+Vector((s*.019,-.147,-.081)),p+Vector((s*.009,-.092,-.032)),.111,2,b,.108,12)
            m.hoop(p+Vector((s*.016,-.133,-.064)),.111,.008,3,b,v=(UP+FRONT*.48).normalized())
            m.ball(p+Vector((s*.014,-.169,.018)),(.043,.026,.044),4,b,10,6)
        return
    m.ball((0,.12,.48),(.33,.505,.317),1,B,24,14)
    for s,b in SIDES:
        for y,bone in ((-.20,b),(.45,'Rear'+b)):
            m.rod((.192*s,y,.49),(.215*s,y,.111),.126,1,bone,.086)
            m.ball((s*.214,y-.055,.096),(.117,.16,.097),3,bone)
            for i in [-1,0,1]:
                m.ball((s*.214+.055*i,y-.17,.077),(.042,.057,.05),1,bone,10,6)
    m.hoop((0,.011,.48),.337,.044,2,B)
    m.hoop((0,.011,.48),.351,.012,3,B)
    m.ribbon([(0,.59+.157*sin(i*.25),.71-.14*cos(i*.25)) for i in range(24)],
             [.084-i*.0028 for i in range(24)],1,A)
    m.ball((0,-.37,.754),(.383,.337,.356),1,H,28,18)
    m.ball((0,-.591,.663),(.259,.158,.192),0,H)
    for s,b in SIDES:
        m.ball((s*.347,-.345,.768),(.158,.18,.277),0,H,tilt=(-.16,-s*.21,0))
        m.ball((s*.153,-.649,.819),(.086,.069,.092),0,H)
        m.ball((s*.137,-.701,.86),(.025,.018,.024),3,H)
        m.ball((s*.094,-.69,.634),(.113,.085,.081),1,H)
        m.ball((s*.145,-.627,.931),(.073,.027,.027),3,H)
        m.ball((s*.431,-.762,.561),(.06,.07,.083),3,H)
    m.ball((0,-.753,.705),(.094,.058,.068),0,H)
    m.rod((-.44,-.766,.56),(.44,-.766,.56),.04,2,H,n=16)
    m.rod((0,-.306,.369),(0,-.359,.369),.087,4,B,n=6,flat=True)


def crest(m,name):
    # Headgear and back silhouette stay on separate pivots during casting.
    if name=='Temporis':
        dial(m,Vector((0,.24,1.60)),.456,A)
        for z in [-1,1]:
            m.rod((0,-.212,1.307+z*.114),(0,-.231,1.307),.074,4,B,.012,8,True)
    if name=='Orion':
        dial(m,Vector((-.32,.24,1.65)),.311,A,True)
        m.hoop((.061,-.161,1.67),.055,.013,3,H)
        m.rod((0,0,1.78),(0,0,1.81),.247,2,H)
        m.rod((0,0,1.81),(0,0,1.94),.152,0,H,.12)
    if name=='Hexmire':
        m.ball((0,0,1.786),(.388,.345,.05),0,H,tilt=(0,.108,0))
        m.ribbon([(0,0,1.77),(0,.02,1.94),(.057,.042,2.087),(.22,.018,2.14),(.28,0,2.05)],
                 [.193,.135,.069,.038,.002],1,H,12)
        m.ball((.28,0,2.04),(.037,)*3,4,H)
    if name=='Noxis':
        m.ribbon([(0,-.109,1.648),(0,-.247,1.59),(0,-.291,1.49)],[.078,.044,.003],3,H)
        for j in range(5):
            x=(j-2)*.088
            m.rod((x,-.197,.88),(x,-.197,1.016),.032,4,B)
            m.rod((x,-.197,.97),(x,-.197,1.031),.036,2,B)
    if name=='Korvex':
        m.ball((0,-.22,1.311),(.172,.141,.168),4,B)
        for j in range(5):
            x=(j-2)*.039
            m.rod((x,-.22,1.563),(x,-.231,1.739),.009,4,H)
    for s,b in SIDES:
        def plume(points,radii,q,bone=A):
            m.ribbon([(s*x,y,z) for x,y,z in points],radii,q,bone,8,True)
        if name in ('Morrigan','Symbion','Korvex'):
            plume([(.077,-.083,1.752),(.174,-.01,1.855),(.183,0,1.953),(.096,-.03,2.05)],
                  [.034,.052,.023,.002],2,H)
        if name in ('Temporis','Symbion','Emberlyn','Solsera','Morrigan'):
            for j in range(4):
                plume([(.027,.007,1.792),(.124,.034*j,1.77),(.174,.061*j,1.614),
                       (.146+.012*j,.08*j,1.43),(.219,.133*j,1.247-j*.065)],
                      [.064,.075,.058,.044,.002],(3 if name=='Temporis' else 2) if j%2 else 1,H)
        if name=='Symbion':
            for j in range(3):
                plume([(.12,.19,1.28),(.42,.24,1.55-.19*j),(.68,.14,1.73-.29*j),
                       (.52,.03,1.95-.31*j)],[.065,.042,.024,.002],2)
                m.ball((s*.678,.14,1.73-.29*j),(.041,)*3,4,A)
        elif name=='Pixi':
            for i in [1,-1]:
                c=Vector((s*.425,.196,1.39+i*.211))
                u=Vector((s*.76,0,i*.65))
                v=Vector((-.65*s,0,i*.76))
                for j in range(3):
                    r=.36-j*.066
                    m.hoop(c,r,.019 if not j else .008,[2,3,4][j],A,u=u,v=.346*v)
                m.ball(c,(.038,)*3,4,A)
            plume([(.04,0,1.78),(.137,0,1.956),(.231,0,1.979)],[.018,.012,.009],2,H)
            m.ball((s*.231,0,1.979),(.042,)*3,4,H)
        elif name=='Korvex':
            for j in range(4):
                z=1.127+.111*j
                plume([(.38,-.042,z+.061),(.27,-.225,z+.049),(.126,-.321,z-.001),(.021,-.377,z-.074)],
                      [.082,.064,.037,.005],1 if j%2 else 2,B)
                x=s*(.221+.094*j)
                m.rod((x,0,1.59),(x+.09*s,0,1.954-.084*j),.064,3,b,.002,6,True)
            for j in range(6):m.hoop((s*.53,0,1.53-.048*j),.035,.007,2,b,u=X if j%2 else FRONT,n=12)
            m.rod((s*.53,0,1.104),(s*.53,0,1.267),.061,4,b,n=6)
            for z in [1.091,1.258]:m.rod((s*.53,0,z),(s*.53,0,z+.038),.087,2,b,.061,6,True)
        elif name in ('Noxis','Bombuckle'):
            y=.21
            m.rod((s*.171,y,1.031),(s*.171,y,1.70),.157,0,A)
            for j in range(5):
                m.hoop((s*.171,y,1.123+.131*j),.157,.023,2,A,v=FRONT)
            plume([(.171,y,1.7),(.171,y,1.825),(.291,y,1.84),(.335,.11,1.507)],[.04]*4,2)
            if name=='Bombuckle':m.rod((s*.11,0,1.656),(s*.402,.06,1.799),.083,1,H,.002,7)
        elif name in ('Morrigan','Solsera'):
            for j in range(7 if name=='Morrigan' else 2):
                plume([(.12,.12,1.52),(.33,.27,1.63-j*.073),(.57,.368,1.69-j*.125),
                       (.72,.439,1.83-j*.193 if name=='Morrigan' else .75-.23*j)],[.08,.094,.06,.002],(j%3 if name=='Morrigan' else 2))
        elif name=='Rookbite':
            for j in range(4):
                m.rod((s*(.024+j*.044),0,1.74),(s*(.024+j*.044),0,1.884+j*.022),.042,2,H,n=4,flat=True)
        elif name=='Vandalisk' and s<0:
            for j in range(3):
                m.rod((-.35,0,1.52),(-.41-j*.16,0,2.09-j*.134),.124,2,b,.002,5,True)
                m.rod((-.35,-.08,1.52),(-.401-j*.15,-.038,2.01-j*.134),.043,4,b,.002,5,True)


# Surface colours and skull proportions for the unmasked characters.
VISAGES={
    'Temporis':('bf815d','eee6ff',1.01,1.03),
    'Emberlyn':('924437','ff773a',.93,1.01),
    'Solsera':('a9653e','f6cb65',.91,1.03),
    'Symbion':('bd5d79','6e173a',.89,.98),
    'Bombuckle':('779436','cd552c',1.37,1.16),
    'Orion':('865442','61302a',1.10,1.00),
    'Hexmire':('77aca1','251730',.96,1.02),
}


def visage(m,name):
    if name not in VISAGES:
        m.ball((0,.014,1.682),(.158,.169,.184),1,H,20,14)
        if name=='Pixi':
            m.ball((0,-.096,1.665),(.197,.156,.163),0,H,24,16)
            for s,_ in SIDES:
                m.ball((s*.067,-.238,1.669),(.027,.017,.053),4,H)
                m.hoop((s*.063,-.214,1.667),.085,.01,2,H,v=UP*1.21)
            return
        if name=='Vandalisk':
            for i in range(-2,3):
                x=i*.057
                m.rod((x,-.125,1.56+.04*abs(i)),(x,-.217,1.732+.06*i),.058,2,H,.002,5,True)
                m.ball((x,-.196,1.68+.018*i),(.02,.016,.016),4,H,8,6)
            return
        if name=='Morrigan':
            m.section((0,0,0),[(1.37,.142,.136,0,-.123),(1.619,.114,.109,0,-.113),
                      (1.712,.151,.123,0,-.072),(1.859,.093,.102)],0,H,14)
            for s,_ in SIDES:
                m.ribbon([(0,-.196,1.666),(s*.112,-.169,1.744),(s*.26,-.081,1.931)],
                         [.018,.047,.001],3,H)
                m.ball((s*.066,-.192,1.675),(.026,.013,.011),4,H)
            return
        if name=='Noxis':
            for s,_ in SIDES:
                m.ball((s*.081,-.137,1.694),(.071,.057,.071),0,H)
                m.hoop((s*.079,-.186,1.691),.064,.01,2,H)
                m.ball((s*.076,-.181,1.693),(.044,.025,.044),4,H)
            m.ball((0,.02,1.796),(.204,.219,.126),1,H)
            return
        # A crenellated iron visor and a cathedral portcullis have different openings.
        m.section((0,-.069,1.491),[(0,.098,.093),(.113,.177,.153),(.244,.174,.157),
                  (.31,.124,.118)],0,H,10,faceted=True)
        if name=='Rookbite':
            m.rod((-.133,-.214,1.687),(.137,-.214,1.687),.018,4,H)
            for j in range(5):
                x=(j-2)*.038
                m.rod((x,-.183,1.544),(x,-.221,1.636),.012,2,H)
        return
    _,_,w,h=VISAGES[name]
    m.section((0,-.033,1.663),[(z*h,rx*w,ry,0,y) for z,rx,ry,y in [
        (-.157,.034,.047,-.052),(-.126,.078,.081,-.037),(-.077,.111,.109,-.021),
        (-.014,.142,.129,-.006),(.029,.134,.123,0),(.072,.143,.141,0),
        (.139,.117,.114,.015),(.172,.063,.071,.014),(.183,.011,.02,.014)]],5,H,26)
    gob=name=='Bombuckle'
    m.ball((0,-.164,1.633),(.047 if gob else .021,.043 if gob else .023,.033),5,H)
    m.ball((0,-.151,1.588),(.062 if gob else .037,.012,.007),0,H)
    m.ball((0,.022,1.751),(.161*w,.159,.134),6,H,22,12)
    for s,_ in SIDES:
        m.rod((s*.104*w,0,1.614),(s*(.40 if gob else .204)*w,.032,1.759),.053,5,H,.002,10)
        m.hoop((s*.145*w,-.061,1.564),.028,.007,3,H,n=14)
        x=.056*s*w
        m.ball((x,-.15,1.669),(.036*w,.017,.019*h),0,H,tilt=(0,-.17*s,0))
        m.ball((x,-.162,1.669),(.021*w,.011,.014*h),4,H)
        m.ribbon([(x*.34,-.16,1.694),(x*1.12,-.151,1.712),(x*1.91,-.112,1.718)],
                 [.007,.011,.002],6,H)
        if gob:
            m.rod((x,-.169,1.56),(x*.84,-.209,1.627),.021,3,H,.001,7)
        for j in range(4):
            a=s*(.033*j+.008)*w
            m.ribbon([(a,-.083,1.782),(a+.047,-.142,1.823),
                      (a+.085,-.177,1.755+.025*s),(.157*s*w,-.104,1.606-.034*j)],
                     [.061,.052,.031,.002],6,H)
        if name in ('Temporis','Orion'):
            m.ribbon([(s*.119,-.084,1.639),(s*.079,-.131,1.549),
                      (0,-.143,1.50),(s*.02,-.187,1.359 if name=='Temporis' else 1.476)],
                     [.028,.043,.056,.002],6,H)
        if name=='Emberlyn':
            for i in range(3):
                m.ribbon([(s*.044,.091,1.776),(s*.072,.188,1.983),(.24*s,.343,2.079-.088*i),
                          (.381*s,.582,1.71-.243*i)],[.066,.089,.061,.002],6,H,9)
    if name=='Solsera':
        m.hoop((0,.068,1.751),.264,.021,3,H)
        m.rod((0,-.191,1.712),(0,-.179,1.937),.044,2,H,.001,6,True)


def articulate(arm,name):
    # Follow-through only, leaving the root stationary for the gameplay controller.
    for track in arm.animation_data.nla_tracks:
        action=track.strips[0].action
        duration=action.frame_range[1]-1
        for bone in arm.pose.bones:
            if not bone.name.startswith(('Fore','Shin')):continue
            curve=action.fcurves.find(bone.path_from_id('rotation_euler'),index=0)
            if curve is None:continue
            for point in curve.keyframe_points:
                t=(point.co.x-1)/duration
                side=1 if 'Right' in bone.name else -1
                if track.name=='March':
                    angle=.46*max(0,side*sin(t*tau)) if 'Shin' in bone.name else -.08+.08*side*sin(t*tau)
                elif track.name.startswith('Cast'):
                    idx=int(track.name[-1])
                    reach=.43 if idx%2 or side>0 else .22
                    angle=sin(pi*t)*(.101 if 'Shin' in bone.name else -reach)
                elif track.name=='Idle' and 'Fore' in bone.name:
                    angle=-.068*sin(pi*t)
                else:angle=0
                point.co.y=angle
            curve.update()


def knight(m,parts,name,view):
    if name=='Maximus':
        companion(m,view)
        return
    if view:
        for s,b in SIDES:
            p=Vector((s*.328,.687,-.232))
            glove(m,name,b,s,Vector((s*.46,.18,-.518)),p,1.13)
            vambrace(m,name,p,s,b)
            focus(m,parts,name,p,.588,s,b,True)
        return
    broad=name in ('Rookbite','Korvex','Bombuckle','Orion')
    w={'Pixi':.151,'Korvex':.372,'Orion':.255,'Symbion':.168,'Solsera':.176,'Bombuckle':.342}.get(name,.31 if broad else .207)
    # A fluted waist, separate cuirass, hip guards and a split mantle.
    m.section((0,0,0),[(.82,w,.159),(.90,.215,.14),(1.08,w*.716,.136),
              (1.254,w,.17),(1.45,w*1.11,.206),(1.536,w*.69,.119)],1,B,18)
    for j in range(3):
        m.section((0,0,.948+.046*j),[(0,.226,.168),(.009,.231,.175),(.033,.21,.151)],2 if j!=1 else 0,B)
    m.rod((0,-.156,1.013),(0,-.197,1.013),.055,3,B,n=6,flat=True)
    m.rod((0,0,1.43),(0,0,1.66),.096,0,B)
    visage(m,name)
    if name!='Korvex':
        m.ball((0,-.201,1.406),(.056,.051,.073),4,B,8,6,flat=True)
    crest(m,name)
    for s,b in SIDES:
        if name not in ('Pixi','Bombuckle'):
            z=.65 if broad else (.193 if name in ('Temporis','Morrigan','Hexmire') else .395)
            for j in range(3):
                m.section((0,0,0),[(z+.091*j,.078,.048,s*(.205+.084*j),.378-.111*j),
                          (.787,.135,.105,s*(.102+.084*j),.235-.093*j),
                          (1.003,.093,.058,s*.058*(1+j),.14-.062*j)],j%2,B,9)
                m.ribbon([(s*.062*(j+1),.097-.059*j,1.003),(s*(.106+.092*j),.13-.091*j,.785),
                          (s*(.205+.084*j),.325-.111*j,z+.091*j)],.011,2,B)
        leg='Rear'+b
        ankle=Vector((.195*s,.051*s,.159))
        knee=Vector((.168*s,-.044,.513))
        m.rod((.145*s,0,.932),knee,.128,0,leg,.088)
        leg='Shin'+b
        m.rod(knee,ankle,.119,1,leg,.076)
        m.ball(ankle+Vector((0,-.071,-.066)),(.107,.194,.093),0,leg)
        m.ball(ankle+Vector((0,-.178,-.062)),(.103,.096,.066),2,leg)
        m.ball(knee+FRONT*.082,(.097,.064,.126),2,leg,10,6,flat=True)
        m.rod(knee+FRONT*.121,knee+FRONT*.159,.041,3,leg,n=5)
        p=Vector((s*(w+.166),-.227,.923+.061*s))
        joint=Vector((s*(w+.16),-.015,1.203))
        shoulder=Vector((s*(w+.036),0,1.466))
        m.rod(shoulder,joint,.106,0,b,.087)
        glove(m,name,"Fore"+b,s,joint,p,1.14 if broad else .898)
        for j in range(1 if name in ('Morrigan','Pixi','Hexmire','Emberlyn','Symbion') else 3):
            r=(.211 if broad else .139)-.014*j
            c=shoulder+Vector((s*.025*j,0,-.061*j))
            m.ball(c,(r,r*.948,r*.678),1 if j!=1 else 2,b,14,8,tilt=(0,s*.26,0))
            m.hoop(c,r*.974,.009,3,b,v=FRONT,u=Vector((.966,0,-s*.26)),n=18)
        if name in ('Solsera','Orion','Emberlyn'):
            m.ribbon([(s*w,-.114,1.499),(-.041*s,-.216,1.294),(-s*.18,-.129,1.01)],
                     [.034,.047,.03],2,B)
        elif name in ('Rookbite','Bombuckle','Temporis'):
            for j in range(3):
                m.ribbon([(s*.029,-.182,1.372-.058*j),(s*w*.53,-.162,1.449-.068*j),
                          (s*w,-.089,1.498-.067*j)],[.014,.031,.008],2 if j else 3,B)
        focus(m,parts,name,p,.86,s,"Fore"+b)
    size=damage.HEROES.get(name,{}).get('scale',{'Pixi':(.96,.9,.73),'Korvex':(1.263,1.22,1.19)}.get(name,(1,1,1)))
    # Adapt proportions on the full mesh, including held props.
    return Vector(size)


def build(name):
    reset()
    if name=='Korvex':
        ref=ROOT/'evidence/characters/CHR_Korvex/originals/Korvex_The_Hollow_Titan_CANONICAL_v1.png'
        assert hashlib.sha256(ref.read_bytes()).hexdigest()=='697796f1da2a4561c19671ee20e44f38e830634e61f803a71206204f5d615ec6'
    colors=ART[name]['palette']
    mats=[surface(label,'filigree' if i in (1,2) else None,colors[i],
                  [.088,.31,.58,.69,.1][i],[.66,.39,.44,.29,.24][i],.93 if i==4 else 0)
          for i,label in enumerate(('Mantle','Enamel','Chased relief','Rim','Aether'))]
    if name in VISAGES:
        mats.extend([surface('Complexion',None,VISAGES[name][0],.01,.63),
                     surface('Hair',None,VISAGES[name][1],.035,.51)])
    out=ROOT/'game/assets/characters/heroes'/('CHR_'+name)
    out.mkdir(exist_ok=True,parents=True)
    gestures=damage.HEROES[name]['gestures'] if name in damage.HEROES else MOVES[name].split()
    assert len(gestures)==len(ART[name]['actions'])
    for view in [False,True]:
        m=Loft(mats)
        extras=damage.Sculpt(mats)
        size=knight(m,extras,name,view) or Vector((1,1,1))
        mesh=m.mesh(name+(' hands' if view else ' body'))
        meshes=[mesh]
        if extras.parts:
            other=damage.merge_parts(extras.parts,name+' focus')
            # Give the legacy equipment a planar detail projection.
            if not other.data.uv_layers:other.data.uv_layers.new()
            for loop in other.data.loops:
                x,y,z=other.data.vertices[loop.vertex_index].co
                other.data.uv_layers.active.data[loop.index].uv=(x+z,y-z)
            meshes.append(other)
        for obj in meshes:
            for v in obj.data.vertices:v.co=v.co*size
        if view:
            arm=rigging.rig('FirstPersonRig',[(b,(s*.329,.56,-.269),.16,None) for s,b in SIDES])
            rigging.first_person_motion(arm,gestures,name)
        else:
            joints=[(B,(0,0,.944),None),(H,(0,0,1.569),B),(A,(0,.14,1.337),B)]
            for s,b in SIDES:joints+=[(b,(s*.307,0,1.475),B),('Rear'+b,(s*.161,0,.894),B)]
            if name=='Maximus':
                joints=[(B,(0,0,.412),None),(H,(0,-.26,.622),B),(A,(0,.52,.549),B)]
                for s,b in SIDES:joints+=[(b,(s*.194,-.20,.47),B),('Rear'+b,(s*.194,.45,.47),B)]
            else:
                w={'Pixi':.151,'Korvex':.372,'Orion':.255,'Symbion':.168,'Solsera':.176,'Bombuckle':.342,
                   'Rookbite':.31}.get(name,.207)
                for s,b in SIDES:
                    joints.extend([('Fore'+b,(s*(w+.16),-.015,1.203),b),
                                   ('Shin'+b,(s*.168,-.044,.513),'Rear'+b)])
            arm=rigging.rig('WorldRig',[(j,Vector(p)*size,.2,parent) for j,p,parent in joints])
            rigging.world_motion(arm,gestures,name)
            def tilt(x,y=0,z=0):
                return ((0,0,0),(x,y,z))
            rigging.install_clips(arm,{
                'Flinch':[(1,{}),(4,{B:tilt(.09,0,.07),H:tilt(.103)}),(11,{})],
                'Victory':[(1,{}),(10,{B:tilt(-.09)}),(24,{H:tilt(-.13),A:tilt(0,.2),
                  'Right':tilt(-1.16,.12,-.32) if name!='Maximus' else tilt(-.25)}),(58,{})],
                'Defeat':[(1,{}),(22,{B:tilt(.19),H:tilt(.339),A:tilt(.16)}),(55,{})]})
            articulate(arm,name)
        for obj in meshes:rigging.bind(obj,arm)
        path=out/('Artisan_View.glb' if view else 'Artisan_World.glb')
        rigging.export(arm,meshes,path)
        tint_export(path,{mat.name:list(mat.diffuse_color) for mat in mats})
        if view:
            for obj in [arm]+meshes:obj.hide_set(True)
    save(ROOT/'art/blender/characters'/('CHR_'+name)/'Artisan_016.blend')


if __name__=='__main__':
    for hero in (sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ART):
        build(hero)
