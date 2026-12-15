import numpy as np, sys, pickle, json
NAMES=['C','C#','D','D#','E','F','F#','G','G#','A','A#','B']
def nm(m): return (NAMES[m%12]+str(m//12-1)) if m>1 else ('--' if m==1 else '.')
f=sys.argv[1]; SECS=json.loads(sys.argv[2]); NODRUM=set(json.loads(sys.argv[3]))
PERIOD=int(sys.argv[4]) if len(sys.argv)>4 else 2
SCALE_ARG=set(json.loads(sys.argv[5])) if len(sys.argv)>5 else None
F=pickle.load(open(f+'.feat','rb')); G=pickle.load(open(f+'.drums','rb'))
sal,ms=pickle.load(open(f+'.mp50','rb')); bsal,bms=pickle.load(open(f+'.bass','rb'))
nb=F['nb']
SCALE=SCALE_ARG or {2,4,5,6,7,9,10,0,1}
sec_of=[None]*nb
for si,(a,b) in enumerate(SECS):
    for q in range(a,b): sec_of[q]=si
def smooth_bars(X, own=0.5):
    """X: (nb*16, k) -> per-bar blend with the mean of same-parity bars in the section"""
    Y=X.reshape(nb,16,-1).copy(); Z=Y.copy()
    for b in range(nb):
        a,e=SECS[sec_of[b]]
        peers=[q for q in range(a,e) if (q-a)%PERIOD==(b-a)%PERIOD]
        if len(peers)>=2: Z[b]=own*Y[b]+(1-own)*Y[peers].mean(0)
    return Z.reshape(nb*16,-1)
# ---------------- drums: section-average pattern, last bar of a section may fill
drums=[]
for b in range(nb):
    a,e=SECS[sec_of[b]]
    out=[]
    import os
    for k,thr in (('K',0.62),('C',float(os.environ.get('CLAPTHR','0.70'))),('H',0.55)):
        g=G[k]; scale=np.percentile(g,95)+1e-9
        if b in NODRUM: out.append([0]*16); continue
        avg=g[a:e].mean(0)/scale
        own=g[b]/scale
        v=avg if (b<e-1 or e-a<3) else 0.5*avg+0.5*own
        pat=[int(x>thr*(avg.max())) for x in v] if avg.max()>0.45 else [0]*16
        out.append(pat)
    drums.append(out)
# ---------------- pitch classes
pcsal=np.zeros((nb*16,12)); best_m=np.zeros((nb*16,12),dtype=int)
for j,m in enumerate(ms):
    if 55<=m<=88:
        upd=sal[:,j]>pcsal[:,m%12]; pcsal[upd,m%12]=sal[upd,j]; best_m[upd,m%12]=m
P=smooth_bars(pcsal,0.45)
# bass per 8th
bp=np.zeros((nb*16,12)); bo=np.zeros((nb*16,12))
for j,m in enumerate(bms):
    if m<=50:
        upd=bsal[:,j]>bp[:,m%12]; bp[upd,m%12]=bsal[upd,j]; bo[upd,m%12]=m
BP=smooth_bars(bp,0.6)
bass=[]
for b in range(nb):
    row=[]
    for e in range(8):
        i=b*16+e*2
        v=BP[i+1] if True else BP[i]          # offbeat 16th is free of the kick
        v=v+0.5*BP[i]
        pc=int(np.argmax(v)); m=int(bo[i+1,pc] or bo[i,pc] or 38)
        while m<33: m+=12
        while m>50: m-=12
        row.append(m)
    # one harmony per beat
    for e in range(0,8,2):
        if row[e]%12!=row[e+1]%12: row[e]=row[e+1]
    bass.append(row)
# pad: strongest sustained non-root chord tone per half bar
pad=[]
for b in range(nb):
    row=[]
    for h in range(2):
        prof=np.median(P[b*16+h*8:b*16+h*8+8],axis=0)
        root=bass[b][h*4]%12
        order=[int(p) for p in np.argsort(prof)[::-1] if p in SCALE and p!=root]
        row.append(order[0])
    pad.append(row)
# lead
lead=[]; prev=69
for b in range(nb):
    row=[]
    for q in range(16):
        i=b*16+q
        h=(q//8)*8
        prof=np.median(P[b*16+h:b*16+h+8],axis=0)
        mv=P[i]-0.75*prof
        order=[int(p) for p in np.argsort(mv)[::-1]]
        pc=order[0]
        if pc not in SCALE:
            pc=next(p for p in order if p in SCALE)
        if mv[pc]<0.75 or P[i,pc]<2.0: row.append(0); continue
        cands=[pc+12*o for o in range(4,8) if 62<=pc+12*o<=86]
        m=min(cands,key=lambda c:abs(c-prev)+(0 if c==best_m[i,pc] else 1.5))
        row.append(m); prev=m
    # merge repeats into held notes, drop isolated 1-step blips between rests
    out=[0]*16; last=None
    for q in range(16):
        m=row[q]
        if m and m!=last: out[q]=m
        elif not m and last: out[q]=1
        last=m if m else None
    for q in range(1,15):
        if out[q]>1 and row[q-1]==0 and row[q+1]==0: out[q]=0
    lead.append(out)
json.dump({'nb':nb,'step':F['step'],'secs':SECS,'drums':drums,'bass':bass,'pad':pad,'lead':lead},open(f+'.t2.json','w'))
for b in range(nb):
    k,c,h=drums[b]
    ds=''.join('X' if k[q] and c[q] else 'K' if k[q] else 'S' if c[q] else 'h' if h[q] else '.' for q in range(16))
    print('%2d %s | %s | %s %s | %s'%(b,ds,' '.join('%-3s'%nm(m) for m in bass[b]),NAMES[pad[b][0]],NAMES[pad[b][1]],' '.join('%-3s'%nm(m) for m in lead[b])))
