extends Node
const UI = preload("res://betik/arayuz.gd")
# "Sen olsan ne yapardın?" — sahte konvoy kısa filmi (9:16, arayüzsüz). Oyuna dahil değildir.
# Meydan47_Godot/ içinden:
#   xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 --resolution 1080x1920 \
#     -s ../kaynak/video/vip_film.gd -- <kare_klasoru> [an,an,...]
const SURE := 24.0
const PLAN := [0.0, 1.6, 3.0, 5.22, 8.72, 10.29, 12.84, 15.40, 17.95, 19.55, 20.35, 21.0]
const SERIT := 45.0

var a; var s; var k; var kam: Camera3D; var O
var on: Dictionary; var mA: Dictionary; var mB: Dictionary; var kuyruk: Dictionary
var ikinci: Toren
var kabinli
var dolgu: DirectionalLight3D
var kamyon: MeshInstance3D
var z0 := 0.0; var yan0 := 0.0; var kopru := 0.0; var kamyon_z := 0.0
var t := 0.0
var perde: ColorRect; var yazi: Label; var alt: Label; var ust_bant: ColorRect; var alt_bant: ColorRect
var adamlar: Array = []
var _bitti_toren := false

class Cift extends Toren:
	var es: Toren
	var es_arac: Dictionary
	func ciz() -> void:
		super()
		if es == null: return
		var asil: Dictionary = k.makam      # ikiz konuk kendi aracının yanında çizilir
		k.makam = es_arac
		es.ciz()
		k.makam = asil

func _ready(): _g.call_deferred()

## Arabaların yol boyunca gittiği mesafe: 5,3'te kalkar, 8 m/s² yerine yumuşak 4 m/s², 14 m/s'de sabitlenir.
func yol(an: float, gec := 0.0) -> float:
	var u := maxf(0.0, an - 5.3 - gec)
	var h := 14.0 / 4.5
	var d := 2.25 * u * u if u < h else 2.25 * h * h + 14.0 * (u - h)
	# Pusu: 19,4'te sert fren.
	var f := an - 19.4
	if f > 0.0:
		var dur := minf(f, 1.25)
		d -= .5 * 11.2 * dur * dur + 14.0 * maxf(0.0, f - 1.25)
	return d

func _koy(x: Dictionary, p: Vector2, hz: float, aci: float, egil := 0.0, yat := 0.0) -> void:
	x.p = p; x.hp = p; x.onc = p; x.ha = aci; x.hz = hz; x.hareket = hz > .1
	x.dugum.position.x = p.x
	x.dugum.position.z = p.y
	x.dugum.rotation = Vector3(egil, aci, yat)

## i: 0 öncü · 1 makam A · 2 makam B · 3 kuyruk. yan: şeritten yana kayma.
func _yer(x: int, d: float, an: float) -> Vector2:
	var sira: float = [0.0, 9.0, 18.0, 27.0][x]
	var yanx := yan0 * (1.0 - smoothstep(0.0, SERIT, d))
	# İki makam yan yana gelir, köprünün altında yer değiştirir.
	var yan_yana := smoothstep(8.8, 10.6, an)
	var takas := smoothstep(13.5, 14.5, an)
	if x == 1: yanx += 4.6 * yan_yana * (1.0 - takas); sira += 4.5 * yan_yana
	if x == 2: yanx += 4.6 * yan_yana * takas; sira -= 4.5 * yan_yana
	# Pusu anı: iki makam iki yana açılır.
	var kac := smoothstep(19.7, 21.0, an)
	if x == 1: yanx -= 2.6 * kac
	if x == 2: yanx += 3.4 * kac
	var z := z0 + sira - d
	return Vector2(Yol.kay(k, z) + yanx, z)

func _araclar() -> void:
	var l := [on, mA, mB, kuyruk]
	for i in 4:
		var gec: float = i * .3
		var d := yol(t, gec)
		var p := _yer(i, d, t)
		var f := _yer(i, d + 1.2, t + .08) - p
		if t < 5.3 + gec or f.length() < .05: f = Vector2(0, -1)
		var v := (yol(t + .03, gec) - yol(t - .03, gec)) / .06
		var iv := (yol(t + .1, gec) - 2.0 * d + yol(t - .1, gec)) / .01
		_koy(l[i], p, v, atan2(-f.x, -f.y), clampf(iv * .0035, -.04, .016), 0.0)

