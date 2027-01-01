class_name KonvoyGiris
extends KonvoySinema
## Otoban VIP görevinin 23 saniyelik açılışı: konuttan biniş, konvoyun kalkışı, yol planları, araç içi
## ve komuta kamerasına geçiş. Saat müziktir; müzik biter ya da ses kapalıysa oyun zamanıyla sürer.
## Görüntü gerçek araçlarla, gerçek yolda oynar. Geçilse de izlense de konvoy aynı yerde teslim edilir.

const SURE := 23.0
# Plan başlangıçları (müziğin vuruşları). Sahne sırası _kamera() içindeki sırayla aynıdır.
const PLAN := [0.0, 3.0, 5.22, 8.72, 10.29, 12.84, 15.40, 17.95, 19.55, 21.0]
const KAPI := 5.22            # kapı kapanır (Toren.KAPANDI ile eşlenir)
const KALKIS := 5.3           # öncü araç hareket eder
const GECIKME := .45          # arkadaki her araç bu kadar sonra
const IVME := 4.0
const SERIT := 45.0           # konutun önünden şeride bu kadar metrede geçilir
const SOZ_AN := 15.6
const SURUCU := "Bugün yollar biraz fazla sakin, fark ettin mi?"
const MUZIK := .75
const KOPRU_AN := 15.0        # öncü araç üst geçide bu anda varır

var _muzik: AudioStreamPlayer
var _z0 := 0.0                # konvoy başının yola çıkmadan z'si
var _yan0 := 0.0              # şeritten ne kadar yanda beklendiği
var _v := 8.0
var _ara := 7.5
var _gec: Button
var _baslik: VBoxContainer
var _toren_bitti := false
var _soz_basladi := false
var _cin := 0.0               # sinema bandının yüksekliği
var _adim_sn := 0.0
var _olay := {}

func kur(saha, kamera: Camera3D, dik: bool, _kisa: bool, pay: Vector4, telefon: bool) -> void:
	s = saha
	kam = kamera
	dikey = dik
	_k = s.konvoy
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	# Önce her şey yüklenir; müzik hazır olmadan saat işlemez.
	_muzik = AudioStreamPlayer.new()
	_muzik.stream = load("res://ses/muzik/vip_giris.ogg")
	_muzik.playback_type = AudioServer.PLAYBACK_TYPE_STREAM      # web'de konum yalnız akışta okunur
	_muzik.volume_db = linear_to_db(MUZIK)
	add_child(_muzik)
	_z0 = _k.oncu_z
	_yan0 = _k.kenar - Yol.kay(_k, _k.oncu_z)
	_v = Konvoy.SURUS[_k.surus_no][1]
	_ara = Konvoy.ARALIK[_k.aralik_no][1]
	_arac = _k._konvoy[0]
	for a in _k._konvoy:
		if a != _k.makam and a.tip in Konvoy.BINEK:
			_arac = a
			break
	_kur_kabin()
	_kabin.visible = false
	_kur_kopru()
	_k.toren.basla()
	_dolgu = DirectionalLight3D.new()      # siyah araçların gölge yanı okunsun: kameradan hafif soğuk dolgu
	_dolgu.light_color = Color("a9c0ff")
	_dolgu.light_specular = .6
	_dolgu.rotation_degrees = Vector3(-8, 12, 0)
	kam.add_child(_dolgu)
	_kara = _bant(Color.BLACK)
	_kara.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ust = _bant(Color.BLACK)
	_ust.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_alt = _bant(Color.BLACK)
	_alt.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_metin = _golge(A.etiket("", 16 if dik else 20, Color.WHITE, true))
	_metin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_metin.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_metin.grow_vertical = GROW_DIRECTION_BEGIN
	add_child(_metin)
	_baslik = VBoxContainer.new()
	_baslik.add_theme_constant_override("separation", 0)
	_baslik.mouse_filter = MOUSE_FILTER_IGNORE
	_baslik.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_baslik.grow_vertical = GROW_DIRECTION_BEGIN
	_baslik.offset_left = 26 + pay.x
	_baslik.offset_bottom = -40 - pay.w
	_baslik.offset_top = -40 - pay.w
	_baslik.add_child(_golge(A.baslik("MEYDAN 47", 30 if dik else 40)))
	_baslik.add_child(_golge(A.baslik("VIP KORUMA OPERASYONU", 18 if dik else 22)))
	_baslik.add_child(_golge(A.baslik("ÇEVRE OTOYOLU", 15 if dik else 17, Color(.8, .84, .9))))
	_baslik.modulate.a = 0.0
	add_child(_baslik)
	_gec = A.dugme("Geç", bitir)
	_gec.focus_mode = FOCUS_NONE
	_gec.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_gec.grow_horizontal = GROW_DIRECTION_BEGIN
	_gec.custom_minimum_size = Vector2(92 if telefon else 78, 40)
	_gec.offset_right = -18 - pay.z
	_gec.offset_left = -18 - pay.z
	_gec.offset_top = 7 + pay.y
	_gec.visible = false
	add_child(_gec)
	t = 0.0
	if Oyun.k.ses and DisplayServer.get_name() != "headless": _muzik.play()
	_araclar(0.0, 0.0)
	_kamera(0.0)

