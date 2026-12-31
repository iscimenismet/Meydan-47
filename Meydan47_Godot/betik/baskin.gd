class_name Baskin
extends RefCounted
## Bina içi çatışma ve otomatik baskın.
## Her tim iki yarıya ayrılır: biri kapıda iki yana dizilip girer, öbürü koridoru tutar. Oda bitince yer değişirler.
## Şüpheli siper arar, karşılık verir ya da teslim olur. Teslim olan kelepçelenip araca götürülür.
## oto açıkken boştaki tim sıradaki odaya kendisi geçer, kat bitince üst kata çıkılır.

const YAYIL := [Vector2(-3.0, -2.5), Vector2(-3.0, 2.7), Vector2(-1.5, 1.2), Vector2(-1.7, -1.0), Vector2(-.2, 2.8), Vector2(-3.1, .9), Vector2(-.3, .5), Vector2(1.0, 2.0)]
const SIPER := [Vector2(3.4, -2.6), Vector2(3.4, 2.4), Vector2(1.2, -2.8), Vector2(1.4, 2.6), Vector2(3.5, 0), Vector2(.4, -1.4), Vector2(2.2, .9)]
const HASAR := 96.0            # şüphelinin isabetli atışı
const HAZIR := .45              # kapıda son nefes
const BAK := 9.0                # kapıdan en çok bu kadar çatışılır, sonra girilir
const PERVAZ := .6              # pervazdan bakanın vurulma payı
const BEKLE := 5.0              # geciken tim bu kadar beklenir

var s                           # Saha
var oto := false
var giris := "flas"             # odaya giriş biçimi: teslim, flas, sessiz
var hemen := false              # yerini alanlar beklemeden girer
var _haz := 0.0
var _gec := 0.0
var _tik := 0.0
var _tak := 3.0

func _init(saha) -> void: s = saha

## Görevliler iç içe kalmaz: duranlar yan yana açılır, yürüyenler yalnız üst üste bindiyse.
func _ayir(dt: float) -> void:
	var l := []
	for e in s.ekipler:
		for u in e.u:
			if not u.yere and u.get("tasir") == null and not u.has("uzan"): l.append(u)
	for i in l.size():
		for j in range(i + 1, l.size()):
			var u: Dictionary = l[i]
			var v: Dictionary = l[j]
			var f: Vector2 = v.p - u.p
			var d := f.length()
			var en: float = .6 if u.yol.is_empty() and v.yol.is_empty() else .42
			if d >= en: continue
			var yon: Vector2 = f / d if d > .01 else Vector2.from_angle(float(i + j * 3))
			var it: float = minf(en - d, dt * 2.4) * .5
			for x in [[u, -it], [v, it]]:
				var once: Vector2 = x[0].p
				x[0].p += yon * x[1]
				s.engel.carp(x[0], once, dt, 3)

## İçeride en çok iki tim (dört yarım) bulunur; fazlası dışarıda yedek bekler.
const ICERIDE := 2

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
	# Plandaki flaş farkı timler geldikten sonra, giriş anında işlenir.
	if s.plan.get("flas", 0) != 0:
		s.flas_hak = maxi(0, s.flas_hak + s.plan.flas)
		s.plan.flas = 0
	s.baslat()
	_gec = 0.0
	Ses.telsiz()
	s.soyle("Baskın başladı. Timler ön kapıda toplanıyor." if s.kusatma != null and s.kusatma.dis else "Baskın sürüyor.", 4)

## Çatışan timler odadan çıkıp koridorun girişinde toplanır. Yaralılar kalkınca Baskını sürdür ile yeniden girilir.
func cekil() -> void:
	var k := 0
	for e in timler():
		if e.get("yedek", false): continue
		if e.kapi < 0 and e.get("ort", -1) < 0 and (e.nokta < 0 or _bitti(e.nokta)): continue
		e.ort = -1
		e.kapi = -1
		e.nokta = -1
		s._diz(e, Vector2([-1.3, 1.3][k % 2], 3.4 + (k / 2) * 2.2))
		k += 1
	s.soyle("Timler geri çekiliyor. Toparlanınca giriş biçimini seçip sürdür." if k > 0 else "Timler bekliyor. Odaya dokunup kendin yönlendirebilirsin.")

