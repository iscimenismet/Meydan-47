class_name Kusatma
extends RefCounted
## Bina baskınının dış evresi: önce çevre tutulur ve misafirler tahliye edilir, sonra içeri girilir.
## Tutulmayan yandan şüpheli kaçabilir. Kaçan kişi güven ve "temiz" yıldızı götürür.

const NOKTA := [["Ön kapı", Vector2(0, 9)], ["Arka çıkış", Vector2(0, -20.6)], ["Batı yanı", Vector2(-17.5, -7)], ["Doğu yanı", Vector2(17.5, -7)]]
const X := 13.7                 # yapının çevresinde yürünemeyen dikdörtgen
const Z0 := -18.0
const Z1 := 3.4
const ADLAR := {"otel": "OTEL MEYDAN", "banka": "BANKA", "depo": "ANTREPO", "klinik": "KLİNİK", "kule": "LİMAN KULESİ", "terminal": "TERMİNAL", "konak": "", "ev": ""}

var s                           # Saha
var dis := true
var tut := [0.0, 0.0, 0.0, 0.0]  # her yanın tutulma süresi
var say := [0, 0, 0, 0]
var tamdi := false              # girildiği anda dört yan tutuluyordu
var tahliye := 0
var tahliye_kacan := 0
var kacan_say := 0
var yakalanan := 0
var misafir := []
var kacak := []
var _bek := 2.0
var _gec := 0.0
var _kalan := 0
var _hak := 0
var _uyari := 0.0
var _dugum: Node3D
var _solma := 0.0
var _baca: Array = []       # karlı otelde dumanı tüten bacalar
var _duman := 0.0

func _init(saha) -> void: s = saha

func kur() -> void:
	var ic: String = s.q.get("ic", "otel")
	var kar: bool = s.q.district == 2
	_dugum = Node3D.new()
	s.add_child(_dugum)
	var b := Modeller.Kurucu.new()
	Sehir.dis_cephe(b, ic, s._gece, kar)
	Konak.cephe(b, ic, s._gece, kar)
	var n := MeshInstance3D.new()
	n.mesh = b.bitir()
	_dugum.add_child(n)
	var ad: String = "DAĞ OTELİ" if ic == "otel" and kar else ADLAR.get(ic, "")
	if ad != "":
		var l := Modeller._yazi(ad, Color("fff0c9"), .02)
		l.double_sided = false
		l.position = Vector3(0, Sehir.dis_yukseklik(ic) + 1.3, 2.45)
		_dugum.add_child(l)
		var k := Modeller._yazi(ad, Color("fff0c9"), .0085)
		k.position = Vector3(0, 2.72, 5.12)
		_dugum.add_child(k)
	Konak.cevre(s, kar, s._gece, ic.length())
	if kar: _baca = Konak.baca_yerleri(ic)
	# Çevredeki ağaçlar ve otopark girişten sonra da kalır.
	for a in [[-16.5, 4.5, 1], [16.5, 4.5, 2], [-15.6, -15.5, 3], [15.6, -15.5, 4], [-15.6, .5, 5], [15.6, .5, 6]]:
		var ag: Mesh = Modeller.agac(true) if kar else Doga.agac(a[2])
		s._dekor(ag, Vector2(a[0], a[1]), a[2] * 1.3)
		s.engel.ag("Bahce", ag, Vector2(a[0], a[1]), a[2] * 1.3)
	for a in [[-22.8, -12.0, 93], [-22.8, -3.0, 94], [22.8, -11.0, 95], [22.8, -1.5, 93]]: s._arac_dekor(a[2], Vector2(a[0], a[1]), PI / 2 if a[0] > 0 else -PI / 2)
	for a in [[-22.8, -12.0], [-22.8, -3.0], [22.8, -11.0], [22.8, -1.5]]: s.engel.kutu("Bahce", Vector2(a[0], a[1]), Vector2(4.4, 1.9))
	# Üç devriye ekibi arkayı ve yanları tutar, ön kapı giriş yapacak time kalır.
	for i in 3:
		var y: float = [-1.0, 1.0, 1.5][i]
		var e: Dictionary = s._ekip_kur("gendarme" if kar else "police", 4, Vector2(y * 13, 15))
		e.cevre = true
		for u in e.u: u.p = s.engel.bosalt(Vector2(y * 24, 24 + u.no), 3)
		e.cev = [2, 3, 1][i]
		s._diz(e, NOKTA[e.cev][1])
	s.secili = -1
	_kalan = mini(8, 3 + s.q.floors.size())
	_hak = s.q.floors.size() + 1
	s.limit += 60
	gizle()

func gizle() -> void:
	_dugum.visible = dis
	for k in s._kapilar: k.visible = not dis
	if s.has_node("Kat"): s.get_node("Kat").visible = not dis