## Konvoyun altından geçeceği üst geçit: araçların o anda gerçekten varacağı yere kurulur.
func _kur_kopru() -> void:
	var z := _z0 - _yol_(KOPRU_AN, 0) - 4.0
	var b := Modeller.Kurucu.new()
	var beton := Color("a9a69d")
	for x in [-27.0, -8.9, 15.5]: b.kutu(x, 0, 0, 1.4, 5.2, 2.4, beton)
	b.kutu(-5.8, 5.2, 0, 46, .8, 6, beton)
	b.kutu(-5.8, 5.0, 0, 46, .2, 5.6, Color("6f6d66"))
	for q in [-2.9, 2.9]:
		b.kutu(-5.8, 6.0, q, 46, .1, .2, Color("8b949d"))
		b.kutu(-5.8, 6.55, q, 46, .1, .12, Color("8b949d"))
		for i in 23: b.kutu(-28.0 + i * 2.0, 6.0, q, .1, .6, .1, Color("8b949d"))
	s._dekor(b.bitir(), Vector2(Yol.kay(_k, z), z), 0.0)
	_olay.kopru = z

## i. sıradaki aracın an saniyesine kadar gittiği yol.
func _yol_(an: float, i: int) -> float:
	var u := maxf(0.0, an - KALKIS - i * GECIKME)
	var hiz_sn := _v / IVME
	return .5 * IVME * u * u if u < hiz_sn else .5 * _v * hiz_sn + _v * (u - hiz_sn)

func _yer_(i: int, d: float) -> Vector2:
	var z := _z0 + i * _ara - d
	return Vector2(Yol.kay(_k, z) + _yan0 * (1.0 - smoothstep(0.0, SERIT, d)), z)

func _araclar(an: float, _dt: float) -> void:
	for i in _k._konvoy.size():
		var a: Dictionary = _k._konvoy[i]
		var d := _yol_(an, i)
		var p := _yer_(i, d)
		var f := _yer_(i, d + 1.0) - p
		a.p = p
		a.hp = p
		a.onc = p
		a.ha = atan2(-f.x, -f.y)
		a.hz = minf(_v, maxf(0.0, an - KALKIS - i * GECIKME) * IVME)
		a.hareket = a.hz > 0.0
		a.dugum.position.x = p.x
		a.dugum.position.z = p.y
		a.dugum.rotation.y = a.ha

func ilerle(dt: float) -> void:
	if _bitti: return
	var once := t
	t += dt
	# Ses saati esas: kare hızı ne olursa olsun planlar aynı vuruşa denk gelir.
	if _muzik.playing:
		var p := _muzik.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		if p > .05 and absf(p - t) > .03: t = maxf(once, p)
	if t >= SURE: return bitir()
	toplam += dt
	_k.trafik(dt)
	_araclar(t, dt)
	_ses(dt, once)
	_toren(dt)
	_kamera(dt)
	_yazilar()

func _gecti(an: float, once: float) -> bool: return once < an and t >= an