func hazir(e: Dictionary) -> bool: return e.u.all(func(u): return u.yere or u.gorev != null or u.tutsak != null or u.yol.is_empty())

func adim(dt: float) -> void:
	_tik -= dt
	if s.kusatma != null and s.kusatma.dis: return _toplan(dt)
	_ihtarlar(dt)
	_egil(dt)
	_ayir(dt)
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

## Tim bir kapıda ya da temizlenmemiş bir odada mı?
func _isbasi(e: Dictionary) -> bool: return e.kapi >= 0 or e.nokta >= 0 and not _bitti(e.nokta)

func _tim_no(e: Dictionary) -> int: return e.get("hn", e.no)

## Fazla timler yedeğe ayrılır. İçerideki bir tim düşerse sıradaki yedek girer.
func _yedekle() -> void:
	var ic := {}
	var l := timler()
	for e in l: if not e.get("yedek", false) and _bosta(e).size() >= 2 and (ic.size() < ICERIDE or ic.has(_tim_no(e)) or _isbasi(e)): ic[_tim_no(e)] = true
	for e in l:
		if ic.has(_tim_no(e)): continue
		if e.get("yedek", false) and ic.size() < ICERIDE:
			ic[_tim_no(e)] = true
			for o in l: if _tim_no(o) == _tim_no(e):
				o.yedek = false
				o.cev = -1
			s.soyle("%s timi yedekten giriyor." % s.HARFLER[_tim_no(e) % 26], 4)
		elif not e.get("yedek", false) and not _isbasi(e) and _bosta(e).size() >= 2:
			e.yedek = true
			e.cev = 0

## Her timin bir yarısı odaya girer, öbürü koridoru tutar; oda bitince yer değiştirirler.
func _dagit() -> void:
	_yedekle()
	var dolu := {}
	for e in s.ekipler:
		if e.kapi >= 0: dolu[e.kapi] = true
		elif e.nokta >= 0 and not s.saglam(e).is_empty() and not _bitti(e.nokta): dolu[e.nokta] = true
	var l := timler().filter(func(e): return not e.get("yedek", false))
	l.sort_custom(func(a, b): return a.get("girdi", 0) < b.get("girdi", 0))
	for e in l:
		if _isbasi(e): continue
		if _bosta(e).size() < mini(2, s.saglam(e).size()) or _bosta(e).is_empty(): continue
		var es = e.get("es")
		if es != null and _isbasi(es):
			# Öndeki yarı eridiyse arkadaki devralır.
			if _bosta(es).size() < 2 and (es.kapi >= 0 or es.nokta >= 0) and _bosta(e).size() >= 2:
				var i: int = es.kapi if es.kapi >= 0 else es.nokta
				es.kapi = -1
				es.nokta = -1
				es.girdi = es.get("girdi", 0) + 1
				kapiya(e, i)
				s.soyle("%s devraldı, %s geri çekiliyor." % [s.harf(e), s.harf(es)])
			else: _ort(e, es)
			continue
		var en := -1
		for i in 4:
			if dolu.has(i) or _bitti(i): continue
			if en < 0 or _uzak(e, i) < _uzak(e, en): en = i
		if en < 0: continue
		dolu[en] = true
		e.girdi = e.get("girdi", 0) + 1
		kapiya(e, en)

## Örtü: arkadaki yarı koridoru kollar, öndeki eriyince ya da oda bitince yerini alır.
func _ort(e: Dictionary, es: Dictionary) -> void:
	var i: int = es.kapi if es.kapi >= 0 else es.nokta
	if e.get("ort", -1) == i: return
	e.ort = i
	e.nokta = -1
	var y := signf(s.noktalar[i].p.x)
	# Tek tim varsa kapının yanında; iki tim içerideyse yarıları birbirinin sırtını kollar, bekleyenler girişte kalır.
	var cok: bool = timler().any(func(o): return _tim_no(o) != _tim_no(e) and not o.get("yedek", false))
	e.p = Vector2(-y * 1.4, s.noktalar[i].p.y + 2.6) if not cok else Vector2(1.7 if _tim_no(e) % 2 else -1.7, 3.4)
	var l := _bosta(e)
	for j in l.size():
		l[j].egik = 0.0
		l[j].yol = s.yol(l[j].p, e.p + Vector2(0, j * .85))

