class_name Engel
extends Node3D
## Sahanın katı cisimleri. Bina, duvar, kapı, eşya, ağaç, siper ve park etmiş araçlar gerçek StaticBody3D'dir;
## kişiler fizik uzayına sorarak bunların dışında tutulur ve kenarından kayarak geçer.
## Katı cisme yakın olmayan kişi için sorgu yapılmaz: boş meydanda ek yük yoktur.

const DUNYA := 1                # herkesi durduran cisimler
const HAT := 2                  # yalnız görevlileri durduran cisimler: kalabalığın bariyerle ilişkisi kurallardadır
const R := .28                  # kişi yarıçapı
const HUCRE := Rect2i(-125, -165, 250, 310)
const SABIR := 2.5              # bu kadar sıkışan kişi kısa süre serbest geçer, olay kilitlenmez

var _yakin := PackedByteArray()
var _govde := {}                # ad -> StaticBody3D
var _kutular := {}              # ad -> [[merkez, boy, açı]]
var _sorgu := PhysicsShapeQueryParameters3D.new()
var _isin := PhysicsRayQueryParameters3D.new()
var _uzay: PhysicsDirectSpaceState3D
var _kova := {}                 # hücre -> o hücreye değen kutular
var gecen := 0                  # serbest geçiş sayısı (deneme ölçümü)
var _dar := false               # son sorguda kişi iki cisim arasında sıkışık mıydı
var _hucre := {}                # pay -> kapalı ızgara noktaları
static var _bicim := {}

var surum := 0                 # kutular değiştikçe artar; yol ağı buna göre yenilenir

func _init() -> void:
	name = "Engel"
	_yakin.resize(HUCRE.size.x * HUCRE.size.y)
	var k := CylinderShape3D.new()
	k.radius = R
	k.height = 1.0
	_sorgu.shape = k
	_sorgu.margin = 0.0

func _enter_tree() -> void: _uzay = get_world_3d().direct_space_state

func _al(ad: String, katman: int) -> StaticBody3D:
	if _govde.has(ad): return _govde[ad]
	var g := StaticBody3D.new()
	g.name = ad
	g.collision_layer = katman
	g.collision_mask = 0
	add_child(g)
	_govde[ad] = g
	_kutular[ad] = []
	return g

## Ada bağlı gövdeyi bütün kutularıyla kaldırır (açılan kapı, değişen kat, yıkılan bariyer).
func sil(ad: String) -> void:
	if not _govde.has(ad): return
	_govde[ad].free()
	for k in _kutular[ad]: k[0] = Vector2(1e6, 1e6)      # kovalarda kalan kayıt etkisizleşir
	_govde.erase(ad)
	_kutular.erase(ad)
	_hucre.clear()
	surum += 1

func kutu(ad: String, p: Vector2, boy: Vector2, aci := 0.0, katman := DUNYA, yuk := 2.6) -> void:
	if minf(boy.x, boy.y) < .04 or not HUCRE.has_point(Vector2i(p)): return
	var g := _al(ad, katman)
	boy = boy.max(Vector2(.16, .16)).snappedf(.02)
	# Boy gerçektir: yatağın, masanın üstünden ateş edilir, duvarın içinden edilmez.
	yuk = snappedf(clampf(yuk, .7, 2.6), .1)
	var bk := Vector3(boy.x, yuk, boy.y)
	if not _bicim.has(bk):
		var b := BoxShape3D.new()
		b.size = bk
		_bicim[bk] = b
	var i := g.create_shape_owner(g)
	g.shape_owner_set_transform(i, Transform3D(Basis(Vector3.UP, -aci), Vector3(p.x, yuk * .5, p.y)))
	g.shape_owner_add_shape(i, _bicim[bk])
	var kay := [p, boy, aci, katman]
	_kutular[ad].append(kay)
	_hucre.clear()
	surum += 1
	# Yakındaki hücreler işaretlenir.
	var w := absf(boy.x * cos(aci)) + absf(boy.y * sin(aci))
	var l := absf(boy.x * sin(aci)) + absf(boy.y * cos(aci))
	for x in range(maxi(floori(p.x - w * .5 - .9), HUCRE.position.x), mini(ceili(p.x + w * .5 + .9), HUCRE.end.x)):
		for y in range(maxi(floori(p.y - l * .5 - .9), HUCRE.position.y), mini(ceili(p.y + l * .5 + .9), HUCRE.end.y)):
			_yakin[(y - HUCRE.position.y) * HUCRE.size.x + x - HUCRE.position.x] = 1
			var h := Vector2i(x, y)
			if _kova.has(h): _kova[h].append(kay)
			else: _kova[h] = [kay]

