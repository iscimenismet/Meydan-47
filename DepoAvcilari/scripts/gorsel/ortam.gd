class_name Ortam
## Gökyüzü, güneş, hava durumu ve grafik ayarları.

static func kur(ust: Node3D, hava: String, grafik: int) -> DirectionalLight3D:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var tepe := Color("#4d7fc0")
	var ufuk := Color("#b9cbdc")
	var gunes := Color("#fff1d8")
	var guc := 0.82
	var acisi := Vector3(-48, 28, 0)
	var dolgu := 0.42
	var sis := 0.0
	match hava:
		"Bulutlu":
			tepe = Color("#6f7f90"); ufuk = Color("#a9b2bb"); gunes = Color("#dfe6ee"); guc = 0.5
		"Yağmurlu":
			tepe = Color("#465462"); ufuk = Color("#6f7c88"); gunes = Color("#b9c8d8"); guc = 0.45; sis = 0.012
		"Gün batımı":
			tepe = Color("#3c4a7d"); ufuk = Color("#f09a5a"); gunes = Color("#ffae62"); guc = 0.85; acisi = Vector3(-17, 35, 0); dolgu = 0.6
		"Sisli":
			tepe = Color("#9aa6b0"); ufuk = Color("#c5ccd1"); gunes = Color("#e6e9ea"); guc = 0.55; sis = 0.06
		"Gece":
			tepe = Color("#070b16"); ufuk = Color("#1a2336"); gunes = Color("#8fa8d8"); guc = 0.28; dolgu = 0.35
	var gok := ProceduralSkyMaterial.new()
	gok.sky_top_color = tepe
	gok.sky_horizon_color = ufuk
	gok.ground_horizon_color = ufuk
	gok.ground_bottom_color = Color("#3a3a3c")
	var s := Sky.new()
	s.sky_material = gok
	s.radiance_size = Sky.RADIANCE_SIZE_64
	e.background_mode = Environment.BG_SKY
	e.sky = s
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ufuk.lerp(Color.WHITE, 0.35)
	e.ambient_light_energy = dolgu
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if sis > 0.0:
		e.fog_enabled = true
		e.fog_light_color = ufuk
		e.fog_density = sis
		e.fog_sky_affect = 0.4
	we.environment = e
	ust.add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = acisi
	l.light_color = gunes
	l.light_energy = guc
	l.shadow_enabled = grafik >= 1
	l.directional_shadow_max_distance = 28.0 if grafik < 3 else 45.0
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if grafik < 3 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	l.shadow_blur = 1.5
	ust.add_child(l)
	if hava == "Yağmurlu":
		ust.add_child(_yagmur(grafik))
	return l

static func _yagmur(grafik: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = [150, 300, 600, 900][grafik]
	p.lifetime = 0.8
	p.preprocess = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 0.2, 5)
	p.position = Vector3(0, 7, 3.5)
	p.direction = Vector3(0.08, -1, 0)
	p.spread = 2.0
	p.initial_velocity_min = 9.0
	p.initial_velocity_max = 11.0
	var m := BoxMesh.new()
	m.size = Vector3(0.006, 0.22, 0.006)
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.75, 0.82, 0.95, 0.45)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mm
	p.mesh = m
	return p

static func grafik_uygula(vp: Viewport, grafik: int) -> void:
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][grafik]
	vp.scaling_3d_scale = [0.6, 0.8, 1.0, 1.0][grafik]
	Engine.max_fps = [30, 60, 60, 60][grafik]
