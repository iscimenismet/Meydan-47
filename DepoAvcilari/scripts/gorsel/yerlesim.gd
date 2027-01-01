class_name Yerlesim
## Depo eşyalarını ve kutuları, birbirine girmeden rafa/zemine dizer.
## Kapı z = 0'dadır, depo -z yönüne uzanır.

## Döner: {dugumler: {uid ya da "k:<no>": Node3D}, en, boy}
static func kur(ust: Node3D, depo: Dictionary) -> Dictionary:
	var b: Dictionary = Veri.denge().boyutlar[depo.boyut]
	var en: float = b.en
	var boy: float = b.boy
	var r := RandomNumberGenerator.new()
	r.seed = int(depo.tohum)
	var buyuk: Array = []
	var kucuk: Array = []
	var dugum := {}
	for o in depo.esyalar:
		if o.yer == "acik":
			var n := Modeller.esya(o)
			var a := Modeller.sinir(n)
			var x := {"n": n, "a": a, "id": o.uid, "o": o}
			if a.size.x * a.size.z > 0.14 or a.size.y > 0.6:
				buyuk.append(x)
			else:
				kucuk.append(x)
	var kutular: Array = []
	for i in depo.konteynerler.size():
		var kt: Dictionary = depo.konteynerler[i]
		var n := Modeller.konteyner(kt.tip)
		if kt.tip == "koli":
			var s := r.randf_range(0.85, 1.2)
			n.scale = Vector3(s, s * r.randf_range(0.85, 1.1), s)
		var a := Modeller.sinir(n)
		a.position *= n.scale
		a.size *= n.scale
		kutular.append({"n": n, "a": a, "id": "k:%d" % i, "kt": kt})
	# Yüksek ve büyük eşyalar arkaya, kutular araya.
	buyuk.sort_custom(func(p, q): return p.a.size.y > q.a.size.y)
	for i in range(kutular.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var t = kutular[i]
		kutular[i] = kutular[j]
		kutular[j] = t
	var dolu: Array = []  # Rect2 (x, z)
	var ustler: Array = []  # üstüne bir şey konabilecek yüzeyler
	var sira: Array = buyuk + kutular + kucuk
	for x in sira:
		var a: AABB = x.a
		var w := a.size.x + 0.04
		var d := a.size.z + 0.04
		var don := 0.0
		if w > en - 0.1:
			don = PI / 2
		elif x in buyuk and w < d * 0.8 and r.randf() < 0.5:
			don = PI / 2
		if don != 0.0:
			var t := w
			w = d
			d = t
		var yer = _bos_yer(dolu, w, d, en, boy, r, x in kucuk)
		var poz: Vector3
		if yer == null or (x.id.begins_with("k:") and x.kt.tip == "koli" and r.randf() < 0.25 and not ustler.is_empty()) or (x in kucuk and not ustler.is_empty()):
			var u = _ust_yer(ustler, w, d, r)
			if u != null:
				poz = u
			elif yer != null:
				poz = Vector3(yer.x, 0, yer.y)
				dolu.append(Rect2(yer.x - w / 2, yer.y - d / 2, w, d))
			else:
				# Son çare: en öndeki boş şerit (eşik önü).
				poz = Vector3(r.randf_range(-en / 2 + w / 2, en / 2 - w / 2), 0, 0.02 - d / 2)
		else:
			poz = Vector3(yer.x, 0, yer.y)
			dolu.append(Rect2(yer.x - w / 2, yer.y - d / 2, w, d))
		var n: Node3D = x.n
		var tutucu := Node3D.new()
		ust.add_child(tutucu)
		tutucu.position = poz
		tutucu.rotation.y = don + r.randf_range(-0.06, 0.06)
		var mz := a.get_center()
		n.position = Vector3(-mz.x, -a.position.y, -mz.z)
		tutucu.add_child(n)
		tutucu.set_meta("boyut", a.size)
		dugum[x.id] = tutucu
		var tasir: bool = (x.id.begins_with("k:") and x.kt.tip in ["koli", "sandik"]) or (not x.id.begins_with("k:") and x.o.tip in ["masa", "komodin", "buzdolabi", "camasir", "kompresor"])
		if tasir and poz.y + a.size.y < 1.4 and x.get("o", {}).get("tip", "") != "kompresor":
			ustler.append({"y": poz.y + a.size.y + 0.005, "r": Rect2(poz.x - w / 2, poz.z - d / 2, w, d), "dolu": false})
	return {"dugumler": dugum, "en": en, "boy": boy}

static func _bos_yer(dolu: Array, w: float, d: float, en: float, boy: float, r: RandomNumberGenerator, onde: bool):
	if w > en or d > boy:
		return null
	var adim := 0.12
	var z := -boy + d / 2 + 0.03
	if onde:
		z = -boy * r.randf_range(0.25, 0.6)
	while z <= -d / 2 - 0.02:
		var xs: Array = []
		var x := -en / 2 + w / 2 + 0.03
		while x <= en / 2 - w / 2 - 0.02:
			var k := Rect2(x - w / 2, z - d / 2, w, d)
			var bos := true
			for q in dolu:
				if q.intersects(k):
					bos = false
					break
			if bos:
				xs.append(x)
			x += adim
		if not xs.is_empty():
			# Kenarlardan doldur: ortada görüş açık kalsın.
			var secim: float = xs[0] if r.randf() < 0.4 else (xs[-1] if r.randf() < 0.65 else xs[r.randi() % xs.size()])
			return Vector2(secim, z)
		z += adim
	return null

static func _ust_yer(ustler: Array, w: float, d: float, r: RandomNumberGenerator):
	var adaylar: Array = ustler.filter(func(u): return not u.dolu and u.r.size.x >= w * 0.9 and u.r.size.y >= d * 0.9)
	if adaylar.is_empty():
		return null
	var u: Dictionary = adaylar[r.randi() % adaylar.size()]
	u.dolu = true
	var c: Vector2 = u.r.get_center()
	return Vector3(c.x, u.y, c.y)
