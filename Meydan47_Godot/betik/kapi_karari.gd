class_name KapiKarari
extends RefCounted
## Kapıda süreli karar. Tim kapıda hazır olunca oyuncu, kapıdan gelen ipucuna göre giriş biçimini seçer.
## Doğru seçim şüphelileri hazırlıksız yakalar ve ödeneği artırır; yanlış seçim onları hazır bulur,
## rehine vurulabilir. Süre dolarsa tim kendi bildiği gibi girer. Her oda için bir kez sorulur.

const SURE := 6.0
const DINLE := 2.0            # dinlemenin yediği süre
const PAY := .06              # her doğru karar için ek ödenek
const PAY_EN := .3

## Kapının ardındaki durum: ipuçları, doğru ve yanlış giriş. Üçüncü seçim ne kazandırır ne kaybettirir.
const DURUM := {
	"habersiz": {"ipucu": ["Televizyon sesi ve gülüşme geliyor.", "Çatal bıçak sesi: yemek yiyorlar.", "Biri horluyor, öteki müzik dinliyor."],
		"kesin": "Kimse kapıya bakmıyor: habersizler.", "dogru": "sessiz", "yanlis": "teslim"},
	"tetikte": {"ipucu": ["Mekanizma sesi: biri silah kurdu.", "Kapı altında gölge: biri kapıyı kolluyor.", "Fısıltı: “Geliyorlar, yerine geç.”"],
		"kesin": "Silahlı biri kapıya nişan almış.", "dogru": "flas", "yanlis": "sessiz"},
	"kararsiz": {"ipucu": ["Tartışıyorlar. Biri “Bırakalım” diyor.", "Titrek bir ses: “Teslim olalım abi.”", "Biri ağlıyor, öteki bağırıyor: “Sus!”"],
		"kesin": "Korkuyorlar, çözülmeye hazırlar.", "dogru": "teslim", "yanlis": "flas"}}
const SECIM := [["flas", "Flaş"], ["sessiz", "Sessiz"], ["teslim", "Teslim çağrısı"]]

var s                         # Saha
var sorulsun := false         # arayüz açar; ekransız botlarda tim kendisi girer
var acik = null               # açık soru: oda, ad, ipucu, sure, dinlendi
var dogru := 0
var toplam := 0
var _sorulan := {}            # kat*10+oda -> 1 doğru, 0 etkisiz, -1 yanlış, null yanıtsız

func _init(saha) -> void: s = saha

func _anahtar(i: int) -> int: return s.asama_no * 10 + i

## Kapıda hazır timler girmeden önce buradan geçer. true: soru açık, beklesinler.
func tut(timler: Array) -> bool:
	if acik != null: return true
	if not sorulsun: return false
	for e in timler:
		var i: int = e.kapi
		if _sorulan.has(_anahtar(i)) or not s.kisiler.any(func(a): return a.nokta == i and a.can > 0): continue
		if s.joh != null and s.joh.giris(e) == "duvar": continue      # duvar patlayacaksa sorulacak bir şey yok
		# Baskın çoktan duyulduysa içeride habersiz kimse kalmaz.
		var d: String = DURUM.keys().filter(func(x): return x != "habersiz" or s.alarm < 4.0).pick_random()
		var n: Dictionary = s.noktalar[i]
		# Keşfi yapılmış odada ipucu kesindir; öbür kapılarda dörtte bir ihtimalle yanıltır.
		var sesi: String = d
		if not n.bilinen and randf() < .25: sesi = DURUM.keys().filter(func(x): return x != d).pick_random()
		acik = {"oda": i, "ad": n.ad, "durum": d, "sure": SURE, "dinlendi": false,
			"ipucu": DURUM[d].kesin if n.bilinen else DURUM[sesi].ipucu.pick_random()}
		Ses.telsiz()
		return true
	return false

## Sayaç gerçek zamanla işler; saha bu sırada ağır çekimdedir.
func say(dt: float) -> void:
	if acik == null: return
	var i: int = acik.oda
	if not s.baskin.oto or not s.ekipler.any(func(e): return e.kapi == i and not s.saglam(e).is_empty()):
		acik = null            # tim geri çekildi ya da başka yere yollandı
		return
	acik.sure -= dt
	if acik.sure <= 0: sec("")

## Kapıya kulak verir: ipucu kesinleşir; süre gider, içeridekiler kıpırdanır.
func dinle() -> void:
	if acik == null or acik.dinlendi: return
	acik.dinlendi = true
	acik.ipucu = DURUM[acik.durum].kesin
	acik.sure = maxf(1.0, acik.sure - DINLE)
	if s.alarm >= 0: s.alarm += 2.0

## kod boşsa süre dolmuştur: tim seçili biçimiyle girer, ne ödül ne ceza.
func sec(kod: String) -> void:
	if acik == null or kod == "flas" and s.flas_hak <= 0: return
	var i: int = acik.oda
	var d: Dictionary = DURUM[acik.durum]
	acik = null
	var k = null
	if kod != "":
		k = 1 if kod == d.dogru else (-1 if kod == d.yanlis else 0)
		toplam += 1
		if k == 1: dogru += 1
	_sorulan[_anahtar(i)] = k
	if kod != "": for e in s.ekipler: if e.kapi == i: e.giris_t = kod

## Tim odaya daldığı anda kararın sonucu işlenir.
func uygula(i: int) -> void:
	var k = _sorulan.get(_anahtar(i))
	if k == null or k == 0: return
	_sorulan[_anahtar(i)] = 0
	var n: Dictionary = s.noktalar[i]
	if k == 1:
		n.sersem += 1.6                 # polisin ateş serbestliği uzamaz: hazırlıksız hedef
		s.baskin._teslim_dene(i, .25)
		for a in s.kisiler: if a.nokta == i: a.kilit = -.5
		s.soyle("Doğru karar: %s hazırlıksız yakalandı." % n.ad, 3.5)
		return
	n.sersem = 0.0
	n.serbest = s._zaman + .15
	for a in s.kisiler:
		if a.nokta != i: continue
		a.bek = randf_range(.05, .2)
		a.kilit = .7
		a.tas = randf_range(.8, 1.6)
	if s.alarm >= 0: s.alarm += 3.0
	var r: Array = s.isaretler.filter(func(x): return x.oda == i and not x.tamam and not x.cikis and not x.has("yara"))
	if not r.is_empty() and randf() < .5:
		r[0].yara = true
		s.rehine_yarali += 1
		s.soyle("Yanlış karar! Hazırdılar, bir rehine vuruldu.", 4)
	else: s.soyle("Yanlış karar! İçeridekiler hazır bekliyordu.", 4)

func pay() -> float: return minf(PAY_EN, dogru * PAY)
