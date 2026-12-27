class_name Savunma
extends RefCounted
## Bina savunması: büyük şehir haritasında dört sokaktan gelen kalabalığa karşı bir kamu binası korunur.
## Önce hazırlık: araçlar sokaklara yerleştirilir, barikat hatları kurulur, çevik hattı dizilir.
## Sonra dalgalar gelir. Kalabalık barikatı zorlar, hattı iter; son dalgalar en zayıf sokağı seçer.
## Binanın kapısına ulaşanlar kapıyı zorlar. Kapı kırılırsa görev kaybedilir.

const GEN := 7.0                # sokak yarı genişliği
const MEYDAN := Rect2(-34, -26, 68, 52)
const BINA := Rect2(-13.5, -25.5, 27, 14.5)
const KAPI := Vector2(0, -7.0)
## Yürünebilen yollar: dört ana sokak, güneydeki ikmal yolu ve sokakları birbirine bağlayan çevre yolu
const YOLLAR := [MEYDAN, Rect2(-106, -7, 80, 14), Rect2(26, -7, 80, 14), Rect2(-34, -120, 14, 100), Rect2(20, -120, 14, 100), Rect2(-7, 20, 14, 62),
	Rect2(-106, -79, 212, 14), Rect2(-82, -79, 14, 79), Rect2(68, -79, 14, 79)]
## yon: tehdidin geldiği yön. agiz: polis hattının yeri. yol: kalabalığın izlediği hat.
const SOKAK := {
	"A": {"ad": "Çarşı Caddesi", "yon": Vector2(-1, 0), "agiz": Vector2(-38, 0), "yol": [Vector2(-90, 0), Vector2(-34, 0), Vector2(-15, -3)]},
	"B": {"ad": "İstasyon Caddesi", "yon": Vector2(1, 0), "agiz": Vector2(38, 0), "yol": [Vector2(90, 0), Vector2(34, 0), Vector2(15, -3)]},
	"C": {"ad": "Hisar Bulvarı", "yon": Vector2(0, -1), "agiz": Vector2(-27, -30), "yol": [Vector2(-27, -82), Vector2(-27, -24), Vector2(-18, -6)]},
	"D": {"ad": "Liman Bulvarı", "yon": Vector2(0, -1), "agiz": Vector2(27, -30), "yol": [Vector2(27, -82), Vector2(27, -24), Vector2(18, -6)]}}
const YAPI := {"belediye": ["BELEDİYE", "Belediye binası"], "adliye": ["ADLİYE SARAYI", "Adliye"], "hastane": ["DEVLET HASTANESİ", "Hastane"], "kaymakam": ["KAYMAKAMLIK", "Kaymakamlık"]}
const HAT := 11                 # bir sıradaki görevli
const CAN := 24.0

var s                           # Saha
var o: Dictionary               # ihbardaki "savun" bilgisi
var harfler := []               # bu görevde açık sokaklar
var dalga := -1
var ara := 0.0
var kapi := 100.0
var hazirlik := 45.0
var barikat := 0                # kurulan hat sayısı
var _sure := 0.0
var _bitti := 0.0
var _kap_uyari := 0.0
var _izg := {}
var _grup := {}                 # "dalga+sokak" -> [baştaki kişi, sokak]
var _bayrak := []

func _init(saha, q: Dictionary) -> void:
	s = saha
	o = q.savun

func ad() -> String: return YAPI[o.yapi][1]
func say() -> int: return o.dalga.size()

func kur() -> void:
	hazirlik = o.get("hazirlik", 45)
	s.noktalar.clear()
	for d in o.dalga: for h in d.yol: if not h in harfler: harfler.append(h)
	harfler.sort()
	for h in harfler: s.noktalar.append({"ad": h + " · " + SOKAK[h].ad, "p": SOKAK[h].agiz, "n": 0, "tamam": false, "harf": h, "tur": 1, "turlar": 1, "sonra": 0.0})
	s.bariyer_hak = o.get("barikat", 4)
	s.limit = hazirlik + say() * 100.0 + 60.0
	s.gerginlik = 60.0
	s._merkez = KAPI
	s.sef = Vector2(0, -3)
	if s.satir.yontem == "": s.satir.yontem = "baton"
	_topla(0)
	s.toplam = 0
	for d in o.dalga: s.toplam += int(d.n)


# --- Alan --------------------------------------------------------------------

## Yürünebilir mi? pay: kenardan bırakılan boşluk.
static func acik(p: Vector2, pay := .5) -> bool:
	if BINA.grow(pay).has_point(p): return false
	for r in YOLLAR: if r.grow(-pay).has_point(p): return true
	return false

static func cek(p: Vector2, pay := .5) -> Vector2:
	if acik(p, pay): return p
	if BINA.grow(pay).has_point(p):
		# Binanın en yakın kenarına çıkar.
		var b := BINA.grow(pay + .01)
		var l := [Vector2(b.position.x, p.y), Vector2(b.end.x, p.y), Vector2(p.x, b.end.y)]
		l.sort_custom(func(x, y): return x.distance_to(p) < y.distance_to(p))
		return l[0]
	var en := p
	var d := 1e9
	for r in YOLLAR:
		var k: Rect2 = r.grow(-pay)
		var c := p.clamp(k.position, k.end)
		if c.distance_to(p) < d and not BINA.has_point(c):
			d = c.distance_to(p)
			en = c
	return en

## Bu yer hangi sokakta? Meydandaysa boş döner.
static func sokagi(p: Vector2) -> String:
	if p.x < -34: return "A"
	if p.x > 34: return "B"
	if p.y < -26: return "C" if p.x < 0 else "D"
	return ""

## Bu yerdeki hattın bakacağı yön: sokakta sokak boyunca dışarı, meydanda en yakın sokak ağzına.
static func cephe(p: Vector2) -> Vector2:
	var h := sokagi(p)
	if h != "": return SOKAK[h].yon
	if absf(p.x) > 12 and p.y < -8: return Vector2(0, -1)
	if absf(p.x) > 12: return Vector2(signf(p.x), 0)
	return Vector2(0, -1) if p.y > 4 else Vector2(0, 1)

static func donus(yon: Vector2) -> float: return yon.angle() + PI / 2

