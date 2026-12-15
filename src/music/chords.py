import numpy as np, scipy.io.wavfile as w, sys, pickle
NAMES=['C','C#','D','D#','E','F','F#','G','G#','A','A#','B']
f=sys.argv[1]
F=pickle.load(open(f+'.feat','rb'))
sr,x=w.read(f); x=x.astype(np.float32)/32768
nb,step,t0=F['nb'],F['step'],F['t0']
n=8192; win=np.hanning(n); fq=np.fft.rfftfreq(n,1/sr)
sel=(fq>90)&(fq<1400); pcs=(np.round(69+12*np.log2(fq[sel]/440)).astype(int))%12
tmpl=[]
for r in range(12):
    for q,iv in (('m',(0,3,7)),('',(0,4,7))):
        v=np.zeros(12); 
        for k,i in enumerate(iv): v[(r+i)%12]=(1.0,0.8,0.9)[k]
        tmpl.append((NAMES[r]+q,v/np.linalg.norm(v)))
res=[]
for b in range(nb):
    row=[]
    for h in range(2):
        ch=np.zeros(12)
        for q in range(8):
            t=t0+(b*16+h*8+q+0.5)*step; a=int(t*sr)-n//2
            seg=x[max(0,a):max(0,a)+n]
            if len(seg)<n: seg=np.pad(seg,(0,n-len(seg)))
            S=np.abs(np.fft.rfft(seg*win))[sel]
            np.add.at(ch,pcs,S**2)
        ch=np.sqrt(ch); ch/=np.linalg.norm(ch)+1e-9
        sc=sorted(((float(ch@v),nm) for nm,v in tmpl),reverse=True)
        row.append((sc[0][1],round(sc[0][0],2),ch))
    res.append(row)
pickle.dump(res,open(f+'.chords','wb'))
for b,row in enumerate(res):
    top=lambda ch:' '.join(NAMES[i] for i in np.argsort(ch)[::-1][:4])
    print('%2d  %-4s %.2f [%s]   %-4s %.2f [%s]'%(b,row[0][0],row[0][1],top(row[0][2]),row[1][0],row[1][1],top(row[1][2])))