func _g():
	var arg := OS.get_cmdline_user_args()
	var cik: String = arg[0]; DirAccess.make_dir_recursive_absolute(cik)
	var anlar: Array = Array(arg[1].split(",")).map(func(x): return float(x)) if arg.size() > 1 else []
	O = get_tree().root.get_node("Oyun"); O.kayit_acik = false; O.k.ses = false; O.k.sinema = 0; O.k.plan = false; O.k.rehber = 99; O.k.yerlesim = 0; O.k.kalite = 2
	seed(98)
	a = load("res://ana.tscn").instantiate(); get_tree().root.add_child(a); await get_tree().process_frame
	a.kapat_pencere(); a._kilit = true
	O.k.vardiya = 3; O.vardiya_baslat()
	var r = O.yeni_satir(98); r.yontem = "calm"; r.birim = O.veri.ihbar[98].fleet.duplicate()
	a._saha_ac(r); await get_tree().process_frame; a.kapat_pencere()
	s = a.saha; k = s.konvoy
	a.set_process(false)
	for c in a.get_children():
		if c is CanvasItem: c.visible = false
	get_tree().root.msaa_3d = Viewport.MSAA_4X; get_tree().root.scaling_3d_scale = 1.0
	kam = a.kam

	on = k._konvoy[0]; mA = k._konvoy[1]; mB = k._konvoy[2]; kuyruk = k._konvoy[3]
	# İkinci, birebir aynı makam: arkadaki koruma aracı sahneden çıkar, yerine yeni bir makam kurulur.
	mB.dugum.visible = false
	s.araclar.erase(mB)
	mB = k._arac(Konvoy.MAKAM, Vector2(0, 0), 0.0)
	mB.dugum.mesh = Modeller.arac(97); mB.lamba = 97
	s.araclar.append(mB)
	k._konvoy[2] = mB
	z0 = k.oncu_z; yan0 = k.kenar - Yol.kay(k, z0)
	_araclar()
	# İki kapı, iki konuk: aynı uğurlama iki araçta birden oynar.
	var t1 := Cift.new(k); t1.ev = k.toren.ev
	k.toren = t1
	t1.basla()
	var asil: Dictionary = k.makam
	k.makam = mB
	ikinci = Toren.new(k); ikinci.ev = t1.ev
	ikinci.basla()
	k.makam = asil
	t1.es = ikinci
	t1.es_arac = mB

	kopru = _yer(1, yol(14.0, .3), 14.0).y
	_kopru_kur()
	kamyon_z = z0 - yol(21.2) - 13.0
	kamyon = s._dekor(Doga.trafikte(13), Vector2(14, kamyon_z), 0.0)
	kamyon.scale = Vector3.ONE * 1.35
	kamyon.visible = false
	for i in 5:
		var d_: Dictionary = k._dusman(Vector2(Yol.kay(k, kamyon_z) - 4.0 + i * 2.4, kamyon_z + 2.6 + (i % 2) * 1.2))
		d_.yon = PI
		adamlar.append(d_)

	dolgu = DirectionalLight3D.new()
	dolgu.light_color = Color("a9c0ff"); dolgu.light_specular = .6
	dolgu.rotation_degrees = Vector3(-8, 12, 0)
	kam.add_child(dolgu)
	_ortu()

	kabinli = KonvoyGiris.new()
	kabinli.s = s; kabinli.kam = kam; kabinli.dikey = true; kabinli._k = k; kabinli._arac = on; kabinli._dolgu = dolgu
	kabinli._kur_kabin()
	kabinli._kabin.visible = false

	var kare := 0
	while kare < int(SURE * 30):
		t = kare / 30.0
		var cek: bool = anlar.is_empty() or (not anlar.is_empty() and t + .02 >= anlar[0])
		RenderingServer.render_loop_enabled = cek
		_kare(1.0 / 30.0)
		await get_tree().process_frame
		if cek:
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_jpg("%s/f%05d.jpg" % [cik, kare], .95)
			if not anlar.is_empty():
				anlar.pop_front()
				if anlar.is_empty(): break
		kare += 1
	print("BITTI ", kare)
	get_tree().quit()

func _kare(dt: float) -> void:
	s._zaman += dt
	k.trafik(dt)
	_araclar()
	_torenler()
	_pusu(dt)
	s.cakar_isigi(mA.p)
	s.ciz()
	s.efekt.ilerle(mA.p.y)
	_kamera(dt)
	_ortu_ciz()

func _torenler() -> void:
	if _bitti_toren: return
	if t >= 5.22:
		_bitti_toren = true
		k.toren._kapandi = true; ikinci._kapandi = true
		k.toren.bitir(); ikinci.bitir()
		return
	var o: float = 8.2 + t * .47 if t < 3.0 else remap(t, 3.0, 5.22, Toren.VARIS, Toren.KAPANDI - .02)
	for x in [[k.toren, mA], [ikinci, mB]]:
		var asil: Dictionary = k.makam
		k.makam = x[1]
		x[0].ilerle(o)
		var c: Vector2 = x[1].p
		if o >= 8.9 and o < 12.0:
			var u: Dictionary = x[0]._adam[0]
			u.p = Vector2(c.x + 1.95, c.y - .75); u.yon = PI * .8; u.hareket = false
		for i in 2:
			var u: Dictionary = x[0]._adam[1 + i]
			u.p = c + Vector2(2.8 + i * 1.4, -2.6 - i * 1.0); u.hareket = false; u.yon = -PI * .5 + sin(t * 1.7 + i * 2.0) * .8
		k.makam = asil

