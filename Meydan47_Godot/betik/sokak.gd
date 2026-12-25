class_name Sokak
extends RefCounted
## Sokak görevi: barikatlarla kapatılmış yolu açarak ilerleyen polis hattı.
## Saha simülasyonunu kullanır; hat, barikat, ara sokak ve TOMA kurallarını ekler.
## Hat -z yönünde ilerler. "hat" TOMA'nın merkezidir.

const EN := 5.6                 # görevlinin yürüyebildiği yarı genişlik
const KOC := [40, 2, 12, 15, 16, 33, 34, 37, 38, 41]   # TOMA yoksa barikatı iten zırhlılar
const DOLULUK := 2.0            # su harcama hızı, saniyede yüzde
const TOMA_ONU := 4.7           # TOMA merkezinden barikata duruş mesafesi

var s                           # Saha
var o: Dictionary               # ihbardaki "sokak" bilgisi
var barikatlar := []
var aralar := []
var hat := 16.0
var geri := 30.0             # seçilmeyen araçların bekleme çizgisi, barikat açıldıkça ilerler
var ilerle := false
var yuruyor := false
var son := 0.0
var _sut := 4
var _uyari := 0.0

func _init(saha, q: Dictionary) -> void:
	s = saha
	o = q.sokak

func aktif():
	for b in barikatlar: if not b.kirik: return b
	return null

func kirilan() -> int: return barikatlar.filter(func(b): return b.kirik).size()
func sinir() -> float:
	var b = aktif()
	return b.p.y + 1.5 if b != null else son
func tomalar() -> Array: return s.araclar.filter(func(a): return a.tip == 1)
## Hatta giden araçlar: TOMA kendiliğinden girer, diğerleri kullanıcı seçerse. TOMA yoksa bir zırhlı öne geçer.
func hatta(a: Dictionary) -> bool:
	if a.hava: return false
	if a.has("hat"): return a.hat
	return a.tip == 1 or is_same(a, _yedek())

func _yedek():
	if not tomalar().is_empty(): return null
	for k in KOC: for a in s.araclar: if a.tip == k: return a
	return null

## En öndeki en çok iki araç: önce TOMA, sonra seçilen zırhlılar.
func on_sira() -> Array:
	var l := tomalar().filter(hatta)
	for k in KOC: for a in s.araclar: if a.tip == k and hatta(a): l.append(a)
	return l.slice(0, 2)

func _oncu():
	var l := on_sira()
	return null if l.is_empty() else l[0]

func hat_degis(a: Dictionary) -> void:
	var h := hatta(a)
	if a.get("koc", -1.0) >= 0: return
	a.hat = not h
	a.yol = []
	s.soyle("%s %s" % [Oyun.veri.arac[a.tip], "hatta geçiyor." if a.hat else "geride bekleyecek."])
	Ses.telsiz()

func kur() -> void:
	s.limit = 80.0 + 60.0 * o.barikat.size()
	s.noktalar.clear()
	for i in o.barikat.size():
		var p := Vector2(0, o.barikat[i])
		var kok := Node3D.new()
		kok.position = Vector3(p.x, 0, p.y)
		s.add_child(kok)
		var tur: String = o.get("tip", [])[i] if i < o.get("tip", []).size() else ("kutuk" if o.tema == "koy" else ["konteyner", "lastik", "hurda"][i % 3])
		barikatlar.append({"p": p, "can": 100.0, "bol": [100.0, 100.0, 100.0], "sars": [0.0, 0.0, 0.0], "ates": 1.0 if i in o.get("yanan", []) else 0.0, "kok": kok, "parca": Barikat.kur(kok, tur, i), "tur": tur, "kirik": false, "no": i, "tutustu": false, "bos": 9.0, "ipucu": false})
		s.noktalar.append({"ad": "%d. barikat" % (i + 1), "p": p, "n": o.kisi[i], "tamam": false, "bekliyor": true, "tur": 1, "turlar": 1, "sonra": 0.0})
		for j in o.kisi[i]:
			var a: Dictionary = s._kisi(_yer(i, j), 25.0, i)
			a.ev = a.p
	for x in o.get("ara", []):
		aralar.append({"ad": x[0], "z": float(x[1]), "yan": float(x[2]), "n": x[3], "durum": 0, "sn": 0.0, "no": s.noktalar.size()})
		s.noktalar.append({"ad": x[0], "p": Vector2(x[2] * 7.0, x[1]), "n": x[3], "tamam": false, "bekliyor": true, "tur": 1, "turlar": 1, "sonra": 0.0})
	for i in o.get("sivil", []).size():
		var c: Dictionary = s._isaret(Vector2((1 if i % 2 else -1) * 8.3, o.sivil[i]))
		c.no = 40 + i * 7
		s.isaretler.append(c)
	son = o.barikat[-1] - 13.0
	s.toplam = s.kisiler.size()
	s.gerginlik = 58.0
	s._merkez = Vector2(0, o.barikat[0])
	if not aralar.is_empty(): s.bariyer_hak = 1

