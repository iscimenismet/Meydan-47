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
const UCAK_HAK := 2                       # her harekâtta hava desteği; filodaki F-16 bir hak ekler
const SIZMA_SN := 7.0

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
		for i in SAYI[h]:
			var x: float = -12.0 + 24.0 * (i + .5) / SAYI[h]
			var p := Vector2(x, HATLAR[h] - (1.3 if i % 2 else 2.2))
			var d := _dusman(p)
			d.hat = h
			dusman.append(d)
		for x in [-9.0, -3.0, 3.0, 9.0]: _siper_koy(Vector2(x, HATLAR[h]))
		for x in [-8.0, -2.7, 2.7, 8.0]: _siper_koy(Vector2(x, SIPER[h]))
	s.toplam = SAYI[0] + SAYI[1] + SAYI[2] + YAN_SAYI
	if yer == "magara":
		s.limit = 420.0
		s.hedef = 240.0
		_magara_ici()
	if yer == "sehir":
		for p in [Vector2(-11.5, -9.5), Vector2(11.0, -31.0), Vector2(-10.5, -53.0), Vector2(9.0, -54.0)]:
			siviller.append({"p": p, "can": 100.0, "no": siviller.size() + 3})

## Siper: mağara vadisinde kaya, meskûn mahalde kum torbası.
func _siper_koy(p: Vector2) -> void:
	var b := Modeller.Kurucu.new()
	if yer == "magara":
		b.koni(-.6, -.1, 0, .95, 1.35, Color("8a7558"), 6, Color("a18a68"))
		b.koni(.45, -.1, .1, .8, 1.05, Color("77634a"), 5, Color("93805f"))
		b.koni(.1, -.1, -.3, .6, .75, Color("96805f"), 5)
	else:
		for kat in 4:
			for i in 4 - kat % 2:
				b.kutu(-.9 + i * .6 + (kat % 2) * .3, kat * .27, 0, .56, .25, .62, Color("a8966e") if (i + kat) % 2 else Color("988660"))
	s._dekor(b.bitir(), p, 0.0)
	engeller.append([p, 0.0, Vector2(1.15, .5), 1.15])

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
			_yol_sn += dt
			for e in s.ekipler: _duzen_al(e)
			_catisma(dt)
			if s.asama != "son" and (_yol_sn > 13.0 or _yol_sn > 2.0 and _araclar_vardi()):
				evre = "pusu"
				for e in s.ekipler:
					for u in e.u: u.erase("izle")
					_siper(e, Vector2.ZERO)
				s.soyle("%d. hatta temas. Siper al!" % (hat + 1), 3)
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

## Taktik yürüyüş: her tim bir zırhlının dış yanında tek kol; en öndeki balistik kalkanla. Aracı olmayan tim öncüdür.
func _duzen_al(e: Dictionary, hemen := false) -> void:
	var a = e.kaynak
	var onde := 0.0
	if a == null:
		var z := 1e9
		for o in _konvoy: z = minf(z, o.p.y)
		onde = minf(z, 40.0) - 7.0
	var sira: int = s.ekipler.find(e)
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
			var dis := signf(a.p.x) if absf(a.p.x) > 1.0 else (1.0 if sira % 2 else -1.0)
			q = a.p + Vector2(dis * (o.x * .5 + .85), -o.y * .5 - .9 + i * 1.15)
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
	s.soyle("Temas! Komandolar siper alsın, hattı temizle.", 5)
	Ses.siren()
	Ses.gurultu("silah", .5, .3, .9)

func _indir(a: Dictionary) -> void:
	a.indi = true
	var n: int = mini(6, Oyun.veri.koltuk[a.tip])
	if n > 0: _siper(s._ekip_kur("komando", n, a.p + Vector2(1.8, 0), a), a.p)

