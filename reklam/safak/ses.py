"""Meydan 47 Şafak: bütün efektler sentezlenir, helikopterler sahnedeki gerçek yerlerine göre duyulur."""
import json, subprocess, sys
import numpy as np, scipy.signal as sg
from scipy.io import wavfile

import os
K = os.environ.get('K', os.path.dirname(os.path.abspath(__file__)))
SR, N = 48000, 48000 * 30
t = np.arange(N) / SR
rng = np.random.default_rng(47)
dok = json.load(open(K + '/ses/dokum.json'))

def gurultu(n=N): return rng.standard_normal(n)
def suz(x, tur, f, derece=2):
    return sg.sosfilt(sg.butter(derece, f, tur, fs=SR, output='sos'), x)
def norm(x, tepe=1.0): return x * tepe / (np.abs(x).max() + 1e-9)
def egri(noktalar):
    a, b = zip(*noktalar); return np.interp(t, a, b)
def koy(hat, x, an, kazanc=1.0, pan=0.0):
    i = int(an * SR); n = min(len(x), N - i)
    if n <= 0: return
    hat[0, i:i+n] += x[:n] * kazanc * np.sqrt((1 - pan) / 2) * 1.414
    hat[1, i:i+n] += x[:n] * kazanc * np.sqrt((1 + pan) / 2) * 1.414
def stereo(x, pan=0.0):
    return np.stack([x * np.sqrt((1 - pan) / 2), x * np.sqrt((1 + pan) / 2)]) * 1.414

# --- helikopter katmanları (düz, sonra mesafeye göre işlenir) ----------------
def pala(hiz, faz):
    """Ana rotor: saniyede ~17 vuruş, her biri boğuk bir şaplak."""
    p = (t * hiz + faz) % 1.0
    zarf = np.exp(-p * 7.0) * np.minimum(p * 40, 1)
    govde = np.sin(2 * np.pi * 58 * p / hiz) * np.exp(-p * 4)
    return suz(gurultu(), 'low', 320) * zarf * 2.6 + govde * .75 + suz(gurultu(), 'bandpass', [500, 1600]) * zarf ** 3 * .35
def kuyruk(f):
    x = sg.sawtooth(2 * np.pi * f * t) * (1 + .25 * np.sin(2 * np.pi * 4.3 * t))
    return suz(x, 'bandpass', [f * .8, f * 9]) * .5
def turbin(f):
    x = np.sin(2*np.pi*f*t + 3*np.sin(2*np.pi*.7*t)) * .25 + np.sin(2*np.pi*f*1.51*t) * .14
    return x + suz(gurultu(), 'bandpass', [900, 3800]) * .45

rotorlar = [pala(17.2, 0), pala(17.9, .43)]
kuyruklar = [kuyruk(79.0), kuyruk(83.5)]
turbinler = [turbin(3150), turbin(3370)]

h = np.array(dok['h'])                      # kare, heli, (x, y, z, görünür, yerden)
ft = np.arange(len(h)) / 60.0
def kare(a): return np.interp(t, ft, a)

rotor_ana = np.zeros((2, N)); rotor_kuyruk = np.zeros((2, N)); motor = np.zeros((2, N)); uzak_hat = np.zeros((2, N))
for i in range(2):
    d = np.sqrt((h[:, i, :3] ** 2).sum(1))
    # kesmelerde ses sıçramasın: 120 ms yumuşatma
    d = np.convolve(np.pad(d, 4, 'edge'), np.ones(9) / 9, 'valid')
    d = kare(d)
    x = kare(h[:, i, 0]); pan = np.clip(x / (d + 6), -1, 1) * .75
    pan = suz(pan, 'low', 6, 1)
    # Doppler: mesafe değişimi kadar gecikme (yalnız geçişlerde, kesmelerde değil)
    gec = np.zeros(N)
    for an in (4.73, 8.30 if i == 0 else 9.31):
        w = np.clip(1 - np.abs(t - an) / .9, 0, 1)
        gec += w * .045 * (np.sqrt(1 + ((t - an) * 5) ** 2) - 2.2) / 3
    oku = np.clip((t - gec) * SR, 0, N - 1)
    yak = np.clip(14.0 / np.maximum(d, 7.0), 0, 1.6)
    uzak = np.clip((d - 25) / 60, 0, 1)
    gor = egri([(0, 0), (1.6 if i == 0 else 2.75, 0), (2.4 if i == 0 else 3.4, 1), (27.45, 1), (27.51, 0)])
    yavas = egri([(0, 1), (25.15, 1), (25.9, .45), (30, .45)])
    r = np.interp(oku, np.arange(N), rotorlar[i]); k = np.interp(oku, np.arange(N), kuyruklar[i]); m = np.interp(oku, np.arange(N), turbinler[i])
    boguk = suz(r, 'low', 190)
    rotor_ana += stereo((r * (1 - uzak)) * yak * gor * yavas, pan)
    uzak_hat += stereo(boguk * uzak * np.clip(70 / d, .25, 1) * gor * yavas, pan * .6)
    rotor_kuyruk += stereo(k * yak ** 1.5 * gor * yavas, pan)
    motor += stereo(m * yak ** 1.3 * gor * yavas, pan)

