import numpy as np, json, sys, scipy.io.wavfile as w, scipy.signal as sg, pickle
def clean_lead(lead):
    out=[]
    flat=[m for r in lead for m in r]
    for i,m in enumerate(flat):
        if m==1:
            nxt=[q for q in flat[i+1:i+3] if q>1]
            if nxt: m=0
        out.append(m)
    return [out[i*16:(i+1)*16] for i in range(len(lead))]
def render(J, sr=22050, shift_lead=0, parts=('drums','bass','lead','pad')):
    nb=J['nb']; step=J['step']; N=int((nb*16+8)*step*sr)
    y=np.zeros(N)
    def f(m): return 440*2**((m-69)/12)
    def put(t0,sig,amp):
        a=int(t0*sr); b=min(N,a+len(sig)); y[a:b]+=amp*sig[:b-a]
    rng=np.random.default_rng(1)
    kick=np.sin(2*np.pi*np.cumsum(np.geomspace(150,45,int(0.25*sr)))/sr)*np.exp(-np.arange(int(0.25*sr))/(0.08*sr))
    snare=rng.standard_normal(int(0.2*sr))*np.exp(-np.arange(int(0.2*sr))/(0.05*sr))
    hat=sg.lfilter([1,-1],[1],rng.standard_normal(int(0.05*sr)))*np.exp(-np.arange(int(0.05*sr))/(0.01*sr))
    def tone(m,dur,kind):
        n=int(dur*sr); t=np.arange(n)/sr; ph=(f(m)*t)%1
        s={'saw':2*ph-1,'sq':np.sign(ph-0.5),'sin':np.sin(2*np.pi*ph)}[kind]
        env=np.minimum(1,np.arange(n)/(0.005*sr))*np.minimum(1,(n-np.arange(n))/(0.01*sr))
        return s*env
    lead=clean_lead(J['lead'])
    for b in range(nb):
        t0=b*16*step
        if 'drums' in parts:
            k,c,h=J['drums'][b]
            for q in range(16):
                if k[q]: put(t0+q*step,kick,0.8)
                if c[q]: put(t0+q*step,snare,0.3)
                if h[q]: put(t0+q*step,hat,0.15)
        if 'bass' in parts:
            for e,m in enumerate(J['bass'][b]): put(t0+e*2*step,tone(m,2*step,'saw'),0.25)
        if 'pad' in parts:
            for h,pc in enumerate(J['pad'][b]):
                m=60+((pc-0)%12)
                put(t0+h*8*step,tone(m,8*step,'sin'),0.15)
        if 'lead' in parts:
            bb=(b+shift_lead)%nb
            row=lead[bb]
            for q,m in enumerate(row):
                if m>1:
                    d=1
                    while q+d<16 and row[q+d]==0: d+=1
                    put(t0+q*step,tone(m,d*step,'sq'),0.12)
    return y/ (np.abs(y).max()+1e-9)
def chroma_bars(x,sr,step,t0,nb):
    out=[]
    n=4096
    for b in range(nb):
        c=np.zeros(12)
        for q in range(0,16,2):
            a=int((t0+(b*16+q)*step)*sr); seg=x[a:a+n]
            if len(seg)<n: seg=np.pad(seg,(0,n-len(seg)))
            S=np.abs(np.fft.rfft(seg*np.hanning(n))); fq=np.fft.rfftfreq(n,1/sr)
            sel=(fq>200)&(fq<2000); pc=np.round(69+12*np.log2(fq[sel]/440)).astype(int)%12
            np.add.at(c,pc,S[sel])
        c-=c.mean(); out.append(c/(np.linalg.norm(c)+1e-9))
    return np.array(out)
if __name__=='__main__':
    f=sys.argv[1]; J=json.load(open(f+'.t2.json')); F=pickle.load(open(f+'.feat','rb'))
    sr,x=w.read(f.replace('.wav','_harm.wav')); x=x.astype(np.float32)/32768
    CO=chroma_bars(x,sr,J['step'],F['t0'],J['nb'])
    for name,sh in (('transcription',0),('lead shifted 1 bar',1),('lead shifted 3 bars',3)):
        y=render(J,sr,sh,parts=('lead','pad'))
        CR=chroma_bars(y,sr,J['step'],0,J['nb'])
        sims=(CO*CR).sum(1)
        print('%-22s mean chroma corr %.3f'%(name,sims.mean()))
    y=render(J,sr)
    w.write(f.replace('.wav','_render.wav'),sr,(y*30000).astype(np.int16))
