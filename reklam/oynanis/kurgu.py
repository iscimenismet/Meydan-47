#!/usr/bin/env python3
"""30 sn dikey kurgu: kayit/*.avi parçaları + M47_Komuta. Çıktı: son/*.mp4"""
import subprocess as sp, numpy as np, os
from PIL import Image, ImageDraw, ImageFont
D=os.path.dirname(os.path.abspath(__file__)); W,H,FPS=1080,1920,60
# (sahne, [(kayıt, başlangıç karesi, kare sayısı)...])
PLAN=[   # aksiyon ve menü sahneleri sırayla; kesmeler müzik vurgularında
 ('01 TOMA suyu',   [('A',2800,178)]),
 ('02 Ekip kurma',  [('E',240,135)]),
 ('03 Ekip ayırma', [('F',1070,100),('F',1241,171)]),
 ('04 Sevk kabul',  [('E',525,90)]),
 ('05 Haritada yol',[('E',868,180)]),
 ('06 Rehine',      [('B',2598,60),('B',4930,164)]),
 ('07 Araç sayısı', [('D',175,102)]),
 ('08 Karayel',     [('D',2296,79)]),
 ('09 Destek',      [('F',1436,80),('F',2111,100)]),
 ('10 VIP aralık',  [('C',1135,158)]),
 ('11 Final TOMA',  [('A',2972,204)]),
]
# gerçek dokunuşların kaydı: kayıt -> [(basış karesi, x, y)] (piksel)
DOKUNUS={'A':[(2811,545,1877)],'E':[(268,941,632),(308,941,763),(542,905,1246),(930,945,1521)],
 'D':[(206,542,927),(2306,189,1766)],'F':[(1092,306,1015),(1138,742,1260),(1442,974,196),(1500,306,922)],
 'B':[(2610,808,1766)],'C':[(1152,545,1877)]}

def halka(kare,k,f):
    for (p,x,y) in DOKUNUS.get(k,[]):
        t=(f-(p-8))/60.0
        if not 0<=t<.6: continue
        a=1-min(max((t-.3)/.3,0),1); r=45+36*min(t/.35,1); S=2; R=110
        o=Image.new('RGBA',(R*2*S,R*2*S)); d=ImageDraw.Draw(o); c=R*S
        d.ellipse([c-29*S,c-29*S,c+29*S,c+29*S],fill=(255,255,255,int(110*a)))
        for w,col in ((14,(0,0,0,int(90*a))),(7,(255,255,255,int(242*a)))):
            rr=(r+w/2)*S; d.ellipse([c-rr,c-rr,c+rr,c+rr],outline=col,width=w*S)
        o=o.resize((R*2,R*2),Image.LANCZOS); kare.paste(o,(x-R,y-R),o)
    return kare

def yazi_katmani():
    from PIL import ImageFilter
    o=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(o)
    for y in range(520,1180):                      # yumuşak koyu şerit: yazı okunsun
        a=int(170*min(1,(y-520)/200,(1180-y)/200)); d.line([(0,y),(W,y)],fill=(6,18,34,a))
    f=lambda b: ImageFont.truetype(f'{D}/p/Meydan47_Godot/font/BarlowCondensed.ttf',b)
    for t,b,y,renk in (('MEYDAN 47',210,770,(255,255,255,255)),('YAKINDA',120,945,(255,196,46,255))):
        d.text((W/2,y),t,font=f(b),anchor='mm',fill=renk,stroke_width=7,stroke_fill=(8,24,46,255))
    return o
YAZI=yazi_katmani(); YAZI_BAS=int(28.15*FPS)
def yaz_son(im,t):
    if t<YAZI_BAS: return im
    a=min(1,(t-YAZI_BAS+1)/15)
    k=YAZI.copy(); k.putalpha(k.getchannel('A').point(lambda v:int(v*a)))
    im.paste(k,(0,0),k); return im

