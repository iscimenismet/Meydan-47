#!/usr/bin/env python3
"""Meydan 47 · Biz Bir Oyun Yaptık (1. bölüm, 40 sn) kurgusu.
Girdi: kayit/*.avi (gerçek oyun kayıtları), paket/Hazir_Miks.wav, sayim/sayilar.json"""
import json, subprocess as sp, numpy as np
from PIL import Image, ImageDraw, ImageFont
W, H, FPS, N, SR = 1080, 1920, 60, 2400, 48000
S = json.load(open('sayim/sayilar.json'))
FONT = 'p/Meydan47_Godot/font/BarlowCondensed.ttf'
# (sahne, [(kayıt, kaynak kare, kare sayısı, altyazı yüksekliği)], komut -> sonuç)
PLAN = [
 ('01 Açılış',        [('G',2234,132,1420), ('K',150,72,700)], 'TOMA 2 seçili, yere dokunuş -> araç yer değiştirir, su sıkılır; karakol ekranı'),
 ('02 Seçim',         [('F',1052,78,1420), ('F',1180,198,1420)], 'TOMA 1 seçilir; sonra Tek tek > 3. ekip > yere dokunuş -> ekip yürür'),
 ('03 Genel bakış',   [('E',540,120,1600), ('K',320,120,700)], 'Şehir haritasında sevk edilen araçlar; Karakol > Filo'),
 ('04 Araçlar',       [('K',505,102,700)], 'Filo listesi kaydırılır'),
 ('05 Ekipler',       [('F',1690,117,1520)], 'Telsiz destek listesi -> "Bekçi aracı" seçilir'),
 ('06 Görevler',      [('K',850,141,700)], 'Kampanya görev listesi kaydırılır'),
 ('07 İhbar',         [('E',205,120,1600), ('E',486,120,1600)], 'İhbar kartı > "Araç seç"; "Gönder" -> araçlar haritada yola çıkar'),
 ('08 Meydan',        [('H',1495,110,1420), ('H',1915,130,1420)], 'TOMA 1 seçilir; yere dokunuş -> TOMA yer değiştirir'),
 ('09 Konvoy',        [('C',862,114,1600), ('C',1262,126,1420)], 'Konvoy düzeni > makam aracında "Öne"; yeni sırayla yol'),
 ('10 Söz sizde',     [('E',300,145,1600), ('K',975,95,1600)], 'Sevk penceresinde araç sayısı; görev seçimi'),
 ('11 Yorum çağrısı', [('D',2300,360,1420)], '"Araçlarla ilerle" -> konvoy ve tim ilerler'),
]
ALT = [(0.10,1.40,'Biz bir oyun yaptık.'), (1.60,3.05,'Adı Meydan 47.'), (3.20,5.00,'Ve bu kez oyuna ne ekleyeceğimize'), (5.06,7.50,'sizinle karar vereceğiz.'),
 (8.05,11.60,'Önce, şu ana kadar neler yaptık, bir bakalım.'), (12.20,13.75,'İşte araçlarımız,'), (13.84,15.40,'görev başındaki ekiplerimiz'), (15.45,17.70,'ve oynayabileceğiniz görevler.'),
 (18.10,19.60,'Bir ihbar geldiğinde,'), (19.65,21.95,'hangi ekibi göndereceğinizi siz seçiyorsunuz.'), (22.20,25.80,'Mesela meydanda TOMA’nın kontrolünü alabiliyorsunuz.'),
 (25.90,29.85,'Konvoyda hangi aracın önde gideceğini bile siz belirliyorsunuz.'), (30.10,31.60,'Şimdi söz sizde.'), (31.90,33.80,'Sizce oyuna ne ekleyelim?'),
 (34.10,36.90,'En çok beğeni alan uygulanabilir öneriyi'), (37.00,39.70,'oyuna ekleyip bir sonraki videoda göstereceğiz.')]

f = lambda b: ImageFont.truetype(FONT, b)
def satirla(d, t, font, en):
    s = ['']
    for w in t.split():
        x = (s[-1]+' '+w).strip()
        if d.textlength(x, font=font) > en and s[-1]: s.append(w)
        else: s[-1] = x
    return s
