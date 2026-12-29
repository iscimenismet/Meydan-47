class_name Harekat
extends Konvoy
## Askeri harekât: komando timi zırhlılarla intikal eder, üç savunma hattını sırayla temizler,
## sonunda mağaraya ya da hedef eve girer. F-16, helikopter, sis ve takviye oyuncunun elindedir.
## Ateş hattı, siper, mermi ve bomba kuralları Konvoy'dan gelir.

const HATLAR := [-7.0, -29.0, -51.0]      # düşman hatlarının z'si
const SIPER := [9.0, -12.0, -34.0]        # her hattın karşısındaki dost siperi
const GIRIS_Z := -60.0                    # mağara ağzı ya da hedef evin kapısı
const SAYI := [8, 9, 10]
const YAN_SAYI := 4                       # ikinci hatta yandan gelen
const UCAK := 46
const UCAK_R := 6.0                       # bombanın vurduğu yarıçap
const UCAK_EMNIYET := 11.0                # bu kadar yakında dost varsa uçak bırakmaz
const UCAK_BEKLE := 30.0
const SIZMA_SN := 7.0

var yer := "magara"                       # magara · sehir
var hat := 0
var ucak_hak := 0
var _ucak_bek := 0.0
var _saldiri: Dictionary = {}             # {p, t, dugum, patladi}
var _yol_sn := 0.0
var _sizma_sn := 0.0
var _iceri: Array = []                    # içeri giren komandolar
var _yan_geldi := false
var siviller: Array = []
var _rs := RandomNumberGenerator.new()

func _init(saha, o := {}) -> void:
	super(saha, o)
	yer = o.get("yer", "magara")
	bombali = true
	yan = 0.0

# --- Kuruluş -----------------------------------------------------------------

func kur() -> void:
	_rs.seed = 1453
	s.limit = 300.0
	s.hedef = 170.0
	var sira: Array = []
	for a in s.araclar.duplicate():
		if a.tip == UCAK:
			# Uçak sahada dolaşmaz; çağrılınca geçiş yapar.
			ucak_hak = 2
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
		a.hz = 9.0
		a.yol = [Vector2(x, 19.0 + (i / 3) * 9.0)]
		a.dugum.position = Vector3(a.p.x, 0, a.p.y)
		a.dugum.rotation.y = 0.0
		a.pusu_arac = true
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

func zemin(b) -> void:
	if yer == "magara":
		b.kutu(0, -.2, -20, 250, .2, 320, Color("b79c6d"))
		b.kutu(0, -.01, -5, 7.5, .02, 130, Color("a3875a"))
		for i in 240:
			var p := Vector2(_rs.randf_range(-45, 45), _rs.randf_range(-75, 55))
			b.kutu(p.x, 0, p.y, _rs.randf_range(.2, 1.4), .015, _rs.randf_range(.2, 1.0), Color("9c8457") if i % 3 else Color("c4ab7c"))
	else:
		b.kutu(0, -.2, -20, 250, .2, 320, Color("9a9184"))
		b.kutu(0, -.01, -5, 11.0, .02, 130, Color("6f6b66"))
		for i in 300:
			var p := Vector2(_rs.randf_range(-16, 16), _rs.randf_range(-75, 55))
			var k := _rs.randf_range(.12, .5 if absf(p.x) < 8 else 1.1)
			b.kutu(p.x, 0, p.y, k, k * .45, k * _rs.randf_range(.6, 1.6), [Color("b0a797"), Color("857c6e"), Color("9c6a4c")][i % 3])

func manzara(ekle: Callable, gece: bool) -> void:
	if yer == "magara": _vadi(ekle)
	else: _mahalle(ekle, gece)