## Dost siperi: her ekip hattın bir dilimini alır. İleri emrinde siperin önüne çıkılır.
func _siper(e: Dictionary, _merkez: Vector2) -> void:
	if ic:
		var no: int = s.ekipler.find(e)
		for i in e.u.size():
			var u: Dictionary = e.u[i]
			if u.yere: continue
			u.siper = not ileri
			u.yol = [Vector2([-3.0, 3.0, 0.0][no % 3] + (i % 3 - 1) * 1.1, (HATLAR[hat] + 6.0 if ileri else SIPER[hat] + .8) + (i / 3) * 1.1 + (no / 2) * 2.3)]
		return
	var dilim: int = [1, 0, 2, 1, 0, 2, 1][s.ekipler.find(e) % 7] if s.ekipler.has(e) else 1
	for i in e.u.size():
		var u: Dictionary = e.u[i]
		if u.yere: continue
		u.kalkanli = i == 0
		var x: float = (dilim - 1) * 7.6 + (i - (e.u.size() - 1) / 2.0) * 1.15
		var z: float = SIPER[hat] + 1.0 + (s.ekipler.find(e) / 3) * 1.6
		if ileri: z = HATLAR[hat] + 10.0 + (i % 2) * 1.2
		if i == 0: z -= 1.1
		u.siper = not ileri
		u.yol = [Vector2(clampf(x, -12, 12), z)]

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
	if hat == 1 and not _yan_geldi and evre == "pusu" and canli().size() <= 5: _yandan()
	for u in korumalar():
		u.at_bek = u.get("at_bek", randf_range(.3, 1.2)) - dt
		if u.at_bek <= 0 or not u.has("hed") or u.hed == null or u.hed.can <= 0: u.hed = _gorulen(u.p, MENZIL)
		var h = u.hed
		u.bos = u.get("bos", 0.0) + dt if h == null and u.yol.is_empty() and evre == "pusu" else 0.0
		if h == null:
			u.hd = 99.0
			if u.bos > 2.5: _yardima(u)
			continue
		u.hd = u.p.distance_to(h.p)
		var f: Vector2 = h.p - u.p
		if u.yol.is_empty(): u.yon = atan2(-f.x, -f.y)
		if u.at_bek > 0 or not u.yol.is_empty(): continue
		u.at_bek = randf_range(.8, 1.5) * (.75 if ileri else 1.0)
		var h_ := _hat(u.p, h.p)
		if not h_.acik:
			u.hed = null
			continue
		u.ates_an = s._zaman
		_mermi(u.p, h.p + Vector2(randf_range(-.4, .4), randf_range(-.4, .4)), h_, false)
		# İçeride karanlık isabeti düşürür; fişek aydınlatır, flaş düşmanı açıkta bırakır.
		var gor := 1.0 if not ic else (1.6 if flas_sn > 0 else 1.0 if fisek_sn > 0 else .6)
		if randf() < (.3 if ileri else .17) * clampf(1.3 - u.hd / MENZIL, .35, 1.0) * (1.6 if h == odak else 1.0) * gor: _dusman_vur(h, 34.0)
	for d in canli():
		s._yuru(d, 3.6, dt)
		if flas_sn > 0: continue      # flaşta kimse nişan alamaz
		d.bek -= dt
		var en = null
		var m := MENZIL
		for u in korumalar():
			var x: float = d.p.distance_to(u.p)
			if x < m + (randf() * 6.0 if en != null else 0.0) and _hat(d.p, u.p).acik:
				m = x
				en = u
		if en == null: continue
		var f: Vector2 = en.p - d.p
		if d.yol.is_empty(): d.yon = atan2(-f.x, -f.y)
		if d.bek > 0 or not d.yol.is_empty(): continue
		d.bek = randf_range(1.2, 2.4)
		d.ates_an = s._zaman
		_mermi(d.p, en.p + Vector2(randf_range(-.5, .5), randf_range(-.5, .5)), _hat(d.p, en.p), true)
		if randf() < (.32 if ileri else .13) * (.35 if sis_sn > 0 else 1.0) * (1.25 if ic else 1.0): _koruma_vur(en, 34.0)
	_bitis_bak()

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
	hat += 1
	ileri = false
	evre = "yuruyus"
	_yol_sn = 0.0
	for a in _konvoy + s.araclar.filter(func(a): return a.get("destek_timi", false)):
		a.yol = [Vector2(a.p.x, SIPER[hat] + 12.0 + maxf(0.0, a.p.y - SIPER[hat - 1] - 10.0) * .6)]
	s.soyle("Hat temiz. Kalkanlılar önde, tim zırhlıların yanında ilerliyor.", 4)
	Ses.telsiz()

