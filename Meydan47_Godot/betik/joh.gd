class_name Joh
extends RefCounted
## Rehine kurtarma taktikleri: şüphe, eşgüdümlü giriş, duvar patlatma, keskin nişancı, müzakere.
## Yalnız "dagilim" alanı olan bina görevlerinde kurulur.

const PAKET := {   # ad, açıklama, flaş, patlayıcı, nişancı, şüphe çarpanı, hasar çarpanı
	"sessiz": ["Sessiz", "Şüphe yavaş artar, nişancı var. 2 flaş, patlayıcı yok.", 2, 0, true, .6, 1.0],
	"dengeli": ["Dengeli", "4 flaş, 1 duvar patlayıcısı, nişancı.", 4, 1, true, 1.0, 1.0],
	"agir": ["Ağır", "4 flaş, 3 patlayıcı, kalın zırh. Nişancı yok, şüphe hızlı.", 4, 3, false, 1.25, .7]}
const DIS := 12.9               # duvar dışında bekleme çizgisi
const KONUSMA := 6.0            # bir müzakerenin süresi

var s                           # Saha
var paket: Array
var suphe := 0.0
var alarmda := false            # şüpheliler girişten önce fark etti
var patlayici := 0
var muzakere := 2
var konusma := 0.0
var bekleyen := false           # giriş emri verildi, timlerin yerine geçmesi bekleniyor
var sayim := -1.0
var nisanci := -1               # izlenen oda
var nis_sec := false            # sıradaki oda dokunuşu nişancıya gider
var nis_sn := 0.0               # nişan alma veya yeniden doldurma süresi
var nis_p := Vector2.ZERO
var nis := {}                   # figür kaydı
var esgudum := 0                # aynı anda girilen en çok oda
var _son_say := 0

func _init(saha, ad: String) -> void:
	s = saha
	paket = PAKET.get(ad, PAKET.dengeli)
	patlayici = paket[3]
	s.flas_hak = paket[2]

## Bu sayıdan fazla rehine yaralanırsa görev kaybedilir.
func sinir() -> int:
	var n := 0
	for k in s.q.rehine: for x in k: n += x
	return ceili(n * .3)
func nisanci_var() -> bool: return paket[4] and s.ekipler.any(func(e): return e.tip == "joh")
func giris(e: Dictionary) -> String: return e.get("giris", "kapi")
func hazir(e: Dictionary) -> bool: return e.kapi >= 0 and e.u.all(func(u): return u.yere or u.gorev != null or u.yol.is_empty())
func bekleyenler() -> Array: return s.ekipler.filter(func(e): return e.kapi >= 0 and not s.saglam(e).is_empty())

## Kat değişince timler yeniden donanır, şüpheliler gürültüyü duymuştur.
func kat() -> void:
	suphe = 0.0 if s.asama_no == 0 else 25.0
	alarmda = false
	konusma = 0.0
	bekleyen = false
	sayim = -1.0
	nisanci = -1
	nis_sec = false
	if s.asama_no > 0:
		s.flas_hak += 2
		if paket[3] > 0: patlayici += 1
	if s.asama_no == s.q.floors.size() - 1:
		# Son katta en kalabalık odada elebaşı vardır.
		var en := 0
		for i in 4: if s.noktalar[i].n > s.noktalar[en].n: en = i
		for a in s.kisiler:
			if a.nokta != en: continue
			a.lider = true
			a.can = 26.0
			a.top = 26.0
			break

func giris_degis() -> void:
	var e = s.secili_ekip()
	if e == null: return
	if giris(e) == "kapi":
		if patlayici <= s.ekipler.filter(func(o): return giris(o) == "duvar").size(): return s.soyle("Duvar patlayıcısı kalmadı.")
		e.giris = "duvar"
		s.soyle("%s timi dış duvardan girecek. Odayı önce keşfet, yoksa rehine yaralanabilir." % s.harf(e), 4)
	else:
		e.giris = "kapi"
		s.soyle("%s timi kapıdan girecek." % s.harf(e))
	if e.kapi >= 0: s.odaya(e.kapi)

func yer(e: Dictionary, i: int) -> Vector2:
	var p: Vector2 = s.noktalar[i].p
	return Vector2(signf(p.x) * (DIS if giris(e) == "duvar" else 1.3), p.y)

func nisanci_sec(i: int) -> void:
	nis_sec = false
	if s.noktalar[i].tamam: return s.soyle("Bu oda zaten güvende.")
	nisanci = i
	nis_sn = 3.0
	nis_p = Vector2(signf(s.noktalar[i].p.x) * 18.5, s.noktalar[i].p.y + 1.2)
	s.soyle("Nişancı %s penceresine yerleşiyor." % s.noktalar[i].ad)

func konus() -> void:
	if muzakere <= 0 or konusma > 0: return
	if s.alarm >= 0 or alarmda: return s.soyle("Artık konuşmuyorlar.")
	muzakere -= 1
	konusma = KONUSMA
	Ses.telsiz()
	s.soyle("Müzakereci hatta. Dikkatleri dağınık, şimdi girersen şaşırırlar.", 5)