## Yol ızgarası: sokaklar açık, gerisi kapalı.
static func izgara(g: AStarGrid2D, pay: float) -> void:
	g.fill_solid_region(g.region, true)
	for r in YOLLAR:
		var k: Rect2 = r.grow(-pay)
		g.fill_solid_region(Rect2i(Vector2i(k.position.ceil()), Vector2i((k.end.floor() - k.position.ceil()) + Vector2.ONE)), false)
	var b := BINA.grow(pay)
	g.fill_solid_region(Rect2i(Vector2i(b.position.floor()), Vector2i(b.size.ceil()) + Vector2i.ONE), true)


# --- Yerleşim ----------------------------------------------------------------

func yer_uygun(tip: int, p: Vector2, aci: float, haric) -> bool:
	var z: PackedVector2Array = s._iz(p, aci, s._olcu(tip), .2)
	for k in z: if not acik(k, .1): return false
	if BINA.grow(1.0).intersects(Rect2(p - Vector2(2, 2), Vector2(4, 4))): return false
	for a in s.araclar:
		if a.hava or is_same(a, haric): continue
		if not Geometry2D.intersect_polygons(z, s.iz(a, .3)).is_empty(): return false
	return true

## Gelen araç meydanın güneyinde sıraya girer.
func park(tip: int, haric) -> Array:
	for z in [16.0, 21.8]:
		for i in 11:
			var x := (1 if i % 2 else -1) * ((i + 1) / 2) * 5.0
			for t in [0.0, 2.4]:
				var p := Vector2(x + t, z)
				if yer_uygun(tip, p, 0.0, haric): return [p, 0.0]
	return [Vector2(3.4, 34.0), 0.0]

## Sokakta boş araç yeri: önce hattın hemen arkası, sonra geriye doğru.
func sokak_yeri(tip: int, h: String, haric) -> Array:
	var y: Vector2 = SOKAK[h].yon
	var yan := y.orthogonal()
	var aci: float = s._yone(y)
	var L: float = s._olcu(tip).y
	for j in 5:
		for x in [-3.3, 3.3, 0.0]:
			var p: Vector2 = SOKAK[h].agiz - y * (4.6 + L * .5 + j * 4.0) + yan * x
			if yer_uygun(tip, p, aci, haric): return [p, aci]
	return []

## Parmakla bırakılan araç: o yerin cephesine döner, doluysa en yakın boş yere kayar.
func birakilan(tip: int, p: Vector2, haric) -> Array:
	var h := cek(p, s._olcu(tip).x * .5 + .3)
	var aci: float = s._yone(cephe(h))
	for i in 10:
		for j in (1 if i == 0 else 12):
			var q := h + Vector2.from_angle(TAU * j / 12.0) * i * .9
			if yer_uygun(tip, q, aci, haric): return [q, aci]
	return []

func arac_yolla(a: Dictionary, i: int) -> void:
	if a.hava or i < 0 or i >= s.noktalar.size(): return
	var h: String = s.noktalar[i].harf
	var y := sokak_yeri(a.tip, h, a)
	if y.is_empty():
		s.soyle("%s sokağında yer kalmadı." % h)
		return
	s.yerlestir(a, y[0], y[1])
	s.soyle("%s %s sokağına geçiyor." % [Oyun.veri.arac[a.tip], h])

## Tehdit altındaki sokaklar: süren ya da sıradaki dalganın yolları.
func tehdit() -> Array:
	var l := []
	for a in s.kisiler: if a.git == 0 and a.has("sok") and not a.sok in l: l.append(a.sok)
	if l.is_empty(): l = harfler.duplicate()
	l.sort()
	return l

## Sokağın gücü: görevli, araç ve ayakta barikat.
func guc(h: String) -> float:
	var g := 0.0
	var m: Vector2 = SOKAK[h].agiz
	for e in s.ekipler:
		if e.p.distance_to(m) < 15: g += s.saglam(e).size() * (1.0 if e.tip in Saha.KALKANLI else .7)
	for a in s.araclar: if not a.hava and a.hp.distance_to(m) < 22: g += 9.0 if a.tip == 1 else (6.0 if a.tip in Araclar.TARET else 2.0)
	for d in s.duvarlar: if d.can > 0 and d.p.distance_to(m) < 16: g += 1.6
	return g

func _zayif(l: Array) -> String:
	var en: String = l[0]
	for h in l: if guc(h) < guc(en): en = h
	return en

func _nokta(h: String) -> int:
	for i in s.noktalar.size(): if s.noktalar[i].harf == h: return i
	return 0

## Ekip sokağın ağzında hat kurar. Kalkanlılar önde, diğerleri arkada.
func tut(e: Dictionary, i: int) -> void:
	if i < 0 or i >= s.noktalar.size(): return
	var h: String = s.noktalar[i].harf
	var on: bool = e.tip in Saha.KALKANLI
	var k := 0
	var sira := 0
	for x in s.ekipler:
		if is_same(x, e) or x.nokta != i or s.saglam(x).is_empty(): continue
		if (x.tip in Saha.KALKANLI) == on: k += 1
		if x.tip in Saha.KALKANLI: sira += 1
	if not on: k += sira
	e.nokta = i
	e.izin = true
	e.mod = ""
	e.is = null
	e.erase("bosta")
	s._diz(e, SOKAK[h].agiz - SOKAK[h].yon * k * 1.7)
	s.baslat()

## Araçtan inen ekip: aracı bir sokaktaysa orayı tutar, değilse en zayıf sokağa gider.
func yerles(e: Dictionary) -> void:
	if s.geride(e): return
	e.izin = true
	var h := sokagi(e.kaynak.hp) if e.kaynak != null else ""
	if h == "" or not h in harfler: h = _zayif(tehdit())
	if e.tip == "medic": return s.ekip_yuru(e, Vector2(4, 2))
	tut(e, _nokta(h))

