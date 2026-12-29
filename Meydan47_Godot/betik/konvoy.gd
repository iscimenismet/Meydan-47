class_name Konvoy
extends RefCounted
## VIP koruma: konvoy caddede ilerler, kavşakta önü kesilir, silahlı çatışma çıkar.
## Oyuncu ekiplerin duruşunu seçer, sis atar, destek ve helikopter çağırır, yolu açıp konvoyu kaçırır.

const PUSU_Z := 0.0               # makam aracı buraya varınca pusu patlar
const KESEN_Z := -32.0            # yolu kesen kamyonun durduğu yer
const VARIS_Z := -96.0            # konvoyun kurtulduğu yer
const HIZ := 8.0
const MENZIL := 30.0
const MAKAM := 36                 # makam aracının modeli (sivil binek)
const PUSU_SAYI := 10
const TAKVIYE_SAYI := 8
const TAKVIYE_AN := 16.0          # pusudan bu kadar sonra arkadan ikinci grup gelir
const DESTEK_BEKLE := 18.0
const SIS_BEKLE := 26.0
const SIS_SN := 12.0
const HELI_SN := 22.0

var s                              # Saha
var evre := "yol"                  # yol · pusu · kacis
var makam: Dictionary = {}
var makam_can := 100.0
var kesen: Dictionary = {}
var dusman: Array = []             # {p, yol, can, bek, ates_an, kesici, gorunur}
var ileri := false                 # false: siperde bekle · true: üstlerine yürü
var odak = null                    # oyuncunun işaretlediği saldırgan
var destek_kalan := 2
var _destek_bek := 0.0
var _sis_bek := 0.0
var sis_sn := 0.0
var heli_sn := 0.0
var _heli: Dictionary = {}
var _heli_bek := 0.0
var heli_hak := 1
var pusu_sn := 0.0
var _takviye_geldi := false
var _konvoy: Array = []            # yola çıkan kendi araçların, makam dahil

func _init(saha) -> void: s = saha

# --- Kuruluş -----------------------------------------------------------------

## Araçlar gönderildikten sonra hepsi tek sıraya dizilir ve saldırganlar ara sokaklarda bekler.
func kur() -> void:
	var sira: Array = s.araclar.filter(func(a): return not a.hava)
	makam = _arac(MAKAM, Vector2(0, 0), 0.0)
	makam.makam = true
	sira.insert(mini(1, sira.size()), makam)
	_konvoy = sira
	var yol_boyu := 26.0 + mini(1, sira.size() - 1) * 8.0 - PUSU_Z      # makam tam pusu noktasında durur
	for i in sira.size():
		var a: Dictionary = sira[i]
		a.p = Vector2(0, 26.0 + i * 8.0)
		a.hp = a.p
		a.onc = a.p
		a.ha = 0.0
		a.hz = HIZ
		a.yol = [Vector2(0, a.p.y - yol_boyu)]
		a.dugum.position = Vector3(a.p.x, 0, a.p.y)
		a.dugum.rotation.y = 0.0
	s.araclar.append(makam)
	kesen = _arac(13, Vector2(-30, KESEN_Z), -PI / 2)
	s.araclar.append(kesen)
	for i in PUSU_SAYI:
		var yan := -1.0 if i % 2 == 0 else 1.0
		var d := _dusman(Vector2(yan * (11.5 + (i / 2) * 1.1), -18.0 + (i % 3 - 1) * 2.2))
		d.hedef_yer = Vector2(yan * (6.6 + (i / 2) % 2 * 2.2), [-27.0, -15.0, -29.0, -7.0, -25.0][i / 2])
		d.kesici = d.hedef_yer.y < -20
		dusman.append(d)
	s.toplam = PUSU_SAYI + TAKVIYE_SAYI

func _arac(tip: int, p: Vector2, ha: float) -> Dictionary:
	var a := {"tip": tip, "p": p, "hp": p, "onc": p, "ha": ha, "yol": [], "hz": 0.0, "su_sn": 0.0, "su_hedef": Vector3.ZERO, "yon": 0.0, "indi": false, "hava": false, "su": false, "bek": 0.0, "gaz": 0.0, "hareket": false,
		"no": 1, "yuk": 0.0, "dugum": null, "destek": false, "sira": s.araclar.size(), "pusu_arac": true}
	a.dugum = s._arac_dekor(tip, p, ha)
	return a

