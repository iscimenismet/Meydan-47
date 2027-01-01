# Şafak Operasyonu – sinema kaynakları
Oyunun 5.43.2 sürümünün bir KOPYASINA konur; oyun dosyaları değiştirilmez.

- safak.gd   : kamera sistemi, helikopterler, komandolar, ışık, sis, toz (her şey film zamanının işlevi)
- dok.gd     : ses için helikopterlerin kameraya göre yerini ve adımları döker
- kapak.gd   : kapak karesi
- ses.py     : efekt sentezi ve miks (K klasöründe sf/M47_Safak.mp3 ve ses/dokum.json ister)
- kart.py    : kapanış kartı, 1651–1799 numaralı kareler (K/oyun/font, K/kare ister)

Kare alma (oyun kopyasının içinde, Godot 4.7.2):

    godot --headless --import
    godot --rendering-driver opengl3 --resolution 1080x1920 --fixed-fps 60 --audio-driver Dummy -s safak.gd -- KARE_KLASORU 0 1651

--fixed-fps 60 şart: yoksa oyunun ot rüzgârı titrer. Var olan kareler atlanır.

Birleştirme:

    ffmpeg -framerate 60 -i kare/%05d.jpg -i miks.wav -vf "fade=t=in:st=0:d=1.1,scale=out_range=tv:out_color_matrix=bt709,format=yuv420p" -c:v libx264 -crf 18 -c:a aac -b:a 256k -t 30 cikis.mp4
