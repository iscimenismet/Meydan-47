class_name Baskin
extends RefCounted
## Bina içi çatışma ve otomatik baskın.
## Timler kapıda iki yana dizilir, hepsi hazır olunca birlikte girer, odaya yayılır ve yürürken ateş eder.
## Şüpheli siper arar, karşılık verir ya da teslim olur. Teslim olan kelepçelenip araca götürülür.
## oto açıkken boştaki tim sıradaki odaya kendisi geçer, kat bitince üst kata çıkılır.

const YAYIL := [Vector2(-3.0, -2.5), Vector2(-3.0, 2.7), Vector2(-1.5, 1.2), Vector2(-1.7, -1.0), Vector2(-.2, 2.8), Vector2(-3.1, .9), Vector2(-.3, .5), Vector2(1.0, 2.0)]
const HAZIR := .45              # kapıda son nefes
const BEKLE := 5.0              # geciken tim bu kadar beklenir

var s                           # Saha
var oto := false
var hemen := false              # yerini alanlar beklemeden girer
var _haz := 0.0
var _gec := 0.0
var _tik := 0.0

func _init(saha) -> void: s = saha

## İçeri girecek timler; hepsi düşerse çevredeki ekipler devralır.
func timler() -> Array:
	var l: Array = s.ekipler.filter(func(e): return not e.get("cevre", false) and e.tip != "medic" and not s.saglam(e).is_empty())
	return l if not l.is_empty() else s.ekipler.filter(func(e): return e.tip != "medic" and not s.saglam(e).is_empty())

## Tek düğme: dışarıdaysa toplanıp girer, içerideyse duraklatır ya da sürdürür.
func bas() -> void:
	if oto and s.kusatma != null and s.kusatma.dis:
		if timler().is_empty(): return s.soyle("Tim yolda.")
		return s.kusatma.gir()
	oto = not oto
	if not oto: return s.soyle("Timler bekliyor. Odaya dokunup kendin yönlendirebilirsin.")
	s.baslat()
	_gec = 0.0
	Ses.telsiz()
	s.soyle("Baskın başladı. Timler ön kapıda toplanıyor." if s.kusatma != null and s.kusatma.dis else "Baskın sürüyor.", 4)

func hazir(e: Dictionary) -> bool: return e.u.all(func(u): return u.yere or u.gorev != null or u.tutsak != null or u.yol.is_empty())

func adim(dt: float) -> void:
	_tik -= dt
	if s.kusatma != null and s.kusatma.dis: return _toplan(dt)
	_yuklen(dt)
	if _tik > 0: return
	_tik = .25
	if oto: _dagit()
	_topla_kelepceli()

## Dışarıda: timler ön kapıya gelir, yanlar kapanınca ya da süre dolunca girilir.
func _toplan(dt: float) -> void:
	if not oto: return
	var t := timler()
	if t.is_empty(): return
	if _tik <= 0:
		_tik = .5
		for i in t.size():
			var e: Dictionary = t[i]
			if e.get("cev", -1) == 0: continue
			e.cev = 0
			s._diz(e, Vector2((i - (t.size() - 1) / 2.0) * 3.0, 7.0))
	if not t.all(hazir): return
	_gec += dt
	if s.kusatma.tutulan() == 4 or _gec > 9: s.kusatma.gir()

func _bitti(i: int) -> bool: return not s.kisiler.any(func(a): return a.nokta == i) and not s.isaretler.any(func(x): return x.oda == i and not x.tamam and not x.cikis)

func _dagit() -> void:
	var dolu := {}
	for e in s.ekipler:
		if e.kapi >= 0: dolu[e.kapi] = true
		elif e.nokta >= 0 and not s.saglam(e).is_empty() and not _bitti(e.nokta): dolu[e.nokta] = true
	for e in timler():
		if e.kapi >= 0 or e.nokta >= 0 and not _bitti(e.nokta): continue
		if s.saglam(e).all(func(u): return u.gorev != null or u.tutsak != null): continue
		var en := -1
		for i in 4:
			if dolu.has(i) or _bitti(i): continue
			if en < 0 or _uzak(e, i) < _uzak(e, en): en = i
		if en < 0: continue
		dolu[en] = true
		kapiya(e, en)