func _dusman(p: Vector2) -> Dictionary:
	return {"p": p, "hedef_yer": p, "yol": [], "can": 100.0, "bek": randf_range(.6, 2.0), "ates_an": -9.0, "kesici": false, "no": randi() % 1000, "yon": 0.0, "nisan": p + Vector2(0, 1)}

# --- Adım --------------------------------------------------------------------

func arac_adimi(a: Dictionary, dt: float) -> void:
	if a.hava:
		if a == _heli: _heli_ucus(a, dt)
		return
	var v := HIZ if evre != "pusu" else 7.0
	if evre == "yol" and s.asama == "son": v = 0.0
	s._surus(a, v, dt)
	# Destek zırhlısı yerine varınca timi iner.
	if a.get("destek_timi", false) and not a.indi and a.yol.is_empty():
		a.indi = true
		_siper(s._ekip_kur(Oyun.veri.ekip[a.tip], mini(6, Oyun.veri.koltuk[a.tip]), a.p + Vector2(1.8, 0), a), a.p)
		Ses.telsiz()

func adim(dt: float) -> void:
	if s.asama == "son": return
	match evre:
		"yol":
			if makam.p.y <= PUSU_Z + .6: _pusu()
		"pusu": _catisma(dt)
		"kacis":
			_catisma(dt)
			if makam.p.y <= VARIS_Z + 4: s._sonuc(true)

func _pusu() -> void:
	evre = "pusu"
	s.baslat()
	for a in _konvoy:
		a.yol = []
		a.hz = 0.0
	kesen.yol = [Vector2(-1.0, KESEN_Z)]
	for d in dusman: d.yol = [d.hedef_yer]
	s.soyle("PUSU! Yol kesildi, iki yandan ateş açılıyor. Ekipler iniyor.", 5)
	Ses.siren()
	Ses.gurultu("silah", .5, .3, .9)
	_ekipleri_indir()

## Makamın yakın koruması ve konvoydaki araçların ekipleri araçların siperine iner.
func _ekipleri_indir() -> void:
	var yakin: Dictionary = s._ekip_kur("special", 4, makam.p + Vector2(1.8, 0))
	_siper(yakin, makam.p)
	for a in _konvoy:
		if a == makam: continue
		var n: int = mini(6, Oyun.veri.koltuk[a.tip])
		if n <= 0: continue
		a.indi = true
		var e: Dictionary = s._ekip_kur(Oyun.veri.ekip[a.tip], n, a.p + Vector2(1.8, 0), a)
		_siper(e, a.p)

## Ekip aracın iki yanında yayılır; ileri emrinde en yakın saldırgana doğru açılır.
func _siper(e: Dictionary, merkez: Vector2) -> void:
	for i in e.u.size():
		var u: Dictionary = e.u[i]
		if u.yere: continue
		var yan := -1.0 if i % 2 == 0 else 1.0
		var yer := merkez + Vector2(yan * 2.4, (i / 2) * 1.6 - 1.4)
		if ileri:
			var h = _en_yakin(u.p)
			if h != null: yer = u.p.move_toward(h.p, maxf(0.0, u.p.distance_to(h.p) - 9.0))
		u.yol = [Vector2(clampf(yer.x, -13, 13), yer.y)]

func canli() -> Array: return dusman.filter(func(d): return d.can > 0)
func onde() -> Array: return canli().filter(func(d): return d.kesici)

func _en_yakin(p: Vector2):
	var en = null
	var m := MENZIL
	for d in canli():
		var u: float = p.distance_to(d.p)
		if u < m:
			m = u
			en = d
	return en

func korumalar() -> Array:
	var l := []
	for e in s.ekipler:
		for u in e.u: if not u.yere: l.append(u)
	return l