## Kamyon emniyet şeridinden yolu keser; arkasından silahlılar çıkar.
func _pusu(dt: float) -> void:
	if t < 17.9: return
	kamyon.visible = true
	var g := smoothstep(18.0, 19.8, t)
	var x := lerpf(14.0, 1.5, g)
	kamyon.position = Vector3(Yol.kay(k, kamyon_z) + x, 0, kamyon_z)
	kamyon.rotation.y = lerpf(0.0, PI * .5, smoothstep(18.0, 19.5, t))
	if t < 19.6: return
	for i in adamlar.size():
		var d: Dictionary = adamlar[i]
		var kalk := 19.6 + i * .12
		if t < kalk: continue
		if not d in k.dusman:
			k.evre = "pusu"
			k.dusman.append(d)
		if t > 19.9 and fmod(t * 7.0 + i * .7, 1.0) < .2:
			d.ates_an = s._zaman
			var agiz := Vector3(d.p.x, 1.35, d.p.y + .8)
			var hedef := Vector3(on.p.x + randf_range(-1.5, 1.5), randf_range(.6, 1.6), on.p.y)
			s.efekt.namlu(agiz, (hedef - agiz).normalized())
			s.efekt.mermi_izi(agiz, hedef, true)
	for x_ in [on, mA, mB]:
		if t > 19.4 and t < 20.7: s.efekt.toz(Vector3(x_.p.x, .15, x_.p.y + 2.0), Vector3(0, .6, 1.5), 3, Color(.8, .78, .74, .45), .8)

func _kopru_kur() -> void:
	var b := Modeller.Kurucu.new()
	var beton := Color("a9a69d")
	for x in [-27.0, -8.9, 15.5]:
		for q in [-7.0, 7.0]: b.kutu(x, 0, q, 1.4, 5.6, 2.4, beton)
	b.kutu(-5.8, 5.6, 0, 46, .9, 18, beton)
	b.kutu(-5.8, 5.4, 0, 46, .2, 17.4, Color("6f6d66"))
	for q in [-8.8, 8.8]:
		b.kutu(-5.8, 6.5, q, 46, .1, .2, Color("8b949d"))
		b.kutu(-5.8, 7.05, q, 46, .1, .12, Color("8b949d"))
		for i in 23: b.kutu(-28.0 + i * 2.0, 6.5, q, .1, .6, .1, Color("8b949d"))
	s._dekor(b.bitir(), Vector2(Yol.kay(k, kopru), kopru), 0.0)

func _bak(yer: Vector3, hedef: Vector3, fov: float, yakin := .1) -> void:
	kam.near = yakin
	kam.fov = fov
	dolgu.light_energy = .45
	kam.look_at_from_position(yer, hedef)

func _v(x: Dictionary, y := 0.0) -> Vector3: return Vector3(x.p.x, y, x.p.y)

