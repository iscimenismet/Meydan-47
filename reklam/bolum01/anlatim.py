import numpy as np, subprocess as sp
SR=48000; T='../tts/'
def oku(f, af=None):
    c=['ffmpeg','-v','error','-i',f]+(['-af',af] if af else [])+['-ac','2','-ar',str(SR),'-f','f32le','-']
    return np.frombuffer(sp.run(c,capture_output=True,check=True).stdout,np.float32).reshape(-1,2).copy()
kirp='silenceremove=start_periods=1:start_threshold=-42dB:start_silence=0.03,areverse,silenceremove=start_periods=1:start_threshold=-42dB:start_silence=0.12,areverse'
ses='highpass=f=75,equalizer=f=3200:t=q:w=1.2:g=2,acompressor=threshold=-20dB:ratio=3:attack=8:release=120'
# (dosya, başlangıç, en geç bitiş)
L=[('c/01',.10,3.45),('d/02_7',3.60,7.90),('d/03_2',8.20,12.10),('c/04',12.20,17.85),('d/05_1',18.15,22.15),('a/06',22.35,26.00),('d/07_3',26.05,30.20),('a/08',30.35,33.90),('c/09',34.15,39.75)]
out=np.zeros((40*SR,2),np.float32)
for f,t0,t1 in L:
    x=oku(T+f+'.wav',kirp+','+ses); d=len(x)/SR; hiz=max(1,d/(t1-t0))
    if hiz>1: x=oku(T+f+'.wav',kirp+f',atempo={hiz:.3f},'+ses)
    x*=0.11/max(1e-6,np.sqrt(np.mean(x[np.abs(x).max(1)>.01]**2)))
    i=int(t0*SR); out[i:i+len(x)]+=x[:len(out)-i]
    print(f,'sure',round(len(x)/SR,2),'hiz',round(hiz,3),'bitis',round(t0+len(x)/SR,2))
out.tofile('anlatim.f32')
# müzik: 8. saniyeden itibaren, hazır mikste kullanılan düzeyle, konuşurken kısılır
h=oku('paket/Hazir_Miks.wav'); a=oku('paket/Anlatim.wav'); k=oku('paket/Komuta.wav')
kk=np.zeros_like(out); n=min(len(k),len(out)-8*SR); kk[8*SR:8*SR+n]=k[:n]
A=np.stack([a[:len(out),0],kk[:,0]],1); g=np.linalg.lstsq(A,h[:len(out),0],rcond=None)[0]; print('hazir miks kazanclari',g.round(3))
blok=480; e=np.sqrt(np.convolve(np.mean(out**2,1),np.ones(blok)/blok,'same'))
kap=(e>.012).astype(np.float32); w=int(.25*SR); cs=np.cumsum(np.pad(kap,(w,w))); yumusak=np.clip((cs[2*w:]-cs[:-2*w])[:len(out)]/w,0,1)
muzik=kk*float(g[1])*(1-0.35*yumusak)[:,None]
(out+muzik).astype(np.float32).tofile('miks.f32')