func _catisma(dt: float) -> void:
	pusu_sn += dt
	_destek_bek = maxf(0, _destek_bek - dt)
	_sis_bek = maxf(0, _sis_bek - dt)
	sis_sn = maxf(0, sis_sn - dt)
	if heli_sn > 0: _heli_ates(dt)
	if not _takviye_geldi and pusu_sn >= TAKVIYE_AN and evre == "pusu": _takviye()
	if kesen.p.distance_to(Vector2(-1.0, KESEN_Z)) > .3 and kesen.yol.is_empty() and evre == "pusu": kesen.yol = [Vector2(-1.0, KESEN_Z)]
	# Bizimkiler ateş eder: işaretlenen saldırgan menzildeyse önce ona.
	for u in korumalar():
		u.at_bek = u.get("at_bek", randf_range(.3, 1.2)) - dt
		var h = odak if odak != null and odak.can > 0 and u.p.distance_to(odak.p) < MENZIL else _en_yakin(u.p)
		if h == null:
			u.hd = 99.0
			continue
		u.hd = u.p.distance_to(h.p)
		var f: Vector2 = h.p - u.p
		if u.yol.is_empty(): u.yon = atan2(-f.x, -f.y)
		if u.at_bek > 0 or not u.yol.is_empty() and not ileri: continue
		u.at_bek = randf_range(.8, 1.5) * (.8 if ileri else 1.0)
		u.ates_an = s._zaman
		s._ates(u.p, h.p + Vector2(randf_range(-.4, .4), randf_range(-.4, .4)), false)
		# Kamyonun ardındaki yol kesiciler siperden vurulmaz: üstlerine yürümek, helikopter ya da işaretleyip yüklenmek gerekir.
		var isabet: float = (.3 if ileri else .2) * clampf(1.3 - u.hd / MENZIL, .35, 1.0) * (1.6 if h == odak else 1.0)
		if h.kesici and not ileri and h != odak: isabet *= .3
		if randf() < isabet: _dusman_vur(h, 34.0)
	for d in canli():
		s._yuru(d, 3.6, dt)
		d.bek -= dt
		var hedef = _hedef_sec(d)
		if hedef == null: continue
		var q: Vector2 = makam.p if hedef is String else hedef.p
		d.nisan = q
		var f: Vector2 = q - d.p
		if d.yol.is_empty(): d.yon = atan2(-f.x, -f.y)
		if d.bek > 0 or not d.yol.is_empty() or d.p.distance_to(q) > MENZIL: continue
		d.bek = randf_range(1.1, 2.2)
		d.ates_an = s._zaman
		s._ates(d.p, q + Vector2(randf_range(-.5, .5), randf_range(-.5, .5)), true)
		var sis := .35 if sis_sn > 0 else 1.0
		if hedef is String:
			if randf() < .6 * sis: _makam_vur(2.4)
		elif randf() < (.42 if ileri else .26) * sis: _koruma_vur(hedef, 34.0)
	if korumalar().is_empty():
		s.neden = "Koruma ekibi etkisiz kaldı, konuk savunmasız."
		s._sonuc(false)
	elif s.saat >= s.limit:
		s.neden = "Destek yetişmeden süre doldu, konuk tahliye edilemedi."
		s._sonuc(false)

## Saldırganların yarısı makam aracını, gerisi en yakın görevliyi hedef alır.
func _hedef_sec(d: Dictionary):
	if evre == "kacis": return "makam"
	if d.no % 2 == 0: return "makam"
	var en = null
	var m := MENZIL
	for u in korumalar():
		var x: float = d.p.distance_to(u.p)
		if x < m:
			m = x
			en = u
	return en if en != null else "makam"

func _dusman_vur(d: Dictionary, g: float) -> void:
	if d.can <= 0: return
	d.can -= g
	if d.can > 0: return
	d.yol = []
	s.cozulen += 1
	if odak == d: odak = null

func _koruma_vur(u: Dictionary, g: float) -> void:
	u.can -= g
	if u.can > 0: return
	u.can = 0.0
	u.yere = true
	u.yol = []
	s.yarali += 1
	s.soyle("Bir görevli vuruldu!", 3)

func _makam_vur(g: float) -> void:
	if evre == "kacis": g *= .5      # zırhlı makam hareket halinde zor vurulur
	var once := makam_can
	makam_can -= g
	if once > 50 and makam_can <= 50: s.soyle("Makam aracı ağır hasar alıyor! Sis at, saldırganları sustur.", 4)
	if makam_can <= 0:
		makam_can = 0.0
		s.neden = "Makam aracı delik deşik oldu."
		s._sonuc(false)

func _takviye() -> void:
	_takviye_geldi = true
	for i in TAKVIYE_SAYI:
		var yan := -1.0 if i % 2 == 0 else 1.0
		var d := _dusman(Vector2(yan * (14.0 + i), 18.0))
		d.hedef_yer = Vector2(yan * (5.8 + i % 3), 14.0 + (i / 2) * 3.2)
		d.yol = [Vector2(yan * 7.0, 18.0), d.hedef_yer]
		dusman.append(d)
	s.soyle("Arkadan ikinci grup geliyor! Destek çağır ya da yolu açıp kaç.", 5)
	Ses.siren()

# --- Oyuncunun emirleri ------------------------------------------------------

