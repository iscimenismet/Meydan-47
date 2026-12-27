class_name Halk
extends RefCounted
## Olayla ilgisi olmayan mahalleli: kaldırımda dolaşır, durup izler, telefonla çeker, gazdan kaçar.
## Balkonu olan evlerde insanlar dışarı çıkıp olayı seyreder. Kurala etki etmez.

const YARI_X := 9.45          # yapı adasının çevresindeki yürüme çizgisi
const YARI_Z := 3.4

var s                         # Saha
var gezen := []
var balkon := []
var ev := []                  # balkon yerleri: [konum, yükseklik, dışa bakan yön]
var ada := []
var _sesli := 0.0

func _init(saha) -> void: s = saha

## Yerleştirilen her apartman için çağrılır; balkon yerlerini çıkarır.
func bina(tur: int, p: Vector2, aci: float, derin: bool) -> void:
	tur = posmod(tur, 8)
	if not tur in [0, 3, 4, 6]: return
	var kat: int = [3, 2, 3, 3, 2, 1, 3, 2][tur]
	for i in kat:
		for j in [0, 3] if tur != 4 else [1, 2]:
			var x: float = -2.95 + j * 1.97
			var z := (4.0 if derin else 2.2) + .43
			ev.append([p + Vector2(x * cos(aci) + z * sin(aci), -x * sin(aci) + z * cos(aci)), 2.83 + i * 1.75, aci + PI, Vector2(sin(aci), cos(aci))])

func kur() -> void:
	if s._alp: return
	var az: bool = Doga.sade
	var m: Vector2 = s._merkez
	# Balkonlar: olaya yakın olanlardan seçilir.
	var l := ev.duplicate()
	if s.sokak == null: l = l.filter(func(x): return x[0].distance_to(m) < 70)
	else: l = l.filter(func(x): return x[0].y > s.sokak.son - 12 and x[0].y < 34)
	l.shuffle()
	if s.sokak == null: l.sort_custom(func(a, b): return a[0].distance_to(m) < b[0].distance_to(m))
	for x in l.slice(0, (8 if az else 24) if s.sokak == null else (10 if az else 32)):
		if randf() < .2: continue
		for q in 1 + int(randf() < .3):
			var yan := Vector2(x[3].y, -x[3].x)
			balkon.append({"ic": x[0] - x[3] * .75 + yan * (q * .75 - .2), "dis": x[0] + yan * (q * .75 - .2), "y": x[1], "yon": x[2], "on": x[3], "il": 0.0, "bek": randf_range(0, 16), "no": randi() % 1000, "ol": .88, "cek": randf() < .35, "kac": 0.0})
	var n := 12 if az else 28
	if s.sokak != null:
		for i in n:
			var yan := -1.0 if i % 2 else 1.0
			gezen.append(_kisi(Vector2(yan * randf_range(9.7, 10.4), randf_range(30, 62)), {"yan": yan}))
		return
	if s.savunma != null: return
	for xi in s.CADDE.size() - 1:
		for z in range(-8, 7):
			var c := Vector2((s.CADDE[xi] + s.CADDE[xi + 1]) / 2, z * 18 + 9)
			if absf(c.x) < 20 and absf(c.y) < 24 or c.distance_to(m) > 64 or c.y > 40 or Mekan.bos_ada(s.mekan, c) and s.tur != "bina": continue
			ada.append(c)
	if ada.is_empty(): return
	ada.sort_custom(func(a, b): return a.distance_to(m) < b.distance_to(m))
	for i in n:
		var c: Vector2 = ada[mini(ada.size() - 1, int(pow(randf(), 1.4) * ada.size()))]
		var g := _kisi(c + Vector2(randf_range(-YARI_X, YARI_X), YARI_Z + randf_range(-.15, .3)), {"ada": c})
		gezen.append(g)
		# Bir kısmı ikişer yürür.
		if i % 5 == 0:
			var e := _kisi(g.p + Vector2(.2, .7), {"es": g})
			gezen.append(e)

func _kisi(p: Vector2, ek: Dictionary) -> Dictionary:
	var g := {"p": p, "yon": 0.0, "yol": [], "no": randi() % 1000, "hiz": randf_range(1.05, 1.55), "mod": "yuru", "sn": randf_range(0, 6), "hareket": false}
	g.merge(ek)
	return g

func _olay() -> Vector2: return Vector2(0, s.sokak.hat - 6) if s.sokak != null else s._merkez

## Yakında gaz, patlama ya da silah var mı.
func _tehlike(p: Vector2) -> bool:
	for f in s._efekt: if f.tur in ["gaz", "ates"] and f.t > 0 and f.p.distance_to(p) < (11.0 if f.tur == "gaz" else 5.0): return true
	return s._zaman - s.son_patlama < 1.5 and s.son_patlama_yer.distance_to(p) < s.son_patlama_r

