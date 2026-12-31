class_name KarayelSinema
extends Sinema
## Operasyon Karayel açılışı: konvoy dağ yolunda, sonra zırhlının içi. İçeride oyuncu ön koltukta oturup
## arka kapıya bakar, sürükleyip etrafı görür, bir komandoya dokunup konuşur; araç durur, arka kapı açılır,
## tim kapıya en yakından başlayarak sırayla iner.

const IC := Vector3(0, 200, 0)          # iç mekân arazinin çok üstünde kurulur
const DIS_SN := 13.0                    # dışarıdan çekim süresi
const FREN := 36.0
const KAPI := 39.0
const IN := 41.0
const INIS := 1.15                      # iki komandonun kalkışı arası
const CIK := 48.4
const SON := 50.8
const KOLTUK := Vector3(-.3, 1.2, -1.9)    # oyuncunun gözü
const EN := 1.28                        # iç yarı genişlik
const BOY := 2.2                        # iç yarı uzunluk
# [yer x, z, ad, eşya, sözleri]
const TIM := [
	[.84, -.95, "Komutan", "", ["İner inmez aracın yanında yer alın.", "Kamp iki tepenin arasında. Acele yok."]],
	[-.84, -.95, "Komutan yardımcısı", "tufek", ["Sağ yamaç bende komutanım.", "Camdan bir hareket görmedim."]],
	[.84, .1, "Sıhhiye", "canta", ["Turnikeler üstte, yaralı olursa araca taşıyın.", "Eldivenler tamam."]],
	[-.84, .1, "Haberleşme", "tufek", ["Merkezle bağlantı açık.", "Kulaklıkta parazit var, yüksek konuşun."]],
	[.84, 1.15, "Makineli", "tufek", ["Kapıdan ilk ben çıkarım.", "Mühimmat tam."]]]
# Yol boyu konuşma: [an, konuşan, dinleyen, söz]. Sıra numarası TIM'e göre; -1 telsiz, -2 oyuncu.
const AKIS := [
	[13.3, 0, 3, "Karayel-1, merkez. Vadiye giriyoruz."],
	[15.6, -1, 3, "Karayel-1, merkez. Anlaşıldı. Kampta hareket var."],
	[18.2, 3, 0, "Komutanım, on beşten fazla silahlı. İki de mağara ağzı."],
	[21.0, 0, 1, "Sağ yamaç senin. Taş evlere dikkat."],
	[23.4, 1, 0, "Gözcü oradan bakar komutanım. Gözüm üstünde."],
	[25.8, 4, 2, "Hocam, çantada benim için de yer var mı?"],
	[28.0, 2, 4, "Sen yaralanma, yer açarım."],
	[30.2, 0, -2, "Sen de duydun. Aracın yanından ayrılma."],
	[33.0, 3, 0, "Komutanım, iniş noktasına iki yüz metre."],
	[FREN, 0, -2, "Arkadaşlar, geldik. Hazır olun."],
	[KAPI, -3, -2, "Arka kapı açılıyor."],
	[IN, 0, -2, "Tek tek, sırayla. İn!"]]
# Konuşanları ayırt etmek için ses perdesi: telsiz, sonra TIM sırasıyla.
const PERDE := [1.15, .8, .95, 1.05, 1.2, .7]

var _kok: Node3D
var _rampa: Node3D
var _isik: OmniLight3D
var _adam: Array = []                   # {d, ad, esya, faz, soz, no, bas}
var _yaw := 0.0
var _egim := -.12
var _soz := 0
var _soz_bit := 0.0
var _yol_z: Array = []
var _motor := 0.0
var _suruk := 0.0
var _sesli := false
var _elle := -9.0                      # oyuncunun en son sürüklediği an
var _konusan := -3
var _dinleyen := -2
var _ad: Label3D                        # konuşanın başının üstündeki ad

func _planla(_kisa: bool) -> void:
	planlar = [{"sn": SON}]
	for a in s.konvoy.zirhlar: _yol_z.append(a.p)
	_ic_kur()

func _basla_plan() -> void:
	_harf = 0.0
	_metin.text = s.q.get("brief", "")

