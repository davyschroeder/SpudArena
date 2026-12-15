"""turn the two transcriptions into tracker rows for spcgen (6 channels x 16 steps per bar)"""
import json
from render import clean_lead
NOTE_DRUM, NOTE_HAT = 59, 71
def build(path, first, loop_bar, last, tpb):
    J=json.load(open(path))
    lead=clean_lead(J['lead'])
    rows=[]
    prev_pad=None
    for b in range(first, last):
        k,c,h=J['drums'][b]
        kick=[NOTE_DRUM if v else 0 for v in k]
        clap=[NOTE_DRUM if v else 0 for v in c]
        if clap[0] and clap[4] and clap[8] and clap[12]: clap[0]=clap[8]=0   # kick click, not a clap
        hat=[(NOTE_HAT+(2 if q%4 else 0)) if v else 0 for q,v in enumerate(h)]
        # bass: rolling eighths, each 8th re-struck (short pluck envelope gives the pump)
        bass=[0]*16
        for e,m in enumerate(J['bass'][b]): bass[e*2]=m
        # pad: hold, re-strike only on a change
        pad=[0]*16
        for hh,pc in enumerate(J['pad'][b]):
            m=57+((pc-57)%12)
            if m!=prev_pad: pad[hh*8]=m; prev_pad=m
        if b==first: pad[0]=pad[0] or prev_pad
        ld=[m if m!=1 else 1 for m in lead[b]]
        rows.append([kick if any(kick) else None, clap if any(clap) else None, hat if any(hat) else None,
                     bass, ld if any(ld) else None, pad if any(pad) else None])
    return {'tpb':tpb,'loop':loop_bar-first,'rows':rows}
out={'A':build('loopA.wav.t2.json',4,8,56,26),'B':build('loopB.wav.t2.json',3,11,34,27),
     'C':build('ehA.wav.t2.json',4,8,32,28),'D':build('ehB.wav.t2.json',3,6,19,26),
     'E':build('npw.wav.t2.json',8,16,104,21)}
json.dump(out,open('../suno_songs.json','w'))
for k,v in out.items(): print(k,'rows',len(v['rows']),'loop',v['loop'],'tpb',v['tpb'])