## Tek düğme: ekipleri ve boştaki araçları tehdit altındaki sokaklara paylaştırır.
func hat_kur() -> void:
	s._hat_dalga = s.hat_dalgasi()
	var t := tehdit()
	var l: Array = s.ekipler.filter(func(e): return not s.saglam(e).is_empty() and not s.geride(e) and e.tip != "medic")
	for e in l:
		e.nokta = -1
		e.p = Vector2(0, 60)
	l.sort_custom(func(a, b): return s.saglam(a).size() * (1.5 if a.tip in Saha.KALKANLI else 1.0) > s.saglam(b).size() * (1.5 if b.tip in Saha.KALKANLI else 1.0))
	# Kapıya sızan varsa en yakın ekip önce kapıyı temizler.
	var sizan: Array = s.kisiler.filter(func(x): return x.git == 0 and not x.has("bekle") and x.p.distance_to(KAPI) < 15)
	if not sizan.is_empty() and not l.is_empty():
		var en: Dictionary = l[0]
		for e in l: if s.saglam(e)[0].p.distance_to(KAPI) < s.saglam(en)[0].p.distance_to(KAPI): en = e
		s.ekip_yuru(en, cek(sizan[0].p + Vector2(0, .8)))
		if l.size() > 1: l.erase(en)
	for e in l: tut(e, _nokta(_az_yuk(t, true)))
	# Kapalı kalan sokağa, boşta duran ya da ikinci olan TOMA kaydırılır.
	for h in t:
		var su_: Array = s.araclar.filter(func(a): return a.tip in [1, 37] and a.get("indi", false))
		if su_.any(func(a): return sokagi(a.hp) == h): continue
		for a in su_:
			var y := sokagi(a.hp)
			if y in t and su_.filter(func(b): return sokagi(b.hp) == y).size() < 2: continue
			arac_yolla(a, _nokta(h))
			break
	s.soyle("Hat kuruldu: %s." % ", ".join(t))
	Ses.telsiz()

## Kalabalığa göre en az görevli düşen sokak.
func _az_yuk(t: Array, kisi: bool) -> String:
	var en: String = t[0]
	var m := 1e9
	for h in t:
		var i := _nokta(h)
		var n := .5
		if kisi: for e in s.ekipler: if e.nokta == i: n += s.saglam(e).size()
		else: for a in s.araclar: if not a.hava and sokagi(a.hp) == h: n += 3.0 if a.tip == 1 else 1.0
		n /= maxf(4.0, s.kisiler.filter(func(a): return a.get("sok", "") == h).size())
		if n < m:
			m = n
			en = h
	return en

func otomatik() -> void:
	var l: Array = s.araclar.filter(func(a): return not a.hava)
	for a in l: a.hp = Vector2(0, 500 + 20 * a.sira)
	l.sort_custom(func(a, b): return int(a.tip == 1) * 2 + int(a.tip in Araclar.TARET) > int(b.tip == 1) * 2 + int(b.tip in Araclar.TARET))
	var t := tehdit()
	for a in l:
		var y := sokak_yeri(a.tip, _az_yuk(t, false), a) if a.tip in Araclar.TARET or a.tip in [1, 3, 40] else []
		if y.is_empty(): y = park(a.tip, a)
		a.hp = y[0]
		a.ha = y[1]
	for a in l: a.yol = s._park_yolu(a, a.p)

## Bir dokunuş bir hat kurar: sokakta boydan boya, meydanda kalabalığa dönük.
func bariyer_kur(p: Vector2) -> bool:
	if s.bariyer_hak <= 0: return false
	if not acik(p, .2):
		s.soyle("Barikat yola ya da meydana kurulur.")
		return false
	var h := sokagi(p)
	var y := cephe(p)
	var yan := y.orthogonal()
	if h != "":
		var m: Vector2 = SOKAK[h].agiz
		p = m + y * (p - m).dot(y)
	if s.duvarlar.any(func(d): return d.can > 0 and absf((d.p - p).dot(y)) < 1.4 and absf((d.p - p).dot(yan)) < 5):
		s.soyle("Burada zaten barikat var.")
		return false
	for i in 3: s._duvar(p + yan * (i - 1) * 4.7, 110.0 * _kolay(), -donus(y), Modeller.bariyer(), 2.35)
	s.bariyer_hak -= 1
	barikat += 1
	return true

func _kolay() -> float: return Oyun.pay_zor()


# --- Dalgalar ----------------------------------------------------------------

## Sokak etiketi: yeri, yazısı, rengi.
func etiket(i: int) -> Array:
	var h: String = s.noktalar[i].harf
	var n: int = s.kisiler.filter(func(a): return a.git == 0 and a.get("sok", "") == h).size()
	var g := 0
	for e in s.ekipler: if e.nokta == i: g += s.saglam(e).size()
	var y: String = "%s · %s" % [h, SOKAK[h].ad if hazirlik > 0 else "%d görevli" % g]
	if n > 0: y += " · %d kişi" % n
	return [SOKAK[h].agiz - SOKAK[h].yon * 2.0, y, Color("33506b") if n == 0 else (Color("b7791a") if g * 2 >= n else Color("bf3543"))]

## Dalga sokağın başında toplanır; başlayana kadar slogan atar.
func _topla(i: int) -> void:
	var d: Dictionary = o.dalga[i]
	var l := []
	for h in d.yol: l.append(h)
	var zayif := ""
	if d.get("zayif", false) and i > 0:
		zayif = _zayif(harfler)
		if not zayif in l: l.append(zayif)
	var pay := {}
	var n: int = d.n
	for j in n:
		var h: String = zayif if zayif != "" and j % 5 < 2 else l[j % l.size()]
		var r: int = pay.get(h, 0)
		pay[h] = r + 1
		var y: Vector2 = SOKAK[h].yon
		var ofs := ((r * 5) % 9 - 4) * 1.32 + randf_range(-.3, .3)
		var bas: Vector2 = SOKAK[h].yol[0]
		var a: Dictionary = s._kisi(cek(bas + y * ((r / 9) * 1.25 + randf_range(-.4, .4)) + y.orthogonal() * ofs, .6), CAN * (1.0 + .06 * i) / _kolay(), _nokta(h))
		a.sok = h
		a.dal = i
		a.ofs = ofs
		a.bekle = true
		a.h = randf_range(1.35, 1.75)
		a.ev = a.p
		a.yon = s._yone(-y)
		a.yol = []
		for k in range(1, SOKAK[h].yol.size()):
			var q: Vector2 = SOKAK[h].yol[k]
			a.yol.append(q + (y.orthogonal() * ofs if k == 1 else Vector2(0, ofs * .5)))
		a.yol.append(KAPI + Vector2(ofs * 1.5, randf_range(-1.6, .4)))
		if r == 4:
			a.elebasi = true
			a.can *= 1.5
			a.top = a.can
	for h in pay: _grup["%d%s" % [i, h]] = [pay[h], h]
	if zayif != "": s.soyle("Kalabalık zayıf noktayı gördü: %s sokağına yöneliyor." % zayif, 5)

