import sys,re,subprocess
import os; H=os.path.dirname(os.path.abspath(__file__))+"/.."
rom,lst,pfx,mode=sys.argv[1],sys.argv[2],sys.argv[3],sys.argv[4]
A={}; seg=None
for ln in open(lst):
    if '.segment "ZEROPAGE"' in ln: seg='zp'
    if '.segment "BSS"' in ln: seg='bss'
    if '.segment "CODE"' in ln: seg=None
    m=re.match(r'^([0-9A-F]{6})r\s+\d\s+(?:xx\s*)+\s*(\w+):',ln)
    if m and seg: A[m.group(2)]=int(m.group(1),16)+(0x1000 if seg=='bss' else 0)
P2=lambda v: A['p2state']+A[v]-A['char_attr']
L=["addr state %x"%A['state']]+["addr %s %x"%(v,A[v]) for v in "pcx pcy pdead e_type e_cx e_cy e_spawn p_type p_x p_y eb_life eb_x eb_y menu_cur off_kind off_id off_price off_sold starch upg w_id".split()]+["addr smart 1"]
coop = mode.startswith('coop')
if coop:
    L+=["addr menu_cur2 %x"%A['menu_cur2'],"addr pcx2 %x"%P2('pcx'),"addr pcy2 %x"%P2('pcy'),"addr pdead2 %x"%P2('pdead'),"addr p2off %x"%(A['p2state']-A['char_attr']),"addr coop 1",
        "300 -","10 D","20 -","10 S","60 -","10 r","30 -","10 r","30 -","10 R","30 -","10 A","40 -","10 A","40 -"]
else:
    L+=["300 -","10 S","40 -","10 A","30 -","10 A","30 -"]
L+=["waitstate 2","poke %x 200"%A['hp'],"poke %x 200"%A['stats'],"poke %x 6"%A['wave']]
if 'dark' in mode:
    L+=["poke %x 5"%A['weather'],"auto 200","shot d0","auto 120","poke %x 200"%A['hp'],"shot d1","auto 120","shot d2","ram %x"%A['dark_on']]
if 'keg' in mode:
    L+=["poke %x 7"%A['weather'],"auto 240"]
    for i in range(8): L+=["poke %x 200"%A['hp'],"auto 50","shot k%d"%i]
    L+=["ram %x"%A['hp']]
if 'split' in mode:
    L+=["auto 200"]
    L+=["poke %x 21"%(A['e_type']+2*i) for i in range(6)]
    for i in range(8): L+=["poke %x 200"%A['hp'],"auto 30","shot s%d"%i]
open(H+"/bot_script_"+pfx+".txt","w").write("\n".join(L)+"\n")
r=subprocess.run([H+"/run",H+"/snes9x_core/snes9x_libretro.so",rom,H+"/bot_script_"+pfx+".txt",H+"/shots/"+pfx],capture_output=True,text=True)
print(r.stdout[-400:])
