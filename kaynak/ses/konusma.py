"""Sinematik konuşmalarını üretir: ses/konusma/<md5(kim+söz)>.ogg

Kurulum:  pip install piper-tts soundfile numpy
Model:    huggingface.co/dcx514ai/piper-tr-turkish-tts-high (MIT) -> last.onnx, last.onnx.json
Kullanım: python konusma.py /yol/last.onnx        (herhangi bir yerden)

Satır listesi karayel_sinema.gd ve konvoy_sinema.gd ile birebir aynı olmalı: dosya adı sözden türer.
"""
import hashlib, pathlib, sys
import numpy as np
import soundfile as sf
from piper import PiperVoice, SynthesisConfig

# kim: (perde, konuşma hızı, telsiz mi)
SES = {
    "telsiz": (1.06, 1.0, True), "komutan": (0.90, 1.02, False), "yardimci": (0.97, 0.98, False),
    "surucu": (0.93, 1.02, False), "koruma": (1.04, 0.98, False), "arka": (1.12, 0.96, True),
}

SATIR = {
    "surucu": ["Bugün yollar biraz fazla sakin, fark ettin mi?", "Şu virajı geçtik mi yol biraz daha açılıyor.", "Ne oldu?", "Tamam, duruyorum!"],
    "koruma": ["Evet, ben de fark ettim. Biraz garip.", "Şu an için herhangi bir olumsuzluk görünmüyor, devam ediyoruz.", "Bir dakika… Yavaşla.", "İleride bir şey var. Dur, dur!", "Tüm birimler dikkat! İleride şüpheli bir durum var. Konvoy dursun!", "Pusu! Pusu var!"],
    "arka": ["Başkanımız araçta, her şey yolunda.", "Anlaşıldı, duruyoruz!"],
    "telsiz": ["Merkezden tüm birimlere, konvoy hareket halinde. Herhangi bir olumsuzluk var mı?"],
}


def ad(kim: str, soz: str) -> str:
    return hashlib.md5((kim + soz).encode()).hexdigest()[:10]


def telsiz(x: np.ndarray, hiz: int) -> np.ndarray:
    f = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1 / hiz)
    f[(hz < 380) | (hz > 2900)] *= 0.04
    y = np.tanh(np.fft.irfft(f, len(x)) * 3.0) * 0.6
    rs = np.random.default_rng(len(x))
    y += rs.normal(0, 0.014, len(y))
    tik = rs.normal(0, 0.2, int(hiz * 0.05)) * np.linspace(1, 0, int(hiz * 0.05))      # mandal sesi
    return np.concatenate([tik, y, tik * 0.7])


def main() -> None:
    hedef = pathlib.Path(__file__).resolve().parents[2] / "Meydan47_Godot" / "ses" / "konusma"
    hedef.mkdir(parents=True, exist_ok=True)
    ses = PiperVoice.load(sys.argv[1])
    for kim, sozler in SATIR.items():
        perde, hizi, radyo = SES[kim]
        for soz in sozler:
            ayar = SynthesisConfig(length_scale=hizi * perde)      # perde kaydırınca hız bozulmasın
            parcalar = list(ses.synthesize(soz, syn_config=ayar))
            hz = parcalar[0].sample_rate
            x = np.concatenate([p.audio_float_array for p in parcalar])
            n = int(len(x) / perde)
            x = np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)      # perde
            x = x / max(1e-4, np.abs(x).max()) * 0.82
            if radyo:
                x = telsiz(x, hz)
            sf.write(hedef / f"{ad(kim, soz)}.ogg", x.astype(np.float32), hz, format="OGG", subtype="VORBIS")
    print(len(list(hedef.glob("*.ogg"))), "ses dosyası")


if __name__ == "__main__":
    main()