func _ic_kur() -> void:
	_kok = Node3D.new()
	_kok.position = IC
	s.add_child(_kok)
	var b := Modeller.Kurucu.new()
	var sac := Color("4b5138")
	var koyu := Color("262a1e")
	b.kutu(0, -.08, 0, EN * 2 + .2, .08, BOY * 2 + .2, Color("33362a"))
	for sx in [-1.0, 1.0]:
		b.kutu(sx * (EN + .06), 0, 0, .12, 1.15, BOY * 2, sac)
		b.kutu(sx * (EN + .06), 1.42, 0, .12, .45, BOY * 2, sac)
		for i in 4: b.kutu(sx * (EN + .06), 1.15, -BOY + .1 + i * 1.4, .12, .27, .3, sac)      # camların arası
		b.kutu(sx * (EN - .24), .34, -.15, .46, .1, 3.7, Color("3a2f22"))                      # oturma sırası
		b.kutu(sx * (EN - .03), .55, -.15, .05, .5, 3.7, Color("5a4a34"))
		b.kutu(sx * (EN - .1), 1.62, 0, .05, .05, BOY * 2 - .3, Color("8d8f86"))              # tutunma borusu
	b.kutu(0, 0, -BOY - .06, EN * 2, 1.87, .12, koyu)
	b.kutu(0, 1.05, -BOY + .01, .8, .35, .03, Color("8fd0c8"))                                 # sürücü ekranı
	b.kutu(0, 1.87, -.35, EN * 2 + .2, .1, BOY * 2 - .5, koyu)
	for i in 5: b.kutu(.0, 1.8, -BOY + .5 + i * .85, EN * 2, .07, .07, Color("1a1d14"))
	for x in [[-1.05, -1.95, Color("6d5a30")], [1.02, -1.95, Color("5d6238")], [-1.0, 1.75, Color("4c5230")]]: b.kutu(x[0], 0, x[1], .38, .36, .46, x[2])
	var m := MeshInstance3D.new()
	m.mesh = b.bitir()
	_kok.add_child(m)
	_ad_kur()
	# Arka rampa ve dışarısı.
	_rampa = Node3D.new()
	_rampa.position = Vector3(0, 0, BOY)
	_kok.add_child(_rampa)
	var r := Modeller.Kurucu.new()
	r.kutu(0, 0, .05, EN * 2 - .1, 1.87, .1, Color("737a52"))
	for x in [-.55, .55]: r.kutu(x, .2, -.02, .07, 1.45, .05, Color("262a1e"))
	r.kutu(0, .85, -.02, .5, .1, .05, Color("c9ccc0"))
	var rm := MeshInstance3D.new()
	rm.mesh = r.bitir()
	_rampa.add_child(rm)
	var d := Modeller.Kurucu.new()
	d.kutu(0, -.75, BOY + 6.0, 24.0, .1, 10.0, Color("9b8560"))
	for i in 9: d.koni(-9.0 + i * 2.3, -.7, BOY + 7.0 + (i % 3), 1.0, 2.4 + (i % 4) * .4, Color("3f5530"), 6, Color("557040"))
	var dm := MeshInstance3D.new()
	dm.mesh = d.bitir()
	_kok.add_child(dm)
	_isik = OmniLight3D.new()
	_isik.position = Vector3(0, 1.6, -.4)
	_isik.light_color = Color(1.0, .82, .6)
	_isik.light_energy = 3.0
	_isik.omni_range = 5.0
	_kok.add_child(_isik)
	var ikinci := OmniLight3D.new()
	ikinci.position = Vector3(0, 1.5, 1.6)
	ikinci.light_color = Color(.75, .86, 1.0)
	ikinci.light_energy = 1.8
	ikinci.omni_range = 4.0
	_kok.add_child(ikinci)
	# Oyuncunun dizleri, botları ve eldivenli elleri.
	var o := Modeller.Kurucu.new()
	for sx in [-.13, .13]:
		o.kutu(KOLTUK.x + sx, .42, -1.62, .15, .13, .44, Color("5f5c3b"))
		o.kutu(KOLTUK.x + sx, .06, -1.38, .13, .4, .13, Color("5f5c3b"))
		o.kutu(KOLTUK.x + sx, 0, -1.32, .15, .12, .26, Color("17150f"))
		o.kutu(KOLTUK.x + sx, .55, -1.62, .09, .08, .12, Color("2b2c20"))
	o.kutu(KOLTUK.x, .57, -1.48, .09, .09, .6, Color("1c1d1a"))
	var om := MeshInstance3D.new()
	om.mesh = o.bitir()
	_kok.add_child(om)
	for i in TIM.size():
		var t: Array = TIM[i]
		var f := Modeller.figur_dugum("komando", Modeller.OTUR, i, t[3])
		f.scale = Vector3.ONE * .92
		f.position = Vector3(t[0], -.1, t[1])
		f.rotation.y = PI / 2 if t[0] > 0 else -PI / 2
		_kok.add_child(f)
		_adam.append({"d": f, "yaw": f.rotation.y, "ad": t[2], "esya": t[3], "faz": i * 1.7, "soz": t[4], "no": i, "bas": f.position})

