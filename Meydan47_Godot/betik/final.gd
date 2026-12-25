class_name Final
extends Control
## Hikâyenin sonu: karakol önünde gece töreni. Üç kısa plan, ardından havai fişek ve kariyer dökümü.
## Karakol sahnesinin üstüne kurulur; kapanınca ana ekran karakolu yeniden kurar.

signal bitti(ne: String)      # "devam" ya da "sezon"

const A = preload("res://betik/arayuz.gd")
const SAF := ["police", "shield", "police", "rapid", "special", "gendarme", "joh", "gas"]
const RENK := ["ffd257", "ff5a4a", "5ab4ff", "7dffb0", "ffffff", "ff9a3d"]
const N := 640

var kam: Camera3D
var kok: Node3D
var dikey := false
var pay := Vector4.ZERO
var no := 0
var t := 0.0
var _z := 0.0
var _saf := []                # {mm, tip, faz}
var _halk: Array = []
var _fis: MultiMesh
var _par := []                # {p, h, o, sn, c, b}
var _sonraki := 0.0
var _metin: Label
var _kara: ColorRect
var _panel: Control
var _gec: Button
var _plan := [
	{"sn": 5.2, "k0": Vector3(15, 13, 47), "k1": Vector3(5, 8, 39), "b0": Vector3(0, 3, 0), "b1": Vector3(0, 3.4, 0), "fov": 40.0, "m": "Rauf Karsel gözaltında."},
	{"sn": 5.0, "k0": Vector3(-9, 1.75, 24.6), "k1": Vector3(6.5, 1.75, 24.2), "b0": Vector3(-5.5, 1.5, 16), "b1": Vector3(3.5, 1.5, 16), "fov": 38.0, "m": "Kırlangıçlar dağıldı. Liman yeniden çalışıyor."},
	{"sn": 4.6, "k0": Vector3(8, 2.5, 38.5), "k1": Vector3(-5, 3.3, 38.5), "b0": Vector3(1, 6.5, 0), "b1": Vector3(0, 7.5, 0), "fov": 48.0, "m": ""},
	{"sn": 9999.0, "k0": Vector3(0, 5, 41), "k1": Vector3(0, 9, 52), "b0": Vector3(0, 6, 0), "b1": Vector3(0, 11, 0), "fov": 46.0, "m": ""}]

func kur(sahne: Node3D, kamera: Camera3D, dik: bool, bosluk: Vector4) -> void:
	kok = sahne
	kam = kamera
	dikey = dik
	pay = bosluk
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_plan[2].m = "Kent bu gece huzurla uyuyor." if Oyun.k.guven < 80 else "Kent sokakta, bu kez teşekkür etmek için."
	_gece()
	_toren()
	_kara = ColorRect.new()
	_kara.color = Color.BLACK
	_kara.mouse_filter = MOUSE_FILTER_IGNORE
	_kara.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_kara)
	_metin = A.baslik("", 27 if dikey else 38)
	_metin.add_theme_color_override("font_outline_color", Color("05090fcc"))
	_metin.add_theme_constant_override("outline_size", 10)
	_metin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_metin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_metin.mouse_filter = MOUSE_FILTER_IGNORE
	_metin.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_metin.grow_vertical = GROW_DIRECTION_BEGIN
	_metin.offset_left = 24 + pay.x
	_metin.offset_right = -24 - pay.z
	_metin.offset_bottom = -34 - pay.w
	add_child(_metin)
	_gec = A.dugme("Geç", _sona)
	_gec.focus_mode = FOCUS_NONE
	_gec.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_gec.grow_horizontal = GROW_DIRECTION_BEGIN
	_gec.custom_minimum_size = Vector2(84, 40)
	_gec.offset_right = -18 - pay.z
	_gec.offset_left = -18 - pay.z
	_gec.offset_top = 10 + pay.y
	add_child(_gec)
	Ses.zafer()
	_ac()

func _gece() -> void:
	Modeller.gokyuzu(true)
	for w in kok.find_children("*", "WorldEnvironment", true, false):
		var e: Environment = w.environment
		Isik.ortam(e, Color("6f84c4"), Color("55608c"), Color("4a4656"), 1.15, true)
		Isik.ton(e, true, Oyun.k.kalite, 1.15)
		e.fog_light_color = Color("263157")
	for l in kok.find_children("*", "DirectionalLight3D", true, false):
		l.light_color = Color("a9bcf0")
		l.light_energy = .85
	# Avludaki araçlar çakarlarını yakar.
	for d in kok.get_children():
		if not d.has_meta("arac"): continue
		var pr := Modeller.parilti(d.get_meta("arac"))
		Modeller.deger(d, "tepe", 1.0)
		Modeller.deger(d, "faz", d.position.x * .7)
		if pr == null: continue
		Modeller.deger(pr, "boy", 2.6)
		Modeller.deger(pr, "faz", d.position.x * .7)
		d.add_child(pr)
	# Törenin üstüne düşen sıcak projektörler.
	for x in [[Vector3(-11, 8.5, 26), Vector3(-4, 0, 15)], [Vector3(11, 8.5, 26), Vector3(4, 0, 15)], [Vector3(0, 9, 8), Vector3(0, 0, 33)]]:
		var s := SpotLight3D.new()
		s.light_color = Color("ffe0a8")
		s.light_energy = 5.5
		s.spot_range = 36
		s.spot_angle = 44
		s.shadow_enabled = false
		kok.add_child(s)
		s.look_at_from_position(x[0], x[1])

