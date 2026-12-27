class_name Bicak
extends RefCounted
## Kavgada ya da isyanda biri bıçak çeker. Tek düğme: Silah çek. Polis tabancayla uyarır; şüpheli bıçağı
## bırakır ya da saldırır. Saldırırsa ateş edilir. Düğmeye basılmazsa saldırgan görevlileri yaralar.

const SURE := 9.0               # silah çekilmezse saldırıya kadar geçen süre
const UYARI := 3.0
const HASAR := 74.0
const KAPSAM := ["fight", "guard", "street", "savun", "op"]
const CEKMEZ := ["medic", "liaison", "fire", "rescue", "eod", "k9"]

var s                           # Saha
var durum := ""                 # "", cekti, uyari, saldiri
var k = null                    # bıçaklı kişi
var sn := 0.0
var guven := 0.0
var sonuc := []                 # [yazı, iyi mi]: olay raporuna
var _plan := []
var _sayi := 0                  # yaptığı saldırı
var _hed = null                 # [görevli, ekip]
var _bek := 0.0
var _emir := false              # oyuncu ateş emri verdi
var _nis := 0.0
var _gel_sn := 0.0

func _init(saha) -> void: s = saha

func aktif() -> bool: return durum != ""

func kur() -> void:
	if not s.tur in KAPSAM: return
	# Kariyerde bu olay türünü ilk kez oynayan önce temel emirleri öğrenir.
	if not Oyun.acik and Oyun.k.get("ogren", {}).get(s.tur, 0) < 1: return
	var ad: String = s.q.get("name", s.q.get("title", ""))
	var ufak: bool = s.tur == "fight" and s.q.get("count", 0) < 40
	if ufak:
		if randf() < (1.0 if "ahvehane" in ad else .55): _plan = [randf_range(7, 13)]
	else:
		if randf() < .65: _plan.append(randf_range(22, 45))
		if s.q.get("count", 0) >= 80 and randf() < .4: _plan.append(randf_range(75, 110))

# --- Görevliler ---------------------------------------------------------------

func _uygun(x: Array) -> bool:
	var u: Dictionary = x[0]
	return not x[1].tip in CEKMEZ and not u.yere and u.tutsak == null and u.gorev == null and u.get("kap") == null and not u.get("ic", false)

func _yakinlar(p: Vector2, menzil: float) -> Array:
	var l: Array = s.herkes().filter(func(x): return _uygun(x) and x[0].p.distance_to(p) < menzil)
	l.sort_custom(func(a, b): return a[0].p.distance_squared_to(p) < b[0].p.distance_squared_to(p))
	return l

func namlular() -> Array: return s.herkes().filter(func(x): return x[0].has("nam"))

func _kilifa() -> void:
	for e in s.ekipler: for u in e.u: u.erase("nam")

# --- Başlangıç ----------------------------------------------------------------

func _sec() -> Dictionary:
	var en := {}
	var m := 7.5
	for a in s.kisiler:
		if a.silah or a.git != 0 or a.gecikme > 0 or a.gel and s.tur != "savun" or a.can <= 0 or a.has("elebasi") or a.has("otur") or a.has("kapan") or a.has("bekle") or s.dovus.mesgul(a) or s.dovus.yerde(a): continue
		if s.sokak != null and s.sokak.siper(a) < 1.0: continue
		var l := _yakinlar(a.p, m)
		if l.is_empty(): continue
		m = l[0][0].p.distance_to(a.p)
		en = a
	return en

func _basla(a: Dictionary) -> void:
	s.kisiler.erase(a)
	if a.get("es") != null: a.es.es = null
	a.es = null
	a.yol = []
	a.hareket = false
	a.bicak = true
	s._gor(a)
	k = a
	durum = "cekti"
	sn = SURE * Oyun.pay_zor()
	_sayi = 0
	_emir = false
	_hed = null
	_bek = 0.0
	s.seslen(a.p, "Yaklaşma!", 1.8)
	s.soyle("Bıçak çekildi! Silah çek’e bas, polis uyarsın.", 6)
	Ses.telsiz()
	for x in s.kisiler:
		if x.p.distance_to(a.p) > 4.5: continue
		x.it = maxf(x.it, .7)
		# Çevresi açılır: kalabalık bıçaktan uzaklaşır.
		if s.tur in ["fight", "guard"] and not x.has("otur"):
			var f: Vector2 = x.p - a.p
			x.ev = s.engel.bosalt(a.p + (f.normalized() if f.length() > .1 else Vector2.RIGHT) * 3.4)
	if s.gerginlik >= 0: s.gerginlik = minf(95, s.gerginlik + 5)

