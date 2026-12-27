class_name Yarma
extends RefCounted
## Sarılan kalabalık çemberin en zayıf yerine yüklenir. Tek düğme: Gediği kapat. En yakın görevliler oraya koşar.
## Zamanında dolarsa çember dayanır; dolmazsa bir grup kaçar, oradaki görevliler darbe alır.

const SURE := 10.0
const GENIS := 2.8              # gediğin yarıçapı
const GELEN := 5                # düğmeyle koşan görevli
const EN_AZ := 8                # daha küçük kalabalık denemez

var s                           # Saha
var aktifti := false
var no := -1                    # nokta
var yer := Vector2.ZERO         # gediğin çember üstündeki yeri
var yon := Vector2.ZERO
var sn := 0.0
var basildi := false
var kisi := []
var kacan := 0
var guven := 0.0
var sonuc := []                 # [yazı, iyi mi]: olay raporuna
var _gerek := 0
var _sarili := 0.0
var _hak := 0
var _bekle := 10.0
var _tut := 0.0

func _init(saha) -> void: s = saha

func kur() -> void:
	if not s.tur in ["fight", "guard"]: return
	# Kariyerde olay türünü ilk kez oynayan önce temel emirleri öğrenir.
	if not Oyun.acik and Oyun.k.get("ogren", {}).get(s.tur, 0) < 1: return
	_hak = 2 if s.q.get("count", 0) >= 60 else 1
	_bekle = randf_range(5, 9)

func aktif() -> bool: return aktifti

func orada() -> int:
	var n := 0
	for x in s.herkes(): if not x[0].yere and x[0].p.distance_to(yer) < GENIS: n += 1
	return n

func etiket() -> String: return "Çemberi yarıyorlar · %d sn" % ceili(sn) if orada() < _gerek else "Çember dayanıyor"
func yonlendir() -> Array: return ["Kalabalık çemberi yarmak istiyor. Gediği kapat’a bas.", "hat"] if not basildi else ["Ekipler gediğe koşuyor.", ""]

## En az görevli düşen yön. Kalkanlı iki kişilik sayılır, arkası duvar olan yön seçilmez.
func _zayif(c: Vector2, r: float) -> Vector2:
	var en := Vector2.ZERO
	var m := 1e9
	var a0 := randf() * TAU
	for j in 16:
		var d := Vector2.from_angle(a0 + j * TAU / 16)
		var p := c + d * r
		if s.engel.cikis(p + d * 5).length() > .02 or s.engel.kapali(c, p + d * 6): continue
		var g := 0.0
		for x in s.herkes():
			if not x[0].yere and x[0].p.distance_to(p) < GENIS + .6: g += 2.0 if s._kalkanli(x[1]) else 1.0
		if g < m:
			m = g
			en = d
	return en

func _basla(i: int, l: Array) -> void:
	var k: Array = s.noktalar[i].cem
	yon = _zayif(k[0], k[1])
	if yon == Vector2.ZERO: return
	no = i
	yer = k[0] + yon * (k[1] + .3)
	l.sort_custom(func(a, b): return a.p.distance_squared_to(yer) < b.p.distance_squared_to(yer))
	kisi = l.slice(0, clampi(ceili(l.size() * .35), 4, 10))
	for j in kisi.size():
		var a: Dictionary = kisi[j]
		if a.get("es") != null: a.es.es = null
		a.es = null
		a.ev_once = a.ev
		a.ev = s.engel.bosalt(yer - yon * (1.5 + (j / 4) * .8) + yon.orthogonal() * ((j % 4) - 1.5) * .8)
		a.gel = true
	aktifti = true
	basildi = false
	_hak -= 1
	_tut = 0.0
	sn = SURE * Oyun.pay_zor()
	_gerek = orada() + 2
	s.seslen(kisi[0].p, "Buradan çıkıyoruz!", 2.0)
	s.soyle("Kalabalık çemberi yarmak istiyor. Gediği kapat’a bas.", 5)
	Ses.telsiz()

## Tek düğme: gediğe uzak kalan en yakın görevliler, önce çevik, oraya koşar.
func bas() -> void:
	if not aktifti or basildi: return
	basildi = true
	var l: Array = s.herkes().filter(func(x): return s.duzen._musait(x[0]) and not x[1].tip in ["medic", "fire", "rescue", "eod", "liaison"] and not s.geride(x[1]) and x[0].p.distance_to(yer) > GENIS)
	var k: Array = s.noktalar[no].cem
	# Yol çemberin üstünden ölçülür: karşı taraftaki yakın görünür ama geç gelir.
	var puan := func(x): return maxf(absf(yon.angle_to(x[0].p - k[0])) * k[1], x[0].p.distance_to(yer)) + (0.0 if Duzen.cevik(x[1]) else 3.0)
	l.sort_custom(func(a, b): return puan.call(a) < puan.call(b))
	for j in mini(GELEN, l.size()):
		var u: Dictionary = l[j][0]
		var h: Vector2 = yer + yon * .75 + yon.orthogonal() * (j - (GELEN - 1) / 2.0) * .85
		u.yuva = h
		if not u.has("yuva_a"): u.yuva_a = yon.angle()
		u.kos = s._zaman + sn + 1.0
		u.yol = s.duzen._dolan(u, k[0], k[1] + .4)
	if l.is_empty(): s.soyle("Boşta görevli yok. Telsiz’den ekip iste.", 4)
	else: s.soyle("Ekipler gediğe koşuyor.", 3)

