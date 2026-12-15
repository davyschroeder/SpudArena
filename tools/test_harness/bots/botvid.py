import sys,re,subprocess,os
import os; H=os.path.dirname(os.path.abspath(__file__))+"/.."
rom,lst,pfx=sys.argv[1],sys.argv[2],sys.argv[3]
A={}; seg=None
for ln in open(lst):
    if '.segment "ZEROPAGE"' in ln: seg='zp'
    if '.segment "BSS"' in ln: seg='bss'
    if '.segment "CODE"' in ln: seg=None
    m=re.match(r'^([0-9A-F]{6})r\s+\d\s+(?:xx\s*)+\s*(\w+):',ln)
    if m and seg: A[m.group(2)]=int(m.group(1),16)+(0x1000 if seg=='bss' else 0)
P2=lambda v: A['p2state']+A[v]-A['char_attr']
L=["addr state %x"%A['state']]+["addr %s %x"%(v,A[v]) for v in "pcx pcy pdead e_type e_cx e_cy e_spawn p_type p_x p_y eb_life eb_x eb_y menu_cur menu_cur2 off_kind off_id off_price off_sold starch upg w_id".split()]+["addr smart 1","addr coop 1"]
L+=["addr pcx2 %x"%P2('pcx'),"addr pcy2 %x"%P2('pcy'),"addr pdead2 %x"%P2('pdead'),"addr p2off %x"%(A['p2state']-A['char_attr'])]
L+=["240 -","8 D","40 -","8 S","90 -","8 r","40 -","8 r","40 -","8 R","60 -","8 A","60 -","8 A","30 -"]
L+=["auto 1500"]                       # wave 1 (20 s) + shop
L+=["waitstate 2","auto 500","poke %x 0"%P2('hp'),"auto 900"]   # wave 2: P2 falls, P1 raises them
L+=["waitstate 4","auto 500","waitstate 2","auto 2000","waitstate 4","auto 500","waitstate 2","auto 1500"]
open(H+"/bot_script_"+pfx+".txt","w").write("\n".join(L)+"\n")
env=dict(os.environ,VIDEO_OUT=H+"/vid.rgb",AUDIO_OUT=H+"/vid.pcm",STOPDEAD="1")
out=subprocess.run([H+"/run",H+"/snes9x_core/snes9x_libretro.so",rom,H+"/bot_script_"+pfx+".txt",H+"/shots/"+pfx],capture_output=True,text=True,env=env).stdout
print(out[-200:])
