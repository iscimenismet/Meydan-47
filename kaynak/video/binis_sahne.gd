extends "gece_sahne.gd"
# Kısa kesimin açılışı: VIP'nin gece makam aracına binişi (4,33 sn = 5 vuruş). gece_film.gd ile aynı biçimde
# çalışır:  -s ../kaynak/video/gece_film.gd -- <kare_klasoru> binis [an,an,...]

const BOY := 4.333
const O0 := Vector3(600, 0, 0)          # otoyoldan uzakta ayrı set
var makam: Dictionary
var passat: Dictionary
var vip: MultiMeshInstance3D
var koruma: MultiMeshInstance3D
var nobet: Array = []
var kapi: Node3D
var govde_ag: Mesh
var oyuk_ag: ArrayMesh
var govde_d: MeshInstance3D
var mat_oyuk: Array = []
var ic: Node3D

func _kisi_vip() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = Modeller.figur("h:kisa:takim")
	mm.instance_count = 1
	var d := MultiMeshInstance3D.new()
	d.multimesh = mm
	add_child(d)
	return d

func _poz(d: MultiMeshInstance3D, p: Vector3, yon: float, eylem: int, faz: float, takim := false) -> void:
	d.multimesh.set_instance_transform(0, Transform3D(Basis(Vector3.UP, yon) * Basis.from_scale(Vector3.ONE * 1.1), O0 + p))
	d.multimesh.set_instance_color(0, Color(1, 1, 1, eylem + .97))
	var oz := Modeller.ozel(eylem, faz, "", "kisa", 25, 1, 1) if takim else Modeller.ozel_birim(eylem, faz, "", Uniforma.fark(3))
	d.multimesh.set_instance_custom_data(0, oz)

func _kur() -> void:
	_dunya()
	var zemin := sm(ASFALT)
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	pm.material = zemin
	dugum(pm, O0 + Vector3(0, .001, 0))
	# Konut cephesi: taş duvar, sütunlar, sıcak ışıklı pencereler, açık kapı.
	# Cephe aracın arkasında durur (kamera dar, yandaki duvar kadraja girmiyordu).
	var cephe := Node3D.new()
	add_child(cephe)
	cephe.position = O0 + Vector3(0, 0, .6)
	cephe.rotation.y = -PI / 2
	var tas := std(Color(.16, .15, .14), .75)
	var sutun := std(Color(.34, .32, .29), .55)
	var cerceve := std(Color(.06, .05, .04), .5, .4)
	var isikli := std(Color(.1, .07, .04), .4, 0.0, Color(1.0, .72, .40), .75)
	var kapi_isik := std(Color(.1, .07, .04), .4, 0.0, Color(1.0, .78, .50), 1.1)
	dugum(kutu(1.0, 11.0, 26.0, tas), Vector3(9.6, 5.5, 1.0), cephe, true)
	dugum(kutu(.1, 3.3, 1.9, kapi_isik), Vector3(9.06, 1.95, .9), cephe)
	for z in [-7.0, -3.4, 5.2, 8.8]:
		for y in [2.3, 6.2]:
			dugum(kutu(.1, 2.3, 1.7, cerceve), Vector3(9.08, y, z), cephe)
			dugum(kutu(.1, 2.05, 1.45, isikli), Vector3(9.03, y, z), cephe)
			dugum(kutu(.06, 2.05, .07, cerceve), Vector3(8.96, y, z), cephe)
	for z in [-5.2, -1.4, 3.2, 7.0]:
		dugum(kutu(.55, 7.6, .55, sutun), Vector3(8.3, 3.8, z), cephe, true)
	dugum(kutu(2.2, .5, 14.4, sutun), Vector3(8.6, 7.85, .9), cephe, true)
	for q in 3: dugum(kutu(.55, .1 + q * .1, 4.6 - q * .5, sutun), Vector3(7.0 + q * .55, .05 + q * .05, .9), cephe, true)
	var hali := std(Color(.16, .004, .012), .8)
	dugum(kutu(5.0, .02, 1.5, hali), O0 + Vector3(4.6, .015, .9))
	var lamba := std(Color(.1, .08, .05), .4, 0.0, Color(1.0, .78, .46), 6.0)
	var direk := std(Color(.08, .08, .09), .5, .6)
	for z in [2.6, 4.6]:
		for x in [4.2, 1.9]:
			dugum(kutu(.07, .9, .07, direk), O0 + Vector3(x, .45, z))
			dugum(kutu(.16, .1, .16, lamba), O0 + Vector3(x, .95, z))
		var l := OmniLight3D.new()
		l.position = O0 + Vector3(6.0, 2.6, z)
		l.light_color = Color(1.0, .76, .48)
		l.light_energy = 2.2
		l.omni_range = 7.0
		add_child(l)
	var tepe := SpotLight3D.new()
	tepe.position = O0 + Vector3(3.0, 6.0, .5)
	tepe.rotation_degrees = Vector3(-90, 0, 0)
	tepe.light_color = Color(.85, .9, 1.0)
	tepe.light_energy = 5.0
	tepe.spot_range = 9.0
	tepe.spot_angle = 40.0
	tepe.shadow_enabled = true
	add_child(tepe)

	makam = _arac_kur(GECE[1])
	passat = _arac_kur(GECE[0])
	makam.n.position = O0
	passat.n.position = O0 + Vector3(.1, 0, -8.6)
	for c in passat.n.get_children() + makam.n.get_children():
		if c is CPUParticles3D: c.queue_free()
	govde_d = makam.n.get_child(0)
	govde_ag = govde_d.mesh
	for s in govde_ag.get_surface_count(): govde_ag.surface_set_material(s, null)
	oyuk_ag = Toren._oy(govde_ag, .7, Rect2(.12, .44, 1.1, 1.0))
	# Kesilen ağda yüzey adları kalmaz; gölgelendiriciler sırayla eşlenir.
	mat_oyuk = makam.mats
	kapi = Toren.kapi_kur(1.15)
	kapi.position = O0 + Vector3(1.02, 0, .1)
	add_child(kapi)
	ic = Toren._ic_kur()
	ic.position = O0
	add_child(ic)

	vip = _kisi_vip()
	koruma = Modeller.figur_dugum("koruma", Modeller.DUR, 1, "")
	add_child(koruma)
	for q in 3:
		var d := Modeller.figur_dugum("koruma", Modeller.GOZLE, 4 + q, "")
		add_child(d)
		nobet.append(d)

	kam = Camera3D.new()
	attr = CameraAttributesPractical.new()
	kam.attributes = attr
	kam.near = .08
	kam.far = 2000.0
	add_child(kam)
	kam.current = true
	dolgu = OmniLight3D.new()
	dolgu.light_color = Color(.72, .80, 1.0)
	dolgu.light_specular = .25
	dolgu.omni_range = 9.0
	add_child(dolgu)
	perde = ColorRect.new()
	perde.color = Color.BLACK
	perde.size = get_viewport().get_visible_rect().size
	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(perde)