func durus() -> void:
	if evre == "yol": return s.soyle("Konvoy yolda.")
	ileri = not ileri
	for e in s.ekipler:
		var m := Vector2.ZERO
		for u in e.u: m += u.p / e.u.size()
		_siper(e, e.kaynak.p if e.kaynak != null else makam.p)
	s.soyle("Ekipler saldırganların üstüne yürüyor: daha çok vurur, daha çok vurulur." if ileri else "Ekipler araçların siperine çekiliyor.", 4)

func sis() -> void:
	if evre == "yol" or _sis_bek > 0: return s.soyle("Sis hazır değil.")
	sis_sn = SIS_SN
	_sis_bek = SIS_BEKLE
	for i in 70: s.efekt.at("duman", s.efekt.v3(makam.p + Vector2(randf_range(-6, 6), randf_range(-6, 6)), .8), s.efekt.rast(1.2) + Vector3(0, .5, 0), randf_range(6, SIS_SN), 2.0, 5.0, Color(.82, .84, .86, .42), 0, .05, .5, .3)
	Ses.gurultu("sis", .8, .2, .6)
	s.soyle("Sis atıldı: saldırganlar iyi nişan alamıyor.", 3)

## Güneyden PÖH zırhlısı yetişir.
func destek() -> void:
	if evre == "yol": return s.soyle("Henüz bir şey yok.")
	if destek_kalan <= 0: return s.soyle("Merkezde boşta tim kalmadı.")
	if _destek_bek > 0: return s.soyle("Yeni tim %d saniye sonra yola çıkabilir." % ceili(_destek_bek))
	destek_kalan -= 1
	_destek_bek = DESTEK_BEKLE
	s.takviye += 1
	var bas := Vector2(-3.4 if destek_kalan % 2 else 3.4, 58.0)
	var a := _arac(9, bas, 0.0)
	a.hz = 12.0
	a.destek_timi = true
	a.yol = [Vector2(bas.x, 9.0 if _takviye_geldi else 6.0)]
	s.araclar.append(a)
	s.soyle("PÖH timi yola çıktı.", 4)
	Ses.telsiz()

func helikopter() -> void:
	if evre == "yol": return s.soyle("Henüz bir şey yok.")
	if heli_hak <= 0: return s.soyle("Helikopter yakıt ikmaline döndü.")
	heli_hak -= 1
	heli_sn = HELI_SN
	s.takviye += 1
	_heli = _arac(5, Vector2(24, 40), 0.0)
	_heli.hava = true
	_heli.yuk = 11.0
	_heli.destek = true
	s.araclar.append(_heli)
	s.soyle("Polis helikopteri havada: keskin nişancı saldırganları tarıyor.", 4)
	Ses.telsiz()

func _heli_ucus(a: Dictionary, dt: float) -> void:
	var merkez: Vector2 = makam.p
	var t: float = s._zaman * .55
	var q := merkez + Vector2(cos(t) * 11.0, sin(t) * 8.0) if heli_sn > 0 else Vector2(40, -90)
	var f: Vector2 = q - a.p
	a.p += f.limit_length(16.0 * dt)
	if f.length() > .2: a.ha = lerp_angle(a.ha, atan2(-f.x, -f.y), minf(1, dt * 3))

func _heli_ates(dt: float) -> void:
	heli_sn -= dt
	_heli_bek -= dt
	if _heli_bek > 0 or _heli.is_empty(): return
	_heli_bek = 1.1
	var l := canli()
	if l.is_empty(): return
	var h: Dictionary = odak if odak != null and odak.can > 0 else l.pick_random()
	if _heli.p.distance_to(h.p) > MENZIL: return
	s._ates(_heli.p, h.p, false)
	if randf() < .55: _dusman_vur(h, 50.0)

## Ön taraf temizlenince kamyon itilir ve konvoy yola devam eder.
func yolu_ac() -> void:
	if evre != "pusu": return
	if not onde().is_empty(): return s.soyle("Yolu kesenler hâlâ ateşte: önce öndeki %d saldırganı sustur." % onde().size(), 4)
	evre = "kacis"
	kesen.yol = [Vector2(9.0, KESEN_Z - 1.0)]
	for a in _konvoy:
		a.indi = true
		a.yol = [Vector2(0, a.p.y - 6), Vector2(0, VARIS_Z + (a.p.y - makam.p.y))]
		a.hz = 0.0
	s.soyle("Yol açıldı! Konvoy hareket ediyor, ekipler arkayı tutuyor.", 5)
	Ses.siren()