func _yer(i: int, j: int) -> Vector2:
	return Vector2(((j * 5) % 9 - 4) * 1.12 + randf_range(-.3, .3), o.barikat[i] - 2.4 - (j / 9) * 1.25 - randf_range(0, .7))

func hedef_sure() -> float: return roundf(34 + 34 * barikatlar.size() + s.q.count * .35)


# --- Hareket -----------------------------------------------------------------

func cek(p: Vector2) -> Vector2:
	var y := clampf(p.y, sinir(), 130)
	for a in aralar: if absf(p.y - a.z) < 3.2 and signf(p.x) == a.yan: return Vector2(clampf(p.x, -15, 15), y)
	return Vector2(clampf(p.x, -EN, EN), y)

func yol(a: Vector2, b: Vector2) -> Array:
	var y := []
	if absf(a.x) > EN + .3: y.append(Vector2(signf(a.x) * 4.6, a.y))
	# Araya giren aracın arkasından dolaşılır.
	for x in s.araclar:
		if x.hava: continue
		var z: PackedVector2Array = s._iz(x.p, 0.0, s._olcu(x.tip), .3)
		var kes := false
		for i in 4: if Geometry2D.segment_intersects_segment(a, b, z[i], z[(i + 1) % 4]) != null: kes = true
		if not kes: continue
		var yb: float = z[2].y + .4
		if absf(a.x - b.x) > 1.5: y.append_array([Vector2(a.x, yb), Vector2(b.x, yb)])
		else: y.append(Vector2(signf(b.x + .01) * (absf(z[1].x - x.p.x) + .5) + x.p.x, a.y))
		break
	if absf(b.x) > EN + .3: y.append(Vector2(signf(b.x) * 4.6, b.y))
	return y + [b]

## Araç yeri: ön sıra barikata girer, seçilen diğerleri hemen arkada, seçilmeyenler geride bekler.
func ofset(a: Dictionary) -> Vector2:
	var l := on_sira()
	for j in l.size(): if is_same(l[j], a): return Vector2(0 if l.size() == 1 else (-1.6 if j == 0 else 1.6), 0)
	var on := hatta(a)
	var k := 0
	for x in s.araclar:
		if is_same(x, a): break
		if x.hava or hatta(x) != on or l.any(func(y): return is_same(x, y)): continue
		k += 1
	var x := -2.9 if k % 2 == 0 else 2.9
	if on: return Vector2(x, 12.0 + (k / 2) * 10.0)
	return Vector2(x, maxf(geri - hat, 14.0 + 10.0 * ceili(s.araclar.filter(func(y): return hatta(y) and not l.any(func(z): return is_same(y, z))).size() / 2.0)) + (k / 2) * 10.0)

func _araclar(dt: float) -> void:
	for a in s.araclar:
		if a.hava: continue
		var f := ofset(a)
		if a.get("koc", -1.0) >= 0: continue
		var h := Vector2(f.x, hat + f.y)
		a.hp = h
		a.ha = 0.0
		if not a.indi:
			if not a.yol.is_empty(): a.yol[-1] = h
		elif a.yol.is_empty() and h.y - a.p.y > 1.2: a.yol = [Vector2(h.x, a.p.y + 2.5), h]      # geri vites
		elif not a.yol.is_empty() and a.yol[-1].y > a.p.y + .4: a.yol[-1] = h
		elif a.yol.is_empty() and absf(a.p.x - h.x) < .5 and a.p.y - h.y < 2.5:
			# Hatla birlikte kesintisiz yürür.
			a.hz = clampf((a.p.y - h.y) * 2.5, 0.0, 2.3)
			a.p = Vector2(lerpf(a.p.x, h.x, minf(1, a.hz * dt)), a.p.y - a.hz * dt)
			a.hareket = a.hz > .05
		elif a.p.y - h.y > .35 or absf(a.p.x - h.x) > .5: a.yol = [Vector2(h.x, minf(h.y, a.p.y - .3))]
	if s.ambulans != null:
		s.ambulans.bek = 5.0
		# Ambulans en geride kalan yaralıda bekler, iyileşince hatta yetişir.
		var az := hat + 6
		for e in s.ekipler: for u in e.u: if u.yere: az = maxf(az, u.p.y + 1.5)
		if absf(s.ambulans.p.y - az) > 3.5 and s.ambulans.yol.is_empty(): s.ambulans.yol = [Vector2(5.4, az)]