func _hedef(g: Dictionary) -> Vector2:
	if g.has("yan"):
		var yakin: float = s.sokak.hat + 15
		return Vector2(g.yan * randf_range(9.7, 10.4), clampf(g.p.y + randf_range(-26, 26), yakin, maxf(yakin + 6, 66)))
	var c: Vector2 = g.ada
	# Çoğu güney kaldırımda gezinir, bazen köşeyi döner ya da karşı adaya geçer.
	if randf() < .22:
		var k := ada.filter(func(x): return x != c and x.distance_to(c) < 34 and (absf(x.x - c.x) < 1 or absf(x.y - c.y) < 1))
		if not k.is_empty():
			var y: Vector2 = k.pick_random()
			g.ada = y
			var kose := Vector2(signf(g.p.x - c.x + .01) * YARI_X, 0)
			if absf(y.x - c.x) < 1:
				g.yol = [Vector2(c.x + kose.x, g.p.y), Vector2(c.x + kose.x, y.y + YARI_Z)]
				return Vector2(y.x + randf_range(-8, 8), y.y + YARI_Z)
			return Vector2(y.x + randf_range(-8, 8), y.y + YARI_Z + randf_range(-.1, .3))
	return Vector2(c.x + randf_range(-YARI_X, YARI_X), c.y + YARI_Z + randf_range(-.15, .35))

func adim(dt: float) -> void:
	var o := _olay()
	var sicak: bool = not s.kisiler.is_empty() or s.tur in ["fire", "crash", "bina", "guard"]
	for g in gezen:
		g.sn -= dt
		if g.has("es"):
			var e: Dictionary = g.es
			var h: Vector2 = e.p + Vector2(.15, .7)
			g.mod = e.mod
			g.yol = [h] if g.p.distance_to(h) > .25 else []
			s._yuru(g, e.hiz * 1.12 if e.mod != "kac" else 4.6, dt)
			if g.yol.is_empty(): g.yon = e.yon
			continue
		if g.mod != "kac" and _tehlike(g.p):
			g.mod = "kac"
			g.sn = 7.0
			var y: Vector2 = (g.p - o).normalized() * 16
			g.yol = [Vector2(g.p.x, g.p.y + 18) if g.has("yan") else Vector2(g.p.x + signf(y.x) * 14, g.p.y)]
		match g.mod:
			"kac":
				s._yuru(g, 4.6, dt)
				if g.sn <= 0:
					g.mod = "yuru"
					g.yol = []
			"yuru":
				if g.yol.is_empty():
					if g.sn <= 0:
						if randf() < .3:
							g.mod = "dur"
							g.sn = randf_range(2, 6)
							g.poz = [Modeller.DUR, Modeller.ANONS, Modeller.DUR][randi() % 3]
							continue
						var h := _hedef(g)
						g.yol.append(h)
					else: g.sn = minf(g.sn, 1.0)
				s._yuru(g, g.hiz, dt)
				if sicak and g.p.distance_to(o) < 38 and randf() < dt * .22:
					g.mod = "izle"
					g.sn = randf_range(7, 20)
					g.poz = [Modeller.DUR, Modeller.CEK, Modeller.DUR, Modeller.CEK, Modeller.ANONS][randi() % 5]
					g.yol = []
				elif g.has("yan") and g.p.y < s.sokak.hat + 9: g.yol = [Vector2(g.p.x, s.sokak.hat + 18)]
			_:
				if g.mod == "izle": g.yon = s._yone(o - g.p)
				if g.has("yan") and g.p.y < s.sokak.hat + 9 or g.sn <= 0:
					g.mod = "yuru"
					g.sn = 0.0
	for b in balkon:
		b.bek -= dt
		if b.kac > 0: b.kac -= dt
		elif _tehlike(b.dis): b.kac = randf_range(5, 10)
		var cik: bool = b.bek <= 0 and b.kac <= 0 and sicak
		b.il = clampf(b.il + (dt * .9 if cik else -dt * (1.6 if b.kac > 0 else .5)), 0, 1)

## Kadraj dışındaki sokak halkı çizilmez.
func _gorunur(kam: Camera3D, p: Vector2, y: float) -> bool:
	return kam == null or kam.is_position_in_frustum(Vector3(p.x, y + 1.6, p.y)) or kam.is_position_in_frustum(Vector3(p.x, y, p.y))

func ciz() -> void:
	var o := _olay()
	var t: float = s._zaman
	var kam: Camera3D = s.get_viewport().get_camera_3d() if s.is_inside_tree() else null
	for g in gezen:
		if not _gorunur(kam, g.p, 0.0): continue
		var x: Array = [Modeller.YURU, 0.0, ""] if g.mod in ["yuru", "kac"] or g.has("es") and not g.yol.is_empty() else [g.get("poz", Modeller.DUR), t * 1.4 + g.no, ""]
		s._halk(g, g.p, g.yon, .1 if s.sokak == null else .12, x, s._sivil(g.no))
	for b in balkon:
		if b.il <= 0: continue
		var p: Vector2 = b.ic.lerp(b.dis, b.il)
		if not _gorunur(kam, p, b.y): continue
		var d: Vector2 = o - b.dis
		# Korkuluktan olaya bakar; başını evin içine çeviremez.
		var yon: float = b.yon + clampf(wrapf(s._yone(d) - b.yon, -PI, PI), -1.1, 1.1)
		var x: Array = [Modeller.YURU, 0.0, ""] if b.il < 1 else [Modeller.CEK if b.cek else (Modeller.YUMRUK if b.no % 9 == 0 and fposmod(t + b.no, 9) < 3 else Modeller.KORKULUK), t * 1.5 + b.no, ""]
		s._halk(b, p, yon if b.kac <= 0 else b.yon + PI, b.y, x, s._sivil(b.no))
