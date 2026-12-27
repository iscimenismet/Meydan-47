class_name Duzen
extends RefCounted
## Toplumsal olay düzeni. Kalkanlılar önde, polis arkada durur; kavgada ekipler kalabalığı çember olup sarar.
## Teçhizatı atış yapan ekipler (gaz fişeği, ses bombası) emir beklemeden atar.

const ARALIK := 3.2             # çemberde iki görevlinin en çok açılacağı mesafe
const SIK := .95                # en sık diziliş; sığmayan arka sıraya geçer
const ARKA := 1.75              # arka çemberin öndekine uzaklığı
const ORNEK := 72
const SONRA := 1.1              # ekipler arası atış aralığı

var s                           # Saha
var _tik := 0.0
var _atis := 0.0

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
	if not sar(i):
		for x in yerler(s.ekipler.filter(func(e): return e.nokta == i and not s.saglam(e).is_empty()), s.noktalar[i].p + Vector2(0, 2.2), 13.0): s._diz(x[0], s.yola_cek(x[1]))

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
	return s.yol(u.p, e.p)

func adim(dt: float) -> void:
	_atis -= dt
	if s.kisiler.size() > 0 and _atis <= 0: _kendi_ates()
	_tik -= dt
	if s.yarma.aktif(): return      # gedik kapanana kadar çember yerinde kalır
	if _tik > 0 or s.sokak != null or s.savunma != null or not s.tur in ["fight", "guard"]: return
	_tik = .8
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
			if _musait(u) and u.has("yuva") and u.yol.is_empty() and u.salla <= 0 and u.p.distance_to(u.yuva) > 1.3 and not (s.satir.yontem == "baton" and u.hd < 3): u.yol = _dolan(u, k[0], k[1])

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