func yollar(i: int) -> String:
	var l := []
	for g in _grup: if g.begins_with(str(i)) and not _grup[g][1] in l: l.append(_grup[g][1])
	return " ve ".join(l) if l.size() < 3 else ", ".join(l)

func _saldir() -> void:
	dalga += 1
	ara = 0.0
	_sure = 0.0
	for a in s.kisiler: if a.get("dal", -1) == dalga: a.erase("bekle")
	s.soyle("%d. dalga geliyor · %s sokağı" % [dalga + 1, yollar(dalga)], 5)
	Ses.telsiz()
	Ses.gurultu("cop", .3, .4, .4)

func hazirim() -> void: hazirlik = minf(hazirlik, 1.0)

## Kalan sayısı için yazılı durum.
func durum() -> String:
	if hazirlik > 0: return "Hazırlık · kalabalık %s sokağında toplanıyor" % yollar(0)
	var n: int = s.kisiler.filter(func(a): return a.git == 0 and not a.has("bekle")).size()
	return "Dalga %d / %d · %s" % [dalga + 1, say(), "%d sn sonra %s" % [ceili(ara), yollar(dalga + 1)] if ara > 0 else "%d kişi" % n]


# --- Kural -------------------------------------------------------------------

## Her karede: kalabalık yürür, itilince geriler, kapıya varınca zorlar.
func yuru(a: Dictionary, dt: float) -> void:
	a.blok = maxf(0, a.blok - dt)
	if s.dovus.yerde(a):
		a.hareket = false
		return
	if a.has("bekle"):
		a.p = a.p.lerp(a.ev + Vector2(.25 * cos(s._zaman * 2.2 + a.no), .2 * sin(s._zaman * 1.7 + a.no)), minf(1, dt * 3))
		a.hareket = false
		return
	a.gel = true
	if a.yol.is_empty():
		a.hareket = false
		a.yon = 0.0
		if a.it > 0: a.p = cek(a.p + Vector2(0, dt * 1.5), .6)
		elif a.p.y > KAPI.y + 1.0: a.yol = [KAPI + Vector2(a.ofs * 1.5, randf_range(-1.6, .4))]
		return
	var f: Vector2 = a.yol[0] - a.p
	var d := f.length()
	a.ev = a.yol[0]
	if d < .6:
		a.yol.pop_front()
		return
	var hz: float = a.h * a.get("kos", 1.0)
	if a.it > 0: hz = -.55
	elif a.blok > 0: hz = 0.0
	a.hareket = absf(hz) > .1
	a.p = cek(a.p + f / d * hz * dt, .6)
	a.yon = s._yone(f)

func adim(dt: float, polis: Array) -> void:
	if hazirlik > 0:
		hazirlik -= dt
		if hazirlik <= 0: _saldir()
	elif ara > 0:
		ara -= dt
		if ara <= 0: _saldir()
	else: _sure += dt
	_carpis(dt, polis)
	_kapi(dt)
	_sonlar()
	if s.asama == "son": return
	if dalga < 0 or ara > 0: return
	var kalan: int = s.kisiler.filter(func(a): return a.git == 0).size()
	if dalga + 1 < say():
		if kalan == 0 or _sure > 85:
			_topla(dalga + 1)
			ara = 14.0
			if kalan == 0: s.soyle("Dalga kırıldı. Sıradaki %s sokağından geliyor." % yollar(dalga + 1), 5)
	elif kalan == 0 and not s.bicak.aktif():
		_bitti += dt
		if _bitti > 1.6: s._sonuc(true)

func _carpis(dt: float, polis: Array) -> void:
	# Kalabalık birbirinin içinden geçmez: bir metrelik gözlere ayrılır.
	_izg.clear()
	for a in s.kisiler:
		if a.git != 0: continue
		var c := Vector2i(a.p.floor())
		if not _izg.has(c): _izg[c] = []
		_izg[c].append(a)
	for a in s.kisiler:
		if a.git != 0 or a.has("bekle"): continue
		var c := Vector2i(a.p.floor())
		var it := Vector2.ZERO
		var on := false
		var ile: Vector2 = Vector2(-sin(a.yon), -cos(a.yon))
		for x in range(-1, 2):
			for y in range(-1, 2):
				for b in _izg.get(c + Vector2i(x, y), []):
					if is_same(a, b): continue
					var f: Vector2 = a.p - b.p
					var d := f.length()
					if d < .72: it += (f / maxf(d, .05)) * (.72 - d)
					if d < .95 and b.blok > 0 and f.dot(ile) < -.45: on = true
		if on: a.blok = maxf(a.blok, .12)      # öndeki durduysa arkadaki de durur
		a.p = cek(a.p + it.limit_length(.25), .6)
	var g: float = s.beceri()
	for x in polis:
		var u: Dictionary = x[0]
		if u.tutsak != null: continue
		var c := Vector2i(u.p.floor())
		var en = null
		var m := 1.75
		for i in range(-2, 3):
			for j in range(-2, 3):
				for a in _izg.get(c + Vector2i(i, j), []):
					var d: float = a.p.distance_to(u.p)
					if d < 1.35: 
						a.blok = maxf(a.blok, .2)
						# Hattı zorlayan kişi görevliye vurur.
						if a.it <= 0 and randf() < dt * .42: a.istek = true
						if a.get("istek", false) and s.dovus_halk(a, x, s._vur.bind(u, x[1], 15.0 / _kolay())): a.istek = false
					if d < m:
						m = d
						en = a
		if en == null: continue
		var k: bool = s._kalkanli(x[1])
		s.dovus_polis(x, en)
		var sert: bool = s.satir.yontem == "baton" or x[1].don == "cop"
		en.can -= dt * (1.7 if k else 2.3) * (1.35 if sert else .8) * g
		if k and randf() < dt * .5:
			en.itme = (en.itme + (en.p - u.p).normalized() * .5).limit_length(1.2)
			en.it = maxf(en.it, .35)