func _uzak(e: Dictionary, i: int) -> float: return absf(e.p.y - s.noktalar[i].p.y) + (0.0 if e.p.x * s.noktalar[i].p.x > 0 else .5)

## Tim kapının iki yanına, duvar boyunca dizilir.
func kapiya(e: Dictionary, i: int) -> void:
	if e.has("cev"): e.cev = -1
	e.nokta = -1
	e.kapi = i
	e.ort = -1
	e.erase("giris_t")
	var n: Dictionary = s.noktalar[i]
	var y := signf(n.p.x)
	var duvar: bool = s.joh != null and s.joh.giris(e) == "duvar"
	e.erase("odagir")
	for u in e.u:
		u.egik = 0.0
		u.erase("uzan")
	e.p = Vector2(y * (1.5 if not duvar else Joh.DIS), n.p.y)
	var l: Array = _bosta(e)
	l.sort_custom(func(a, b): return a.no < b.no)   # öncü kapının dibinde, tim arkasında
	for j in l.size():
		var yan := 1.0 if j % 2 == 0 else -1.0
		l[j].yol = s.yol(l[j].p, Vector2(y * (1.75 if not duvar else Joh.DIS + .5), n.p.y + yan * (1.15 + (j / 2) * .72)))

func _bosta(e: Dictionary) -> Array: return s.saglam(e).filter(func(u): return u.gorev == null and u.tutsak == null and u.get("tasir") == null)

## Kapıdaki timler birlikte girer. Biri gecikirse yerini alanlar beklemez.
func _yuklen(dt: float) -> void:
	var b: Array = s.ekipler.filter(func(e): return e.kapi >= 0 and not e.has("ihtar") and not _bosta(e).is_empty())
	var h := b.filter(hazir)
	if h.is_empty():
		_haz = 0.0
		return
	if s.kapi.acik != null: return
	_haz += dt
	if h.size() == b.size() and _haz > HAZIR or _haz > BEKLE or hemen:
		if not hemen and s.kapi.tut(h): return
		_haz = 0.0
		hemen = false
		s.gir_simdi(h)

const UYAR := 1.5               # sesli uyarıdan flaşa kadar
const FLAS := .75               # flaşın elden çıkıp patlaması
const TESLIM := .11             # uyarıyla silahını bırakanlar
const TESLIM_C := .27           # uzun çağrıda silah bırakanlar
const CAGRI := 4.0              # uzun çağrının süresi; içeridekiler de hazırlanır
const TESLIM_F := .18           # flaşla sersemleyip teslim olanlar

## Kapıda "Silahını bırak, teslim ol" çağrısı. Oda henüz açılmamıştır; içeridekilerin bir kısmı silahını bırakır.
func ihtar(e: Dictionary) -> void:
	var n: Dictionary = s.noktalar[e.kapi]
	e.flas = false
	e.sessiz = false
	var bicim: String = e.get("giris_t", giris)      # kapıda karar verildiyse o biçim
	if n.n <= 0 or not s.kisiler.any(func(a): return a.nokta == e.kapi):
		e.ihtar = [e.kapi, 0.0, "gir"]
		return
	if bicim == "sessiz":
		e.sessiz = true
		e.ihtar = [e.kapi, .35, "gir"]
		return
	e.ihtar = [e.kapi, UYAR if bicim == "flas" else CAGRI, "uyar"]
	var l := _bosta(e)
	var p: Vector2 = l[0].p if not l.is_empty() else e.p
	s.seslen(p, "SİLAHINI BIRAK, TESLİM OL!", 1.9)
	s.soyle("%s timi uyarıyor: Silahını bırak, teslim ol!" % s.harf(e), 2.5)
	Ses.uyari(e.tip in ["joh", "joak", "gendarme"])

