import numpy as np, scipy.io.wavfile as w, scipy.signal as sg, sys
f,out,ref=sys.argv[1],sys.argv[2],float(sys.argv[3])
sr,x=w.read(f); x=x.astype(np.float32)/32768
hop=128; n=2048
fr,t,Z=sg.stft(x,sr,nperseg=n,noverlap=n-hop,boundary=None,padded=False); M=np.abs(Z); fps=sr/hop
L=np.log1p(50*M); env=np.maximum(0,np.diff(L,axis=1,prepend=L[:,:1])).sum(0)
E=lambda tt: np.interp(np.asarray(tt)*fps,np.arange(len(env)),env)
# linear tempo model bpm(t)=a+b t, beat phase via integration; search a,b,phase
dur=len(x)/sr
best=None
for a in np.arange(129.8,131.2,0.05):
    for b in np.arange(0.010,0.020,0.0005):
        # 16th grid times: solve phase(t)=k; phase(t)=4*(a t + b t^2/2)/60
        tt=np.linspace(0,dur,int(dur*200)); ph=4*(a*tt+b*tt*tt/2)/60
        k=np.arange(0,ph[-1]-1); times=np.interp(k,ph,tt)
        for off in np.linspace(0,60/a/4,12,endpoint=False):
            v=E(times+off).mean()
            if best is None or v>best[0]: best=(v,a,b,off,times)
v,a,b,off,times=best
print('tempo %.2f -> %.2f bpm, offset %.3f'%(a,a+b*dur,off))
grid=times+off                       # 16th-note times in the original
# local refinement per bar (+-25 ms), smoothed
bars=grid[::16]; adj=[]
for i in range(len(bars)-1):
    cand=np.arange(-0.025,0.026,0.002)
    sc=[E(grid[i*16:(i+1)*16]+d).sum() for d in cand]; adj.append(cand[int(np.argmax(sc))])
adj=np.convolve(np.pad(adj,2,mode='edge'),np.ones(5)/5,'valid')
bars=bars[:len(adj)]+adj
step=60/ref/4
# warp: output time T = i*16*step at bar i -> original bars[i]; output starts at bar 0 time
To=np.arange(len(bars))*16*step+bars[0]
Tout=np.arange(int(To[-1]*sr))/sr
src=np.interp(Tout,np.concatenate([[0],To]),np.concatenate([[0],bars]))
y=np.interp(src*sr,np.arange(len(x)),x)
w.write(out,sr,(np.clip(y,-1,1)*32767).astype(np.int16))
print('bars',len(bars),'t0 %.3f'%bars[0],'max stretch %.2f%%'%(100*np.abs(np.diff(bars)/(16*step)-1).max()))