func _kapi(dt: float) -> void:
	var n := 0
	for a in s.kisiler:
		if a.git != 0 or a.has("bekle") or absf(a.p.x) > 11 or a.p.y > KAPI.y + 1.2 or a.it > 0: continue
		if a.yol.is_empty() or a.yol.size() == 1:
			n += 1
			if a.p.y < KAPI.y + .6: a.zorla = s._zaman + .3
	_kap_uyari -= dt
	if n == 0: return
	kapi = maxf(0, kapi - dt * .42 * minf(n, 14) / _kolay())
	if _kap_uyari <= 0:
		_kap_uyari = 6.0
		s.soyle("Kalabalık kapıda! Ekip gönder." if kapi > 40 else "Kapı kırılmak üzere!", 4)
		Ses.gurultu("cop", .3, .3, .6)
	if kapi <= 0:
		s.neden = "%s ele geçirildi. Kalabalık kapıyı kırıp içeri girdi." % ad()
		s._sonuc(false)

## Direnci biten kaçar. Bir grubun üçte ikisi dağılınca kalanı da geri çekilir.
func _sonlar() -> void:
	var sag := {}
	for a in s.kisiler: if a.git == 0 and a.can > 0 and a.has("dal"): sag["%d%s" % [a.dal, a.sok]] = sag.get("%d%s" % [a.dal, a.sok], 0) + 1
	var kir := {}
	for g in sag:
		if _grup.has(g) and _grup[g][0] >= 6 and sag[g] <= _grup[g][0] * .3 and not _grup[g].size() > 2:
			kir[g] = true
			_grup[g].append(true)
			s.soyle("%s sokağındaki kalabalık geri çekiliyor." % _grup[g][1], 4)
	var kalan := []
	for a in s.kisiler:
		if a.git != 0 or not a.has("sok"):
			if a.can > 0: kalan.append(a)
			continue
		if a.can > 0 and not (kir.has("%d%s" % [a.dal, a.sok]) and a.p.distance_to(KAPI) > 14):
			kalan.append(a)
			continue
		s.cozulen += 1
		_kac(a)
	s.kisiler = kalan

func _kac(a: Dictionary) -> void:
	if a.can <= 0 and s.gozalti.hep and a.no % 2 == 0: return s._ayril(a)
	if s.sahne.size() > 130: return
	var y := []
	var l: Array = SOKAK[a.sok].yol
	for k in range(l.size() - 1, 0, -1): if (l[k] - l[0]).length() < a.p.distance_to(l[0]) - 2: y.append(l[k] + SOKAK[a.sok].yon.orthogonal() * a.ofs)
	y.append(cek(l[0] + SOKAK[a.sok].yon * 14 + SOKAK[a.sok].yon.orthogonal() * a.ofs, .6))
	s.sahne.append({"p": a.p, "yon": a.yon, "no": a.no, "ey": Modeller.YURU, "yol": y, "hiz": randf_range(3.8, 4.8), "sn": randf_range(7, 11), "silah": false, "tut": false, "gor": s._gor(a), "_v": a.get("_v")})

## TOMA suyu: önündeki dar koniyi sırılsıklam edip geri sürer. Tank boşalınca dolmasını bekler.
func su(a: Dictionary, dt: float) -> bool:
	a.depo = a.get("depo", 100.0)
	var h = a.get("su_kim")
	if h == null or h.can <= 0 or h.git != 0 or h.p.distance_to(a.p) > 24 or not h in s.kisiler or randf() < dt * .5:
		h = null
		var en := 23.0
		for x in s.kisiler:
			if x.git != 0 or x.has("bekle"): continue
			var d: float = x.p.distance_to(a.p)
			if d < en and d > 3.0:
				en = d
				h = x
	if h == null or a.get("dolum", false):
		a.depo = minf(100, a.depo + dt * 3.4)
		if a.depo > 45: a.dolum = false
		return true
	a.su_kim = h
	# Aralıklı atış: su kesilince kalabalık yeniden yüklenir.
	a.vur = a.get("vur", 0.0) + dt
	if a.vur > 7.0: a.vur = 0.0
	if a.vur > 3.8: return true
	a.su_sn = .5
	if a.get("su_hiz", not a.has("g")):
		a.depo -= dt * 5.0
		if a.depo <= 0:
			a.dolum = true
			s.soyle("TOMA'nın suyu bitti, tank doluyor.")
		var y: Vector2 = (h.p - a.p).normalized()
		for x in s.kisiler:
			if x.git != 0: continue
			var f: Vector2 = x.p - a.p
			var d := f.length()
			if d > 24 or absf(y.angle_to(f)) > .1 + 1.1 / maxf(d, 3.0): continue
			x.can -= dt * 4.2 / (1.0 + d * .02)
			x.it = maxf(x.it, .45)
			x.et = "su"
			x.et_sn = .9
			x.itme = (x.itme + y * dt * 3.0).limit_length(1.4)
			x.p = cek(x.p + y * dt * 1.0, .6)
		a.bek -= dt
		if a.bek <= 0:
			a.bek = 2.2
			Ses.gurultu("su", 2.3, .7, .2)
	return true


# --- Şehir -------------------------------------------------------------------