def olcek(x, deger): return x / (np.percentile(np.abs(x), 99.5) + 1e-9) * deger
hatlar = {}
hatlar['helikopter_uzak'] = olcek(uzak_hat, .15)
hatlar['helikopter_motor'] = olcek(motor, .11)
hatlar['ana_rotor'] = olcek(rotor_ana, .40)
hatlar['kuyruk_rotoru'] = olcek(rotor_kuyruk, .09)

# üstten geçişler
gec = np.zeros((2, N))
for an, guc in ((4.73, 1.0), (8.30, 1.0), (9.31, .85)):
    n = int(1.7 * SR); u = np.linspace(-1, .7, n)
    zarf = np.where(u < 0, np.exp(-(u / .33) ** 2), np.exp(-(u / .28) ** 2))
    x = (suz(gurultu(n), 'bandpass', [90, 900]) + .5 * suz(gurultu(n), 'bandpass', [900, 3200]) * np.clip(1 - u * 2, 0, 1) + .6 * suz(gurultu(n), 'low', 120) * 2)
    x *= zarf * (1 + .6 * np.sin(2 * np.pi * 17.4 * u * (1.06 - .06 * np.sign(u))))
    koy(gec, norm(x), an - 1.0, guc)
hatlar['ustten_gecis'] = gec * .42

# rüzgâr ve dallar
def ruz(tohum):
    x = suz(gurultu(), 'bandpass', [140, 950]); y = suz(gurultu(), 'bandpass', [900, 2600]) * .25
    dalga = .7 + .3 * np.sin(2*np.pi*.13*t + tohum) + .18 * np.sin(2*np.pi*.41*t + tohum * 2)
    return (x + y * (dalga - .4)) * dalga
r = np.stack([ruz(0), ruz(2.1)])
hatlar['dag_ruzgari'] = norm(r, 1) * .13 * egri([(0, 0), (.47, .75), (1.5, 1), (5, .8), (10.3, 1), (12.3, .9), (12.4, .5), (24.3, .6), (25.5, .45), (27.4, .45), (27.51, 0), (30, 0)])
dal = np.zeros((2, N))
for a, b, sayi, g in ((.47, 2.5, 70, .6), (7.65, 10.2, 220, 1.0)):
    for _ in range(sayi):
        an = rng.uniform(a, b); n = int(rng.uniform(.01, .05) * SR)
        x = suz(gurultu(n), 'high', 2200) * np.hanning(n)
        yak = 1 + 2.5 * (np.exp(-((an - 8.45) / .3) ** 2) + np.exp(-((an - 9.45) / .3) ** 2))
        koy(dal, x, an, rng.uniform(.01, .03) * g * yak, rng.uniform(-.8, .8))
hatlar['dallar'] = dal

# rotorun yere vurduğu hava ve toz
yikama = suz(gurultu(), 'bandpass', [180, 2400]) * (1 + .35 * np.sin(2*np.pi*17.2*t))
hatlar['rotor_yer_ruzgari'] = stereo(norm(yikama) * egri([(0, 0), (15.6, 0), (16.24, .5), (18.9, 1), (19.9, .9), (21.5, .55), (23.5, .4), (24.3, .2), (25.0, 0), (30, 0)])) * .30

