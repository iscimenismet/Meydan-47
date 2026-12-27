class_name Duzen
extends RefCounted
## Toplumsal olay düzeni. Üç hâli vardır: emir yokken kalabalığın karşısında sıra (hat), Müdahale ve Sakinleştir'de
## doğrudan içeri giriş (gir), yalnız Gözaltı düzeni emrinde çember (sar).
## Teçhizatı atış yapan ekipler (gaz fişeği, ses bombası) emir beklemeden atar.

const ARALIK := 3.2             # çemberde iki görevlinin en çok açılacağı mesafe
const SIK := .95                # en sık diziliş; sığmayan arka sıraya geçer
const ARKA := 1.75              # arka çemberin öndekine uzaklığı
const ORNEK := 72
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

## Noktadaki ekipleri yerleştirir: kalabalık varsa sarar, yoksa sıraya dizer.
func kur(i: int) -> void:
	var k := kip()
	if k == "sar" and sar(i): return
	var o := _olc(i)
	s.noktalar[i].erase("cem")
	s.noktalar[i].erase("cem_a")
	for e in s.ekipler: if e.nokta == i: birak(e)
	if k == "gir" and not o.is_empty(): return _gir(i)
	var p: Vector2 = s.noktalar[i].p + Vector2(0, 2.2) if o.is_empty() else o[0] + Vector2(0, o[1] + 4.0)
	for x in yerler(s.ekipler.filter(func(e): return e.nokta == i and not s.saglam(e).is_empty()), p, 13.0): s._diz(x[0], s.yola_cek(x[1]))

## Kavga ve önlemde o anki düzen: sar, gir ya da hat. Öbür görevlerde boş.
func kip() -> String:
	if s.sokak != null or s.savunma != null or not s.tur in ["fight", "guard"]: return ""
	if s.gozalti.hep: return "sar"
	return "gir" if s.satir != null and s.satir.yontem in ["calm", "baton", "plastic", "gas"] else "hat"

## Ekibin noktasında kavga sürüyor: kelepçeliler diz çöküp bekler, araca nokta temizlenince götürülür.
func mesgul(e: Dictionary) -> bool: return kip() == "gir" and e.nokta >= 0 and s.kisiler.any(func(a): return a.nokta == e.nokta and a.git == 0)

func birak(e: Dictionary) -> void:
	e.erase("cem")
	for u in e.u:
		u.erase("yuva")
		u.erase("hdf")

## Çemberde yerini alan görevlilerin oranı yeterli mi.
func kapali() -> bool:
	var n := 0
	var y := 0
	for x in s.herkes():
		if not x[0].has("yuva") or not _musait(x[0]): continue
		n += 1
		if x[0].p.distance_to(x[0].yuva) < 1.6: y += 1
	return n == 0 or y >= n * .75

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

## Kalabalığın ortası ve sarma yarıçapı.
func _olc(i: int) -> Array:
	var l: Array = s.kisiler.filter(func(a): return a.nokta == i and a.git == 0 and a.gecikme <= 0 and not a.silah)
	if l.is_empty(): return []
	var c := Vector2.ZERO
	for a in l: c += a.ev
	c /= l.size()
	var d: Array = l.map(func(a): return a.ev.distance_to(c))
	d.sort()
	var ust: float = d[d.size() / 2] * 1.8 + 2.0      # tek başına uzakta duran çemberi büyütmez
	var r := 0.0
	for x in d: if x <= ust: r = x
	return [c, clampf(r + 1.5, 2.7, 10.5)]

func sar(i: int) -> bool:
	if s.sokak != null or s.savunma != null or not s.tur in ["fight", "guard"]: return false
	var o := _olc(i)
	var l := ekipleri(i)
	if o.is_empty() or l.is_empty(): return false
	var c: Vector2 = o[0]
	var on := []
	var arka := []
	var kalkanli: bool = l.any(func(e): return onde(e))
	var yon := Vector2.ZERO
	for e in sirali(l):
		e.cem = c
		e.cem_r = o[1]
		for u in s.saglam(e):
			if not _musait(u): continue
			yon += (u.p - c).normalized()
			(on if onde(e) or not kalkanli else arka).append(u)
	var n: Dictionary = s.noktalar[i]
	if not n.has("cem_a"): n.cem_a = yon.angle() if yon.length() > .3 else PI / 2
	n.cem = [c, o[1], on.size() + arka.size()]
	var fazla := _halka(on, c, o[1], n.cem_a)
	_halka(fazla + arka, c, o[1] + (ARKA if not (fazla + arka).is_empty() else 0.0), n.cem_a)
	for e in l:
		var g: Array = s.saglam(e).filter(func(u): return u.has("yuva"))
		if not g.is_empty(): e.p = g[0].yuva
	return true

