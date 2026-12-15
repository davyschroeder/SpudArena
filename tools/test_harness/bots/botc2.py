import sys,re,subprocess
import os; H=os.path.dirname(os.path.abspath(__file__))+"/.."
rom,lst,pfx,n,danger,delay=sys.argv[1],sys.argv[2],sys.argv[3],int(sys.argv[4]),int(sys.argv[5]),sys.argv[6]
shots = len(sys.argv)>7
A={}
seg=None
for ln in open(lst):
    if '.segment "ZEROPAGE"' in ln: seg='zp'
    if '.segment "BSS"' in ln: seg='bss'
    if '.segment "CODE"' in ln: seg=None
    m=re.match(r'^([0-9A-F]{6})r\s+\d\s+(?:xx\s*)+\s*(\w+):',ln)
    if m and seg: A[m.group(2)]=int(m.group(1),16)+(0x1000 if seg=='bss' else 0)
P2=lambda v: A['p2state']+A[v]-A['char_attr']
L=["addr state %x"%A['state']]+["addr %s %x"%(v,A[v]) for v in "pcx pcy pdead e_type e_cx e_cy e_spawn p_type p_x p_y eb_life eb_x eb_y menu_cur menu_cur2 off_kind off_id off_price off_sold starch upg w_id".split()]+["addr smart 1","addr coop 1"]
L+=["addr pcx2 %x"%P2('pcx'),"addr pcy2 %x"%P2('pcy'),"addr pdead2 %x"%P2('pdead'),"addr p2off %x"%(A['p2state']-A['char_attr'])]
L+=[delay+" -","10 D","20 -"]
if shots: L+=["shot title"]
L+=["10 S","40 -","10 r","30 -","10 r","30 -"]
if shots: L+=["shot char"]
L+=["10 A","30 -"]+["10 R","10 -"]*danger
if shots: L+=["shot danger"]
L+=["10 A","30 -"]
watch=["state","hp","wave","level","starch","kills","pdead","dmg_dealt"]
WA=[A[w] for w in watch[:-1]]+[A['dmg_dealt']]
watch2=watch+["hp2","pdead2","dmg2","starch2","level2"]
WA+=[P2('hp'),P2('pdead'),A['dmg_dealt']+2,P2('starch'),P2('level')]
for i in range(n):
    L.append("auto 600")
    L+=["ram %x"%a for a in WA]
    if shots and i in (2,5,9): L.append("shot a%d"%i)
open(H+"/bot_script_"+pfx+".txt","w").write("\n".join(L)+"\n")
out=subprocess.run([H+"/run",H+"/snes9x_core/snes9x_libretro.so",rom,H+"/bot_script_"+pfx+".txt",H+"/shots/"+pfx],capture_output=True,text=True).stdout
vals=[int(m.group(2)+m.group(1),16) for m in re.finditer(r'=(..) (..)',out)]
k=len(watch2)
rows=[dict(zip(watch2,vals[i:i+k])) for i in range(0,len(vals),k)]
for r in rows[::5]: print(r)
print("FINAL",rows[-1])
