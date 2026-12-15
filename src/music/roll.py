import numpy as np, scipy.io.wavfile as w, sys, pickle
from PIL import Image, ImageDraw
NAMES=['C','C#','D','D#','E','F','F#','G','G#','A','A#','B']
f=sys.argv[1]; b0,b1=int(sys.argv[2]),int(sys.argv[3]); lo,hi=int(sys.argv[4]),int(sys.argv[5]); outp=sys.argv[6]
F=pickle.load(open(f+'.feat','rb'))
sr,x=w.read(f); x=x.astype(np.float32)/32768
step,t0=F['step'],F['t0']
n=4096; win=np.hanning(n); fq=np.fft.rfftfreq(n,1/sr)
sub=4; cols=(b1-b0)*16*sub
ppm=4  # pixels per semitone row group: 3 sub-bins per semitone
mgrid=np.arange(lo,hi+1,1/ppm)
fgrid=440*2**((mgrid-69)/12)
img=np.zeros((len(mgrid),cols))
for c in range(cols):
    t=t0+(b0*16+(c+0.5)/sub)*step; a=int(t*sr)-n//2
    seg=x[max(0,a):max(0,a)+n]
    if len(seg)<n: seg=np.pad(seg,(0,n-len(seg)))
    S=np.abs(np.fft.rfft(seg*win))
    img[:,c]=np.log1p(30*np.interp(fgrid,fq,S))
img=img[::-1]
img-=np.percentile(img,30); img=np.clip(img/np.percentile(img,99.7),0,1)
W=4
im=Image.fromarray((img*255).astype(np.uint8)).resize((cols*W,len(mgrid)*3),Image.NEAREST).convert('RGB')
d=ImageDraw.Draw(im)
H=im.height
for m in range(lo,hi+1):
    y=H-int((m-lo)*ppm*3)-ppm
    d.line([(0,H-int((m-lo)*ppm*3)-ppm),(4,H-int((m-lo)*ppm*3)-ppm)],fill=(90,90,90))
    d.text((6,y-6),NAMES[m%12]+str(m//12-1),fill=(255,90,90) if m%12==2 else ((90,220,90) if m%12==9 else (150,150,150)))
for k in range((b1-b0)*4+1):
    xx=k*4*sub*W
    d.line([(xx,0),(xx,H)],fill=(40,40,255) if k%4==0 else (25,25,90))
    if k%4==0: d.text((xx+2,2),str(b0+k//4),fill=(255,255,0))
im.save(outp); print(im.size)
