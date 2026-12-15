import numpy as np, scipy.io.wavfile as w, scipy.ndimage as nd, sys, pickle
NAMES=['C','C#','D','D#','E','F','F#','G','G#','A','A#','B']
def nm(m): return NAMES[m%12]+str(m//12-1)
f=sys.argv[1]; lo,hi=int(sys.argv[2]),int(sys.argv[3])
F=pickle.load(open(f+'.feat','rb'))
sr,x=w.read(f); x=x.astype(np.float32)/32768
nb,step,t0=F['nb'],F['step'],F['t0']
n=4096; win=np.hanning(n); fq=np.fft.rfftfreq(n,1/sr)
ms=np.arange(lo,hi+1)
# semitone-spaced log spectrum, whitened
edges=440*2**((np.arange(lo-0.5,hi+1.5+48)-69)/12)
out=np.zeros((nb*16,len(ms)))
for i in range(nb*16):
    t=t0+(i+0.5)*step; a=int(t*sr)-n//2
    seg=x[max(0,a):max(0,a)+n]
    if len(seg)<n: seg=np.pad(seg,(0,n-len(seg)))
    S=np.abs(np.fft.rfft(seg*win))**2
    c=np.cumsum(S); idx=np.searchsorted(fq,edges)
    E=np.diff(c[np.clip(idx,0,len(c)-1)])     # energy per semitone from lo up
    E=np.log1p(E/ (np.median(E)+1e-12))
    E=E-nd.uniform_filter1d(E,13)            # whiten
    sal=np.zeros(len(ms))
    for j in range(len(ms)):
        for h,wt in ((0,1.0),(12,0.6),(19,0.4),(24,0.3)):
            if j+h<len(E): sal[j]+=wt*E[j+h]
    out[i]=sal
pickle.dump((out,ms),open(f+'.mel%d'%lo,'wb'))
for b in range(nb):
    s=[]
    for q in range(16):
        row=out[b*16+q]; j=int(np.argmax(row))
        s.append('%-4s'%nm(ms[j]) if row[j]>1.2 else ' .  ')
    print('%2d'%b,''.join(s))
