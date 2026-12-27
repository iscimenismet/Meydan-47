class_name Duzen
extends RefCounted
## Toplumsal olay düzeni. İki hâli vardır: emir yokken kalabalığın karşısında sıra (hat), Müdahale ve Sakinleştir'de
## doğrudan içeri giriş (gir).
## Teçhizatı atış yapan ekipler (gaz fişeği, ses bombası) emir beklemeden atar.

const YAKIN := 1.2              # içeri giren görevlinin kişiye uzaklığı
const ATICI := ["gazatar", "ses", "plastik"]
const SONRA := 1.1              # ekipler arası atış aralığı

var s                           # Saha
var _tik := 0.0
var _atis := 0.0
var _kip := ""
var _no := 0

func _init(saha) -> void: s = saha

static func onde(e: Dictionary) -> bool: return e.tip in Saha.KALKANLI and e.don in ["kalkan", "cop", ""]
static func cevik(e: Dictionary) -> bool: return e.tip in Uniforma.DONANIMLI

## Kalkanlılar önce gelir; atıcı çevik onların, polis en arkadadır.
static func _sirasi(e: Dictionary) -> int: return e.no + (0 if onde(e) else 100 if cevik(e) else 200)
static func sirali(l: Array) -> Array:
	var o := l.duplicate()
	o.sort_custom(func(a, b): return _sirasi(a) < _sirasi(b))
	return o

## Ekipleri yan yana, sığmayanı arkaya dizer: [ekip, yer]. Ön yüz kuzeydir. Polis kalkanlılarla aynı sıraya girmez.
func yerler(l: Array, p: Vector2, en: float) -> Array:
	var sira := []
	var gen := 0.0
	var son := -1
	for e in sirali(l):
		var g: float = s._sutun(e) + .7
		var on := int(onde(e))
		if sira.is_empty() or gen + g > en or on != son:
			sira.append([])
			gen = 0.0
		sira[-1].append([e, g])
		gen += g
		son = on
	var y := []
	var der := 0.0
	for r in sira:
		var top: float = r.reduce(func(t, x): return t + x[1], 0.0)
		var x0 := -top / 2
		var kat := 1
		for x in r:
			y.append([x[0], p + Vector2(x0 + x[1] / 2, der)])
			x0 += x[1]
			kat = maxi(kat, ceili(s.saglam(x[0]).size() / float(s._sutun(x[0]))))
		der += kat * 1.05 + .7
	return y

func _musait(u: Dictionary) -> bool: return not u.yere and u.gorev == null and u.tutsak == null and u.get("kap") == null and not u.has("nam") and not u.has("hav")

func ekipleri(i: int) -> Array:
	return s.ekipler.filter(func(e): return e.nokta == i and e.mod != "bekle" and e.tip != "medic" and not s.geride(e) and not s.saglam(e).is_empty())

## Noktadaki ekipleri yerleştirir: emir varsa içeri sokar, yoksa sıraya dizer.
func kur(i: int) -> void:
	var k := kip()
	var o := _olc(i)
	for e in s.ekipler: if e.nokta == i: birak(e)
	if k == "gir" and not o.is_empty(): return _gir(i)
	var p: Vector2 = s.noktalar[i].p + Vector2(0, 2.2) if o.is_empty() else o[0] + Vector2(0, o[1] + 4.0)
	for x in yerler(s.ekipler.filter(func(e): return e.nokta == i and not s.saglam(e).is_empty()), p, 13.0): s._diz(x[0], s.yola_cek(x[1]))

## Kavga ve önlemde o anki düzen: gir ya da hat. Öbür görevlerde boş.
func kip() -> String:
	if s.sokak != null or s.savunma != null or not s.tur in ["fight", "guard"]: return ""
	return "gir" if s.satir != null and s.satir.yontem in ["calm", "baton", "plastic", "gas"] else "hat"