func _uzak(e: Dictionary, i: int) -> float: return absf(e.p.y - s.noktalar[i].p.y) + (0.0 if e.p.x * s.noktalar[i].p.x > 0 else .5)

## Tim kapının iki yanına, duvar boyunca dizilir.
func kapiya(e: Dictionary, i: int) -> void:
	if e.has("cev"): e.cev = -1
	e.nokta = -1
	e.kapi = i
	var n: Dictionary = s.noktalar[i]
	var y := signf(n.p.x)
	var duvar: bool = s.joh != null and s.joh.giris(e) == "duvar"
	e.p = Vector2(y * (1.5 if not duvar else Joh.DIS), n.p.y)
	var l: Array = _bosta(e)
	l.sort_custom(func(a, b): return a.p.distance_squared_to(e.p) < b.p.distance_squared_to(e.p))
	for j in l.size():
		var yan := 1.0 if j % 2 == 0 else -1.0
		l[j].yol = s.yol(l[j].p, Vector2(y * (1.75 if not duvar else Joh.DIS + .5), n.p.y + yan * (1.15 + (j / 2) * .72)))

func _bosta(e: Dictionary) -> Array: return s.saglam(e).filter(func(u): return u.gorev == null and u.tutsak == null)

## Kapıdaki timler birlikte girer. Biri gecikirse yerini alanlar beklemez.
func _yuklen(dt: float) -> void:
	var b: Array = s.ekipler.filter(func(e): return e.kapi >= 0 and not _bosta(e).is_empty())
	var h := b.filter(hazir)
	if h.is_empty():
		_haz = 0.0
		return
	_haz += dt
	if h.size() == b.size() and _haz > HAZIR or _haz > BEKLE or hemen:
		_haz = 0.0
		hemen = false
		s.gir_simdi(h)

## Odaya giriş: ilk ikisi köşeleri alır, arkadakiler içeriyi doldurur.
func yayil(e: Dictionary, i: int) -> void:
	var n: Dictionary = s.noktalar[i]
	var y := signf(n.p.x)
	var duvar: bool = s.oda_no(e.p) < 0 and absf(e.p.x) > 11
	e.nokta = i
	e.p = n.p + Vector2(-y * 1.6, .9)
	var l := _bosta(e)
	for j in l.size():
		var k: Vector2 = YAYIL[j % YAYIL.size()]
		if duvar: k.x = -k.x
		l[j].yol = s.yol(l[j].p, n.p + Vector2(k.x * y, k.y))
		l[j].nis = randf_range(.05, .3)
	for a in s.kisiler:
		if a.nokta != i: continue
		a.bek = randf_range(.5, 1.0)
		# Hazırlıklı olan siper alır, şaşkın olan yerinde kalır.
		if n.sersem <= 0 or randf() < .4: a.yol = [n.p + Vector2(y * randf_range(1.6, 3.4), randf_range(-2.6, 2.4))]

func _iceride(u: Dictionary, i: int) -> bool:
	var n: Dictionary = s.noktalar[i]
	return s.oda_no(u.p) == i or u.p.distance_to(Vector2(signf(n.p.x) * 2.45, n.p.y)) < 1.3

