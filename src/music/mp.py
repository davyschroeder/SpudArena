import numpy as np, sys, pickle, scipy.ndimage as nd
NAMES=['C','C#','D','D#','E','F','F#','G','G#','A','A#','B']
def nm(m): return NAMES[m%12]+str(m//12-1)
f=sys.argv[1]; lo,hi=int(sys.argv[2]),int(sys.argv[3]); b0,b1=int(sys.argv[4]),int(sys.argv[5])
F=pickle.load(open(f+'.feat','rb')); D=pickle.load(open(f+'.hpss','rb'))
fr,t,MH=D['fr'],D['t'],D['MH']
step,t0,nb=F['step'],F['t0'],F['nb']
# semitone energy (fine: 3 bins/semitone) using log-freq interpolation
mfine=np.arange(lo-0.5,hi+48,1/3)
ffine=440*2**((mfine-69)/12)
def stepspec(i):
    a=np.searchsorted(t,t0+i*step+0.02); b=np.searchsorted(t,t0+(i+1)*step-0.01)
    S=MH[:,a:max(a+1,b)].mean(1)
    return S
res=[]
for i in range(nb*16):
    S=stepspec(i)
    E=np.interp(ffine,fr,S)
    E=np.log1p(E/(np.median(E)+1e-9))
    E=E-nd.uniform_filter1d(E,61)
    E=np.maximum(E,0)
    # per semitone: max over its 3 fine bins
    nsemi=len(mfine)//3
    Es=E[:nsemi*3].reshape(nsemi,3).max(1)
    ms=np.arange(lo,lo+nsemi)
    sal=np.zeros(hi-lo+1)
    for j in range(hi-lo+1):
        for h,wt in ((0,1.0),(12,0.5),(19,0.33),(24,0.25),(28,0.2)):
            if j+h<nsemi: sal[j]+=wt*Es[j+h]
    res.append(sal)
res=np.array(res)
pickle.dump((res,np.arange(lo,hi+1)),open(f+'.mp%d'%lo,'wb'))
for b in range(b0,b1):
    print('bar',b)
    for q in range(16):
        s=res[b*16+q]; pk=[j for j in range(1,len(s)-1) if s[j]>=s[j-1] and s[j]>=s[j+1] and s[j]>0.8]
        pk=sorted(pk,key=lambda j:-s[j])[:4]
        print('  %2d '%q+'  '.join('%-4s%.1f'%(nm(lo+j),s[j]) for j in pk))