# iniş takımı
inis = np.zeros((2, N))
def darbe(g):
    n = int(.7 * SR); u = np.arange(n) / SR
    x = np.sin(2*np.pi*(62*u - 30*u*u)) * np.exp(-u*9) + suz(gurultu(n), 'low', 260) * np.exp(-u*12) * 1.6
    x += suz(gurultu(n), 'bandpass', [1200, 3600]) * np.exp(-u*30) * .25
    x += np.sin(2*np.pi*187*u) * np.exp(-((u-.11)/.05)**2) * .18       # amortisör
    return norm(x) * g
koy(inis, darbe(1.0), 18.97, .55, .1); koy(inis, darbe(.85), 19.80, .55, -.35)
hatlar['inis_takimi'] = inis

# botlar ve teçhizat
def bot(sert):
    n = int(.16 * SR); u = np.arange(n) / SR
    x = suz(gurultu(n), 'low', 420) * np.exp(-u * 45) * 1.5 + suz(gurultu(n), 'bandpass', [1500, 5200]) * np.exp(-((u - .025) / .022) ** 2) * .5
    x += np.sin(2*np.pi*85*u) * np.exp(-u*40) * sert
    return norm(x)
def techizat():
    n = int(rng.uniform(.08, .2) * SR); x = suz(gurultu(n), 'bandpass', [1800, 6500]) * np.hanning(n) * .6
    for _ in range(3):
        f = rng.uniform(2300, 5200); m = int(.035 * SR); i = rng.integers(0, max(1, n - m)); u = np.arange(m) / SR
        x[i:i+m] += np.sin(2*np.pi*f*u) * np.exp(-u*140) * .5
    return norm(x)
botlar = np.zeros((2, N)); gear = np.zeros((2, N))
ilk = True
for an, x, d, atlama in dok['adim']:
    yak = min(1.0, 7.0 / max(d, 5.0)); pan = float(np.clip(x / (d + 2), -1, 1))
    if atlama:
        g = 1.0 if ilk else .55 + .45 * yak
        koy(botlar, bot(1.2), an, .42 * g, pan); koy(gear, techizat(), an + .02, .14, pan); ilk = False
    else:
        koy(botlar, bot(.4), an + rng.uniform(0, .02), .24 * yak * rng.uniform(.7, 1.1), pan)
        if rng.random() < .3: koy(gear, techizat(), an, .09 * yak, pan)
for an in np.arange(12.5, 14.6, .23):
    koy(gear, techizat(), an + rng.uniform(0, .1), .07, rng.uniform(-.5, .5))
for an in (21.0, 21.4, 22.1, 23.1, 23.6, 24.0): koy(gear, techizat(), an, .08, rng.uniform(-.5, .5))
hatlar['botlar'] = botlar; hatlar['techizat'] = gear

# telsiz
def telsiz_ac():
    n = int(.24 * SR); u = np.arange(n) / SR
    x = (u < .018) * suz(gurultu(n), 'high', 900) * 1.4 + np.sin(2*np.pi*1750*u) * ((u > .05) & (u < .11)) * .35
    x += suz(gurultu(n), 'bandpass', [600, 3000]) * ((u > .02) & (u < .22)) * .3
    return norm(x)
def telsiz_kapa():
    n = int(.16 * SR); u = np.arange(n) / SR
    x = suz(gurultu(n), 'bandpass', [500, 3400]) * np.exp(-((u - .05) / .035) ** 2) + np.sin(2*np.pi*1200*u) * ((u > .09) & (u < .12)) * .4
    return norm(x)
ta = np.zeros((2, N)); tk = np.zeros((2, N))
koy(ta, telsiz_ac(), 25.50, .45)
hisirti = suz(gurultu(int(1.6 * SR)), 'bandpass', [400, 2800]); koy(ta, hisirti, 25.72, .012)
koy(tk, telsiz_kapa(), 27.20, .42)
hatlar['telsiz_ac'] = ta; hatlar['telsiz_kapat'] = tk

# --- miks --------------------------------------------------------------------
ham = subprocess.run(['ffmpeg', '-v', 'error', '-i', K + '/sf/M47_Safak.mp3', '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-'], capture_output=True, check=True).stdout
m = np.frombuffer(ham, np.float32).reshape(-1, 2).T.astype(float)
muzik = np.zeros((2, N)); n = min(N, m.shape[1]); muzik[:, :n] = m[:, :n] * .80

