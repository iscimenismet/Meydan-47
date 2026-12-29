class_name Miting
extends Konvoy
## Miting koruması: başkan sahnede konuşurken suikast girişimleri sırayla belirir. Oyuncu tehdide dokunup işaretler,
## uygun düğmeyle karşılık verir: kalabalıktaki şüpheliye yakalama, kuledeki nişancıya karşı nişancı, çantaya uzman.

const SURE := 70.0                 # konuşmanın süresi
const KURSU := Vector2(0, -26.5)
const ATIS_YERI := -20.0           # şüpheli bu çizgiye varınca silahını çeker
const KULE := [Vector2(-8.8, -15), Vector2(8.8, -15), Vector2(-8.8, 1), Vector2(8.8, 1)]
const KULE_Y := 4.4
const NISAN_SN := 12.0
const CANTA_SN := 20.0
const KALKAN_SN := 7.0
const KALKAN_BEKLE := 22.0
const HATA_SINIR := 3

var t := 0.0
var sira: Array = []               # [zaman, tür]
var tehdit: Array = []             # {tur, p, ...}
var halk_: Array = []              # seyirciler ve dolaşanlar
var secili = null
var kalkan_sn := 0.0
var _kalkan_bek := 0.0
var hata := 0
var onlenen := 0
var _vuruldu := false

func _init(saha) -> void:
	s = saha
	yan = 0.0

func kur() -> void:
	var rs := RandomNumberGenerator.new()
	rs.seed = randi()
	for i in 66:
		var p := Vector2(-7.5 + (i % 11) * 1.5 + rs.randf_range(-.4, .4), -18.0 + (i / 11) * 3.4 + rs.randf_range(-.6, .6))
		halk_.append({"p": p, "yol": [], "no": i, "yon": 0.0, "gor": s._sivil(i + 3, _gomlek(rs.randi())), "dolasan": false, "hareket": false})
	for i in 5: _dolasan(i)
	# Koruma araçları arkaya park eder, ekipler sahnenin iki yanına ve kalabalığın kenarına iner.
	var yerler := [Vector2(-9, -21), Vector2(9, -21), Vector2(0, 7)]
	var n := 0
	for a in s.araclar:
		if a.hava: continue
		a.p = Vector2(-7.0 + n * 7.0, 13.5)
		a.hp = a.p
		a.onc = a.p
		a.yol = []
		a.indi = true
		a.ha = PI / 2
		a.dugum.position = Vector3(a.p.x, 0, a.p.y)
		a.dugum.rotation.y = a.ha
		n += 1
	for y in yerler: s._ekip_kur("koruma", 4, y)
	# Kuleler
	var b := Modeller.Kurucu.new()
	for k in KULE:
		for x in [-1, 1]: for z in [-1, 1]: b.kutu(k.x + x * .8, 0, k.y + z * .8, .18, KULE_Y, .18, Color("7b848d"))
		b.kutu(k.x, KULE_Y - .2, k.y, 2.2, .2, 2.2, Color("4a525c"))
	b.kutu(0, 1.5, KURSU.y + .9, 1.3, 1.1, .5, Color("8a1c2c"))
	var m := MeshInstance3D.new()
	m.mesh = b.bitir()
	s.add_child(m)
	var tur_: Array = ["kisi", "nisanci", "canta", "kisi", "nisanci", "kisi", "canta"]
	for i in range(1, tur_.size() - 1):      # sıra her seferinde biraz değişir
		var j := rs.randi_range(1, tur_.size() - 1)
		var x = tur_[i]
		tur_[i] = tur_[j]
		tur_[j] = x
	for i in tur_.size(): sira.append([5.0 + i * 8.6 + rs.randf_range(-1.5, 1.5), tur_[i]])
	s.toplam = sira.size()
	s.baslat()

## 26 şüphelinin rengidir; kalabalık onu giymez.
func _gomlek(n: int) -> int:
	var g := 16 + absi(n) % 13
	return g + 1 if g >= 26 else g

func _dolasan(no: int) -> void:
	var p := Vector2(12.0 * (-1.0 if no % 2 else 1.0), randf_range(-18, 6))
	halk_.append({"p": p, "yol": [Vector2(randf_range(-9, 9), randf_range(-18, 5))], "no": 100 + no, "yon": 0.0, "gor": s._sivil(no * 7 + 1, _gomlek(randi())), "dolasan": true, "hareket": true})

# --- Adım --------------------------------------------------------------------

func arac_adimi(_a: Dictionary, _dt: float) -> void: pass

