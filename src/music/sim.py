import numpy as np, sys, pickle
from PIL import Image
f=sys.argv[1]
F=pickle.load(open(f+'.feat','rb')); sal,ms=pickle.load(open(f+'.mp50','rb'))
nb=F['nb']
pcsal=np.zeros((nb*16,12))
for j,m in enumerate(ms):
    if 55<=m<=88: pcsal[:,m%12]=np.maximum(pcsal[:,m%12],sal[:,j])
X=[]
for b in range(nb):
    a=pcsal[b*16:(b+1)*16].copy(); a-=np.median(a,axis=0); a=a.reshape(-1); a/=np.linalg.norm(a)+1e-9; X.append(a)
X=np.array(X); S=X@X.T
pickle.dump((pcsal,S),open(f+'.sim','wb'))
im=Image.fromarray((np.clip(S,0,1)*255).astype(np.uint8)).resize((nb*8,nb*8),Image.NEAREST); im.save(f+'.sim.png')
for b in range(nb):
    o=np.argsort(S[b])[::-1][1:5]
    print('%2d'%b,' '.join('%2d:%.2f'%(j,S[b,j]) for j in o))