## Kurucunun topladığı yere oturan kutular.
func izler(ad: String, iz: Array, katman := DUNYA) -> void:
	for k in iz: kutu(ad, Vector2(k[0], k[1]), Vector2(k[2], k[3]), k[4], katman, k[5])

## Çevre listesindeki ağların yere basan ayak izleri. Alçak bitki ve havadaki parça engel sayılmaz.
func liste(ad: String, l: Dictionary) -> void:
	for m: Mesh in l:
		if m.get_aabb().size.y < .62: continue
		var r := Doga._ayak(m)
		if r.size.x < .05 and r.size.y < .05: continue
		for t: Transform3D in l[m]:
			if t.origin.y > .4: continue
			var o := t.basis.get_scale()
			var c := t * Vector3(r.get_center().x, 0, r.get_center().y)
			kutu(ad, Vector2(c.x, c.z), Vector2(r.size.x * o.x, r.size.y * o.z), -t.basis.get_euler().y, DUNYA, m.get_aabb().end.y * o.y)

func ag(ad: String, m: Mesh, p: Vector2, aci: float) -> void: liste(ad, {m: [Transform3D(Basis(Vector3.UP, aci), Vector3(p.x, 0, p.y))]})

func yakin(p: Vector2) -> bool:
	var x := floori(p.x) - HUCRE.position.x
	var y := floori(p.y) - HUCRE.position.y
	return x >= 0 and y >= 0 and x < HUCRE.size.x and y < HUCRE.size.y and _yakin[y * HUCRE.size.x + x] == 1

## Kişiyi cismin dışına çıkaracak itme; değmiyorsa sıfır.
func it(p: Vector2, katman := DUNYA) -> Vector2:
	if _uzay == null or not yakin(p): return Vector2.ZERO
	_sorgu.collision_mask = katman
	_sorgu.transform = Transform3D(Basis(), Vector3(p.x, .8, p.y))
	var l := _uzay.collide_shape(_sorgu, 4)
	var t := Vector2.ZERO
	_dar = false
	for i in range(0, l.size(), 2):
		var f := Vector2(l[i + 1].x - l[i].x, l[i + 1].z - l[i].z)
		if f.x * t.x < -.004 or f.y * t.y < -.004: _dar = true
		# Aynı yöne iten iki cisim iki kat itmez.
		if absf(f.x) > absf(t.x): t.x = f.x
		if absf(f.y) > absf(t.y): t.y = f.y
	return t

## Yerleştirme hesabı kutulardan yapılır: yeni eklenen gövde fizik uzayında ancak sonraki karede görünür.
## Noktayı içine alan kutudan çıkış; boş yerdeyse sıfır.
func cikis(p: Vector2, katman := DUNYA) -> Vector2:
	if not yakin(p): return Vector2.ZERO
	var en := Vector2.ZERO
	for k in _kova.get(Vector2i(p.floor()), []):
		if not k[3] & katman: continue
		var f: Vector2 = p - k[0]
		var y: Vector2 = k[1] * .5 + Vector2(R, R)
		if f.length_squared() > y.length_squared(): continue
		var q := f.rotated(-k[2])
		var d := y - q.abs()
		if d.x <= .01 or d.y <= .01: continue
		var c := (Vector2(d.x * (1.0 if q.x >= 0 else -1.0), 0) if d.x < d.y else Vector2(0, d.y * (1.0 if q.y >= 0 else -1.0))).rotated(k[2])
		if c.length_squared() > en.length_squared(): en = c
	return en

func icinde(p: Vector2, katman := DUNYA) -> bool: return cikis(p, katman).length() > .12

## Bir yerin engelsiz en yakın karşılığı.
## alan verilirse sonuç onun içinde kalır: odadaki kişi duvarın öbür yanına çıkmaz.
func bosalt(p: Vector2, katman := DUNYA, alan := Rect2(-999, -999, 1998, 1998)) -> Vector2:
	var f := cikis(p, katman)
	if f.length() < .02: return p
	var o := p + f * 1.02
	if alan.has_point(o) and cikis(o, katman).length() < .02: return o
	# Bitişik cisimlerde en yakın boş yer halka halka aranır.
	for r in [.5, 1.0, 1.5, 2.2, 3.0, 4.0, 5.5, 7.0]:
		for k in 12:
			var q: Vector2 = p + Vector2.from_angle(k * TAU / 12) * r
			if alan.has_point(q) and cikis(q, katman).length() < .02: return q
	return p