## Ekibin noktasında kavga sürüyor: kelepçeliler diz çöküp bekler, araca nokta temizlenince götürülür.
func mesgul(e: Dictionary) -> bool: return kip() == "gir" and e.nokta >= 0 and s.kisiler.any(func(a): return a.nokta == e.nokta and a.git == 0)

func birak(e: Dictionary) -> void:
	for u in e.u: u.erase("hdf")

## Herkes kalabalıktan birine yönelir. Sakinleştirirken iki tarafın arasına, müdahalede doğrudan kişinin dibine girilir.
## Atış yapan ekip karışmaz, geride durur.
func _gir(i: int) -> void:
	var l: Array = s.kisiler.filter(func(a): return a.nokta == i and a.git == 0 and a.gecikme <= 0 and not a.silah and a.can > 0)
	if l.is_empty(): return
	_no += 1
	for a in l:
		a.ist = 0
		a.ist_no = _no
	var o := _olc(i)
	var bos := []
	for e in sirali(ekipleri(i)):
		if not e.izin: continue
		var g: Array = s.saglam(e)
		var geri: bool = e.tip == "liaison" and s.satir.yontem != "calm" or e.don in ATICI and e.ates
		var orta := Vector2.ZERO
		for j in g.size():
			var u: Dictionary = g[j]
			orta += u.p / g.size()
			if not _musait(u) or u.salla > 0: continue
			if geri:
				var y: Vector2 = (e.p - o[0]).normalized() if e.p.distance_to(o[0]) > .5 else Vector2.DOWN
				var h: Vector2 = o[0] + y * (o[1] + 4.5) + y.orthogonal() * (j - (g.size() - 1) / 2.0) * 1.05
				_yuru(u, s.engel.bosalt(s.yola_cek(h)), .9)
				continue
			var a = u.get("hdf")
			if a != null and a.get("ist_no", 0) == _no and a.ist < 3:
				u.hdf_k = a.ist
				a.ist += 1
			else: bos.append(u)
		e.p = orta
	for u in bos:
		var en: Dictionary = l[0]
		var m := 1e9
		for a in l:
			var d: float = u.p.distance_to(a.p) + a.ist * 5.0
			if d < m:
				m = d
				en = a
		u.hdf = en
		u.hdf_k = en.ist
		en.ist += 1
	for e in ekipleri(i):
		for u in s.saglam(e):
			if u.get("hdf") != null and _musait(u) and u.salla <= 0: _yuru(u, _yaninda(u, u.hdf), .55)

## Önlemde başında kimse olmayan kavgaya, oyuncu birini yollamazsa, işi olmayan en yakın ekip kendi gider.
const SAHIPSIZ := 6.0
func _sahipsiz() -> void:
	for i in s.noktalar.size():
		var n: Dictionary = s.noktalar[i]
		if n.tamam or not s.kisiler.any(func(a): return a.nokta == i and a.git == 0) or not ekipleri(i).is_empty():
			n.bos_sn = 0.0
			continue
		n.bos_sn = n.get("bos_sn", 0.0) + .35
		if n.bos_sn < SAHIPSIZ: continue
		n.bos_sn = 0.0
		var en = null
		for e in s.ekipler:
			if e.nokta < 0 or e.mod == "bekle" or e.tip == "medic" or s.geride(e) or s.saglam(e).is_empty() or s.kisiler.any(func(a): return a.nokta == e.nokta and a.git == 0): continue
			if en == null or e.p.distance_squared_to(n.p) < en.p.distance_squared_to(n.p): en = e
		if en == null: continue
		s.bolgeye(en, i)
		s.soyle("%s ekibi kavgaya geçiyor: %s." % [s.harf(en), n.ad], 4)

## Görevlinin duracağı yer. Aynı kişiye gelen ikinci ve üçüncü görevli yana açılır.
func _yaninda(u: Dictionary, a: Dictionary) -> Vector2:
	var y: Vector2 = u.p - a.p
	if s.satir.yontem == "calm" and a.taraf != 0: y = Vector2(-a.taraf, 0)
	y = y.normalized() if y.length() > .1 else Vector2.DOWN
	return s.engel.bosalt(a.p + y.rotated([0.0, .95, -.95, 1.9][mini(u.hdf_k, 3)]) * YAKIN)

