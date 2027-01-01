import json, sys, torch, torchaudio
from chatterbox.mtl_tts import ChatterboxMultilingualTTS
torch.set_num_threads(4)
m = ChatterboxMultilingualTTS.from_pretrained(device='cpu')
L = {'01':'Biz bir oyun yaptık. Adı, Meydan Kırk Yedi.', '02':'Ve bu kez oyuna ne ekleyeceğimize, sizinle karar vereceğiz.',
 '03':'Önce, şu ana kadar neler yaptık, bir bakalım.', '04':'İşte araçlarımız, görev başındaki ekiplerimiz, ve oynayabileceğiniz görevler.',
 '05':'Bir ihbar geldiğinde, hangi ekibi göndereceğinizi siz seçiyorsunuz.', '06':'Mesela meydanda, TOMA’nın kontrolünü alabiliyorsunuz.',
 '07':'Konvoyda hangi aracın önde gideceğini bile, siz belirliyorsunuz.', '08':'Şimdi söz sizde. Sizce oyuna ne ekleyelim?',
 '09':'En çok beğeni alan uygulanabilir öneriyi oyuna ekleyip, bir sonraki videoda göstereceğiz.'}
for tur in sys.argv[1:]:
    ad, k = tur.split(':') if ':' in tur else (tur, None)
    import os; os.makedirs(ad, exist_ok=True)
    for n in (k.split(',') if k else L):
        torch.manual_seed({'a':47,'b':7,'c':1923}[ad])
        w = m.generate(L[n], language_id='tr', exaggeration={'a':.5,'b':.7,'c':.35}[ad], cfg_weight={'a':.5,'b':.35,'c':.6}[ad])
        torchaudio.save(f'{ad}/{n}.wav', w, m.sr); print(ad, n, w.shape[1]/m.sr, flush=True)
