# Ses ihtiyaç listesi

Var olan: paketteki 28 replik. Efektlerin tamamı şimdilik kodla üretiliyor.
Efektler `assets/ses/<dosya>` yoluna konunca kod değişmeden çalar. **Yeni replikler** `depo_v1/ses/<id>.wav` + `replik.json`
olarak eklenir, ama hangi durumda çalacağı için koda birer satır gerekir.

| Dosya adı | Dosya yolu | Konuşan | Replik / ses | Duygu | Tonlama | En çok | Sahne | Döngü | Öncelik |
|---|---|---|---|---|---|---|---|---|---|
|kepenk.ogg|assets/ses/|-|metal kepenk yükseliyor|-|-|2.6 sn|Depo kapısı|Hayır|1|
|kilit.ogg|assets/ses/|-|asma kilit açılışı|-|-|0.5 sn|Depo kapısı, kasa|Hayır|1|
|bant.ogg|assets/ses/|-|bant yırtılması|-|-|0.2 sn|Kutu açma|Hayır|1|
|karton.ogg|assets/ses/|-|karton kapak|-|-|0.4 sn|Kutu açma, yükleme|Hayır|1|
|kapak.ogg|assets/ses/|-|ahşap/metal kapak|-|-|0.5 sn|Sandık, bavul|Hayır|2|
|kesif.ogg|assets/ses/|-|nadir eşya melodisi (özgün)|-|-|1.2 sn|Keşif|Hayır|1|
|teklif.ogg|assets/ses/|-|teklif tıkırtısı|-|-|0.2 sn|Artırma|Hayır|1|
|para.ogg|assets/ses/|-|yazar kasa|-|-|0.6 sn|Satış|Hayır|1|
|zil.ogg|assets/ses/|-|dükkân kapı zili|-|-|1.0 sn|Müşteri|Hayır|2|
|motor.ogg|assets/ses/|-|kamyonet marş|-|-|1.5 sn|Yolculuk|Hayır|2|
|supurme.ogg|assets/ses/|-|bez sürtmesi|-|-|0.3 sn|Temizlik|Hayır|3|
|seviye.ogg|assets/ses/|-|seviye atlama|-|-|1.0 sn|Genel|Hayır|3|
|tik.ogg|assets/ses/|-|düğme|-|-|0.1 sn|Arayüz|Hayır|3|
|hata.ogg|assets/ses/|-|uyarı|-|-|0.3 sn|Arayüz|Hayır|3|
|sanayi_ortam.ogg|assets/ses/|-|uzak sanayi, forklift, kuş (kod bağlantısı da gerekli)|-|-|30 sn|Artırma alanı|Evet|2|
|kalabalik.ogg|assets/ses/|-|bekleyen kalabalık uğultusu (kod bağlantısı da gerekli)|-|-|30 sn|Artırma alanı|Evet|2|
|yagmur.ogg|assets/ses/|-|yağmur (kod bağlantısı da gerekli)|-|-|30 sn|Yağmurlu hava|Evet|2|
|floresan.ogg|assets/ses/|-|floresan uğultusu (kod bağlantısı da gerekli)|-|-|30 sn|Dükkân|Evet|2|
|sunucu_11.wav|depo_v1/ses/|Sunucu|Bin lira artıran var mı?|coşkulu|hızlı|3 sn|Artırma / dükkân|Hayır|1|
|sunucu_12.wav|depo_v1/ses/|Sunucu|On bin geldi!|coşkulu|yükselen|3 sn|Artırma / dükkân|Hayır|1|
|sunucu_13.wav|depo_v1/ses/|Sunucu|Yirmi bin! Kim veriyor?|heyecanlı|yükselen|3 sn|Artırma / dükkân|Hayır|1|
|serkan_01.wav|depo_v1/ses/|Serkan|Bu depo benim, uğraşma.|meydan okuyan|sert|3 sn|Artırma / dükkân|Hayır|2|
|nihat_01.wav|depo_v1/ses/|Nihat Bey|Para mesele değil.|kibirli|ağır|3 sn|Artırma / dükkân|Hayır|2|
|cem_01.wav|depo_v1/ses/|Cem|Ben bunun içini biliyorum.|blöf|fısıltılı|3 sn|Artırma / dükkân|Hayır|2|
|rakip_cekil.wav|depo_v1/ses/|Rakipler|Bu fiyata almam.|bıkkın|düz|3 sn|Artırma / dükkân|Hayır|2|
|musteri_07.wav|depo_v1/ses/|Müşteri|Yok usta, kalsın.|kırgın|düz|3 sn|Artırma / dükkân|Hayır|2|
|kemal_08.wav|depo_v1/ses/|Kemal Usta|Aferin evlat, bu işi kaptın.|gururlu|sıcak|3 sn|Artırma / dükkân|Hayır|3|
