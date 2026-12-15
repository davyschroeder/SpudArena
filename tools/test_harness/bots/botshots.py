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
L=["addr state %x"%A['state']]+["addr %s %x"%(v,A[v]) for v in "pcx pcy pdead e_type e_cx e_cy e_spawn p_type p_x p_y eb_life eb_x eb_y menu_cur menu_cur2 off_kind off_id off_price off_sold starch upg w_id".split()]+["addr smart 1"]
L+=["addr pcx2 %x"%P2('pcx'),"addr pcy2 %x"%P2('pcy'),"addr pdead2 %x"%P2('pdead'),"addr p2off %x"%(A['p2state']-A['char_attr'])]
if mode=="menus":
    L+=["400 -","shot 01_title","10 E","40 -","shot 02_challenges","10 S","40 -","10 S","60 -","shot 03_husks","10 R","20 -","10 R","20 -","10 R","20 -","shot 04_husks_b","10 A","40 -","shot 05_danger","10 A","40 -","shot 06_wave1_intro","auto 700","shot 07_graveyard","waitstate 3","20 -","shot 08_mutation","waitstate 4","40 -","shot 09_bone_market","10 E","20 -","shot 10_stats"]
elif mode=="arenas":
    # poke the wave to visit each arena with a strong build
    L+=["300 -","10 S","40 -","10 A","30 -","10 A","30 -","waitstate 4"]
    for name,w,hp in [("11_swamp",6,120),("12_crypt",12,200),("13_hellmouth",17,300),("14_rot_king",20,400)]:
        L+=["poke %x %d"%(A['wave'],w-1),"poke %x %d"%(A['stats'],hp),"poke %x 4"%(A['stats']+2),"poke %x 3"%(A['stats']+8),"waitstate 2","auto 420","poke %x %d"%(A['hp'],hp),"auto 60","shot "+name,"poke %x %d"%(A['hp'],hp),"auto 400","poke %x %d"%(A['hp'],hp),"shot "+name+"_b","waitstate 4"]
elif mode=="coop":
    L+=["addr coop 1","300 -","10 D","20 -","10 S","60 -","10 r","30 -","10 r","30 -","10 R","30 -","shot 15_coop_husks","10 A","40 -","10 A","40 -","auto 900","shot 16_coop_play","waitstate 4","40 -","shot 17_coop_market","waitstate 2","auto 300","poke %x 0"%P2('hp'),"auto 100","shot 18_coop_down","auto 130","shot 19_coop_raise"]
open(H+"/bot_script_"+pfx+".txt","w").write("\n".join(L)+"\n")
subprocess.run([H+"/run",H+"/snes9x_core/snes9x_libretro.so",rom,H+"/bot_script_"+pfx+".txt",H+"/shots/"+pfx],capture_output=True,text=True)