func _ses(dt: float, once: float) -> void:
	var icerde: bool = t >= PLAN[6] and t < PLAN[8]
	var v := clampf((t - KALKIS) / 2.0, 0.0, 1.0)
	Ses.motor("o:motor_binek", (.22 if icerde else .35) + (0.0 if icerde else .1 * v))
	if v > 0.0: Ses.motor("k:yol", (.08 if icerde else .2) * v)
	if not icerde: Ses.motor("k:dag", .12)                     # rüzgâr
	if t < 2.2:
		_adim_sn -= dt
		if _adim_sn <= 0.0:
			_adim_sn = .48
			Ses.adim_sesi(.4)
	if _gecti(1.8, once): Ses.efekt("mentese", .5)
	if _gecti(KALKIS, once): Ses.gurultu("gecis", 1.4, .1, .18)
	if _gecti(SOZ_AN - .35, once): Ses.telsiz()
	if _gecti(SOZ_AN, once):
		_soz_basladi = true
		_soz_bit = t + maxf(2.0, Ses.konus("surucu", SURUCU)) + .2
	# Konuşurken müzik 6 dB iner.
	var hedef := linear_to_db(MUZIK) - (6.0 if _soz_basladi and t < _soz_bit else 0.0)
	_muzik.volume_db = move_toward(_muzik.volume_db, hedef, dt * 24.0)
	# Araç kameranın yanından geçerken ses tizleşip pesleşir.
	var m = Ses._motor.get("o:motor_binek")
	if m != null:
		m.p.pitch_scale = lerpf(1.14, .86, smoothstep(19.8, 20.8, t)) if t >= PLAN[8] and t < PLAN[9] else 1.0

## Uğurlama sahnesi film saatine eşlenir: kapı tam müzik vuruşunda kapanır.
func _toren(_dt: float) -> void:
	if _toren_bitti: return
	if t >= PLAN[2]:
		if t >= KAPI: Ses.efekt("kapanis", .65)
		_toren_bitti = true
		_k.toren._kapandi = true
		_k.toren.bitir()
		return
	var o: float = 6.6 + t if t < 3.0 else remap(t, 3.0, KAPI, Toren.VARIS, Toren.KAPANDI - .02)
	_k.toren.ilerle(o)
	var c: Vector2 = _k.makam.p
	var u: Dictionary = _k.toren._adam[0]
	var kol := Vector2(c.x + 1.9, c.y + 1.25)
	if t < 1.7:           # koruma kapıya doğru adımlar
		u.p = (kol + Vector2(1.5, .9)).lerp(kol, smoothstep(0.0, 1.7, t))
		u.hareket = true
		u.yon = atan2(1.5, .9)
		u.erase("poz")
	elif o >= 8.9 and o < 12.0:      # kapıyı menteşe yanından tutar, biniş açıkta kalır
		u.p = Vector2(c.x + 1.95, c.y - .75)
		u.yon = PI * .8
		u.hareket = false
	for i in 2:           # öteki iki koruma konuğun yolunu ve kapıyı kapatmaz: aracın ön yanında bekler
		u = _k.toren._adam[1 + i]
		u.p = c + Vector2(2.6 + i * 1.6, -3.0 - i * 1.4)
		u.hareket = false
		u.yon = -PI * .5 + sin(t * 1.7 + i * 2.0) * .9

func _bak(yer: Vector3, hedef: Vector3, fov: float, yakin := .1) -> void:
	kam.near = yakin
	_dolgu.light_energy = .45
	kam.fov = clampf(fov * (1.55 if dikey else 1.0), 20.0, 100.0)
	kam.look_at_from_position(yer, hedef)