func _vadi(ekle: Callable) -> void:
	var tepeler: Array = []
	for t in 3:
		var b := Modeller.Kurucu.new()
		var c: Color = [Color("96794f"), Color("a48a5e"), Color("856b47")][t]
		b.koni(0, -.05, 0, 1.0, .85, c, 7, c.lightened(.12))
		b.koni(.55, -.05, .25, .6, .55, c.darkened(.08), 6)
		b.koni(-.5, -.05, -.2, .7, .42, c.lightened(.05), 5)
		tepeler.append(b.bitir())
	for i in 70:
		var sol := -1.0 if i % 2 else 1.0
		var o := _rs.randf_range(3.5, 10)
		ekle.call(tepeler[i % 3], Vector2(sol * _rs.randf_range(27, 60), _rs.randf_range(-95, 45)), _rs.randf() * TAU, Vector3(o, o * _rs.randf_range(.6, 1.2), o))
	for i in 90:
		var p := Vector2(_rs.randf_range(14, 24) * (-1.0 if i % 2 else 1.0), _rs.randf_range(-58, 45))
		var o := _rs.randf_range(.4, 1.3)
		ekle.call(tepeler[i % 3], p, _rs.randf() * TAU, Vector3(o, o * .8, o))
	# Kayalık yamaç ve mağara ağzı
	for i in 46:
		var x := -40.0 + i * 1.8
		if absf(x) < 5.5: continue
		var o := _rs.randf_range(2.5, 5.0)
		ekle.call(tepeler[i % 3], Vector2(x, GIRIS_Z - 4.0 - _rs.randf() * 5.0), _rs.randf() * TAU, Vector3(o, o * 1.5, o * .8))
	var b := Modeller.Kurucu.new()
	for sx in [-1.0, 1.0]:
		b.koni(sx * 5.2, -.1, -.6, 3.0, 7.0, Color("7d6444"), 7, Color("9a805a"))
		b.koni(sx * 3.6, -.1, .2, 1.3, 3.4, Color("8a704c"), 6)
	b.kutu(0, 3.7, -1.4, 8.0, 2.6, 2.4, Color("846a48"))
	for x in [-2.6, -.6, 1.7]: b.koni(x, 5.8, -1.3, 1.9, 2.0 + absf(x) * .3, Color("93794f"), 6)
	b.kutu(0, 0, -1.6, 6.0, 3.75, .5, Color("17110b"))
	ekle.call(b.bitir(), Vector2(0, GIRIS_Z), 0.0, Vector3.ONE)

func _mahalle(ekle: Callable, gece: bool) -> void:
	var evler: Array = []
	for t in 5:
		var b := Modeller.Kurucu.new()
		var duvar: Color = [Color("c2ab86"), Color("b7b0a2"), Color("a98e6c"), Color("cbbb9b"), Color("9d968c")][t]
		var h := 3.2 * (1 + t % 3)
		b.kutu(0, 0, 0, 7.0, h, 6.0, duvar)
		for kat in 1 + t % 3:
			for x in [-2.3, 0.0, 2.3]:
				b.kutu(x, .9 + kat * 3.2, 3.02, 1.1, 1.3, .06, Color("221d18") if (kat + t + int(x)) % 3 else Color("ffd68a") if gece else Color("3b342b"))
				b.kutu(x, .82 + kat * 3.2, 3.08, 1.3, .1, .14, duvar.darkened(.25))
		# Yıkık üst: kalan duvar parçaları ve demirler
		for i in 7:
			var x := -3.2 + i * 1.05
			b.kutu(x, h, 2.75 if i % 2 else -2.75, .9, .25 + ((i * 3 + t) % 5) * .32, .4, duvar.darkened(.12))
			b.kutu(x + .4, h, 2.75 if i % 2 else -2.75, .04, .9 + (i % 3) * .3, .04, Color("4a3428"))
		b.kutu(1.6 - t * .7, h * .45, 3.04, 1.6, 1.4, .08, Color("17130f"))
		for i in 9: b.kutu(-3.0 + i * .7, 0, 3.4 + (i % 3) * .3, .8, .25 + (i * 7 % 4) * .16, .7, duvar.darkened(.2))
		evler.append(b.bitir())
	for sol in [-1.0, 1.0]:
		var z := 46.0
		var i := 0 if sol < 0 else 2
		while z > -62.0:
			ekle.call(evler[i % 5], Vector2(sol * (17.0 + (i % 2) * 1.2), z), -sol * PI / 2, Vector3.ONE)
			ekle.call(evler[(i + 2) % 5], Vector2(sol * (27.0 + (i % 3)), z - 3.0), -sol * PI / 2, Vector3(1, 1.25, 1))
			z -= 8.2
			i += 1
	for x in [-22.0, -14.0, 14.0, 22.0]: ekle.call(evler[int(absf(x)) % 5], Vector2(x, GIRIS_Z - 4.0), 0.0, Vector3.ONE)
	var b := Modeller.Kurucu.new()      # hedef ev
	b.kutu(0, 0, 0, 10.0, 6.4, 6.0, Color("bba27c"))
	b.kutu(0, 6.4, 0, 10.4, .35, 6.4, Color("8d7656"))
	b.kutu(0, 0, 3.04, 1.8, 2.7, .1, Color("17100a"))
	for x in [-3.3, 3.3]:
		for y in [1.1, 4.2]: b.kutu(x, y, 3.04, 1.3, 1.3, .08, Color("221d18"))
	b.kutu(0, 4.2, 3.04, 1.3, 1.3, .08, Color("221d18"))
	ekle.call(b.bitir(), Vector2(0, GIRIS_Z - 3.0), 0.0, Vector3.ONE)