## İki nokta arasında katı cisim var mı?
func keser(a: Vector2, b: Vector2, y := .7, katman := DUNYA) -> bool:
	if _uzay == null or a.is_equal_approx(b): return false
	_isin.from = Vector3(a.x, y, a.y)
	_isin.to = Vector3(b.x, y, b.y)
	_isin.collision_mask = katman
	return not _uzay.intersect_ray(_isin).is_empty()

## Yürüyen kişinin adımını düzeltir: cisme giremez, kenarı boyunca hedefinden yana kayar.
func carp(u: Dictionary, once: Vector2, dt: float, katman := DUNYA) -> void:
	if u.get("serbest_sn", 0.0) > 0:
		u.serbest_sn -= dt
		return
	if not yakin(u.p):
		if u.has("en_yan"):
			u.erase("en_yan")
			u.erase("en_sn")
		return
	# Değmeyen kişi iki adımda bir sorulur, değen her adımda.
	if u.get("en_at", false):
		u.en_at = false
		return
	var f := it(u.p, katman)
	var d := f.length()
	if d < .004:
		u.en_at = true
		# Bütünüyle içeride kalan kişide temas noktası oluşmaz; çıkış kutudan bulunur.
		if get_parent().tur != "bina" and cikis(u.p, katman).length() > R:
			u.en_at = false
			u.p = once.move_toward(bosalt(once, katman), 4.0 * dt)
			return
		if u.has("en_yan"):
			u.en_sn = u.en_sn - dt * 1.5
			if u.en_sn <= 0:
				u.erase("en_yan")
				u.erase("en_sn")
		return
	var git: Vector2 = u.p - once
	var adim := git.length()
	if _dar:
		# İki cisim arasındaki yarık geçilmez: içindeyse en yakın boşluğa çıkar, değilse geri durur.
		var bos: Vector2 = u.p if get_parent().tur == "bina" else bosalt(u.p, katman)
		u.p = once.move_toward(bos, 3.0 * dt) if bos.distance_to(u.p) > .02 else once
	else: u.p += f.limit_length(maxf(adim * 1.5, 3.0 * dt) if d < .8 else 6.0 * dt)
	var yol: Array = u.get("yol", [])
	# Duracağı yer cismin içinde kalan kişi, orayı boş bir yerle değiştirir.
	if u.has("ev") and (yol.is_empty() or u.get("gel", false)) and yakin(u.ev) and icinde(u.ev, katman): u.ev = bosalt(u.ev, katman)
	var gel: bool = yol.is_empty() and u.get("gel", false)
	if yol.is_empty() and not gel or adim < .001: return
	var n := f / d
	var h: Vector2 = (u.ev if gel else yol[0]) - u.p
	if h.length() < .75 and git.dot(n) < 0:      # varılacak yer cismin dibinde: buraya kadar
		if gel: u.gel = false
		else: yol.pop_front()
		return
	var yan := Vector2(-n.y, n.x)
	if not u.has("en_yan"):
		u.en_yan = 1.0 if h.dot(yan) >= 0 else -1.0
		u.en_sn = 0.0
	u.en_sn += dt * 1.6
	var karsi := clampf(-git.dot(n) / adim, 0.0, 1.0)
	u.p += yan * u.en_yan * adim * karsi
	if u.en_sn > SABIR * 1.6:
		u.erase("en_yan")
		u.erase("en_sn")
		# Önce çevresinden yeni yol aranır; o da olmazsa kısa süre serbest geçer.
		if not gel and u.get("en_dene", 0) % 2 == 0: u.yol = get_parent().yol(u.p, yol[-1])
		else:
			u.serbest_sn = 1.4
			gecen += 1
		u.en_dene = u.get("en_dene", 0) + 1

## Duran kişi bir cismin içinde kaldıysa (itilme, serbest geçiş sonu) kenara çekilir.
func dur(u: Dictionary, dt: float, pay := .12, katman := DUNYA) -> void:
	if get_parent().tur == "bina": return      # oda içi yerleşim kat planından gelir
	if yakin(u.p) and cikis(u.p, katman).length() > pay: u.p = u.p.move_toward(bosalt(u.p, katman), 2.4 * dt)

## Izgarada kapalı noktalar: yol arama katı cisimlerin çevresinden dolanır.
func hucreler(alan: Rect2i, pay: float) -> Array:
	var ah := [alan, pay]
	if _hucre.has(ah): return _hucre[ah]
	var o := {}
	for ad in _kutular:
		for k in _kutular[ad]:
			if k[3] == HAT: continue
			var y: Vector2 = k[1] * .5 + Vector2(pay, pay)
			var r := y.length()
			if not Rect2(alan).grow(r).has_point(k[0]): continue
			for x in range(maxi(ceili(k[0].x - r), alan.position.x), mini(floori(k[0].x + r) + 1, alan.end.x)):
				for z in range(maxi(ceili(k[0].y - r), alan.position.y), mini(floori(k[0].y + r) + 1, alan.end.y)):
					var q: Vector2 = (Vector2(x, z) - k[0]).rotated(-k[2])
					if absf(q.x) < y.x and absf(q.y) < y.y: o[Vector2i(x, z)] = true
	_hucre[ah] = o.keys()
	return _hucre[ah]

