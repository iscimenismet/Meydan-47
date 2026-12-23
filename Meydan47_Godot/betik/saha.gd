class_name Saha
extends Node3D
## Saha simülasyonu ve çizimi. Bir ihbarı ya da operasyonu yürütür, bitince "bitti" sinyali verir.

signal bitti(sonuc: Dictionary)
signal emir_gerek

const CADDE := [-97.25, -64.5, -31.75, 0.0, 31.75, 64.5, 97.25]
const YARI := 6.2
const CIZGI := 18.8
const DAG_NOKTA := [[-12, -8], [10, -18], [-24, -29], [8, -42], [30, -38], [43, -59], [13, -76], [-12, -65], [-35, -84], [-51, -62], [-62, -34], [-28, 9]]
const GAZ := {"pepper": [4.0, 2.6, 6.0, 3.8], "launcher": [13.0, 3.8, 9.0, 5.5], "capsule": [8.0, 4.8, 12.0, 5.0]}
const KALKANLI := ["shield", "rapid", "crisis"]
const HARFLER := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const RENKLER := ["1889ff", "9a5cff", "00c398", "ff8a25", "d957b4", "2ac6e0", "8fc31f", "ff5d6c"]
const HIZMET := {"med": 90, "fire": 91, "bus": 92}

var satir = null            # ihbar satırı; operasyonda null
var q: Dictionary           # ihbar ya da operasyon tanımı
var op := -1
var tur := ""
var asama := "yol"          # yol, sahada, son
var saat := 0.0
var limit := 120.0
var hedef := 60.0
var secili := 0
var araba_secili = null     # seçili TOMA ya da helikopter
var kisiler: Array = []
var ekipler: Array = []
var araclar: Array = []
var noktalar: Array = []    # kavga bölgeleri / silahlı aşamalar / odalar
var isaretler: Array = []   # aranan, yaralı, rehine
var duvarlar: Array = []
var ambulans = null
var gerginlik := -1.0
var buyume := 0
var anons := 0.0
var toplam := 0
var cozulen := 0
var yarali := 0
var olu := 0
var gaz_say := 0
var cop_say := 0
var kontrol := 100.0
var gecis := 0
var dalga := 0
var ara := 0.0
var isler: Array = []
var asama_no := 0
var vip = null
var sef := Vector2(0, 9)
var mesaj := ""
var _mesaj_sn := 0.0
var _tik := 0.0
var _atis := 2.0
var _atis_no := 0
var _bit := 0.0
var _sorul := false
var _alp := false
var _mm := {}
var _efekt: Array = []
var _isik: Node3D
var sahne: Array = []       # gözaltı, sedye ve olay yerinden ayrılanlar (yalnız görüntü)
var _yayil := 0.0
var _bak := 0.0
var _jet := 0.0
var _halka := {}
var _zaman := 0.0
var _merkez := Vector2.ZERO
var _astar := AStar2D.new()
var _oneri: Array = []


# --- Kurulum -----------------------------------------------------------------

func kur_ihbar(r: Dictionary) -> void:
	satir = r
	q = Oyun.ihbar(r)
	tur = q.kind
	_alp = q.district == 2 and tur in ["search", "crash", "fire"]
	_dunya(q.district, q.get("night", false))
	limit = 175.0 if tur == "search" else (130.0 if tur == "armed" else (120.0 if tur in ["fight", "fire"] else 100.0))
	if Oyun.buyuk(q): limit = q.seconds * 2.0
	_olay_kur()
	hedef = _hedef_sure()
	_oneri = r.birim.duplicate()
	for i in r.birim.size(): _arac_gonder(r.birim[i], i, r.gecen >= Oyun.YOL_SURESI)
	if r.gecen > Oyun.YOL_SURESI and not Oyun.emirsiz(r) and tur != "armed":
		# Uzaktan ilerleme sahaya taşınır.
		var f := clampf((r.gecen - 7.0) / (Oyun.sure(r) - 7.0), 0, .8)
		for i in int(kisiler.size() * f):
			kisiler.pop_front()
			cozulen += 1
		for i in int(isaretler.size() * f): _bitir_isaret(isaretler[i])
	soyle("Ekip yaklaşıyor." if Oyun.emir_ister(r) else "Ekip iniyor.")

func kur_op(i: int, filo: Array) -> void:
	op = i
	q = Oyun.veri.operasyon[i]
	tur = "op"
	_dunya(q.get("district", 0), q.get("night", false))
	for j in 2: _ekip_kur("shield" if j == 0 else "police", 5, Vector2(-3.4 + j * 6.8, 4))
	for j in filo.size(): _arac_gonder(filo[j], j, false)
	for j in q.jobs.size():
		var a: Array = q.jobs[j]
		isler.append({"no": j + 1, "dalga": a[0], "tur": a[1], "yer": a[2], "p": Vector2(a[3], a[4]), "limit": a[5], "bas": -1.0, "ilerleme": 0.0, "tamam": false, "hizli": false, "arac": null, "ekip": null})
	for n in q.waves: toplam += n
	dalga = -1
	ara = 30.0 if q.get("alert", false) else 14.0
	soyle("Ekiplerini mavi çizginin önüne yerleştir. İlk dalga yaklaşıyor.", 5)

func _olay_kur() -> void:
	toplam = q.count
	var s: String = q.get("scenario", "")
	if q.get("building", false):
		tur = "bina"
		_kat_kur()
		return
	match tur:
		"fight":
			var yer := []
			match s:
				"capital": yer = [["Meydan", 0, -3, 24], ["Batı kapısı", -31.75, 0, 20], ["Gar", 0, -54, 18], ["Pasaj", 31.75, -18, 16], ["Metro", -64.5, -36, 14], ["Stadyum", 64.5, 18, 16]]
				"coast": yer = [["Liman", 0, -3, 20], ["İskele", -31.75, 0, 18], ["Gümrük", 31.75, 0, 16], ["Hal", 0, -54, 16], ["Depo", -64.5, -36, 16], ["Çarşı", 64.5, 36, 16], ["Marina", -97.25, 18, 14], ["Tersane", 97.25, -18, 12]]
				"storm": yer = [["Meydan", 0, -3, 24], ["Metro", -31.75, 0, 14], ["Çarşı", 31.75, -18, 14], ["Gar", 0, -54, 12]]
				"harbor": yer = [["Liman", 0, -3, 18], ["İskele", -31.75, -18, 12], ["Antrepo", 64.5, 0, 12]]
				"stadium": yer = [["Kuzey tribünü", 0, -13, 18], ["Batı kapısı", -14, 0, 10], ["Doğu kapısı", 14, 0, 10]]
				"duo": yer = [["Sahil yolu", -31.75, -18, 6], ["Balık pazarı", 31.75, 18, 6]]
				"district": yer = [["Pazar", 0, -36, 14], ["Gar", -64.5, 18, 8], ["Köprü", 64.5, -18, 6]]
				"riot": yer = [["Meydan", 0, -3, 40], ["İskele", 97.25, 18, 30], ["Çarşı", -97.25, -54, 24], ["Gar", 31.75, -72, 28], ["Park", -31.75, 36, 22]]
				"escort": yer = [["Rıhtım", 31.75, 0, 6], ["Kültür merkezi", 64.5, 0, 8]]
				"derby":
					for i in q.stages.size(): yer.append([q.stages[i], [0, 64.5, -64.5, 0][i], [-2, 18, -18, -72][i], q.parts[i]])
				_: yer = [[q.goal, 0, 0, q.count]]
			var tur_sayi: int = {"storm": 3, "harbor": 4, "capital": 4, "coast": 5}.get(s, 1)
			for a in yer: noktalar.append({"ad": a[0], "p": Vector2(a[1], a[2]), "n": a[3], "tur": 0, "turlar": tur_sayi, "sonra": 0.0, "tamam": false})
			toplam = 0
			for n in noktalar: _toplan(n)
			if s == "escort": vip = {"p": Vector2(-6, 0), "tamam": false}
			gerginlik = clampf(52 + q.count * .1, 52, 68) - (12.0 if Oyun.yapildi("park") else 0.0)
		"armed":
			var parca: Array = q.get("parts", [q.count])
			for i in parca.size(): noktalar.append({"ad": q.stages[i] if q.has("stages") else q.goal, "p": Vector2([0, 31.75, -31.75, 0][i], [-2, -18, -18, -36][i]), "n": parca[i], "tamam": false})
			_silahli_kur()
		"crash":
			var parca: Array = q.get("parts", [q.count])
			for i in parca.size(): noktalar.append({"ad": q.stages[i] if q.has("stages") else q.goal, "p": Vector2([0, 31.75, -31.75, 0][i], [0, 0, 0, -36][i]), "n": parca[i], "tamam": false})
			_kaza_kur()
		"fire":
			var parca: Array = q.get("parts", [q.count])
			for i in parca.size(): noktalar.append({"ad": q.stages[i] if q.has("stages") else q.goal, "p": Vector2([0, 31.75][i], [0, -36][i]) if i else Vector2.ZERO, "n": parca[i], "tamam": false})
			_yangin_kur()
		"search":
			for i in q.count:
				var a: Array = DAG_NOKTA[i] if _alp else [[-13, -10], [18, 0], [-31.75, 0], [0, -24], [31.75, -18]][i % 5]
				isaretler.append(_isaret(Vector2(a[0], a[1])))

func _isaret(p: Vector2) -> Dictionary: return {"p": p, "il": 0.0, "tamam": false, "oda": -1, "cikis": false}

func _silahli_kur() -> void:
	var n: Dictionary = noktalar[asama_no]
	for i in n.n:
		var y := 1.0 if i % 2 else -1.0
		_kisi(n.p + Vector2(y * 2.9, -1 - 2.4 * (i / 2)), 26, asama_no, true)
	for i in ceili(n.n / 2.0): isaretler.append(_isaret(n.p + Vector2((i % 3 - 1) * 1.1, -2 - (i / 3) * 1.4)))
	_merkez = n.p

func _bitir_isaret(s: Dictionary) -> void:
	s.tamam = true
	if s.get("dugum") != null:
		s.dugum.queue_free()
		s.dugum = null

func _yangin_kur() -> void:
	var n: Dictionary = noktalar[asama_no]
	_merkez = n.p
	if q.get("arac", false):
		for i in n.n: _arac_dekor(93 + i, n.p + Vector2(-2.4 + i * 4.8, -2.6), .3 + i * .5)
	elif not _alp: _dekor(Modeller.bina(asama_no * 3 + 5), n.p + Vector2(0, -8.2), 0)
	for i in n.n: _alev_ekle(i, n)
	for i in q.get("insan", 0):
		var s := _isaret(n.p + Vector2((i - (q.insan - 1) / 2.0) * 1.7, -2.4))
		s.insan = true
		s.nefes = 34.0
		isaretler.append(s)

func _alev_ekle(i: int, n: Dictionary) -> void:
	var s: Dictionary
	if _alp: s = _isaret(n.p + Vector2((i % 4 - 1.5) * 3.4, -2.5 - 2.8 * (i / 4) + (i % 2) * 1.1))
	elif q.get("arac", false): s = _isaret(n.p + Vector2(-2.4 + (i % 2) * 4.8, -2.4 + (i / 2) * 1.6))
	else: s = _isaret(n.p + Vector2(((i * 3) % 5 - 2) * 1.75, -3.3))
	s.alev = true
	s.y = .3 if _alp or q.get("arac", false) else .7 + (i % 3) * 1.9
	s.dugum = _alev(Vector3(s.p.x, s.y, s.p.y))
	isaretler.append(s)