## Telsizden çağrılan araç arkaya park eder, ekibi iner.
func karsila(a: Dictionary) -> void:
	if a.hava: return
	a.p = Vector2(randf_range(-8, 8), 17.0)
	a.hp = a.p
	a.onc = a.p
	a.yol = []
	a.indi = true
	a.dugum.position = Vector3(a.p.x, 0, a.p.y)
	a.dugum.rotation.y = PI / 2
	var n: int = mini(4, Oyun.veri.koltuk[a.tip])
	if n > 0: s._ekip_kur(Oyun.veri.ekip[a.tip], n, a.p + Vector2(0, -2), a)

func adim(dt: float) -> void:
	if s.asama == "son": return
	t += dt
	kalkan_sn = maxf(0, kalkan_sn - dt)
	_kalkan_bek = maxf(0, _kalkan_bek - dt)
	while not sira.is_empty() and t >= sira[0][0]: _cikar(sira.pop_front()[1])
	for h in halk_:
		if not h.dolasan: continue
		s._yuru(h, 1.3, dt)
		h.hareket = not h.yol.is_empty()
		if h.yol.is_empty() and randf() < dt * .4: h.yol = [Vector2(randf_range(-10, 10), randf_range(-18, 7))]
	for x in tehdit:
		if x.bitti: continue
		match x.tur:
			"kisi": _kisi_adim(x, dt)
			"nisanci": _nisanci_adim(x, dt)
			"canta": _canta_adim(x, dt)
		if s.asama == "son": return
	_ekip_adim(dt)
	if t >= SURE and tehdit.all(func(x): return x.bitti): s._sonuc(true)

func _cikar(tur_: String) -> void:
	var x := {"tur": tur_, "bitti": false, "t": 0.0, "ekip": null, "is_t": 0.0, "no": randi() % 1000, "yon": 0.0, "hareket": true}
	match tur_:
		"kisi":
			x.p = Vector2(10.5 * (-1.0 if randi() % 2 else 1.0), randf_range(-6, 6))
			x.yol = [Vector2(randf_range(-4, 4), x.p.y - 6), Vector2(randf_range(-2.5, 2.5), ATIS_YERI)]
			s.soyle("İstihbarat: kalabalıkta silahlı biri var. Sahneye yürüyen kapüşonluyu bul.", 4)
		"nisanci":
			var bos: Array = range(KULE.size())
			x.kule = bos.pick_random()
			x.p = KULE[x.kule]
			x.yol = []
			s.soyle("Kulelerden birinde dürbün parlaması! Nişancıyı işaretle.", 4)
		"canta":
			x.p = Vector2(randf_range(-7, 7), randf_range(-19, -10))
			x.yol = []
			s.soyle("Kalabalıkta sahipsiz bir çanta bırakıldı.", 4)
	tehdit.append(x)
	Ses.telsiz()

func _kisi_adim(x: Dictionary, dt: float) -> void:
	if x.ekip != null and x.ekip.u[0].p.distance_to(x.p) < 1.5:
		_kapat(x, "Şüpheli silahıyla yakalandı.")
		return
	if not x.yol.is_empty():
		s._yuru(x, 1.25, dt)
		return
	x.hareket = false
	x.t += dt
	x.yon = 0.0
	if x.t > 2.0:
		s._ates(x.p, KURSU, true)
		if kalkan_sn > 0:
			x.t = 0.0
			s.soyle("Ateş açıldı, kalkan başkanı korudu! Şüpheliyi yakala.", 3)
		else: _vur("Kalabalıktaki silahlı adam başkanı vurdu.")

func _nisanci_adim(x: Dictionary, dt: float) -> void:
	if x.ekip != null:
		x.is_t += dt
		if x.is_t > 2.5:
			s._ates(Vector2(0, 8), x.p, false)
			_kapat(x, "Keskin nişancımız kuledeki saldırganı etkisiz hale getirdi.")
			return
	x.t += dt
	if x.t < NISAN_SN: return
	s._ates(x.p, KURSU, true)
	if kalkan_sn > 0:
		x.t = NISAN_SN - 5.0
		s.soyle("Kalkan mermiyi durdurdu! Nişancıyı hemen işaretle.", 3)
	else: _vur("Kuledeki keskin nişancı başkanı vurdu.")

func _canta_adim(x: Dictionary, dt: float) -> void:
	if x.ekip != null and x.ekip.u[0].p.distance_to(x.p) < 1.6:
		x.is_t += dt
		if x.is_t > 3.5: _kapat(x, "Uzman çantadaki düzeneği etkisiz hale getirdi.")
		return
	x.t += dt
	if x.t >= CANTA_SN:
		x.bitti = true
		s._patla(x.p)
		s.sivil_yarali += 4
		_vur("Çantadaki bomba patladı.")