func tutulan() -> int: return range(4).filter(func(i): return tutuk(i)).size()
func tutuk(i: int) -> bool: return tut[i] >= 1.0

func yolla(e: Dictionary, i: int) -> void:
	if e.u.any(func(u): return u.gorev != null): return s.soyle("Bu tim refakat görevinde.")
	e.cev = i
	e.kapi = -1
	e.nokta = -1
	s._diz(e, NOKTA[i][1])
	s.soyle("%s ekibi %s tarafına gidiyor." % [s.harf(e), NOKTA[i][0].to_lower()])

## Boştaki ekipleri açık yanlara dağıtır. Önce devriye, sonra girişe katılmayacak timler gider.
func cevir() -> void:
	var acik := range(4).filter(func(i): return not s.ekipler.any(func(e): return e.get("cev", -1) == i and not s.saglam(e).is_empty()))
	acik.sort_custom(func(a, b): return [3, 0, 1, 2][a] < [3, 0, 1, 2][b])
	var bos: Array = s.ekipler.filter(func(e): return e.get("cev", -1) < 0 and s.saglam(e).size() >= 2)
	bos.sort_custom(func(a, b): return int(a.get("cevre", false)) > int(b.get("cevre", false)))
	if acik.is_empty(): return s.soyle("Dört yan da tutuluyor.")
	if bos.is_empty(): return s.soyle("Boşta ekip yok. Telsizden destek iste.")
	for i in mini(acik.size(), bos.size()): yolla(bos[i], acik[i])
	s.soyle("Ekipler binayı çeviriyor." if bos.size() >= acik.size() else "Ekipler dağıldı, açık kalan yan var. Takviye iste ya da öyle gir.", 4)
	Ses.telsiz()

func gir() -> void:
	if not dis: return
	dis = false
	tamdi = tutulan() == 4
	gizle()
	s.kat_engel()
	s.baslat()
	for e in s.ekipler:
		if e.get("cev", -1) == 0 and not e.get("cevre", false) and not e.get("yedek", false): e.cev = -1
	s.soyle("Çevre sarılı, timler giriyor." if tamdi else "Timler giriyor. Açık kalan yandan kaçış olabilir.", 5)
	Ses.telsiz()
	Ses.ton(180, 60, .3)

## Bir odaya girilince başka odadaki şüpheli kaçmayı deneyebilir.
func kacis() -> void:
	if _hak <= 0 or randf() > .55: return
	var l: Array = s.kisiler.filter(func(a): return not a.get("lider", false) and not s.noktalar[a.nokta].acik)
	if l.size() < 2: return
	_hak -= 1
	var a: Dictionary = l.pick_random()
	var i: int = 1 + randi() % 3
	s.kisiler.erase(a)
	s.noktalar[a.nokta].n = maxi(0, s.noktalar[a.nokta].n - 1)
	var c: Vector2 = [Vector2(0, -16.5), Vector2(-11.8, -7), Vector2(11.8, -7)][i - 1]
	a.p = c
	a.erase("_v")
	a.yol = [NOKTA[i][1]]
	a.yan = i
	a.hareket = false
	kacak.append(a)
	s.soyle("%s tarafından biri kaçıyor!%s" % [NOKTA[i][0], " Dışarıdaki ekip karşılıyor." if tutuk(i) else " Orada kimse yok."], 4)
	Ses.telsiz()

