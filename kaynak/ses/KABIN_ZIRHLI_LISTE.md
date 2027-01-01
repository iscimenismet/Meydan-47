# Karayel zırhlı kabini: gereken ses dosyaları

Altı replik 5.55.1 ile eklendi (tek kayıttan bölünerek). Yenisi gönderilecekse: WAV olarak gönder, dosya adı aşağıdaki gibi olsun. Kuru kayıt: motor sesi, müzik ve yankı olmasın
(motor sesini oyun ekliyor). Bağırma yok; araç içinde, yan yanayken konuşur gibi.

| Dosya | Kim | Nasıl | Söz |
|---|---|---|---|
| k01_makineli.wav | Makineli (iri, rahat) | söylenerek, yarı şaka | Bu yolu kim yaptıysa gelsin, bir de o otursun burada. |
| k02_haberlesme.wav | Haberleşme (genç) | sakin, takılarak | Şikâyet etme, asfaltın bittiği yere daha gelmedik. |
| k03_sihhiye.wav | Sıhhiye | kuru, ciddiymiş gibi | Midesi bulanan kapıya yakın otursun, çantamı kirletmem. |
| k04_makineli.wav | Makineli | gülerek | Senin çantada bisküviden başka bir şey yok zaten. |
| k05_sihhiye.wav | Sıhhiye | alttan alta tehdit, gülümseyerek | Dönüşte o bisküviyi isteyen yine sen olursun. |
| k06_komutan.wav | Komutan (olgun, tok) | ciddi, kısa, yükselmeden | Tamam beyler, şaka bitti. Gözünüz açık olsun. |

Sesler gelince: `python3 kaynak/ses/kabin.py <klasör>` (depo kökünde), sonra `godot --headless --import`.
Sohbet, dosyası olan replikler için kendiliğinden oynar.

## İsteğe bağlı (yoksa bugünkü sesler çalar)

- zirhli_ici.wav: zırhlının içinden boğuk motor ve yol uğultusu, 20–30 sn, döngüye uygun.
- zirhli_sarsinti.wav: çukura girince gövde ve teçhizat tıkırtısı, 1 sn.
- gulusme.wav: iki üç erkeğin kısa, doğal gülüşü, 2 sn.