func durus() -> void:
	if evre != "pusu": return s.soyle("Şu an emir değişmez.")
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
	var m: MeshInstance3D = s._dekor(Modeller.arac(UCAK), p + Vector2(0, 70), 0.0)
	m.position.y = 10.0
	_saldiri = {"p": p, "t": 0.0, "dugum": m, "patladi": false, "bomba": null}
	s.soyle("F-16 yaklaşıyor. Hedef işaretlendi!", 3)
	Ses.gurultu("motor", 1.0, 1.6, 1.0)
	Ses.telsiz()

## Uçak güneyden alçaktan gelir, hedefin biraz gerisinde iki bomba bırakır ve tırmanarak çıkar.
func _saldiri_adim(dt: float) -> void:
	_saldiri.t += dt
	var t: float = _saldiri.t
	var m: MeshInstance3D = _saldiri.dugum
	var p: Vector2 = _saldiri.p
	var z: float = p.y + 70.0 - t * 30.0
	var y: float = 10.0 + maxf(0.0, t - 2.0) * 9.0
	m.position = Vector3(p.x, y, z)
	m.rotation = Vector3(.3 if t > 2.0 else 0.0, 0, sin(t * 2.0) * .06)
	for x in [-.45, .45]: s.efekt.at("duman", Vector3(p.x + x, y, z + 8.0), Vector3(0, 0, 4), .7, .5, 1.6, Color(.9, .92, .95, .5), 0, 0, 0, 0)
	if t >= 1.6 and _saldiri.bomba == null:
		var b := Modeller.Kurucu.new()
		for x in [-1.6, 1.6]:
			b.kutu(x, -.2, 0, .35, .35, 1.3, Color("3b4236"))
			b.kutu(x, -.02, .6, .8, .06, .25, Color("3b4236"))
		_saldiri.bomba = s._dekor(b.bitir(), p + Vector2(0, 22), 0.0)
	if _saldiri.bomba != null and not _saldiri.patladi:
		var k: float = clampf((t - 1.6) / .9, 0.0, 1.0)
		_saldiri.bomba.position = Vector3(p.x, 10.0 * (1.0 - k * k), p.y + 22.0 * (1.0 - k))
	if not _saldiri.patladi and t >= 2.5:
		_saldiri.patladi = true
		_saldiri.bomba.queue_free()
		_vur(p)
	if t > 4.6:
		m.queue_free()
		_saldiri = {}

func _vur(p: Vector2) -> void:
	for i in 5: s._patla(p + Vector2(randf_range(-2.8, 2.8), randf_range(-2.0, 2.0)))
	for i in 40: s.efekt.at("duman", s.efekt.v3(p + Vector2(randf_range(-3, 3), randf_range(-3, 3)), .6), s.efekt.rast(3.0) + Vector3(0, 3.0, 0), randf_range(1.5, 3.5), 1.5, 5.0, Color(.22, .2, .17, .7) if i % 3 else Color(1.0, .55, .15, .85), 0, .05, .3, .2)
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
	return [
		["İçeri gir" if hat == 2 else "İlerle", "kapi" if hat == 2 else "ileri", ileri_git, "yesil" if temiz else "gri", 0, "Hazır" if temiz else "%d düşman" % canli().size() if temas else ""],
		["Siperden ateş" if ileri else "Baskı yap", "geri" if ileri else "ekip", durus, "" if temas else "gri", 0, "Güvenli" if ileri else "Riskli, hızlı"],
		["F-16", "ucak", ucak_saldir, "tehlike" if (temas or evre == "yuruyus") and ucak_hak > 0 and _ucak_bek <= 0 else "gri", 0, "%d sn" % ceili(_ucak_bek) if _ucak_bek > 0 and ucak_hak > 0 else "%d hak" % ucak_hak],
		["Helikopter", "heli", helikopter, "turuncu" if temas and heli_hak > 0 else "gri", 0, "Havada" if heli_sn > 0 else "%d hak" % heli_hak],
		["Sis at", "gaz", sis, "turuncu" if temas and _sis_bek <= 0 else "gri", 0, "%d sn" % ceili(_sis_bek) if _sis_bek > 0 else "Perde"],
		["Takviye tim", "arac", destek, "" if temas and destek_kalan > 0 and _destek_bek <= 0 else "gri", 0, "%d sn" % ceili(_destek_bek) if _destek_bek > 0 else "%d hak" % destek_kalan],
	]