func _vur(neden: String) -> void:
	_vuruldu = true
	s.olu += 1
	s.neden = neden
	s._sonuc(false)

func _kapat(x: Dictionary, soz: String) -> void:
	x.bitti = true
	onlenen += 1
	s.cozulen += 1
	if x.ekip != null:
		x.ekip.is_ = null
		x.ekip = null
	if secili == x: secili = null
	s.soyle(soz, 3)
	Ses.telsiz()

## Görevli timi işine yürür; işi bitince yerine döner.
func _ekip_adim(_dt: float) -> void:
	for x in tehdit:
		if x.bitti or x.ekip == null or x.tur == "nisanci": continue
		var u: Dictionary = x.ekip.u[0]
		for i in 2:
			var v: Dictionary = x.ekip.u[i]
			v.yol = [x.p + Vector2(i * .9 - .45, .5 if x.tur == "canta" else 0.0)]
		if u.yere: x.ekip = null

func _bos_ekip(p: Vector2):
	var en = null
	var m := 999.0
	for e in s.ekipler:
		if e.get("is_") != null or e.u.size() < 2: continue
		var d: float = e.u[0].p.distance_to(p)
		if d < m:
			m = d
			en = e
	return en

# --- Oyuncunun emirleri ------------------------------------------------------

func _gonder(tur_: String, uyari: String) -> void:
	if secili == null: return s.soyle(uyari, 3)
	var tipi: String = secili.get("tur", "halk")
	if tur_ == "kisi" and tipi == "halk":      # masum biri
		hata += 1
		s.kavga_say += 1
		s.soyle("Yanlış kişi! Masum bir yurttaş üstünden arandı (%d/%d)." % [hata, HATA_SINIR], 4)
		secili.gor = s._sivil(secili.no, 16)
		secili = null
		if hata >= HATA_SINIR:
			s.neden = "Yanlış aramalar kalabalığı ayaklandırdı, miting dağıldı."
			s._sonuc(false)
		return
	if tipi != tur_: return s.soyle(uyari, 3)
	if secili.ekip != null: return s.soyle("Tim zaten yolda.")
	var e = _bos_ekip(secili.p)
	if e == null: return s.soyle("Boşta tim yok: biri dönünce gönder.")
	secili.ekip = e
	e.is_ = secili
	s.soyle("Tim gönderildi.", 2)

func yakala() -> void: _gonder("kisi", "Önce kalabalıkta bir kişiye dokun.")
func nisanci() -> void: _gonder("nisanci", "Önce kuledeki parlamaya dokun.")
func uzman() -> void: _gonder("canta", "Önce şüpheli çantaya dokun.")

func kalkan() -> void:
	if _kalkan_bek > 0: return s.soyle("Korumalar toparlanıyor.")
	kalkan_sn = KALKAN_SN
	_kalkan_bek = KALKAN_BEKLE
	s.soyle("Korumalar başkanın önünde kalkan açtı.", 3)
	Ses.telsiz()

func dokun(p: Vector2, nok: Callable) -> bool:
	var en = null
	var m := 40.0
	for x in tehdit:
		if x.bitti: continue
		var h: float = KULE_Y + 1.0 if x.tur == "nisanci" else .3 if x.tur == "canta" else 1.0
		var u: float = nok.call(x.p, h).distance_to(p) - (14.0 if x.tur != "kisi" else 6.0)
		if u < m:
			m = u
			en = x
	for x in halk_:
		var u: float = nok.call(x.p, 1.0).distance_to(p)
		if u < m and u < 26.0:
			m = u
			en = x
	if en == null: return false
	secili = en
	return true

# --- Arayüz ------------------------------------------------------------------

func _acik(tur_: String) -> bool: return tehdit.any(func(x): return x.tur == tur_ and not x.bitti)

func dugmeler() -> Array:
	var tipi: String = "" if secili == null else secili.get("tur", "halk")
	return [
		["Yakala", "kelepce", yakala, "tehlike" if tipi in ["kisi", "halk"] else "gri", 0, "Şüpheli"],
		["Nişancı", "hedef", nisanci, "tehlike" if tipi == "nisanci" else "gri", 0, "Kuledeki"],
		["Uzman", "kurtar", uzman, "tehlike" if tipi == "canta" else "gri", 0, "Çanta"],
		["Kalkan", "kalkan", kalkan, "gri" if _kalkan_bek > 0 else "turuncu", 0, "%d sn" % ceili(_kalkan_bek) if _kalkan_bek > 0 else "Başkanı koru"],
	]

func imza() -> String: return "%s%d%d" % ["" if secili == null else secili.get("tur", "halk"), ceili(_kalkan_bek), hata]

