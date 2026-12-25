class_name Baskin
extends RefCounted
## Bina içi çatışma ve otomatik baskın.
## Timler kapıda iki yana dizilir, hepsi hazır olunca birlikte girer, odaya yayılır ve yürürken ateş eder.
## Şüpheli siper arar, karşılık verir ya da teslim olur. Teslim olan kelepçelenip araca götürülür.
## oto açıkken boştaki tim sıradaki odaya kendisi geçer, kat bitince üst kata çıkılır.

const YAYIL := [Vector2(-3.0, -2.5), Vector2(-3.0, 2.7), Vector2(-1.5, 1.2), Vector2(-1.7, -1.0), Vector2(-.2, 2.8), Vector2(-3.1, .9), Vector2(-.3, .5), Vector2(1.0, 2.0)]
const SIPER := [Vector2(3.4, -2.6), Vector2(3.4, 2.4), Vector2(1.2, -2.8), Vector2(1.4, 2.6), Vector2(3.5, 0), Vector2(.4, -1.4), Vector2(2.2, .9)]
const HASAR := 74.0            # şüphelinin isabetli atışı
const HAZIR := .45              # kapıda son nefes
const BEKLE := 5.0              # geciken tim bu kadar beklenir

var s                           # Saha
var oto := false
var hemen := false              # yerini alanlar beklemeden girer
var _haz := 0.0
var _gec := 0.0
var _tik := 0.0
var _tak := 3.0

func _init(saha) -> void: s = saha

## İçeri girecek timler; hepsi düşerse çevredeki ekipler devralır.
func timler() -> Array:
	var l: Array = s.ekipler.filter(func(e): return s.giren(e) and not s.saglam(e).is_empty())
	return l if not l.is_empty() or s._saldiri_var() else s.ekipler.filter(func(e): return not e.tip in ["medic", "fire", "rescue"] and not s.saglam(e).is_empty())

## Tek düğme: dışarıdaysa toplanıp girer, içerideyse duraklatır ya da sürdürür.
func bas() -> void:
	if oto and s.kusatma != null and s.kusatma.dis:
		if timler().is_empty(): return s.soyle("Tim yolda.")
		return s.kusatma.gir()
	oto = not oto
	if not oto: return cekil()
	s.baslat()
	_gec = 0.0
	Ses.telsiz()
	s.soyle("Baskın başladı. Timler ön kapıda toplanıyor." if s.kusatma != null and s.kusatma.dis else "Baskın sürüyor.", 4)

## Çatışan timler odadan çıkıp koridorun girişinde toplanır. Yaralılar kalkınca Baskını sürdür ile yeniden girilir.
func cekil() -> void:
	var k := 0
	for e in timler():
		if e.kapi < 0 and (e.nokta < 0 or _bitti(e.nokta)): continue
		e.kapi = -1
		e.nokta = -1
		s._diz(e, Vector2([-1.3, 1.3][k % 2], 3.4 + (k / 2) * 2.2))
		k += 1
	s.soyle("Timler geri çekiliyor. Toparlanınca Baskını sürdür." if k > 0 else "Timler bekliyor. Odaya dokunup kendin yönlendirebilirsin.")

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
	l.sort_custom(func(a, b): return a.no < b.no)   # öncü kapının dibinde, tim arkasında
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
	l.sort_custom(func(a, b): return a.no < b.no)
	var kalkanli: bool = not l.is_empty() and s.oncu(e, l[0])
	for j in l.size():
		var k: Vector2 = YAYIL[j % YAYIL.size()]
		if kalkanli: k = Vector2(-.7, .1) if j == 0 else YAYIL[(j - 1) % YAYIL.size()]
		l[j].gec = j * .16   # tek sıra: önce kalkan, sonra bir sağa bir sola
		if duvar: k.x = -k.x
		l[j].yol = s.yol(l[j].p, n.p + Vector2(k.x * y, k.y))
		l[j].nis = randf_range(.05, .3)
	# Baskın duyulduysa kapıyı kollarlar: ilk atış neredeyse hemen gelir.
	var pusu: bool = s.alarm > 4.0 and n.sersem <= 0
	for a in s.kisiler:
		if a.nokta != i: continue
		a.bek = randf_range(.12, .35) if pusu else randf_range(.35, .7)
		a.tas = 0.0 if not pusu else randf_range(.8, 1.6)