func _parca(adet: int, sure_: float, hiz_: float, boy_: float, renkler: Array) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = adet
	c.lifetime = sure_
	c.preprocess = sure_
	c.direction = Vector3.UP
	c.spread = 14
	c.gravity = Vector3(.5, 1.2, 0)
	c.initial_velocity_min = hiz_ * .6
	c.initial_velocity_max = hiz_
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = .5
	c.scale_amount_min = boy_ * .6
	c.scale_amount_max = boy_
	var g := Gradient.new()
	g.colors = PackedColorArray(renkler)
	g.offsets = PackedFloat32Array([0.0, .45, 1.0])
	c.color_ramp = g
	var m := SphereMesh.new()
	m.radius = .5
	m.height = 1.0
	m.radial_segments = 7
	m.rings = 4
	var k := StandardMaterial3D.new()
	k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	k.vertex_color_use_as_albedo = true
	k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = k
	c.mesh = m
	return c

func _alev(p: Vector3) -> Node3D:
	var d := Node3D.new()
	d.position = p
	var duman := _parca(9, 2.6, 2.4, 1.7, [Color(.2, .2, .23, .0), Color(.22, .23, .27, .5), Color(.4, .42, .47, 0)])
	duman.position.y = 1.0
	d.add_child(duman)
	d.add_child(_parca(16, .8, 2.6, .95, [Color(1, .93, .45, .95), Color(1, .5, .1, .9), Color(.85, .14, .05, 0)]))
	add_child(d)
	return d

func _yangin(dt: float, polis: Array) -> void:
	var itfaiye := polis.filter(func(x): return x[1].tip == "fire")
	var alev := isaretler.filter(func(s): return s.has("alev") and not s.tamam)
	for s in alev: s.g = 0.0
	var en := func(p: Vector2, menzil: float):
		var b = null
		for s in alev: if s.p.distance_to(p) < menzil and (b == null or s.p.distance_to(p) < b.p.distance_to(p)): b = s
		return b
	_jet -= dt
	for x in itfaiye:
		var s = en.call(x[0].p, 9.0)
		x[0].alev = s
		if s == null or x[0].hareket: continue
		s.g += .034
		if _jet <= 0: _efekt.append({"tur": "su", "p": x[0].p, "h": s.p, "y": 1.2, "hy": s.y + .4, "ince": true, "t": 0.0, "sn": .62})
	for a in araclar:
		if not a.indi or not a.tip in [1, 25, 26]: continue
		var s = en.call(a.p, 19.0)
		if s == null: continue
		s.g += .09 if a.tip == 1 else .04
		if _jet <= 0 and a.tip == 1: _efekt.append({"tur": "su", "p": a.p, "h": s.p, "hy": s.y, "t": 0.0, "sn": .62})
	if _jet <= 0: _jet = .55
	# Menzilinde alev kalmayan itfaiye en yakın aleve ilerler; "Bekle" emri bunu durdurur.
	for e in ekipler:
		if e.tip != "fire" or e.mod == "bekle" or alev.is_empty(): continue
		var g := saglam(e)
		if g.is_empty() or g.any(func(u): return not u.yol.is_empty() or u.alev != null): continue
		var s = en.call(g[0].p, 200.0)
		_diz(e, yola_cek(s.p + Vector2(0, 5)))
	var kat := (1 + Oyun.amir_gucu(satir.amir, satir)) * beceri()
	for s in alev:
		s.il = clampf(s.il + dt * (s.g * kat if s.g > 0 else -.02), 0, 1)
		if is_instance_valid(s.dugum): s.dugum.scale = Vector3.ONE * (1.15 - .75 * s.il)
		if s.il >= 1: _bitir_isaret(s)
	alev = alev.filter(func(s): return not s.tamam)
	var n: Dictionary = noktalar[asama_no]
	if not alev.is_empty():
		var cevre := polis.filter(func(x): return x[1].tip != "fire" and x[0].p.distance_to(n.p) < 11).size() >= 2
		_yayil += dt * (.45 if cevre else 1.0)
		if _yayil > (6.0 if n.n >= 6 else 9.0):
			_yayil = 0.0
			if alev.size() < n.n + (4 if n.n >= 6 else 2):
				_alev_ekle(isaretler.size() + 1, n)
				soyle("Alev yayıldı." + ("" if cevre else " Çevreyi tutacak bir ekip gönder."))
	for s in isaretler:
		if not s.has("insan") or s.tamam: continue
		s.nefes -= dt
		if s.nefes <= 0 and s.nefes + dt > 0:
			yarali += 1
			soyle("Mahsur kişi dumandan etkilendi. Takviye itfaiye veya merdivenli araç iste.", 4)
		if alev.size() > ceili(n.n / 2.0): continue
		if itfaiye.any(func(x): return x[0].p.distance_to(s.p) < 8): s.il += dt * (.3 if araclar.any(func(a): return a.tip == 26 and a.indi) else .16) * kat
		if s.il >= 1:
			s.tamam = true
			sahne.append({"p": s.p, "yon": 0.0, "no": randi() % 1000, "ey": Modeller.YURU, "yol": [s.p + Vector2(0, 4), s.p + Vector2(7, 11)], "hiz": 3.0, "sn": 6.0})
			soyle("Bir kişi kurtarıldı.")
			Ses.telsiz()
	if isaretler.all(func(s): return s.tamam):
		for x in polis: x[0].alev = null
		_sonraki_asama()


# --- Müdahale sahneleri ------------------------------------------------------
# Kurala etki etmez; görevlinin gözaltı, sedye taşıma gibi işlerini gösterir.

## Yatışan ya da teslim olan kişi: gözaltına alınır veya uzaklaşır.
func _ayril(a: Dictionary) -> void:
	if sahne.size() > 60: return
	var x = null
	for y in herkes():
		if y[0].tutsak != null or y[0].gorev != null or y[1].tip in ["medic", "fire", "rescue"] or y[0].p.distance_to(a.p) > (12.0 if a.silah else 5.5): continue
		if x == null or y[0].p.distance_to(a.p) < x.p.distance_to(a.p): x = y[0]
	var t := {"p": a.p, "yon": a.yon, "no": a.no, "ey": Modeller.KELEPCE, "yol": [], "hiz": 2.0, "sn": 90.0, "silah": a.silah, "tut": false}
	if x != null and (a.silah or satir.yontem != "calm" or a.no % 3 == 0):
		_yanina(x, t, "gozalti")
	else:
		t.ey = Modeller.YURU
		var f: Vector2 = (a.p - _merkez).normalized() if a.p.distance_to(_merkez) > .5 else Vector2.RIGHT
		t.yol = [a.p + f.rotated(randf_range(-.5, .5)) * 15]
		t.hiz = 2.0 if satir.yontem == "calm" else 4.4
		t.sn = 5.0
	sahne.append(t)

func _yanina(u: Dictionary, t: Dictionary, is_: String) -> void:
	var f: Vector2 = u.p - t.p
	u.tutsak = t
	u.is_ = is_
	u.mud = 2.0
	u.yol = [t.p + (f.normalized() if f.length() > .1 else Vector2.DOWN) * .75]
	t.tut = true

func _birak_tutsak(u: Dictionary) -> void:
	if u.tutsak != null: u.tutsak.tut = false
	u.tutsak = null
	u.mud = 0.0

func _sahneler(dt: float) -> void:
	for t in sahne:
		t.sn -= dt
		if t.ey == Modeller.YURU or t.get("sedye", false): _yuru(t, t.hiz, dt)
		if t.ey == Modeller.YURU and t.yol.is_empty(): t.sn = 0.0
	sahne = sahne.filter(func(t): return t.sn > 0)
	for e in ekipler:
		for u in e.u:
			if u.tutsak == null: continue
			var t: Dictionary = u.tutsak
			if u.yere or t.sn <= 0:
				_birak_tutsak(u)
				if not u.yere: u.yol = yol(u.p, e.p)
				continue
			if not u.yol.is_empty() and u.mud > 0: continue
			if u.mud > 0:
				u.mud -= dt
				u.yon = _yone(t.p - u.p)
				if u.mud > 0: continue
				# Çevre hâlâ hareketliyse görevli hatta döner, kişi yerinde bekler.
				if kisiler.any(func(a): return a.p.distance_to(u.p) < 9):
					_birak_tutsak(u)
					u.yol = yol(u.p, e.p)
					continue
				var h: Vector2 = ambulans.p if u.is_ == "sedye" and ambulans != null else (e.kaynak.p if e.kaynak != null else e.p)
				t.yol = yol(t.p, yola_cek(h + Vector2(0, -2.6)))
				if u.is_ == "gozalti": t.ey = Modeller.YURU
				t.kelepce = u.is_ == "gozalti"
				t.sn = 9.0
			u.p = t.p + Vector2(sin(t.yon), cos(t.yon)) * (1.05 if u.is_ == "sedye" else .7)
			u.yon = t.yon
			u.hareket = not t.yol.is_empty()
			if t.yol.is_empty(): t.sn = 0.0

func _yone(f: Vector2) -> float: return atan2(-f.x, -f.y)

func _kaza_kur() -> void:
	var n: Dictionary = noktalar[asama_no]
	for i in n.n: isaretler.append(_isaret(n.p + Vector2([-1.6, 2.2, -3.2, 3.4][i % 4], [1.4, 1.0, .4, 2.0][i % 4])))
	for i in 2: _arac_dekor(93 + i, n.p + Vector2(-1.5 + i * 3.6, -1.9), .66 - i * 1.6)
	_merkez = n.p
	if ambulans != null: _amb_git(n.p + Vector2(4.5, 3.5))

func _kat_kur() -> void:
	noktalar.clear()
	var oda: Array = q.floors[asama_no]
	for i in 4:
		var p := Vector2(-6.8 if i % 2 == 0 else 6.8, -11.5 if i < 2 else -2.5)
		noktalar.append({"ad": oda[i], "p": p, "n": q.guards, "tamam": false, "acik": false})
		for j in q.guards: _kisi(p + Vector2((j - (q.guards - 1) / 2.0) * 2.2, -1.5), 10, i, true)
		for j in q.perRoom:
			var s := _isaret(p + Vector2(signf(p.x) * 3.0, .4 + j * .9))
			s.oda = i
			isaretler.append(s)
	_merkez = Vector2(0, -7)
	toplam = q.guards * 4 * q.floors.size()

func _kisi(p: Vector2, can: float, nokta: int, silahli := false) -> Dictionary:
	var a := {"p": p, "ev": p, "can": can, "top": can, "nokta": nokta, "silah": silahli, "it": 0.0, "bek": randf_range(1.5, 4.5), "no": randi() % 1000, "gel": false, "git": 0.0, "yon": 0.0,
		"yol": [], "h": 1.0, "blok": 0.0, "gecikme": 0.0}
	kisiler.append(a)
	return a

func _toplan(n: Dictionary) -> void:
	n.tur += 1
	n.sonra = 0.0
	var i := 0
	for m in noktalar.size(): if is_same(noktalar[m], n): i = m
	var uzak: bool = n.tur > 1
	var aci: float = ((i + n.tur) % 4) * TAU / 4
	for j in n.n:
		var s := 1.0 if j % 2 else -1.0
		var p: Vector2 = n.p + Vector2(s * (1.26 + (j / 2 % 3) * .82), (j / 6 - (n.n - 1) / 6 / 2.0) * .92)
		var can := 36.0 if noktalar.size() == 1 and n.n >= 12 else (30.0 if noktalar.size() == 1 else (27.0 if n.n > 16 else 23.0))
		var a := _kisi(p, can, i)
		if uzak:
			a.p += Vector2.from_angle(aci) * (13 + n.tur * 1.7)
			a.gel = true
	toplam += n.n