func _yuru(u: Dictionary, h: Vector2, pay: float) -> void:
	var d: float = u.p.distance_to(h)
	if d < pay: return
	if not u.yol.is_empty() and u.yol[-1].distance_to(h) < .6: return
	u.erase("izle")
	u.yol = s.yol(u.p, h) if d > 10 or s.engel.kapali(u.p, h) or s.engel.keser(u.p, h) else [h]
	if d > 2.5 and d < 16: u.kos = s._zaman + 1.2

## Kalabalığın ortası ve yarıçapı.
func _olc(i: int) -> Array:
	var l: Array = s.kisiler.filter(func(a): return a.nokta == i and a.git == 0 and a.gecikme <= 0 and not a.silah)
	if l.is_empty(): return []
	var c := Vector2.ZERO
	for a in l: c += a.ev
	c /= l.size()
	var d: Array = l.map(func(a): return a.ev.distance_to(c))
	d.sort()
	var ust: float = d[d.size() / 2] * 1.8 + 2.0      # tek başına uzakta duran ölçüyü büyütmez
	var r := 0.0
	for x in d: if x <= ust: r = x
	return [c, clampf(r + 1.5, 2.7, 10.5)]

## İşi biten görevli yerine döner.
func donus(u: Dictionary, e: Dictionary) -> Array:
	if kip() == "gir" and e.nokta >= 0: return []
	return s.yol(u.p, e.p)

func adim(dt: float) -> void:
	_atis -= dt
	if s.kisiler.size() > 0 and _atis <= 0: _kendi_ates()
	_tik -= dt
	var k_ := kip()
	if k_ == "": return
	if k_ != _kip:
		_kip = k_
		for i in s.noktalar.size(): if not s.noktalar[i].tamam and not ekipleri(i).is_empty(): kur(i)
	if _tik > 0: return
	_tik = .35
	if k_ == "gir":
		for i in s.noktalar.size(): if not s.noktalar[i].tamam: _gir(i)
		if s.tur == "guard": _sahipsiz()
# --- Kendiliğinden atış --------------------------------------------------------

## En kalabalık yeri seçer; az kişi kaldıysa cephane harcanmaz.
func _hedef(e: Dictionary, menzil: float):
	var g: Array = s.saglam(e)
	if g.is_empty(): return null
	var l: Array = s.kisiler.filter(func(a): return a.git == 0 and not a.silah and a.gecikme <= 0 and not a.has("bekle") and a.p.distance_to(g[0].p) < menzil and (s.sokak == null or s.sokak.siper(a) > .4))
	if l.size() < 3: return null
	var en = null
	var m := 0
	for j in mini(l.size(), 10):
		var a: Dictionary = l.pick_random()
		if s._efekt.any(func(f): return f.tur == "gaz" and f.p.distance_to(a.p) < 3.5): continue
		var k: int = l.filter(func(b): return b.p.distance_squared_to(a.p) < 14).size()
		if k > m:
			m = k
			en = a
	return en

func _kendi_ates() -> void:
	for e in s.ekipler:
		if not e.ates or e.degis > 0 or not e.don in ["gazatar", "ses", "plastik"] or s.saglam(e).is_empty(): continue
		var tur: String = Saha.DONANIM[e.don][4]
		if e.mermi[tur] <= 0:
			var ne: String = Saha.DONANIM[e.don][0].to_lower()
			s.donat(e, "kalkan")
			s.soyle("%s ekibinin cephanesi bitti (%s). Kalkana döndü." % [s.harf(e), ne], 4)
			return
		if e.don == "plastik" or e.gaz > 0: continue
		var a = _hedef(e, 14.0 if e.don == "gazatar" else 10.5)
		if a == null: continue
		if e.don == "gazatar": s.gaz_at(a.p, e)
		else: s._ses_bombasi(e, a)
		_atis = SONRA
		return