# --- Adım --------------------------------------------------------------------

func arac_adimi(a: Dictionary, dt: float) -> void:
	if a.hava:
		if a == _heli: _heli_ucus(a, dt)
		return
	s._surus(a, 0.0 if evre == "yol" and s.asama == "son" else 8.0 if evre == "yol" else 3.0, dt)
	if a.get("destek_timi", false) and not a.indi and a.yol.is_empty(): _indir(a)

func adim(dt: float) -> void:
	if s.asama == "son": return
	if not _saldiri.is_empty(): _saldiri_adim(dt)
	match evre:
		"yol":
			_yol_sn += dt
			if _yol_sn > 1.0 and (_konvoy.is_empty() or _konvoy.all(func(a): return a.yol.is_empty()) or _yol_sn > 7.0): _temas()
		"sizma":
			heli_sn = 0.0
			_sizma(dt)
		_: _catisma(dt)

func _temas() -> void:
	evre = "pusu"      # çatışma: duruş ve bomba kuralları konvoyunkiyle aynı
	s.baslat()
	var yakin: Dictionary = s._ekip_kur("komando", 6, Vector2(0, 16))
	_siper(yakin, Vector2.ZERO)
	for a in _konvoy: _indir(a)
	s.soyle("Temas! Komandolar siper alsın, hattı temizle.", 5)
	Ses.siren()
	Ses.gurultu("silah", .5, .3, .9)

func _indir(a: Dictionary) -> void:
	a.indi = true
	var n: int = mini(6, Oyun.veri.koltuk[a.tip])
	if n > 0: _siper(s._ekip_kur("komando", n, a.p + Vector2(1.8, 0), a), a.p)

## Dost siperi: her ekip hattın bir dilimini alır. İleri emrinde siperin önüne çıkılır.
func _siper(e: Dictionary, _merkez: Vector2) -> void:
	var dilim: int = [1, 0, 2, 1, 0, 2, 1][s.ekipler.find(e) % 7] if s.ekipler.has(e) else 1
	for i in e.u.size():
		var u: Dictionary = e.u[i]
		if u.yere: continue
		var x: float = (dilim - 1) * 7.6 + (i - (e.u.size() - 1) / 2.0) * 1.15
		var z: float = SIPER[hat] + 1.0 + (s.ekipler.find(e) / 3) * 1.6
		if ileri: z = HATLAR[hat] + 10.0 + (i % 2) * 1.2
		u.siper = not ileri
		u.yol = [Vector2(clampf(x, -12, 12), z)]

func canli() -> Array: return dusman.filter(func(d): return d.can > 0 and d.hat == hat)