func _iceride(u: Dictionary, i: int) -> bool:
	var n: Dictionary = s.noktalar[i]
	return s.oda_no(u.p) == i or u.p.distance_to(Vector2(signf(n.p.x) * 2.45, n.p.y)) < 1.3

func _koridorda(p: Vector2) -> bool: return s.oda_no(p) < 0 and absf(p.x) < 2.6 and p.y < 1.5

## Şüpheli bir siperden ötekine koşar. Duvar dibini ve köşeleri kullanır, son yerine dönmez.
func _tasin(a: Dictionary) -> void:
	var n: Dictionary = s.noktalar[a.nokta]
	var y := signf(n.p.x)
	var l := SIPER.map(func(k): return n.p + Vector2(k.x * y, k.y)).filter(func(k): return k.distance_to(a.p) > 1.6 and not s.kisiler.any(func(b): return not is_same(a, b) and b.nokta == a.nokta and (b.p if b.yol.is_empty() else b.yol[-1]).distance_to(k) < 1.2))
	if not l.is_empty(): a.yol = s.yol(a.p, l.pick_random())
	a.tas = randf_range(1.3, 2.6)

## Çatışan odaya, girilmemiş kalabalık odadan bir şüpheli yardıma koşar.
func _takviye(dt: float) -> void:
	_tak -= dt
	if _tak > 0 or s.alarm < 2.5: return
	_tak = randf_range(4.0, 6.5) * _zor()
	for i in 4:
		if not s.noktalar[i].acik or not s.kisiler.any(func(a): return a.nokta == i): continue
		for j in 4:
			if s.noktalar[j].acik or s.noktalar[j].sersem > 0: continue
			var l: Array = s.kisiler.filter(func(a): return a.nokta == j and not a.get("lider", false))
			if l.size() < 2: continue
			var a: Dictionary = l.pick_random()
			var n: Dictionary = s.noktalar[i]
			s.noktalar[j].n -= 1
			n.n += 1
			a.nokta = i
			a.tas = 3.0
			a.bek = randf_range(.3, .7)
			a.yol = s.yol(a.p, n.p + Vector2(signf(n.p.x) * -1.2, randf_range(-1.5, 1.5)))
			s._kapi_ac(j)
			return s.soyle("%s odasından silahlı biri koridora çıktı." % s.noktalar[j].ad)

## Zorluk ayarı: Rahat 1,35 · Dengeli 1 · Zorlu 0,78.
func _zor() -> float: return Oyun.veri.zorluk[Oyun.k.zorluk][1]

func _iska(p: Vector2) -> Vector2: return p + Vector2.from_angle(randf() * TAU) * randf_range(.6, 1.1)