func _kamera(dt: float) -> void:
	var no_ := 0
	while no_ < PLAN.size() - 1 and t >= PLAN[no_ + 1]: no_ += 1
	var k := clampf((t - PLAN[no_]) / ((PLAN[no_ + 1] if no_ < PLAN.size() - 1 else SURE) - PLAN[no_]), 0.0, 1.0)
	var y := smoothstep(0.0, 1.0, k)
	var on: Dictionary = _arac
	var ilk: Dictionary = _k._konvoy[0]
	var mk: Dictionary = _k.makam
	var u := Vector3(on.p.x, 0, on.p.y)
	var m := Vector3(mk.p.x, 0, mk.p.y)
	var b := Vector3(ilk.p.x, 0, ilk.p.y)
	var yarim: float = s._olcu(ilk.tip).y * .5
	var icerde := no_ == 6 or no_ == 7
	_kabin.visible = icerde
	on.dugum.visible = not icerde
	kam.h_offset = 0
	kam.v_offset = 0
	match no_:
		0:      # tekerlek ve ayakkabılar, sonra yükselir
			var r := smoothstep(.35, 1.0, k)
			_bak(m + Vector3(4.6 - .6 * r, .45 + 1.1 * r, 3.8), m + Vector3(1.7 - .5 * r, .6 + .5 * r, .8), 40.0)
		1:      # arka kapı: biniş ve kapanış
			var sars := sin(t * 70.0) * .012 * maxf(0.0, 1.0 - (t - KAPI + .02) / .2) if t > KAPI - .02 else 0.0
			_bak(m + Vector3(5.2 - .9 * y, 1.75 - .2 * y, 3.0 - .7 * y), m + Vector3(1.1, 1.0 + sars, .55), 40.0)
		2:      # ızgaradan konvoyun tamamına
			var geri := smoothstep(1.1, PLAN[3] - PLAN[2], t - PLAN[2])
			var son := (Vector3(_k._konvoy[-1].p.x, 0, _k._konvoy[-1].p.y) - b) * .42
			var burun := b + Vector3(0, 0, -yarim)
			var yer := burun + Vector3(0, .34, -2.6).lerp(Vector3(-5.0, 4.4, -9.0 - (6.0 if dikey else 0.0)), geri)
			_bak(yer, (burun + Vector3(0, .62, 0)).lerp(b + son + Vector3(0, .8, 0), geri), lerpf(36.0, 50.0, geri))
		3:      # sol ön tekerlek hizası
			_bak(u + Vector3(-3.1 + .3 * y, .75, -3.4 + .9 * y), u + Vector3(-.7, .62, -1.3), 42.0)
		4:      # makam: ızgaradan arka kapıya
			_bak(m + Vector3(-4.2 + .4 * y, 1.15 + .25 * y, -5.6 + 5.2 * y), m + Vector3(-.2, .85, -2.2 + 3.0 * y), 40.0)
		5:      # üst geçitten
			var kz: float = _olay.kopru
			var orta := Vector3((ilk.p.x + _k._konvoy[-1].p.x) * .5, 1.0, (ilk.p.y + _k._konvoy[-1].p.y) * .5)
			_bak(Vector3(Yol.kay(_k, kz) - 3.4, 8.2, kz + 3.6), orta + Vector3(0, -y * .5, -y * 4.0), 41.0, .5)
		6, 7:
			_ic(no_, k, u, on, dt)
		8:      # yol kenarı: geçiş
			var yz: float = _yer_(0, _yol_(20.05, 0)).y - yarim - 3.0
			var yer := Vector3(Yol.kay(_k, yz) + 4.3, .48, yz)
			var onde := b + Vector3(0, .8, 0)
			_bak(yer, onde.lerp(m + Vector3(0, .9, 0), smoothstep(19.9, 20.5, t)), 56.0)
		9:      # arka çaprazdan komuta kamerasına
			var sonu: Vector2 = _k._konvoy[-1].p
			var arka := Vector3(sonu.x + 4.6, 2.2, sonu.y + 7.5)
			var arka_bak := m + Vector3(0, .9, 0)
			var oyun: Array = bakis_al.call()
			var g := smoothstep(.04, 1.0, k)
			kam.near = .4
			kam.fov = lerpf(clampf(48.0 * (1.45 if dikey else 1.0), 20.0, 90.0), 38.0, g)
			# Önce yükselir, sonra geriye alır: araçların içinden geçmez.
			var yer := arka.lerp(oyun[0], g)
			yer.y = lerpf(arka.y, oyun[0].y, pow(g, .7))
			kam.look_at_from_position(yer, arka_bak.lerp(oyun[1], g))