func _catisma(dt: float) -> void:
	pusu_sn += dt
	_destek_bek = maxf(0, _destek_bek - dt)
	_sis_bek = maxf(0, _sis_bek - dt)
	_ucak_bek = maxf(0, _ucak_bek - dt)
	sis_sn = maxf(0, sis_sn - dt)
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
		if randf() < (.3 if ileri else .17) * clampf(1.3 - u.hd / MENZIL, .35, 1.0) * (1.6 if h == odak else 1.0): _dusman_vur(h, 34.0)
	for d in canli():
		s._yuru(d, 3.6, dt)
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
		if randf() < (.32 if ileri else .13) * (.35 if sis_sn > 0 else 1.0): _koruma_vur(en, 34.0)
	_bitis_bak()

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
	if hat == 2:
		evre = "sizma"
		heli_sn = 0.0
		var l := korumalar()
		l.sort_custom(func(a, b): return a.p.y < b.p.y)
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
	for e in s.ekipler: _siper(e, Vector2.ZERO)
	for a in _konvoy + s.araclar.filter(func(a): return a.get("destek_timi", false)):
		a.yol = [Vector2(a.p.x, SIPER[hat] + 12.0 + maxf(0.0, a.p.y - SIPER[hat - 1] - 10.0) * .6)]
	s.soyle("%d. hat temiz. Tim ilerliyor." % hat, 4)
	Ses.telsiz()

func durus() -> void:
	if evre != "pusu": return s.soyle("Şu an emir değişmez.")
	ileri = not ileri
	for e in s.ekipler: _siper(e, Vector2.ZERO)
	s.soyle("Baskı: hattın üstüne yürünüyor. Daha hızlı ama riskli." if ileri else "Siperlere dönülüyor.", 4)

func sis() -> void:
	if evre != "pusu" or _sis_bek > 0: return s.soyle("Sis hazır değil.")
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
	var a := _arac(34, Vector2(0, 50), 0.0)
	s.araclar.append(a)
	karsila(a)
	s.soyle("Takviye komando timi Kirpi ile yolda.", 4)
	Ses.telsiz()

func karsila(a: Dictionary) -> void:
	a.pusu_arac = true
	if a.hava:
		if a.tip == UCAK:
			ucak_hak = 2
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
	if ucak_hak <= 0: return s.soyle("F-16 hakkı yok." if _ucak_bek > 0 or pusu_sn > 0 else "F-16 filoda değil.")
	if evre != "pusu" or not _saldiri.is_empty() or _ucak_bek > 0: return s.soyle("F-16 henüz hazır değil.")
	var l := canli()
	if l.is_empty(): return s.soyle("Hedef yok.")
	var hedef: Dictionary = odak if odak != null and odak.can > 0 else {}
	if hedef.is_empty():
		var en := -1
		for d in l:
			var n: int = l.filter(func(o): return o.p.distance_to(d.p) < UCAK_R).size()
			if n > en:
				en = n
				hedef = d
	var p: Vector2 = hedef.p
	if korumalar().any(func(u): return u.p.distance_to(p) < UCAK_EMNIYET): return s.soyle("Dost unsur çok yakın: F-16 bırakamaz. Ekipleri siperde tut.", 4)
	ucak_hak -= 1
	_ucak_bek = UCAK_BEKLE
	s.takviye += 1
	var m: MeshInstance3D = s._dekor(Modeller.arac(UCAK), p + Vector2(0, 110), 0.0)
	m.position.y = 11.0
	_saldiri = {"p": p, "t": 0.0, "dugum": m, "patladi": false}
	s.soyle("F-16 yaklaşıyor. Hedef işaretlendi!", 3)
	Ses.gurultu("motor", 1.0, 1.6, 1.0)
	Ses.telsiz()

func _saldiri_adim(dt: float) -> void:
	_saldiri.t += dt
	var t: float = _saldiri.t
	var m: MeshInstance3D = _saldiri.dugum
	var p: Vector2 = _saldiri.p
	m.position = Vector3(p.x, 11.0 + maxf(0.0, t - 2.0) * 14.0, p.y + 110.0 - t * 58.0)
	m.rotation = Vector3(.35 if t > 2.0 else 0.0, 0, sin(t * 2.0) * .06)
	if not _saldiri.patladi and t >= 2.1:
		_saldiri.patladi = true
		_vur(p)
	if t > 4.2:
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

# --- Arayüz ------------------------------------------------------------------

