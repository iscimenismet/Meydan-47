import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import os
K=os.environ.get('K', os.path.dirname(os.path.abspath(__file__))); W,H=1080,1920
F=K+'/oyun/font/BarlowCondensed.ttf'
def font(boy): return ImageFont.truetype(F, boy)
def maske(yazi, f, y, aralik=0):
    m=Image.new('L',(W,H),0); d=ImageDraw.Draw(m)
    gen=sum(f.getlength(c)+aralik for c in yazi)-aralik; x=(W-gen)/2
    for c in yazi: d.text((x,y),c,font=f,fill=255,anchor='ls'); x+=f.getlength(c)+aralik
    return m
boy=100
while font(boy+2).getlength('MEYDAN 47')+8*8<940: boy+=2
logo=maske('MEYDAN 47',font(boy),960,8)
kutu=logo.getbbox(); a=np.asarray(logo,float)/255
yy,xx=np.mgrid[0:H,0:W].astype(float)
v=np.clip((yy-kutu[1])/(kutu[3]-kutu[1]),0,1)
# metal: üstte açık çelik, ortada keskin ufuk çizgisi, altta sıcak yansıma
duraklar=[0,.32,.50,.52,.78,1]; renkler=np.array([[236,238,240],[168,174,180],[104,108,114],[206,196,176],[150,132,104],[214,196,160]],float)
metal=np.stack([np.interp(v,duraklar,renkler[:,i]) for i in range(3)],-1)
rng=np.random.default_rng(3)
fircali=np.asarray(Image.fromarray((rng.random((H,W//24))*255).astype(np.uint8)).resize((W,H),Image.BILINEAR),float)/255
metal*= (0.9+0.2*fircali)[...,None]
# kenar pahı
e=np.asarray(logo.filter(ImageFilter.GaussianBlur(3)),float)/255
gy,gx=np.gradient(e); pah=np.clip((gy*1.0+gx*.6)*9,-1,1)
metal=np.clip(metal+pah[...,None]*90,0,255)
golge=np.asarray(logo.filter(ImageFilter.GaussianBlur(22)),float)/255
slog=np.asarray(maske('EMRİ SEN VER.',font(84),1090,10),float)/255
n=260
px=rng.random(n)*W; py=rng.random(n)*H; pr=rng.random(n)**3*3.2+.8; pv=rng.random((n,2))
def parcacik(t):
    im=Image.new('L',(W,H),0); d=ImageDraw.Draw(im)
    for i in range(n):
        x=(px[i]+(pv[i,0]-.3)*40*t+6*np.sin(t*1.3+i))%W; y=(py[i]-(6+pv[i,1]*22)*t)%H
        d.ellipse([x-pr[i],y-pr[i],x+pr[i],y+pr[i]],fill=int(40+120*pv[i,1]*(.6+.4*np.sin(t*3+i))))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(1.2)),float)/255
def yumusak(a_,b_,x): u=min(max((x-a_)/(b_-a_),0),1); return u*u*(3-2*u)
def kare(T):
    t=T-27.51
    c=np.zeros((H,W,3))
    r=np.hypot((xx-540)/620,(yy-940)/380)
    c+=np.exp(-r*r*2)[...,None]*np.array([26,19,12])*(.8+.2*yumusak(0,1.5,t))
    c+=parcacik(t)[...,None]*np.array([205,170,120])*.75
    olc=1.045-.045*yumusak(0,.45,t)+.012*t/2.5   # vuruşla oturur, sonra çok yavaş büyür
    def olcekle(k):
        im=Image.fromarray(np.clip(k,0,255).astype(np.uint8))
        w,h=int(W*olc),int(H*olc); im=im.resize((w,h),Image.BICUBIC)
        yeni=Image.new(im.mode,(W,H),0); yeni.paste(im,((W-w)//2,int(960*(1-olc)-40*(olc-1)))); return np.asarray(yeni,float)
    sx=-250+ (t-.35)/1.1*1600
    parla=np.exp(-(((xx+(yy-900)*.45)-sx)/70)**2)
    m=olcekle(a*255)/255; mt=olcekle(metal)
    c*=1-olcekle(golge*255)[...,None]/255*.7
    mt=np.clip(mt+parla[...,None]*np.array([150,135,105]),0,255)
    c=c*(1-m[...,None])+mt*m[...,None]
    c+=(parla*np.exp(-((yy-900)/170)**2))[...,None]*np.array([24,18,10])
    s=yumusak(28.15,28.45,T)
    if s>0:
        k=slog*s; kay=int((1-s)*14)
        k=np.roll(k,kay,0)
        c=c*(1-k[...,None])+np.array([244,244,242])*k[...,None]
    c+=rng.normal(0,1.6,(H,W,1))
    c*=1-yumusak(29.70,29.98,T)
    return Image.fromarray(np.clip(c,0,255).astype(np.uint8))
for f in range(1651,1800):
    kare(f/60).save(f'{K}/kare/{f:05d}.jpg',quality=96)
print('kart', boy)