## Görevlileri çembere eşit dağıtır, sığmayanları döndürür.
func _halka(l: Array, c: Vector2, r: float, a0: float) -> Array:
	if l.is_empty(): return []
	var yarim := minf(PI, l.size() * ARALIK / r / 2)
	var aci := []
	for j in ORNEK:
		var a := (j + .5) / ORNEK * TAU - PI
		if absf(a) > yarim: continue
		var p := c + Vector2.from_angle(a0 + a) * r
		if s.yola_cek(p).distance_to(p) < .8 and s.engel.cikis(p).length() < .02 and not s.engel.kapali(c, p): aci.append(a)
	if aci.is_empty(): aci.append(0.0)
	var sigar := maxi(1, int(aci.size() * TAU / ORNEK * r / SIK))
	var fazla := l.slice(sigar)
	l = l.slice(0, sigar)
	var ac := func(u): return wrapf((u.p - c).angle() - a0, -PI, PI)
	l.sort_custom(func(x, y): return ac.call(x) < ac.call(y))
	for j in l.size():
		var u: Dictionary = l[j]
		u.yuva = c + Vector2.from_angle(a0 + aci[int((j + .5) / l.size() * aci.size())]) * r
		u.erase("izle")
		u.yuva_a = a0
		if u.p.distance_to(u.yuva) > .5: u.yol = _dolan(u, c, r)
	return fazla

## Kalabalığın içinden değil, çevresinden dolaşan yol.
func _dolan(u: Dictionary, c: Vector2, r: float) -> Array:
	var a: float = wrapf((u.p - c).angle() - u.yuva_a, -PI, PI)
	var b: float = wrapf((u.yuva - c).angle() - u.yuva_a, -PI, PI)
	var y := []
	if absf(b - a) > .45:
		var kac := ceili(absf(b - a) / .5)
		for k in kac: y.append(s.engel.bosalt(s.yola_cek(c + Vector2.from_angle(u.yuva_a + lerpf(a, b, float(k) / kac)) * (r + 1.0))))
	y.append(u.yuva)
	# Halka duvarla ya da çitle kesiliyorsa sokak ağından gidilir.
	var once: Vector2 = u.p
	for p in y:
		if s.engel.kapali(once, p): return s.yol(u.p, u.yuva)
		once = p
	if u.p.distance_to(y[0]) > 9: return s.yol(u.p, y[0]) + y.slice(1)
	return s.engel.kacin(u.p, y)

## İşi biten görevli yerine döner.
func donus(u: Dictionary, e: Dictionary) -> Array:
	if e.has("cem") and u.has("yuva"): return _dolan(u, e.cem, e.cem_r)
	if kip() == "gir" and e.nokta >= 0: return []
	return s.yol(u.p, e.p)

func adim(dt: float) -> void:
	_atis -= dt
	if s.kisiler.size() > 0 and _atis <= 0: _kendi_ates()
	_tik -= dt
	if s.yarma.aktif(): return      # gedik kapanana kadar çember yerinde kalır
	var k_ := kip()
	if k_ == "": return
	if k_ != _kip:
		_kip = k_
		for i in s.noktalar.size(): if not s.noktalar[i].tamam and not ekipleri(i).is_empty(): kur(i)
	if _tik > 0: return
	_tik = .8 if k_ == "sar" else .35
	if k_ == "gir":
		for i in s.noktalar.size(): if not s.noktalar[i].tamam: _gir(i)
		if s.tur == "guard": _sahipsiz()
	if k_ != "sar": return
	for i in s.noktalar.size():
		var n: Dictionary = s.noktalar[i]
		if n.tamam: continue
		var l := ekipleri(i).filter(func(e): return e.izin)
		var o := _olc(i)
		if l.is_empty() or o.is_empty(): continue
		var say := 0
		for e in l: for u in e.u: if _musait(u): say += 1
		var k: Array = n.get("cem", [])
		if k.is_empty() or k[0].distance_to(o[0]) > 1.3 or absf(k[1] - o[1]) > .8 or absi(k[2] - say) > 2 or l.any(func(e): return not e.has("cem")):
			sar(i)
			continue
		for e in l: for u in s.saglam(e):
			if _musait(u) and u.has("yuva") and u.yol.is_empty() and u.salla <= 0 and u.p.distance_to(u.yuva) > 1.3: u.yol = _dolan(u, k[0], k[1])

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
			if e.nokta >= 0: s.noktalar[e.nokta].erase("cem")
			return
		if e.don == "plastik" or e.gaz > 0: continue
		var a = _hedef(e, 14.0 if e.don == "gazatar" else 10.5)
		if a == null: continue
		if e.don == "gazatar": s.gaz_at(a.p, e)
		else: s._ses_bombasi(e, a)
		_atis = SONRA
		return
