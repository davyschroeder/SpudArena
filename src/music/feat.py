import numpy as np, scipy.io.wavfile as w, scipy.signal as sg, sys, pickle
f,bpm,t0=sys.argv[1],float(sys.argv[2]),float(sys.argv[3])+0.026
sr,x=w.read(f); x=x.astype(np.float32)/32768
hop=64; n=1024
fr,t,Z=sg.stft(x,sr,nperseg=n,noverlap=n-hop,boundary=None,padded=False); M=np.abs(Z); fps=sr/hop
step=60/bpm/4
nb=int((len(x)/sr-t0)/(16*step))
def band(lo,hi):
    s=(fr>=lo)&(fr<hi); L=np.log1p(50*M[s]); return np.maximum(0,np.diff(L,axis=1,prepend=L[:,:1])).mean(0)
def at(env,tt,win=0.035):
    # max of env in [tt-win/2, tt+win]
    out=[]
    for q in tt:
        a=int((q-0.015)*fps); b=int((q+0.035)*fps)
        out.append(env[max(0,a):b].max() if b>a else 0)
    return np.array(out)
tt=t0+np.arange(nb*16)*step
F={'kick':at(band(35,100),tt),'snare':at(band(180,400),tt),'clap':at(band(1500,4500),tt),'hat':at(band(8000,11000),tt),'tt':tt,'step':step,'nb':nb,'t0':t0}
pickle.dump(F,open(f+'.feat','wb'))
for k in ('kick','snare','clap','hat'):
    v=F[k]; thr=np.percentile(v,60)+0.6*(np.percentile(v,97)-np.percentile(v,60))
    F[k+'_thr']=thr
print(f,nb)
for b in range(nb):
    line=''
    for k,ch in (('kick','K'),('clap','S'),('hat','h')):
        v=F[k][b*16:(b+1)*16]; thr=F[k+'_thr']
        line+=' '+''.join(ch if q>thr else ('.' if q>thr*0.6 else ' ') for q in v)
    print('%2d'%b,line)
