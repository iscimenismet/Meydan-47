class_name SahaKarari
extends RefCounted
## Koruma, bomba ve kaza görevlerinde süreli saha kararları. Her görevde iki kez sorulur; doğru seçim
## ipucuna göre değişir. Yanlış seçim ya da boş geçilen süre bir yıldız götürür, doğrusu ödeneği artırır.

const SURE := 9.0
const PAY := .05                       # doğru karar başına ek ödenek
## Görev süresinin kaçıncı saniyesinde sorulur. Bomba görevleri kısa sürer.
const ANLAR := {"guard": [4.0, 18.0], "bomb": [1.0, 6.0], "crash": [3.0, 14.0]}

## tür -> iki soru grubu. Her grupta seçenekler sabit, durum değişkendir: [ipucu, doğru seçeneğin sırası]
const SORULAR := {
	"guard": [
		{"ad": "Kapıdaki kişi", "secim": ["Üstünü ara", "Sivil izlesin", "Geçsin"], "durum": [
			["Sıcak havada kalın mont giymiş, elini sürekli belinde tutuyor.", 0],
			["Telefonla birilerine yer tarif ediyor; henüz bir şey yapmadı.", 1],
			["Bastonlu yaşlı biri; çantasında ilaç kutuları görünüyor.", 2]]},
		{"ad": "Giriş akışı", "secim": ["Ek kapı aç", "Anons yap", "Girişi durdur"], "durum": [
			["Turnikede sıkışma başladı, arkadakiler itiyor.", 0],
			["İki grup karşılıklı slogana başladı.", 1],
			["Kapı menteşesinden koptu, altında kalan olabilir.", 2]]}],
	"bomb": [
		{"ad": "Paket", "secim": ["Robot yolla", "Su jetiyle parçala", "Uzman baksın"], "durum": [
			["İçinde ne olduğu belli değil, çevresi boş.", 0],
			["Kablo ve geri sayan bir sayaç görünüyor.", 1],
			["Sahibi kimliğiyle geldi: içinde alet çantası olduğunu gösteriyor.", 2]]},
		{"ad": "Çevre", "secim": ["Binayı boşalt", "Şeridi genişlet", "Herkes yerinde kalsın"], "durum": [
			["Paket vitrinin dibinde, camın arkasında insanlar var.", 0],
			["Meraklılar telefonla şeride dayanıyor.", 1],
			["Yan sokaktakiler paniğe kapıldı ama paketten uzakta ve duvarın arkasındalar.", 2]]}],
	"crash": [
		{"ad": "Kaza aracı", "secim": ["Köpük sık", "Aküyü ayır", "Herkesi uzaklaştır"], "durum": [
			["Yola yakıt yayılıyor, koku keskin.", 0],
			["Kaputun altından kıvılcım sesi geliyor.", 1],
			["Motordan alev ve kalın siyah duman yükseliyor.", 2]]},
		{"ad": "Yaralı", "secim": ["Kıpırdatma, beklesin", "Hemen dışarı al", "Turnike uygula"], "durum": [
			["Boynunu tutuyor, bilinci açık; çevrede tehlike yok.", 0],
			["Koltuğunun altı tütmeye başladı; sıkışmış değil.", 1],
			["Bacağından fışkırır gibi kan geliyor.", 2]]}]}

var s                                  # Saha
var acik = null                        # açık soru: ad, ipucu, secim, dogru, sure
var sayan_arayuz := false              # arayüz süreyi gerçek zamanda kendisi sayar
var sira := 0
var dogru := 0
var kacan := 0

func _init(saha) -> void: s = saha

static func gerekli(tur: String) -> bool: return SORULAR.has(tur)

func adim(dt: float) -> void:
	if s.asama == "son":
		acik = null
		return
	if acik != null:
		if not sayan_arayuz: say(dt)
		return
	if s.asama != "sahada" or sira >= 2 or s.saat < ANLAR[s.tur][sira] or s.tehdit != null and s.tehdit.acik != null: return
	var g: Dictionary = SORULAR[s.tur][sira]
	var d: Array = g.durum.pick_random()
	acik = {"ad": g.ad, "ipucu": d[0], "secim": g.secim, "dogru": d[1], "sure": SURE}
	sira += 1
	Ses.telsiz()

func say(dt: float) -> void:
	if acik == null: return
	acik.sure -= dt
	if acik.sure <= 0: sec(-1)

func sec(i: int) -> void:
	if acik == null: return
	var d: String = acik.secim[acik.dogru]
	if i == acik.dogru:
		dogru += 1
		s.soyle("Doğru karar: %s." % d, 3.5)
	else:
		kacan += 1
		s.soyle(("Karar verilmedi." if i < 0 else "Yanlış karar.") + " Doğrusu: %s. Bir yıldız gitti." % d, 5.0)
	acik = null

func pay() -> float: return dogru * PAY
