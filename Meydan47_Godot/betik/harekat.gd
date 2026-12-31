class_name Harekat
extends Konvoy
## Askeri harekât: komando timi zırhlılarla intikal eder, üç savunma hattını sırayla temizler,
## sonunda mağaraya ya da hedef eve girer. F-16, helikopter, sis ve takviye oyuncunun elindedir.
## Ateş hattı, siper, mermi ve bomba kuralları Konvoy'dan gelir.

# İlk üç hat açık arazide, son üçü mağaranın içindeki odalardır.
const HATLAR := [-7.0, -29.0, -51.0, -212.0, -231.0, -250.0]      # düşman hatlarının z'si
const SIPER := [9.0, -12.0, -34.0, -202.0, -221.0, -240.0]        # her hattın karşısındaki dost siperi
const IC_SAYI := [4, 5, 5]                # odalardaki silahlılar; son odada ayrıca elebaşı
const IC_EKIP := 12                       # içeri en çok bu kadar komando girer
const FLAS_SN := 4.5
const FISEK_SN := 15.0
const EB_R := 3.4                         # el bombasının etkisi
const GIRIS_Z := -60.0                    # mağara ağzı ya da hedef evin kapısı
const SAYI := [8, 9, 10]
const YAN_SAYI := 4                       # ikinci hatta yandan gelen
const UCAK := 46
const UCAK_R := 6.0                       # bombanın vurduğu yarıçap
const UCAK_EMNIYET := 8.0                # bu kadar yakında dost varsa uçak bırakmaz
const UCAK_BEKLE := 25.0
const UCAK_YON := Vector2(.64, -.77)      # uçağın geliş yönü
const UCAK_HAK := 2                       # her harekâtta hava desteği; filodaki F-16 bir hak ekler
const SIZMA_SN := 7.0
# Düşman tertibi: hattın z'sine göre yerler. Siper: [tür, x, dz, açı]; adam: [x, dz, tür]
const TERTIP := [
	{"siper": [["torba", -6.0, .0, .0], ["torba", 6.0, 1.2, .0], ["duvar", .0, -3.0, .0], ["duvar", -11.0, 2.6, .35], ["duvar", 11.0, -.6, -.35], ["cadir", -10.5, -5.5, .3], ["cadir", 10.0, -6.0, -.4]],
		"adam": [[-6.0, -.2, "mg"], [-7.3, -.1, ""], [6.8, 1.0, ""], [5.0, 1.0, ""], [-.9, -4.0, ""], [1.2, -4.0, "hucum"], [-11.0, 1.5, ""], [11.2, -1.8, ""]]},
	{"siper": [["torba", .0, 1.6, .0], ["duvar", -8.0, 2.4, .25], ["duvar", 8.0, -1.0, -.25], ["duvar", -3.6, -3.6, .0], ["duvar", 4.6, -4.2, .0], ["kule", -11.5, -4.5, .0], ["cadir", 10.5, -6.0, -.3]],
		"adam": [[.0, 1.4, "mg"], [-1.4, 1.5, ""], [-8.0, 1.3, ""], [-9.3, 1.6, "hucum"], [8.0, -2.2, ""], [-3.6, -4.7, ""], [4.6, -5.2, ""], [-11.5, -4.5, "nisanci"], [6.8, -2.0, ""]]},
	{"siper": [["torba", -7.0, 1.2, .0], ["torba", 7.0, 1.2, .0], ["duvar", .0, -2.6, .0], ["duvar", -2.6, 3.4, .2], ["duvar", 3.0, 3.0, -.2], ["kule", 11.5, -5.0, .0], ["cadir", -3.5, -6.5, .2], ["cadir", 3.8, -6.8, -.2]],
		"adam": [[-7.0, 1.0, "mg"], [-8.3, 1.1, ""], [7.0, 1.0, ""], [8.3, 1.1, ""], [-.9, -3.6, ""], [1.1, -3.6, ""], [-2.6, 2.4, "hucum"], [3.0, 2.0, ""], [11.5, -5.0, "nisanci"], [.0, -5.0, ""]]},
]
const DOST_SIPER := [[-9.0, .2], [-3.0, .9], [3.2, -.2], [9.2, .7]]      # her hattın karşısında: x, z farkı
const ARA_SIPER := [[-11.2, .5], [-4.2, 2.2], [5.2, -1.2], [11.2, .0]]   # iki siper arasında, ileri mevziler
const KULE_Y := 3.7

var yer := "magara"                       # magara · sehir
var hat := 0
var ucak_hak := 0
var _ucak_bek := 0.0
var _saldiri: Dictionary = {}             # {p, t, dugum, patladi}
var _yol_sn := 0.0
var _sizma_sn := 0.0
var _iceri: Array = []                    # içeri giren komandolar
var _iceri_sayi := 0                      # girişte ayakta olan komando
var _yan_geldi := false
var siviller: Array = []
var _harita: HarekatHarita
var _tut_sn := 0.0
var secili = null                          # oyuncunun yönlendirdiği tim
var sec_yol := false                      # ilerleme biçimi seçiliyor
var tarz := "zirhli"                      # zirhli · kanat · sicrama
var _temas_sn := 0.0
var _noktalar: Array = [[], [], []]       # düşmanın yer değiştirebileceği siper arkaları
var ic := false                           # mağaranın içinde
var kamera_atla := false                  # ana.gd kamerayı bir kez içeri taşır
var flas_hak := 3
var eb_hak := 3
var fisek_hak := 3
var flas_sn := 0.0
var fisek_sn := 0.0
var _eb: Dictionary = {}                  # havadaki el bombası {bas, son, t, dugum}
var _fisek: OmniLight3D = null
var _fener: OmniLight3D = null

func _init(saha, o := {}) -> void:
	super(saha, o)
	yer = o.get("yer", "magara")
	bombali = true
	yan = 0.0
	_harita = HarekatHarita.new(self)

# --- Kuruluş -----------------------------------------------------------------

func birak() -> void:
	super()
	_harita = null

func kur() -> void:
	s.limit = 300.0
	s.hedef = 170.0
	ucak_hak = UCAK_HAK
	var sira: Array = []
	for a in s.araclar.duplicate():
		if a.tip == UCAK:
			# Uçak sahada dolaşmaz; çağrılınca geçiş yapar.
			ucak_hak = UCAK_HAK + 1
			a.dugum.queue_free()
			s.araclar.erase(a)
		elif not a.hava: sira.append(a)
	_konvoy = sira
	for i in sira.size():
		var a: Dictionary = sira[i]
		var x: float = [0.0, -6.0, 6.0][i % 3]
		a.p = Vector2(x, 42.0 + (i / 3) * 9.0)
		a.hp = a.p
		a.onc = a.p
		a.ha = 0.0
		a.hz = 2.6
		a.p.y -= 8.0
		a.hp = a.p
		a.onc = a.p
		a.yol = [Vector2(x, 19.0 + (i / 3) * 9.0)]
		a.dugum.position = Vector3(a.p.x, 0, a.p.y)
		a.dugum.rotation.y = 0.0
		a.pusu_arac = true
		a.indi = true
		var n: int = mini(6, Oyun.veri.koltuk[a.tip])
		if n > 0: s._ekip_kur("komando", n, a.p + Vector2(1.8, 0), a)
	s._ekip_kur("komando", 6, Vector2(0, 30.0))      # zırhlıların önünde yürüyen öncü tim
	for e in s.ekipler: _duzen_al(e, true)
	for h in 3:
		for k in TERTIP[h].siper:
			_koy(k[0], Vector2(k[1], HATLAR[h] + k[2]), k[3])
			if k[0] == "duvar" or k[0] == "torba":
				for dx in [-1.0, 1.0]: _noktalar[h].append(Vector2(k[1] + dx, HATLAR[h] + k[2] - 1.0))
		for k in TERTIP[h].adam:
			var d := _dusman(Vector2(k[0], HATLAR[h] + k[1]))
			d.hat = h
			d.tip = k[2]
			if d.tip == "mg": d.can = 200.0
			dusman.append(d)
		for k in DOST_SIPER: _koy("duvar", Vector2(k[0], SIPER[h] + k[1]), 0.0)
		var orta: float = (SIPER[h] + HATLAR[h]) * .5 + 1.0
		for k in ARA_SIPER: _koy("duvar", Vector2(k[0], orta + k[1]), signf(k[0]) * .2)
	s.toplam = 27 + YAN_SAYI
	if yer == "magara":
		s.limit = 420.0
		s.hedef = 240.0
		_magara_ici()
	if yer == "sehir":
		for p in [Vector2(-11.5, -9.5), Vector2(11.0, -31.0), Vector2(-10.5, -53.0), Vector2(9.0, -54.0)]:
			siviller.append({"p": p, "can": 100.0, "no": siviller.size() + 3})

