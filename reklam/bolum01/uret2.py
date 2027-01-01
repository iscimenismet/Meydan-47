import json, sys, torch, torchaudio
from chatterbox.mtl_tts import ChatterboxMultilingualTTS
torch.set_num_threads(4)
m = ChatterboxMultilingualTTS.from_pretrained(device='cpu')
L = {'01':'Biz bir oyun yaptık. Adı, Meydan Kırk Yedi.', '02':'Ve bu kez oyuna ne ekleyeceğimize, sizinle karar vereceğiz.',
 '03':'Önce, şu ana kadar neler yaptık, bir bakalım.', '04':'İşte araçlarımız, görev başındaki ekiplerimiz, ve oynayabileceğiniz görevler.',
 '05':'Bir ihbar geldiğinde, hangi ekibi göndereceğinizi siz seçiyorsunuz.', '06':'Mesela meydanda, TOMA’nın kontrolünü alabiliyorsunuz.',
 '07':'Konvoyda hangi aracın önde gideceğini bile, siz belirliyorsunuz.', '08':'Şimdi söz sizde. Sizce oyuna ne ekleyelim?',
 '09':'En çok beğeni alan uygulanabilir öneriyi oyuna ekleyip, bir sonraki videoda göstereceğiz.'}
import os; os.makedirs('d', exist_ok=True)
for n in ['02','05','07','01','03']:
    for seed in range(1,8):
        torch.manual_seed(seed*101)
        w = m.generate(L[n], language_id='tr', exaggeration=.45, cfg_weight=.6)
        torchaudio.save(f'd/{n}_{seed}.wav', w, m.sr); print(n, seed, w.shape[1]/m.sr, flush=True)