func _kamera(dt: float) -> void:
	var no_ := 0
	while no_ < PLAN.size() - 1 and t >= PLAN[no_ + 1]: no_ += 1
	var son: float = PLAN[no_ + 1] if no_ < PLAN.size() - 1 else SURE
	var kk := clampf((t - PLAN[no_]) / (son - PLAN[no_]), 0.0, 1.0)
	var y := smoothstep(0.0, 1.0, kk)
	var ic := no_ == 7 or no_ == 8
	kabinli._kabin.visible = ic
	on.dugum.visible = not ic
	kam.h_offset = 0; kam.v_offset = 0
	Isik.golge(s.gunes, 40.0)
	match no_:
		0, 1:      # aynı kadraj iki kez: iki konuk, iki kapı
			var m := _v(mA if no_ == 0 else mB)
			_bak(m + Vector3(5.6 - .7 * y, .5 + .25 * y, 2.6), m + Vector3(1.6, .95, .9), 52.0 - 4.0 * y)
		2:      # iki kapı aynı vuruşta kapanır
			var sars := sin(t * 70.0) * .015 * maxf(0.0, 1.0 - (t - 5.2) / .2) if t > 5.2 else 0.0
			var m := _v(mB)
			_bak(m + Vector3(6.4 - .6 * y, 2.3 + .3 * y, 7.4 - .8 * y), m + Vector3(.6, 1.0 + sars, -3.4), 50.0)
		3:      # ızgaradan bütün konvoya
			var g := smoothstep(.9, 3.5, t - PLAN[3])
			var burun := _v(on) + Vector3(0, 0, -2.5)
			var yer := burun + Vector3(0, .34, -2.4).lerp(Vector3(-4.6, 6.0, -9.0), g)
			_bak(yer, (burun + Vector3(0, .65, 0)).lerp(_v(mA, .8).lerp(_v(mB, .8), .5), g), lerpf(44.0, 56.0, g))
		4:      # tekerlek
			var u := _v(on)
			_bak(u + Vector3(-4.6 + .5 * y, .7, -4.4 + 1.2 * y), u + Vector3(-.6, .75, -1.0), 54.0)
		5:      # iki ikiz yan yana, önden
			var orta := _v(mA).lerp(_v(mB), .5)
			var one := minf(mA.p.y, mB.p.y)
			var yer := Vector3(orta.x, 1.25 + .5 * y, one - 13.0 + 2.0 * y)
			_bak(yer, orta + Vector3(0, .9, 0), 40.0)
		6:      # köprünün üstünden: altında yer değiştirirler
			_bak(Vector3(Yol.kay(k, kopru) + 2.3, 34.0 - 3.0 * y, kopru - 27.0 + 2.0 * y), Vector3(Yol.kay(k, kopru) + 2.3, 0.0, kopru + 1.0), 56.0, .5)
		7, 8:
			kabinli.t = t
			kabinli._ic(6 if no_ == 7 else 7, kk, _v(on), on, dt)
			if no_ == 8:
				var hedef := Vector3(kamyon.position.x, 1.4, kamyon.position.z)
				kam.look_at(kam.global_position.lerp(hedef, 1.0))
				kam.fov = lerpf(62.0, 44.0, y)
		9:      # öncünün arkasından: yol kapalı
			var u := _v(on)
			var sars := Vector3(sin(t * 41.0), sin(t * 53.0), 0) * .05
			_bak(u + Vector3(2.6, 1.5, 6.5 - 1.0 * y) + sars, Vector3(Yol.kay(k, kamyon_z) + 1.0, 1.2, kamyon_z) + sars, 50.0)
		10:      # tepeden: ikizler iki yana açılır
			var orta := _v(mA).lerp(_v(mB), .5)
			_bak(orta + Vector3(0, 17.0 - 2.0 * y, 9.0), orta + Vector3(0, 0, -4.0), 54.0, .5)
		_:
			pass

func _golge_yazi(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .8))
	l.add_theme_constant_override("outline_size", 10)

func _ortu() -> void:
	var ui := CanvasLayer.new(); get_tree().root.add_child(ui)
	var W: Vector2 = get_tree().root.get_visible_rect().size
	var olcek := W.x / 1080.0
	perde = ColorRect.new(); perde.color = Color.BLACK; perde.size = W; ui.add_child(perde)
	yazi = UI.baslik("", int(92 * olcek))
	alt = UI.etiket("", int(44 * olcek), Color.WHITE, true)
	for l in [yazi, alt]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size = Vector2(W.x * .9, W.y * .2)
		l.position.x = W.x * .05
		_golge_yazi(l)
		ui.add_child(l)

func _ortu_ciz() -> void:
	var W: Vector2 = get_tree().root.get_visible_rect().size
	var p := maxf(0.0, 1.0 - t / .3)
	p = maxf(p, 1.0 - absf(t - 15.40) / .1)
	if t >= 21.0: p = 1.0
	perde.color.a = clampf(p, 0.0, 1.0)
	yazi.text = ""; alt.text = ""
	yazi.position.y = W.y * .08
	alt.position.y = W.y * .72
	if t >= 3.2 and t < 5.0: yazi.text = "HANGİSİ GERÇEK?"
	if t >= 14.5 and t < 15.3: yazi.text = "ŞİMDİ HANGİSİNDE?"
	if t >= 15.6 and t < 18.45: alt.text = "Bugün yollar biraz fazla sakin, fark ettin mi?"
	if t >= 18.5 and t < 19.55: alt.text = "Bir dakika… Yavaşla."
	if t >= 19.6 and t < 21.0: alt.text = "İleride bir şey var. Dur, dur!"
	if t >= 21.5:
		yazi.position.y = W.y * .34
		yazi.text = "SEN OLSAN HANGİSİNİ KORURDUN?"
		yazi.modulate.a = smoothstep(21.5, 21.9, t)
	else: yazi.modulate.a = 1.0
	if t >= 22.4:
		alt.position.y = W.y * .56
		alt.text = "MEYDAN 47"
