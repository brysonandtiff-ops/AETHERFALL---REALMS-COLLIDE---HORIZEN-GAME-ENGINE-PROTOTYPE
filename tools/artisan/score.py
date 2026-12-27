"""Generate the original hall loop, notification bells and spell accents, with no sampled assets."""
import math
import wave
from pathlib import Path
import numpy as np

BASE=Path(__file__).resolve().parents[2]/'game/audio'
RATE=24000
rng=np.random.default_rng(516)


def clock(length):
    return np.arange(round(RATE*length))/RATE


def note(pitch,length,attack=.025,fall=3.2,glide=0):
    t=clock(length)
    phase=math.tau*440*2**((pitch-69)/12)*(t+glide*t*t/length)
    signal=np.sin(phase)+.34*np.sin(2.006*phase)+.16*np.sin(3.979*phase)+.055*np.sin(6.93*phase)
    return signal*np.minimum(1.,t/attack)*np.exp(-t*fall/length)*np.minimum(1.,(length-t)*13)


def save(name,data):
    with wave.open(str(BASE/(name+'.wav')),'wb') as out:
        out.setparams((1,2,RATE,0,'NONE','PCM'))
        out.writeframes((data/np.max(np.abs(data))*28400).astype('<i2').tobytes())


def phrase(keys,span):
    data=np.zeros_like(clock(span*(len(keys)+2)))
    for j,key in enumerate(keys):
        i=round(j*span*RATE)
        voice=note(key,span*3,.009,4.2)
        data[i:i+len(voice)]+=voice
    return data


def main():
    part=np.zeros_like(clock(32.))
    def add(start,voice):
        np.add.at(part,(round(start*RATE)+np.arange(len(voice)))%len(part),voice)
    for i,chord in enumerate(((38,45,53,64),(34,41,50,57),(41,48,55,60),(36,43,52,58),
                             (38,45,53,60),(31,38,46,57),(34,41,53,60),(33,45,52,61))):
        for j,pitch in enumerate(chord):
            add(i*4+j*.175,note(pitch,6.7,1.83,2.1)*(.26 if j<2 else .12))
        for j,k in enumerate((0,1,2,1,3,2)):
            add(i*4+j*.5,note(chord[k]+12,1.62,.022,4.2)*.061)
    for j,pitch in enumerate([77,76,74,69,72,74,69,65,62,65,69,72,74,72,69,64]):
        add(j*2+.25,note(pitch,4.25,.084,3.6)*.132)
    save('music/Hall',part+.29*np.roll(part,7131)+.11*np.roll(part,17945))
    save('sfx/Select',phrase([69,81],.046))
    save('sfx/Focus',note(86,.123,.016,5.1))
    save('sfx/Victory',phrase([62,69,74,77,81,86],.173))
    save('sfx/Defeat',phrase([58,53,50,45,38],.215))
    for name,pitch,glide,length in [('Pulse',64,-.39,.29),('Ward',53,.32,.49),('Rush',51,.66,.34),
                                       ('Restore',74,.12,.65),('Nova',40,-.28,.92),('Hit',45,-.41,.19)]:
        t=clock(length)
        wind=np.convolve(rng.normal(size=len(t)),np.ones(9)*.11,mode='same')
        wavelet=wind*np.sin(math.pi*t/length)**2
        save('sfx/'+name,note(pitch,length,.021,3.5,glide)+wavelet*(.31 if name=='Restore' else 1.22)
             +note(pitch+7,length,.042,3.85,glide)*.41)
    # Match confirmations. Short and bright so they cut through the court mix.
    save('sfx/Crit',note(88,.15,.002,7.)+.55*note(95,.15,.002,9.))
    elim=np.zeros_like(clock(.46))
    for start,pitch,gain in ((0.,57,1.),(.055,76,.8),(.115,83,.95)):
        i=round(start*RATE);voice=note(pitch,.33,.003,5.5)*gain
        elim[i:i+len(voice)]+=voice
    save('sfx/Elim',elim)
    save('sfx/Alert',phrase([50,57,56],.1)+.5*phrase([38,45,44],.1))

    heroes()