func kare(an: float) -> void:
	t = an
	T = an
	# Kapı: açık bekler, VIP oturunca kapanır.
	var acik := 1.0 - smoothstep(3.25, 3.85, t)
	kapi.rotation.y = acik * 1.15
	kapi.visible = acik > .02
	ic.visible = acik > .02
	var ag: Mesh = oyuk_ag if acik > .02 else govde_ag
	if govde_d.mesh != ag:
		govde_d.mesh = ag
		for s in ag.get_surface_count(): govde_d.set_surface_override_material(s, mat_oyuk[s])
	var es := t - 3.85
	makam.n.position.y = -.05 * sin(es * 16.0) * exp(-es * 5.0) if es > 0.0 and es < 1.0 else 0.0
	for a in [makam, passat]:
		for m in a.mats:
			m.set_shader_parameter("donme", 0.0)
			m.set_shader_parameter("zaman", t)
			m.set_shader_parameter("siddet", .55)
		for c in a.cakar: c[0].emission_energy_multiplier = .08 + 4.5 * cakar(a.faz + c[2], c[1])
		for l in a.arka: l[0].light_energy = .25 + 1.6 * yumusak(a.faz + l[2], l[1])
	# VIP: halıda yürür, eğilir, koltuğa oturur.
	var yanasma := Vector3(2.15, 0, 1.1)
	vip.visible = t < 3.45
	if t < 2.0:
		var p := Vector3(4.5, 0, 1.1).lerp(yanasma, t / 2.0)
		_poz(vip, p, PI / 2, Modeller.YURU, t * 7.5, true)
	elif t < 3.0:
		var g := smoothstep(2.0, 3.0, t)
		_poz(vip, yanasma.lerp(Vector3(1.05, 0, .72), g), lerpf(PI / 2, .25, g), Modeller.EGIL_YURU, t * 4.0, true)
	else:
		var g := smoothstep(3.0, 3.35, t)
		_poz(vip, Vector3(1.05, 0, .72).lerp(Vector3(.3, -.5, .82), g), lerpf(.25, 0.0, g), Modeller.OTUR, 0.0, true)
	# Koruma: kapıyı tutar, VIP oturunca kapatır ve dikleşir.
	var tut := Vector3(1.95, 0, 2.15)
	_poz(koruma, tut.lerp(Vector3(1.65, 0, 1.75), smoothstep(3.0, 3.3, t)), PI * .42 if t < 3.0 else PI / 2, Modeller.TASI if t > 3.0 and t < 3.9 else Modeller.DUR, 0.0)
	var yerler := [[Vector3(3.0, 0, 5.2), PI * .06], [Vector3(-.7, 0, 5.6), -PI * .1], [Vector3(-2.3, 0, -3.6), PI * .4]]
	for i in 3: _poz(nobet[i], yerler[i][0], yerler[i][1] + sin(t * 1.6 + i * 2.0) * .35, Modeller.GOZLE, t)
	# Kamera: önden yanaşır, kapı kapanınca hafif çekilir.
	var y := smoothstep(0.0, 1.0, t / BOY)
	var p := O0 + Vector3(5.0, 1.6, -6.4).lerp(Vector3(4.0, 1.5, -4.9), y)
	bak(p, O0 + Vector3(1.9, 1.05, 1.0).lerp(Vector3(.9, .95, .6), smoothstep(2.0, BOY, t)), 40.0, p.distance_to(O0 + Vector3(1.6, 1.0, 1.0)), .03)
	dolgu.position = O0 + Vector3(2.6, 2.8, -2.6)
	dolgu.light_energy = 1.3
	perde.color.a = maxf(0.0, 1.0 - smoothstep(0.0, .5, t))

func _g() -> void:
	var arg := OS.get_cmdline_user_args()
	var cik: String = arg[0]
	DirAccess.make_dir_recursive_absolute(cik)
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	vp.use_debanding = true
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_MEDIUM, false)
	_kur()
	var liste: Array = range(int(round(BOY * FPS)))
	if arg.size() > 2: liste = Array(arg[2].split(",")).map(func(x): return int(float(x) * FPS))
	var onceki := -9
	for n in liste:
		if n != onceki + 1:
			for q in range(5, 0, -1):
				kare((n - q) / FPS)
				await get_tree().process_frame
		onceki = n
		kare(n / FPS)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_jpg("%s/f%05d.jpg" % [cik, n], .96)
	print("BITTI ", liste.size(), " kare")
	get_tree().quit()