func zemin(b, kar: bool) -> void:
	var yol := Doga.renk("6a6c6e", Doga.ASFALT) if not kar else Doga.renk("8b969e", Doga.ASFALT)
	var kal := Doga.renk("a19c92" if not kar else "cfdbe3", Doga.KILIT)
	var boya := Doga.renk("d8d7cd", Doga.BOYA)
	b.kutu(0, -.3, -20, 330, .2, 380, Doga.renk("77775a", Doga.CIM) if not kar else Color("b9c8d2"))
	b.kutu(0, -.12, -20, 236, .1, 300, kal)
	for r in YOLLAR.slice(1): Sehir.yer(b, r.get_center().x, r.get_center().y, r.size.x, r.size.y, -.008, yol)
	Sehir.yer(b, 0, 110, 14, 70, -.008, yol)
	# kaldırım şeritleri ve orta çizgi
	for r in YOLLAR.slice(1):
		var yatay: bool = r.size.x > r.size.y
		var c: Vector2 = r.get_center()
		var L: float = (r.size.x if yatay else r.size.y)
		for i in int(L / 5.0):
			var t := -L * .5 + 2.5 + i * 5.0
			var p := c + (Vector2(t, 0) if yatay else Vector2(0, t))
			if MEYDAN.grow(2).has_point(p): continue
			var kes := 0
			for q in YOLLAR.slice(1): if q.grow(1).has_point(p): kes += 1
			if kes > 1: continue
			b.kutu(p.x, -.006, p.y, 2.2 if yatay else .16, .016, .16 if yatay else 2.2, boya)
			for k in [-1, 1]:
				var u := p + (Vector2(0, k * 5.9) if yatay else Vector2(k * 5.9, 0))
				b.kutu(u.x, -.006, u.y, 5.0 if yatay else 2.2, .02, 2.2 if yatay else 5.0, kal)
				var v := p + (Vector2(0, k * 4.75) if yatay else Vector2(k * 4.75, 0))
				b.kutu(v.x, -.004, v.y, 5.0 if yatay else .18, .03, .18 if yatay else 5.0, Color("c9cdd0"))
	# meydan taşları
	var t0 := Doga.renk("a39b8e" if not kar else "bcc7ce", Doga.PLAK)
	var t1 := Doga.renk("7f776b" if not kar else "a5b1b9", Doga.TAS)
	Sehir.yer(b, 0, 0, 68, 52, .004, t0)
	for i in 7: Sehir.yer(b, -30 + i * 10, 0, .7, 52, .008, t1)
	for i in 6: Sehir.yer(b, 0, -25 + i * 10, 68, .7, .01, t1)
	for k in [-1, 1]:
		Sehir.yer(b, k * 25, -10, 9.3, 9.3, .009, Doga.renk("8f7565" if not kar else "a9a3a0", Doga.KILIT))
		Sehir.yer(b, k * 25, 20, 9.3, 9.3, .009, Doga.renk("8f7565" if not kar else "a9a3a0", Doga.KILIT))
	Sehir.yer(b, 0, -1.5, 12, 11, .013, Doga.renk("96604f" if not kar else "a98b86", Doga.KILIT))
	for x in [-6, 6]: Sehir.yer(b, x, -1.5, .4, 11, .016, Doga.renk("d2c3a4", Doga.TAS))
	var go := Vector2(0, 11.5)
	Mekan._daire(b, go, 6.6, t1, .014)
	Mekan._daire(b, go, 6.1, Doga.renk("9c9486" if not kar else "b3bdc3", Doga.PARKE), .017)
	Mekan._daire(b, go, 2.6, t1, .02)
	Mekan._daire(b, go, 2.2, Doga.renk("96604f" if not kar else "a98b86", Doga.PARKE), .023)
	# sokak ağızlarında yaya geçidi
	for i in 10:
		for k in [-1, 1]:
			Sehir.yer(b, k * 35.6, -5.4 + i * 1.2, 2.2, .62, .012, boya)
			Sehir.yer(b, k * 27.0 - 5.4 + i * 1.2, -27.6, .62, 2.2, .012, boya)
		Sehir.yer(b, -5.4 + i * 1.2, 27.6, .62, 2.2, .012, boya)

func binalar(ekle: Callable, gece: bool, kar: bool) -> void:
	var bir := Vector3.ONE
	var no := [3]
	var bina := func(p: Vector2, aci: float, uzak := false):
		no[0] += 5
		if kar and no[0] % 3 != 0: ekle.call(Sehir.koyevi(no[0], gece, true), p, aci, bir)
		else:
			ekle.call(Sehir.bina(no[0], gece, kar, true, uzak), p, aci, bir)
			if not uzak: s.halk.bina(no[0], p, aci, true)
	var agac := func(p: Vector2, u := false): ekle.call(Modeller.agac(true) if kar else Doga.agac(int(p.x * 3 + p.y) & 7, u), p, p.x * 1.7, bir * (.95 + .1 * (int(absf(p.x + p.y)) % 4)))
	for k in [-1.0, 1.0]:
		# A ve B: kuzey cephesi yüksek, güneyi alçak dükkânlar (sokağı kapatmasın)
		for i in 7: bina.call(Vector2(k * (42.6 + i * 8.7), -11.6), 0.0, i > 4)
		for i in 7:
			if i % 3 == 2: for j in 3: agac.call(Vector2(k * (39 + i * 8.7 + j * 2.6), 9.6))
			else: ekle.call(_dukkan(int(i + k + 1)), Vector2(k * (41.6 + i * 8.7), 10.6), 0, bir)
		for i in 6: bina.call(Vector2(k * (44 + i * 9.6), 27.0 + (i % 2) * 2.0), 0.0, true)
		# C ve D: iki yanda apartmanlar
		for i in 5:
			bina.call(Vector2(k * 38.3, -21.4 - i * 8.7), -k * PI / 2, false)
			bina.call(Vector2(k * 15.8, -35.4 - i * 8.0 + (2.0 if i > 2 else 0.0)), k * PI / 2, false) if i < 4 else null
		for i in 4:
			bina.call(Vector2(k * 38.3, -84.5 - i * 8.7), -k * PI / 2, true)
			bina.call(Vector2(k * 15.8, -84.5 - i * 8.7), k * PI / 2, true)
		# çevre yolunun dışı
		for i in 8: bina.call(Vector2(k * 86.6, -12.0 - i * 8.7), -k * PI / 2, true)
		for i in 4: bina.call(Vector2(k * (46.6 + i * 9.4), -83.8), 0.0, true)
		for i in 4: bina.call(Vector2(k * (47 + i * 8.7), -60.0), PI, true)
		# avlular ve meydanın güneyi
		for i in 9: agac.call(Vector2(k * (47 + (i % 3) * 6.2), -22.0 - (i / 3) * 11), true)
		for i in 5:
			agac.call(Vector2(k * (10.5 + i * 5.0), 28.4))
			ekle.call(Sehir.bank(), Vector2(k * (12.6 + i * 5.0), 27.2), PI, bir)
		for i in 3: bina.call(Vector2(k * (12.8 + i * 9.2), 45.0), 0.0, true)
		for i in 3: ekle.call(_dukkan(i + 2), Vector2(k * (13.4 + i * 8.7), 33.6), 0, bir)
		# bayrak direkleri, lambalar, saksılar
		for i in 3: _direk(Vector2(k * (15.6 + i * 2.2), -9.6), i == 0)
		for z in [-24.0, 12.0]: _lamba(ekle, Vector2(k * 33.4, z + 1.0), -k * PI / 2, gece)
		for i in 4: _lamba(ekle, Vector2(k * (44 + i * 15), 6.6), PI, gece)
		for i in 4: _lamba(ekle, Vector2(k * 33.6, -34 - i * 14), -k * PI / 2, gece)
		for i in 3: ekle.call(Sehir.saksi(), Vector2(k * (10 + i * 1.7), -9.2 + i * .2), 0, bir)
		for i in 3: ekle.call(Modeller.arac(93 + i), Vector2(k * 72.4, -20.0 - i * 13), 0, bir)
		for i in [3]: ekle.call(Doga.trafikte(i * 3 + 1), Vector2(k * 4.9, 38.0 + i * 8), 0.0 if k < 0 else PI, bir)
	for i in 8: agac.call(Vector2(-7.5 + (i % 4) * 5, -32 - (i / 4) * 9), true)
	for i in 4: bina.call(Vector2(-13 + i * 8.7, -57.5), PI, true)
	for i in 3: bina.call(Vector2(-8.7 + i * 8.7, -84.0), 0.0, true)
	for i in 4: bina.call(Vector2(-8.7 * 1.5 + i * 8.7, -118.0), 0.0, true)
	Esya.avlu(ekle, gece, kar)
	_yapi(gece, kar)

