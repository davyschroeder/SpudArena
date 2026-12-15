import numpy as np, scipy.io.wavfile as w, scipy.signal as sg, sys
f=sys.argv[1]; lo,hi=float(sys.argv[2]),float(sys.argv[3])
sr,x=w.read(f); x=x.astype(np.float32)/32768
hop=128; n=2048
fr,t,Z=sg.stft(x,sr,nperseg=n,noverlap=n-hop,boundary=None,padded=False); M=np.abs(Z); fps=sr/hop
L=np.log1p(50*M); env=np.maximum(0,np.diff(L,axis=1,prepend=L[:,:1])).sum(0)
W=20
for s0 in np.arange(0,len(x)/sr-W+0.1,10):
    a=int(s0*fps); b=int((s0+W)*fps); e=env[a:b]-env[a:b].mean()
    best=None
    for bpm in np.arange(lo,hi,0.05):
        step=60/bpm/4
        for ph in np.linspace(0,step,16,endpoint=False):
            tt=np.arange(ph,W-0.05,step)
            v=np.interp(tt*fps,np.arange(len(e)),e).mean()
            if best is None or v>best[0]: best=(v,bpm,ph)
    print('%5.0fs bpm %.2f score %.2f'%(s0,best[1],best[0]))