func _dizil() -> void:
	var t := on_sira().size()
	var oncu: bool = _oncu() != null
	_sut = 3 if t == 2 else 4
	var x: float = 4.75 if t == 2 else (3.9 if oncu else 2.3)
	var l: Array = s.ekipler.filter(func(e): return e.get("hatta", true) and not s.saglam(e).is_empty())
	l.sort_custom(func(a, b): return _oncelik(a) < _oncelik(b))
	# Arkadaki sökme ekibi kendi yanındaki ön ekiple yer değiştirir; öndeki yerinde kalır.
	for i in range(2, l.size()):
		if not l[i].get("sok", false): continue
		var j := i % 2 if not l[i % 2].get("sok", false) else 1 - i % 2
		if l[j].get("sok", false): break
		var g: Dictionary = l[j]
		l[j] = l[i]
		l[i] = g
	for i in l.size():
		var e: Dictionary = l[i]
		var h := Vector2(-x if i % 2 == 0 else x, hat - 2.4 + (i / 2) * 4.0)
		if l.size() == 1 and not oncu: h.x = 0
		e.yeni = false
		s._diz(e, h, true)

func _oncelik(e: Dictionary) -> int: return e.no + (0 if e.tip in Saha.KALKANLI else (200 if e.tip in ["medic", "liaison", "fire"] else 100))

## Bariyer yalnız ara sokağa kurulur: yakınına dokununca iki bariyer girişi boydan boya kapatır.
func bariyer_kur(p: Vector2) -> bool:
	for a in aralar:
		var n: Dictionary = s.noktalar[a.no]
		if a.durum == 2 or n.p.distance_to(p) > 7: continue
		if n.p.y < sinir() + 1:
			s.soyle("Önce aradaki barikatı aç.")
			return false
		if s.duvarlar.any(func(x): return x.can > 0 and x.p.distance_to(n.p) < 4.5): continue
		for dz in [-1.75, 1.75]: s.bariyer_koy(Vector2(a.yan * 7.8, a.z + dz), PI / 2)
		s.bariyer_hak -= 1
		s.soyle("%s kapatıldı. Artık ekip bırakman gerekmez." % n.ad)
		return true
	s.soyle("Bariyeri ara sokağın girişine koy.")
	return false

func bariyer_olur() -> bool: return s.bariyer_hak > 0 and aralar.any(func(x): return x.durum < 2)

## Etikete dokununca: barikat hatta çağırır, ara sokak seçili ekibi oraya yollar.
func bolge(e: Dictionary, i: int) -> void:
	if i < 0 or i >= s.noktalar.size(): return
	e.izin = s.satir.yontem != "wait"
	e.mod = ""
	if i < barikatlar.size() or s.noktalar[i].tamam:
		hatta_don(e)
	else:
		if s.noktalar[i].p.y < sinir() + 1: return s.soyle("Önce aradaki barikatı aç.")
		e.hatta = false
		e.nokta = i
		e.ara = i
		s._diz(e, Vector2(aralar[i - barikatlar.size()].yan * 6.4, s.noktalar[i].p.y - .6))
		s.soyle("%s ekibi %s girişini tutuyor." % [s.harf(e), s.noktalar[i].ad])
	if s.asama == "yol": s.baslat()

func hatta_don(e: Dictionary) -> void:
	e.hatta = true
	e.yeni = true
	e.nokta = -1
	e.ara = -1

func ilerle_dur() -> void:
	ilerle = not ilerle
	if ilerle and s.satir.yontem == "wait": s.satir.yontem = "calm"
	for e in s.ekipler: if ilerle: e.izin = true
	s.soyle("Hat ilerliyor." if ilerle else "Hat durdu.")


# --- Kurallar ----------------------------------------------------------------

## Barikat arkasındaki kişiye etki azalır.
## Açılan her bölüm siperi zayıflatır.
func siper(a: Dictionary) -> float:
	if a.nokta >= barikatlar.size() or barikatlar[a.nokta].kirik: return 1.0
	return .3 + .15 * acik_bolum(barikatlar[a.nokta])

func acik_bolum(b: Dictionary) -> int: return b.bol.filter(func(x): return x <= 0).size()

## Hat barikata dayandı mı.
func dayandi() -> bool:
	var b = aktif()
	return b != null and hat <= b.p.y + (TOMA_ONU if _oncu() != null else 4.2) + .35

func koc_araci():
	var a = _oncu()
	return a if a != null and a.indi and a.get("ariza", 0.0) <= 0 else null

## Öncü araç geri çekilip barikata hızla vurur. Çok yıkar ama araca da hasar verir.
func kocla() -> void:
	var a = koc_araci()
	if a == null: return s.soyle("Koçlayacak araç yok.")
	if not dayandi(): return s.soyle("Önce barikata yanaş.")
	if a.get("koc_bek", 0.0) > 0 or a.get("koc", -1.0) >= 0: return
	a.koc = 0.0
	a.koc_vur = false
	a.yol = []
	s.soyle("%s geri çekiliyor. Koçlama!" % ("TOMA" if a.tip == 1 else Oyun.veri.arac[a.tip]))
	Ses.telsiz()