func _ihtarlar(dt: float) -> void:
	var gir := []
	for e in s.ekipler:
		if not e.has("ihtar"): continue
		var i: int = e.ihtar[0]
		if e.kapi != i or _bosta(e).is_empty():
			e.erase("ihtar")      # tim başka yere yollandı ya da çekildi
			continue
		e.ihtar[1] -= dt
		if e.ihtar[1] > 0: continue
		if e.ihtar[2] == "uyar":
			var bicim: String = e.get("giris_t", giris)
			_teslim_dene(i, TESLIM if bicim == "flas" else TESLIM_C)
			var n: Dictionary = s.noktalar[i]
			if bicim == "flas" and s.flas_hak > 0:
				# Kapıya en yakın görevli flaşı içeri atar; oda patlayınca açılır.
				s.flas_hak -= 1
				e.flas = true
				e.ihtar = [i, FLAS, "gir"]
				var l := _bosta(e)
				l.sort_custom(func(x, y): return x.p.distance_squared_to(n.p) < y.p.distance_squared_to(n.p))
				var u: Dictionary = l[-1] if s.oncu(e, l[0]) and l.size() > 1 and l[-1].p.distance_to(n.p) < 7.5 else l[0]
				u.at = 0.0
				u.atis = "ses"
				u.yon = s._yone(n.p - u.p)
				if not (s.joh != null and s.joh.giris(e) == "duvar"): s._kapi_ac(i)
				s._efekt.append({"tur": "flas", "p": u.p, "h": n.p + Vector2(0, -.4), "t": -.2, "sn": FLAS - .2})
				s.seslen(u.p, "FLAŞ!", 1.0, Color("e08a12"))
				Ses.flas_de()
				continue
		e.erase("ihtar")
		gir.append(e)
	if not gir.is_empty(): s.dal(gir)

## Uyarıya uyup silahını bırakanlar. Elebaşı teslim olmaz; tek kalan daha çabuk bırakır.
func _teslim_dene(i: int, pay: float) -> void:
	var l: Array = s.kisiler.filter(func(a): return a.nokta == i and a.can > 0 and not a.get("lider", false))
	var k := 0
	for a in l:
		if randf() > pay * s.plan.get("teslim", 1.0) * (1.6 if l.size() == 1 else 1.0) / _zor(): continue
		a.can = 0.0
		a.teslim = true
		k += 1
		s.seslen(a.p, "Teslim!", 1.6, Color("1d7a4c"))
	if k: s.teslim_say += k

func flas_sonu(i: int) -> void: _teslim_dene(i, TESLIM_F)

## Bu şüpheliye ateş edilebilir mi? Uyarı süresi dolmadan yalnız ateş açana karşılık verilir.
func serbest(a: Dictionary) -> bool:
	if s._zaman - a.get("ates_an", -9.0) < 4.0: return true
	if _iceride(a, a.nokta): return s._zaman >= s.noktalar[a.nokta].get("serbest", 0.0)
	# Koridorda karşılaşma: önce kısa uyarı.
	if not a.has("uyar"):
		a.uyar = s._zaman
		s.seslen(a.p, "DUR! AT SİLAHINI!", 1.2)
	return s._zaman - a.uyar > .8

## Odaya giriş. Herkes birden dalmaz: ilk ikisi kapı pervazından başını uzatıp ateş eder,
## görünen tehdit bitince içeri girer. Sonraki ikisi kapıda, kalanlar koridorda bekler.
func yayil(e: Dictionary, i: int) -> void:
	var n: Dictionary = s.noktalar[i]
	var y := signf(n.p.x)
	var duvar: bool = s.oda_no(e.p) < 0 and absf(e.p.x) > 11
	e.nokta = i
	e.p = n.p + Vector2(-y * 1.6, .9)
	e.odagir = {"oda": i, "sn": 0.0, "faz": "bak", "duvar": duvar, "ic": [], "kapi": []}
	_kapi_sirasi(e)
	for u in _bosta(e): u.nis = randf_range(.05, .3)
	if duvar: _dal(e)          # duvar patlayınca beklemek baskını boşa harcar
	# Baskın duyulduysa kapıyı kollarlar: ilk atış neredeyse hemen gelir.
	var pusu: bool = s.alarm > 4.0 and n.sersem <= 0
	for a in s.kisiler:
		if a.nokta != i: continue
		a.bek = randf_range(.12, .35) if pusu else randf_range(.35, .7)
		a.tas = 0.0 if not pusu else randf_range(.8, 1.6)

