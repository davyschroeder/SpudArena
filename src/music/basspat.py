import numpy as np, sys, pickle
f=sys.argv[1]; secs=eval(sys.argv[2])
F=pickle.load(open(f+'.feat','rb')); D=pickle.load(open(f+'.hpss','rb'))
fr,t,MH=D['fr'],D['t'],D['MH']
step,t0,nb=F['step'],F['t0'],F['nb']
s=(fr>=30)&(fr<160); L=MH[s].sum(0)
def lvl(i):
    a=np.searchsorted(t,t0+i*step+0.01); b=np.searchsorted(t,t0+(i+1)*step-0.01); return L[a:b].mean()
G=np.array([lvl(i) for i in range(nb*16)]).reshape(nb,16)
on=np.maximum(0,np.diff(np.log1p(G.reshape(-1)*5),prepend=0)).reshape(nb,16)
for a,b in secs:
    m=G[a:b].mean(0); m/=m.max(); o=on[a:b].mean(0); o/=o.max()
    print('bars %d-%d lvl'%(a,b-1),' '.join('%d'%int(9.99*v) for v in m))
    print('           on ',' '.join('%d'%int(9.99*v) for v in o))