func _koc(dt: float) -> void:
	for a in s.araclar:
		if a.get("koc_bek", 0.0) > 0: a.koc_bek -= dt
		if a.get("koc", -1.0) < 0: continue
		a.koc += dt
		var t: float = a.koc
		var y := 0.0
		if t < 1.5: y = 3.3 * smoothstep(0, 1.5, t)
		elif t < 1.95: y = lerpf(3.3, -1.1, pow((t - 1.5) / .45, 1.7))
		else: y = lerpf(-1.1, 0, smoothstep(1.95, 3.0, t))
		a.p = Vector2(ofset(a).x, hat + y)
		a.hp = a.p
		var b = aktif()
		if t >= 1.95 and not a.koc_vur:
			a.koc_vur = true
			if b != null:
				var g: float = (1.0 if a.tip == 1 else .8) * Barikat.TUR[b.tur].koc * (1 - .5 * b.ates)
				for i in 3:
					b.bol[i] = maxf(0, b.bol[i] - (44.0 if i == Barikat.bolum(a.p.x) else 17.0) * g)
					b.sars[i] = 3.0
				b.bos = 0.0
				for i in 5: s.efekt.toz(s.efekt.v3(b.p + Vector2(-3 + i * 1.5, 0), .7), Vector3(0, 1.6, -1.6), 6, Color(.62, .58, .52, .42), 2.1)
				_topla(b)
			a.saglam = a.get("saglam", 100.0) - 9.0
			Ses.gurultu("silah", .5, .2, .7)
			Ses.gurultu("cop", .16, .2, .6)
		if t >= 3.0:
			a.koc = -1.0
			a.koc_bek = 14.0

func sok_degis(e: Dictionary) -> void:
	e.sok = not e.get("sok", false)
	e.izin = true
	if e.sok and not e.get("hatta", true): hatta_don(e)
	s.soyle("%s ekibi %s" % [s.harf(e), "barikatı elle söküyor. Kalkanlar inik, taşa dikkat." if e.sok else "sökmeyi bıraktı."])

## Görevli şu an barikattan parça çekiyor mu.
func sokuyor(u: Dictionary, e: Dictionary) -> bool:
	var b = aktif()
	return e.get("sok", false) and b != null and u.yol.is_empty() and u.p.y - b.p.y < 4.0 and u.p.y > b.p.y

func _topla(b: Dictionary) -> void:
	b.can = (b.bol[0] + b.bol[1] + b.bol[2]) / 3.0
	if b.can <= 0 and not b.kirik: _kir(b)

func adim(dt: float, polis: Array) -> void:
	_uyari -= dt
	yuruyor = false
	var b = aktif()
	var oncu = _oncu()
	var hazir: bool = not s.ekipler.is_empty() and (oncu == null or oncu.indi)
	for a in s.araclar:
		if a.hava: continue
		a.depo = a.get("depo", 100.0)
		a.saglam = minf(100, a.get("saglam", 100.0) + dt * .8)
		if a.get("ariza", 0.0) > 0:
			a.ariza -= dt
			if a.ariza <= 0:
				a.saglam = 60.0
				s.soyle("%s yeniden çalışıyor." % Oyun.veri.arac[a.tip])
		if a.tip != 1: continue
		if a.su and a.su_sn > 0: a.depo = maxf(0, a.depo - dt * DOLULUK)
		else: a.depo = minf(100, a.depo + dt * (4.0 if s.araclar.any(func(x): return x.tip == 25 and x.indi) else .9))
	# Hat, önündeki barikata ya da kalabalığa kadar yürür.
	if ilerle and hazir and s.satir.yontem != "wait" and s.asama == "sahada":
		var dur: float = b.p.y + (TOMA_ONU if oncu != null else 4.2) if b != null else son + 5.0
		var on := hat - 3.0
		var yakin: bool = s.kisiler.any(func(a): return siper(a) == 1.0 and absf(a.p.x) < 6 and a.p.y < on + 2 and on - a.p.y < 4.2)
		var geride := false
		for e in s.ekipler:
			if not e.get("hatta", true): continue
			for u in s.saglam(e):
				if u.tutsak != null or u.get("kap") != null: continue
				if not u.yol.is_empty() and u.p.distance_to(u.yol[-1]) > 7: geride = true
				break
		var v := 0.0 if geride or oncu != null and oncu.get("ariza", 0.0) > 0 else (.45 if yakin else 1.7)
		if hat > dur + .02 and v > 0:
			hat = maxf(dur, hat - v * dt)
			yuruyor = true
		if b != null and hat <= dur + .3: _it(b, dt, polis)
	if b != null: _onar(b, dt)
	s.sef = Vector2(0, hat + 6.5)
	_araclar(dt)
	_koc(dt)
	_dizil()
	for e in s.ekipler: if not e.get("hatta", true) and e.get("ara", -1) >= 0 and s.noktalar[e.ara].tamam: hatta_don(e)
	_ara_sokak(dt, polis)
	# Yandan çıkan grup hattın peşini bırakmaz.
	for k in s.kisiler:
		if k.nokta < barikatlar.size() or k.gel: continue
		var yan: float = aralar[k.nokta - barikatlar.size()].yan
		var h := Vector2(yan * (2.4 + k.no % 4), hat - 2.4 + (k.no % 5) * .9)
		if absf(k.ev.y - h.y) > 2.2:
			k.ev = h
			k.gel = true
	for c in s.isaretler:
		if c.tamam: continue
		var n := polis.filter(func(x): return x[0].p.distance_to(c.p) < 6.2).size()
		if n < 1: continue
		c.il += dt * (.22 + .05 * mini(n, 4))
		if c.il >= 1:
			c.tamam = true
			s.sahne.append({"p": c.p, "yon": 0.0, "no": c.no, "ey": Modeller.YURU, "yol": [Vector2(signf(c.p.x) * 7.4, hat + 14), Vector2(signf(c.p.x) * 7.4, hat + 30)], "hiz": 3.4, "sn": 9.0})
			s.soyle("Mahsur kalan bir kişi güvenli bölgeye alındı.")