## Kapının iki yanındaki yer: yan -1 ya da 1.
func _pervaz(g: Dictionary, yan: float, dis := 0.0) -> Vector2:
	var n: Dictionary = s.noktalar[g.oda]
	var y := signf(n.p.x)
	return Vector2(y * (1.75 if not g.duvar else Joh.DIS + .4), n.p.y + yan * (1.15 + dis))

## Boştaki ilk iki kişi kapıya geçer. Kalkanlı varsa önce o.
func _kapi_sirasi(e: Dictionary) -> void:
	var g: Dictionary = e.odagir
	g.kapi = g.kapi.filter(func(u): return not u.yere and u.gorev == null and u.tutsak == null)
	var l := _bosta(e).filter(func(u): return not u in g.ic and not u in g.kapi)
	l.sort_custom(func(a, b): return a.no < b.no)
	while g.kapi.size() < 2 and not l.is_empty():
		var u: Dictionary = l.pop_front()
		u.yan = 1.0 if g.kapi.is_empty() or g.kapi[0].get("yan", 1.0) < 0 else -1.0
		g.kapi.append(u)
		u.yol = s.yol(u.p, _pervaz(g, u.yan)) if u.p.distance_to(_pervaz(g, u.yan)) > .3 else []
	for j in l.size():
		var q: Vector2 = _pervaz(g, 1.0 if j % 2 == 0 else -1.0, .8 + (j / 2) * .72)
		if l[j].p.distance_to(q) > .5 and l[j].yol.is_empty(): l[j].yol = s.yol(l[j].p, q)

## Kapıdaki iki kişi içeri girer, yerlerini arkadakiler alır.
func _dal(e: Dictionary, en_cok := 2) -> void:
	var g: Dictionary = e.odagir
	var n: Dictionary = s.noktalar[g.oda]
	var y := signf(n.p.x)
	g.faz = "ic"
	for j in mini(en_cok, g.kapi.size()):
		var u: Dictionary = g.kapi.pop_front()
		var dolu: Array = g.ic.map(func(o): return o.get("yer", -1))
		var yer: int = 2 if s.oncu(e, u) else 0
		while yer in dolu and dolu.size() < YAYIL.size(): yer = (yer + 1) % YAYIL.size()
		u.yer = yer
		var k: Vector2 = YAYIL[yer]
		if g.duvar: k.x = -k.x
		u.egik = 0.0
		u.erase("bak")
		u.erase("uzan")
		u.gec = j * .22
		u.yol = s.yol(u.p, n.p + Vector2(k.x * y, k.y))
		g.ic.append(u)
	g.sn = 0.0
	_kapi_sirasi(e)

func _tehdit(i: int) -> bool: return s.kisiler.any(func(a): return a.nokta == i and a.can > 0 and a.git <= 0 and _iceride(a, i))

## Kapıdaki akış: bak, ateş et, çekil; tehdit bitince gir; içeride eksik kalırsa kapıdan tamamla.
func girisler(dt: float) -> void:
	for e in s.ekipler:
		if not e.has("odagir"): continue
		var g: Dictionary = e.odagir
		if e.nokta != g.oda or s.saglam(e).is_empty():
			for u in e.u:
				u.egik = 0.0
				u.erase("uzan")
			e.erase("odagir")
			continue
		g.sn += dt
		g.ic = g.ic.filter(func(u): return not u.yere)
		_kapi_sirasi(e)
		var var_ := _tehdit(g.oda)
		var y := signf(s.noktalar[g.oda].p.x)
		for u in _bosta(e):
			if u in g.ic: continue
			var uzak: bool = u.p.distance_to(_pervaz(g, u.get("yan", 1.0))) > 1.3
			if not u in g.kapi or g.duvar or uzak or not (u.yol.is_empty() or u.has("bak")):
				u.egik = 0.0
				u.erase("uzan")
				u.erase("bak")
				if uzak and u in g.kapi and u.yol.is_empty(): u.yol = s.yol(u.p, _pervaz(g, u.yan))
				if u.yol.is_empty(): u.yon = PI if u.no % 2 else 0.0      # koridorun iki ucunu kollar
				continue
			# Bir uzanır, bir çekilir; ikisi aynı anda açıkta kalmaz.
			var c := fposmod(g.sn + (.62 if u.yan < 0 else 0.0), 1.34)
			u.uzan = var_ and c < .86
			u.yol = []
			if not var_: u.yon = s._yone(Vector2(y, -u.yan * .35))
		if g.faz == "bak":
			if g.sn > .7 and not var_ or g.sn > BAK: _dal(e)
			continue
		var bos: int = g.ic.filter(func(u): return u.gorev == null and u.tutsak == null).size()
		var is_: bool = var_ or s.isaretler.any(func(x): return x.oda == g.oda and not x.tamam and not x.cikis)
		if is_ and bos < 2 and g.sn > .8: _dal(e, 2 - bos)

