---
name: surum-cikar
description: Meydan 47'nin yeni sürümünü çıkarır - sürüm numarası, testler, iPhone web sayfası ve Android APK. Kullanıcı "sürüm çıkar", "APK ver", "iPhone sayfasını güncelle", "web çıktısını al" ya da "oynanabilir sürümü gönder" dediğinde kullan.
---

# Meydan 47 sürüm çıkarma

Sırayla yap. Komutlar depo kökünden çalışır.

1. **Ne değişti:** `git log` ve `git status` ile son sürümden beri olanlara bak. Yarım ya da kullanıcının
   onaylamadığı bir iş varsa denemeden sürüme alma; alırsan mesajda söyle.
2. **Numara:** `project.godot` (`config/version`), `export_presets.cfg` içinde iki Android ön ayarı
   (`version/name`, `version/code` +1) ve `BENI_OKU.txt` en üstüne `SÜRÜM x.y.z` bölümü (oyuncu diliyle).
3. **Araçlar:** `sh .claude/skills/surum-cikar/hazirla.sh [imza_yedegi]`. Boş makinede imza yedeği yoksa
   paketlemeden önce kullanıcıdan `debug.keystore` dosyasını iste.
4. **Test ve paket:** `bash .claude/skills/surum-cikar/paketle.sh <scratchpad>/surum --denet`.
   Betik test geçmezse paket çıkarmaz. Bot kaybettiği görevleri listeler; mesajda yaz.
5. **Gözle bak:** değişen ekran için ekran görüntüsü al; `node test/web.js d` ile web sayfasını aç.
6. **iPhone:** artifact `4d0fef1a-b3fc-49b8-a455-b252e0f9c3c0`. Önce `get_artifact` ile `base_version` al,
   sonra `web_iphone/` içinden `index.html`, `oyun.bin` (motor değiştiyse `motor.bin` ve js'ler de) gönder.
   Başlık: `Meydan 47 · x.y.z`. Kullanıcıya "yayınladım" değil "güncelledim" de.
7. **Git:** commit ve çalışma dalına push. `*.bin` ve APK git'e girmez.
8. **Teslim:** iki APK'yı `SendUserFile` ile gönder, bağlantıyı yaz. Neyin test edildiğini, neyin
   edilmediğini (gerçek cihaz) ve APK'ların test anahtarıyla imzalı olduğunu (Google Play'e yüklenmez) söyle.