def kareler(k,bas,n):
    p=sp.Popen(['ffmpeg','-v','error','-ss',f'{bas/FPS:.4f}','-i',f'{D}/kayit/{k}.avi','-frames:v',str(n),'-f','rawvideo','-pix_fmt','rgb24','-'],stdout=sp.PIPE)
    for i in range(n):
        b=p.stdout.read(W*H*3)
        assert len(b)==W*H*3,(k,bas,i)
        yield i,Image.frombytes('RGB',(W,H),b)
    p.wait()

def ses(k,bas,n):
    r=sp.run(['ffmpeg','-v','error','-ss',f'{bas/FPS:.4f}','-i',f'{D}/kayit/{k}.avi','-t',f'{n/FPS:.4f}','-vn','-f','f32le','-ac','2','-ar','48000','-'],capture_output=True,check=True).stdout
    a=np.frombuffer(r,np.float32).reshape(-1,2).copy(); N=n*800
    a=np.pad(a,((0,max(0,N-len(a))),(0,0)))[:N]
    m=int(.012*48000); g=np.linspace(0,1,m)[:,None]; a[:m]*=g; a[-m:]*=g[::-1]
    return a

os.makedirs(f'{D}/son',exist_ok=True)
enc=sp.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(FPS),'-i','-',
  '-vf','scale=out_color_matrix=bt709:out_range=tv,format=yuv420p','-c:v','libx264','-preset','slow','-crf','18',
  '-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709',f'{D}/son/video.mp4'],stdin=sp.PIPE)
parca=[]; t=0
for ad,l in PLAN:
    t0=t
    for k,bas,n in l:
        for i,im in kareler(k,bas,n): enc.stdin.write(yaz_son(halka(im,k,bas+i),t+i).tobytes())
        parca.append(ses(k,bas,n)); t+=n
    print(f'{ad}: {t0/FPS:.2f}-{t/FPS:.2f}  '+' + '.join(f'{k}.avi {b/FPS:.2f}-{(b+n)/FPS:.2f}' for k,b,n in l),flush=True)
enc.stdin.close(); assert enc.wait()==0
oyun=np.concatenate(parca); oyun.tofile(f'{D}/son/oyun.f32')
S=t/FPS
ham=['-f','f32le','-ar','48000','-ac','2','-i',f'{D}/son/oyun.f32']
def yaz(ad,girdi,suz):
    # iki geçişli ses düzeyi: -14 LUFS, gerçek tepe <= -1.5
    import json,re
    r=sp.run(['ffmpeg','-v','info',*girdi,'-filter_complex',suz+',loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json[o]','-map','[o]','-f','null','-'],capture_output=True,text=True).stderr
    m=json.loads(r[r.rindex('{'):r.rindex('}')+1])
    ln=f"loudnorm=I=-14:TP=-1.5:LRA=11:linear=true:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']}"
    sp.run(['ffmpeg','-y','-v','error',*girdi,'-filter_complex',f'{suz},{ln},aresample=48000,apad[o]','-map','[o]','-t',f'{S:.4f}','-c:a','pcm_s16le',f'{D}/son/{ad}.wav'],check=True)
    sp.run(['ffmpeg','-y','-v','error','-i',f'{D}/son/video.mp4','-i',f'{D}/son/{ad}.wav','-map','0:v','-map','1:a','-c:v','copy','-c:a','aac','-b:a','192k','-ar','48000','-movflags','+faststart','-t',f'{S:.4f}',f'{D}/son/{ad}.mp4'],check=True)
muzik=['-i',f'{D}/muzik/M47_Komuta.mp3']
yaz('Meydan47_Gercek_Oynanis_v2',muzik+['-f','f32le','-ar','48000','-ac','2','-i',f'{D}/son/oyun.f32'],
    f'[0:a]aresample=48000,atrim=0:{S}[m];[1:a]volume=-11dB[g];[m][g]amix=inputs=2:duration=longest:normalize=0')
yaz('Meydan47_Oyun_Sesleri_v2',ham,'[0:a]anull')
print('sure',S)