func _lamba(ekle: Callable, p: Vector2, aci: float, gece: bool) -> void:
	ekle.call(Sehir.lamba(gece), p, aci, Vector3.ONE)
	if gece: ekle.call(Sehir.lamba_havuzu(), p + Vector2(sin(aci), cos(aci)) * 1.2, 0, Vector3.ONE)

func _direk(p: Vector2, buyuk: bool) -> void:
	var b := Modeller.Kurucu.new()
	var y := 8.4 if buyuk else 7.0
	b.kutu(0, 0, 0, .7, .3, .7, Color("b9b4aa"))
	b.kutu(0, .3, 0, .11, y, .11, Color("dfe5ea"), .6)
	b.koni(0, y + .3, 0, .12, .22, Color("e0b83a"), 6)
	for i in 5: b.kutu(.3 + i * .36, y - 1.15 + sin(i * 1.4) * .05, .07 * sin(i * 1.9), .37, 1.25, .035, Color("d8232c").darkened(.05 * (i % 2)))
	b.kutu(.72, y - .75, .1, .42, .42, .02, Color.WHITE)
	b.kutu(.79, y - .69, .115, .34, .3, .02, Color("d8232c"))
	b.kutu(1.12, y - .61, .1, .16, .16, .02, Color.WHITE)
	s._dekor(b.bitir(), p, 0)

## Alçak dükkân: tek kat, çatısında klima ve ışıklık.
static func _dukkan(i: int) -> ArrayMesh:
	i = posmod(i, 4)
	return Sehir._al("svdk%d" % i, func(b):
		var r := Color(["c9b79a", "b8a48c", "c3c6c4", "b59078"][i])
		b.kutu(0, 0, 0, 8.4, 3.0, 5.6, r)
		b.kutu(0, 3.0, 0, 8.7, .28, 5.9, r.darkened(.25))
		b.kutu(0, 3.05, 0, 8.1, .26, 5.3, Color("7c7f82"))
		for x in [-2.4, 1.1]:
			b.kutu(x, 3.28, -.8, 1.2, .7, .9, Color("d5dade"))
			b.kutu(x, 3.4, -.34, .9, .46, .03, Color("39434e"))
		b.kutu(2.9, 3.28, 1.2, 1.5, .28, 1.5, Color("9fb4c0"))
		for k in 3:
			b.k = 1
			b.kutu(-2.7 + k * 2.7, .5, -2.82, 2.1, 1.7, .06, Color("2f5268"))
			b.kutu(-2.7 + k * 2.7, .5, 2.82, 1.5, 1.5, .06, Color("2f5268"))
			b.k = 0
			b.kutu(-2.7 + k * 2.7, 2.25, -3.2, 2.4, .1, 1.0, Color(["b5342c", "2c6b4a", "c98a1b", "2a5fa8"][(i + k) % 4])))