func _it(b: Dictionary, dt: float, polis: Array) -> void:
	var T: Dictionary = Barikat.TUR[b.tur]
	var yuk := [0.0, 0.0, 0.0]
	var arac := 0.0
	if not b.ipucu:
		b.ipucu = true
		s.soyle("%d. barikat · %s. %s" % [b.no + 1, T.ad, T.ipucu], 5)
	for a in s.araclar:
		if a.hava or not a.indi or a.get("ariza", 0.0) > 0 or a.get("koc", -1.0) >= 0: continue
		var g := 0.0
		if a.tip == 1 and a.p.y - b.p.y < 6.2: g = 8.0 if arac == 0 else 5.0
		elif a.tip in KOC and a.p.y - b.p.y < 6.2: g = 5.0
		arac += g
		yuk[Barikat.bolum(a.p.x)] += g * T.it
	for x in polis:
		if x[0].p.y - b.p.y >= 4.0 or not x[1].izin or not x[0].yol.is_empty(): continue
		yuk[Barikat.bolum(x[0].p.x)] += .95 * T.el if x[1].get("sok", false) else .32 * minf(1.15, T.el)
	var top: float = yuk[0] + yuk[1] + yuk[2]
	if top <= 0: return
	b.bos = 0.0
	if b.ates > 0 and _uyari <= 0:
		_uyari = 9.0
		s.soyle("Barikat yanıyor. TOMA ile su sık, yoksa çok yavaş açılır.")
	# Bölümü biten yandaki sağlam bölüme yüklenir.
	for i in 3:
		var kal: float = yuk[i] * 3.0 * dt * (1 - .75 * b.ates)
		for n in 3:
			if kal <= 0: break
			var h := i
			if b.bol[i] <= 0:
				h = 1 if i != 1 and b.bol[1] > 0 else (0 if b.bol[0] >= b.bol[2] else 2)
			if b.bol[h] <= 0: break
			var v := minf(kal, b.bol[h])
			b.bol[h] -= v
			kal -= v
			b.sars[h] = minf(2, b.sars[h] + dt * 9)
			if b.bol[h] <= 0:
				b.bol[h] = 0.0
				Ses.gurultu("silah", .5, .22, .3)
				if b.bol.any(func(q): return q > 0): s.soyle("%s açıldı." % ["Sol taraf", "Barikatın ortası", "Sağ taraf"][h], 3)
	if randf() < dt * 5:
		s.efekt.toz(s.efekt.v3(b.p + Vector2(randf_range(-4, 4), .8), .5), Vector3(0, .6, -.4), 3)
		if randf() < .35: Ses.gurultu("cop", .16, .2, .3)
	# Sönmüş ya da hiç yanmamış barikatı bir kez tutuşturmayı denerler.
	if not b.tutustu and T.yan and b.can < 62 and b.ates <= 0:
		b.tutustu = true
		var kim: Array = s.kisiler.filter(func(a): return a.nokta == b.no and a.git == 0 and a.it <= 0)
		if kim.size() >= 7 and not tomalar().is_empty() and randf() < .5:
			b.fitil = 1.2
			kim[0].at = s._zaman
			kim[0].yon = PI
			s._efekt.append({"tur": "at", "ne": "ates", "p": kim[0].p, "h": b.p, "t": 0.0, "sn": 1.2})
	_topla(b)

## Hat geri durursa göstericiler barikatı toparlar. Tamamen açılan bölüm geri gelmez.
func _onar(b: Dictionary, dt: float) -> void:
	b.bos += dt
	if b.has("fitil"):
		b.fitil -= dt
		if b.fitil <= 0:
			b.erase("fitil")
			if not b.kirik:
				b.ates = .75
				s.soyle("Barikatı yeniden tutuşturdular. Su sık!", 4)
	if b.bos < 3.0 or b.can >= 100: return
	var n: int = s.kisiler.filter(func(a): return a.nokta == b.no and not a.gel and a.it <= 0).size()
	if n < 4: return
	if b.can < 97 and _uyari <= 0:
		_uyari = 12.0
		s.soyle("Barikatı onarıyorlar. Hattı durdurma.", 4)
	for i in 3: if b.bol[i] > 0: b.bol[i] = minf(100, b.bol[i] + dt * minf(4.5, .35 * n))
	b.can = (b.bol[0] + b.bol[1] + b.bol[2]) / 3.0