## Pervazdan uzanıp çekilme her adımda işlenir, hareket kesik kesik olmaz.
func _egil(dt: float) -> void:
	for e in s.ekipler:
		if not e.has("odagir"): continue
		var g: Dictionary = e.odagir
		var n: Dictionary = s.noktalar[g.oda]
		var y := signf(n.p.x)
		for u in g.kapi:
			if u.yere or not u.has("uzan"): continue
			u.bak = move_toward(u.get("bak", 0.0), 1.0 if u.uzan else 0.0, dt * 6.0)
			var o := smoothstep(0.0, 1.0, u.bak)
			var h := _pervaz(g, u.yan).lerp(Vector2(y * 2.0, n.p.y + u.yan * .8), o)
			u.p = u.p.move_toward(h, dt * 3.6)
			u.egik = u.yan * y * .3 * o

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
func _zor() -> float: return Oyun.pay_zor()

func _iska(p: Vector2) -> Vector2: return p + Vector2.from_angle(randf() * TAU) * randf_range(.6, 1.1)

## Çatışma: herkes gördüğü hedefe ateş eder. Koşan ve siperdeki zor vurulur, koşarken atan da zor vurur.
func catisma(dt: float) -> void:
	_takviye(dt)
	girisler(dt)
	var tim := []
	for e in s.ekipler:
		for u in s.saglam(e): if u.gorev == null and u.tutsak == null and u.get("tasir") == null: tim.append([u, e, e.nokta if e.nokta >= 0 and _iceride(u, e.nokta) else (4 if _koridorda(u.p) else -1)])
	# Hedefin bulunduğu bölge: 0-3 oda, 4 koridor
	var hedef := []
	for a in s.kisiler: if a.can > 0 and a.git <= 0: hedef.append([a, a.nokta if _iceride(a, a.nokta) else (4 if _koridorda(a.p) else -1)])
	for x in tim:
		if x[2] < 0: continue
		var u: Dictionary = x[0]
		var h = null
		for b in hedef:
			var a: Dictionary = b[0]
			if b[1] == x[2] and a.can > 0 and serbest(a) and not s.engel.keser(u.p, a.p, 1.3) and (h == null or a.p.distance_to(u.p) + (a.no % 5) * .3 * (u.no % 2) < h.p.distance_to(u.p)): h = a
		if h == null: continue
		u.yon = s._yone(h.p - u.p)
		u.nis = u.get("nis", .2) - dt
		if u.nis > 0: continue
		u.nis = randf_range(.39, .63)
		var sans: float = .92 - u.p.distance_to(h.p) * .02
		if s.noktalar[h.nokta].sersem <= 0: sans -= .34 if not h.yol.is_empty() else .22
		if u.hareket: sans -= .1
		var siper: bool = u.get("bak", 0.0) > .5      # pervaza yaslanan daha isabetli atar
		if siper: sans += .1
		var seri: int = s.otomatik(x[1], u)
		u.ates_an = s._zaman
		if randf() > sans:
			s._ates(u.p, _iska(h.p), false, seri)
			continue
		s._ates(u.p, h.p, false, seri)
		h.can -= (1.7 if siper else 1.45) * s.beceri()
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
		if not lider and ic.size() >= 2 and hedef.filter(func(x): return x[0].nokta == a.nokta and x[0].can > 0).size() == 1 and randf() < dt * .22:
			a.can = 0.0
			continue
		a.tas = a.get("tas", 0.0) - dt * (1.6 if s._zaman - a.get("vurul", -9.0) < .4 else 1.0)
		if a.tas <= 0 and a.yol.is_empty(): _tasin(a)
		a.kilit = minf(1.0, a.get("kilit", 0.0) + dt * .5)
		a.bek -= dt
		if a.bek > 0: continue
		a.bek = (.58 if lider else .79) * randf_range(.8, 1.2) * _zor()
		a.ates_an = s._zaman
		var sans: float = (.76 if lider else .64) + (1 - _zor()) * .4 + a.kilit * .22 - a.p.distance_to(v[0].p) * .015 - (.2 if not a.yol.is_empty() else 0.0)
		if v[0].has("bak") and v[0].bak > 0: sans *= PERVAZ
		if randf() > sans:
			s._ates(a.p, _iska(v[0].p), true, 3 if lider or a.no % 3 == 0 else 1)
			continue
		s._ates(a.p, v[0].p, true, 3 if lider or a.no % 3 == 0 else 1)
		s._vur(v[0], v[1], HASAR * (1.0 if s.joh == null else s.joh.paket[6]) * s.plan.get("hasar", 1.0) / _zor())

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
			if e.get("cev", -1) > 0 or e.get("yedek", false) or e.get("cevre", false) and not s.kisiler.is_empty(): continue
			var b := _bosta(e)
			if b.size() < 3 and not s.kisiler.is_empty(): continue
			for u in b: if u.p.distance_to(t.p) < 14 and (en == null or u.p.distance_to(t.p) < en.p.distance_to(t.p)): en = u
		if en == null: continue
		s._yanina(en, t, "gozalti")
		en.yol = s.yol(en.p, t.p + (en.p - t.p).normalized() * .7)
		en.mud = 1.1

