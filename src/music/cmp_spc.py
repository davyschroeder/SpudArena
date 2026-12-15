import numpy as np, scipy.io.wavfile as w, pickle, json, sys
from render import chroma_bars
import os; SP=os.environ.get("SPC_REC", ".")+"/"
for key,song,first,tpb in (('A',16,4,26),('B',17,3,27)):
    f='loop%s.wav'%key
    F=pickle.load(open(f+'.feat','rb')); J=json.load(open(f+'.t2.json'))
    sr,x=w.read(f.replace('.wav','_harm.wav')); x=x.astype(np.float32)/32768
    nbars=json.load(open('../suno_songs.json'))[key]['rows'].__len__()
    CO=chroma_bars(x,sr,F['step'],F['t0']+first*16*F['step'],nbars)
    sr2,y=w.read(SP+'mus%d.wav'%song); y=y.astype(np.float32).mean(1)/32768
    st=tpb/(8000/43)
    # find song start: first sample above noise
    e=np.convolve(np.abs(y),np.ones(256)/256,'same'); s0=np.argmax(e>0.01)/sr2
    best=None
    for d in np.arange(-0.15,0.15,0.01):
        CR=chroma_bars(y,sr2,st,max(0,s0+d),nbars)
        v=(CO*CR).sum(1).mean()
        if best is None or v>best[0]: best=(v,d,(CO*CR).sum(1))
    # control: original vs SPC shifted by 2 bars
    CR2=chroma_bars(y,sr2,st,s0+best[1]+2*16*st,nbars)
    print(key,'SPC vs original chroma corr %.3f (2-bar misaligned control %.3f)'%(best[0],(CO*CR2).sum(1).mean()))
    print('  per bar',' '.join('%.1f'%v for v in best[2]))