func durum() -> String: return "Konuşma %%%d · %d tehdit önlendi" % [mini(100, floori(t / SURE * 100)), onlenen]

func ipucu() -> Array:
	if _acik("nisanci"): return ["Kuledeki kırmızı parlamaya dokun, Nişancı’ya bas. Süre azsa Kalkan.", "hedef"]
	if _acik("canta"): return ["Çantaya dokun, Uzman’ı gönder.", "kurtar"]
	if _acik("kisi"): return ["Herkes dururken sahneye yürüyen kapüşonluya dokun, Yakala.", "kelepce"]
	return ["Kalabalığı izle. Dolaşan herkes şüpheli değildir.", ""]

func odak_noktasi() -> Vector2: return Vector2(0, -11)

func kayip_ipucu() -> String:
	return "Kapüşonlu ve sahneye yürüyen kişiyi erken yakala. Nişancıda süre azaldıysa önce Kalkan aç."

# --- Görüntü -----------------------------------------------------------------

func ciz() -> void:
	var z: float = s._zaman
	for h in halk_:
		var x: Array = [Modeller.YURU, 0.0, ""] if h.dolasan and h.hareket else [Modeller.YUMRUK, z * 4 + h.no, ""] if (h.no + int(z * .7)) % 9 == 0 else [Modeller.DUR, z + h.no, ""]
		if not h.dolasan: h.yon = 0.0
		s._halk(h, h.p, h.yon, 0, x, h.gor)
	# Başkan kürsüde; kalkan açıkken çömelir, iki koruma önüne geçer.
	var bk := {"no": 1}
	s._halk(bk, KURSU, PI, 1.5, [Modeller.YATIS if _vuruldu else Modeller.COMEL if kalkan_sn > 0 else Modeller.ANONS, z * 2, ""], ["kisa", 20, 3, 1])
	for i in 2:
		var yer := KURSU + (Vector2(i * 1.2 - .6, 1.6) if kalkan_sn > 0 else Vector2(i * 7.0 - 3.5, .2))
		s._halk({"no": 3 + i}, yer, PI, 1.5, [Modeller.KALKAN if kalkan_sn > 0 else Modeller.DUR, z, "kalkan" if kalkan_sn > 0 else ""], ["kisa", 19, 1, i])
	for x in tehdit:
		if x.tur == "kisi":
			var poz: Array = [Modeller.KELEPCE, z, ""] if x.bitti else [Modeller.NISAN, z * 6, "tabanca"] if x.yol.is_empty() else [Modeller.NISAN_YURU if x.p.y < -13 else Modeller.YURU, 0.0, "tabanca" if x.p.y < -13 else ""]
			s._halk(x, x.p, x.yon, 0, poz, ["kapuson", 26, 7, x.no % 4, 1])
		elif x.tur == "nisanci":
			var f: Vector2 = KURSU - x.p
			s._halk(x, x.p, atan2(-f.x, -f.y), KULE_Y, [Modeller.YATIS if x.bitti else Modeller.DIZ_NISAN, z, "" if x.bitti else "tufek"], ["karmaske", 26, 7, 1, 0])

func ciz_ust(u) -> void:
	u.etiket(u.nok(KURSU, 4.4), "Başkan", Color("6a3fd0"), 15)
	for x in tehdit:
		if x.bitti: continue
		var sec: bool = secili == x
		match x.tur:
			"nisanci":
				var p: Vector2 = u.nok(x.p, KULE_Y + 1.4)
				if fmod(s._zaman, .7) < .45: u.draw_circle(p, 6.0, Color(1, .25, .2))
				u.etiket(u.nok(x.p, KULE_Y + 2.6), "%d sn" % ceili(NISAN_SN - x.t), Color("c2410c") if sec else Color("8a1c2c"), 13)
			"canta":
				var p: Vector2 = u.nok(x.p, .3)
				u.draw_rect(Rect2(p - Vector2(9, 7), Vector2(18, 14)), Color("3a2a1c"))
				u.draw_rect(Rect2(p - Vector2(5, 11), Vector2(10, 5)), Color("3a2a1c"), false, 2)
				u.etiket(u.nok(x.p, 2.2), "Çanta %d sn" % ceili(CANTA_SN - x.t), Color("c2410c") if sec else Color("8a1c2c"), 13)
			"kisi":
				if sec: u._halka(x.p, 1.0, Color(1, .55, .1), .25)
				# Sahneye yaklaşan şüpheli telefonda da seçilsin: geç gelen uyarı.
				elif x.p.y < -11: u.etiket(u.nok(x.p, 2.6), "?", Color("c2410c"), 15)
	if secili != null and not secili.has("tur"): u._halka(secili.p, 1.0, Color(1, .55, .1), .25)