## Çatışma: herkes gördüğü hedefe ateş eder. Koşan ve siperdeki zor vurulur, koşarken atan da zor vurur.
func catisma(dt: float) -> void:
	_takviye(dt)
	var tim := []
	for e in s.ekipler:
		for u in s.saglam(e): if u.gorev == null and u.tutsak == null: tim.append([u, e, e.nokta if e.nokta >= 0 and _iceride(u, e.nokta) else (4 if _koridorda(u.p) else -1)])
	# Hedefin bulunduğu bölge: 0-3 oda, 4 koridor
	var hedef := []
	for a in s.kisiler: if a.can > 0 and a.git <= 0: hedef.append([a, a.nokta if _iceride(a, a.nokta) else (4 if _koridorda(a.p) else -1)])
	for x in tim:
		if x[2] < 0: continue
		var u: Dictionary = x[0]
		var h = null
		for b in hedef:
			var a: Dictionary = b[0]
			if b[1] == x[2] and a.can > 0 and (h == null or a.p.distance_to(u.p) + (a.no % 5) * .3 * (u.no % 2) < h.p.distance_to(u.p)): h = a
		if h == null: continue
		u.yon = s._yone(h.p - u.p)
		u.nis = u.get("nis", .2) - dt
		if u.nis > 0: continue
		u.nis = randf_range(.45, .75)
		var sans: float = .92 - u.p.distance_to(h.p) * .02
		if s.noktalar[h.nokta].sersem <= 0: sans -= .34 if not h.yol.is_empty() else .22
		if u.hareket: sans -= .1
		var seri: int = s.otomatik(x[1], u)
		if randf() > sans:
			s._ates(u.p, _iska(h.p), false, seri)
			continue
		s._ates(u.p, h.p, false, seri)
		h.can -= 1.35 * s.beceri()
		h.vurul = s._zaman
	for b in hedef:
		var a: Dictionary = b[0]
		if a.can <= 0 or b[1] < 0: continue
		var ic := tim.filter(func(x): return x[2] == b[1] and not x[0].yere)
		if ic.is_empty(): continue
		var lider: bool = a.get("lider", false)
		# Bir hedef seçer, düşene ya da gözden kaybolana kadar ona nişan alır.
		var v = null
		for x in ic: if is_same(x[0], a.get("hd_u")): v = x
		if v == null:
			var en := 99.0
			for x in ic:
				var d: float = x[0].p.distance_to(a.p) - (2.5 if s.oncu(x[1], x[0]) and randf() < .5 else 0.0)
				if d < en:
					en = d
					v = x
			a.hd_u = v[0]
			a.kilit = 0.0
		a.yon = s._yone(v[0].p - a.p)
		if s.noktalar[a.nokta].sersem > 0:
			a.et = "ses"
			a.et_sn = .4
			continue
		if not lider and ic.size() >= 3 and hedef.filter(func(x): return x[0].nokta == a.nokta and x[0].can > 0).size() == 1 and randf() < dt * .22:
			a.can = 0.0
			continue
		a.tas = a.get("tas", 0.0) - dt * (1.6 if s._zaman - a.get("vurul", -9.0) < .4 else 1.0)
		if a.tas <= 0 and a.yol.is_empty(): _tasin(a)
		a.kilit = minf(1.0, a.get("kilit", 0.0) + dt * .5)
		a.bek -= dt
		if a.bek > 0: continue
		a.bek = (.7 if lider else .95) * randf_range(.8, 1.2) * _zor()
		a.ates_an = s._zaman
		var sans: float = (.76 if lider else .64) + a.kilit * .22 - a.p.distance_to(v[0].p) * .015 - (.2 if not a.yol.is_empty() else 0.0)
		if randf() > sans:
			s._ates(a.p, _iska(v[0].p), true, 3 if lider or a.no % 3 == 0 else 1)
			continue
		s._ates(a.p, v[0].p, true, 3 if lider or a.no % 3 == 0 else 1)
		s._vur(v[0], v[1], HASAR * (1.0 if s.joh == null else s.joh.paket[6]) / _zor())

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
			if e.get("cev", -1) > 0 or e.get("cevre", false) and not s.kisiler.is_empty(): continue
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
	_tak = 3.0

func yazi() -> String:
	if s.kusatma != null and s.kusatma.dis: return "Hemen gir" if oto else "Baskın yap"
	return "Geri çekil" if oto else "Baskını sürdür"

func ipucu() -> String:
	if s.kusatma != null and s.kusatma.dis: return "Timler toplanıyor. Beklemeden girmek için Hemen gir." if oto else "Çevre kendiliğinden sarılıyor. Hazır olunca Baskın yap."
	if s.kayip()[0] > 0: return s.kayip_yazi() + ("Geri çekil, yaralılar toparlansın." if oto else "Yaralılar toparlanınca sürdür.")
	return "Timler odaları sırayla temizliyor. Tim seçip odaya dokunarak yön verebilirsin." if oto else "Tim seç, odaya dokun. Kapıya varınca kendisi girer."