func _kir(b: Dictionary) -> void:
	b.kirik = true
	b.can = 0.0
	b.ates = 0.0
	b.bol = [0.0, 0.0, 0.0]
	for e in s.ekipler: e.sok = false
	geri = minf(geri, b.p.y + 16)
	for i in 6: s.efekt.toz(s.efekt.v3(b.p + Vector2(-5 + i * 2, 0), .6), Vector3(0, 1.4, -.8), 7, Color(.6, .57, .52, .4), 2.0)
	Ses.gurultu("silah", .5, .25, .5)
	s.noktalar[b.no].bekliyor = false
	s.gerginlik = maxf(0, s.gerginlik - 8)
	var sonraki: bool = b.no + 1 < barikatlar.size()
	var j: int = s.kisiler.filter(func(a): return a.nokta == b.no + 1).size()
	var kacan := 0
	for a in s.kisiler.duplicate():
		if a.nokta != b.no: continue
		if a.can < a.top * .55:
			kacan += 1
			s.cozulen += 1
			s.kisiler.erase(a)
			if s.sahne.size() < 60: s.sahne.append({"p": a.p, "yon": 0.0, "no": a.no, "ey": Modeller.YURU, "yol": [a.p + Vector2(randf_range(-1, 1), -26)], "hiz": 4.6, "sn": 6.0, "gor": s._gor(a)})
		elif sonraki:
			a.nokta = b.no + 1
			a.ev = _yer(b.no + 1, j)
			a.gel = true
			j += 1
		else: a.ev += Vector2(0, randf_range(-3.5, -1))
	if sonraki: s._merkez = barikatlar[b.no + 1].p
	s.soyle(("%d. barikat açıldı. Kalabalık geri çekiliyor." % (b.no + 1)) if sonraki else "Son barikat açıldı. Kalanları dağıt.", 4)
	Ses.telsiz()

## Hat yaklaşınca yan sokakta hareketlenme olur. Girişi tutulmazsa grup yandan saldırır.
func _ara_sokak(dt: float, polis: Array) -> void:
	for a in aralar:
		var n: Dictionary = s.noktalar[a.no]
		if a.durum == 0 and hat < a.z + 15 and sinir() < a.z + 1:
			a.durum = 1
			a.sn = 19.0 if s.araclar.any(func(x): return x.hava) else 11.0
			if s.duvarlar.any(func(d): return d.can > 0 and d.p.distance_to(n.p) < 4.5): s.soyle("%s içinde hareketlilik var. Bariyer girişi tutuyor." % a.ad, 5)
			else: s.soyle("%s içinde hareketlilik var. Bariyer kur ya da ekip gönder." % a.ad, 5)
			Ses.telsiz()
		elif a.durum == 1:
			a.sn -= dt
			a.tut = polis.filter(func(x): return x[0].p.distance_to(n.p) < 4.5).size() + 2 * s.duvarlar.filter(func(d): return d.can > 0 and d.p.distance_to(n.p) < 4.5).size()
			if a.sn > 0: continue
			a.durum = 2
			n.bekliyor = false
			if a.tut >= 3:
				s.soyle("%s tutuldu. Grup geri döndü." % a.ad)
				continue
			s.kavga_say += 1
			for j in a.n:
				var k: Dictionary = s._kisi(Vector2(a.yan * (17 + j % 3 * 1.4), a.z + (j / 3 - 1) * 1.3), 22.0, a.no)
				k.ev = Vector2(a.yan * (4.6 + (j % 3) * 1.1), a.z + (j / 3 - 1) * 1.5)
				k.gel = true
			s.toplam += a.n
			s.gerginlik = minf(95, s.gerginlik + 12)
			s.soyle("%s · Yandan baskın! Bir ekip ayır." % a.ad, 5)

## TOMA suyu. true dönerse kalabalığa sıkılmaz.
func su(a: Dictionary, dt: float) -> bool:
	if a.get("ariza", 0.0) > 0: return true
	if a.get("depo", 100.0) <= 1:
		a.su = false
		s.soyle("TOMA'nın suyu bitti. Depo doluyor.")
		return true
	var b = aktif()
	if b == null or b.ates <= 0 or a.p.distance_to(b.p) > 14: return false
	b.ates = maxf(0, b.ates - dt * .3)
	a.su_kim = null
	a.su_hedef = Vector3(sin(s._zaman * 1.7) * 3.6, .7, b.p.y)
	a.su_sn = .4
	if b.ates <= 0: s.soyle("Barikat söndü. İterek aç.")
	return true