## Mağaranın içindeki siperler.
func _siper_koy(p: Vector2) -> void: _koy("duvar", p, 0.0)

## Siper eşyası hem görünür hem kurşunu keser. Vadide kaya ve kum torbası, kasabada beton blok ve torba.
func _koy(tur: String, p: Vector2, aci: float) -> void:
	var b := Modeller.Kurucu.new()
	var vadi := yer == "magara"
	match tur:
		"torba":      # üç yanı kapalı kum torbalı mevzi, açık yanı kuzeyde
			_torbalar(b, Vector2(0, .9), 7, 0.0)
			for sx in [-1.0, 1.0]: _torbalar(b, Vector2(sx * 2.15, .0), 3, PI / 2)
			b.kutu(-1.2, 0, -.5, .9, .45, .6, Color("5d6238"))
			b.kutu(1.3, 0, -.6, .5, .3, .9, Color("4c5230"))
			engeller.append([p + Vector2(0, .9).rotated(-aci), aci, Vector2(2.3, .35), 1.15])
			for sx in [-2.15, 2.15]: engeller.append([p + Vector2(sx, 0).rotated(-aci), aci + PI / 2, Vector2(1.0, .35), 1.15])
		"duvar":
			if vadi:
				b.koni(-1.0, -.1, 0, .85, 1.3, Color("8a7558"), 6, Color("a18a68"))
				b.koni(.0, -.1, .08, .9, 1.15, Color("77634a"), 6, Color("93805f"))
				b.koni(1.0, -.1, -.05, .8, 1.25, Color("96805f"), 5, Color("ad956f"))
			else:
				b.kutu(0, 0, 0, 3.0, .95, .55, Color("a29a8c"), .85)
				b.kutu(0, .95, 0, 3.0, .08, .4, Color("c6bfae"))
				for i in 6: b.kutu(-1.25 + i * .5, .25 + (i % 3) * .2, .29, .12, .1, .02, Color("4a4035"))
				_torbalar(b, Vector2(.4, -.05), 3, 0.0, 1.03, 1)
			engeller.append([p, aci, Vector2(1.6, .4), 1.2])
		"cadir":
			b.koni(0, 0, 0, 2.3, 2.1, Color("5f6340") if vadi else Color("7a7266"), 4, Color("80825a") if vadi else Color("9a9284"))
			b.kutu(.1, 0, 1.55, .9, 1.1, .1, Color("20190f"), .4)
			engeller.append([p, aci, Vector2(1.5, 1.5), 2.1])
		"kule":
			for dx in [-.9, .9]:
				for dz in [-.9, .9]: Esya.sil(b, Vector3(dx * 1.2, 0, dz * 1.2), Vector3(dx, KULE_Y - .1, dz), .11, .09, Color("5a4630"), 5)
			b.kutu(0, KULE_Y - .15, 0, 2.5, .15, 2.5, Color("6a5338"))
			_torbalar(b, Vector2(0, 1.05), 4, 0.0, KULE_Y, 2)
			for dx in [-1.1, 1.1]:
				for dz in [-1.1, 1.1]: Esya.sil(b, Vector3(dx, KULE_Y, dz), Vector3(dx, KULE_Y + 2.2, dz), .06, .06, Color("5a4630"), 5)
			b.koni(0, KULE_Y + 2.2, 0, 1.9, .6, Color("4f5436"), 4)
	s._dekor(b.bitir(), p, aci)

func _torbalar(b, p: Vector2, n: int, aci: float, y := 0.0, kat_say := 3) -> void:
	var d := Vector2(cos(aci), -sin(aci))
	for kat in kat_say:
		for i in n - kat % 2:
			var o := (i - (n - 1) / 2.0 + (kat % 2) * .5) * .62
			b.kutu(p.x + d.x * o, y + kat * .3, p.y + d.y * o, .6, .3, .55, Color("b7a273") if (i + kat) % 2 else Color("9d885e"), .82, aci)

## Ateş edenle hedef arasında, hedefin hemen dibinde siper var mı? Yandan dolaşınca siper korumaz.
func kapali(p: Vector2, tehdit: Vector2) -> bool:
	for k in engeller:
		if p.distance_squared_to(k[0]) > 16.0: continue
		var u: Vector2 = (p - k[0]).rotated(k[1])
		var v: Vector2 = Vector2(clampf(u.x, -k[2].x, k[2].x), 0) - u
		if v.length() < 1.9 and v.length() > .01 and v.normalized().dot(((tehdit - k[0]).rotated(k[1]) - u).normalized()) > .45: return true
	return false

# --- Dünya -------------------------------------------------------------------

func zemin(b) -> void: _harita.zemin(b)
func manzara(ekle: Callable, gece: bool) -> void: _harita.manzara(ekle, gece)

## Mağaranın içi: girişten elebaşının odasına üç oda. Haritanın uzağında kurulur, tavanı açıktır.
func _magara_ici() -> void:
	_harita.magara_ici()
	for h in range(3, 6):
		for x in [-3.4, 3.4]:
			_siper_koy(Vector2(x, HATLAR[h]))
			_siper_koy(Vector2(x, SIPER[h]))
		var n: int = IC_SAYI[h - 3]
		for i in n:
			var d := _dusman(Vector2(-5.0 + 10.0 * (i + .5) / n, HATLAR[h] - (1.2 if i % 2 else 2.2)))
			d.hat = h
			dusman.append(d)
	var bas := _dusman(Vector2(0, -255.0))
	bas.hat = 5
	bas.can = 200.0
	bas.elebasi = true
	dusman.append(bas)
	s.toplam += IC_SAYI[0] + IC_SAYI[1] + IC_SAYI[2] + 1