func _tetik() -> void:
	if _plan.is_empty() or s.saat < _plan[0] or s._bit > 0 or s.yarma.aktif(): return
	if s.kisiler.size() < 2:
		if s.tur in ["fight", "street"]: _plan.clear()
		return
	var a := _sec()
	if a.is_empty() and s.sokak != null and s.saat > _plan[0] + 14:
		# Barikat arkasından çıkamaz; ara sokaktan gelir.
		var y := 1.0 if randf() < .5 else -1.0
		a = s._kisi(Vector2(y * 4.8, s.sokak.hat + 10), 20.0, 0)
	if a.is_empty():
		if s.saat > _plan[0] + 60 and s.tur in ["fight", "street"]: _plan.pop_front()
		return
	_plan.pop_front()
	_basla(a)

# --- Emirler ------------------------------------------------------------------

## Tek düğme: önce silah çektirir, sonra ateş emri olur.
func bas() -> void:
	if not aktif(): return
	if namlular().is_empty(): return _cek()
	_emir = true

func _cek() -> void:
	var l := _yakinlar(k.p, 45.0).slice(0, 4)
	if l.is_empty(): return s.soyle("Yakında silahlı görevli yok.")
	for x in l:
		x[0].nam = true
		x[0].yol = []
	s.seslen(l[0][0].p, "BIÇAĞI BIRAK!", 2.4)
	Ses.uyari(l[0][1].tip in ["joh", "joak", "jasayis", "gendarme"])
	if durum == "cekti":
		durum = "uyari"
		sn = UYARI
		s.soyle("Polis silah çekti, uyarıyor. Bırakmazsa Ateş et.", 4)
	else: s.soyle("Polis silah çekti.", 3)

func _teslim() -> void:
	guven += 2.0
	s.seslen(k.p, "Tamam, bıraktım!", 1.8, Color("1d7a4c"))
	s.soyle("Bıçağı bıraktı, gözaltına alınıyor.", 4)
	if s.gerginlik >= 0: s.gerginlik = maxf(0, s.gerginlik - 8)
	sonuc.append(["Bıçaklı kişi teslim alındı", true])
	k.erase("bicak")
	var a: Dictionary = k
	_bitir()
	s.sahne_gozalti(a)

func _vuruldu(erken: bool) -> void:
	guven += -5.0 if erken else 1.0
	s.soyle("Uyarı bitmeden ateş edildi. Güven düşecek." if erken else "Saldırgan bacağından vuruldu, etkisiz.", 5)
	if s.gerginlik >= 0: s.gerginlik = minf(95, s.gerginlik + (14 if erken else 5))
	sonuc.append(["Uyarı bitmeden ateş edildi" if erken else "Bıçaklı saldırgan durduruldu", not erken])
	k.erase("bicak")
	s.sahne.append({"p": k.p, "yon": k.yon, "no": k.no, "ey": Modeller.YATIS, "yol": [], "hiz": 0.0, "sn": 60.0, "silah": false, "tut": false, "gor": s._gor(k), "_v": k.get("_v")})
	for x in s.kisiler: if x.p.distance_to(k.p) < 7: x.it = maxf(x.it, 1.0)
	_bitir()

func _kacti() -> void:
	guven -= 3.0
	s.soyle("Bıçaklı saldırgan kaçtı. Bir dahakine Silah çek’e bas.", 5)
	sonuc.append(["Bıçaklı saldırgan kaçtı", false])
	k.erase("bicak")
	s.sahne.append({"p": k.p, "yon": k.yon, "no": k.no, "ey": Modeller.YURU, "yol": [k.p + Vector2(signf(k.p.x + .01) * 22, 6)], "hiz": 4.6, "sn": 5.0, "silah": false, "tut": false, "gor": s._gor(k), "_v": k.get("_v")})
	_bitir()

func _bitir() -> void:
	s.cozulen += 1
	durum = ""
	k = null
	_hed = null
	_kilifa()

func kapat() -> void:
	durum = ""
	k = null
	_kilifa()

# --- Akış ---------------------------------------------------------------------