## Atılan cismin hedefi bazen ön sıradaki araç olur.
func toma_hedefi():
	if randf() > .4: return null
	for a in on_sira(): if a.indi and a.get("ariza", 0.0) <= 0: return a
	return null

func isabet(p: Vector2, ne: String) -> void:
	for a in s.araclar:
		if a.hava or not a.indi or a.p.distance_to(p) > 3.0: continue
		a.saglam = a.get("saglam", 100.0) - (17.0 if ne == "ates" else 2.5) * (1.0 if a.tip == 1 else .7)
		if a.saglam <= 0 and a.get("ariza", 0.0) <= 0:
			a.ariza = 12.0
			a.su = false
			s.soyle("%s hasar aldı, ekip onarıyor. Kalkanları öne al." % Oyun.veri.arac[a.tip], 4)


# --- Görüntü -----------------------------------------------------------------

func ciz(dt: float) -> void:
	for b in barikatlar:
		Barikat.ciz(b, dt, s._zaman, s.efekt)
		if b.kirik: continue
		if b.ates > 0:
			for x in [-3.6, -.4, 2.9]: if b.bol[Barikat.bolum(x)] > 0: s.efekt.alev(s.efekt.v3(b.p + Vector2(x, 0), .7), .35 + .85 * b.ates, dt * .7, .7, x < 0)
		elif b.no in o.get("yanan", []): s.efekt.buhar(s.efekt.v3(b.p, .8), 4, dt)
	for t in s.araclar:
		if t.get("ariza", 0.0) > 0: s.efekt.buhar(s.efekt.v3(t.p + Vector2(0, -2.6), 1.6), 9, dt, Color(.3, .3, .32, .45))

## Üst çizim için: [yazı, renk] ya da boş.
func etiket(i: int) -> Array:
	if i < barikatlar.size():
		var b: Dictionary = barikatlar[i]
		var k: int = s.kisiler.filter(func(a): return a.nokta == i).size()
		if b.kirik: return ["Kalan %d" % k, Color("bf3543")] if k > 0 else []
		return ["%d. %s %%%d%s" % [i + 1, Barikat.TUR[b.tur].ad, ceili(b.can), " · yanıyor" if b.ates > 0 else ""], Color("c2410c") if b.ates > 0 else Color("8a4a1c")]
	var a: Dictionary = aralar[i - barikatlar.size()]
	if a.durum == 0: return [a.ad, Color("33506b")]
	if a.durum == 1: return ["%s · %d sn%s" % [a.ad, ceili(a.sn), " · tutuluyor" if a.get("tut", 0) >= 3 else ""], Color("0a7d5c") if a.get("tut", 0) >= 3 else Color("b7791a")]
	var k: int = s.kisiler.filter(func(x): return x.nokta == a.no).size()
	return ["%s · BASKIN · %d" % [a.ad, k], Color("bf3543")] if k > 0 else [a.ad + " ✓", Color("048369")]

func zemin(b) -> void:
	var tema: String = o.tema
	var kar := tema == "koy"
	var yol_ := Doga.renk("696b6d" if not kar else "8b969e", Doga.ASFALT)
	var kal := Doga.renk("a0988a" if tema == "carsi" else ("a09a90" if not kar else "c3d0d9"), Doga.KILIT)
	b.kutu(0, -.25, -40, 260, .2, 380, Doga.renk("77775a", Doga.CIM) if not kar else Color("b9c8d2"))
	Sehir.yer(b, 0, -20, 13, 300, -.02, yol_)
	if tema == "carsi":
		Sehir.yer(b, 0, -34, 13, 126, -.01, Doga.renk("8f8574", Doga.PARKE))
		for x in [-4.4, 0, 4.4]: Sehir.yer(b, x, -34, .5, 126, -.006, Doga.renk("6b6358", Doga.TAS))
	else:
		for z in range(-160, 128, 6):
			b.kutu(0, -.02, z, .16, .03, 2.6, Doga.renk("d8d7cd", Doga.BOYA))
			for x in [-6.1, 6.1]: b.kutu(x, -.02, z, .1, .025, 5.6, Doga.renk("cbcac0", Doga.BOYA))
	for yan in [-1, 1]:
		var kes := aralar_z(yan)
		var z0 := 130.0
		for k in kes + [-170.0]:
			var z1: float = k + 3.6 if k > -169 else k
			b.kutu(yan * 9.0, -.05, (z0 + z1) / 2, 4.9, .17, z0 - z1, kal)
			b.kutu(yan * 6.55, -.05, (z0 + z1) / 2, .26, .2, z0 - z1, Color("c9cdd0"))
			z0 = k - 3.6
			if k > -169:
				Sehir.yer(b, yan * 30.5, k, 48, 7.2, -.015, yol_.darkened(.06))
				for i in 5: b.kutu(yan * 7.6, -.01, k - 2.6 + i * 1.3, 2.0, .03, .62, Doga.renk("d8d7cd", Doga.BOYA))
	if tema == "liman":
		b.kutu(17.5, -.2, -30, 13, .25, 330, Color("8e979b"))
		b.kutu(24.4, -.4, -30, .9, .75, 330, Color("d0a03a"))
		b.k = 1
		Sehir.yer(b, 90, -30, 131, 330, -.03, Color("7fa6b4"))
		b.k = 0

