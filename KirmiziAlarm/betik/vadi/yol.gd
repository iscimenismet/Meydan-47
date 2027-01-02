extends RefCounted
## 1 m ızgara: yürünebilirlik, yol bulma ve görüş hattı.

const BOLGE := Rect2i(-56, -72, 112, 144)
var ag := AStarGrid2D.new()
var _sabit := {}     # hücre -> true (yürünemez)
var _gorus := {}     # hücre -> sayaç (görüşü keser)
var _gecici := {}    # ad -> hücreler (kapı, park etmiş araç)

func _init() -> void:
	ag.region = BOLGE
	ag.cell_size = Vector2.ONE
	ag.offset = Vector2(0.5, 0.5)
	ag.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	ag.update()

func _hucreler(r: Rect2) -> Array:
	var l: Array = []
	for x in range(floori(r.position.x), ceili(r.end.x)):
		for y in range(floori(r.position.y), ceili(r.end.y)):
			var h := Vector2i(x, y)
			if BOLGE.has_point(h) and r.has_point(Vector2(x + 0.5, y + 0.5)):
				l.append(h)
	return l

func engel(r: Rect2, gorus := false) -> void:
	for h in _hucreler(r):
		_sabit[h] = true
		ag.set_point_solid(h, true)
		if gorus:
			_gorus[h] = true

func gecici(ad: String, rectler: Array, gorus := false) -> void:
	## Açılıp kapanan engel. Boş liste kaldırır.
	for h in _gecici.get(ad, []):
		if not _sabit.has(h):
			ag.set_point_solid(h, false)
			_gorus.erase(h)
	var l: Array = []
	for r in rectler:
		l.append_array(_hucreler(r))
	for h in l:
		ag.set_point_solid(h, true)
		if gorus:
			_gorus[h] = true
	_gecici[ad] = l

func bos(p: Vector2) -> bool:
	var h := Vector2i(floori(p.x), floori(p.y))
	return BOLGE.has_point(h) and not ag.is_point_solid(h)

func en_yakin_bos(p: Vector2) -> Vector2:
	if bos(p):
		return p
	var m := Vector2i(floori(p.x), floori(p.y))
	for r in range(1, 12):
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var q := Vector2(m.x + x + 0.5, m.y + y + 0.5)
				if bos(q):
					return q
	return p

func bul(a: Vector2, b: Vector2) -> PackedVector2Array:
	a = en_yakin_bos(a)
	b = en_yakin_bos(b)
	var l := ag.get_point_path(Vector2i(floori(a.x), floori(a.y)), Vector2i(floori(b.x), floori(b.y)))
	if l.is_empty():
		return l
	l[l.size() - 1] = b
	# gereksiz ara noktaları at: düz gidilebiliyorsa atla
	var kisa := PackedVector2Array()
	var i := 0
	while i < l.size() - 1:
		var j := i + 1
		while j + 1 < l.size() and j - i < 14 and _duz(l[i], l[j + 1]):
			j += 1
		kisa.append(l[j])
		i = j
	if kisa.is_empty():
		kisa.append(b)
	return kisa

func _duz(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var yan := Vector2(-d.y, d.x).normalized() * 0.35
	var n := int(d.length() / 0.4) + 1
	for i in n + 1:
		var p := a + d * (float(i) / n)
		if not (bos(p) and bos(p + yan) and bos(p - yan)):
			return false
	return true

func gorur(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var n := int(d.length() / 0.5) + 1
	for i in range(1, n):
		var p := a + d * (float(i) / n)
		if _gorus.has(Vector2i(floori(p.x), floori(p.y))):
			return false
	return true
