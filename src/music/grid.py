import numpy as np, scipy.io.wavfile as w, scipy.signal as sg, sys, json
f=sys.argv[1]
sr,x=w.read(f); x=x.astype(np.float32)/32768
hop=128; n=2048
fr,t,Z=sg.stft(x,sr,nperseg=n,noverlap=n-hop,boundary=None,padded=False); M=np.abs(Z)
fps=sr/hop
def band(lo,hi):
    s=(fr>=lo)&(fr<hi); L=np.log1p(50*M[s]); return np.maximum(0,np.diff(L,axis=1,prepend=L[:,:1])).sum(0)
full=band(30,11000); kick=band(35,110); snare=band(1500,5000); hat=band(7000,11000)
def interp(env,tt):
    return np.interp(tt*fps, np.arange(len(env)), env)
# grid search: bpm, phase
best=None
lo_,hi_=(float(sys.argv[2]),float(sys.argv[3])) if len(sys.argv)>3 else (98,112)
for bpm in np.arange(lo_,hi_,0.02):
    step=60/bpm/4
    for ph in np.linspace(0,step,24,endpoint=False):
        tt=np.arange(ph,len(x)/sr-0.1,step)
        v=interp(full,tt).mean()
        if best is None or v>best[0]: best=(v,bpm,ph)
v,bpm,ph=best
step=60/bpm/4
tt=np.arange(ph,len(x)/sr-0.05,step)
k=interp(kick,tt); s=interp(snare,tt)
# downbeat: which of the 16 offsets has most kick, snare on 4/12
sc=[]
for o in range(16):
    idx=(np.arange(len(tt))-o)%16
    kk=sum(k[idx==q].mean() for q in (0,8)); ss=sum(s[idx==q].mean() for q in (4,12))
    sc.append(kk+ss)
o=int(np.argmax(sc))
t0=ph+o*step
while t0-16*step>-step*0.5: t0-=16*step
print(json.dumps({'file':f,'bpm':round(bpm,3),'t0':round(t0,4),'step':step,'bars':int((len(x)/sr-t0)/(16*step))}))