def yaz(im, metin, y, boy, renk=(255,255,255), en=840):
    d = ImageDraw.Draw(im); font = f(boy); l = satirla(d, metin, font, en)
    for i, x in enumerate(l):
        d.text((W/2, y + (i-(len(l)-1)/2)*boy*1.08), x, font=font, anchor='mm', fill=renk, stroke_width=max(5, boy//11), stroke_fill=(8,24,46))
SARI = (255,196,46)
def yazilar(im, t, alt_y):
    a, e, g = S['arac_turu'], S['ekip_turu'], S['gorev']
    for t0, t1, n, ad in [(12.45,13.84,a,'araç türü'), (13.84,15.94,e,'ekip türü'), (15.94,16.95,g,'görev')]:
        if t0 <= t < t1: yaz(im, str(n), 360, 250, SARI); yaz(im, ad, 510, 88)
    if 16.95 <= t < 18.0: yaz(im, f'{a} araç türü · {e} ekip türü · {g} görev', 420, 70, SARI, 1040)
    if 31.9 <= t < 34.0: yaz(im, 'Oyuna ne ekleyelim?', 1640, 110, SARI, 900)
    elif 34.0 <= t < 37.0: yaz(im, 'Önerini yoruma yaz.', 1300, 100, SARI)
    elif 37.0 <= t: yaz(im, 'En çok beğenilen uygulanabilir öneriyi ekleyeceğiz.', 1300, 92, SARI)
    else:
        for t0, t1, m in ALT:
            if t0 <= t < t1: yaz(im, m, alt_y, 66)

def kareler(k, bas, n):
    p = sp.Popen(['ffmpeg','-v','error','-ss',f'{bas/FPS:.6f}','-i',f'kayit/{k}.avi','-frames:v',str(n),'-f','rawvideo','-pix_fmt','rgb24','-'], stdout=sp.PIPE)
    for _ in range(n):
        b = p.stdout.read(W*H*3); assert len(b) == W*H*3, (k, bas)
        yield Image.frombytes('RGB', (W,H), b)
    p.wait()
def ses(yol):
    return np.frombuffer(sp.run(['ffmpeg','-v','error','-i',yol,'-vn','-f','f32le','-ac','2','-ar',str(SR),'-'], capture_output=True, check=True).stdout, np.float32).reshape(-1,2)

assert sum(p[2] for _,ps,_ in PLAN for p in ps) == N
def video_ac(ad):
    return sp.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-c:v','libx264','-preset','medium','-crf','18','-pix_fmt','yuv420p',f'son/{ad}.v.mp4'], stdin=sp.PIPE)
v1, v2 = video_ac('a'), video_ac('b')
seslr, oyun, t, liste = {}, [], 0, []
for ad, ps, komut in PLAN:
    t0 = t
    for k, bas, n, alt_y in ps:
        if k not in seslr: seslr[k] = ses(f'kayit/{k}.avi')
        x = seslr[k][bas*800:(bas+n)*800].copy(); x = np.pad(x, ((0, n*800-len(x)),(0,0)))
        r = np.linspace(0,1,480)[:,None]; x[:480] *= r; x[-480:] *= r[::-1]; oyun.append(x)
        for i, im in enumerate(kareler(k, bas, n)):
            v2.stdin.write(im.tobytes()); yazilar(im, (t+i)/FPS, alt_y); v1.stdin.write(im.tobytes())
        t += n
    liste.append((ad, t0/FPS, t/FPS, ' + '.join(f'{k}.avi {b/FPS:.2f}-{(b+n)/FPS:.2f}' for k,b,n,_ in ps), komut))
for v in (v1, v2): v.stdin.close(); v.wait()

oyun = np.concatenate(oyun); m = ses('paket/Hazir_Miks.wav'); m = np.pad(m[:N*800], ((0, max(0, N*800-len(m))),(0,0)))
rms = lambda x: float(np.sqrt(np.mean(x[np.abs(x).max(1) > .003]**2)))
g = rms(m) / rms(oyun) * 10**(-16/20)          # oyun sesi anlatım/müziğin 16 dB altında
print('oyun sesi kazanci', round(g,2), 'ham rms', rms(oyun), rms(m))
for ad, x, cikti in [('a', m + oyun*g, 'Meydan47_Bolum01'), ('b', oyun, 'Meydan47_Bolum01_Temiz')]:
    x.astype(np.float32).tofile('son/s.f32')
    giris = ['-f','f32le','-ac','2','-ar',str(SR),'-i','son/s.f32']
    o = sp.run(['ffmpeg',*giris,'-af','loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json','-f','null','-'], capture_output=True, text=True).stderr
    j = json.loads(o[o.rindex('{'):])
    af = f"loudnorm=I=-14:TP=-1.5:LRA=11:measured_I={j['input_i']}:measured_TP={j['input_tp']}:measured_LRA={j['input_lra']}:measured_thresh={j['input_thresh']}:offset={j['target_offset']}:linear=true,aresample={SR},apad"
    sp.run(['ffmpeg','-v','error','-y','-i',f'son/{ad}.v.mp4',*giris,'-map','0:v','-map','1:a','-c:v','copy','-af',af,'-c:a','aac','-b:a','192k','-t','40','-movflags','+faststart',f'son/{cikti}.mp4'], check=True)
# temiz sürümde ses tepesi -1 dBTP'yi aşmasın
sp.run('ffmpeg -v error -y -i son/Meydan47_Bolum01_Temiz.mp4 -c:v copy -af "volume=1.0dB,alimiter=limit=0.76:level=false:attack=2:release=60,aresample=48000,apad" -c:a aac -b:a 192k -ar 48000 -t 40 -movflags +faststart son/t.mp4 && mv son/t.mp4 son/Meydan47_Bolum01_Temiz.mp4', shell=True, check=True)
def z(s): return '%02d:%02d:%02d,%03d' % (s//3600, s//60%60, s%60, round(s%1*1000))
open('son/Altyazi.srt','w').write(''.join(f'{i}\n{z(a)} --> {z(b)}\n{m}\n\n' for i,(a,b,m) in enumerate(ALT,1)))
open('son/Kayit_Listesi.txt','w').write('Sürüm %s, commit 32d4db1. Kayıtlar 1080x1920 60 fps, gerçek dokunuş olaylarıyla, ayrı test profilinde.\n\n' % S['surum'] +
    ''.join(f'{ad} | video {a:.2f}-{b:.2f} | kaynak {k}\n    komut -> sonuç: {c}\n' for ad,a,b,k,c in liste))