func _ad_kur() -> void:
	_ad = Label3D.new()
	_ad.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_ad.no_depth_test = true
	_ad.pixel_size = .0016
	_ad.font_size = 48
	_ad.outline_size = 14
	_ad.modulate = Color("ffd257")
	_ad.visible = false
	_kok.add_child(_ad)

func _poz(a: Dictionary, poz: int, faz: float) -> void:
	var mm: MultiMesh = a.d.multimesh
	mm.set_instance_color(0, Color(1, 1, 1, poz + .97))
	mm.set_instance_custom_data(0, Modeller.ozel_birim(poz, faz, a.esya, Uniforma.fark(a.no)))

## Replik: altyazı, konuşanın adı ve telefonda Türkçe ses varsa sesli okuma.
func _soyle(kim: int, kime: int, soz: String) -> void:
	_konusan = kim
	_dinleyen = kime
	var ad: String = TIM[kim][2] if kim >= 0 else "Merkez (telsiz)" if kim == -1 else ""
	_yaz(("%s: %s" % [ad, soz]) if ad != "" else soz)
	if kim == -1: Ses.telsiz()
	if kim > -3 and Oyun.k.ses and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var sesler := DisplayServer.tts_get_voices_for_language("tr")
		if not sesler.is_empty():
			_sesli = true
			DisplayServer.tts_speak(soz, sesler[0], 70, PERDE[kim + 1], 1.12, 0, true)

## Konuşan dinleyene döner, dinleyen konuşana bakar; öbürleri arada bir çevresine.
func _bakis(i: int, a: Dictionary, dt: float) -> void:
	var hedef = null
	if t < _soz_bit:
		var kim := -9
		if i == _konusan: kim = _dinleyen
		elif _konusan >= -1: kim = _konusan
		if kim >= 0 and kim != i: hedef = _adam[kim].bas
		elif kim == -2: hedef = Vector3(KOLTUK.x, 0, KOLTUK.z)
	var yaw: float = a.yaw + sin(t * (.35 + i * .07) + a.faz * 2.0) * .3
	if hedef != null:
		var f: Vector3 = hedef - a.bas
		yaw = a.yaw + clampf(angle_difference(a.yaw, atan2(-f.x, -f.z)), -1.0, 1.0)
	var d: Node3D = a.d
	d.rotation.y = lerp_angle(d.rotation.y, yaw, minf(1.0, dt * 6.0))
	# Konuşurken baş ve gövde hafifçe oynar.
	d.rotation.x = sin(t * 9.0) * .025 if i == _konusan and t < _soz_bit else 0.0