func adim(dt: float) -> void:
	var polis: Array = s.herkes()
	for i in 4:
		say[i] = polis.filter(func(x): return x[0].p.distance_to(NOKTA[i][1]) < 5.2).size()
		tut[i] = minf(1.5, tut[i] + dt) if say[i] >= 2 else 0.0
	for a in kacak.duplicate():
		s._yuru(a, 4.4, dt)
		if a.yan >= 0 and a.yol.is_empty():
			if say[a.yan] >= 2:
				kacak.erase(a)
				yakalanan += 1
				s.cozulen += 1
				s.sahne_gozalti(a)
				s.soyle("Kaçmaya çalışan şüpheli %s yakalandı." % ["ön kapıda", "arka çıkışta", "batı yanında", "doğu yanında"][a.yan], 4)
				continue
			var f: Vector2 = [Vector2(0, 1), Vector2(-.7, -1), Vector2(-1, -.2), Vector2(1, -.2)][a.yan]
			a.yan = -1
			a.yol = [a.p + f * 26]
			kacan_say += 1
			s.cozulen += 1
			s.soyle("Bir şüpheli kaçtı. Güven düşecek.", 4)
		elif a.yan < 0 and a.yol.is_empty(): kacak.erase(a)
	for m in misafir.duplicate():
		s._yuru(m, 3.4, dt)
		if not m.yol.is_empty(): continue
		if m.get("bitti", false): misafir.erase(m)
		else:
			m.bitti = true
			if say[0] >= 2:
				tahliye += 1
				m.yol = [Vector2(signf(m.p.x + .1) * 14, 19), Vector2(signf(m.p.x + .1) * 27, 21)]
			else:
				tahliye_kacan += 1
				m.yol = [m.p + Vector2(signf(m.p.x + .1) * 24, 8)]
	if not dis: return
	var geldi: bool = s.ekipler.any(func(e): return not e.get("cevre", false))
	if not geldi: return
	# Misafirler ön kapı tutulunca çıkar; çok gecikilirse kendileri kaçışır.
	_gec += dt
	if say[0] >= 2 or _gec > 45: _bek -= dt
	if _bek <= 0 and _kalan > 0:
		_kalan -= 1
		_bek = randf_range(3.5, 6.0)
		misafir.append({"p": Vector2(randf_range(-.6, .6), 2.6), "yol": [Vector2(randf_range(-2, 2), 7.5)], "yon": PI, "no": randi() % 1000, "hareket": false})
		if _kalan % 3 == 0: s.soyle("Misafirler çıkıyor. Ön kapıda en az iki görevli karşılasın.")
	_uyari -= dt
	if _uyari <= 0:
		_uyari = randf_range(11, 18)
		if s.asama == "sahada" and say[0] > 0 and randf() < .5 and not s.kisiler.is_empty():
			var x := randf_range(-8, 8)
			s.efekt.mermi_izi(Vector3(x, 5.0, 2.4), Vector3(x * .6 + 3, .3, 13), true)
			Ses.gurultu("silah", .28, .35, .5)
			s.soyle("Pencereden uyarı ateşi açıldı. Çevreyi sıkı tut.")

func _kesiyor(a: Vector2, b: Vector2) -> bool:
	var r := Rect2(-X, Z0, X * 2, Z1 - Z0)
	if r.has_point(a) or r.has_point(b): return r.has_point((a + b) * .5)
	var k := [r.position, Vector2(X, Z0), r.end, Vector2(-X, Z1)]
	for i in 4: if Geometry2D.segment_intersects_segment(a, b, k[i], k[(i + 1) % 4]) != null: return true
	return false

func disarida(p: Vector2) -> bool: return absf(p.x) > 14.2 or p.y < -17.6

## Binanın çevresinden dolaşan en kısa yol.
func yol(a: Vector2, b: Vector2) -> Array:
	if not _kesiyor(a, b): return [b]
	var k := [Vector2(-15, -19), Vector2(15, -19), Vector2(15, 5), Vector2(-15, 5)]
	var en := [k[2], b]
	var boy := 9999.0
	for i in 4:
		if not _kesiyor(a, k[i]):
			for y in [[k[i]], [k[i], k[(i + 1) % 4]], [k[i], k[(i + 3) % 4]]]:
				if _kesiyor(y[-1], b): continue
				var u: float = a.distance_to(y[0]) + y[-1].distance_to(b) + (y[0].distance_to(y[1]) if y.size() > 1 else 0.0)
				if u < boy:
					boy = u
					en = y + [b]
	return en

func cek(p: Vector2) -> Vector2:
	p = p.clamp(Vector2(-26, -27), Vector2(26, 22))
	if not dis: return p
	if absf(p.x) >= X or p.y <= Z0 or p.y >= Z1: return p
	var m := [X - absf(p.x), p.y - Z0, Z1 - p.y]
	if m[2] <= m[0] and m[2] <= m[1]: return Vector2(p.x, Z1 + .4)
	if m[0] <= m[1]: return Vector2(signf(p.x + .01) * (X + .5), p.y)
	return Vector2(p.x, Z0 - .5)

func etiket(i: int) -> Array:
	var y: String = NOKTA[i][0]
	if tutuk(i): return [y + " ✓", Color("048369")]
	if s.ekipler.any(func(e): return e.get("cev", -1) == i): return [y + " · %d/2" % say[i], Color("b7791a")]
	return [y + " · açık", Color("bf3543")]

func ciz() -> void:
	_duman -= s._cdt
	if dis and _duman <= 0:
		_duman = .28
		for p in _baca: s.efekt.at("duman", p, Vector3(.35 + randf() * .2, .75, .1), 3.6, .35, 1.7, Color(.78, .8, .84, .34), 0, 0, .1, 1.0)
	for m in misafir: s._halk(m, m.p, m.yon, 0, [Modeller.YURU, 0.0, ""], s._sivil(m.no))
	for a in kacak: s._halk(a, a.p, a.yon, 0, [Modeller.YURU, 0.0, ""], s._gor(a))