## Kat değişirken kelepçeliler alt kattaki ekibe bırakılır.
func kat_degis() -> void:
	for e in s.ekipler: e.ort = -1
	for e in s.ekipler: for u in e.u: if u.tutsak != null and u.tutsak.has("oda"): s._birak_tutsak(u)
	for t in s.sahne:
		if not t.has("oda"): continue
		if t.has("arac"): s.gozalti.vazgec(t)
		t.sn = 0.0
	s.tahliye.bitir()
	_haz = 0.0
	_tak = 3.0

func yazi() -> String: return "Hemen gir" if s.kusatma != null and s.kusatma.dis else "Geri çekil"

## [kod, düğme yazısı, simge, açıklama]
const GIRIS := [["teslim", "Teslim çağrısı", "megafon", "Yavaş. En çok kişi teslim olur ama kalanlar hazır bekler."],
	["flas", "Flaşla gir", "hedef", "Hızlı uyarı, sonra flaş. Flaş sayısı sınırlı."],
	["sessiz", "Sessiz gir", "kapi", "Uyarı yok, flaş harcamaz. Şaşırırlar ama daha çok çatışma çıkar."]]

## Giriş biçimini seçer; baskın başlamadıysa ya da durduysa başlatır.
func sec_giris(kod: String) -> void:
	giris = kod
	if not oto: bas()
	else: s.soyle({"teslim": "Timler kapıda teslim çağrısı yapacak.", "flas": "Timler flaşla girecek.", "sessiz": "Timler sessiz girecek."}[kod])

func ipucu() -> String:
	if s.kusatma != null and s.kusatma.dis: return "Timler toplanıyor. Beklemeden girmek için Hemen gir." if oto else "Nasıl girileceğini seç. Çevre kendiliğinden sarılıyor."
	if s.kayip()[0] > 0: return s.kayip_yazi() + ("Geri çekil, yaralılar toparlansın." if oto else "Yaralılar toparlanınca giriş biçimini seçip sürdür.")
	return "Timler odaları sırayla temizliyor. Tim seçip odaya dokunarak yön verebilirsin." if oto else "Sürdürmek için giriş biçimini seç ya da tim seçip odaya dokun."
