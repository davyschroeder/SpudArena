import numpy as np, sys, pickle, json
NAMES=['C','C#','D','D#','E','F','F#','G','G#','A','A#','B']
def nm(m): return NAMES[m%12]+str(m//12-1) if m>1 else ('-- ' if m==1 else ' . ')
f=sys.argv[1]
F=pickle.load(open(f+'.feat','rb')); G=pickle.load(open(f+'.drums','rb'))
sal,ms=pickle.load(open(f+'.mp50','rb')); bsal,bms=pickle.load(open(f+'.bass','rb'))
nb=F['nb']
# ---------------- drums: per-bar detection, thresholds relative to the track
def detect(k,rel):
    g=G[k]; thr=np.percentile(g,rel); return g>thr
K=detect('K',80); C=detect('C',84); H=detect('H',62)
active=np.array([G['K'][b].max()>np.percentile(G['K'],70) for b in range(nb)])
drums=[]
for b in range(nb):
    k=[int(v) for v in K[b]]; c=[int(v) for v in C[b]]; h=[int(v) for v in H[b]]
    drums.append((k,c,h))
# ---------------- bass: per half-beat (8th), pitch from offbeat-weighted salience
bass=[]
for b in range(nb):
    row=[]
    for e in range(8):
        i=b*16+e*2
        v=bsal[i]+bsal[i+1]
        # fold to pitch class + pick octave 1/2
        pcs=np.zeros(12)
        for j,m in enumerate(bms):
            if m<=50: pcs[m%12]=max(pcs[m%12],v[j])
        pc=int(np.argmax(pcs))
        cand=[m for m in bms if m%12==pc and m<=50]
        m=max(cand,key=lambda m:v[list(bms).index(m)])
        row.append((m,float(pcs[pc])))
    bass.append(row)
# smooth: the bass changes harmony at most every 2 eighths; kick-polluted 8ths (on beats) defer to the offbeat
B=[]
for b in range(nb):
    out=[]
    for e in range(8):
        m,s=bass[b][e]
        if e%2==0:
            m2,s2=bass[b][e+1]
            if m2%12!=m%12: m=m2
        out.append(int(m))
    B.append(out)
# ---------------- pitch classes from harmonic salience (55..88)
pcsal=np.zeros((nb*16,12)); hi_oct=np.zeros((nb*16,12),dtype=int)
for i in range(nb*16):
    for j,m in enumerate(ms):
        if 55<=m<=88:
            if sal[i,j]>pcsal[i,m%12]: pcsal[i,m%12]=sal[i,j]; hi_oct[i,m%12]=m
# pad: sustained profile per half bar (median over 8 steps), excluding the bass root
pad=[]
for b in range(nb):
    row=[]
    for h in range(2):
        prof=np.median(pcsal[b*16+h*8:b*16+h*8+8],axis=0)
        root=B[b][h*4]%12
        order=list(np.argsort(prof)[::-1])
        pick=[p for p in order if p!=root][0]
        row.append((int(pick),float(prof[pick]),[int(p) for p in order[:4]]))
    pad.append(row)
# lead: moving salience = step salience minus the half-bar sustained profile
lead=[]
prev=74
for b in range(nb):
    row=[]
    for q in range(16):
        i=b*16+q
        prof=np.median(pcsal[b*16+(q//8)*8:b*16+(q//8)*8+8],axis=0)
        mv=pcsal[i]-0.8*prof
        pc=int(np.argmax(mv)); strength=float(mv[pc]); raw=float(pcsal[i,pc])
        if strength<0.9 or raw<2.2:
            row.append(0); continue
        # octave: keep in 62..84, nearest to the previous note
        cands=[pc+12*o for o in range(4,8) if 62<=pc+12*o<=84]
        m=min(cands,key=lambda c:abs(c-prev))
        row.append(int(m)); prev=m
    lead.append(row)
json.dump({'nb':nb,'bpm':60/F['step']/4,'drums':drums,'bass':B,'pad':[[p[0] for p in r] for r in pad],'lead':lead,
           'active':[bool(a) for a in active]},open(f+'.json','w'))
for b in range(nb):
    k,c,h=drums[b]
    ds=''.join('X' if k[q] and c[q] else 'K' if k[q] else 'S' if c[q] else 'h' if h[q] else '.' for q in range(16))
    print('%2d %s | bass %s | pad %s %s | lead %s'%(b,ds,' '.join('%-3s'%nm(m)[:3] for m in B[b]),NAMES[pad[b][0][0]],NAMES[pad[b][1][0]],' '.join('%-3s'%(nm(m)[:3] if m else '.') for m in lead[b])))
