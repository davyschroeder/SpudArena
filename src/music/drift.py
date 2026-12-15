import numpy as np, scipy.io.wavfile as w, scipy.signal as sg, sys
f,bpm,t0=sys.argv[1],float(sys.argv[2]),float(sys.argv[3])
sr,x=w.read(f); x=x.astype(np.float32)/32768
hop=64; n=1024
fr,t,Z=sg.stft(x,sr,nperseg=n,noverlap=n-hop,boundary=None,padded=False); M=np.abs(Z); fps=sr/hop
L=np.log1p(50*M); env=np.maximum(0,np.diff(L,axis=1,prepend=L[:,:1])).sum(0)
step=60/bpm/4
out=[]
for b in range(int((len(x)/sr-t0)/(16*step))):
    bestd=None
    for d in np.arange(-0.04,0.0401,0.002):
        tt=t0+(b*16+np.arange(16))*step+d
        v=np.interp(tt*fps,np.arange(len(env)),env).sum()
        if bestd is None or v>bestd[0]: bestd=(v,d)
    out.append(round(bestd[1]*1000))
print(f,out)