## a-b doğrusunun kutudan geçtiği uzunluk ve giriş oranı.
func _kesit(a: Vector2, b: Vector2, k: Array, pay: float) -> Array:
	var p: Vector2 = (a - k[0]).rotated(-k[2])
	var d: Vector2 = (b - a).rotated(-k[2])
	var y: Vector2 = k[1] * .5 + Vector2(pay, pay)
	var t0 := 0.0
	var t1 := 1.0
	for i in 2:
		if absf(d[i]) < .0001:
			if absf(p[i]) >= y[i]: return [0.0, 1.0]
			continue
		var u := (-y[i] - p[i]) / d[i]
		var v := (y[i] - p[i]) / d[i]
		t0 = maxf(t0, minf(u, v))
		t1 = minf(t1, maxf(u, v))
	return [maxf(0.0, t1 - t0) * d.length(), t0]

## Yol parçası bir binanın ya da uzun duvarın içinden mi geçiyor?
var _buyuk := []
var _buyuk_surum := -1
func kapali(a: Vector2, b: Vector2) -> bool:
	if _buyuk_surum != surum:
		_buyuk_surum = surum
		_buyuk = []
		for ad in _kutular: for k in _kutular[ad]: if k[3] != HAT and maxf(k[1].x, k[1].y) > 8.0 and minf(k[1].x, k[1].y) > 1.5: _buyuk.append(k)
	return _buyuk.any(func(k): return _kesit(a, b, k, 0.0)[0] > .5)

## Yolun değdiği küçük cisimlerin köşesinden dolanan nokta ekler.
func kacin(a: Vector2, y: Array) -> Array:
	var o := []
	for b in y:
		var n := 0
		var bas := a
		while n < 5:
			var en = null
			var oran := 1.0
			var gor := {}
			var uz := bas.distance_to(b)
			for i in ceili(uz) + 1:
				var q := bas.move_toward(b, i)
				if not yakin(q): continue
				for k in _kova.get(Vector2i(q.floor()), []):
					var no: int = hash(k[0])
					if k[3] == HAT or gor.has(no) or maxf(k[1].x, k[1].y) > 8.0: continue
					gor[no] = 1
					var c := _kesit(bas, b, k, R + .05)
					if c[0] > .05 and c[1] < oran and c[1] > .001:
						oran = c[1]
						en = k
				if en != null and i > oran * uz + 2: break
			if en == null: break
			var iyi = null
			var kisa := 1e9
			for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var c: Vector2 = en[0] + (s * (en[1] * .5 + Vector2(R + .15, R + .15))).rotated(en[2])
				if cikis(c).length() > .02 or _kesit(bas, c, en, R)[0] > .02: continue
				var m := bas.distance_to(c) + c.distance_to(b) + (0.0 if _kesit(c, b, en, R)[0] < .02 else 1.5)
				if m < kisa:
					kisa = m
					iyi = c
			if iyi == null: break
			o.append(iyi)
			bas = iyi
			n += 1
		o.append(b)
		a = b
	return o

## Aracın bu duruşta katı cisimlere ne kadar bindiği. İnce direk ve çiçeklik az, bina çok sayılır.
func arac_yuku(p: Vector2, aci: float, boy: Vector2, pay := .12) -> float:
	var g := Vector2(-sin(aci), -cos(aci))
	var y := Vector2(cos(aci), -sin(aci))
	var L := boy.y * .5 + pay
	var W := boy.x * .5 + pay
	var t := 0.0
	var gor := []
	for u in [-1.0, -.66, -.33, 0.0, .33, .66, 1.0]:
		for v in [-1.0, 0.0, 1.0]:
			var q: Vector2 = p + g * L * u + y * W * v
			for k in _kova.get(Vector2i(q.floor()), []):
				if k[3] == HAT or k in gor: continue
				var d: Vector2 = (q - k[0]).rotated(-k[2]).abs() - k[1] * .5
				if d.x >= 0 or d.y >= 0: continue
				gor.append(k)
				var alan: float = k[1].x * k[1].y
				t += .15 if alan < .6 else 1.0 if alan < 6 else 3.0
	return t

func say() -> int:
	var n := 0
	for ad in _kutular: n += _kutular[ad].size()
	return n