## Çatışma: odadaki her görevli kendi hedefine ateş eder, şüpheliler karşılık verir.
func catisma(dt: float) -> void:
	for i in 4:
		var hedef: Array = s.kisiler.filter(func(a): return a.nokta == i and a.can > 0)
		if hedef.is_empty(): continue
		var ic := []
		for e in s.ekipler:
			if e.nokta != i: continue
			for u in s.saglam(e): if u.gorev == null and u.tutsak == null and _iceride(u, i): ic.append([u, e])
		if ic.is_empty(): continue
		for x in ic:
			var u: Dictionary = x[0]
			var h = null
			for a in hedef: if a.can > 0 and (h == null or a.p.distance_to(u.p) + (a.no % 5) * .3 * (u.no % 2) < h.p.distance_to(u.p)): h = a
			if h == null: break
			u.yon = s._yone(h.p - u.p)
			u.nis = u.get("nis", .2) - dt
			if u.nis > 0: continue
			u.nis = randf_range(.45, .75)
			s._ates(u.p, h.p, false)
			h.can -= 1.35 * s.beceri()
			h.vurul = s._zaman
		var n: Dictionary = s.noktalar[i]
		for a in hedef:
			if a.can <= 0: continue
			a.yon = s._yone(ic[0][0].p - a.p)
			if n.sersem > 0:
				a.et = "ses"
				a.et_sn = .4
				continue
			# Tek kalan ve sıkışan şüpheli silahını bırakabilir.
			if not a.get("lider", false) and ic.size() >= 3 and hedef.size() == 1 and randf() < dt * .5:
				a.can = 0.0
				continue
			a.bek -= dt
			if a.bek > 0: continue
			a.bek = (1.0 if a.get("lider", false) else 1.3) * randf_range(.8, 1.2)
			var x: Array = ic.pick_random()
			s._ates(a.p, x[0].p, true)
			s._vur(x[0], x[1], 17.0 if s.joh == null else 36.0 * s.joh.paket[6])

## Etkisiz kalan şüpheli diz çöker, kelepçelenmeyi bekler.
func teslim(a: Dictionary) -> void:
	s.gozalti.alinan += 1
	s.sahne.append({"p": a.p, "yon": a.yon, "no": a.no, "ey": Modeller.KELEPCE, "yol": [], "hiz": 3.4, "sn": 300.0, "silah": true, "tut": false, "gor": s._gor(a), "kap": true, "oda": a.nokta, "_v": a.get("_v")})

## Oda temizlenince timden bir kişi kelepçeliyi dışarı çıkarır; timde en az iki kişi kalır.
func _topla_kelepceli() -> void:
	for t in s.sahne:
		if t.get("tut", false) or not t.has("oda") or t.ey != Modeller.KELEPCE or s.kisiler.any(func(a): return a.nokta == t.oda): continue
		var en = null
		for e in s.ekipler:
			if e.get("cev", -1) > 0: continue
			var b := _bosta(e)
			if b.size() < 3 and not s.kisiler.is_empty(): continue
			for u in b: if u.p.distance_to(t.p) < 14 and (en == null or u.p.distance_to(t.p) < en.p.distance_to(t.p)): en = u
		if en == null: continue
		s._yanina(en, t, "gozalti")
		en.yol = s.yol(en.p, t.p + (en.p - t.p).normalized() * .7)
		en.mud = 1.1

## Kat değişirken kelepçeliler alt kattaki ekibe bırakılır.
func kat_degis() -> void:
	for e in s.ekipler: for u in e.u: if u.tutsak != null and u.tutsak.has("oda"): s._birak_tutsak(u)
	for t in s.sahne:
		if not t.has("oda"): continue
		if t.has("arac"): s.gozalti.vazgec(t)
		t.sn = 0.0
	_haz = 0.0

func yazi() -> String:
	if s.kusatma != null and s.kusatma.dis: return "Hemen gir" if oto else "Baskın yap"
	return "Timleri durdur" if oto else "Baskını sürdür"

func ipucu() -> String:
	if s.kusatma != null and s.kusatma.dis: return "Timler toplanıyor. Beklemeden girmek için Hemen gir." if oto else "Çevre kendiliğinden sarılıyor. Hazır olunca Baskın yap."
	return "Timler odaları sırayla temizliyor. Tim seçip odaya dokunarak yön verebilirsin." if oto else "Tim seç, odaya dokun. Kapıya varınca kendisi girer."