## Korunan bina. Ön yüzü güneye, meydana bakar.
func _yapi(gece: bool, kar: bool) -> void:
	var b := Modeller.Kurucu.new()
	var t: String = o.yapi
	var ana := Color({"belediye": "d9cbb0", "adliye": "bfc0bc", "hastane": "eef1f2", "kaymakam": "d3b79a"}[t])
	var acik_ := ana.lightened(.18)
	var koyu := ana.darkened(.3)
	var kat := 2 if t == "kaymakam" else (4 if t == "hastane" else 3)
	var H := .8 + kat * 2.7
	var z1 := -11.8        # ön yüz
	b.kutu(0, 0, -18.4, 26.4, .8, 13.8, koyu)
	b.kutu(0, .8, -18.4, 25.6, H - .8, 13.0, ana)
	for k in kat:
		var y := 1.35 + k * 2.7
		b.kutu(0, .8 + (k + 1) * 2.7 - .16, -18.4, 25.9, .16, 13.3, acik_)
		for i in 10:
			var x := -11.3 + i * 2.51
			if t != "hastane" and absf(x) < 5.6 and k < 2 and i in [4, 5] and k == 0: continue
			if t == "hastane":
				b.k = 1
				b.kutu(x, y, z1 + .03, 2.3, 1.45, .1, Color("2f5268") if not gece or i % 3 else Color("ffd98a"))
				b.k = 0
			else: Sehir._pen(b, x, y, z1 + .02, 1.2, 1.6, 1, gece and (i + k) % 3 != 0, acik_)
		for i in 4: for q in [-1, 1]: Sehir._pen_yan(b, q * 12.84, y, -23 + i * 3.0, 1.2, 1.6, q, gece and i % 2 == 0, acik_)
	# saçak ve çatı
	b.kutu(0, H, -18.4, 26.8, .5, 14.2, acik_)
	if t == "kaymakam":
		var c := Color("a4482f") if not kar else Color("dfe8ee")
		Araclar._dort(b, [Vector3(-13.6, H + .5, -11.2), Vector3(13.6, H + .5, -11.2), Vector3(9, H + 3.0, -18.4), Vector3(-9, H + 3.0, -18.4)], c, 1, Vector3(0, 1, 1))
		Araclar._dort(b, [Vector3(-13.6, H + .5, -25.6), Vector3(13.6, H + .5, -25.6), Vector3(9, H + 3.0, -18.4), Vector3(-9, H + 3.0, -18.4)], c.darkened(.1), 1, Vector3(0, 1, -1))
		for q in [-1, 1]: Araclar._dort(b, [Vector3(q * 13.6, H + .5, -11.2), Vector3(q * 13.6, H + .5, -25.6), Vector3(q * 9, H + 3.0, -18.4), Vector3(q * 9, H + 3.0, -18.4)], c.darkened(.05), 1, Vector3(q, 1, 0))
	else:
		b.kutu(0, H + .3, -18.4, 25.4, .25, 12.8, Color("8b8d8e") if not kar else Color("e3ebf0"))
		for x in [-9, -5.5, 6, 9.5]: b.kutu(x, H + .55, -20.5, 1.7, .9, 1.5, Color("cfd5d9"))
	if t == "hastane":
		# saçaklı acil girişi, çatıda helikopter pisti
		b.kutu(0, 3.1, -9.6, 12.5, .45, 4.6, Color("c81f33"))
		for x in [-5.6, 5.6]: b.kutu(x, 0, -7.8, .35, 3.1, .35, Color("d5dade"))
		b.koni(-5, H + .55, -18, 3.6, .12, Color("4c5660"), 20)
		b.kutu(-5, H + .72, -18, .5, .05, 2.6, Color.WHITE)
		b.kutu(-6.3, H + .72, -18, .5, .05, 3.4, Color.WHITE)
		b.kutu(-3.7, H + .72, -18, .5, .05, 3.4, Color.WHITE)
	else:
		# sütunlu giriş ve üçgen alınlık
		var g := 6.2 if t != "kaymakam" else 4.4
		var ky := 5.6 if t != "kaymakam" else 3.9
		for i in 6 if t != "kaymakam" else 4:
			var n := 5.0 if t != "kaymakam" else 3.0
			var x := -g + .6 + i * (g * 2 - 1.2) / n
			b.kutu(x, .8, -9.6, .95, .3, .95, acik_)
			Sehir_kolon(b, x, 1.1, -9.6, .34, ky - .5, acik_)
			b.kutu(x, .8 + ky - .25, -9.6, .95, .28, .95, acik_)
		b.kutu(0, .8 + ky, -10.6, g * 2 + .8, .75, 3.0, acik_)
		var y0 := 1.55 + ky
		for zz in [-9.0]:
			Araclar._dort(b, [Vector3(-g - .5, y0, zz), Vector3(g + .5, y0, zz), Vector3(0, y0 + 1.9, zz), Vector3(0, y0 + 1.9, zz)], ana, 1, Vector3(0, 0, 1))
		for q in [-1, 1]: Araclar._dort(b, [Vector3(q * (g + .6), y0, -8.8), Vector3(q * (g + .6), y0, -12.2), Vector3(0, y0 + 2.05, -12.2), Vector3(0, y0 + 2.05, -8.8)], koyu, 1, Vector3(q, 1.5, 0))
	if t == "belediye":
		# saat kulesi
		b.kutu(0, H + .5, -17, 4.4, 3.6, 4.4, ana)
		b.kutu(0, H + 4.1, -17, 4.9, .35, 4.9, acik_)
		b.koni(0, H + 4.45, -17, 2.9, 2.6, Color("4f6d5f"), 4)
		b.k = 2 if gece else 0
		b.kutu(0, H + 1.4, -14.78, 1.9, 1.9, .06, Color("fff8e4"))
		b.k = 0
		b.kutu(0, H + 2.3, -14.73, .1, .72, .04, SIY)
		b.kutu(.25, H + 2.28, -14.73, .55, .1, .04, SIY)
	# kapı ve basamaklar
	b.kutu(0, .8, z1 + .05, 3.6, 3.0, .16, koyu)
	for q in [-1, 1]:
		b.kutu(q * .85, .8, z1 + .14, 1.55, 2.7, .1, Color("5a3a26") if t != "hastane" else Color("2f5268"))
		b.kutu(q * .2, 1.9, z1 + .22, .08, .5, .08, Color("d0a03a"))
	for i in 4: b.kutu(0, 0, -9.0 - i * .1 + .35 * (3 - i), 13.5 - i * .3, .2 * (i + 1), 3.6, Color("c4bfb4").darkened(.05 * (i % 2)))
	s._dekor(b.bitir(), Vector2.ZERO, 0)
	var l := Modeller._yazi(YAPI[t][0], Color("3a2c1c") if t != "hastane" else Color.WHITE, .012 if t != "hastane" else .008)
	l.position = Vector3(0, {"hastane": 3.33, "kaymakam": 5.08}.get(t, 6.78), -9.05 if t != "hastane" else -7.26)
	s.add_child(l)
	if t == "hastane":
		var l2 := Modeller._yazi("ACİL", Color("c81f33"), .02)
		l2.position = Vector3(9, 8.4, z1 + .12)
		s.add_child(l2)

const SIY := Color("1b2736")
static func Sehir_kolon(b, x: float, y: float, z: float, r: float, h: float, c: Color) -> void:
	for i in 8:
		var a := TAU * i / 8
		var d := TAU * (i + 1) / 8
		var p := Vector3(x + cos(a) * r, y, z + sin(a) * r)
		var q := Vector3(x + cos(d) * r, y, z + sin(d) * r)
		var h_ := Vector3(0, h, 0)
		Araclar._dort(b, [p, q, q + h_, p + h_], c.darkened(.05 * (i % 2)), 1, Vector3(cos((a + d) / 2), 0, sin((a + d) / 2)))
