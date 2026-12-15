import numpy as np, sys, pickle
f=sys.argv[1]; secs=eval(sys.argv[2])
F=pickle.load(open(f+'.feat','rb')); D=pickle.load(open(f+'.hpss','rb'))
fr,t,MP=D['fr'],D['t'],D['MP']
step,t0,nb=F['step'],F['t0'],F['nb']
def bandenv(lo,hi):
    s=(fr>=lo)&(fr<hi); L=np.log1p(200*MP[s]).mean(0); return np.maximum(0,np.diff(L,prepend=L[0]))
envs={'K':bandenv(35,110),'S':bandenv(150,350),'C':bandenv(1200,4000),'H':bandenv(7000,11000)}
def at(env,i):
    a=np.searchsorted(t,t0+i*step-0.02); b=np.searchsorted(t,t0+i*step+0.04); return env[a:b].max()
G={k:np.array([at(e,i) for i in range(nb*16)]).reshape(nb,16) for k,e in envs.items()}
pickle.dump(G,open(f+'.drums','wb'))
for a,b in secs:
    print('bars %d-%d'%(a,b-1))
    for k in 'KSCH':
        m=G[k][a:b].mean(0); m=m/(m.max()+1e-9)
        print('  ',k,' '.join('%d'%int(9.99*v) for v in m))
