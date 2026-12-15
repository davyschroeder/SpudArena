import sys,re,subprocess
import os; H=os.path.dirname(os.path.abspath(__file__))+"/.."
rom,lst,pfx,n,danger,delay=sys.argv[1],sys.argv[2],sys.argv[3],int(sys.argv[4]),int(sys.argv[5]),sys.argv[6]
A={}
seg=None
for ln in open(lst):
    if '.segment "ZEROPAGE"' in ln: seg='zp'
    if '.segment "BSS"' in ln: seg='bss'
    if '.segment "CODE"' in ln: seg=None
    m=re.match(r'^([0-9A-F]{6})r\s+\d\s+(?:xx\s*)+\s*(\w+):',ln)
    if m and seg: A[m.group(2)]=int(m.group(1),16)+(0x1000 if seg=='bss' else 0)
L=["addr state %x"%A['state']]+["addr %s %x"%(v,A[v]) for v in "pcx pcy e_type e_cx e_cy e_spawn p_type p_x p_y eb_life eb_x eb_y menu_cur off_kind off_id off_price off_sold starch upg w_id".split()]+["addr smart 1"]
L+=[delay+" -","10 S","40 -","10 A","30 -"]+["10 R","10 -"]*danger+["10 A","30 -"]
watch=["state","hp","wave","level","starch","kills"]
for i in range(n):
    L.append("auto 600")
    L+=["ram %x"%A[w] for w in watch]
open(H+"/bot_script_"+pfx+".txt","w").write("\n".join(L)+"\n")
out=subprocess.run([H+"/run",H+"/snes9x_core/snes9x_libretro.so",rom,H+"/bot_script_"+pfx+".txt",H+"/shots/"+pfx],capture_output=True,text=True).stdout
vals=[int(m.group(2)+m.group(1),16) for m in re.finditer(r'=(..) (..)',out)]
rows=[dict(zip(watch,vals[i:i+6])) for i in range(0,len(vals),6)]
for r in rows[::10]: print(r)
print("FINAL",rows[-1])