func _dizi(tip: String, yer: Array, eylem: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = Modeller.figur(tip, tip.begins_with("h:"))
	mm.instance_count = yer.size()
	for i in yer.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yer[i][1]), yer[i][0]))
		mm.set_instance_color(i, Color(1, 1, 1, eylem + .97))
	var d := MultiMeshInstance3D.new()
	d.multimesh = mm
	kok.add_child(d)
	_saf.append({"mm": mm, "tip": tip, "ey": eylem, "n": yer.size()})

func _toren() -> void:
	for i in SAF.size():
		var l := []
		var x := (i - (SAF.size() - 1) * .5) * 3.1
		for j in 3: for m in 3: l.append([Vector3(x + (m - 1) * .92, .05, 16.0 + j * 1.35), PI])
		_dizi(SAF[i], l, Modeller.DUR if SAF[i] in ["shield"] else Modeller.SELAM)
	_dizi("chief", [[Vector3(0, .05, 14.0), PI]], Modeller.SELAM)
	var r := RandomNumberGenerator.new()
	r.seed = 47
	for b in ["kisa", "uzun", "bere2", "baret"]:
		var l := []
		for i in 6 if b == "baret" else 20: l.append([Vector3(r.randf_range(-16, 16), .1, 27.0 + r.randf() * 6.0), r.randf_range(-.3, .3)])
		_dizi("h:" + b, l, Modeller.TAHRIK if b != "uzun" else Modeller.TESLIM)
	var ku := QuadMesh.new()
	ku.size = Vector2.ONE
	var ma := StandardMaterial3D.new()
	ma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ma.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ma.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ma.billboard_keep_scale = true
	ma.vertex_color_use_as_albedo = true
	ma.disable_fog = true
	var gr := GradientTexture2D.new()
	gr.width = 32
	gr.height = 32
	gr.fill = GradientTexture2D.FILL_RADIAL
	gr.fill_from = Vector2(.5, .5)
	gr.fill_to = Vector2(1, .5)
	gr.gradient = Gradient.new()
	gr.gradient.offsets = PackedFloat32Array([0, .25, 1])
	gr.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, .6), Color(1, 1, 1, 0)])
	ma.albedo_texture = gr
	ku.material = ma
	_fis = MultiMesh.new()
	_fis.transform_format = MultiMesh.TRANSFORM_3D
	_fis.use_colors = true
	_fis.mesh = ku
	_fis.instance_count = N
	_fis.visible_instance_count = 0
	_fis.custom_aabb = AABB(Vector3(-80, 0, -80), Vector3(160, 80, 160))
	var d := MultiMeshInstance3D.new()
	d.multimesh = _fis
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kok.add_child(d)

func _ac() -> void:
	t = 0.0
	_metin.text = _plan[no].m
	if no == _plan.size() - 1: _dokum()

func _sona() -> void:
	if no >= _plan.size() - 1: return
	no = _plan.size() - 1
	_ac()

func _patlat() -> void:
	var m := Vector3(randf_range(-24, 24), randf_range(17, 29), randf_range(-26, -12))
	var c := Color(RENK.pick_random())
	var hiz := randf_range(13.0, 19.0)
	for i in 90:
		if _par.size() >= N: return
		var y := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
		_par.append({"p": m, "h": y.normalized() * hiz * randf_range(.75, 1.05), "o": randf_range(1.3, 2.1), "sn": 0.0, "c": c if i % 5 else Color.WHITE, "b": randf_range(.8, 1.4)})
	Ses.gurultu("fisek", .5, .12, .16)

