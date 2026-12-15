import numpy as np, scipy.io.wavfile as w, sys, pickle
NAMES=['C','C#','D','D#','E','F','F#','G','G#','A','A#','B']
def nm(m): return NAMES[m%12]+str(m//12-1)
def salience(f, lo, hi, n, harm, sub=1):
    F=pickle.load(open(f+'.feat','rb'))
    sr,x=w.read(f); x=x.astype(np.float32)/32768
    nb,step,t0=F['nb'],F['step'],F['t0']
    win=np.hanning(n); fq=np.fft.rfftfreq(n,1/sr)
    ms=np.arange(lo,hi+1)
    out=np.zeros((nb*16*sub,len(ms)))
    for i in range(nb*16*sub):
        t=t0+(i/sub+0.5/sub)*step
        a=int(t*sr)-n//2
        seg=x[max(0,a):max(0,a)+n]
        if len(seg)<n: seg=np.pad(seg,(0,n-len(seg)))
        S=np.abs(np.fft.rfft(seg*win))
        S=S/(S.max()+1e-9)
        for j,m in enumerate(ms):
            f0=440*2**((m-69)/12)
            v=0
            for h,wt in harm:
                fh=f0*h
                if fh>sr/2-200: break
                k=fh/(sr/n); k0=int(k)
                v+=wt*max(S[k0],S[k0+1])
            out[i,j]=v
    return out, ms, F
if __name__=='__main__':
    f=sys.argv[1]
    out,ms,F=salience(f,26,62,8192,[(1,1.0),(2,0.8),(3,0.5),(4,0.35),(5,0.2)])
    pickle.dump((out,ms),open(f+'.bass','wb'))
    nb=F['nb']
    for b in range(nb):
        s=[]
        for q in range(16):
            row=out[b*16+q]; j=int(np.argmax(row))
            s.append('%-4s'%nm(ms[j]) if row[j]>0.25 else ' .  ')
        print('%2d'%b,''.join(s))