func imza() -> String: return "%s%s%d%d%d%d%d%d%d%d%d%d%d%d%d%d" % [evre, ileri, hat, canli().size(), ceili(_sis_bek), destek_kalan, ceili(_destek_bek), heli_hak, int(heli_sn > 0), ucak_hak, ceili(_ucak_bek), flas_hak, int(flas_sn > 0), eb_hak + int(_eb.is_empty()) * 10, fisek_hak, ceili(fisek_sn)]

func durum() -> String:
	if evre == "yol": return "Tim zırhlıların yanında intikal ediyor"
	if evre == "yuruyus": return "Zırhlı yanında ilerleniyor · %d silahlı" % canli().size()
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
	if canli().is_empty() and (hat != 1 or _yan_geldi): return ["Hat temiz: %s bas." % ("İçeri gir’e" if hat == 2 else "İlerle’ye"), "ileri"]
	if not bombalar.is_empty() and ileri: return ["Bomba atıyorlar: siperden ateşe dön.", "geri"]
	if ucak_hak > 0 and _ucak_bek <= 0 and canli().size() >= 4: return ["F-16 kalabalık hedefi vurur; dostlar 11 metreden yakınsa bırakmaz.", "ucak"]
	if heli_hak > 0 and hat > 0: return ["Helikopter siper arkasını tarar.", "heli"]
	return ["Düşmana dokun, ateş ona toplansın.", ""]

func odak_noktasi() -> Vector2:
	if evre in ["yol", "yuruyus"] and not _konvoy.is_empty():
		var z := 0.0
		for o in _konvoy: z += o.p.y / _konvoy.size()
		return Vector2(0, z - (5.0 if evre == "yol" else 9.0))      # yürüyen kol ekranda kalır
	if evre == "yol": return Vector2(0, 16)
	if evre == "sizma": return Vector2(0, GIRIS_Z + 12.0)
	if ic: return Vector2(0, (SIPER[hat] + HATLAR[hat]) * .5)
	return Vector2(0, (SIPER[hat] + HATLAR[hat]) * .5)

func kayip_ipucu() -> String:
	return "Siperde kal, takviye ve helikopteri erken çağır. Filoda F-16 varsa kalabalık hattı havadan vur."

# --- Görüntü -----------------------------------------------------------------

func ciz() -> void:
	# Görünmeyen odadakiler çizilmez.
	var tum := dusman
	dusman = tum.filter(func(d): return d.hat >= 3 and d.hat <= hat if ic else d.hat < 3)
	super()
	dusman = tum
	for c in siviller:
		s._halk(c, c.p, PI, 0, [Modeller.COMEL if c.can > 0 else Modeller.YATIS, 0.0, ""], s._sivil(c.no, 25))

func ciz_ust(u) -> void:
	for b in bombalar: u._halka(b.son, BOMBA_R, Color(1.0, .25, .15, .9), .22)
	if not _eb.is_empty(): u._halka(_eb.son, EB_R, Color(.6, .9, .3, .9), .2)
	if not _saldiri.is_empty() and not _saldiri.patladi: u._halka(_saldiri.p, UCAK_R, Color(1.0, .55, .1, .95), .3)
	if evre == "yol": return
	for c in siviller:
		if c.can > 0 and c.p.y > HATLAR[hat] - 9.0 and c.p.y < HATLAR[hat] + 9.0: u.etiket(u.nok(c.p, 2.2), "Sivil", Color("057b82"), 13)
	for d in canli():
		u.etiket(u.nok(d.p, 2.5), "Hedef" if odak == d else "Elebaşı" if d.get("elebasi", false) else "%d" % ceili(d.can), Color("c2410c") if odak == d else Color("8a1c2c"), 12)