func adim(dt: float) -> void:
	if not aktif(): return _tetik()
	var l := namlular()
	for x in l:
		if not _uygun(x):
			x[0].erase("nam")
			continue
		var u: Dictionary = x[0]
		var d: float = u.p.distance_to(k.p)
		u.at = 0.0
		u.atis = ""
		if d > 9.0:
			if u.yol.is_empty() or u.yol[-1].distance_to(k.p) > 9.0: u.yol = s.yol(u.p, k.p + (u.p - k.p).normalized() * 6.0)
		elif d < 2.6 and durum == "uyari":
			var g: Vector2 = s.engel.bosalt(k.p + (u.p - k.p).normalized() * 3.6)
			if u.yol.is_empty(): u.yol = [g]
		else:
			if d > 3.3 or u.yol.is_empty() or durum != "uyari": u.yol = []
			u.yon = s._yone(k.p - u.p)
	l = l.filter(func(x): return x[0].has("nam") and x[0].p.distance_to(k.p) < 14)
	sn -= dt
	match durum:
		"cekti":
			_don(_yakinlar(k.p, 20))
			if sn <= 0: _saldir()
		"uyari":
			_don(l)
			if _emir and not l.is_empty():
				if _ates(l, dt): _vuruldu(true)
			elif sn <= 0:
				if l.is_empty(): sn = .5
				elif randf() < .6 / Oyun.pay_zor(): _teslim()
				else: _saldir()
		"saldiri": _saldiri(l, dt)

func _don(l: Array) -> void:
	k.hareket = false
	if not l.is_empty(): k.yon = s._yone(l[0][0].p - k.p)

func _saldir() -> void:
	durum = "saldiri"
	sn = 14.0
	_emir = false
	_gel_sn = 0.0
	s.soyle("Saldırıyor! Ateş et." if not namlular().is_empty() else "Bıçakla saldırıyor! Silah çek.", 4)
	Ses.ton(420, 210, .3)

func _saldiri(l: Array, dt: float) -> void:
	_bek -= dt
	_gel_sn += dt
	# Silahı çekili görevli, saldırgan dibine gelince emri beklemez.
	if not l.is_empty() and (_emir or _gel_sn > 1.6 or _hed != null and _hed[0].p.distance_to(k.p) < 3.0):
		if _ates(l, dt): return _vuruldu(false)
	if _hed == null or _hed[0].yere or not _hed[0].p.distance_to(k.p) < 16:
		var y := _yakinlar(k.p, 16)
		if y.is_empty() or _sayi >= 3 or sn <= 0: return _kacti()
		_hed = y[0]
	var u: Dictionary = _hed[0]
	k.yon = s._yone(u.p - k.p)
	if _bek > 0:
		k.hareket = false
		return
	var d: float = k.p.distance_to(u.p)
	if d > 1.15:
		k.yol = [u.p]
		s._yuru(k, 3.3, dt)
		if sn <= 0: _kacti()
		return
	k.hareket = false
	k.vur_an = s._zaman
	_sayi += 1
	_bek = 2.4
	s._vur(u, _hed[1], HASAR / Oyun.pay_zor())
	s.efekt.darbe(k.p, (u.p - k.p).normalized())
	_hed = null
	if _sayi >= 3: _kacti()

## İsabet ederse doğru döner.
func _ates(l: Array, dt: float) -> bool:
	_nis -= dt
	if _nis > 0: return false
	_nis = .55
	var isb := false
	for x in l.slice(0, 2):
		var v: bool = randf() < .62
		x[0].ates_an = s._zaman
		s._ates(x[0].p, k.p if v else k.p + Vector2(randf_range(-.9, .9), randf_range(-.6, .6)), false)
		isb = isb or v
	return isb

func ciz() -> void:
	if k == null: return
	var t: float = s._zaman - k.get("vur_an", -9.0)
	s._halk(k, k.p, k.yon, 0, [Modeller.HAMLE, 4 + clampf(t / .9, 0, .99), "sopa"] if t < .9 else [Modeller.YURU if k.hareket else Modeller.GARD, s._zaman * 5, "sopa"], s._gor(k))

func etiket() -> String:
	return "Bıçaklı · %d sn" % ceili(maxf(0, sn)) if durum == "cekti" else "Bıçaklı · uyarılıyor" if durum == "uyari" else "Bıçaklı · saldırıyor"

## [yazı, tehlike mi] düğme için
func dugme() -> Array:
	if namlular().is_empty(): return ["Silah çek", true]
	return ["Ateş et", durum == "saldiri"]

func yonlendir() -> Array:
	if namlular().is_empty(): return ["Birinde bıçak var. Silah çek’e bas, polis tabancayla uyarsın.", "tabanca"]
	if durum == "uyari": return ["Polis uyarıyor. Bekle, bırakabilir. Erken ateş güven düşürür.", ""]
	return ["Saldırıyor. Ateş et’e bas.", "tabanca"]