func _bitir() -> void:
	aktifti = false
	for a in kisi:
		if a.has("ev_once"): a.ev = a.ev_once
		a.erase("ev_once")
	kisi = []
	if no >= 0 and no < s.noktalar.size(): s.noktalar[no].erase("cem")      # çember yeniden kurulur
	no = -1
	_sarili = 0.0
	_bekle = 26.0

func _dayandi() -> void:
	guven += 1.0
	for a in kisi:
		a.can -= a.top * .3
		a.it = 1.2
	if s.gerginlik >= 0: s.gerginlik = maxf(0, s.gerginlik - 6)
	# Öne çıkan iki kişi gözaltına alınır.
	var l: Array = kisi.filter(func(a): return a.can > 0 and not s.dovus.yerde(a) and a in s.kisiler)
	for a in l.slice(0, 2):
		s.kisiler.erase(a)
		s.cozulen += 1
		s.sahne_gozalti(a)
	sonuc.append(["Çember dayandı", true])
	s.soyle("Çember dayandı. Öne çıkanlar gözaltında.", 4)
	Ses.gurultu("cop", .16, .3, .5)
	_bitir()

func _yarildi() -> void:
	var n := 0
	for a in kisi:
		if a.can <= 0 or not a in s.kisiler: continue
		s.kisiler.erase(a)
		s.cozulen += 1
		n += 1
		s.sahne.append({"p": a.p, "yon": a.yon, "no": a.no, "ey": Modeller.YURU, "yol": [yer + yon * 1.5, yer + (yon * 20).rotated(randf_range(-.3, .3))], "hiz": 4.6, "sn": 5.0, "silah": false, "tut": false, "gor": s._gor(a)})
	kacan += n
	guven -= 1.5
	var y: Array = s.herkes().filter(func(x): return not x[0].yere and x[0].p.distance_to(yer) < GENIS)
	y.sort_custom(func(a, b): return a[0].p.distance_squared_to(yer) < b[0].p.distance_squared_to(yer))
	for x in y.slice(0, 2): s._vur(x[0], x[1], 34.0 / Oyun.pay_zor())
	for a in s.kisiler: a.can = minf(a.top, a.can + a.top * .15)
	if s.gerginlik >= 0: s.gerginlik = minf(95, s.gerginlik + 8)
	sonuc.append(["Çember yarıldı, %d kişi kaçtı" % n, false])
	s.soyle("Çember yarıldı, %d kişi kaçtı. Kalanlar cesaretlendi." % n, 5)
	Ses.ton(300, 120, .3)
	_bitir()

func kapat() -> void: if aktifti: _bitir()

func adim(dt: float) -> void:
	if aktifti:
		sn -= dt
		kisi = kisi.filter(func(a): return a.can > 0 and a in s.kisiler)
		if kisi.size() < 3: return _dayandi()
		_tut = _tut + dt if orada() >= _gerek else 0.0
		if _tut > .8: return _dayandi()
		if sn <= 0: _yarildi()
		return
	if _hak <= 0 or s.bicak.aktif() or not s.satir.yontem in ["calm", "baton", "plastic", "gas"]: return
	for i in s.noktalar.size():
		var n: Dictionary = s.noktalar[i]
		if n.tamam or not n.has("cem") or n.cem[2] < 6: continue
		var l: Array = s.kisiler.filter(func(a): return a.nokta == i and a.git == 0 and not a.silah and a.gecikme <= 0 and a.can > 0 and not a.has("elebasi") and not a.has("kapan") and not a.has("otur") and not s.dovus.yerde(a))
		if l.size() < EN_AZ: continue
		# Ekipler yoldayken başlamaz: oyuncunun gediği kapatacak görevlisi olmalı.
		var ya: int = s.herkes().filter(func(x): return s.duzen._musait(x[0]) and x[0].p.distance_to(n.cem[0]) < n.cem[1] + 4).size()
		if ya < maxi(6, l.size() / 6): continue
		_sarili += dt
		if _sarili > _bekle: _basla(i, l)
		return