func _lamba(p: Vector3, renk: Color, guc: float, menzil: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = renk
	l.light_energy = guc
	l.omni_range = menzil
	s.add_child(l)
	return l

## Dışarıdakiler nöbete kalır, en sağlam komandolar iki tim olup içeri geçer.
func _ice_gir() -> void:
	var n := mini(IC_EKIP, _iceri_sayi)
	s.ekipler.clear()
	ic = true
	hat = 3
	ileri = false
	evre = "pusu"
	kamera_atla = true
	for b in bombalar: b.dugum.queue_free()
	bombalar.clear()
	for o in s.get_children():
		if o is WorldEnvironment:
			o.environment.ambient_light_energy *= .55
			o.environment.fog_enabled = false
	if s.gunes != null: s.gunes.light_energy = .12
	for h in [3, 4, 5]: _lamba(Vector3(-5.0 if h % 2 else 5.0, 3.0, HATLAR[h] - 1.0), Color("ffb060"), 2.2, 11.0)
	_fener = _lamba(Vector3(0, 3.5, SIPER[3] - 2.0), Color("dfe8ff"), 1.6, 12.0)
	_fisek = _lamba(Vector3(0, 4.5, HATLAR[3] + 3.0), Color("ff6a4a"), 0.0, 20.0)
	var kalan := n
	while kalan > 0:
		var e: Dictionary = s._ekip_kur("komando", mini(6, kalan), Vector2(0, -197.0))
		_siper(e, Vector2.ZERO)
		kalan -= e.u.size()
	s.soyle("Mağaranın içi karanlık. Aydınlatma fişeği ve flaş kullan, oda oda ilerle.", 6)

# --- Adım --------------------------------------------------------------------

func arac_adimi(a: Dictionary, dt: float) -> void:
	if a.hava:
		if a == _heli: _heli_ucus(a, dt)
		return
	s._surus(a, 0.0 if evre == "yol" and s.asama == "son" else 2.6, dt)      # yürüyenlerle aynı hızda
	if a.get("destek_timi", false) and not a.indi and a.yol.is_empty(): _indir(a)

func adim(dt: float) -> void:
	if s.asama == "son": return
	if not _saldiri.is_empty(): _saldiri_adim(dt)
	_tutsun(dt)
	match evre:
		"yol":
			_yol_sn += dt
			for e in s.ekipler: _duzen_al(e)
			if _yol_sn > 1.0 and (_konvoy.is_empty() or _konvoy.all(func(a): return a.yol.is_empty()) or _yol_sn > 14.0): _temas()
		"yuruyus":
			_yuruyus(dt)
		"sizma":
			heli_sn = 0.0
			_sizma(dt)
		_: _catisma(dt)

## Yanan enkaz ve ocaklar tüter.
func _tutsun(dt: float) -> void:
	_tut_sn -= dt
	if _tut_sn > 0: return
	_tut_sn = .28
	for p in _harita.duman:
		if (p.z < -150.0) == ic: s.efekt.at("duman", p, Vector3(randf_range(-.2, .5), randf_range(1.0, 1.6), randf_range(-.2, .2)), randf_range(2.5, 4.0), .35, 1.8 if ic else 2.6, Color(.2, .18, .16, .4), 0, .02, .3, .2)

func _araclar_vardi() -> bool:
	return s.araclar.all(func(a): return a.hava or a.yol.is_empty())

## Zırhlının arkasında yürüyüş: kalkanlı aracın önünde, ötekiler arkasında iki sıra. Aracı olmayan tim öncüdür.
func _duzen_al(e: Dictionary, hemen := false) -> void:
	var a = e.kaynak
	var onde := 0.0
	if a == null:
		var z := 1e9
		for o in _konvoy: z = minf(z, o.p.y)
		onde = minf(z, 60.0) - 8.0
	for i in e.u.size():
		var u: Dictionary = e.u[i]
		if u.yere: continue
		var q: Vector2
		if a == null:
			# Ok düzeni: kalkanlı uçta, ötekiler iki yana açılır.
			var k: int = (i + 1) / 2
			q = Vector2((k * 1.4) * (1.0 if i % 2 else -1.0), onde + k * 1.1)
		else:
			var o: Vector2 = s._olcu(a.tip)
			if i == 0: q = a.p + Vector2(0, -o.y * .5 - 1.0)
			else: q = a.p + Vector2(-.65 if i % 2 else .65, o.y * .5 + .7 + ((i - 1) / 2) * .95)
		u.kalkanli = i == 0
		u.siper = false
		if hemen:
			u.p = q
			u.yon = 0.0
		u.yol = []
		s.izlet(u, q, 0.0)
		if u.p.distance_to(q) >= 2.2: u.yol = [q]

func _temas() -> void:
	evre = "pusu"      # çatışma: duruş ve bomba kuralları konvoyunkiyle aynı
	s.baslat()
	for e in s.ekipler:
		for u in e.u: u.erase("izle")
		_siper(e, Vector2.ZERO)
	s.soyle("Temas! Bir time dokun, sonra gideceği yeri göster.", 6)
	Ses.siren()
	Ses.gurultu("silah", .5, .3, .9)

func _indir(a: Dictionary) -> void:
	a.indi = true
	var n: int = mini(6, Oyun.veri.koltuk[a.tip])
	if n > 0: _siper(s._ekip_kur("komando", n, a.p + Vector2(1.8, 0), a), a.p)

## Siperin güneyinde iki sıra; kalkanlı önde.
func _dizi(e: Dictionary, c: Vector2) -> Array:
	var l := []
	for i in e.u.size():
		var q := c + Vector2((i % 3 - 1) * .95, .95 + (i / 3) * 1.05)
		if i == 0: q = c + Vector2(-.3, .75)
		l.append(Vector2(clampf(q.x, -12.8, 12.8), q.y))
	return l

## Timin bu hattaki varsayılan siperi: baskıda ileri mevzi.
func _yuva(e: Dictionary) -> Vector2:
	var no: int = maxi(0, s.ekipler.find(e))
	var i: int = [1, 2, 0, 3][no % 4]
	var sira := (no / 4) * 2.6
	if ileri:
		var a: Array = ARA_SIPER[i]
		return Vector2(a[0], (SIPER[hat] + HATLAR[hat]) * .5 + 1.0 + a[1] + sira)
	return Vector2(DOST_SIPER[i][0], SIPER[hat] + DOST_SIPER[i][1] + sira)

func _siper(e: Dictionary, _merkez: Vector2) -> void:
	if ic:
		var no: int = s.ekipler.find(e)
		for i in e.u.size():
			var u: Dictionary = e.u[i]
			if u.yere: continue
			u.siper = not ileri
			u.yol = [Vector2([-3.0, 3.0, 0.0][no % 3] + (i % 3 - 1) * 1.1, (HATLAR[hat] + 6.0 if ileri else SIPER[hat] + .8) + (i / 3) * 1.1 + (no / 2) * 2.3)]
		return
	var l := _dizi(e, _yuva(e))
	for i in e.u.size():
		var u: Dictionary = e.u[i]
		if u.yere: continue
		u.kalkanli = i == 0
		u.siper = true
		u.yol = [l[i]]

# --- İlerleme ----------------------------------------------------------------

func ilerle(nasil: String) -> void:
	if not sec_yol or evre != "pusu": return
	sec_yol = false
	secili = null
	tarz = nasil
	hat += 1
	ileri = false
	evre = "yuruyus"
	_yol_sn = 0.0
	if tarz == "zirhli":
		for a in _konvoy + s.araclar.filter(func(a): return a.get("destek_timi", false)):
			a.yol = [Vector2(a.p.x, SIPER[hat] + 10.0 + maxf(0.0, a.p.y - SIPER[hat - 1] - 8.0) * .6)]
		s.soyle("Kalkanlılar önde, tim zırhlıların arkasında ilerliyor.", 4)
	else:
		for no in s.ekipler.size():
			var e: Dictionary = s.ekipler[no]
			var l := _dizi(e, _yuva(e))
			var yan_: float = -1.0 if _yuva(e).x < 0 else 1.0
			e.bekle = 4.5 if tarz == "sicrama" and no % 2 else 0.0
			for i in e.u.size():
				var u: Dictionary = e.u[i]
				if u.yere: continue
				u.siper = false
				u.kalkanli = i == 0
				if tarz == "kanat":      # harita kenarından tek kol
					e.plan_u = true
					u.plan = [Vector2(yan_ * 12.4, u.p.y - 3.0 + i * 1.0), Vector2(yan_ * 12.4, SIPER[hat] + 3.0 + i * 1.0), l[i]]
				else:                    # sıçramayla: yarısı koşar, yarısı korur
					var a: Array = ARA_SIPER[[1, 2, 0, 3][no % 4]]
					u.plan = [Vector2(a[0] + (i % 3 - 1) * .9, (SIPER[hat - 1] + SIPER[hat]) * .5 + 1.0 + (i / 3)), l[i]]
				u.yol = [] if e.bekle > 0 else u.plan
		s.soyle("Tim kenarlardan dolanıyor." if tarz == "kanat" else "Sıçramalı ilerleme: bir grup koşarken öteki ateşle koruyor.", 4)
	Ses.telsiz()

func _yuruyus(dt: float) -> void:
	_yol_sn += dt
	var vardi := true
	if tarz == "zirhli":
		for e in s.ekipler: _duzen_al(e)
		vardi = _araclar_vardi()
	else:
		for e in s.ekipler:
			if e.get("bekle", 0.0) > 0:
				e.bekle -= dt
				vardi = false
				if e.bekle <= 0:
					for u in e.u: if not u.yere and u.has("plan"): u.yol = u.plan.duplicate()
			for u in e.u: if not u.yere and not u.yol.is_empty(): vardi = false
	_catisma(dt)
	if s.asama != "son" and (_yol_sn > 24.0 or _yol_sn > 2.0 and vardi):
		evre = "pusu"
		_temas_sn = 0.0
		for e in s.ekipler:
			for u in e.u:
				u.erase("izle")
				u.erase("plan")
			e.erase("bekle")
			_siper(e, Vector2.ZERO)
		s.soyle("%d. hatta temas. Siper al!" % (hat + 1), 3)

# --- Tim yönlendirme ---------------------------------------------------------

## Ekranda dokunulan noktanın yerdeki karşılığı.
func _yerde(p: Vector2, nok: Callable) -> Vector2:
	var en := Vector2.ZERO
	var m := 1e12
	var c := odak_noktasi()
	for adim_ in [2.0, .4]:
		var merkez := c if adim_ > 1.0 else en
		var yx := 20.0 if adim_ > 1.0 else 2.0
		var yz := 40.0 if adim_ > 1.0 else 2.0
		for i in int(yx * 2 / adim_) + 1:
			for j in int(yz * 2 / adim_) + 1:
				var q := merkez + Vector2(-yx + i * adim_, -yz + j * adim_)
				var d: float = nok.call(q, 0.0).distance_squared_to(p)
				if d < m:
					m = d
					en = q
	return en

func dokun(p: Vector2, nok: Callable) -> bool:
	var en = null
	var m := 34.0
	for d in canli():
		var u: float = nok.call(d.p, KULE_Y + 1.0 if d.get("tip", "") == "nisanci" else 1.0).distance_to(p)
		if u < m:
			m = u
			en = d
	var tim = null
	for e in s.ekipler:
		for u in e.u:
			if u.yere: continue
			var x: float = nok.call(u.p, 1.0).distance_to(p)
			if x < m:
				m = x
				tim = e
	if tim != null:
		secili = null if secili != null and is_same(secili, tim) else tim
		s.soyle("Tim seçildi: gideceği yere dokun. Siperin arkasına ya da yana yolla." if secili != null else "Seçim bırakıldı.", 3)
		return true
	if en != null:
		odak = en
		s.soyle("Ateş işaretlenen düşmana.", 2)
		return true
	if evre != "pusu": return false
	if secili == null:
		s.soyle("Önce bir timin üstüne dokun.", 2)
		return false
	gonder(secili, _yerde(p, nok))
	return true

## Seçili timi istenen yere yollar; yakında siper varsa arkasına dizer.
func gonder(e: Dictionary, q: Vector2) -> void:
	if ic: q = Vector2(clampf(q.x, -5.0, 5.0), clampf(q.y, HATLAR[hat] + 3.0, SIPER[hat] + 6.0))
	else: q = Vector2(clampf(q.x, -12.8, 12.8), clampf(q.y, HATLAR[hat] + 2.5, SIPER[hat] + 26.0))
	var siperde := false
	var m := 2.8
	for k in engeller:
		var d: float = q.distance_to(k[0])
		if d < m and k[3] < 1.75:
			m = d
			q = k[0]
			siperde = true
	var l := _dizi(e, q if siperde else q - Vector2(0, 1.4))
	for i in e.u.size():
		var u: Dictionary = e.u[i]
		if u.yere: continue
		u.siper = siperde
		u.yol = [l[i]]
	e.emir = 15.0
	s.soyle("Tim siperin arkasına geçiyor." if siperde else "Tim gösterilen yere gidiyor.", 2)
	Ses.tik()

func canli() -> Array: return dusman.filter(func(d): return d.can > 0 and d.hat == hat)

func _catisma(dt: float) -> void:
	pusu_sn += dt
	_destek_bek = maxf(0, _destek_bek - dt)
	_sis_bek = maxf(0, _sis_bek - dt)
	_ucak_bek = maxf(0, _ucak_bek - dt)
	sis_sn = maxf(0, sis_sn - dt)
	flas_sn = maxf(0, flas_sn - dt)
	fisek_sn = maxf(0, fisek_sn - dt)
	if ic: _ic_adim(dt)
	else:
		if heli_sn > 0: _heli_ates(dt)
		_bombala(dt)
		_arac_atesi(dt)
	if evre == "pusu": _temas_sn += dt
	if hat == 1 and not _yan_geldi and evre == "pusu" and canli().size() <= 5: _yandan()
	var dostlar := korumalar()
	for u in dostlar:
		u.at_bek = u.get("at_bek", randf_range(.3, 1.2)) - dt
		if u.at_bek <= 0 or not u.has("hed") or u.hed == null or u.hed.can <= 0: u.hed = _gorulen(u.p, MENZIL)
		var h = u.hed
		if h == null:
			u.hd = 99.0
			continue
		if not ates_edebilir(u, h):
			u.hd = u.p.distance_to(h.p)
			if u.yol.is_empty(): u.yon = atan2(u.p.x - h.p.x, u.p.y - h.p.y)
			continue
		u.hd = u.p.distance_to(h.p)
		var f: Vector2 = h.p - u.p
		if u.yol.is_empty(): u.yon = atan2(-f.x, -f.y)
		if u.at_bek > 0 or not u.yol.is_empty() and not yuruyerek_atar(): continue
		u.at_bek = randf_range(.8, 1.5) * (.75 if ileri else 1.0)
		var kulede: bool = h.get("tip", "") == "nisanci"
		var h_ := {"acik": true, "son": h.p, "yuk": 0.0} if kulede else _hat(u.p, h.p)
		if not h_.acik:
			u.hed = null
			continue
		u.ates_an = s._zaman
		if kulede: s.efekt.mermi_izi(s.efekt.v3(u.p, s.yer_y(u.p) + 1.3), Vector3(h.p.x, s.yer_y(h.p) + KULE_Y + .9, h.p.y), false)
		else: _mermi(u.p, h.p + Vector2(randf_range(-.4, .4), randf_range(-.4, .4)), h_, false)
		# İçeride karanlık isabeti düşürür; fişek aydınlatır, flaş düşmanı açıkta bırakır.
		var gor := 1.0 if not ic else (1.6 if flas_sn > 0 else 1.0 if fisek_sn > 0 else .6)
		var ort := .6 if kulede else (.4 if kapali(h.p, u.p) else 1.15)
		if not u.yol.is_empty(): gor *= .5      # yürürken isabet yarıya iner
		if randf() < .2 * clampf(1.3 - u.hd / MENZIL, .35, 1.0) * (1.6 if h == odak else 1.0) * gor * ort: _vuruldu(h, 34.0)
	for d in canli(): _dusman_adim(d, dostlar, dt)
	if not ic and evre == "pusu": _bos_tim(dt)
	_bitis_bak()

## Bu görevli şimdi ateş edebilir mi (Karayel: yalnız öndeki manga).
func ates_edebilir(_u: Dictionary, _d: Dictionary) -> bool: return true

## Uzun süre hiç hedef göremeyen tim beklemez, en yakın düşmanın yanına sokulur.
func _bos_tim(dt: float) -> void:
	for e in s.ekipler:
		e.emir = maxf(0.0, e.get("emir", 0.0) - dt)
		var ayakta: Array = e.u.filter(func(u): return not u.yere)
		var bos: bool = not ayakta.is_empty() and ayakta.all(func(u): return u.yol.is_empty() and u.get("hed") == null)
		e.bos = e.get("bos", 0.0) + dt if bos and e.emir <= 0 and not canli().is_empty() else 0.0
		if e.bos < 6.0: continue
		e.bos = 0.0
		var d: Dictionary = canli()[0]
		for o in canli(): if o.p.distance_to(ayakta[0].p) < d.p.distance_to(ayakta[0].p): d = o
		var q: Vector2 = d.p + Vector2(4.0 if ayakta[0].p.x > d.p.x else -4.0, 7.0)
		var l := _dizi(e, Vector2(clampf(q.x, -12.0, 12.0), q.y))
		for i in e.u.size():
			if e.u[i].yere: continue
			e.u[i].siper = false
			e.u[i].yol = [l[i]]

## Dağdaki komandolar yürürken de ateş eder.
func yuruyerek_atar() -> bool: return false

func _vuruldu(d: Dictionary, g: float) -> void:
	_dusman_vur(d, g)
	# Vurulan tüfekli başka siperin arkasına kaçar.
	if d.can > 0 and d.get("tip", "") == "" and not ic and randf() < .45: _yer_degis(d)

func _yer_degis(d: Dictionary) -> void:
	if d.hat > 2 or not d.yol.is_empty(): return
	var bos: Array = _noktalar[d.hat].filter(func(q): return q.distance_to(d.p) > 2.0 and q.distance_to(d.p) < 11.0 and not canli().any(func(o): return o != d and o.p.distance_to(q) < .9))
	if not bos.is_empty(): d.yol = [bos.pick_random()]

## Tüfekli siperde bekler, sarılırsa yer değiştirir; makineli tarar; nişancı kuleden vurur; hücumcu üstüne koşar.
func _dusman_adim(d: Dictionary, dostlar: Array, dt: float) -> void:
	s._yuru(d, 3.6, dt)
	if flas_sn > 0: return      # flaşta kimse nişan alamaz
	var tip: String = d.get("tip", "")
	d.bek -= dt
	var menzil := 46.0 if tip == "nisanci" else MENZIL
	var en = null
	var m := menzil
	for u in dostlar:
		var x: float = d.p.distance_to(u.p)
		if x < m + (randf() * 6.0 if en != null else 0.0) and (tip == "nisanci" or _hat(d.p, u.p).acik):
			m = x
			en = u
	if tip == "hucum" and evre == "pusu" and _temas_sn > 9.0 and d.yol.is_empty() and not dostlar.is_empty():
		var h: Dictionary = dostlar[0]
		for u in dostlar: if d.p.distance_to(u.p) < d.p.distance_to(h.p): h = u
		if d.p.distance_to(h.p) > 9.0: d.yol = [d.p.move_toward(h.p, mini(7.0, d.p.distance_to(h.p) - 8.0))]
	if en == null: return
	var f: Vector2 = en.p - d.p
	if d.yol.is_empty(): d.yon = atan2(-f.x, -f.y)
	if d.bek > 0 or not d.yol.is_empty(): return
	d.bek = randf_range(.3, .55) if tip == "mg" else randf_range(3.5, 5.0) if tip == "nisanci" else randf_range(1.2, 2.4)
	d.ates_an = s._zaman
	if tip == "nisanci": s.efekt.mermi_izi(Vector3(d.p.x, s.yer_y(d.p) + KULE_Y + 1.2, d.p.y), s.efekt.v3(en.p, s.yer_y(en.p) + 1.0), true)
	else: _mermi(d.p, en.p + Vector2(randf_range(-.5, .5), randf_range(-.5, .5)), _hat(d.p, en.p), true)
	var sansi := .055 if tip == "mg" else .4 if tip == "nisanci" else .16
	var sarildi: bool = not kapali(en.p, d.p)
	if not sarildi: sansi *= .75 if tip == "nisanci" else .45
	if not ic and tip == "" and not kapali(d.p, en.p) and randf() < .3: _yer_degis(d)
	if randf() < sansi * (.35 if sis_sn > 0 else 1.0) * (1.25 if ic else 1.0): _koruma_vur(en, 34.0)

func _ic_adim(dt: float) -> void:
	_fener.position.z = move_toward(_fener.position.z, SIPER[hat] - 3.0, 9.0 * dt)
	_fisek.position.z = HATLAR[hat] + 3.0
	_fisek.light_energy = 3.2 * minf(1.0, fisek_sn) * (.9 + .1 * sin(s._zaman * 23.0))
	if _eb.is_empty(): return
	_eb.t += dt
	var k: float = minf(1.0, _eb.t / 1.0)
	var p: Vector2 = _eb.bas.lerp(_eb.son, k)
	_eb.dugum.position = Vector3(p.x, 1.3 + sin(k * PI) * 2.2 - k * 1.1, p.y)
	if _eb.t < 1.2: return
	s._patla(_eb.son)
	for d in canli():
		if d.p.distance_to(_eb.son) < EB_R: _dusman_vur(d, 100.0)
	_eb.dugum.queue_free()
	_eb = {}

## Kalkanın arkasındaki az yara alır.
func _koruma_vur(u: Dictionary, g: float) -> void:
	super(u, g * .5 if u.get("kalkanli", false) else g)

func _bitis_bak() -> void:
	if korumalar().is_empty():
		s.neden = "Komando timi etkisiz kaldı."
		s._sonuc(false)
	elif s.saat >= s.limit:
		s.neden = "Harekât süresi doldu, hedef kaçtı."
		s._sonuc(false)

func _yandan() -> void:
	_yan_geldi = true
	for i in YAN_SAYI:
		var x := 14.0 if i % 2 else -14.0
		var d := _dusman(Vector2(x * 1.3, -22.0 - (i / 2) * 2.0))
		d.hat = 1
		d.yol = [Vector2(x * .8, -23.0 - (i / 2) * 2.0)]
		dusman.append(d)
	s.soyle("Yanlardan takviye geliyor!", 4)

func _bombala(dt: float) -> void:
	for b in bombalar:
		b.t += dt
		if b.t >= 1.6: _bomba_patla(b)
	bombalar = bombalar.filter(func(b): return b.t < 1.6)
	_bomba_bek -= dt
	if _bomba_bek > 0 or evre != "pusu": return
	_bomba_bek = BOMBA_ARA + 2.0
	var atan := canli().filter(func(d): return d.yol.is_empty())
	var hedef := korumalar().filter(func(u): return u.p.y < HATLAR[hat] + 26.0)
	if atan.is_empty() or hedef.is_empty(): return
	var d: Dictionary = atan.pick_random()
	var q: Vector2 = hedef.pick_random().p
	if sis_sn > 0: q += Vector2(randf_range(-5, 5), randf_range(-5, 5))
	var m := MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = .28
	k.height = .56
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2f3d24")
	k.material = mat
	m.mesh = k
	s.add_child(m)
	bombalar.append({"bas": d.p, "son": q, "t": 0.0, "dugum": m})
	s.soyle("BOMBA!", 1.5)

func _bomba_patla(b: Dictionary) -> void:
	b.dugum.queue_free()
	s._patla(b.son)
	for u in korumalar():
		if u.p.distance_to(b.son) < BOMBA_R and randf() < (.3 if u.get("siper", false) else .75): _koruma_vur(u, 55.0)

## Mağaraya / eve giriş: komandolar içeri dalar, silah sesleri kesilince hedef ele geçer.
func _sizma(dt: float) -> void:
	if yer == "magara":
		_sizma_sn += dt
		if _sizma_sn > 6.0 or _iceri.all(func(u): return u.yol.is_empty()): _ice_gir()
		return
	for u in _iceri.duplicate():
		if u.yol.is_empty():
			_iceri.erase(u)
			for e in s.ekipler: e.u.erase(u)
	if not _iceri.is_empty(): return
	_sizma_sn += dt
	if fmod(_sizma_sn, .5) < dt:
		var p := Vector2(randf_range(-1.2, 1.2), GIRIS_Z + .4)
		s.efekt.namlu(s.efekt.v3(p, 1.2), Vector3(0, 0, 1))
		s.efekt.toz(s.efekt.v3(p, 1.0), Vector3(0, .5, 1), 5, Color(.55, .5, .45, .7), 1.4)
		Ses.gurultu("silah", .45, .4, .8)
	if _sizma_sn >= SIZMA_SN:
		s.soyle("Hedef ele geçirildi.", 4)
		s._sonuc(true)

# --- Oyuncunun emirleri ------------------------------------------------------

func ileri_git() -> void:
	if evre != "pusu": return
	var kalan := canli().size() + (YAN_SAYI if hat == 1 and not _yan_geldi else 0)
	if kalan > 0: return s.soyle("Önce hattı temizle: %d silahlı kaldı." % kalan, 3)
	odak = null
	if hat == 5:
		s.soyle("Elebaşı etkisiz, karargâh ele geçirildi.", 4)
		s._sonuc(true)
		return
	if ic:
		hat += 1
		ileri = false
		flas_sn = 0.0
		fisek_sn = 0.0
		for e in s.ekipler: _siper(e, Vector2.ZERO)
		s.soyle("Oda temiz. Tim %s ilerliyor." % ("elebaşının odasına" if hat == 5 else "sonraki odaya"), 4)
		Ses.telsiz()
		return
	if hat == 2:
		evre = "sizma"
		heli_sn = 0.0
		var l := korumalar()
		l.sort_custom(func(a, b): return a.p.y < b.p.y)
		_iceri_sayi = l.size()
		_iceri = l.slice(0, 8)
		for i in _iceri.size():
			var u: Dictionary = _iceri[i]
			u.siper = false
			u.yol = [Vector2((i % 3 - 1) * 1.2, GIRIS_Z + 4.0 + i * .5), Vector2((i % 3 - 1) * .5, GIRIS_Z + .2)]
		s.soyle("Komandolar mağaraya giriyor!" if yer == "magara" else "Komandolar eve giriyor!", 4)
		Ses.telsiz()
		return
	sec_yol = true
	s.soyle("Nasıl ilerleyelim?", 4)

func durus() -> void:
	if evre != "pusu": return s.soyle("Şu an emir değişmez.")
	secili = null
	ileri = not ileri
	for e in s.ekipler: _siper(e, Vector2.ZERO)
	s.soyle("Baskı: hattın üstüne yürünüyor. Daha hızlı ama riskli." if ileri else "Siperlere dönülüyor.", 4)

func sis() -> void:
	if evre != "pusu" and evre != "yuruyus" or _sis_bek > 0: return s.soyle("Sis hazır değil.")
	sis_sn = SIS_SN
	_sis_bek = SIS_BEKLE
	for i in 70: s.efekt.at("duman", s.efekt.v3(Vector2(randf_range(-11, 11), (SIPER[hat] + HATLAR[hat]) * .5 + randf_range(-4, 4)), .8), s.efekt.rast(1.2) + Vector3(0, .5, 0), randf_range(6, SIS_SN), 2.0, 5.0, Color(.82, .84, .86, .42), 0, .05, .5, .3)
	Ses.gurultu("sis", .8, .2, .6)
	s.soyle("Sis perdesi: düşman iyi nişan alamıyor.", 3)

func destek() -> void:
	if evre != "pusu": return s.soyle("Henüz değil.")
	if destek_kalan <= 0: return s.soyle("Yedek tim kalmadı.")
	if _destek_bek > 0: return s.soyle("Yeni tim %d saniye sonra yola çıkabilir." % ceili(_destek_bek))
	destek_kalan -= 1
	_destek_bek = DESTEK_BEKLE
	s.takviye += 1
	if ic:
		var e: Dictionary = s._ekip_kur("komando", 6, Vector2(0, SIPER[hat] + 7.0))
		_siper(e, Vector2.ZERO)
		s.soyle("Girişteki yedek tim içeri girdi.", 3)
		Ses.telsiz()
		return
	var a := _arac(34, Vector2(0, 50), 0.0)
	s.araclar.append(a)
	karsila(a)
	s.soyle("Takviye komando timi Kirpi ile yolda.", 4)
	Ses.telsiz()

func karsila(a: Dictionary) -> void:
	a.pusu_arac = true
	if a.hava:
		if a.tip == UCAK:
			ucak_hak += 1
			a.dugum.queue_free()
			s.araclar.erase(a)
		elif _heli.is_empty() or heli_sn <= 0:
			_heli = a
			a.destek = true
			heli_sn = HELI_SN
		return
	var n: int = s.araclar.filter(func(o): return o.get("destek_timi", false)).size()
	var x := 9.5 if n % 2 else -9.5
	a.p = Vector2(x, SIPER[hat] + 34.0 + n * 3.0)
	a.hp = a.p
	a.onc = a.p
	a.ha = 0.0
	a.hz = 9.0
	a.dugum.position = Vector3(a.p.x, 0, a.p.y)
	a.dugum.rotation.y = 0.0
	a.destek_timi = true
	a.yol = [Vector2(x * .7, SIPER[hat] + 9.0 + (n / 2) * 8.0)]

func helikopter() -> void:
	if evre != "pusu": return s.soyle("Henüz değil.")
	if heli_hak <= 0: return s.soyle("Helikopter yakıt ikmaline döndü.")
	heli_hak -= 1
	heli_sn = HELI_SN
	s.takviye += 1
	_heli = _arac(14, Vector2(24, 40), 0.0)
	_heli.hava = true
	_heli.yuk = 12.0
	_heli.destek = true
	s.araclar.append(_heli)
	s.soyle("Askeri helikopter havada: kapı nişancısı hattı tarıyor.", 4)
	Ses.telsiz()

func _heli_ucus(a: Dictionary, dt: float) -> void:
	var t: float = s._zaman * .55
	var q := Vector2(cos(t) * 15.0, (SIPER[hat] + HATLAR[hat]) * .5 + sin(t) * 14.0) if heli_sn > 0 else Vector2(40, -110)
	var f: Vector2 = q - a.p
	a.p += f.limit_length(16.0 * dt)
	if f.length() > .2: a.ha = lerp_angle(a.ha, atan2(-f.x, -f.y), minf(1, dt * 3))

## F-16: işaretli düşmana, yoksa en kalabalık yere bomba bırakır. Yakında dost varsa bırakmaz.
func ucak_saldir() -> void:
	if evre != "pusu" and evre != "yuruyus": return s.soyle("F-16 şu an kullanılamaz.")
	if ucak_hak <= 0: return s.soyle("F-16 üsse döndü, mühimmat bitti.")
	if not _saldiri.is_empty() or _ucak_bek > 0: return s.soyle("F-16 yeni tur için dönüyor: %d sn." % ceili(_ucak_bek))
	var l := canli()
	# Dostlara yakın düşmana bırakılmaz; en kalabalık güvenli nokta seçilir.
	var guvenli := l.filter(func(d): return not korumalar().any(func(u): return u.p.distance_to(d.p) < UCAK_EMNIYET))
	if guvenli.is_empty(): return s.soyle("Hedef yok." if l.is_empty() else "Dost unsur çok yakın: F-16 bırakamaz. Siperlere çekil.", 4)
	var hedef: Dictionary = odak if odak != null and guvenli.has(odak) else {}
	if hedef.is_empty():
		var en := -1
		for d in guvenli:
			var n: int = l.filter(func(o): return o.p.distance_to(d.p) < UCAK_R).size()
			if n > en:
				en = n
				hedef = d
	var p: Vector2 = hedef.p
	ucak_hak -= 1
	_ucak_bek = UCAK_BEKLE
	s.takviye += 1
	var m: MeshInstance3D = s._dekor(Modeller.arac(UCAK), p - UCAK_YON * 60.0, atan2(-UCAK_YON.x, -UCAK_YON.y))
	m.position.y = 12.0
	m.scale = Vector3.ONE * .6      # hedefi ve bombayı kapatmasın
	_saldiri = {"p": p, "t": 0.0, "dugum": m, "patladi": false, "bombalar": []}
	s.soyle("F-16 alçak uçuşla geliyor!", 3)
	Ses.gurultu("motor", 1.0, 1.6, 1.0)
	Ses.telsiz()

func _parlak(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if c.a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _parca(ag: Mesh, c: Color, p: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ag
	m.material_override = _parlak(c)
	m.position = p
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(m)
	return m

## Uzaktan seçilen iri bomba: gövde, sivri burun, kırmızı kuşak, dört kanatçık. Burnu -Z.
func _bomba_dugum() -> Node3D:
	var k := Node3D.new()
	var parca := func(ag: Mesh, c: Color, z: float, yatik: bool):
		var m := MeshInstance3D.new()
		m.mesh = ag
		m.material_override = _parlak(c)
		m.position.z = z
		if yatik: m.rotation.x = -PI / 2
		k.add_child(m)
	var govde := CylinderMesh.new()
	govde.top_radius = .42
	govde.bottom_radius = .42
	govde.height = 2.2
	parca.call(govde, Color("2c3324"), 0.0, true)
	var burun := CylinderMesh.new()
	burun.top_radius = 0.0
	burun.bottom_radius = .42
	burun.height = .9
	parca.call(burun, Color("ffd23a"), -1.55, true)
	var kusak := CylinderMesh.new()
	kusak.top_radius = .45
	kusak.bottom_radius = .45
	kusak.height = .25
	parca.call(kusak, Color("e23b2a"), -.75, true)
	for yatay in [true, false]:
		var kanat := BoxMesh.new()
		kanat.size = Vector3(1.5, .08, .6) if yatay else Vector3(.08, 1.5, .6)
		parca.call(kanat, Color("1d2218"), 1.15, false)
	s.add_child(k)
	return k

## Uçak güneybatıdan girip hedeften önce iki bomba bırakır ve tırmanarak çıkar; bombalar ardından tek başına düşer.
func _saldiri_adim(dt: float) -> void:
	_saldiri.t += dt
	var t: float = _saldiri.t
	var m: MeshInstance3D = _saldiri.dugum
	var p: Vector2 = _saldiri.p
	var yer_: Vector2 = p + UCAK_YON * (t - 1.5) * 40.0
	var y: float = 12.0 + maxf(0.0, t - 1.6) * 9.0
	m.position = Vector3(yer_.x, y, yer_.y)
	m.rotation = Vector3(.25 if t > 1.7 else 0.0, m.rotation.y, clampf((t - 1.7) * 1.4, 0.0, .8))
	var geri := Vector2(-UCAK_YON.x, -UCAK_YON.y)
	for yanc in [-.5, .5]:
		var egz: Vector2 = yer_ + geri * 4.6 + Vector2(-geri.y, geri.x) * yanc
		s.efekt.at("duman", Vector3(egz.x, y, egz.y), Vector3(0, .2, 0), .9, .45, 1.5, Color(.93, .95, .98, .55), 0, 0, 0, 0)
	s.efekt.at("duman", Vector3(yer_.x + geri.x * 4.5, y, yer_.y + geri.y * 4.5), Vector3.ZERO, .12, .9, .5, Color(1.0, .6, .2, .9), 0, 0, 0, 0)
	if t >= .7 and _saldiri.bombalar.is_empty() and not _saldiri.patladi:
		for yanc in [-1.6, 1.6]:
			var n := _bomba_dugum()
			n.rotation.y = m.rotation.y
			_saldiri.bombalar.append({"dugum": n, "bas": yer_ + Vector2(-geri.y, geri.x) * yanc, "son": p + Vector2(-geri.y, geri.x) * yanc * .7, "y": y - 1.0})
	if not _saldiri.patladi:
		for b in _saldiri.bombalar:
			var k: float = clampf((t - .7) / 1.7, 0.0, 1.0)
			var q: Vector2 = b.bas.lerp(b.son, k)
			var by: float = b.y * (1.0 - k * k) + .3
			b.dugum.position = Vector3(q.x, by, q.y)
			b.dugum.rotation.x = -1.0 * k
			s.efekt.at("duman", Vector3(q.x + geri.x * 1.6, by, q.y + geri.y * 1.6), Vector3.ZERO, .55, .3, .7, Color(.96, .96, .96, .7), 0, 0, 0, 0)
		if t >= 2.4:
			_saldiri.patladi = true
			for b in _saldiri.bombalar: b.dugum.queue_free()
			_saldiri.bombalar = []
			_vur(p)
	if t > 3.8:
		m.queue_free()
		_saldiri = {}

## Ateş topu, şok halkası, savrulan parçalar ve kalıcı krater.
func _patlama_goster(p: Vector2) -> void:
	for k in [[Color(1.0, .45, .08, .9), 6.5, .9], [Color(1.0, .85, .3, .95), 4.2, .55], [Color(1, 1, .9, 1.0), 2.4, .25]]:
		var kure := SphereMesh.new()
		kure.radius = 1.0
		kure.height = 2.0
		var m := _parca(kure, k[0], Vector3(p.x, 1.0, p.y))
		m.scale = Vector3.ONE * .4
		var tw: Tween = s.create_tween().set_parallel()
		tw.tween_property(m, "scale", Vector3.ONE * k[1], k[2]).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(m.material_override, "albedo_color:a", 0.0, k[2])
		tw.chain().tween_callback(m.queue_free)
	var halka := TorusMesh.new()
	halka.inner_radius = .85
	halka.outer_radius = 1.0
	var h := _parca(halka, Color(1.0, .95, .8, .85), Vector3(p.x, .3, p.y))
	var th: Tween = s.create_tween().set_parallel()
	th.tween_property(h, "scale", Vector3(UCAK_R + 3.0, 1.0, UCAK_R + 3.0), .6).set_ease(Tween.EASE_OUT)
	th.tween_property(h.material_override, "albedo_color:a", 0.0, .6)
	th.chain().tween_callback(h.queue_free)
	for i in 26:
		var kutu := BoxMesh.new()
		kutu.size = Vector3.ONE * randf_range(.15, .5)
		var d := _parca(kutu, [Color("3a2c1c"), Color("7a6040"), Color("1c1a17")][i % 3], Vector3(p.x, .5, p.y))
		var son := Vector3(p.x + randf_range(-7, 7), .1, p.y + randf_range(-7, 7))
		var tw: Tween = s.create_tween()
		tw.tween_property(d, "position", (d.position + son) * .5 + Vector3(0, randf_range(2.0, 6.0), 0), .35).set_ease(Tween.EASE_OUT)
		tw.tween_property(d, "position", son, .4).set_ease(Tween.EASE_IN)
		tw.tween_interval(1.5)
		tw.tween_callback(d.queue_free)
	var b := Modeller.Kurucu.new()
	b.koni(0, -.01, 0, 3.4, .05, Color("4a3a28"), 13, Color("4a3a28"))
	b.koni(0, .0, 0, 2.2, .09, Color("1d1710"), 11, Color("17120c"))
	for i in 14: b.koni(cos(i * .45) * 3.0, -.03, sin(i * .45) * 3.0, .3, .35, Color("8a7450"), 5)
	s._dekor(b.bitir(), p, randf() * TAU)

func _vur(p: Vector2) -> void:
	_patlama_goster(p)
	for i in 5: s._patla(p + Vector2(randf_range(-2.8, 2.8), randf_range(-2.0, 2.0)))
	s.son_patlama_r = 90.0
	for i in 46: s.efekt.at("duman", s.efekt.v3(p + Vector2(randf_range(-3, 3), randf_range(-3, 3)), .6), s.efekt.rast(3.0) + Vector3(0, 3.0, 0), randf_range(1.5, 4.0), 1.5, 5.5, Color(.2, .18, .15, .65) if i % 3 else Color(1.0, .55, .15, .85), 0, .05, .3, .2)
	Ses.gurultu("silah", 1.0, .35, 1.0)
	for d in canli():
		if d.p.distance_to(p) < UCAK_R: _dusman_vur(d, 999.0)
	for u in korumalar():
		if u.p.distance_to(p) < UCAK_R + 2.0: _koruma_vur(u, 70.0)
	for c in siviller:
		if c.can > 0 and c.p.distance_to(p) < UCAK_R + 3.0:
			c.can = 0.0
			s.sivil_yarali += 1
			s.soyle("Sivil yaralandı! Meskûn mahalde hava saldırısı tehlikeli.", 5)

func flas() -> void:
	if evre != "pusu" or flas_hak <= 0 or flas_sn > 0: return s.soyle("Flaş hazır değil.")
	flas_hak -= 1
	flas_sn = FLAS_SN
	var p := Vector2(0, HATLAR[hat] + 1.0)
	var l := _lamba(Vector3(p.x, 2.5, p.y), Color.WHITE, 14.0, 18.0)
	s.create_tween().tween_property(l, "light_energy", 0.0, .8)
	s.create_tween().tween_callback(l.queue_free).set_delay(1.0)
	s.efekt.toz(s.efekt.v3(p, 1.0), Vector3(0, 1, 0), 10, Color(1, 1, .92, .9), 1.6)
	Ses.gurultu("silah", .9, 1.8, 1.0)
	s.soyle("Flaş! Düşman kör, şimdi ilerle ya da ateş et.", 3)

func el_bombasi() -> void:
	if evre != "pusu" or eb_hak <= 0 or not _eb.is_empty(): return s.soyle("El bombası hazır değil.")
	var l := canli()
	if l.is_empty(): return s.soyle("Hedef yok.")
	var hedef: Dictionary = odak if odak != null and odak.can > 0 else {}
	if hedef.is_empty():
		var en := -1
		for d in l:
			var n: int = l.filter(func(o): return o.p.distance_to(d.p) < EB_R).size()
			if n > en:
				en = n
				hedef = d
	var p: Vector2 = hedef.p
	if korumalar().any(func(u): return u.p.distance_to(p) < EB_R + 1.5): return s.soyle("Dost unsur çok yakın: bomba atılamaz.", 3)
	var bas: Vector2 = korumalar()[0].p
	for u in korumalar(): if u.p.distance_to(p) < bas.distance_to(p): bas = u.p
	eb_hak -= 1
	var m := MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = .2
	k.height = .4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("9ad06a")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	k.material = mat
	m.mesh = k
	s.add_child(m)
	_eb = {"bas": bas, "son": p, "t": 0.0, "dugum": m}
	s.soyle("El bombası!", 1.5)

func fisek() -> void:
	if evre != "pusu" or fisek_hak <= 0 or fisek_sn > 0: return s.soyle("Fişek hazır değil.")
	fisek_hak -= 1
	fisek_sn = FISEK_SN
	Ses.gurultu("sis", .8, .9, .8)
	s.soyle("Aydınlatma fişeği: komandolar daha iyi nişan alıyor.", 3)

# --- Arayüz ------------------------------------------------------------------

func dugmeler() -> Array:
	var temas := evre == "pusu"
	var temiz := temas and canli().is_empty() and (hat != 1 or _yan_geldi)
	if ic:
		return [
			["Ele geçir" if hat == 5 else "Sonraki oda", "kapi" if hat == 5 else "ileri", ileri_git, "yesil" if temiz else "gri", 0, "Hazır" if temiz else "%d düşman" % canli().size()],
			["Siperden ateş" if ileri else "Baskı yap", "geri" if ileri else "ekip", durus, "", 0, "Güvenli" if ileri else "Riskli, hızlı"],
			["Flaş", "megafon", flas, "tehlike" if flas_hak > 0 and flas_sn <= 0 else "gri", 0, "Kör!" if flas_sn > 0 else "%d adet" % flas_hak],
			["El bombası", "hedef", el_bombasi, "turuncu" if eb_hak > 0 and _eb.is_empty() else "gri", 0, "%d adet" % eb_hak],
			["Fişek at", "gaz", fisek, "turuncu" if fisek_hak > 0 and fisek_sn <= 0 else "gri", 0, "%d sn" % ceili(fisek_sn) if fisek_sn > 0 else "%d adet" % fisek_hak],
			["Takviye tim", "ekip", destek, "" if destek_kalan > 0 and _destek_bek <= 0 else "gri", 0, "%d sn" % ceili(_destek_bek) if _destek_bek > 0 else "%d hak" % destek_kalan],
		]
	if sec_yol:
		return [
			["Zırhlı arkasında", "arac", func(): ilerle("zirhli"), "yesil", 0, "Güvenli, yavaş"],
			["Kanatlardan", "hat", func(): ilerle("kanat"), "turuncu", 0, "Yaya, yandan"],
			["Sıçramalı", "ekip", func(): ilerle("sicrama"), "", 0, "Biri korur, biri koşar"],
			["Vazgeç", "geri", func(): sec_yol = false, "gri", 0, ""],
		]
	return [
		["İçeri gir" if hat == 2 else "İlerle", "kapi" if hat == 2 else "ileri", ileri_git, "yesil" if temiz else "gri", 0, "Hazır" if temiz else "%d düşman" % canli().size() if temas else ""],
		["Siperden ateş" if ileri else "Baskı yap", "geri" if ileri else "ekip", durus, "" if temas else "gri", 0, "Güvenli" if ileri else "Riskli, hızlı"],
		["F-16", "ucak", ucak_saldir, "tehlike" if (temas or evre == "yuruyus") and ucak_hak > 0 and _ucak_bek <= 0 else "gri", 0, "%d sn" % ceili(_ucak_bek) if _ucak_bek > 0 and ucak_hak > 0 else "%d hak" % ucak_hak],
		["Helikopter", "heli", helikopter, "turuncu" if temas and heli_hak > 0 else "gri", 0, "Havada" if heli_sn > 0 else "%d hak" % heli_hak],
		["Sis at", "gaz", sis, "turuncu" if temas and _sis_bek <= 0 else "gri", 0, "%d sn" % ceili(_sis_bek) if _sis_bek > 0 else "Perde"],
		["Takviye tim", "arac", destek, "" if temas and destek_kalan > 0 and _destek_bek <= 0 else "gri", 0, "%d sn" % ceili(_destek_bek) if _destek_bek > 0 else "%d hak" % destek_kalan],
	]

func imza() -> String: return str(sec_yol) + "%s%s%d%d%d%d%d%d%d%d%d%d%d%d%d%d" % [evre, ileri, hat, canli().size(), ceili(_sis_bek), destek_kalan, ceili(_destek_bek), heli_hak, int(heli_sn > 0), ucak_hak, ceili(_ucak_bek), flas_hak, int(flas_sn > 0), eb_hak + int(_eb.is_empty()) * 10, fisek_hak, ceili(fisek_sn)]

func durum() -> String:
	if evre == "yol": return "Tim zırhlıların yanında intikal ediyor"
	if evre == "yuruyus": return {"zirhli": "Zırhlı arkasında", "kanat": "Kanatlardan", "sicrama": "Sıçramayla"}[tarz] + " ilerleniyor · %d silahlı" % canli().size()
	if evre == "sizma": return "Mağaraya giriliyor" if yer == "magara" else "İçeride çatışma sürüyor"
	if ic: return "Mağara · oda %d / 3 · %d silahlı · %d komando" % [hat - 2, canli().size(), korumalar().size()]
	return "Hat %d / 3 · %d silahlı · %d komando" % [hat + 1, canli().size(), korumalar().size()]

func ipucu() -> Array:
	if evre != "pusu": return []
	if ic:
		if canli().is_empty(): return ["Oda temiz: %s bas." % ("Ele geçir’e" if hat == 5 else "Sonraki oda’ya"), "ileri"]
		if fisek_sn <= 0 and flas_sn <= 0 and fisek_hak > 0: return ["Karanlıkta isabet düşük: fişek at.", "gaz"]
		if flas_hak > 0 and flas_sn <= 0: return ["Flaş at, düşman körken bombayı ya da baskıyı kullan.", "megafon"]
		return ["Düşmana dokun, ateş ona toplansın.", ""]
	if sec_yol: return ["İlerleme biçimini seç.", "ileri"]
	if secili != null: return ["Seçili time yer göster: siperin arkası ya da yandan sarma.", "ekip"]
	if _temas_sn < 8.0 and not ileri: return ["Timin üstüne dokun, sonra yere: yandan sararsan düşmanın siperi korumaz.", "ekip"]
	if canli().is_empty() and (hat != 1 or _yan_geldi): return ["Hat temiz: %s bas." % ("İçeri gir’e" if hat == 2 else "İlerle’ye"), "ileri"]
	if not bombalar.is_empty() and ileri: return ["Bomba atıyorlar: siperden ateşe dön.", "geri"]
	if ucak_hak > 0 and _ucak_bek <= 0 and canli().size() >= 4: return ["F-16 kalabalık hedefi vurur; dostlar 11 metreden yakınsa bırakmaz.", "ucak"]
	if heli_hak > 0 and hat > 0: return ["Helikopter siper arkasını tarar.", "heli"]
	return ["Düşmana dokun, ateş ona toplansın.", ""]

func odak_noktasi() -> Vector2:
	if not _saldiri.is_empty() and _saldiri.t < 3.4: return _saldiri.p + Vector2(0, 3)
	if evre in ["yol", "yuruyus"] and not _konvoy.is_empty():
		var z := 0.0
		for o in _konvoy: z += o.p.y / _konvoy.size()
		if evre == "yuruyus" and tarz != "zirhli":
			var l := korumalar()
			z = 0.0
			for u in l: z += u.p.y / l.size()
		return Vector2(0, z - (5.0 if evre == "yol" else 9.0))      # yürüyen kol ekranda kalır
	if evre == "yol": return Vector2(0, 16)
	if evre == "sizma": return Vector2(0, GIRIS_Z + 12.0)
	if ic: return Vector2(0, (SIPER[hat] + HATLAR[hat]) * .5)
	return Vector2(0, (SIPER[hat] + HATLAR[hat]) * .5)

func kayip_ipucu() -> String:
	return "Siperde kal, takviye ve helikopteri erken çağır. Filoda F-16 varsa kalabalık hattı havadan vur."

# --- Görüntü -----------------------------------------------------------------

func ciz() -> void:
	for d in dusman:
		if (d.hat >= 3) != ic or ic and d.hat > hat: continue      # görünmeyen odadakiler çizilmez
		var tip: String = d.get("tip", "")
		var x: Array
		var ot: float = s._zaman - d.ates_an
		if d.can <= 0: x = [Modeller.YATIS, 0.0, ""]
		elif not d.yol.is_empty(): x = [Modeller.NISAN_YURU, 0.0, "tufek"]
		elif ot < .6: x = [Modeller.ATES if tip == "nisanci" or tip == "hucum" else Modeller.DIZ_ATES, ot, "tufek"]
		elif tip == "nisanci" or tip == "mg": x = [Modeller.DIZ_NISAN, 0.0, "tufek"]
		else: x = [Modeller.COMEL, 0.0, "tufek"]
		s._halk(d, d.p, d.yon, KULE_Y if tip == "nisanci" else 0.0, x, ["karmaske", 26, 7, d.no % 4, 0])
	for b in bombalar:
		var k: float = b.t / 1.6
		var p: Vector2 = b.bas.lerp(b.son, k)
		b.dugum.position = Vector3(p.x, 1.4 + sin(k * PI) * 5.0 - k * 1.2, p.y)
	for c in siviller:
		s._halk(c, c.p, PI, 0, [Modeller.COMEL if c.can > 0 else Modeller.YATIS, 0.0, ""], s._sivil(c.no, 25))

func ciz_ust(u) -> void:
	for b in bombalar: u._halka(b.son, BOMBA_R, Color(1.0, .25, .15, .9), .22)
	if not _eb.is_empty(): u._halka(_eb.son, EB_R, Color(.6, .9, .3, .9), .2)
	if not _saldiri.is_empty() and not _saldiri.patladi: u._halka(_saldiri.p, UCAK_R, Color(1.0, .55, .1, .95), .3)
	if evre == "yol": return
	if secili != null:
		var orta := Vector2.ZERO
		var n := 0
		for x in secili.u:
			if not x.yere:
				orta += x.p
				n += 1
		if n > 0:
			orta /= n
			u._halka(orta, 2.2, Color(.3, .9, 1.0, .95), .18)
			u.etiket(u.nok(orta, 3.0), "SEÇİLİ · yere dokun", Color("057b82"), 15)
	for c in siviller:
		if c.can > 0 and c.p.y > HATLAR[hat] - 9.0 and c.p.y < HATLAR[hat] + 9.0: u.etiket(u.nok(c.p, 2.2), "Sivil", Color("057b82"), 13)
	for d in canli():
		var tip: String = d.get("tip", "")
		var ad := "Hedef" if odak == d else "Elebaşı" if d.get("elebasi", false) else "Makineli" if tip == "mg" else "Nişancı" if tip == "nisanci" else "%d" % ceili(d.can)
		u.etiket(u.nok(d.p, KULE_Y + 2.4 if tip == "nisanci" else 2.5), ad, Color("c2410c") if odak == d else Color("8a1c2c"), 12)