func _hedef_sure() -> float:
	if tur == "bina": return q.floors.size() * 60.0
	var parca: int = q.parts.size() if q.has("parts") else 1
	if tur == "fight":
		if noktalar.size() > 1: return roundf(limit * (.5 if noktalar[0].turlar > 1 else .27))
		return roundf(30 + q.count * .9)
	if tur == "armed": return roundf(parca * 36 + q.count * 1.6)
	if tur == "search": return roundf(26 + q.count * 11)
	return roundf(parca * 32 + q.count * 1.5)


# --- Dünya -------------------------------------------------------------------

func _dunya(bolge: int, gece: bool) -> void:
	for x in CADDE.size():
		for z in range(-8, 8): _astar.add_point(x * 100 + z + 50, Vector2(CADDE[x], z * 18))
	for x in CADDE.size():
		for z in range(-8, 8):
			if z < 7: _astar.connect_points(x * 100 + z + 50, x * 100 + z + 51)
			if x < CADDE.size() - 1: _astar.connect_points(x * 100 + z + 50, (x + 1) * 100 + z + 50)
	var kar := bolge == 2
	var ortam := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("22315c") if gece else (Color("dcecf7") if kar else Color("9ddbfe"))
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("6f86d0") if gece else Color("cfe2f5")
	e.ambient_light_energy = .42 if gece else .4
	ortam.environment = e
	add_child(ortam)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-56, -38, 0)
	g.light_color = Color("b9c8ff") if gece else Color("fff4df")
	g.light_energy = .4 if gece else .5
	g.shadow_enabled = true
	g.directional_shadow_max_distance = 130
	g.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(g)
	var b := Modeller.Kurucu.new()
	if _alp:
		b.kutu(0, -.2, -30, 320, .2, 320, Color("f3faff"))
		b.kutu(0, 0, 4, 12, .03, 12, Color("5c7088"))
		b.kutu(-1.6, .03, 4, .7, .02, 5, Color("ffd257"))
		b.kutu(1.6, .03, 4, .7, .02, 5, Color("ffd257"))
		b.kutu(0, .03, 4, 3, .02, .7, Color("ffd257"))
	else:
		var yol := Color("8fa3b9") if not kar else Color("bccfdd")
		b.kutu(0, -.2, -10, 250, .2, 320, yol)
		var serit := Color("f4f9ff")
		for x in CADDE:
			for z in range(-140, 126, 5): if absf(x) > 1 or absf(z) > 24: b.kutu(x, 0, z, .16, .02, 2.2, serit)
		for z in range(-8, 8):
			for x in range(-118, 119, 6): if absf(x) > 26 or absf(z * 18) > 24: b.kutu(x, 0, z * 18, 2.4, .02, .16, serit)
		b.kutu(0, 0, 0, 51, .015, 47, yol.darkened(.07))
		b.kutu(0, .015, -2, 20, .02, 15, Color("f3dfc3") if bolge == 0 else (Color("aec4d0") if bolge == 1 else Color("f5fcff")))
		for i in 16:
			var u := i * TAU / 16
			var w := (i + 1) * TAU / 16
			b.yuz(Vector3(cos(u) * 4.6, .05, -2 + sin(u) * 4.6), Vector3(cos(w) * 4.6, .05, -2 + sin(w) * 4.6), Vector3(cos(w) * 4.1, .05, -2 + sin(w) * 4.1), Vector3(cos(u) * 4.1, .05, -2 + sin(u) * 4.1), Color("5f83a3"))
		for s in [-1, 1]:
			for z in [10, 19, -10, -19]:
				for x in 5: b.kutu(s * (7.6 + x * 3.6), .015, z, .12, .02, 7, serit)
			b.kutu(s * 25.4, .015, 0, .5, .03, 47, Color("2f9c97"))
		if op >= 0 or tur == "op":
			for i in 24: for j in 2: b.kutu(-5.75 + i * .5, .02, CIZGI + j * .5, .5, .02, .5, Color("2790f0") if (i + j) % 2 else Color.WHITE)
			for s in [-1, 1]: for i in 24: b.kutu(s * 31.75 - 5.75 + i * .5, .02, CIZGI, .5, .02, .5, Color("2790f0") if i % 2 else Color.WHITE)
	var yer := MeshInstance3D.new()
	yer.mesh = b.bitir()
	yer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(yer)
	var liste := {}
	var ekle := func(m: Mesh, p: Vector2, aci: float, olcek: Vector3):
		if not liste.has(m): liste[m] = []
		liste[m].append(Transform3D(Basis(Vector3.UP, aci).scaled(olcek), Vector3(p.x, 0, p.y)))
	var rs := RandomNumberGenerator.new()
	rs.seed = 47 + bolge
	if _alp:
		for i in 190:
			var p := Vector2(rs.randf_range(-105, 105), rs.randf_range(-130, 50))
			var yakin := p.length() < 11
			for a in DAG_NOKTA: if p.distance_to(Vector2(a[0], a[1])) < 5: yakin = true
			if yakin: continue
			if i % 4 == 0 and absf(p.x) > 16:
				var o := rs.randf_range(4, 9)
				ekle.call(Modeller.dag(), p, rs.randf() * TAU, Vector3(o, o, o))
			else: ekle.call(Modeller.agac(true), p, 0, Vector3.ONE * rs.randf_range(.8, 1.5))
	else:
		for xi in CADDE.size() - 1:
			for z in range(-8, 7):
				var x0: float = CADDE[xi]
				var en: float = CADDE[xi + 1] - x0
				var m := Vector2(x0 + en / 2, z * 18 + 9)
				if absf(m.x) < 20 and absf(m.y) < 24: continue
				var c := (xi * 7 + z * 5 + 40) % 7
				if c == 3 or c == 6:
					for i in 5: ekle.call(Modeller.agac(kar), m + Vector2(-8 + i * 4, rs.randf_range(-1.4, 1.4)), 0, Vector3.ONE * rs.randf_range(.9, 1.3))
				elif bolge == 1 and c % 2 == 0:
					for i in 3: ekle.call(Modeller.konteyner(i + c), m + Vector2(-6.4 + i * 6.4, 0), 0, Vector3.ONE)
				else:
					for i in 2: ekle.call(Modeller.bina(c + i * 2 + z + 8), m + Vector2(-4.9 + i * 9.8, 0), 0, Vector3.ONE)
		for s in [-1, 1]:
			for z in [-5.3, 5.3]:
				for i in 3: ekle.call(Modeller.agac(kar), Vector2(s * (13 + i * 4.3), z), 0, Vector3.ONE * .85)
	for m in liste:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = liste[m].size()
		for i in liste[m].size(): mm.set_instance_transform(i, liste[m][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		add_child(n)
	_coklu("halk", Modeller.figur(false), 780)
	_coklu("polis", Modeller.figur(true), 200)
	_coklu("kopek", Modeller.kopek(), 12)
	var sb := Modeller.Kurucu.new()
	sb.kutu(0, .5, 0, .66, .08, 2.1, Color("ffb02e"))
	sb.kutu(0, .58, .1, .6, .1, 1.7, Color("f4f7fb"))
	for x in [-1, 1]: for z in [-.8, .8]: sb.kutu(x * .26, 0, z, .07, .5, .07, Color("5d6f80"))
	_coklu("sedye", sb.bitir(), 8)
	_isik = Node3D.new()
	add_child(_isik)

func bina_kur() -> void:
	var b := Modeller.Kurucu.new()
	b.kutu(0, .05, -7, 23, .1, 19, Color("7191a4"))
	for i in 4:
		var p := Vector2(-6.8 if i % 2 == 0 else 6.8, -11.5 if i < 2 else -2.5)
		b.kutu(p.x, .12, p.y, 8.5, .06, 8.6, [Color("b9d2da"), Color("dcbd95"), Color("a9c6c9"), Color("bdbcd8")][i])
		var s := signf(p.x)
		for z in [-3.0, 3.0]: b.kutu(s * 2.45, .1, p.y + z, .35, 1.2, 2.9, Color("e9eee6"))
		b.kutu(s * 11.1, .1, p.y, .4, 1.2, 9, Color("e9eee6"))
		b.kutu(p.x, .1, p.y - 4.4, 8.6, 1.2, .35, Color("e9eee6"))
		b.kutu(p.x - s * 1, .1, p.y - 3.4, 3.4, .8, .8, Color("9f6a45"))
		b.kutu(p.x + s * 2.6, .1, p.y + 3.2, 1.6, .5, 1, Color("2b849b"))
	var n := MeshInstance3D.new()
	n.mesh = b.bitir()
	add_child(n)

func _coklu(ad: String, m: Mesh, n: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = ad in ["halk", "polis"]
	mm.mesh = m
	mm.instance_count = n
	for i in n: mm.set_instance_color(i, Color.WHITE)
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-200, -5, -200), Vector3(400, 40, 400))
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	add_child(i)
	_mm[ad] = mm

func _dekor(m: Mesh, p: Vector2, aci: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = Vector3(p.x, 0, p.y)
	n.rotation.y = aci
	add_child(n)
	return n


func _arac_dekor(tip: int, p: Vector2, aci: float) -> MeshInstance3D:
	var n := Modeller.arac_dugum(tip)
	n.position = Vector3(p.x, 0, p.y)
	n.rotation.y = aci
	add_child(n)
	return n


# --- Yol ---------------------------------------------------------------------

func _acik(p: Vector2) -> bool: return absf(p.x) <= 26 and absf(p.y) <= 24
func _cadde(x: float) -> float:
	var y: float = CADDE[0]
	for a in CADDE: if absf(a - x) < absf(y - x): y = a
	return y
func yola_cek(p: Vector2) -> Vector2:
	if _alp: return p.clamp(Vector2(-110, -130), Vector2(110, 50))
	if tur == "bina": return p.clamp(Vector2(-10.2, -15), Vector2(20, 22))
	p = p.clamp(Vector2(-103, -148), Vector2(103, 130))
	if _acik(p): return p
	var x := _cadde(p.x)
	var z := roundf(p.y / 18) * 18
	if absf(p.x - x) <= YARI - .5 or absf(p.y - z) <= YARI - .5: return p
	if absf(p.x - x) < absf(p.y - z): return Vector2(x + signf(p.x - x) * (YARI - .5), p.y)
	return Vector2(p.x, z + signf(p.y - z) * (YARI - .5))

func yol(a: Vector2, b: Vector2) -> Array:
	if tur == "bina": return _bina_yolu(a, b)
	if _alp or (_acik(a) and _acik(b)): return [b]
	if absf(a.x - b.x) < 5 and absf(_cadde(a.x) - a.x) < YARI and absf(_cadde(b.x) - b.x) < YARI: return [b]
	if absf(a.y - b.y) < 5 and absf(roundf(a.y / 18) * 18 - a.y) < YARI and absf(roundf(b.y / 18) * 18 - b.y) < YARI: return [b]
	var i := _astar.get_closest_point(a)
	var j := _astar.get_closest_point(b)
	var y: Array = Array(_astar.get_point_path(i, j))
	while y.size() > 1 and a.distance_to(y[1]) < y[0].distance_to(y[1]): y.pop_front()
	while y.size() > 1 and b.distance_to(y[-2]) < y[-1].distance_to(y[-2]): y.pop_back()
	var kay := Vector2(clampf(b.x - _cadde(b.x), -4, 4), clampf(b.y - roundf(b.y / 18) * 18, -4, 4)) if not _acik(b) else Vector2.ZERO
	return y.map(func(p): return p + kay) + [b]

func oda_no(p: Vector2) -> int:
	if absf(p.x) > 11.3 or absf(p.x) < 2.4 or p.y > 2 or p.y < -16: return -1
	return (1 if p.x > 0 else 0) + (2 if p.y > -7 else 0)

func _bina_yolu(a: Vector2, b: Vector2) -> Array:
	var u := oda_no(a)
	var w := oda_no(b)
	if u == w and (u >= 0 or (a.y > 2 and b.y > 2)): return [b]
	var y := []
	if u >= 0: y.append_array([Vector2(signf(a.x) * 3.4, noktalar[u].p.y), Vector2(signf(a.x) * 1.2, noktalar[u].p.y)])
	elif a.y > 2: y.append(Vector2(0, 2.6))
	if w >= 0: y.append_array([Vector2(signf(b.x) * 1.2, noktalar[w].p.y), Vector2(signf(b.x) * 3.4, noktalar[w].p.y)])
	elif b.y > 2: y.append(Vector2(0, 2.6))
	return y + [b]

func _yuru(a: Dictionary, hiz: float, dt: float) -> void:
	a.hareket = false
	var kalan := hiz * dt
	while kalan > 0 and not a.yol.is_empty():
		var f: Vector2 = a.yol[0] - a.p
		var d := f.length()
		if d > .01: a.yon = atan2(-f.x, -f.y)
		a.hareket = true
		if d <= kalan:
			a.p = a.yol.pop_front()
			kalan -= d
		else:
			a.p += f / d * kalan
			kalan = 0


# --- Araç ve ekip ------------------------------------------------------------

func _park(i: int) -> Vector2:
	if _alp: return Vector2(-7 + (i % 5) * 3.6, 13 + i / 5 * 7)
	if tur == "bina": return Vector2(-12 + (i % 5) * 6, 12 + i / 5 * 7)
	var ilk := [Vector2(-3.2, 11), Vector2(3.2, 11), Vector2(-9.4, 10), Vector2(9.4, 10), Vector2(-13, 10), Vector2(13, 10), Vector2(-16.6, 10), Vector2(16.6, 10), Vector2(-20.2, 10), Vector2(20.2, 10)]
	if i < ilk.size(): return ilk[i]
	i -= ilk.size()
	return Vector2((-1 if i % 2 else 1) * (9.4 + (i / 2 % 4) * 3.6), 19 if i < 8 else -19)

func _arac_gonder(tip: int, i: int, hazir: bool) -> void:
	var hava: bool = tip in Oyun.HAVA
	var p := _park(i)
	if op >= 0 and tip == 1: p = Vector2(-6.4 + (i % 3) * 6.4, 13.5)
	var a := {"tip": tip, "p": p if hazir else p + Vector2(0, 34 + (i % 5) * 5), "yol": [] if hazir else [p], "yon": 0.0, "indi": false, "hava": hava, "su": false, "bek": 0.0, "gaz": 0.0, "hareket": false,
		"no": araclar.filter(func(o): return o.tip == tip).size() + 1, "yuk": (6.0 if tip == 30 else 9.0) if hava else 0.0, "dugum": null, "destek": hava and not tur in ["search", "bina"], "sira": i}
	var n := _arac_dekor(tip, a.p, 0)
	if hava and tip != 30:
		var r := MeshInstance3D.new()
		r.mesh = Modeller.pervane()
		r.position.y = 2.6
		r.name = "Pervane"
		n.add_child(r)
	a.dugum = n
	araclar.append(a)

func destek_cagir(tip: int) -> void:
	_oneri.append(tip)
	if satir != null: satir.birim.append(tip)
	_arac_gonder(tip, araclar.size(), false)
	soyle(Oyun.veri.arac[tip] + " yolda.")

func _ekip_kur(tip: String, n: int, p: Vector2, arac = null) -> Dictionary:
	var e := {"tip": tip, "u": [], "p": p, "nokta": -1, "mod": "", "izin": false, "gaz": 0.0, "no": ekipler.size(), "kapi": -1, "is": null, "kaynak": arac}
	for i in n:
		e.u.append({"p": arac.p + Vector2((i % 2) * 2.6 - 1.3, 1) if arac != null else p, "yol": [], "can": 100.0, "yere": false, "yon": 0.0, "hareket": false, "koru": 0.0, "salla": 0.0, "bek": 0.0, "no": i, "gorev": null, "tutsak": null, "is_": "", "mud": 0.0, "hed": null, "hd": 99.0, "alev": null, "at": 9.0})
	ekipler.append(e)
	_diz(e, p)
	return e

func harf(e: Dictionary) -> String: return HARFLER[e.no % 26] + ("" if e.no < 26 else "2")
func renk(e: Dictionary) -> Color: return Color(RENKLER[e.no % RENKLER.size()])
func saglam(e: Dictionary) -> Array: return e.u.filter(func(u): return not u.yere)
func ekip_adi(e: Dictionary) -> String: return Oyun.veri.birim[e.tip]

func _diz(e: Dictionary, p: Vector2) -> void:
	e.p = p
	var a := saglam(e)
	var sut: int = maxi(1, mini(6, ceili(a.size() / (2.0 if a.size() > 6 else 1.0))))
	for i in a.size():
		if a[i].gorev != null or a[i].tutsak != null: continue
		var s := i / sut
		var satirdaki := mini(sut, a.size() - s * sut)
		var kay := Vector2((i % sut - (satirdaki - 1) / 2.0) * 1.0, s * 1.05)
		if tur == "bina": kay = Vector2(((i % 3) - 1) * .8, (i / 3) * .8)
		a[i].yol = yol(a[i].p, yola_cek(p + kay))

func _hedefe(e: Dictionary, p: Vector2) -> void:
	e.mod = ""
	e.kapi = -1
	_diz(e, yola_cek(p))

func ekip_yuru(e: Dictionary, p: Vector2) -> void:
	e.nokta = -1
	e.is = null
	_hedefe(e, p)

func bolgeye(e: Dictionary, i: int) -> void:
	if i < 0 or i >= noktalar.size() or noktalar[i].tamam: return
	var kac := ekipler.filter(func(o): return not is_same(o, e) and o.nokta == i).size()
	_hedefe(e, noktalar[i].p + Vector2(((kac % 3) - 1) * 2.4 * minf(kac, 1), 2.2 + kac * 1.1))
	e.nokta = i
	e.izin = true
	if asama == "yol": baslat()

func dagit() -> void:
	var acik := range(noktalar.size()).filter(func(i): return not noktalar[i].tamam)
	if acik.is_empty(): return
	for e in ekipler:
		if e.nokta >= 0 and not noktalar[e.nokta].tamam or saglam(e).is_empty(): continue
		acik.sort_custom(func(a, b): return _yuk(a) < _yuk(b))
		bolgeye(e, acik[0])
	soyle("Ekipler bölgelere dağıldı.")

func _yuk(i: int) -> float:
	var n := .01
	for e in ekipler: if e.nokta == i: n += saglam(e).size()
	return n / maxf(1, noktalar[i].n)

## Seçili ekibi olaya yollar.
func mudahale() -> void:
	var e = secili_ekip()
	if e == null: return
	match tur:
		"fight", "armed", "crash", "fire":
			var i := asama_no
			if tur == "fight":
				var acik := range(noktalar.size()).filter(func(j): return not noktalar[j].tamam)
				if acik.is_empty(): return
				acik.sort_custom(func(a, b): return e.p.distance_to(noktalar[a].p) < e.p.distance_to(noktalar[b].p))
				i = acik[0]
			bolgeye(e, i)
		"search": _aramaya(e)
		"op": ekip_yuru(e, e.p + Vector2(0, -4))
		"bina": soyle("Kat planında bir odaya dokun.")
	if asama == "yol": baslat()
	soyle(harf(e) + " ekibi ilerliyor.")

func bekle() -> void:
	var e = secili_ekip()
	if e == null: return
	e.mod = "bekle"
	for u in e.u: u.yol = []
	e.p = e.u[0].p
	soyle(harf(e) + " ekibi bekliyor.")

func secili_ekip(): return ekipler[secili] if secili >= 0 and secili < ekipler.size() else null

func _aramaya(e: Dictionary) -> void:
	var alinan := ekipler.filter(func(o): return not is_same(o, e) and o.nokta >= 0).map(func(o): return o.nokta)
	var acik := range(isaretler.size()).filter(func(i): return not isaretler[i].tamam and not i in alinan)
	if acik.is_empty(): acik = range(isaretler.size()).filter(func(i): return not isaretler[i].tamam)
	if acik.is_empty(): return
	acik.sort_custom(func(a, b): return e.p.distance_to(isaretler[a].p) < e.p.distance_to(isaretler[b].p))
	_hedefe(e, isaretler[acik[0]].p + Vector2(0, 1.2))
	e.nokta = acik[0]

func baslat() -> void:
	if asama == "yol":
		asama = "sahada"
		Ses.telsiz()

## Yöntem emri: kavga ve silahlı olaylarda bütün ekiplere işler.
func emir(yontem: String) -> void:
	Oyun.emir_ver(satir, yontem)
	for e in ekipler: e.izin = yontem != "wait"
	if yontem == "wait": return
	baslat()
	for e in ekipler:
		if tur == "bina": continue
		if e.nokta < 0 and e.tip != "medic":
			if noktalar.size() > 1 and tur == "fight": dagit()
			else: bolgeye(e, asama_no if tur == "armed" else 0)

func anons_yap() -> void:
	if anons > 0 or asama != "sahada": return
	anons = 12.0
	if gerginlik >= 0: gerginlik = maxf(0, gerginlik - 12 * beceri())
	if tur == "op":
		for a in kisiler: if a.p.distance_to(sef) < 13: a.can -= .85; a.it = .77
	soyle("Anons yapıldı.")
	Ses.ton(700, 310, .6)

func ambulans_cagir() -> void:
	if ambulans != null: return
	var h := _merkez + Vector2(4.5, 3.5)
	for e in ekipler:
		for u in e.u: if u.yere: h = u.p + Vector2(2.5, 1)
	if tur == "bina": h = Vector2(5, 7)
	ambulans = {"p": Vector2(h.x, h.y + 36), "yol": [], "yon": 0.0, "hareket": false, "dugum": null, "bek": 0.0}
	ambulans.dugum = _arac_dekor(90, ambulans.p, 0)
	_amb_git(h)
	Ses.siren()
	soyle("Ambulans yolda.")

func _amb_git(p: Vector2) -> void: ambulans.yol = yol(ambulans.p, yola_cek(p)) if tur != "bina" else [Vector2(5, 7)]

func gaz_at(p: Vector2, kaynak, arac := false) -> bool:
	var g: Array
	if arac: g = {17: [14.0, 5.0, 12.0, 6.0], 19: [20.0, 5.8, 10.0, 8.5], 23: [17.0, 6.8, 11.0, 7.0], 20: [12.0, 6.5, 8.0, 5.5]}[kaynak.tip]
	else: g = GAZ[{"crisis": "launcher", "gas": "launcher", "rapid": "launcher", "responder": "capsule"}.get(kaynak.tip, "pepper")]
	var a := saglam(kaynak) if not arac else []
	var c: Vector2 = kaynak.p if arac else (a[0].p if not a.is_empty() else kaynak.p)
	if kaynak.gaz > 0 or c.distance_to(p) > g[0] + 3: return false
	if not a.is_empty(): a[0].at = 0.0
	kaynak.gaz = g[2] * (1 - .1 * Oyun.sv("depo"))
	gaz_say += 1
	if gerginlik >= 0: gerginlik = minf(100, gerginlik + 4)
	_efekt.append({"tur": "gaz", "p": p, "r": g[1], "t": 0.0, "sn": 3.2, "guc": g[3]})
	Ses.ton(460, 90, .38)
	return true

func gaz_sec() -> void:
	var e = secili_ekip()
	if e == null or e.gaz > 0: return
	var en = null
	for a in kisiler: if not a.silah and (en == null or a.p.distance_squared_to(e.p) < en.p.distance_squared_to(e.p)): en = a
	if en == null or not gaz_at(en.p, e): soyle("Hedef gaz menzilinin dışında.")

func su_ac() -> void:
	if araba_secili != null and araba_secili.tip == 1:
		araba_secili.su = not araba_secili.su
		soyle("Su açık. Menzildeki kalabalık geri itilir." if araba_secili.su else "Su kapalı.")

func hava_modu() -> void:
	if araba_secili == null: return
	araba_secili.destek = not araba_secili.destek
	soyle("Helikopter kalabalığı izliyor." if araba_secili.destek else "Helikopter konumunda bekliyor.")

func arac_yuru(p: Vector2) -> void:
	var a = araba_secili
	if a == null: return
	a.destek = false
	a.yol = [p] if a.hava else yol(a.p, yola_cek(p))

func odaya(i: int) -> void:
	var e = secili_ekip()
	if e == null or tur != "bina": return
	for o in ekipler: if not is_same(o, e) and o.kapi == i: return soyle("Bu kapıda başka bir tim var.")
	if e.u.any(func(u): return u.gorev != null): return soyle("Bu tim refakat görevinde.")
	e.nokta = -1
	e.p = Vector2(signf(noktalar[i].p.x) * 1.3, noktalar[i].p.y)
	_diz(e, e.p)
	e.kapi = i
	soyle("%s timi %s kapısına gidiyor. Hazır olunca İçeri gir." % [harf(e), noktalar[i].ad])

func iceri_gir() -> void:
	var n := 0
	for e in ekipler:
		if e.kapi < 0: continue
		noktalar[e.kapi].acik = true
		e.nokta = e.kapi
		_diz(e, noktalar[e.kapi].p + Vector2(0, 1.4))
		e.nokta = e.kapi
		e.kapi = -1
		n += 1
	if n: 
		baslat()
		soyle("%d tim içeri giriyor." % n)
		Ses.ton(180, 60, .3)
	else: soyle("Önce bir tim seç ve odaya dokun.")

func ise_gonder(j: Dictionary) -> void:
	if j.tamam or j.bas < 0: return
	if HIZMET.has(j.tur) and j.arac == null:
		var p: Vector2 = j.p
		j.arac = {"p": p + Vector2(signf(p.x + .1) * 30, 0), "yol": [p + Vector2(3.4, 0)], "yon": 0.0, "hareket": false, "dugum": null}
		j.arac.dugum = _arac_dekor(HIZMET[j.tur], j.arac.p, 0)
	if j.tur == "air":
		var h := araclar.filter(func(a): return a.hava)
		if h.is_empty(): _arac_gonder(5, araclar.size(), false)
		h = araclar.filter(func(a): return a.hava)
		h[0].destek = false
		h[0].yol = [j.p]
	if j.tur in ["post", "bus"]:
		var e = secili_ekip()
		if e == null: return soyle("Önce bir ekip seç.")
		ekip_yuru(e, j.p + Vector2(0, 1.5))
		e.is = j
		j.ekip = e
	Ses.siren()
	soyle(j.yer + " için destek yola çıktı.")

func soyle(t: String, sn := 3.0) -> void:
	mesaj = t
	_mesaj_sn = sn


# --- Simülasyon --------------------------------------------------------------

func beceri() -> float:
	var g := 0.0
	if satir != null: g = Oyun.amir_gucu(satir.amir, satir) * (1.6 if Oyun.amir_uygun(satir.amir, satir) else .6)
	return (1 + Oyun.etki("egitim")) * (1 + g) * (1.15 if araclar.any(func(a): return a.tip == 29 and a.indi) else 1.0)

func herkes() -> Array:
	var a := []
	for e in ekipler: for u in e.u: if not u.yere: a.append([u, e])
	return a

func adimla(dt: float) -> void:
	if asama == "son": return
	_zaman += dt
	_mesaj_sn -= dt
	anons = maxf(0, anons - dt)
	for a in araclar.duplicate(): _arac_adimi(a, dt)
	for e in ekipler:
		e.gaz = maxf(0, e.gaz - dt)
		var h: float = 5.2 if e.tip in ["yunus", "responder", "medic", "rapid", "warden", "rescue", "k9", "fire"] else (3.4 if e.tip in KALKANLI + ["special"] else 4.0)
		for u in e.u:
			u.koru = maxf(0, u.koru - dt)
			u.salla = maxf(0, u.salla - dt)
			if u.yere: continue
			u.at += dt
			if u.tutsak != null and u.mud <= 0: continue
			_yuru(u, 2.6 if u.gorev != null else h, dt)
	if ambulans != null: _saglik(dt)
	_efektler(dt)
	_sahneler(dt)
	_bak -= dt
	if _bak <= 0:
		_bak = .3
		_bakis()
	if asama == "sahada" or tur == "op":
		saat += dt
		_tik += dt
		_kisi_yuru(dt)
		if _tik >= .1:
			_kurallar(_tik)
			_tik = 0.0
	if tur != "op" and asama == "sahada": _bitis(dt)

## Duran görevlileri en yakın hedefe çevirir.
func _bakis() -> void:
	for x in herkes():
		var u: Dictionary = x[0]
		u.hed = null
		u.hd = 99.0
		for a in kisiler:
			if a.git != 0 or a.gecikme > 0: continue
			var d: float = a.p.distance_to(u.p)
			if d < u.hd:
				u.hd = d
				u.hed = a.p
		if tur in ["crash", "search", "fire"]:
			for s in isaretler:
				if s.tamam: continue
				var d: float = s.p.distance_to(u.p)
				if d < u.hd:
					u.hd = d
					u.hed = s.p
		if u.hed != null and not u.hareket and u.tutsak == null and u.hd < 16: u.yon = _yone(u.hed - u.p)

func _arac_adimi(a: Dictionary, dt: float) -> void:
	a.gaz = maxf(0, a.gaz - dt)
	_yuru(a, 15.0 if a.hava else clampf(a.p.distance_to(a.yol[0]) * 1.1, 2.5, 15) if not a.yol.is_empty() else 0.0, dt)
	if a.hava:
		if a.destek and a.yol.is_empty() and not kisiler.is_empty() and randf() < dt:
			var h: Dictionary = kisiler.pick_random()
			if h.p.distance_to(a.p) > 6: a.yol = [h.p + Vector2(3, -2)]
		if tur == "search" and a.yol.is_empty():
			var acik := isaretler.filter(func(s): return not s.tamam)
			if not acik.is_empty():
				acik.sort_custom(func(x, y): return a.p.distance_to(x.p) < a.p.distance_to(y.p))
				if a.p.distance_to(acik[0].p) > 1: a.yol = [acik[0].p]
			baslat()
	if not a.yol.is_empty() or a.indi: return
	a.indi = true
	var n: int = Oyun.veri.koltuk[a.tip]
	if a.tip == 3:
		var p: Vector2 = Vector2(-5 + duvarlar.size() * 10, 2) if tur == "op" else (noktalar[duvarlar.size() % noktalar.size()].p + Vector2(0, 4.4) if not noktalar.is_empty() else a.p + Vector2(0, -4))
		duvarlar.append({"p": p, "can": 60.0, "dugum": _dekor(Modeller.bariyer(), p, 0)})
		return
	if n == 0 or (a.hava and tur == "search"): return
	if a.tip == 27 and ambulans == null and tur != "bina":
		ambulans = a
		araclar.erase(a)
		if tur == "crash": _amb_git(_merkez + Vector2(4.5, 3.5))
	var tip: String = Oyun.veri.ekip[a.tip]
	if satir != null and q.district == 2 and tip in ["police", "yunus"]: tip = "gendarme"
	var e := _ekip_kur(tip, n, a.p + Vector2(0, -3.4) if tur != "bina" else a.p + Vector2(0, -3), a)
	if secili_ekip() == null: secili = e.no
	Ses.telsiz()
	if tur in ["search", "crash", "fire"]:
		secili = e.no if ekipler.size() == 1 else secili
		if tur == "search": _aramaya(e)
		else: bolgeye(e, asama_no)
		baslat()
	elif satir != null:
		if satir.yontem == "":
			if not _sorul:
				_sorul = true
				emir_gerek.emit()
		else: emir(satir.yontem)
	else: ekip_yuru(e, Vector2([-4, 4, 0, -2, 2][e.no % 5], 5.4 + (e.no / 3) * 1.7))

func _vur(u: Dictionary, e: Dictionary, n: float) -> void:
	if u.yere or u.koru > 0: return
	var k: float = (.82 if e.tip in ["soldier", "special"] else 1.0) * (.76 if e.tip in KALKANLI else 1.0) * (1 - Oyun.etki("depo"))
	for a in araclar: if a.hava and a.destek and a.p.distance_to(u.p) < 11: k *= .75; break
	u.can -= n * k * .65
	u.koru = .58
	if u.can > 0: return
	u.can = 0.0
	u.yere = true
	u.yol = []
	if u.gorev != null:
		u.gorev.cikis = false
		u.gorev = null
	yarali += 1
	soyle("Yaralı personel var. Ambulans çağır.")
	Ses.ton(250, 90, .34)

func _saglik(dt: float) -> void:
	_yuru(ambulans, 15, dt)
	ambulans.bek -= dt
	if not ambulans.yol.is_empty(): return
	var uzak = null
	var mesgul := false
	for e in ekipler:
		for u in e.u:
			if u.can >= 100: continue
			if tur == "bina" or u.p.distance_to(ambulans.p) < 8.2:
				u.can = minf(100, u.can + dt * (20.0 if u.yere else 11.0) * (1 + Oyun.etki("revir") + (.3 if Oyun.yapildi("hastane") else 0.0)))
				if u.yere and u.can >= 98: _kalk(u, e)
				elif u.yere: mesgul = true
			elif u.yere and (uzak == null or u.p.distance_to(ambulans.p) < uzak.p.distance_to(ambulans.p)): uzak = u
	if uzak != null and not mesgul and ambulans.bek <= 0 and tur != "crash":
		ambulans.bek = 2.0
		_amb_git(uzak.p + Vector2(2, 1))

func _kalk(u: Dictionary, e: Dictionary) -> void:
	u.yere = false
	u.can = 100.0
	u.koru = 4.0
	u.yol = yol(u.p, e.p)

func _kisi_yuru(dt: float) -> void:
	for a in kisiler:
		a.it = maxf(0, a.it - dt)
		if a.git > 0:
			a.git -= dt
			a.p += Vector2(signf(a.p.x + .01) * 2.2, -2.8) * dt
			a.yon = _yone(Vector2(signf(a.p.x + .01) * 2.2, -2.8))
			continue
		if tur == "op":
			if a.gecikme > 0:
				a.gecikme -= dt
				continue
			var h: float = a.h * (-2.0 if a.it > 0 else (0.0 if a.blok > 0 else 1.0))
			a.blok = maxf(0, a.blok - dt)
			if a.yol.is_empty(): continue
			var f: Vector2 = a.yol[0] - a.p
			var d := f.length()
			if d > .01:
				a.p += f / d * h * dt * (2.0 if absf(a.p.x) > 40 or a.p.y < -40 else 1.0)
				a.yon = atan2(-f.x, -f.y)
			if d < .5: a.yol.pop_front()
		elif a.gel:
			var f: Vector2 = a.ev - a.p
			var tut := false
			for d in duvarlar: if d.can > 0 and d.p.distance_to(a.p) < 2.3: tut = true
			if f.length() < .3 or tut: a.gel = false
			else:
				a.p += f.normalized() * dt * (.5 if a.it > 0 else 2.3)
				a.yon = _yone(f)
			if tut: a.ev = a.p
		elif not a.silah:
			var s := 1.0 if a.no % 2 else -1.0
			a.p = a.p.lerp(a.ev + Vector2(s * (.9 if a.it > 0 else -.35 + .45 * cos(_zaman * 3.4 + a.no)), .4 * sin(_zaman * 2 + a.no)), minf(1, dt * 3))
			a.yon = s * PI / 2
			if a.can < a.top * .4: a.yon += s * 1.4

func _ates(a: Vector2, b: Vector2, kirmizi: bool) -> void:
	_efekt.append({"tur": "iz", "p": a, "h": b, "t": 0.0, "sn": .16, "k": kirmizi})
	Ses.ton(165 if kirmizi else 240, 55, .16, .16)

func _kurallar(dt: float) -> void:
	var polis := herkes()
	match tur:
		"fight": _kavga(dt, polis)
		"armed": _silahli(dt, polis)
		"bina": _bina(dt, polis)
		"op": _operasyon(dt, polis)
	if tur == "search" or tur == "crash": _isaretleme(dt, polis)
	if tur == "fire": _yangin(dt, polis)
	if tur == "fight" and q.count >= 12 or tur == "op": _firlat(dt, polis)
	for a in araclar:
		if a.tip == 1 and a.su and a.yol.is_empty(): _su(a, dt)
		if satir != null and satir.yontem == "gas" and a.tip in Oyun.GAZLI and a.indi and a.gaz <= 0 and tur == "fight":
			for h in kisiler: if h.p.distance_to(a.p) < 14: gaz_at(h.p, a, true); break
	var hekim := polis.filter(func(x): return x[1].tip == "medic")
	if not hekim.is_empty():
		for e in ekipler:
			for u in e.u:
				if u.can < 100 and hekim.any(func(x): return x[0].p.distance_to(u.p) < 5.5):
					u.can = minf(100, u.can + dt * 13)
					if u.yere and u.can >= 88: _kalk(u, e)

func _su(a: Dictionary, dt: float) -> void:
	for f in _efekt: if f.tur == "ates" and f.p.distance_to(a.p) < 14: f.t += dt * 6
	a.bek -= dt
	if a.bek > 0: return
	for h in kisiler:
		if h.git > 0 or h.p.distance_to(a.p) > 13: continue
		a.bek = 2.6
		_efekt.append({"tur": "su", "p": a.p, "h": h.p, "t": 0.0, "sn": .7})
		for x in kisiler:
			if x.p.distance_to(h.p) < 3:
				x.can -= .7 if tur == "op" else 5.0
				x.it = 1.0
		if gerginlik >= 0: gerginlik = minf(100, gerginlik + 1.2)
		Ses.ton(210, 68, .3, .2)
		return

func _firlat(dt: float, polis: Array) -> void:
	_atis -= dt
	if _atis > 0 or kisiler.is_empty() or polis.is_empty(): return
	_atis = .4
	for j in 12:
		var a: Dictionary = kisiler.pick_random()
		if a.git > 0 or a.it > 0: continue
		var h = null
		for x in polis: if x[0].p.distance_to(a.p) < 11: h = x; break
		if h == null: continue
		var s: String = ["tas", "sopa", "ates", "tas", "sopa", "tas"][_atis_no % 6]
		_atis_no += 1
		a.at = _zaman
		a.yon = _yone(h[0].p - a.p)
		_efekt.append({"tur": "at", "ne": s, "p": a.p, "h": h[0].p, "t": 0.0, "sn": 1.6 if s == "ates" else 1.1})
		_atis = 1.5 if toplam >= 700 else (2.1 if toplam >= 360 else (2.6 if toplam >= 200 else 3.1))
		return

func _efektler(dt: float) -> void:
	for f in _efekt:
		f.t += dt
		if f.tur == "gaz":
			for a in kisiler:
				if a.p.distance_to(f.p) < f.r and not a.silah:
					a.can -= f.guc * dt / f.sn * (1.0 if tur != "op" else .4) * 2.2
					a.it = maxf(a.it, .5)
		if f.tur == "ates" and f.t < f.sn:
			for x in herkes(): if x[0].p.distance_to(f.p) < 1.4: _vur(x[0], x[1], 13)
		if f.tur == "at" and f.t >= f.sn:
			for x in herkes():
				if x[0].p.distance_to(f.h) > 1.2: continue
				_vur(x[0], x[1], {"tas": 48, "sopa": 54, "ates": 34}[f.ne])
				if f.ne != "ates": break
			if f.ne == "ates": _efekt.append({"tur": "ates", "p": f.h, "t": 0.0, "sn": 5.8})
	_efekt = _efekt.filter(func(f): return f.t < f.sn)

func _kavga(dt: float, polis: Array) -> void:
	var yontem: String = satir.yontem
	var yetkili := polis.filter(func(x): return x[1].izin and yontem != "wait" and yontem != "")
	var yakin_say := {}
	var isi := 1.28 - .0078 * gerginlik
	var guclu: bool = q.count >= 12
	var ustun := araclar.filter(func(a): return a.hava)
	for a in kisiler:
		var n := 0
		var guc := 0.0
		var arac := 0.0
		var ilk = null
		for x in yetkili:
			var d: float = x[0].p.distance_squared_to(a.p)
			if d > 40.3: continue
			n += 1
			guc += 1.45 if x[1].tip in KALKANLI else (1.36 if x[1].tip == "warden" else 1.0)
			if x[1].tip == "liaison": arac += .18
			yakin_say[x[1].no * 100 + x[0].no] = true
			if ilk == null or d < 3.2: ilk = x
			if yontem == "baton" and d < 3.24 and x[0].salla <= 0:
				x[0].salla = .86
				a.can -= 1.15
				cop_say += 1
		if n == 0:
			a.can = minf(a.top, a.can + .3 * dt)
			continue
		var ek := (.45 if anons > 6 else 0.0) + (.26 if a.it > 0 else 0.0) + minf(arac, .42)
		if ustun.any(func(h): return h.p.distance_to(a.p) < 11): ek += .18
		a.can -= dt * (.68 + minf(.88, guc * (.094 if guclu else .16)) + ek) * isi * beceri()
		for d in duvarlar: if d.can > 0 and d.p.distance_to(a.p) < 5: a.it = maxf(a.it, .2)
		a.bek -= dt
		if a.bek <= 0 and ilk != null and ilk[0].p.distance_to(a.p) < 2.6:
			_vur(ilk[0], ilk[1], 11)
			a.bek = 3.2
	if yontem == "gas":
		for e in ekipler:
			if e.izin and e.gaz <= 0 and not saglam(e).is_empty():
				for a in kisiler: if a.p.distance_to(saglam(e)[0].p) < 6: gaz_at(a.p, e); break
	var biten := kisiler.filter(func(a): return a.can <= 0)
	kisiler = kisiler.filter(func(a): return a.can > 0)
	for a in biten: _ayril(a)
	cozulen += biten.size()
	_gerginlik(dt, yakin_say.size(), yetkili, yontem)
	for i in noktalar.size():
		var n: Dictionary = noktalar[i]
		if n.tamam or kisiler.any(func(a): return a.nokta == i): continue
		if n.tur < n.turlar:
			if n.sonra == 0:
				n.sonra = saat + 7
				soyle("%s · %d. dalga 7 sn sonra geliyor." % [n.ad, n.tur + 1])
			elif saat >= n.sonra: _toplan(n)
			continue
		n.tamam = true
		if noktalar.size() > 1: soyle(n.ad + " güvenli.")
		for e in ekipler: if e.nokta == i: e.nokta = -1
	# Görevli ekip bölgede uzakta kalanlara yaklaşır.
	for e in ekipler:
		if e.nokta < 0 or e.mod == "bekle" or not e.izin: continue
		var s := saglam(e)
		if s.is_empty() or s.any(func(u): return not u.yol.is_empty() and u.tutsak == null): continue
		for a in kisiler:
			if a.nokta == e.nokta and not a.gel and not s.any(func(u): return u.p.distance_to(a.p) < 5.9):
				_diz(e, a.p + Vector2(0, 1.5))
				break
	if vip != null and not vip.tamam:
		var engel := noktalar.any(func(n): return not n.tamam and n.p.x - vip.p.x < 10)
		if not engel and not polis.is_empty(): vip.p.x += dt * 3.2
		if vip.p.x > 76: vip.tamam = true

func _gerginlik(dt: float, yakin: int, yetkili: Array, yontem: String) -> void:
	if kisiler.is_empty(): return
	var ort := clampf(yakin * 2.3 / kisiler.size(), 0, 1)
	var d := 1.9 * (1 - ort) - .85 * ort - minf(1.2, yetkili.filter(func(x): return x[1].tip == "liaison").size() * .4) - (1.0 if anons > 7 else 0.0)
	if yakin > 0 and yontem == "baton": d += 1.25
	if araclar.any(func(a): return a.hava and a.destek): d -= .35
	d *= beceri() * Oyun.veri.zorluk[Oyun.k.zorluk][1] if d < 0 else Oyun.veri.zorluk[Oyun.k.zorluk][2]
	gerginlik = clampf(gerginlik + d * dt, 0, 100)
	if gerginlik < 100: return
	if buyume >= 3:
		gerginlik = 92
		return
	buyume += 1
	gerginlik = 66
	var acik := range(noktalar.size()).filter(func(i): return not noktalar[i].tamam)
	if acik.is_empty(): return
	var i: int = acik.pick_random()
	var n := clampi(roundi(noktalar[i].n * .2), 3, 12)
	var aci := Vector2.from_angle(randf() * TAU) * 13
	for j in n:
		var a := _kisi(noktalar[i].p + Vector2((1 if j % 2 else -1) * (1.5 + j % 3 * .7), j / 2 * .7 - 1), kisiler[0].top, i)
		a.p += aci
		a.gel = true
	toplam += n
	soyle("Gerginlik tavan yaptı, %d kişi daha katıldı. Anons yap veya takviye iste." % n, 4)
	Ses.telsiz()

func _silahli(dt: float, polis: Array) -> void:
	var yontem: String = satir.yontem
	var girebilir := yontem != "" and yontem != "wait"
	for a in kisiler:
		var yakin := polis.filter(func(x): return x[0].p.distance_to(a.p) < 10)
		if not yakin.is_empty(): a.yon = _yone(yakin[0][0].p - a.p)
		if yakin.is_empty() or not girebilir: continue
		var guc := 0.0
		for x in yakin: guc += (1.42 if x[1].tip == "special" else (2.0 if x[1].tip == "k9" else 1.0)) + (.5 if yontem == "gun" else 0.0)
		a.can -= dt * (.18 + minf(1.5, guc * .178)) * beceri()
		if yontem == "gun":
			a.bek2 = a.get("bek2", .5) - dt
			if a.bek2 <= 0:
				a.bek2 = 1.1
				var x: Array = yakin.pick_random()
				_ates(x[0].p, a.p, false)
				a.can -= 3.6
		a.bek -= dt
		if a.bek <= 0:
			var x: Array = yakin.pick_random()
			_ates(a.p, x[0].p, true)
			_vur(x[0], x[1], 16.0 if x[1].tip == "special" and randf() < .5 else 39.0)
			a.bek = 3.4
	_teslim()
	if kisiler.is_empty():
		for s in isaretler:
			if s.tamam or polis.is_empty(): continue
			s.p.y += dt * 1.8
			s.il = clampf((s.p.y - noktalar[asama_no].p.y + 2) / 9, 0, 1)
			if s.il >= 1: s.tamam = true
		if isaretler.all(func(s): return s.tamam): _sonraki_asama()

func _teslim() -> void:
	var biten := kisiler.filter(func(a): return a.can <= 0)
	kisiler = kisiler.filter(func(a): return a.can > 0)
	if not biten.is_empty():
		if tur != "bina": for a in biten: _ayril(a)
		cozulen += biten.size()
		soyle("Şüpheli teslim oldu.")

func _sonraki_asama() -> void:
	if noktalar[asama_no].tamam: return
	noktalar[asama_no].tamam = true
	if asama_no + 1 >= noktalar.size(): return
	asama_no += 1
	if tur == "armed": _silahli_kur()
	elif tur == "fire": _yangin_kur()
	else: _kaza_kur()
	soyle("%s · Ekipler yeni noktaya geçiyor." % noktalar[asama_no].ad, 4)
	for e in ekipler: bolgeye(e, asama_no)

func _bina(dt: float, polis: Array) -> void:
	for e in ekipler:
		if e.nokta < 0: continue
		var icerde := saglam(e).filter(func(u): return oda_no(u.p) == e.nokta)
		if icerde.is_empty(): continue
		var h = null
		for a in kisiler: if a.nokta == e.nokta: h = a; break
		e.bek = e.get("bek", .4) - dt
		if h != null:
			if e.bek <= 0:
				e.bek = .6 if satir.yontem == "gun" else 1.0
				_ates(icerde[0].p, h.p, false)
				h.can -= 3.5 * beceri()
		else:
			for s in isaretler:
				if s.tamam or s.cikis or s.oda != e.nokta: continue
				var r = null
				for u in icerde: if u.gorev == null: r = u; break
				if r == null: break
				s.cikis = true
				r.gorev = s
				r.yol = yol(s.p, Vector2((s.oda % 2) * 1.6 - .8, 6.5))
				r.p = s.p + Vector2(.5, 0)
	for a in kisiler:
		var yakin := polis.filter(func(x): return oda_no(x[0].p) == a.nokta)
		if yakin.is_empty(): continue
		a.yon = _yone(yakin[0][0].p - a.p)
		a.bek -= dt
		if a.bek <= 0:
			a.bek = 4.2
			var x: Array = yakin.pick_random()
			_ates(a.p, x[0].p, true)
			_vur(x[0], x[1], 33)
	_teslim()
	for x in polis:
		var u: Dictionary = x[0]
		if u.gorev == null: continue
		u.gorev.p = u.p + Vector2(.6, .3)
		if u.yol.is_empty():
			u.gorev.tamam = true
			u.gorev = null
	for i in 4: noktalar[i].tamam = not kisiler.any(func(a): return a.nokta == i) and isaretler.all(func(s): return s.oda != i or s.tamam)
	if noktalar.all(func(n): return n.tamam) and asama_no + 1 < q.floors.size():
		asama_no += 1
		_kat_kur()
		var i := 0
		for e in ekipler:
			e.nokta = -1
			e.p = Vector2(-4 + (i % 3) * 4, 4 + i / 3 * 3)
			for j in e.u.size():
				e.u[j].p = e.p + Vector2(j % 4 - 1.5, j / 4) * .8
				e.u[j].yol = []
			i += 1
		soyle("%d. kata çıkıldı. Timleri yeni kapılara gönder." % (asama_no + 1), 4)

func _isaretleme(dt: float, polis: Array) -> void:
	for i in isaretler.size():
		var s: Dictionary = isaretler[i]
		if s.tamam: continue
		var hiz := 0.0
		if tur == "search":
			for x in polis: if x[0].p.distance_to(s.p) < 6.5: hiz = maxf(hiz, {"rescue": .24, "k9": .3}.get(x[1].tip, .13))
			for a in araclar: if a.hava and a.p.distance_to(s.p) < 5: hiz = maxf(hiz, .17)
		elif ambulans != null and ambulans.yol.is_empty() and ambulans.p.distance_to(s.p) < 10 and polis.filter(func(x): return x[0].p.distance_to(s.p) < 7).size() >= 2:
			hiz = .075 * (1 + Oyun.etki("revir") * .6) * (1.5 if araclar.any(func(a): return a.tip == 31 and a.indi) else 1.0)
		s.il += dt * hiz * (1 + Oyun.amir_gucu(satir.amir, satir))
		if s.il < 1: continue
		s.tamam = true
		Ses.telsiz()
		if tur == "crash":
			var t := {"p": s.p, "yon": PI, "no": i * 37 + 3, "ey": Modeller.YATIS, "yol": [], "hiz": 2.4, "sn": 12.0, "sedye": true, "tut": false}
			sahne.append(t)
			var b := polis.filter(func(x): return x[0].tutsak == null and x[0].gorev == null and x[0].p.distance_to(s.p) < 9)
			b.sort_custom(func(x, y): return x[0].p.distance_to(s.p) < y[0].p.distance_to(s.p))
			if not b.is_empty(): _yanina(b[0][0], t, "sedye")
		if tur == "search":
			for e in ekipler: if e.nokta == i or e.nokta < 0: _aramaya(e)
	if tur == "crash" and isaretler.all(func(s): return s.tamam): _sonraki_asama()

func _bitis(dt: float) -> void:
	var tamam: bool = kisiler.is_empty() and isaretler.all(func(s): return s.tamam) and (tur == "search" or noktalar.all(func(n): return n.tamam)) and (vip == null or vip.tamam)
	var yerde := ekipler.any(func(e): return e.u.any(func(u): return u.yere))
	if tamam and not yerde:
		_bit += dt
		if _bit > (5.0 if sahne.any(func(t): return t.get("tut", false)) else .8): _sonuc(true)
		return
	elif tamam and ambulans == null and fmod(saat, 6) < dt: soyle("Olay sakin. Yaralı personel için ambulans çağır.")
	if saat >= limit: _sonuc(false)

func pay() -> int: return q.count / 60 if satir != null else 0

func _sonuc(ok: bool) -> void:
	asama = "son"
	var temiz := yarali <= pay() and olu == 0
	saat -= _bit
	var hizli := saat <= hedef and olu == 0
	var guven := 0.0
	if tur == "fight":
		guven = maxf(-6, -gaz_say * (1.6 if q.count < 15 else .45) - minf(2, cop_say * .05)) + (1.5 if gaz_say == 0 and cop_say == 0 and olu == 0 else 0.0) - minf(60, olu * 6)
	elif satir.yontem == "calm": guven = 1.0
	bitti.emit({"ok": ok, "local": true, "stars": 1 + int(temiz) + int(hizli), "temiz": temiz, "hizli": hizli, "trust": guven, "dead": olu, "injuries": yarali, "gas": gaz_say, "guns": 1 if olu else 0, "sure": ceili(saat)})

## Uzaktan ekrana dönerken ilerlemeyi satıra yazar.
func birak() -> void:
	if satir == null: return
	var f := 0.0
	if toplam > 0 and tur != "search" and tur != "crash": f = float(cozulen) / toplam
	elif not isaretler.is_empty(): f = float(isaretler.filter(func(s): return s.tamam).size()) / isaretler.size()
	satir.gecen = maxf(satir.gecen, clampf(7 + f * (Oyun.sure(satir) - 7), 0, Oyun.sure(satir) - 2)) if not ekipler.is_empty() else satir.gecen


# --- Operasyon ---------------------------------------------------------------

func _dalga_baslat() -> void:
	dalga += 1
	asama = "sahada"
	ara = 0.0
	var yonler: String = q.directions[dalga]
	var sira := [0, 0, 0, 0, 0, 0, 0]
	for i in q.waves[dalga]:
		var d := int(yonler[i % yonler.length()])
		var r: int = sira[d]
		sira[d] += 1
		var s := -1.0 if d in [0, 3, 5] else 1.0
		var serit := (r % 5 - 2) * 1.5
		var g := r / 5
		var uc := s * (1 + absf(serit) * 1.1)
		var a := _kisi(Vector2.ZERO, .81 + maxi(0, Oyun.op_sirasi().find(op)) * .05 + dalga * .032, 0)
		match d:
			0, 1:
				a.p = Vector2(s * (30 + g * 1.5), serit)
				a.yol = [Vector2(uc, serit)]
			2:
				a.p = Vector2(serit, -34 - g * 1.5)
				a.yol = [Vector2(serit, -10), Vector2(uc, 0)]
			3, 4:
				a.p = Vector2(s * (38 + g * 1.7), -18 + serit)
				a.yol = [Vector2(uc, -18 + serit), Vector2(uc, 0)]
			_:
				a.p = Vector2(s * 31.75 + serit, -40 - g * 1.5)
				a.yan = r < mini(19, 9 + op * 2)
				a.yol = [] if a.yan else [Vector2(a.p.x, serit), Vector2(uc, serit)]
				if a.yan: uc = a.p.x
		a.yol.append(Vector2(uc, CIZGI + 1.5))
		a.h = 1.12 + randf() * .33 + .035 * minf(op, 6)
		a.dir = d
	for j in isler: if j.dalga == dalga + 1: j.bas = saat
	soyle("%d. dalga · %s" % [dalga + 1, yon_adi(dalga)], 4)
	Ses.telsiz()

func yon_adi(i: int) -> String:
	var a := PackedStringArray()
	for c in q.directions[i]:
		var ad: String = ["Batı", "Doğu", "Kuzey", "Pazar", "Gar", "Batı bulvarı", "Doğu bulvarı"][int(c)]
		if not ad in a: a.append(ad)
	return " · ".join(a)

func _operasyon(dt: float, polis: Array) -> void:
	if ara > 0:
		ara -= dt
		if ara <= 0: _dalga_baslat()
	for x in polis:
		var en = null
		var m := 54.0 if x[1].tip == "liaison" else 14.8
		var tut := 2.7 if x[1].tip in KALKANLI else 1.3
		for a in kisiler:
			if a.git > 0: continue
			var d: float = x[0].p.distance_squared_to(a.p)
			if d < tut and a.get("tutul", 0.0) < 6.2:
				a.blok = .2
				a.tutul = a.get("tutul", 0.0) + dt
			if d < m:
				m = d
				en = a
		if en != null: en.can -= dt * (1.46 if x[1].tip in ["soldier", "special"] else 1.12) * (1.3 if x[0].p.distance_to(sef) < 5 else 1.0) * (1 + Oyun.etki("egitim"))
	for d in duvarlar:
		if d.can <= 0: continue
		for a in kisiler:
			if absf(a.p.x - d.p.x) < 3 and absf(a.p.y - d.p.y) < .8:
				a.blok = .2
				d.can -= dt * .4
		if d.can <= 0: d.dugum.hide()
	for h in araclar:
		if h.hava and h.destek: for a in kisiler: if a.p.distance_to(h.p) < 8: a.can -= .17 * dt; a.blok = maxf(a.blok, .04)
	for a in kisiler:
		if a.git == 0 and a.can <= 0:
			a.git = 1.3
			cozulen += 1
		elif a.p.y > CIZGI and a.git == 0:
			a.git = -1.0
			gecis += 1
			kontrol = maxf(0, kontrol - 10)
			Ses.ton(175, 83, .28)
	kisiler = kisiler.filter(func(a): return a.git >= 0 and not (a.can <= 0 and a.git <= .1))
	for j in isler: _is(j, dt, polis)
	if kontrol <= 0: return _op_son(false)
	if dalga < 0 or not kisiler.is_empty() or ara > 0: return
	if dalga + 1 < q.waves.size():
		ara = 8.0
		soyle("Sıradaki dalga · " + yon_adi(dalga + 1), 5)
	elif isler.all(func(j): return j.tamam):
		if ekipler.any(func(e): return e.u.any(func(u): return u.yere)):
			if ambulans == null and fmod(saat, 6) < dt: soyle("Meydan güvende. Yaralılar için ambulans çağır.")
		else: _op_son(true)
	elif fmod(saat, 8) < dt: soyle("Meydan güvende. Kalan ihbarları tamamla.")

func _is(j: Dictionary, dt: float, polis: Array) -> void:
	if j.arac != null: _yuru(j.arac, 9.0, dt)
	if j.tamam or j.bas < 0: return
	var yakin := polis.filter(func(x): return x[0].p.distance_to(j.p) < 5.7).size() >= 2
	var calis := false
	match j.tur:
		"air": calis = araclar.any(func(a): return a.hava and a.p.distance_to(j.p) < 6)
		"post": calis = yakin
		"bus": calis = yakin and j.arac != null and j.arac.yol.is_empty()
		_: calis = j.arac != null and j.arac.yol.is_empty()
	if calis: j.ilerleme += dt / Oyun.veri.hizmet[j.tur][2]
	if j.ilerleme < 1: return
	j.tamam = true
	j.hizli = saat - j.bas <= j.limit
	kontrol = minf(100, kontrol + 10)
	if j.arac != null: j.arac.yol = [j.p + Vector2(signf(j.p.x + .1) * 40, 0)]
	if j.ekip != null and j.ekip.is != null:
		var e: Dictionary = j.ekip
		ekip_yuru(e, Vector2([-4, 4, 0][e.no % 3], 6))
	for h in araclar: if h.hava and j.tur == "air": h.destek = true
	soyle(j.yer + " · Yardım tamamlandı. Kontrol +10")
	Ses.telsiz()

func _op_son(ok: bool) -> void:
	asama = "son"
	var zamaninda := isler.all(func(j): return j.hizli)
	bitti.emit({"ok": ok, "op": op, "stars": 1 + int(gecis == 0) + int(zamaninda), "gecis": gecis, "zamaninda": isler.filter(func(j): return j.hizli).size(), "is": isler.size(), "injuries": yarali, "dead": olu, "sure": ceili(saat)})


# --- Çizim -------------------------------------------------------------------

func _bebek(ad: String, n: int, p: Vector2, yon: float, y: float, veri_: Color) -> void:
	_mm[ad].set_instance_transform(n, Transform3D(Basis(Vector3.UP, yon).scaled(Vector3.ONE * 1.12), Vector3(p.x, y, p.y)))
	_mm[ad].set_instance_custom_data(n, veri_)

## Sivil görünüşü kişi numarasından türer, böylece her karede aynı kalır.
func _sivil(no: int, ey: int, faz: float, esya := "", gomlek := -1) -> Color:
	var g: int = gomlek if gomlek >= 0 else 16 + no % 14
	return Modeller.ozel(ey, faz, esya, ["kisa", "uzun", "bere2", "kisa", "uzun"][no / 3 % 5], g, no / 5 % 8, no / 7 % 4)

func _kisi_eylem(a: Dictionary) -> Array:
	var f: float = _zaman * 6 + a.no
	var atis: float = _zaman - a.get("at", -9.0)
	if atis < .7: return [Modeller.FIRLAT, atis / .7, "tas"]
	if a.git > 0: return [Modeller.YURU, _zaman * 12 + a.no, ""]
	if a.silah: return [Modeller.NISAN, f, "tufek"]
	if tur == "op":
		if a.blok > 0: return [Modeller.KAVGA if a.no % 3 else Modeller.YUMRUK, f, "cop" if a.no % 5 == 0 else ""]
		return [Modeller.YURU if a.it <= 0 else Modeller.COMEL, _zaman * 9 + a.no, "cop" if a.no % 5 == 0 else ""]
	if a.gel: return [Modeller.YURU, _zaman * 10 + a.no, ""]
	if a.it > .3 and gaz_say > 0: return [Modeller.COMEL, f, ""]
	if a.can < a.top * .4: return [Modeller.DUR, _zaman * 1.5 + a.no, ""]
	return [Modeller.YUMRUK if a.no % 4 == 0 else Modeller.KAVGA, f, ""]

func _ekip_eylem(e: Dictionary, u: Dictionary) -> Array:
	var f: float = _zaman * 5 + u.no * 1.9
	var b: Array = Modeller.BIRIM[e.tip]
	var esya: String = b[3]
	var yontem: String = satir.yontem if satir != null else "baton"
	if u.yere: return [Modeller.YATIS, 0.0, ""]
	if u.tutsak != null:
		if u.mud > 0 and u.yol.is_empty(): return [Modeller.TEDAVI, _zaman * 7, ""]
		if u.mud <= 0: return [Modeller.TASI, _zaman * 8, ""]
	if u.hareket: return [Modeller.YURU, _zaman * 10 + u.no * 2.1, esya]
	if u.at < .8: return [Modeller.FIRLAT if e.tip not in ["gas", "responder"] else Modeller.NISAN, u.at / .8, esya]
	match tur:
		"fire":
			if e.tip == "fire": return [Modeller.HORTUM, f, esya] if u.alev != null else [Modeller.DUR, f * .3, ""]
			if u.hd < 14 and u.no % 2 == 0: return [Modeller.TRAFIK, f * .5, esya]
		"crash":
			if e.tip == "traffic" and u.no > 0: return [Modeller.TRAFIK, f * .7, esya]
			if u.hd < 7 and u.no < 2 and ambulans != null: return [Modeller.TEDAVI, f, ""]
		"armed", "bina":
			if u.hd < 15 and e.tip != "medic": return [Modeller.NISAN, f, esya if e.tip in KALKANLI else "tufek"]
		"fight", "op":
			if u.hd < 7.5:
				if e.tip == "liaison": return [Modeller.ANONS, f, esya]
				if e.tip in ["medic", "soldier", "special", "gas"]: return [Modeller.NISAN if e.tip != "medic" else Modeller.DUR, f, esya]
				if yontem == "baton" and u.hd < 3.4: return [Modeller.COP, (.86 - u.salla) * 5.2 if tur == "fight" else f, esya if e.tip in KALKANLI else "cop"]
				if e.tip in KALKANLI: return [Modeller.KALKAN, f, esya]
				if yontem in ["wait", ""]: return [Modeller.DUR, f * .3, esya]
				return [Modeller.SAKIN, f * .8, "cop" if yontem == "baton" else esya]
	if e.tip == "medic":
		for x in ekipler: for y in x.u: if y.yere and y.p.distance_to(u.p) < 5.5: return [Modeller.TEDAVI, f, ""]
	return [Modeller.DUR, f * .3, esya]

func ciz() -> void:
	var i := 0
	var kirmizi := [16, 18, 17, 24]
	var sari := [20, 31, 28, 27]
	for a in kisiler:
		if i >= 690: break
		if a.gecikme > 0: continue
		var x := _kisi_eylem(a)
		var g: int = 26 if a.silah else ([16, 17, 18, 24, 25, 26, 21, 29][a.no % 8] if tur == "op" else (kirmizi if a.no % 2 == 0 else sari)[a.no / 2 % 4])
		_bebek("halk", i, a.p, a.yon, 0, _sivil(a.no, x[0], x[1], x[2], g))
		i += 1
	var sd := 0
	for s in isaretler:
		if s.tamam or s.has("alev") or i >= 700: continue
		var ey: int = Modeller.YURU if s.cikis else {"crash": Modeller.YATIS, "search": Modeller.YUMRUK, "fire": Modeller.YUMRUK}.get(tur, Modeller.COMEL)
		if tur == "armed" and s.il > 0: ey = Modeller.YURU
		_bebek("halk", i, s.p, PI, 0, _sivil(int(absf(s.p.x * 7 + s.p.y * 3)), ey, _zaman * 6, "", 19 + int(absf(s.p.x)) % 5))
		i += 1
	for t in sahne:
		if i >= 770: break
		var sed: bool = t.get("sedye", false) and t.sn < 9.01 and t.tut
		if sed and sd < 8:
			_mm.sedye.set_instance_transform(sd, Transform3D(Basis(Vector3.UP, t.yon), Vector3(t.p.x, 0, t.p.y)))
			sd += 1
		var ey: int = t.ey
		_bebek("halk", i, t.p - (Vector2(sin(t.yon), cos(t.yon)) * -.1 if sed else Vector2.ZERO), t.yon, .55 if sed else 0.0, _sivil(t.no, Modeller.KELEPCE_YURU if t.get("kelepce", false) else ey, _zaman * 9 + t.no, "", 26 if t.get("silah", false) else -1))
		i += 1
	_mm.sedye.visible_instance_count = sd
	if vip != null and not vip.tamam:
		_bebek("halk", i, vip.p, -PI / 2, 0, _sivil(1, Modeller.YURU, _zaman * 9, "", 25))
		i += 1
	_mm.halk.visible_instance_count = i
	i = 0
	var k := 0
	for e in ekipler:
		var b: Array = Modeller.BIRIM[e.tip]
		for u in e.u:
			if i >= 198: break
			var x := _ekip_eylem(e, u)
			_bebek("polis", i, u.p, u.yon, 0, Modeller.ozel(x[0], x[1], x[2], b[2], b[0], b[1], (e.no + u.no) % 4))
			i += 1
			if e.tip == "k9" and not u.yere and k < 12:
				var c: Vector2 = u.p + Vector2(cos(u.yon), -sin(u.yon)) * .8 - Vector2(sin(u.yon), cos(u.yon)) * .5
				_mm.kopek.set_instance_transform(k, Transform3D(Basis(Vector3.UP, u.yon), Vector3(c.x, absf(sin(_zaman * 11)) * .1 if u.hareket else 0.0, c.y)))
				k += 1
	_mm.kopek.visible_instance_count = k
	_bebek("polis", i, sef, 0, 0, Modeller.ozel(Modeller.ANONS if anons > 8 else Modeller.DUR, _zaman * 2, "megafon" if anons > 8 else "", "sef", 15, 0, 0))
	_mm.polis.visible_instance_count = i + 1
	for a in araclar + ([ambulans] if ambulans != null else []) + isler.filter(func(j): return j.arac != null).map(func(j): return j.arac):
		var d: MeshInstance3D = a.dugum
		d.position = Vector3(a.p.x, a.get("yuk", 0.0) + (sin(_zaman * 1.5) * .25 if a.get("hava", false) else 0.0), a.p.y)
		if a.hareket: d.rotation.y = lerp_angle(d.rotation.y, a.yon, .15)
		if d.has_node("Pervane"): d.get_node("Pervane").rotation.y = _zaman * 22

func efektler() -> Array: return _efekt