func ilerle(dt: float) -> void:
	if _bitti: return
	t += dt
	toplam += dt
	if t >= SON: return bitir()
	kam.h_offset = 0
	kam.v_offset = 0
	_motor -= dt
	if _motor <= 0 and t < FREN + 1.5:
		_motor = .32
		Ses.gurultu("sis", .35, .04, .18)
	if t < DIS_SN: _disari(dt)
	else: _icerisi(dt)
	_kara.color.a = clampf(maxf(1.0 - t / .5, maxf(1.0 - absf(t - DIS_SN) / .45, 1.0 - (SON - t) / .6)), 0.0, 1.0)
	if _soz < AKIS.size() and t >= AKIS[_soz][0]:
		_soyle(AKIS[_soz][1], AKIS[_soz][2], AKIS[_soz][3])
		_soz += 1
	_harf += dt * 52
	_metin.visible_characters = int(_harf)
	_kutu.modulate.a = 1.0 if t < DIS_SN or t < _soz_bit else 0.0

func _yaz(yazi: String) -> void:
	_metin.text = yazi
	_harf = 0.0
	_soz_bit = t + 3.0
	Ses.ton(900, 940, .08, .2)

## Konvoy dağ yolunda: önce yukarıdan, sonra öndeki aracın tekerlek hizasından.
func _disari(dt: float) -> void:
	var z: float = Karayel.BAS_Z + (DIS_SN - t) * 4.5
	for i in s.konvoy.zirhlar.size():
		var a: Dictionary = s.konvoy.zirhlar[i]
		a.p = Vector2(DagHarita.orta(z + i * 10.0), z + i * 10.0)
		if s.efekt.adet(9, dt) > 0: s.efekt.toz(s.efekt.v3(a.p + Vector2(randf_range(-1.2, 1.2), 3.0), s.yer_y(a.p) + .25), Vector3(0, .7, 1.6), 1, Color(.76, .64, .46, .45), 2.6)
	var on: Dictionary = s.konvoy.zirhlar[0]
	var y: float = s.yer_y(on.p)
	var u := Vector3(on.p.x, y, on.p.y)
	kam.near = .3
	if t < 7.0:
		var k := smoothstep(0.0, 7.0, t)
		kam.fov = 48
		kam.look_at_from_position(u + Vector3(14.0, 30.0, -46.0).lerp(Vector3(9.0, 11.0, -20.0), k), u + Vector3(0, 1.0, 6.0))
	else:
		var k := (t - 7.0) / (DIS_SN - 7.0)
		kam.fov = 52
		var sars := sin(t * 31.0) * .025
		kam.look_at_from_position(u + Vector3(8.0 - k * 1.5, 1.6 + sars, -8.0 + k * 9.0), u + Vector3(0, 1.3, 1.0 + k * 3.0))

