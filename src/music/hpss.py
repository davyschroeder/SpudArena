import numpy as np, scipy.io.wavfile as w, scipy.signal as sg, scipy.ndimage as nd, sys, pickle
f=sys.argv[1]
sr,x=w.read(f); x=x.astype(np.float32)/32768
n=4096; hop=256
fr,t,Z=sg.stft(x,sr,nperseg=n,noverlap=n-hop)
M=np.abs(Z)
H=nd.median_filter(M,size=(1,31))   # horizontal (time) median -> harmonic
P=nd.median_filter(M,size=(31,1))   # vertical (freq) median -> percussive
mh=H**2/(H**2+P**2+1e-12)
pickle.dump({'fr':fr,'t':t,'MH':(M*mh).astype(np.float32),'MP':(M*(1-mh)).astype(np.float32)},open(f+'.hpss','wb'))
_,xh=sg.istft(Z*mh,sr,nperseg=n,noverlap=n-hop)
w.write(f.replace('.wav','_harm.wav'),sr,(np.clip(xh,-1,1)*32767).astype(np.int16))
print('ok',M.shape)
