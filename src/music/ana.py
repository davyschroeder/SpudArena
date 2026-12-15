import numpy as np, scipy.io.wavfile as w, scipy.signal as sg, sys
NAMES=['C','C#','D','D#','E','F','F#','G','G#','A','A#','B']
for f in sys.argv[1:]:
    sr,x=w.read(f); x=x.astype(np.float32)/32768
    hop=256; n=2048
    fr,t,Z=sg.stft(x,sr,nperseg=n,noverlap=n-hop); M=np.abs(Z)
    # onset strength (spectral flux)
    L=np.log1p(100*M); flux=np.maximum(0,np.diff(L,axis=1)).sum(0)
    flux-=flux.mean()
    ac=np.correlate(flux,flux,'full')[len(flux)-1:]
    fps=sr/hop
    lags=np.arange(len(ac)); bpm=60*fps/np.maximum(lags,1)
    sel=(bpm>70)&(bpm<190)
    best=lags[sel][np.argmax(ac[sel])]
    # chroma
    freqs=fr[1:]; midi=69+12*np.log2(freqs/440); pc=np.round(midi).astype(int)%12
    ch=np.zeros(12)
    E=(M[1:]**2).sum(1)
    for k in range(12): ch[k]=E[(pc==k)&(freqs>60)&(freqs<2000)].sum()
    ch/=ch.max()
    maj=np.array([6.35,2.23,3.48,2.33,4.38,4.09,2.52,5.19,2.39,3.66,2.29,2.88]); mnr=np.array([6.33,2.68,3.52,5.38,2.60,3.53,2.54,4.75,3.98,2.69,3.34,3.17])
    sc=[(np.corrcoef(ch,np.roll(maj,k))[0,1],NAMES[k]+' maj') for k in range(12)]+[(np.corrcoef(ch,np.roll(mnr,k))[0,1],NAMES[k]+' min') for k in range(12)]
    sc.sort(reverse=True)
    rms=np.sqrt(np.convolve(x**2,np.ones(sr)/sr,'same'))[::sr]
    print(f, 'dur %.1f'%(len(x)/sr), 'tempo %.1f bpm (lag %d)'%(60*fps/best,best), 'key', sc[:3])
    print(' chroma', ' '.join('%s:%.2f'%(NAMES[k],ch[k]) for k in range(12)))
    print(' rms/s', ' '.join('%.2f'%v for v in rms))