func _icerisi(dt: float) -> void:
	for i in s.konvoy.zirhlar.size(): s.konvoy.zirhlar[i].p = _yol_z[i]
	var yolda := t < FREN
	var sars := (sin(t * 13.0) * .012 + sin(t * 29.0) * .006 + maxf(0.0, sin(t * 1.9)) * sin(t * 23.0) * .018) * (1.0 if yolda else maxf(0.0, 1.0 - (t - FREN) / 1.2))
	# Frende herkes öne savrulur, sonra oturur.
	var fren := 0.0
	if t > FREN and t < FREN + 1.6: fren = sin((t - FREN) * 5.0) * exp(-(t - FREN) * 2.2)
	_rampa.rotation.x = 1.9 * smoothstep(KAPI + .4, KAPI + 1.8, t)
	_isik.light_energy = 3.0 + 1.5 * smoothstep(KAPI + .4, KAPI + 1.8, t)
	if t >= KAPI and t - dt < KAPI: Ses.gurultu("silah", .12, .8, .25)
	for i in _adam.size():
		var a: Dictionary = _adam[i]
		var d: Node3D = a.d
		var sira: float = IN + (_adam.size() - 1 - i) * INIS      # kapıya en yakın olan önce
		if t < sira:
			d.position = a.bas + Vector3(0, sars * (1.0 + i % 3 * .4), -fren * .1)
			d.rotation.z = sin(t * (.9 + i * .13) + a.faz) * .03 + sars * .7
			_bakis(i, a, dt)
			_poz(a, Modeller.OTUR, t * 1.2 + a.faz)
			continue
		var x: float = t - sira
		d.rotation.z = 0.0
		d.rotation.x = 0.0
		if x < 1.1:
			var k := smoothstep(0.0, 1.1, x)
			var h := Vector3(0, -.06, BOY - .1)
			var orta := Vector3(0, -.06, a.bas.z + .25)      # önce koridora çıkar, sonra kapıya yürür
			var p: Vector3 = a.bas.lerp(orta, k * 2.0) if k < .5 else orta.lerp(h, k * 2.0 - 1.0)
			d.position = p
			var yon: Vector3 = h - p
			d.rotation.y = lerp_angle(d.rotation.y, atan2(-yon.x, -yon.z) if yon.length() > .1 else PI, minf(1, dt * 9.0))
			_poz(a, Modeller.EGIL_YURU if x > .25 else Modeller.COMEL, t * 7.0 + a.faz)
		else:
			var k := clampf((x - 1.1) / .8, 0.0, 1.0)
			d.rotation.y = PI
			d.position = Vector3(0, -.06 - k * .66, BOY - .1 + k * 2.2)
			_poz(a, Modeller.ATLA, clampf((x - 1.1) / .9, 0.0, 1.0))
			d.visible = x < 2.3
	var konusur := _konusan >= 0 and t < _soz_bit and t < IN
	_ad.visible = konusur and _adam[_konusan].d.position.distance_to(KOLTUK) > 1.6      # burnunun dibinde ad koca görünür
	if konusur:
		_ad.text = TIM[_konusan][2]
		_ad.position = _adam[_konusan].d.position + Vector3(0, 1.28, 0)
	# Oyuncu kendi bakmıyorsa başı konuşana doğru hafifçe döner.
	if t - _elle > 3.0 and t < CIK:
		var h := 0.0
		if konusur:
			var f: Vector3 = _adam[_konusan].bas - Vector3(KOLTUK.x, 0, KOLTUK.z)
			h = clampf(angle_difference(PI, atan2(-f.x, -f.z)) * .8, -.45, .45)
		_yaw = lerp_angle(_yaw, h, minf(1.0, dt * 2.5))
	var goz := IC + KOLTUK + Vector3(0, sars, fren * .14)
	var bakis := Basis.from_euler(Vector3(_egim, _yaw + PI, 0))
	kam.near = .06
	kam.fov = 90 if get_viewport_rect().size.y > get_viewport_rect().size.x else 68      # dar ekranda iki sıra da görünsün
	if t < CIK: kam.look_at_from_position(goz, goz - bakis.z)
	else:
		# Koltuktan kalkıp rampadan iner: önce botlar, sonra ufuk.
		var k := smoothstep(CIK, SON - .3, t)
		var p := goz.lerp(IC + Vector3(0, 1.35, .9), minf(1.0, k * 2.2)).lerp(IC + Vector3(0, .75, BOY + 2.4), maxf(0.0, k * 2.0 - 1.0))
		var bk := IC + Vector3(0, .3, BOY + 3.0 + maxf(0.0, k - .6) * 12.0)
		kam.look_at_from_position(p, bk)

func _gui_input(e: InputEvent) -> void:
	if t < DIS_SN: return
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_yaw = clampf(_yaw + e.relative.x * .006, -1.7, 1.7)
		_egim = clampf(_egim + e.relative.y * .005, -.9, .45)
		_suruk += e.relative.length()
		_elle = t
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if e.pressed: _suruk = 0.0
		elif _suruk < 12.0: _konus(e.position)

## Dokunulan komando kısa bir şey söyler.
func _konus(p: Vector2) -> void:
	for a in _adam:
		if not a.d.visible or t >= IN: continue
		var bas: Vector3 = a.d.global_position + Vector3(0, .95, 0)
		if kam.is_position_behind(bas) or kam.unproject_position(bas).distance_to(p) > get_viewport_rect().size.y * .09: continue
		_soyle(a.no, -2, a.soz[int(t) % a.soz.size()])
		return

func bitir() -> void:
	if _bitti: return
	for i in s.konvoy.zirhlar.size(): s.konvoy.zirhlar[i].p = _yol_z[i]
	if _sesli: DisplayServer.tts_stop()
	_kok.queue_free()
	kam.near = .4
	super()
