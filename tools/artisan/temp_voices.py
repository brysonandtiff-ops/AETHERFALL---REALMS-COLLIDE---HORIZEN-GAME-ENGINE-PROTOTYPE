"""Render TEMPORARY hero lines with the open Kokoro v1.0 speech model (Apache-2.0).

Synthetic placeholders, not actor recordings or approved casting.
Usage: python3 tools/artisan/temp_voices.py kokoro-v1.0.onnx voices-v1.0.bin
"""
import re,subprocess,sys
from pathlib import Path
import numpy as np
import soundfile as sf
from kokoro_onnx import Kokoro

ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'game/scenes/levels/realms/unbound_reach/starfall/voice_lines.gd'
OUT=ROOT/'game/audio/voice/heroes'
# voice, speaking speed, pitch ratio, extra ffmpeg colour
CAST={'KRAIT':('bm_george',.95,.86,'aecho=.8:.6:18:.35'),'Nyxara':('bf_isabella',.90,.90,'aecho=.8:.6:70:.28'),
    'Solsera':('af_bella',1.10,1.04,''),'Syphra':('af_nicole',1.05,.95,'aecho=.8:.5:34:.3'),
    'Symbion':('af_river',1.0,.94,'chorus=.6:.9:45:.4:.25:2'),'Temporis':('bm_daniel',.95,.97,'aecho=.8:.6:120:.25'),
    'Murkfin':('am_onyx',.9,.94,''),'Tidebreaker':('am_fenrir',.88,.80,'aecho=.8:.6:26:.2'),
    'Voltex':('am_echo',1.15,1.05,'tremolo=38:.35'),'Orion':('bm_fable',1.05,1.0,''),'Noxis':('bf_lily',1.0,.95,'')}


def growl(seconds,seed,pitch):
    rate=24000;t=np.arange(round(rate*seconds))/rate;rng=np.random.default_rng(seed)
    wobble=np.cumsum(np.interp(t,np.arange(0,seconds+.1,.05),rng.normal(0,9,len(np.arange(0,seconds+.1,.05)))))/rate
    throat=np.abs(np.sin(np.pi*(pitch*t+wobble)))**3
    air=np.convolve(rng.normal(size=len(t)),np.ones(5)/5,'same')
    data=(throat-.4)*(.7+1.9*air)*(.75+.25*np.sin(2*np.pi*13*t))+.12*air;return data*np.minimum(1,t/.04)*np.minimum(1,(seconds-t)/.14)


def main():
    OUT.mkdir(parents=True,exist_ok=True);engine=Kokoro(*sys.argv[1:3]);text=SOURCE.read_text()
    for hero,row in re.findall(r'"(\w+)": \{(.*?)\},\n',text):
        for event,line in re.findall(r'"(ult|kill|back)":"(.*?)"',row):
            temp=OUT/'raw.wav';final=OUT/f'{hero}_{event}.wav';effects=''
            if hero=='Lockjaw':
                data,rate=growl({'ult':1.6,'kill':.35,'back':.9}[event],len(event),{'ult':74,'kill':88,'back':62}[event]),24000;pitch=1.
            else:
                voice,speed,pitch,effects=CAST[hero]
                data,rate=engine.create(line,voice=voice,speed=speed,lang='en-gb' if voice[0]=='b' else 'en-us')
            sf.write(temp,data/np.max(np.abs(data))*.8,rate)
            chain=[f'asetrate={round(rate*pitch)}',f'aresample={rate}',f'atempo={min(1/pitch,1.25):.3f}','highpass=70']+([effects] if effects else [])
            chain+=['silenceremove=start_periods=1:start_threshold=-45dB','loudnorm=I=-17:TP=-1.5:LRA=7',f'aresample={rate}']
            subprocess.run(['ffmpeg','-v','error','-y','-i',temp,'-af',','.join(chain),'-ac','1','-c:a','pcm_s16le','-fflags','+bitexact','-map_metadata','-1',final],check=True)
    temp.unlink()


if __name__=='__main__':main()