func aralar_z(yan: int) -> Array:
	var y := []
	for x in o.get("ara", []): if x[2] == yan: y.append(float(x[1]))
	y.sort()
	y.reverse()
	return y

func binalar(ekle: Callable, gece: bool) -> void:
	var tema: String = o.tema
	var bir := Vector3.ONE
	var uz: float = o.barikat[-1] - 46
	for yan in [-1, 1]:
		var kes := aralar_z(yan)
		var aci: float = PI / 2 if yan < 0 else -PI / 2
		var z := 58.0
		var i := 0
		while z > uz:
			var en := 7.4 if tema == "koy" else (10.0 if tema == "liman" else 8.7)
			var m := z - en / 2
			var bos := false
			for k in kes:
				if m - en / 2 < k + 3.8 and m + en / 2 > k - 3.8:
					z = k - 3.9
					bos = true
			if bos: continue
			if tema == "liman":
				if yan < 0: ekle.call(Sehir.depo(i, true), Vector2(-15.6, m), aci, bir)
				elif i % 4 == 3: ekle.call(Sehir.vinc(), Vector2(19.6, m), -PI / 2, bir)
				else: ekle.call(Modeller.konteyner(i), Vector2(15.4, m), PI / 2, bir)
			elif tema == "koy":
				if i % 3 != 2: ekle.call(Sehir.koyevi(i, gece, true), Vector2(yan * 15.4, m), aci, bir)
				else: for j in 4: ekle.call(Modeller.agac(true), Vector2(yan * (12.5 + j * 1.7), m - 2 + (j % 2) * 3.4), 0, bir * 1.2)
			else:
				var no: int = i * 3 + (4 if yan > 0 else 0) + (2 if tema == "carsi" else 0)
				ekle.call(Sehir.bina(no, gece, false, true), Vector2(yan * 15.3, m), aci, bir)
				s.halk.bina(no, Vector2(yan * 15.3, m), aci, true)
				for q in [-1, 1]:
					var l := Modeller._yazi(Sehir.TABELA[(i * 2 + q + 1 + (7 if yan > 0 else 0)) % Sehir.TABELA.size()], Color("fff6e0"), .0052)
					l.position = Vector3(yan * 11.12, 2.22, m + q * 2.45)
					l.rotation.y = aci
					s.add_child(l)
			# kaldırım
			if tema == "carsi":
				if i % 2 == 0: ekle.call(Sehir.tezgah(i), Vector2(yan * 9.2, m), aci, bir)
				else: ekle.call(Sehir.saksi(), Vector2(yan * 7.4, m), PI / 2, bir)
			elif tema == "cadde":
				if i % 6 == 0: ekle.call(Sehir.durak(), Vector2(yan * 8.4, m), aci, bir)
				elif i % 3 == 1:
					ekle.call(Doga.agac(i + yan), Vector2(yan * 8.0, m), i * 1.7, bir * (.85 + .1 * (i % 2)))
					for q in [-1, 1]: ekle.call(Doga.cali(i), Vector2(yan * 7.75, m + q * 2.6), PI / 2, Vector3(.85, .85, .8))
				else: ekle.call(Sehir.bank(), Vector2(yan * 7.6, m), aci, bir)
			elif tema == "koy": ekle.call(Sehir.cit(), Vector2(yan * 11.0, m), PI / 2, bir)
			if i % 2 == 0:
				ekle.call(Sehir.lamba(gece), Vector2(yan * 7.1, m + en / 2), aci, bir)
				if gece: ekle.call(Sehir.lamba_havuzu(), Vector2(yan * 5.9, m + en / 2), 0, bir)
			elif i % 4 == 1: ekle.call(Sehir.cop(), Vector2(yan * 9.7, m + en / 2), aci, bir)
			Esya.kaldirim(tema, ekle, yan, m, i, gece)
			i += 1
			z -= en
		for k in kes:
			for j in 2: ekle.call(Modeller.arac(93 + j + (1 if yan > 0 else 0)), Vector2(yan * (17.5 + j * 6), k - 2.3), PI / 2, bir)
	# yolun sonu ve arka sıra
	for x in [-26.5, 26.5]:
		if tema == "liman" and x > 0: continue
		for j in 18: 
			var m := 50 - j * 9.4
			if aralar_z(int(signf(x))).any(func(k): return absf(k - m) < 8): continue
			ekle.call(Sehir.koyevi(j, gece) if tema == "koy" else (Sehir.depo(j) if tema == "liman" else Sehir.bina(j * 5 + 1, gece, false, false, true)), Vector2(x, m), PI / 2 if x < 0 else -PI / 2, bir)