## İlk emir timleri bekler, ikinci emir yerinde olanlarla hemen girer.
func gir() -> void:
	var b := bekleyenler()
	if b.is_empty(): return s.soyle("Önce bir tim seç ve odaya dokun.")
	var h := b.filter(hazir)
	if h.size() == b.size() or bekleyen and not h.is_empty():
		if sayim < 0:
			sayim = 1.5
			_son_say = 4
		return
	bekleyen = true
	s.soyle("Timler yerini alınca birlikte girilecek. Beklemeden girmek için yeniden bas.", 4)

func adim(dt: float) -> void:
	nis_sn = maxf(0, nis_sn - dt)
	if s.rehine_yarali > sinir(): return s._sonuc(false)
	if bekleyen and sayim < 0 and not bekleyenler().is_empty() and bekleyenler().all(hazir): gir()
	if sayim >= 0:
		sayim -= dt
		var n := ceili(sayim * 2)
		if n < _son_say and n > 0:
			_son_say = n
			Ses.ton(620, 620, .08, .25)
			s.soyle("Giriş %d" % n, 1)
		if sayim < 0:
			bekleyen = false
			s.gir_simdi(bekleyenler().filter(hazir))
	if nisanci >= 0 and nis_sn <= 0: s.noktalar[nisanci].goz = true
	_rehine_yuru(dt)
	if s.alarm >= 0 or alarmda or s.kisiler.is_empty(): return
	if konusma > 0:
		konusma -= dt
		suphe = maxf(0, suphe - 6 * dt)
		if konusma <= 0: _konusma_bitti()
		return
	var ic: int = s.ekipler.filter(func(e): return s.saglam(e).any(func(u): return u.p.y < 2.0)).size()
	suphe += dt * paket[5] * (.6 + ic * 2.0)
	if suphe < 100: return
	alarmda = true
	s.alarm = 0.0
	Ses.ton(300, 700, .4)
	s.soyle("Şüpheliler timleri fark etti! Baskın avantajı gitti, hemen gir.", 5)

func _konusma_bitti() -> void:
	var r: Array = s.isaretler.filter(func(x): return not x.tamam and not x.cikis and x.oda >= 0)
	if r.size() < 2 or randf() > .55: return s.soyle("Görüşme sonuçsuz bitti ama ortam sakinleşti.")
	var x: Dictionary = r.pick_random()
	x.cikis = true
	x.serbest = s.yol(x.p, Vector2(.8, 6.5))
	if not s.noktalar[x.oda].duvar: s._kapi_ac(x.oda)
	x.eski = x.oda
	x.oda = -2                       # odadan çıktı, görünür
	s.noktalar[x.eski].rehine -= 1
	s.soyle("Müzakere sonuç verdi. Bir rehine serbest bırakıldı.", 4)

func _rehine_yuru(dt: float) -> void:
	for x in s.isaretler:
		if x.tamam or not x.has("serbest"): continue
		if x.serbest.is_empty():
			x.tamam = true
			continue
		var f: Vector2 = x.serbest[0] - x.p
		if f.length() < .2: x.serbest.pop_front()
		else: x.p += f.normalized() * minf(f.length(), 2.6 * dt)

## Girişten hemen önce odadaki hazırlıksızlık süresi.
func saskinlik() -> float: return 0.0 if alarmda else (1.5 if konusma > 0 else 0.0)

## Duvar patlatma. Keşfedilmemiş odada duvar dibindeki rehine yaralanır.
func patlat(e: Dictionary, i: int) -> void:
	var n: Dictionary = s.noktalar[i]
	patlayici = maxi(0, patlayici - 1)
	e.giris = "kapi"
	n.duvar = true
	n.sersem += 1.6
	var y := signf(n.p.x)
	var p := Vector2(y * 11.2, n.p.y)
	s.bina_kur()
	s.efekt.namlu(s.efekt.v3(p, .8), Vector3(-y, .3, 0))
	s.efekt.toz(s.efekt.v3(p, .6), Vector3(-y * 4, 1.6, 0), 26, Color(.72, .66, .58, .7), 3.0)
	s.efekt.toz(s.efekt.v3(p, .4), Vector3(y * 2, 1.0, 0), 14, Color(.45, .43, .42, .6), 2.6)
	s.efekt.leke(p, Vector2(3.4, 3.0), 0, 60, Color(.08, .08, .09, .6))
	Ses.gurultu("silah", .9, .12, .9)
	if n.bilinen: return
	var r: Array = s.isaretler.filter(func(x): return x.oda == i and not x.tamam and not x.has("yara"))
	if r.is_empty(): return
	r[0].yara = true
	s.rehine_yarali += 1
	s.soyle("Patlama keşfedilmemiş odadaki bir rehineyi yaraladı.", 4)

## Tim odaya girdiği anda nişancı bir silahlıyı etkisiz bırakır.
func nisanci_ates(i: int) -> void:
	if nisanci != i or nis_sn > 0: return
	for a in s.kisiler:
		if a.nokta != i: continue
		s._ates(nis_p, a.p, false)
		a.can = 0.0 if not a.get("lider", false) else a.can - 9.0
		nis_sn = 9.0
		return
