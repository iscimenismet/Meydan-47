---
name: reklam-filmi
description: Meydan 47 gece konvoyu reklamından yeni varyantlar çıkarır - farklı açılış, süre, kanca sorusu ve kapanış yazısı. Kullanıcı "reklam varyantı", "başka bir açılışla dene", "15 saniyelik kesim", "kapanış yazısını değiştir" ya da "A/B için video" dediğinde kullan.
---

# Meydan 47 reklam varyantı

## Kaynak
İki hazır video gerekir; oturumda yoksa kullanıcıdan iste:
- `Meydan47_Gece_Konvoyu_42sn.mp4` (`--uzun`)
- `Meydan47_Kisa_23sn.mp4` (`--kisa`, yalnız VIP binişi için)

Yoksa ya da yeni sahne isteniyorsa baştan render et (Forward+ ve `mesa-vulkan-drivers`, yaklaşık 45 dk):
`kaynak/video/gece_film.gd` (çalıştırma komutu dosya başında), `gece_ses.sh`, `kisa.sh`.

## Varyant
`python3 .claude/skills/reklam-filmi/varyant.py -h` — yaklaşık bir dakika sürer.
Planlar: `binis karanlik tampon tekerlek ikili ustgecit yandan arkadan kahraman tunel tunel_isik agir gecis viraj final`.

## Kurallar
- A/B denemesinde **yalnız açılış** değişsin; süre, gövde ve kapanış aynı kalsın, yoksa neyin kazandırdığı bilinmez.
- Reklam 12–18 sn. İlk kare hareketli ve aydınlık olsun; `karanlik` açılışı reklamda zayıftır.
- Kapanışta `MEYDAN 47` hep kalır. "Ücretsiz oyna" gibi `--cta` yalnız oyun gerçekten indirilebiliyorsa konur.
- Uydurma puan, ödül, indirme sayısı yazma. Gerçek oynanış gibi sunma: bu bir sinematik.
- Müzik TikTok'tan alınma, hakkı belli değil: ücretli reklamdan önce lisanslı parçayla değiştirilmesi gerektiğini söyle.
- Teslimden önce kontak baskıya bak (`ffmpeg -i v.mp4 -vf "fps=2,scale=216:384,tile=8x5" -frames:v 1 k.jpg`).
  Sesi dinleyemediğini kullanıcıya söyle.
