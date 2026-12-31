class_name Tahliye
extends RefCounted
## Yaralanan görevliyi iki arkadaşı taşır: bina baskınında dışarı, açık alandaki silahlı olayda
## hattın gerisine. Ambulans yaralıyı ancak orada tedavi eder. Taşıyanlar bu sırada ateş etmez.

const HIZ := 2.1
const BEKLEME := 14.0         # taşıyacak kimse bulunamazsa yaralı yerinde tedavi edilebilir
const GERI := 18.5            # açık alanda yaralıların toplandığı çizgi; şüpheliler kuzeyde

var s                         # Saha
var isler := []               # {w, e, k: [u, u], yol}
var _tik := 0.0

func _init(saha) -> void: s = saha

## Ambulans bu yaralıya bakabilir mi?
func tedaviye_hazir(w: Dictionary) -> bool: return w.get("disarda", false) or not _tasiniyor(w) and s._zaman - w.get("dustu", s._zaman) > BEKLEME

func _tasiniyor(w: Dictionary) -> bool: return isler.any(func(t): return is_same(t.w, w))

## Yaralının odasında silahlı varken yanına gidilmez.
func _guvenli(w: Dictionary) -> bool:
	var i: int = s.oda_no(w.p)
	return i < 0 or not s.kisiler.any(func(a): return a.nokta == i and a.can > 0 and a.git <= 0 and s.oda_no(a.p) == i)

func _bos(u: Dictionary, e: Dictionary) -> bool:
	return not u.yere and u.gorev == null and u.tutsak == null and u.get("tasir") == null and u.get("kap") == null and not e.tip in ["medic", "fire", "rescue"]

func adim(dt: float) -> void:
	for t in isler.duplicate(): _ilerlet(t, dt)
	_tik -= dt
	if _tik > 0: return
	_tik = .4
	for e in s.ekipler:
		for w in e.u:
			if not w.yere:
				w.erase("dustu")
				w.erase("disarda")
				continue
			if not w.has("dustu"): w.dustu = s._zaman
			if w.get("disarda", false) or _tasiniyor(w) or not _guvenli(w): continue
			_ata(w, e)

## En yakın iki boş görevli; önce kendi timinden.
func _ata(w: Dictionary, e: Dictionary) -> void:
	var l := []
	for x in s.ekipler:
		if x != e and (x.get("yedek", false) or x.get("cevre", false)): continue      # çember yerinden oynamaz
		for u in x.u: if _bos(u, x) and u.p.distance_to(w.p) < 16: l.append([u.p.distance_to(w.p) + (0.0 if is_same(x, e) else 4.0), u, x])
	if l.size() < 3: return           # içeride nöbet tutacak en az bir kişi kalmalı
	l.sort_custom(func(a, b): return a[0] < b[0])
	var t := {"w": w, "e": e, "k": [l[0][1], l[1][1]], "ke": [l[0][2], l[1][2]], "yol": [], "sure": 0.0}
	for j in 2:
		var u: Dictionary = t.k[j]
		var x: Dictionary = t.ke[j]
		u.tasir = w
		u.egik = 0.0
		u.erase("uzan")
		u.erase("bak")
		u.erase("izle")
		u.iz_yol = false
		u.diz = false
		if x.has("odagir"):
			x.odagir.ic.erase(u)
			x.odagir.kapi.erase(u)
		u.yol = s.yol(u.p, w.p)
	isler.append(t)
	s.soyle("İki görevli yaralıyı %s." % ("dışarı çıkarıyor" if s.tur == "bina" else "geriye taşıyor"))

func _ilerlet(t: Dictionary, dt: float) -> void:
	var w: Dictionary = t.w
	var k: Array = t.k
	if not w.yere or k[0].yere or k[1].yere: return _birak(t)
	t.sure += dt
	if t.yol.is_empty():
		# Yanına varınca kaldırırlar; biri yolda takılırsa öbürü beklemez.
		var yakin: int = k.filter(func(u): return u.p.distance_to(w.p) < 1.1).size()
		if yakin < 2 and not (yakin == 1 and t.sure > 6.0):
			for u in k: if u.yol.is_empty() and u.p.distance_to(w.p) >= 1.0: u.yol = s.yol(u.p, w.p)
			if t.sure > 12.0: _birak(t)
			return
		var sira: int = s.ekipler.reduce(func(n, e): return n + e.u.filter(func(u): return u.yere and u.get("disarda", false)).size(), 0)
		t.yol = s.yol(w.p, _toplanma(w, sira))
	var once: Vector2 = w.p
	var h: Vector2 = t.yol[0]
	w.p = w.p.move_toward(h, HIZ * dt)
	if w.p.distance_to(h) < .05: t.yol.pop_front()
	var f: Vector2 = w.p - once
	if f.length() > .001:
		t.yan = f.normalized().orthogonal()
		w.yon = s._yone(-f)
	for j in 2:
		var u: Dictionary = k[j]
		var hedef: Vector2 = w.p + t.get("yan", Vector2.RIGHT) * (.55 if j == 0 else -.55)
		u.p = u.p.move_toward(hedef, (HIZ + 2.5) * dt)
		u.yol = []
		u.hareket = true
		if f.length() > .001: u.yon = s._yone(f)
	if t.yol.is_empty():
		w.disarda = true
		var yer: String = "dışarı çıkarıldı" if s.tur == "bina" else "geriye alındı"
		s.soyle("Yaralı %s." % yer if s.ambulans != null else "Yaralı %s. Ambulans’a bas." % yer, 4)
		_birak(t)

func _birak(t: Dictionary) -> void:
	for j in 2:
		var u: Dictionary = t.k[j]
		u.erase("tasir")
		if not u.yere: u.yol = s.duzen.donus(u, t.ke[j])
	isler.erase(t)

## Yaralının bırakılacağı yer: binanın önü ya da hattın gerisi.
func _toplanma(w: Dictionary, sira: int) -> Vector2:
	if s.tur == "bina": return Vector2(3.0 - (sira % 5) * 1.1, 7.6)
	return Vector2(clampf(w.p.x, -12.0, 12.0) + (sira % 5) * .8 - 1.6, maxf(GERI, w.p.y))

## Kat değişirken yoldaki yaralı dışarı çıkmış sayılır.
func bitir() -> void:
	for t in isler.duplicate():
		t.w.disarda = true
		t.w.p = Vector2(3.0, 7.6)
		_birak(t)