# parçadaki 25,3–27,4 boşluğu: son bölümün tınısı uzatılır (tekrar ya da hız değişikliği yok, sabit bir akor kuyruğu)
def kuyruk_tini(kaynak, a, b, uzunluk, pencere=16384, atla=2048):
    w = np.hanning(pencere)
    dilim = kaynak[int(a * SR):int(b * SR)]
    buyukluk = np.median([np.abs(np.fft.rfft(dilim[i:i+pencere] * w)) for i in range(0, len(dilim) - pencere, atla)], axis=0)
    cikis = np.zeros(uzunluk + pencere)
    for i in range(0, uzunluk, atla):
        faz = rng.uniform(0, 2 * np.pi, len(buyukluk))
        cikis[i:i+pencere] += np.fft.irfft(buyukluk * np.exp(1j * faz)) * w
    return cikis[:uzunluk]
bas, son_ = int(24.6 * SR), int(27.47 * SR)
hedef = np.sqrt((muzik[:, int(24.2*SR):int(25.0*SR)] ** 2).mean())
for k in range(2):
    x = kuyruk_tini(muzik[k], 23.6, 25.15, son_ - bas + SR)[SR // 2:][:son_ - bas]
    x *= hedef / (np.sqrt((x ** 2).mean()) + 1e-9)
    z = t[bas:son_]
    muzik[k, bas:son_] += x * np.interp(z, [24.6, 25.0, 25.45, 26.0, 27.0, 27.38, 27.47], [0, 0, .85, .62, .48, .42, 0])

def rms(x, a, b): return 20 * np.log10(np.sqrt((x[:, int(a*SR):int(b*SR)] ** 2).mean()) + 1e-9)
efekt = sum(hatlar.values())
# efektler müziği boğmasın: 100 ms'lik pencerede müziğin en az 5 dB altında kalacak biçimde kıs
w = int(.1 * SR); cek = np.ones(w) / w
em = np.sqrt(np.maximum(sg.fftconvolve((efekt ** 2).mean(0), cek, 'same'), 0))
mm = np.sqrt(np.maximum(sg.fftconvolve((muzik ** 2).mean(0), cek, 'same'), 0))
sinir = np.maximum(mm * 10 ** (-5 / 20), 10 ** (-24 / 20))
kazanc = np.minimum(1.0, sinir / (em + 1e-9))
kazanc = suz(kazanc, 'low', 4, 1).clip(0, 1)
kazanc[(t > 25.4) & (t < 27.45)] = 1.0
son_s = egri([(0, 0), (.3, 1), (29.6, 1), (30, 0)])
for a in hatlar: hatlar[a] = hatlar[a] * kazanc * son_s
efekt = sum(hatlar.values())

miks = muzik + efekt
from scipy.ndimage import minimum_filter1d, uniform_filter1d
if np.abs(miks).max() > .88:        # müziğe dokunmadan yalnız efektleri indir
    izin = np.clip((.88 - np.abs(muzik)) / (np.abs(efekt) + 1e-9), 0, 1).min(0)
    izin = uniform_filter1d(minimum_filter1d(izin, 960), 480)
    for a in hatlar: hatlar[a] = hatlar[a] * izin
    efekt = sum(hatlar.values()); miks = muzik + efekt

def yaz(ad, x): wavfile.write(ad, SR, (np.clip(x, -1, 1).T * 32767).astype(np.int16))
import os
os.makedirs(K + '/son/ses_efektleri', exist_ok=True)
for a, x in hatlar.items(): yaz(f'{K}/son/ses_efektleri/{a}.wav', x)
yaz(K + '/son/ses_efektleri/tum_efektler.wav', efekt)
yaz(K + '/ses/miks.wav', miks); yaz(K + '/ses/muziksiz.wav', np.clip(efekt * 1.6, -.89, .89))
print('tepe', 20*np.log10(np.abs(miks).max()))
for a, b in ((0, 2.5), (2.5, 5.1), (5.1, 7.6), (7.6, 10.3), (10.3, 12.3), (12.3, 14.7), (14.7, 17), (17, 20), (20, 24), (24.3, 25.5), (25.5, 27.5), (27.6, 30)):
    print(f'{a:5.1f}-{b:5.1f}  muzik {rms(muzik,a,b):6.1f}  efekt {rms(efekt,a,b):6.1f}')