## Öncü aracın ön yolcu koltuğundan: göstergeler, sürücü, ön cam.
func _ic(no_: int, k: float, u: Vector3, on: Dictionary, dt: float) -> void:
	_kabin.position = u
	_kabin.rotation = Vector3(0, on.ha, 0)
	var d_ := Basis(Vector3.UP, on.ha)
	var sars := sin(t * 23.0) * .006 + sin(t * 37.0) * .004
	_direksiyon.rotation.z = sin(t * 2.1) * .07 + sin(t * 5.3) * .025
	_surucu.rotation = Vector3(0, -.45 if t > 16.2 and t < 17.5 else sin(t * .6) * .08, 0)
	_yolcu.visible = false
	_telsiz.visible = false
	for i in _cakar.size(): _cakar[i].light_energy = .7 if int(t * 6.0) % 2 == i else .05
	var yaw: float
	var egim: float
	var genis := 68.0
	if no_ == 6:      # konsol ve telsizden sürücüye
		var a := smoothstep(.12, .6, k)
		yaw = lerpf(.06, .88, a)
		egim = lerpf(-.4, -.27, a)
	else:             # ön cama döner, yola yaklaşır
		var a := smoothstep(0.0, .65, k)
		yaw = lerpf(.88, .02, a)
		egim = lerpf(-.27, -.09, a)
		genis = lerpf(68.0, 54.0, smoothstep(.2, 1.0, k))
	var goz: Vector3 = GOZ + Vector3(0, sars + .08, .14)
	if dikey:
		goz.x -= .1
		egim -= .04
	_dolgu.light_energy = 0.0
	kam.near = .08
	kam.fov = 90.0 * genis / 68.0 if dikey else genis
	kam.global_transform = Transform3D(d_ * Basis.from_euler(Vector3(egim, yaw, 0)), u + d_ * goz)

func _yazilar() -> void:
	var r := get_viewport_rect().size
	# 2,39:1 bantları; dik ekranda görüntü boğulmasın diye ince tutulur. Sonda açılır.
	_cin = maxf(0.0, (r.y - r.x / 2.39) * .5) if r.x > r.y else r.y * .12
	_cin *= 1.0 - smoothstep(21.2, 22.8, t)
	_ust.offset_bottom = _cin
	_alt.offset_top = -_cin
	_metin.text = "Sürücü: %s" % SURUCU if _soz_basladi and t < _soz_bit else ""
	_metin.offset_top = -_cin - 40.0
	_metin.offset_bottom = -maxf(12.0, _cin * .5 - 14.0)
	_baslik.modulate.a = smoothstep(21.2, 21.8, t)
	_gec.visible = t >= 1.0
	# Açılışta siyahtan; vuruşlardaki kesmeler serttir, yalnız araç içine giriş ve çıkış kısa kararır.
	_kara.color.a = clampf(maxf(1.0 - t / .25, maxf(1.0 - absf(t - PLAN[6]) / .1, 1.0 - absf(t - PLAN[8]) / .1)), 0.0, 1.0)

## Son durum hesapla kurulur: izleyen de geçen de konvoyu aynı yerde devralır.
func bitir() -> void:
	if _bitti: return
	_bitti = true
	Ses.sus()
	var m = Ses._motor.get("o:motor_binek")
	if m != null: m.p.pitch_scale = 1.0
	if _muzik.playing:        # yumuşak kesilir
		remove_child(_muzik)
		Ses.add_child(_muzik)
		var tw := _muzik.create_tween()
		tw.tween_property(_muzik, "volume_db", -50.0, .6)
		tw.tween_callback(_muzik.queue_free)
	if not _toren_bitti:
		_toren_bitti = true
		_k.toren.bitir()
	_araclar(SURE, 0.0)
	for a in _k._konvoy:
		a.dugum.rotation = Vector3(0, a.ha, 0)
		a.dugum.visible = true
	_k.oncu_z = _z0 - _yol_(SURE, 0)
	_k.yol_sozleri = true
	_kabin.queue_free()
	_dolgu.queue_free()
	s.konvoy_tasi()
	s.soyle("Konuğu sağ salim Başkonut'a ulaştır.", 6)
	bitti.emit()

var _dolgu: DirectionalLight3D
var bakis_al: Callable        # komuta kamerasının [yeri, baktığı nokta]

func _gui_input(_e: InputEvent) -> void: pass