func dugmeler() -> Array:
	var temas := evre == "pusu"
	var temiz := temas and canli().is_empty() and (hat != 1 or _yan_geldi)
	return [
		["İçeri gir" if hat == 2 else "İlerle", "kapi" if hat == 2 else "ileri", ileri_git, "yesil" if temiz else "gri", 0, "Hazır" if temiz else "%d düşman" % canli().size() if temas else ""],
		["Siperden ateş" if ileri else "Baskı yap", "geri" if ileri else "ekip", durus, "" if temas else "gri", 0, "Güvenli" if ileri else "Riskli, hızlı"],
		["F-16", "ucak", ucak_saldir, "tehlike" if temas and ucak_hak > 0 and _ucak_bek <= 0 else "gri", 0, "Filoda yok" if ucak_hak <= 0 and s.takviye == 0 and pusu_sn < 1 or ucak_hak <= 0 and _ucak_bek <= 0 else "%d sn" % ceili(_ucak_bek) if _ucak_bek > 0 else "%d hak" % ucak_hak],
		["Helikopter", "heli", helikopter, "turuncu" if temas and heli_hak > 0 else "gri", 0, "Havada" if heli_sn > 0 else "%d hak" % heli_hak],
		["Sis at", "gaz", sis, "turuncu" if temas and _sis_bek <= 0 else "gri", 0, "%d sn" % ceili(_sis_bek) if _sis_bek > 0 else "Perde"],
		["Takviye tim", "arac", destek, "" if temas and destek_kalan > 0 and _destek_bek <= 0 else "gri", 0, "%d sn" % ceili(_destek_bek) if _destek_bek > 0 else "%d hak" % destek_kalan],
	]

func imza() -> String: return "%s%s%d%d%d%d%d%d%d%d%d" % [evre, ileri, hat, canli().size(), ceili(_sis_bek), destek_kalan, ceili(_destek_bek), heli_hak, int(heli_sn > 0), ucak_hak, ceili(_ucak_bek)]

func durum() -> String:
	if evre == "yol": return "Tim intikal ediyor"
	if evre == "sizma": return "İçeride çatışma sürüyor"
	return "Hat %d / 3 · %d silahlı · %d komando" % [hat + 1, canli().size(), korumalar().size()]

func ipucu() -> Array:
	if evre != "pusu": return []
	if canli().is_empty() and (hat != 1 or _yan_geldi): return ["Hat temiz: %s bas." % ("İçeri gir’e" if hat == 2 else "İlerle’ye"), "ileri"]
	if not bombalar.is_empty() and ileri: return ["Bomba atıyorlar: siperden ateşe dön.", "geri"]
	if ucak_hak > 0 and _ucak_bek <= 0 and canli().size() >= 4: return ["F-16 kalabalık hedefi vurur; dostlar 11 metreden yakınsa bırakmaz.", "ucak"]
	if heli_hak > 0 and hat > 0: return ["Helikopter siper arkasını tarar.", "heli"]
	return ["Düşmana dokun, ateş ona toplansın.", ""]

func odak_noktasi() -> Vector2:
	if evre == "yol": return Vector2(0, 16)
	if evre == "sizma": return Vector2(0, GIRIS_Z + 12.0)
	return Vector2(0, (SIPER[hat] + HATLAR[hat]) * .5)

func kayip_ipucu() -> String:
	return "Siperde kal, takviye ve helikopteri erken çağır. Filoda F-16 varsa kalabalık hattı havadan vur."

# --- Görüntü -----------------------------------------------------------------

func ciz() -> void:
	super()
	for c in siviller:
		s._halk(c, c.p, PI, 0, [Modeller.COMEL if c.can > 0 else Modeller.YATIS, 0.0, ""], s._sivil(c.no, 25))

func ciz_ust(u) -> void:
	for b in bombalar: u._halka(b.son, BOMBA_R, Color(1.0, .25, .15, .9), .22)
	if not _saldiri.is_empty() and not _saldiri.patladi: u._halka(_saldiri.p, UCAK_R, Color(1.0, .55, .1, .95), .3)
	if evre == "yol": return
	for c in siviller:
		if c.can > 0 and c.p.y > HATLAR[hat] - 9.0 and c.p.y < HATLAR[hat] + 9.0: u.etiket(u.nok(c.p, 2.2), "Sivil", Color("057b82"), 13)
	for d in canli():
		u.etiket(u.nok(d.p, 2.5), "Hedef" if odak == d else "%d" % ceili(d.can), Color("c2410c") if odak == d else Color("8a1c2c"), 12)
