import numpy as np, scipy.io.wavfile as w, scipy.signal as sg, sys, pickle
from PIL import Image, ImageDraw
f=sys.argv[1]; F=pickle.load(open(f+'.feat','rb'))
sr,x=w.read(f); x=x.astype(np.float32)/32768
nb,step,t0=F['nb'],F['step'],F['t0']
# per-bar mel-ish spectrogram strip, step-aligned: rows=bars, cols=16 steps*4 sub; freq on y inside each row
n=4096; hop=int(step*sr/4)
bins=np.geomspace(30,8000,48)
W=16*4; H=48
img=np.zeros((nb*(H+2),W*3))
win=np.hanning(n)
for b in range(nb):
    for c in range(W):
        t=t0+(b*16+c/4)*step
        a=int(t*sr)-n//2
        seg=x[max(0,a):a+n]
        if len(seg)<n: seg=np.pad(seg,(0,n-len(seg)))
        S=np.abs(np.fft.rfft(seg*win)); fq=np.fft.rfftfreq(n,1/sr)
        col=np.interp(bins,fq,np.log1p(S*20))
        img[b*(H+2):b*(H+2)+H, c*3:c*3+3]=col[::-1,None]
img=(255*np.clip(img/np.percentile(img,99.5),0,1)).astype(np.uint8)
im=Image.fromarray(img).convert('RGB')
d=ImageDraw.Draw(im)
for b in range(nb): d.text((0,b*(H+2)),str(b),fill=(255,80,80))
for q in range(0,16,4):
    for b in range(nb): d.line([(q*12,b*(H+2)),(q*12,b*(H+2)+H)],fill=(60,60,200))
im.save(f+'.bars.png')
print(im.size)