func dokun(p: Vector2, nok: Callable) -> bool:
	var en = null
	var m := 46.0
	for d in canli():
		var u: float = nok.call(d.p, 1.0).distance_to(p)
		if u < m:
			m = u
			en = d
	if en == null: return false
	odak = en
	s.soyle("Ateş işaretlenen saldırgana.", 2)
	return true

# --- Arayüz ------------------------------------------------------------------

func dugmeler() -> Array:
	var bekle := evre == "yol"
	return [
		["Siperden ateş" if ileri else "Üstlerine", "geri" if ileri else "ileri", durus, "gri" if bekle else "", 0, "Riskli, hızlı" if not ileri else "Güvenli"],
		["Sis at", "gaz", sis, "gri" if bekle or _sis_bek > 0 else "turuncu", 0, "%d sn" % ceili(_sis_bek) if _sis_bek > 0 else "Konuğu gizle"],
		["PÖH desteği", "arac", destek, "gri" if bekle or destek_kalan <= 0 or _destek_bek > 0 else "tehlike", 0, "%d sn" % ceili(_destek_bek) if _destek_bek > 0 else "%d hak" % destek_kalan],
		["Helikopter", "heli", helikopter, "gri" if bekle or heli_hak <= 0 else "turuncu", 0, "Havada" if heli_sn > 0 else "%d hak" % heli_hak],
		["Yolu aç", "ileri", yolu_ac, "yesil" if evre == "pusu" and onde().is_empty() else "gri", 0, "Kaç" if evre == "pusu" and onde().is_empty() else "Önde %d" % onde().size() if evre == "pusu" else "Kaçılıyor" if evre == "kacis" else ""],
	]

func imza() -> String: return "%s%s%d%d%d%d%d%d" % [evre, ileri, ceili(_sis_bek), destek_kalan, ceili(_destek_bek), heli_hak, int(heli_sn > 0), onde().size()]

func durum() -> String:
	if evre == "yol": return "Konvoy ilerliyor"
	return "Makam aracı %%%d · %d saldırgan" % [ceili(makam_can), canli().size()]

func ipucu() -> Array:
	if evre == "yol": return []
	if evre == "kacis": return ["Konvoy kaçıyor. Sis ve helikopter arkayı korur.", ""]
	if onde().is_empty(): return ["Ön temiz: Yolu aç’a bas ya da hepsini etkisiz hale getir.", "ileri"]
	if sis_sn <= 0 and _sis_bek <= 0 and makam_can < 75: return ["Makam aracı vuruluyor: Sis at.", "gaz"]
	if destek_kalan > 0 and _destek_bek <= 0: return ["PÖH desteği çağır. Saldırgana dokunursan ateş ona toplanır.", "arac"]
	return ["Saldırgana dokun, ateş ona toplansın.", ""]

## Kameranın izlediği nokta.
func odak_noktasi() -> Vector2:
	if evre == "yol": return makam.p + Vector2(0, -7)
	if evre == "kacis": return makam.p + Vector2(0, -3)
	return Vector2(0, -12)

func kayip_ipucu() -> String:
	return "Sis at, PÖH desteğini erken çağır. Önce yolu kesen öndekileri sustur, sonra Yolu aç."

# --- Görüntü -----------------------------------------------------------------

func ciz() -> void:
	var i := 0
	for d in dusman:
		var x: Array
		var ot: float = s._zaman - d.ates_an
		if d.can <= 0: x = [Modeller.YATIS, 0.0, ""]
		elif not d.yol.is_empty(): x = [Modeller.NISAN_YURU, 0.0, "tufek"]
		elif evre == "yol": x = [Modeller.COMEL, 0.0, "tufek"]
		elif ot < .5: x = [Modeller.DIZ_ATES if d.no % 2 else Modeller.ATES, ot, "tufek"]
		else: x = [Modeller.DIZ_NISAN if d.no % 2 else Modeller.NISAN, s._zaman * 6 + d.no, "tufek"]
		s._halk(d, d.p, d.yon, 0, x, ["karmaske", 26, 7, d.no % 4, 0])
		i += 1

func ciz_ust(u) -> void:
	u.etiket(u.nok(makam.p, 3.2), "Makam %%%d" % ceili(makam_can), Color("b42839") if makam_can <= 50 else Color("6a3fd0"), 15)
	if evre == "yol": return
	for d in canli():
		u.etiket(u.nok(d.p, 2.5), "Hedef" if odak == d else "%d" % ceili(d.can), Color("c2410c") if odak == d else Color("8a1c2c"), 12)
