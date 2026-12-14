"""Generate repeatable tileable material maps for Reach. Run with numpy/scipy/Pillow."""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'game/assets/textures/Reach'
OUT.mkdir(exist_ok=True)


def surface(name, n, seed, rough, metal, light, dark):
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:n, 0:n].astype('float32') / n

    def noise(size, stretch=1):
        grid = rng.uniform(-1, 1, (size, size*stretch)).astype('float32')
        return map_coordinates(grid, [y*size, x*size*stretch], order=3, mode="grid-wrap")

    def save(key, a):
        img = Image.fromarray((np.clip(a, 0, 1)*255).astype('uint8'))
        img.save(OUT / (name+'_'+key+'.png'),compress_level=5)

    patina = noise(6)*.6 + noise(15)*.25 + noise(31)*.1 + noise(64)*.05
    grain = noise(156)+rng.normal(0, .13, (n,n))
    height = .003*grain + .01*patina
    mask = .5 + patina*.4 + grain*.08
    if name in ('marble','onyx'):
        bend = 2.5*patina + .055*noise(95)
        vein = np.abs(np.sin(np.pi*(x*2+y*4+bend)))
        layers = np.exp(-vein*7)
        mask += layers*(.5 if name=='onyx' else -.44)
        height -= layers*.011
        rough = rough+layers*.13
    elif name == 'ashlar':
        u,v = (x*4 + np.floor(y*8)*.5)%1, (y*8)%1
        dist = np.minimum(np.minimum(u,1-u)*2,np.minimum(v,1-v))
        bevel = np.clip((dist-.017+.011*grain+.014*patina)/.061,0,1)
        height += .19*bevel + .029*noise(48)+.085*patina
        mask += .26*bevel-.55*(1-bevel)+.057*noise(54)
    elif name == 'verdigris':
        oxidation = np.clip((patina+.08)*3,0,1)
        mask = 1-oxidation*.89 + .12*grain
        height += .025*oxidation + .009*noise(63)
        metal = metal*(1-oxidation*.76)
        rough = rough+.37*oxidation
    elif name == 'moss':
        height += .12*patina + .016*grain
        mask += .23*noise(35)
    elif name == 'filigree':
        # Fine chisel tracks and alternating recessed lozenges for armour.
        fine = np.sin(2*np.pi*93*x) * np.cos(2*np.pi*91*y)
        ridge = np.abs(np.sin(2*np.pi*4*(x+y))*np.sin(2*np.pi*4*(y-x)))
        mask = .58+.24*patina + .12*grain + .1*fine - .38*np.exp(-ridge*12)
        height += .019*np.clip(ridge*6,0,1)+.002*fine
    else:
        height += .01*noise(30,6)
    sy, sx = [(.5*n/512)*(np.roll(height,-1,axis=i)-np.roll(height,1,axis=i)) for i in (0,1)]
    normal = np.stack([-sx,sy,np.ones_like(sx)*.094],-1)
    normal /= np.linalg.norm(normal,axis=-1,keepdims=True)
    rgb = np.array(dark)+(np.array(light)-np.array(dark))*mask[...,None]
    save('color',rgb/255.)
    save('normal',normal*.5+.5)
    save('orm',np.stack([np.clip(.965+height*1.36-.20*(1-mask),.34,1),rough-.078*patina+.06*grain,metal+0*mask],-1))


if __name__=='__main__':
    for i,(name,r,m,light,dark) in enumerate([
        ('marble',.39,.025,[212,204,195],[83,78,111]),
        ('onyx',.31,.18,[91,64,123],[12,11,26]),
        ('ashlar',.72,.02,[153,144,158],[45,40,66]),
        ('verdigris',.33,.91,[223,160,77],[34,80,75]),
        ('moss',.89,0,[125,149,78],[12,46,46]),
        ('brass',.32,.86,[247,189,99],[126,64,27]),
        ('filigree',.48,.52,[255,252,254],[120,116,130])]):
        surface(name,1024 if name!='filigree' else 512,701+i,r,m,light,dark)