def noise(length,low,high,seed):
    """Band-limited noise, shaped in the frequency domain."""
    count=len(clock(length));local=np.random.default_rng(seed)
    bins=np.fft.rfft(local.normal(size=count));freq=np.fft.rfftfreq(count,1/RATE)
    bins*=1/(1+(low/np.maximum(freq,1.))**4)/(1+(freq/high)**4)
    data=np.fft.irfft(bins,count);return data/np.max(np.abs(data))


# hero: attack note, glide, seconds, noise band, noise gain, attack speed, ultimate motif
HEROES={'KRAIT':(33,-.45,.30,(90,900),1.5,.003,(50,57,62,69)),
    'Nyxara':(57,-.22,.34,(500,2600),.55,.018,(57,56,52,45)),
    'Solsera':(81,-.46,.22,(2600,8000),.30,.002,(62,69,74,81)),
    'Syphra':(52,.55,.21,(2600,7000),2.6,.030,(66,72,71,78)),
    'Symbion':(52,.30,.30,(250,1500),.70,.022,(52,59,64,68)),
    'Temporis':(76,.06,.32,(3000,7000),.10,.004,(76,72,69,76)),
    'Murkfin':(40,.24,.28,(160,1100),1.2,.014,(52,53,52,46)),
    'Tidebreaker':(36,-.30,.40,(120,900),1.7,.003,(45,52,57,52)),
    'Lockjaw':(47,-.62,.17,(700,3600),1.6,.002,(47,53,47,59)),
    'Voltex':(71,-.15,.24,(3400,9500),1.0,.001,(59,71,65,77)),
    'Orion':(64,.30,.30,(1200,4200),.22,.008,(67,71,74,79)),
    'Noxis':(61,-.52,.27,(350,2100),.62,.006,(61,58,64,55))}


def heroes():
    (BASE/'sfx/heroes').mkdir(exist_ok=True)
    for index,(name,(pitch,glide,length,band,gain,attack,motif)) in enumerate(HEROES.items()):
        t=clock(length);air=noise(length,*band,900+index)*np.minimum(1.,t/attack)*np.exp(-t*5.2/length)
        tone=note(pitch,length,attack,4.6,glide)
        if name=='Voltex':tone*=.55+.45*np.sign(np.sin(math.tau*63*t))
        # Blades and bites are mostly air, not a sung note.
        if name in ('Syphra','Lockjaw'):tone*=.3
        save('sfx/heroes/Hero_'+name,tone+gain*air)
        ult=np.zeros_like(clock(1.25))
        for j,key in enumerate(motif):
            i=round(j*.115*RATE)
            for shift,level in ((0,1.),(-12,.6)):
                voice=note(key+shift,.86-j*.03,.006,3.3)*level;ult[i:i+len(voice)]+=voice
        sweep=noise(1.25,*band,950+index);ult+=sweep*np.exp(-clock(1.25)*3.4)*min(gain,1.)*1.1
        save('sfx/heroes/Ult_'+name,ult*np.minimum(1.,(1.25-clock(1.25))*9))
    beat=np.zeros_like(clock(.5))
    for start,level in ((0.,1.),(.17,.7)):
        voice=note(43,.24,.006,6.,-.3)*level;i=round(start*RATE);beat[i:i+len(voice)]+=voice
    save('sfx/Heart',beat)
    for kind,pitch,length,band in (('Light',38,.13,(300,2400)),('Heavy',26,.21,(80,900))):
        for j,label in enumerate('AB'):
            t=clock(length)
            save(f'sfx/Step{kind}{label}',.7*note(pitch+j*2,length,.002,7.,-.3)
                 +noise(length,*band,980+j+(5 if kind=='Heavy' else 0))*np.exp(-t*(34 if kind=='Light' else 20)))


if __name__=='__main__':main()