func ilerle(dt: float) -> void:
	_z += dt
	t += dt
	var p: Dictionary = _plan[no]
	if t >= p.sn:
		no += 1
		_ac()
		p = _plan[no]
	var y := smoothstep(0.0, 1.0, minf(1, t / minf(p.sn, 7.0)))
	var u := 1.0 if not dikey or no in [1, 2] else 1.45
	kam.fov = p.fov * (1.0 if not dikey else 1.25)
	kam.near = .3
	kam.h_offset = 0
	kam.v_offset = 0
	var b: Vector3 = p.b0.lerp(p.b1, y)
	kam.look_at_from_position(b + (p.k0.lerp(p.k1, y) - b) * u, b)
	_kara.color.a = maxf(0, 1.0 - t / .35)
	for s in _saf:
		var hl: bool = s.tip.begins_with("h:")
		for i in s.n: s.mm.set_instance_custom_data(i, Modeller.ozel(s.ey, _z * 6.0 + i * 2.3, "", s.tip.substr(2), 16 + (i * 5) % 14, i * 3 % 8, i % 4) if hl else
			Modeller.ozel_birim(s.ey, _z * 1.7 + i * 2.3, Uniforma.BIRIM[s.tip][3] if s.tip == "shield" else "", Uniforma.fark(i)))
	if no != 1:
		_sonraki -= dt
		if _sonraki <= 0:
			_patlat()
			_sonraki = randf_range(.35, .9) if no == _plan.size() - 1 else randf_range(.8, 1.3)
	var n := 0
	for q in _par:
		q.sn += dt
		if q.sn >= q.o: continue
		q.h *= exp(-1.5 * dt)
		q.h.y -= 2.4 * dt
		q.p += q.h * dt
		var k: float = 1.0 - q.sn / q.o
		_fis.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * q.b * (.35 + k * .65)), q.p))
		_fis.set_instance_color(n, Color(q.c.r, q.c.g, q.c.b, minf(1, k * 1.6)))
		n += 1
	_par = _par.filter(func(q): return q.sn < q.o)
	_fis.visible_instance_count = n

func _dokum() -> void:
	_metin.text = ""
	_gec.queue_free()
	var k: Dictionary = Oyun.k
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 2)
	var yildiz := 0
	for i in k.op: yildiz += k.op[i]
	for x in [["Vardiya", str(k.vardiya)], ["Kapatılan olay", str(int(k.sayac.get("solved", 0)))], ["Sahada yönettiğin", str(int(k.sayac.get("local", 0)))], ["Güvene alınan kişi", str(int(k.sayac.get("saved", 0)))],
			["Operasyon yıldızı", "%d / %d" % [yildiz, Oyun.veri.operasyon.size() * 3]], ["Madalya", "%d / %d" % [k.madalya.size(), Oyun.veri.madalya.size()]], ["Halk güveni", "%d" % roundi(k.guven)]]:
		g.add_child(A.esnek(A.etiket(x[0], 16, Color("dbe9f7"))))
		g.add_child(A.baslik(x[1], 19, A.ALTIN))
	var son := A.baslik("SON", 24, A.ALTIN)
	var ad := A.baslik("Meydan 47" + ("" if k.get("sezon", 1) == 1 else " · %d. sezon" % k.sezon), 38)
	for l in [son, ad]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ic := A.kutudaki([son, ad, A.etiket("Bu kent senin vardiyalarınla ayakta kaldı, şefim.", 15, Color("dbe9f7"), true), g,
		A.dugme("Göreve devam et", func(): bitti.emit("devam"), "ana"),
		A.dugme("%d. sezonu başlat" % (k.get("sezon", 1) + 1), func(): bitti.emit("sezon")),
		A.etiket("Yeni sezonda hikâye baştan başlar, ihbarlar sıkışır, ödenek artar. Rütben, filon, kadron ve madalyaların kalır; kasan 2.000 liraya iner.", 13, A.SOLUK, true)])
	ic.add_theme_constant_override("separation", 7)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", A.kutu(Color(.05, .12, .22, .86), 18, Color("5b8ab6"), 18))
	_panel.add_child(ic)
	add_child(_panel)
	_yerles()
	_yerles.call_deferred()
	get_viewport().size_changed.connect(_yerles)
	Ses.zafer()

func _yerles() -> void:
	if _panel == null or not is_inside_tree(): return
	var e := get_viewport_rect().size
	dikey = e.y > e.x
	_panel.custom_minimum_size.x = minf(e.x - 24 - pay.x - pay.z, 400)
	_panel.size = Vector2(_panel.custom_minimum_size.x, 0)
	var b := _panel.get_combined_minimum_size()
	var o := minf(1.25, (e.y - 16 - pay.y - pay.w) / maxf(1, b.y))
	_panel.scale = Vector2.ONE * o
	_panel.position = Vector2((e.x - b.x * o) / 2 if dikey else e.x - pay.z - 14 - b.x * o, e.y - pay.w - 10 - b.y * o if dikey else (e.y - b.y * o) / 2)

## Geri tuşu: önce son plana atlar, sonra kapatır.
func geri() -> void:
	if no < _plan.size() - 1: _sona()
	elif t > .6: bitti.emit("devam")

func _gui_input(e: InputEvent) -> void:
	if t > .6 and no < _plan.size() - 1 and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		no += 1
		_ac()
