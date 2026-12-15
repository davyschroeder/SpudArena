# Convert the bestiary concept art into 32x32 SNES sprites with the game's OBJ palettes.
from PIL import Image, ImageFilter
import math
import os
REF=os.path.join(os.path.dirname(os.path.abspath(__file__)), 'bestiary_ref.png')
BOXES={'RHINO':(458,308,558,410),'BUTCHER':(872,733,972,835),'GARGOYLE':(458,733,558,835),
       'MOTHER':(26,520,124,622),'COLOSSUS':(872,520,972,622),'MONK':(458,520,558,622),
       # the regular horrors (same drawings, 16x16)
       'ROT_GRUB':(26,97,124,190),'CARRION_FLY':(458,99,558,200),'BRUTE':(872,99,972,200),'ROT_KING':(26,308,124,410),
       'CHARGER':(458,308,558,410),'BILE_EYE':(872,308,972,410),'BLOOD_FLY':(26,520,124,622),'PLAGUE_BRUTE':(458,520,558,622),
       'SHADOW_GRUB':(872,520,972,622),'PLAGUE_FLY':(26,733,124,835),'BONE_EYE':(458,733,558,835),'BLOOD_BRUTE':(872,733,972,835),
       'HELL_CHARGER':(30,950,174,1080),'TOMB':(648,950,768,1080)}
def load_pals(gen_cgram):
    def c555(w): return ((w&31)<<3, ((w>>5)&31)<<3, ((w>>10)&31)<<3)
    return [[c555(gen_cgram[128+p*16+i]) for i in range(16)] for p in range(8)]
def convert(name, palettes, allowed=(1,2,3,6), size=32, pad=1, thresh=40, xform=None):
    im=Image.open(REF).convert('RGB').crop(BOXES[name])
    # alpha: distance from the dark card background
    bg=(15,7,12)
    px=im.load(); a=Image.new('L',im.size)
    ap=a.load()
    for y in range(im.height):
        for x in range(im.width):
            r,g,b=px[x,y]; d=math.sqrt((r-bg[0])**2+(g-bg[1])**2+(b-bg[2])**2)
            ap[x,y]=255 if d>thresh else 0
    # tighten the mask a little and find the bounding box
    a=a.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))
    bbox=a.getbbox(); im=im.crop(bbox); a=a.crop(bbox)
    im.putalpha(a)
    if xform=='flap':
        # wings (top ~45%) fold down to 55% of their height, body stays
        W_,H_=im.size; cut=int(H_*0.45)
        wings=im.crop((0,0,W_,cut)); body=im.crop((0,cut,W_,H_))
        nwh=max(1,int(cut*0.55)); wings=wings.resize((W_,nwh),Image.LANCZOS)
        im2=Image.new('RGBA',(W_,H_),(0,0,0,0)); im2.paste(wings,(0,cut-nwh),wings); im2.paste(body,(0,cut),body); im=im2
    elif xform=='inch':
        # inchworm: squeeze along the body, bulge upward
        W_,H_=im.size; nw_=max(1,int(W_*0.84)); nh_=int(H_*1.12)
        im2=im.resize((nw_,nh_),Image.LANCZOS); can=Image.new('RGBA',(W_,max(H_,nh_)),(0,0,0,0)); can.paste(im2,((W_-nw_)//2,max(H_,nh_)-nh_),im2); im=can
    elif xform=='gallop':
        # legs (bottom ~35%) swing: mirror them and lean the body a little
        W_,H_=im.size; cut=int(H_*0.65)
        body=im.crop((0,0,W_,cut)); legs=im.crop((0,cut,W_,H_)).transpose(Image.FLIP_LEFT_RIGHT)
        im2=Image.new('RGBA',(W_,H_),(0,0,0,0)); im2.paste(body,(0,0),body); im2.paste(legs,(0,cut),legs); im=im2
    elif xform=='stomp':
        # walkers: lift one leg (shift the bottom third up a notch) and dip the body
        W_,H_=im.size; cut=int(H_*0.66); half=W_//2
        im2=Image.new('RGBA',(W_,H_),(0,0,0,0))
        body=im.crop((0,0,W_,cut)); im2.paste(body,(0,int(H_*0.04)),body)
        legl=im.crop((0,cut,half,H_)); legr=im.crop((half,cut,W_,H_))
        im2.paste(legl,(0,cut-int(H_*0.06)),legl); im2.paste(legr,(half,cut),legr); im=im2
    w,h=im.size; s=(size-2*pad)/max(w,h)
    nw,nh=max(1,round(w*s)),max(1,round(h*s))
    small=im.resize((nw,nh),Image.LANCZOS)
    canvas=Image.new('RGBA',(size,size),(0,0,0,0)); canvas.paste(small,((size-nw)//2,(size-nh)//2),small)
    best=None
    for p in allowed:
        pal=palettes[p]
        grid=[[0]*size for _ in range(size)]; err=0
        for y in range(size):
            for x in range(size):
                r,g,b,al=canvas.getpixel((x,y))
                if al<(110 if size>16 else 96): continue
                bi,bd=1,1e18
                for i in range(1,16):
                    pr,pg,pb=pal[i]
                    if (pr,pg,pb)==(0,0,0) and i>1: continue
                    d=(r-pr)**2*0.3+(g-pg)**2*0.59+(b-pb)**2*0.11
                    if d<bd: bd,bi=d,i
                grid[y][x]=bi; err+=bd
        if best is None or err<best[0]: best=(err,p,grid)
    err,p,grid=best
    # outline: transparent pixels touching the body become the palette's outline colour (index 1)
    out=[row[:] for row in grid]
    for y in range(size):
        for x in range(size):
            if grid[y][x]==0:
                for dy,dx in ((0,1),(0,-1),(1,0),(-1,0)):
                    yy,xx=y+dy,x+dx
                    if 0<=yy<size and 0<=xx<size and grid[yy][xx] not in (0,1):
                        out[y][x]=1; break
    return p,out
