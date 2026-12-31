extends Node3D

const FPS := 60.0
const V := 25.0                 # 90 km/sa
const KESME := [0.0, 2.64, 3.52, 4.39, 5.26, 8.69, 10.31, 12.69, 15.39, 17.22, 19.88, 21.09, 23.69, 26.29, 29.75, 31.49, 34.09, 38.42]
const SURE := 42.0
const KART := 38.42            # bitiş kartı
# 21,09'dan sonraki planlar: [dünya zamanı başlangıcı, hız]. Film zamanı = T, sahnedeki zaman = t.
const EK := [[-17.2, 1.0], [-13.0, 1.0], [-9.8, .35], [4.1, 1.0], [19.3, 1.0], [22.4, 1.0]]
const TUNEL_SON := 150.0       # tünel z aralığı (yolun başlangıç tarafında)
const TUNEL_BAS := 400.0
const ADIM_LAMBA := 32.0
const KOPRU_Z := -372.0
const VIRAJ_Z := -455.0

var t := 0.0
var T := 0.0
var hiz := 1.0
var tunel: Node3D
var kam: Camera3D
var attr: CameraAttributesPractical
var araclar: Array = []
var lambalar: Array = []        # [z, ışık]
var siviller: Array = []
var perde: ColorRect
var dolgu: OmniLight3D
var oncul: Array = []
var yansima: Array = []
var baslik: Control
var cizgi: ColorRect
var kart_mat: ShaderMaterial
var gokyuzu_env: Environment

# ---------------------------------------------------------------- yol
func cx(z: float) -> float:
	var u := maxf(0.0, VIRAJ_Z - z)
	return .00075 * u * u if u < 160.0 else .00075 * 160.0 * 160.0 + .24 * (u - 160.0)
func yon(z: float) -> float: return atan((cx(z - 1.0) - cx(z + 1.0)) * .5)      # -z'ye bakan aracın sapması

# ---------------------------------------------------------------- gölgelendiriciler
const GURULTU := """
float ran(vec2 p){ vec3 q = fract(p.xyx * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float gur(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
 return mix(mix(ran(i), ran(i + vec2(1, 0)), f.x), mix(ran(i + vec2(0, 1)), ran(i + vec2(1, 1)), f.x), f.y); }
"""
const ASFALT := "shader_type spatial;\n" + GURULTU + """
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
 vec2 p = wp.xz;
 float tane = gur(p * 14.0), leke = gur(p * vec2(.55, .16)) * .65 + gur(p * vec2(1.7, .5)) * .35;
 float su = smoothstep(.44, .72, leke);
 ALBEDO = vec3(.012, .013, .017) * (.75 + .5 * tane) * (1.0 - .5 * su);
 ROUGHNESS = mix(.34 + .14 * tane, .085, su);
 SPECULAR = .5;
 vec2 e = vec2(.04, 0.0);
 float pur = .09 * (1.0 - su) + .006;
 vec3 n = normalize(vec3((gur(p * 9.0 - e.xy * 9.0) - gur(p * 9.0 + e.xy * 9.0)) * pur, 1.0, (gur(p * 9.0 - e.yx * 9.0) - gur(p * 9.0 + e.yx * 9.0)) * pur));
 NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}"""
const GOK := "shader_type sky;\n" + GURULTU + """
void sky(){
 vec3 d = EYEDIR;
 float y = max(d.y, 0.0);
 vec3 c = mix(vec3(.018, .028, .062), vec3(.003, .006, .020), pow(y, .45));
 float a = atan(d.x, d.z);
 c += vec3(.075, .048, .034) * exp(-y * 16.0) * (.55 + .45 * gur(vec2(a * 3.0, 1.0)));
 c += vec3(.05, .065, .10) * smoothstep(.35, .9, gur(vec2(a * 2.2, y * 9.0))) * exp(-y * 5.0) * .35;
 // Kaportada okunan yumuşak ışık şeritleri (stüdyo çekimindeki gibi).
 c += vec3(.09, .12, .19) * exp(-pow((d.y - .42) * 9.0, 2.0)) + vec3(.05, .06, .08) * exp(-pow((d.y - .16) * 22.0, 2.0)) * (.5 + .5 * sin(a * 2.0));
 COLOR = d.y < 0.0 ? vec3(.006, .007, .012) : c;
}"""
# Araç gövdesi: tekerlek UV2'deki merkez çevresinde döner, gövde süspansiyonla yatar.
const KOSE := """
uniform float donme = 0.0;
uniform vec2 egim = vec2(0.0);
vec3 rx(vec3 p, float a){ float c = cos(a), s = sin(a); return vec3(p.x, c*p.y - s*p.z, s*p.y + c*p.z); }
vec3 rz(vec3 p, float a){ float c = cos(a), s = sin(a); return vec3(c*p.x - s*p.y, s*p.x + c*p.y, p.z); }
varying float teker;
varying vec3 yi;
void vertex(){
 yi = VERTEX; teker = 0.0;
 if (UV.x > .5 && BOYA_MI) {
  teker = 1.0;
  vec3 o = vec3(UV2.x, UV.y, UV2.y);
  VERTEX = rx(VERTEX - o, -donme / UV.y) + o;
  NORMAL = rx(NORMAL, -donme / UV.y);
 } else {
  vec3 o = vec3(0.0, .4, 0.0);
  VERTEX = rz(rx(VERTEX - o, egim.x), egim.y) + o;
  NORMAL = rz(rx(NORMAL, egim.x), egim.y);
 }
}
"""
const TUNEL_YANSI := """
uniform float tunel = 0.0;
// Tavandaki ve duvardaki armatürlerin kaportada/camda kayan yansıması.
vec3 tunel_isik(vec3 p, vec3 r){
 vec3 c = vec3(0.0);
 if (r.y > .03) { vec3 h = p + r * ((6.1 - p.y) / r.y);
  float sira = exp(-pow((abs(h.x) - 3.4) * 2.0, 2.0)) + .5 * exp(-pow(h.x * 3.0, 2.0));
  c += vec3(1.0, .74, .42) * sira * smoothstep(.34, .22, abs(fract(h.z / 7.0) - .5)); }
 if (abs(r.x) > .15) { vec3 h = p + r * ((sign(r.x) * 8.8 - p.x) / r.x);
  c += vec3(1.0, .82, .55) * exp(-pow((h.y - 3.4) * 2.6, 2.0)) * smoothstep(.30, .18, abs(fract(h.z / 9.0) - .5)) * .8; }
 return c;
}
"""
const BOYA := """
void fragment(){
 vec3 c = COLOR.rgb;
 float ac = max(c.r, max(c.g, c.b));
 if (ac < .30) {
  if (teker > .5) { ALBEDO = vec3(.006); ROUGHNESS = .62; SPECULAR = .3; }
  else { ALBEDO = vec3(.0025, .003, .0045); METALLIC = .2; ROUGHNESS = .11; SPECULAR = .35; CLEARCOAT = .5; CLEARCOAT_ROUGHNESS = .04;
   float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); EMISSION = vec3(.006, .010, .024) * f;
   if (tunel > 0.0) EMISSION += tunel_isik((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL))) * (.22 + 1.3 * f); }
 } else {
  // Açık tonlar krom ve jant alaşımı
  ALBEDO = pow(c, vec3(1.8)) * .85; METALLIC = .92; ROUGHNESS = .17;
 }
}"""
const CAM := """
void fragment(){
 ALBEDO = vec3(.006, .009, .016); METALLIC = .75; ROUGHNESS = .03; SPECULAR = .8; CLEARCOAT = 1.0;
 float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5); EMISSION = vec3(.018, .028, .055) * f;
 if (tunel > 0.0) EMISSION += tunel_isik((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL))) * (.3 + 1.1 * f);
}"""
const CAKAR := """
uniform float zaman = 0.0;
uniform float faz = 0.0;
uniform float siddet = 1.0;
// Üç kısa kırmızı, üç kısa mavi; arada değişen desen.
float cakar(float sol){
 float z = zaman + faz, f = fract(z * 1.55);
 if (mod(floor(z * .55), 3.0) > 1.5) { float g = fract(z * 3.1 + sol * .5); return step(g, .28); }
 bool sira = (f < .5) == (sol > .5);
 return sira ? step(fract(fract(f * 2.0) * 3.0), .45) : 0.0;
}
"""
const ISIK := """
void fragment(){
 vec3 c = COLOR.rgb;
 ROUGHNESS = .2; ALBEDO = c * .06;
 if (UV.y > .5) {
  float k = cakar(step(.5, UV.x));
  vec3 renk = c.b > c.r ? vec3(.03, .12, 1.0) : vec3(1.0, .02, .015);
  vec2 g = fract(vec2(yi.x * 24.0, (yi.y + yi.z) * 24.0)) - .5;
  float led = smoothstep(.5, .15, length(g));
  EMISSION = renk * (.05 + k * (3.0 + 7.0 * led) * siddet);
 } else if (UV.x > 4.5 || (c.r > .5 && c.g < .3)) { EMISSION = vec3(1.0, .015, .008) * 3.6; }
 else if (c.g > .6) { EMISSION = vec3(.82, .90, 1.0) * 3.0; }
 else { EMISSION = pow(c, vec3(2.0)) * 1.2; }
}"""

var _sh := {}
func shader(kod: String) -> Shader:
	if not _sh.has(kod):
		_sh[kod] = Shader.new()
		_sh[kod].code = kod
	return _sh[kod]
func sm(kod: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(kod)
	return m
func std(renk: Color, puruz := .7, metal := 0.0, isik := Color.BLACK, guc := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.roughness = puruz
	m.metallic = metal
	if guc > 0.0:
		m.emission_enabled = true
		m.emission = isik
		m.emission_energy_multiplier = guc
	return m

# ---------------------------------------------------------------- yardımcılar
func dugum(m: Mesh, p: Vector3, ust: Node = null, golge := false) -> MeshInstance3D:
	var d := MeshInstance3D.new()
	d.mesh = m
	d.position = p
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(ust if ust != null else self).add_child(d)
	return d
func kutu(w: float, h: float, l: float, m: Material) -> BoxMesh:
	var k := BoxMesh.new()
	k.size = Vector3(w, h, l)
	k.material = m
	return k
## Virajı izleyen yol şeridi: x0..x1 arası, y yüksekliğinde. kesik > 0 ise aralıklı çizgi.
func serit(x0: float, x1: float, y: float, m: Material, kesik := 0.0, bos := 0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := 714.0
	while z > -900.0:
		var son := z - (kesik if kesik > 0.0 else 4.0)
		var a := Vector3(x0 + cx(z), y, z)
		var b := Vector3(x1 + cx(z), y, z)
		var c := Vector3(x1 + cx(son), y, son)
		var d := Vector3(x0 + cx(son), y, son)
		for v in [a, c, b, a, d, c]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
		z = son - bos
	st.set_material(m)
	dugum(st.commit(), Vector3.ZERO)
## Bariyer gibi dikey kesitli uzun parça.
func duvar(x: float, y0: float, y1: float, kalin: float, m: Material) -> void:
	var z := 716.0
	while z > -900.0:
		var d := dugum(kutu(kalin, y1 - y0, 4.06, m), Vector3(x + cx(z - 2.0), (y0 + y1) * .5, z - 2.0))
		d.rotation.y = yon(z - 2.0)
		z -= 4.0

# ---------------------------------------------------------------- dünya
func _dunya() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	gokyuzu_env = e
	var sky := Sky.new()
	sky.sky_material = sm(GOK)
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.16, .22, .42)
	e.ambient_light_energy = .42
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 4.0
	e.tonemap_exposure = 1.45
	e.ssr_enabled = true
	e.ssr_max_steps = 72
	e.ssr_fade_in = .1
	e.ssr_fade_out = 2.5
	e.ssr_depth_tolerance = .35
	e.ssao_enabled = true
	e.ssao_radius = .8
	e.ssao_intensity = 2.2
	e.glow_enabled = true
	e.glow_intensity = .55
	e.glow_strength = 1.0
	e.glow_bloom = .02
	e.glow_hdr_threshold = 1.15
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	e.fog_enabled = true
	e.fog_light_color = Color(.045, .06, .11)
	e.fog_density = .0016
	e.fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06
	e.adjustment_saturation = 1.08
	we.environment = e
	add_child(we)
	var ay := DirectionalLight3D.new()        # ay ışığı: biçimler okunsun
	ay.light_color = Color(.45, .58, .95)
	ay.light_energy = .34
	ay.rotation_degrees = Vector3(-34, 140, 0)
	ay.shadow_enabled = true
	ay.directional_shadow_max_distance = 90.0
	add_child(ay)

	serit(-8.0, 8.6, 0.0, sm(ASFALT))
	serit(-25.0, -10.4, 0.0, sm(ASFALT))
	var toprak := std(Color(.006, .009, .008), 1.0)
	serit(8.6, 200.0, -.03, toprak)
	serit(-200.0, -25.0, -.03, toprak)
	serit(-10.4, -8.0, -.02, toprak)
	var beyaz := std(Color(.55, .58, .62), .28, 0.0, Color(.5, .55, .65), .05)
	for x in [-3.75, 0.0, 3.75]: serit(x - .075, x + .075, .006, beyaz, 3.0, 6.0)
	for x in [-21.3, -17.7, -14.1]: serit(x - .06, x + .06, .006, beyaz, 3.0, 6.0)
	for x in [-7.55, 7.55, -10.9, -24.5]: serit(x - .09, x + .09, .006, beyaz)
	var celik := std(Color(.32, .35, .4), .28, .9)
	var beton := std(Color(.09, .095, .11), .75)
	for x in [8.45, -25.4]:
		duvar(x, .48, .80, .07, celik)
		var z := 714.0
		while z > -900.0:
			dugum(kutu(.09, .62, .12, celik), Vector3(x + .08 + cx(z), .31, z))
			z -= 3.0
	duvar(-9.2, 0.0, .85, .45, beton)

	# Otoyol lambaları: orta refüjde direk, iki kola sıcak ışık; sağda ayrıca seyrek lamba.
	var direk := std(Color(.12, .13, .15), .5, .6)
	var kafa := std(Color(.1, .1, .1), .4, 0.0, Color(1.0, .76, .46), 5.0)
	var i := 0
	var z := 40.0
	while z > -880.0:
		var sag := i % 2 == 0
		if absf(z - KOPRU_Z) < 34.0:      # üst geçit kamerasının dibinde lamba kadraja girmesin
			i += 1
			z -= ADIM_LAMBA * .5 + 2.0
			continue
		var x := (9.3 if sag else -9.2) + cx(z)
		var ic := -1.0 if sag else 1.0
		dugum(kutu(.16, 9.0, .16, direk), Vector3(x, 4.5, z))
		dugum(kutu(2.2, .1, .12, direk), Vector3(x + ic * 1.1, 9.0, z))
		dugum(kutu(.7, .14, .34, kafa), Vector3(x + ic * 2.2, 8.92, z))
		var l := SpotLight3D.new()
		l.position = Vector3(x + ic * 2.2, 8.8, z)
		l.rotation_degrees = Vector3(-90, 0, 0)
		l.rotate_z(ic * .25)
		l.light_color = Color(1.0, .74, .44)
		l.light_energy = 9.0
		l.spot_range = 17.0
		l.spot_angle = 62.0
		l.spot_attenuation = 1.1
		l.light_specular = .5
		add_child(l)
		lambalar.append([z, l])
		i += 1
		z -= ADIM_LAMBA * .5 + 2.0

	# Tünel ağzının önündeki yol lambaları.
	for q in 13:
		var zz := 414.0 + q * 18.0
		var sag := q % 2 == 0
		var x := 9.3 if sag else -9.2
		var ic := -1.0 if sag else 1.0
		dugum(kutu(.16, 9.0, .16, direk), Vector3(x, 4.5, zz))
		dugum(kutu(2.2, .1, .12, direk), Vector3(x + ic * 1.1, 9.0, zz))
		dugum(kutu(.7, .14, .34, kafa), Vector3(x + ic * 2.2, 8.92, zz))
		var l := SpotLight3D.new()
		l.position = Vector3(x + ic * 2.2, 8.8, zz)
		l.rotation_degrees = Vector3(-90, 0, 0)
		l.light_color = Color(1.0, .74, .44)
		l.light_energy = 9.0
		l.spot_range = 17.0
		l.spot_angle = 62.0
		add_child(l)
		lambalar.append([zz, l])
	_tunel()
	_uzak_sehir()

	# Ağaç silüetleri
	var yaprak := std(Color(.004, .011, .009), 1.0)
	var koni := CylinderMesh.new()
	koni.top_radius = 0.0; koni.bottom_radius = 1.6; koni.height = 5.0; koni.radial_segments = 7; koni.rings = 1
	koni.material = yaprak
	var top_ := SphereMesh.new()
	top_.radius = 2.0; top_.height = 3.4; top_.radial_segments = 8; top_.rings = 5
	top_.material = yaprak
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	for q in 520:
		var zz := rng.randf_range(-880.0, 110.0)
		var x := (rng.randf_range(13.0, 46.0) if q % 2 else rng.randf_range(-58.0, -29.0)) + cx(zz)
		var b := rng.randf_range(.6, 1.5)
		var d := dugum(koni if rng.randf() < .5 else top_, Vector3(x, 2.3 * b, zz))
		d.scale = Vector3.ONE * b
		d.rotation.y = rng.randf() * TAU
	# Uzak şehir: karanlık gövdeler, seyrek yanık pencereler.
	var govde := std(Color(.008, .011, .022), .9)
	var renkler := [Color(1.0, .78, .48), Color(.75, .85, 1.0), Color(1.0, .66, .36)]
	var pencere := []
	for r in renkler:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = kutu(.9, 1.0, .9, std(Color.BLACK, 1.0, 0.0, r, 1.5))
		mm.instance_count = 1100
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		add_child(mi)
		pencere.append([mm, 0])
	for q in 190:
		var zz := rng.randf_range(-1250.0, -150.0)
		var yan := 1.0 if q % 2 else -1.0
		var x := yan * rng.randf_range(90.0, 260.0) + cx(maxf(zz, -700.0))
		if q % 5 == 0:
			zz = rng.randf_range(-1300.0, -1000.0)
			x = rng.randf_range(-260.0, 400.0)
		var w := rng.randf_range(9.0, 22.0)
		var h := rng.randf_range(12.0, 60.0)
		dugum(kutu(w, h, w, govde), Vector3(x, h * .5, zz))
		for p in 18:
			var sec: Array = pencere[rng.randi() % 3]
			if sec[1] >= 1100: continue
			var yuz := w * .5 + .1
			var u := rng.randf_range(-w * .45, w * .45)
			var yer := Vector3(x - yan * yuz, rng.randf_range(2.0, h - 1.0), zz + u) if rng.randf() < .5 else Vector3(x + u, rng.randf_range(2.0, h - 1.0), zz + yuz)
			sec[0].set_instance_transform(sec[1], Transform3D(Basis.IDENTITY, yer))
			sec[1] += 1
	for s in pencere: s[0].visible_instance_count = s[1]

	_kopru(KOPRU_Z, beton, celik)
	_tabela(-150.0, "MERKEZ 14    HAVALİMANI 9")
	_tabela(-236.0, "ÇEVRE OTOYOLU    MERKEZ 12")
	_tabela(-516.0, "BAŞKONUT 3    MERKEZ 6")

	var Doga_ = load("res://betik/doga.gd")
	var far_m := std(Color.BLACK, 1.0, 0.0, Color(1.0, .95, .85), 6.0)
	var stop_m := std(Color.BLACK, 1.0, 0.0, Color(1.0, .05, .02), 3.0)
	for q in 9:
		var n := Node3D.new()
		add_child(n)
		var d := dugum(Doga_.trafikte(q * 5 + 1), Vector3.ZERO, n)
		var kirli := std(Color(.02, .024, .034), .25, .5)
		for s in d.mesh.get_surface_count(): d.set_surface_override_material(s, kirli)
		for sx in [-.6, .6]:
			dugum(kutu(.3, .14, .06, far_m), Vector3(sx, .72, -2.25), n)
			dugum(kutu(.3, .12, .06, stop_m), Vector3(sx, .8, 2.3), n)
		siviller.append([n, [-12.3, -15.9, -19.5][q % 3], -640.0 + q * 83.0 + (q % 3) * 11.0])

func _kopru(z: float, beton: Material, celik: Material) -> void:
	var x := cx(z)
	for px in [-25.9, -9.2, 10.2]: dugum(kutu(1.1, 6.0, 2.2, beton), Vector3(x + px, 3.0, z))
	dugum(kutu(44, 1.0, 11, beton), Vector3(x - 7.0, 6.5, z))
	var serit_m := std(Color(.1, .11, .13), .5, 0.0, Color(.7, .82, 1.0), 1.6)
	for q in [-5.45, 5.45]:
		dugum(kutu(44, .08, .14, celik), Vector3(x - 7.0, 8.1, z + q))
		dugum(kutu(44, .08, .1, serit_m), Vector3(x - 7.0, 6.05, z + q * 1.02))
		for i in 45: dugum(kutu(.07, 1.1, .07, celik), Vector3(x - 29.0 + i, 7.55, z + q))
	for q in [-2.5, 2.5]:
		var l := OmniLight3D.new()
		l.position = Vector3(x + 0.0, 5.4, z + q)
		l.light_color = Color(1.0, .6, .25)
		l.light_energy = .7
		l.omni_range = 9.0
		add_child(l)

## Aydınlatılmış uzun tünel (bizim yön). Yalnız tünel planlarında görünür.
func _tunel() -> void:
	tunel = Node3D.new()
	add_child(tunel)
	var duvar_m := std(Color(.16, .15, .14), .38)
	var tavan := std(Color(.035, .036, .04), .8)
	var beton := std(Color(.11, .115, .13), .8)
	var arma := std(Color(.1, .08, .05), .4, 0.0, Color(1.0, .72, .38), 4.5)
	var serit_m := std(Color(.1, .1, .1), .4, 0.0, Color(1.0, .84, .55), 2.6)
	var fayans := std(Color(.02, .02, .022), .6)
	var boy := TUNEL_BAS - TUNEL_SON
	var orta := (TUNEL_BAS + TUNEL_SON) * .5
	for x in [-9.7, 9.7]:
		dugum(kutu(.6, 7.0, boy, duvar_m), Vector3(x, 3.5, orta), tunel, true)
	dugum(kutu(20.0, .4, boy, tavan), Vector3(0, 6.55, orta), tunel, true)
	var z := TUNEL_SON + 3.5
	while z < TUNEL_BAS:
		for x in [-3.4, 3.4]: dugum(kutu(.5, .07, 3.2, arma), Vector3(x, 6.3, z), tunel)
		z += 7.0
	z = TUNEL_SON + 4.5
	var i := 0
	while z < TUNEL_BAS:
		for x in [-9.36, 9.36]:
			dugum(kutu(.06, .22, 3.6, serit_m), Vector3(x, 3.4, z), tunel)
			dugum(kutu(.05, 6.0, .08, fayans), Vector3(x, 3.2, z + 4.5), tunel)
		var l := OmniLight3D.new()
		l.position = Vector3(-3.4 if i % 2 == 0 else 3.4, 5.6, z)
		l.light_color = Color(1.0, .72, .42)
		l.light_energy = 2.6
		l.omni_range = 11.0
		l.light_specular = .9
		tunel.add_child(l)
		i += 1
		z += 9.0
	# Giriş cephesi: ışıklı çerçeveli beton ağız.
	var f := TUNEL_BAS + .3
	for x in [-20.5, 20.5]: dugum(kutu(22.0, 12.0, .8, beton), Vector3(x, 6.0, f), tunel)
	dugum(kutu(19.0, 5.6, .8, beton), Vector3(0, 9.55, f), tunel)
	for x in [-9.45, 9.45]: dugum(kutu(.14, 6.8, .1, serit_m), Vector3(x, 3.4, f + .45), tunel)
	dugum(kutu(19.0, .14, .1, serit_m), Vector3(0, 6.8, f + .45), tunel)
	var ad := Label3D.new()
	ad.text = "BAŞKENT TÜNELİ  1250 m"
	ad.font = yazitipi()
	ad.font_size = 160
	ad.pixel_size = .0048
	ad.modulate = Color(.88, .9, .92)
	ad.position = Vector3(0, 8.6, f + .45)
	tunel.add_child(ad)

## Yolun sonundaki şehir: finalde konvoy bu ışıklara doğru gider.
func _uzak_sehir() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1923
	var govde := std(Color(.008, .011, .022), .9)
	var mms := []
	for r in [Color(1.0, .76, .44), Color(.8, .88, 1.0)]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = kutu(1.5, 1.3, 1.5, std(Color.BLACK, 1.0, 0.0, r, 3.5))
		mm.instance_count = 1400
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		add_child(mi)
		mms.append([mm, 0])
	for q in 110:
		var zz := rng.randf_range(-1120.0, -940.0)
		var x := rng.randf_range(-20.0, 230.0)
		var w := rng.randf_range(8.0, 18.0)
		var h := rng.randf_range(10.0, 55.0)
		dugum(kutu(w, h, w, govde), Vector3(x, h * .5, zz))
		for p in 22:
			var sec: Array = mms[0 if rng.randf() < .75 else 1]
			if sec[1] >= 1400: continue
			sec[0].set_instance_transform(sec[1], Transform3D(Basis.IDENTITY, Vector3(x + rng.randf_range(-w * .45, w * .45), rng.randf_range(1.5, h - 1.0), zz + w * .5 + .2)))
			sec[1] += 1
	for q in mms: q[0].visible_instance_count = q[1]

func yazitipi() -> Font:
	var f := FontVariation.new()
	f.base_font = load("res://font/BarlowCondensed.ttf")
	f.variation_opentype = {"wght": 700}
	return f

func _tabela(z: float, yazi: String) -> void:
	var x := cx(z)
	var direk := std(Color(.16, .17, .2), .45, .7)
	for px in [-8.6, 9.0]: dugum(kutu(.28, 7.4, .28, direk), Vector3(x + px, 3.7, z))
	dugum(kutu(17.9, .24, .24, direk), Vector3(x + .2, 7.3, z))
	var lev := std(Color(.004, .09, .045), .35, 0.0, Color(.004, .13, .065), 1.1)
	dugum(kutu(10.6, 1.9, .12, lev), Vector3(x + .8, 6.45, z + .1))
	var l := Label3D.new()
	l.text = yazi
	l.font = yazitipi()
	l.font_size = 150
	l.pixel_size = .0052
	l.modulate = Color(.86, .9, .92)
	l.outline_size = 0
	l.position = Vector3(x + .8, 6.45, z + .18)
	add_child(l)
	dugum(kutu(10.6, 1.9, .02, lev), Vector3(x + .8, 6.45, z - .02))
	var arka: Label3D = l.duplicate()
	arka.position.z = z - .05
	arka.rotation.y = PI
	add_child(arka)
	var serit_m := std(Color(.1, .1, .1), .5, 0.0, Color(.8, .9, 1.0), 2.2)
	for q in [-.14, .14]: dugum(kutu(10.6, .06, .06, serit_m), Vector3(x + .8, 5.45, z + q))

# ---------------------------------------------------------------- araçlar
const GECE := [ # ad, hazır ağ, ön lamba, arka lamba, boy/2, faz
	["passat", "passat", Vector3(.275, .31, -2.9), 2.66, 0.0],
	["makam", "makam", Vector3(.3, .63, -2.93), 2.95, .37],
	["makam", "makam", Vector3(.3, .63, -2.93), 2.95, .81],
	["passat", "passat", Vector3(.275, .31, -2.9), 2.66, 1.23]]

func _arac_kur(k: Array) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	var ag: ArrayMesh = load("res://model/%s.res" % k[1])
	var d := dugum(ag, Vector3.ZERO, n, true)
	var mats := []
	for s in ag.get_surface_count():
		var tur := ag.surface_get_name(s)
		var kose: String = KOSE.replace("BOYA_MI", "true" if tur == "boya" else "false")
		var m := sm("shader_type spatial;\nrender_mode cull_disabled;\n" + kose + ("" if tur == "isik" else TUNEL_YANSI) + (BOYA if tur == "boya" else CAM if tur == "cam" else CAKAR + ISIK))
		m.set_shader_parameter("faz", k[4])
		d.set_surface_override_material(s, m)
		mats.append(m)
	var a := {"n": n, "mats": mats, "faz": k[4], "boy": k[3], "cakar": [], "arka": [], "onl": []}
	var on: Vector3 = k[2]
	# Gizli çakarlar: ön cam içi ve arka cam içi küçük LED sıraları.
	var passat: bool = k[0] == "passat"
	var yerler := [[Vector3(0, on.y, on.z - .03), true], [Vector3(0, 1.19 if passat else 1.14, -.72 if passat else -.80), false], [Vector3(0, 1.17 if passat else 1.12, 1.22 if passat else 1.36), false]]
	for j in 3:
		var p: Vector3 = yerler[j][0]
		for sx in [-1.0, 1.0]:
			var renk := Color(1.0, .03, .02) if sx < 0 else Color(.04, .16, 1.0)
			var m := std(Color(.02, .02, .03), .2, 0.0, renk, 0.0)
			m.emission_enabled = true
			m.emission = renk
			var yayil := .28 if j else .17
			for q in 3: dugum(kutu(.07, .035, .03, m), p + Vector3(sx * (yayil + q * .1), 0, 0), n)
			a.cakar.append([m, sx < 0, j * .09])
	# Çevreye vuran renkli ışık
	for x in [[Vector3(-.6, on.y + .25, on.z - .5), true], [Vector3(.6, on.y + .25, on.z - .5), false], [Vector3(-.5, 1.5, k[3] + .2), true], [Vector3(.5, 1.5, k[3] + .2), false]]:
		var l := OmniLight3D.new()
		l.position = x[0]
		l.light_color = Color(1.0, .04, .03) if x[1] else Color(.05, .18, 1.0)
		l.omni_range = 7.5
		l.omni_attenuation = 1.4
		l.light_energy = 0.0
		l.light_specular = .8
		n.add_child(l)
		a.arka.append([l, x[1], 0.0 if x[0].z < 0 else .18])
	# Farlar
	var far_y := .72 if passat else .80
	for sx in [-.68, .68]:
		var s := SpotLight3D.new()
		s.position = Vector3(sx, far_y, -k[3] - .12)
		s.rotation_degrees = Vector3(-7.5, -sx * 2.0, 0)
		s.light_color = Color(.82, .9, 1.0)
		s.light_energy = 3.2
		s.spot_range = 30.0
		s.spot_angle = 22.0
		s.spot_attenuation = .9
		s.light_specular = .06
		n.add_child(s)
		var mm := std(Color(.02, .02, .02), .1, 0.0, Color(.85, .92, 1.0), 4.0)
		var goz := SphereMesh.new()
		goz.radius = .045; goz.height = .06; goz.material = mm
		for q in 2: dugum(goz, Vector3(sx + (q - .5) * .17 * signf(sx), far_y, -k[3] - .04), n)
		var stop := std(Color(.05, 0, 0), .2, 0.0, Color(1.0, .02, .01), 4.0)
		dugum(kutu(.36, .05, .04, stop), Vector3(sx * .95, .93 if passat else .9, k[3] + .02), n)
	var st := OmniLight3D.new()
	st.position = Vector3(0, .7, k[3] + .55)
	st.light_color = Color(1.0, .03, .01)
	st.light_energy = .9
	st.omni_range = 4.5
	n.add_child(st)
	# Temas gölgesi
	var g := PlaneMesh.new()
	g.size = Vector2(2.7, k[3] * 2.0 + .9)
	var gm := sm("shader_type spatial;\nrender_mode unshaded, depth_draw_never, blend_mix;\nvoid fragment(){ vec2 p = (UV - .5) * 2.0; ALBEDO = vec3(0.0); ALPHA = .82 * (1.0 - smoothstep(.55, 1.0, max(abs(p.x), abs(p.y)))); }")
	g.material = gm
	dugum(g, Vector3(0, .012, 0), n)
	# Lastik arkasından ince su serpintisi
	for sx in [-.85, .85]:
		var p := CPUParticles3D.new()
		p.position = Vector3(sx, .12, k[3] - .55)
		p.amount = 70
		p.lifetime = .42
		p.local_coords = false
		p.direction = Vector3(0, .5, 1)
		p.spread = 16.0
		p.initial_velocity_min = 1.5
		p.initial_velocity_max = 4.5
		p.gravity = Vector3(0, -5, 0)
		var q := QuadMesh.new()
		q.size = Vector2(.035, .035)
		var sm_ := StandardMaterial3D.new()
		sm_.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm_.albedo_color = Color(.75, .82, .95, .16)
		sm_.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var yuvarlak := GradientTexture2D.new()      # kare değil, yumuşak damla
		yuvarlak.fill = GradientTexture2D.FILL_RADIAL
		yuvarlak.fill_from = Vector2(.5, .5)
		yuvarlak.fill_to = Vector2(.5, 0.0)
		yuvarlak.gradient = Gradient.new()
		yuvarlak.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		sm_.albedo_texture = yuvarlak
		q.material = sm_
		p.mesh = q
		p.scale_amount_min = .5
		p.scale_amount_max = 1.8
		n.add_child(p)
	return a

## Araçların yol boyunca yeri: [şerit x, konvoy başından geride kalma]
func duzen(i: int, an: float) -> Vector2:
	var ileri := smoothstep(8.8, 10.3, an) * (1.0 - smoothstep(14.4, 17.0, an))
	var x := 1.9
	var geri: float = [0.0, 10.5, 21.0, 31.5][i]
	if i == 2:
		x -= 3.75 * smoothstep(7.6, 9.8, an) * (1.0 - smoothstep(15.0, 17.1, an))
		geri -= 7.0 * ileri
	if i == 3: geri -= 4.0 * ileri
	# Yan yana planında öncü ileri açılır: iki makamın önünü kesmesin (değişim kesmede olur).
	if i == 0 and an >= KESME[6] and an < KESME[7]: geri -= 17.0
	if T >= KESME[11]:
		x = 1.9
		geri = [0.0, 10.5, 21.0, 31.5][i]
		if T >= KESME[13] and T < KESME[14]:          # ağır çekim: iki makam yan yana
			geri = [-22.0, 12.0, 12.5, 30.0][i]
			if i == 2: x = -1.85
		elif T >= KESME[16] and i == 2:               # final: iki şeride yayılır
			x = -1.85
			geri = 16.0
	return Vector2(x, geri)

func yer(i: int, an: float) -> Vector3:
	var d := duzen(i, an)
	var z := -V * an + d.y
	return Vector3(d.x + cx(z), 0, z)

func _araclar() -> void:
	for i in 4:
		var a: Dictionary = araclar[i]
		var p := yer(i, t)
		var f := yer(i, t + .05) - p
		a.n.position = p
		var icte := 1.0 if p.z > TUNEL_SON and p.z < TUNEL_BAS else 0.0
		for m in a.mats: m.set_shader_parameter("tunel", icte)
		for c in a.n.get_children():
			if c is CPUParticles3D: c.speed_scale = hiz
		a.n.rotation.y = atan2(-f.x, -f.z)
		var egim := Vector2(sin(t * 5.3 + i * 2.1) * .0032 + sin(t * 8.7 + i) * .0016, sin(t * 3.9 + i * 1.3) * .0038)
		for m in a.mats:
			m.set_shader_parameter("donme", t * 9.0 + i * .7)
			m.set_shader_parameter("egim", egim)
			m.set_shader_parameter("zaman", t)
			# Izgara yakın planında LED'ler kadrajı doldurur: parlaklık kısılır.
			m.set_shader_parameter("siddet", .3 if t >= KESME[1] and t < KESME[2] else 1.0)
		var yakin := .3 if t >= KESME[1] and t < KESME[2] else 1.0
		for c in a.cakar: c[0].emission_energy_multiplier = .08 + 7.0 * yakin * cakar(a.faz + c[2], c[1])
		for l in a.arka: l[0].light_energy = .35 + 2.4 * yumusak(a.faz + l[2], l[1])

## Gölgelendiricideki CAKAR ile aynı desen.
func cakar(faz: float, sol: bool) -> float:
	var z := t + faz
	var f := fposmod(z * 1.55, 1.0)
	if fposmod(floor(z * .55), 3.0) > 1.5: return 1.0 if fposmod(z * 3.1 + (.5 if sol else 0.0), 1.0) < .28 else 0.0
	if (f < .5) != sol: return 0.0
	return 1.0 if fposmod(fposmod(f * 2.0, 1.0) * 3.0, 1.0) < .45 else 0.0

## Çevreye düşen ışık LED gibi aç-kapa yapmaz: aynı desenin yumuşatılmışı (göz yormasın).
func yumusak(faz: float, sol: bool) -> float:
	var asil := t
	var top_ := 0.0
	for q in 11:
		t = asil + (q - 5) * .028
		top_ += cakar(faz, sol)
	t = asil
	return top_ / 11.0

# ---------------------------------------------------------------- kamera
func bak(p: Vector3, h: Vector3, fov: float, odak := 0.0, bulanik := 0.0) -> void:
	kam.fov = fov
	kam.look_at_from_position(p, h)
	attr.dof_blur_far_enabled = odak > 0.0
	attr.dof_blur_near_enabled = odak > 0.0
	if odak > 0.0:
		attr.dof_blur_far_distance = odak * 1.35
		attr.dof_blur_far_transition = odak * .9
		attr.dof_blur_near_distance = odak * .7
		attr.dof_blur_near_transition = odak * .4
		attr.dof_blur_amount = bulanik

## Araca bağlı nokta (aracın kendi eksenlerinde).
func na(i: int, p: Vector3) -> Vector3: return araclar[i].n.transform * p

func _kamera() -> void:
	var no := plan_no()
	var son: float = KESME[no + 1] if no < KESME.size() - 1 else SURE
	var k := clampf((T - KESME[no]) / (son - KESME[no]), 0.0, 1.0)
	var y := smoothstep(0.0, 1.0, k)
	dolgu.light_energy = 0.0
	dolgu.omni_range = 7.0
	match no:
		0:   # ıslak asfalt, yansımalar, sonra farlar
			var z := -V * 2.64 - 9.0
			var p := Vector3(cx(z) + .25, .27, z)
			var gec := smoothstep(.9, 2.1, t)
			var bakis := Vector3(1.7, lerpf(-.5, .12, gec), lerpf(z + 6.0, -V * t, gec))
			var uzak := lerpf(3.2, p.distance_to(yer(0, t)), gec)
			bak(p, bakis, 30.0, uzak, .055)
		1:   # ızgaradaki çakarlar
			bak(na(0, Vector3(-.95 + .5 * y, .55, -5.0 + .25 * y)), na(0, Vector3(0, .42, -2.8)), 24.0, 2.3, .07)
		2:   # makamın dönen ön jantı
			dolgu.light_energy = 3.6
			dolgu.position = na(1, Vector3(-2.6, 1.7, -.6))
			bak(na(1, Vector3(-3.3 + .25 * y, .52, -3.0 + .5 * y)), na(1, Vector3(-.95, .42, -1.75)), 25.0, 2.75, .07)
		3:   # krom ızgara ve kaporta
			dolgu.light_energy = .5
			dolgu.position = na(2, Vector3(-2.0 + 3.0 * y, 2.2, -5.0))
			bak(na(2, Vector3(-1.9 + .7 * y, 1.02, -5.6)), na(2, Vector3(-.15, .72, -2.8)), 24.0, 3.2, .06)
		4:   # EN ÖNEMLİ: tampondan konvoyun tamamına
			var g := smoothstep(.55, 2.3, t - KESME[no])
			var p0 := na(0, Vector3(-.25, .5, -5.3))
			var p1 := na(0, Vector3(-4.3, 3.7, -12.5 + 1.5 * k))
			var h0 := na(0, Vector3(0, .55, -2.4))
			var h1 := (yer(0, t) * .35 + yer(3, t) * .65) + Vector3(-.3, .6, 0)
			bak(p0.lerp(p1, g), h0.lerp(h1, g), lerpf(30.0, 36.0, g))
		5:   # sol ön tekerlek, sonra geriye süzülüp makam
			dolgu.light_energy = .9
			dolgu.position = na(0, Vector3(-2.8, 1.8, -.4))
			var g := smoothstep(.25, 1.0, k)
			bak(na(0, Vector3(-2.15 - .9 * g, .32 + .35 * g, -3.0 + 1.4 * g)), na(0, Vector3(-.95, .48, -1.75)).lerp(na(1, Vector3(-.3, .7, -2.0)), g), 44.0)
		6:   # iki makam yan yana
			var a := yer(1, t)
			var b := yer(2, t)
			var orta := (a + b) * .5
			var z := minf(a.z, b.z)
			bak(Vector3(orta.x + 2.2 - 4.4 * y, 1.3, z - 15.5), orta + Vector3(0, .65, 0), 36.0)
		7:   # üst geçitten
			var on := yer(0, t)
			var orta := on.lerp(yer(3, t), .4)
			var p := Vector3(cx(KOPRU_Z) + 7.6, 9.7, KOPRU_Z + 6.4)
			var h := Vector3(1.0, .5, maxf(orta.z, KOPRU_Z + 15.0))
			bak(p, h, lerpf(30.0, 46.0, y))
		8:   # bariyer arkasından geçiş
			dolgu.light_energy = 9.0
			dolgu.omni_range = 22.0
			dolgu.position = Vector3(cx(-V * 16.35) + 7.0, 5.0, -V * 16.35)
			var z := -V * 16.35 + 4.0
			var p := Vector3(cx(z) + 10.1, 2.05, z)
			var hed := yer(0, t)
			var g := smoothstep(16.0, 17.15, t)
			hed = hed.lerp(yer(3, t), g)
			bak(p, hed + Vector3(0, .7, 0), 46.0)
		9:   # arkadan takip, viraj
			var p0 := na(3, Vector3(.2, 1.35, 8.0))
			var p1 := na(3, Vector3(-2.7, 2.9, 10.5))
			bak(p0.lerp(p1, y), na(1, Vector3(0, .9, -1.0)).lerp(na(2, Vector3(0, .7, 0)), y), 40.0)
		10:  # kahraman planı
			var on := yer(0, t)
			var f: Vector3 = -araclar[0].n.basis.z
			var sol: Vector3 = -araclar[0].n.basis.x
			var p := on + f * (8.6 + 1.6 * y) + sol * 2.9 + Vector3(0, .62, 0)
			bak(p, on + Vector3(0, .95, 0) - f * 3.0, 38.0)
		11:  # tünele giriş: arkadan izleyip konvoyla içeri dalar
			var p := Vector3(-.6 + .9 * y, lerpf(3.4, 2.1, y), yer(3, t).z + lerpf(13.0, 11.0, y))
			bak(p, Vector3(1.2, 2.3, yer(0, t).z - 4.0), 46.0)
		12:  # tünel ışıkları kaportalardan sırayla geçer
			dolgu.light_energy = .5
			dolgu.position = na(1, Vector3(-3.0, 2.0, -1.0))
			bak(na(1, Vector3(-4.4, 1.55 - .25 * y, -8.6 + 2.6 * y)), na(1, Vector3(-.1, .75, -.6 + .7 * y)), 30.0, 8.2, .035)
		13:  # ağır çekim: iki makam yan yana
			var a := yer(1, t)
			var b := yer(2, t)
			var orta := (a + b) * .5
			dolgu.light_energy = 1.2
			dolgu.omni_range = 14.0
			dolgu.position = orta + Vector3(0, 3.0, -7.0)
			bak(Vector3(orta.x - 1.3 + 2.6 * y, .95 + .25 * y, orta.z - 22.5 + 2.0 * y), orta + Vector3(0, .8, 0), 31.0)
		14:  # Passat kameranın dibinden geçer
			var z := -V * 5.0
			var p := Vector3(.42, .55, z)
			var g := smoothstep(4.75, 5.35, t)
			dolgu.light_energy = 2.5
			dolgu.omni_range = 9.0
			dolgu.position = p + Vector3(-.5, 2.0, 1.0)
			bak(p, Vector3(lerpf(1.3, 2.6, g), .75, z + 14.0), 52.0)
		15:  # virajı dönen konvoy, yüksekten
			var on := yer(1, t)
			var p := Vector3(cx(-470.0) - 17.0 + 3.0 * y, 27.0 - 3.0 * y, -V * 19.3 + 62.0 - 24.0 * y)
			bak(p, Vector3(on.x + 4.0, 0.0, on.z - 14.0), 40.0)
		16:  # final: konvoy şehrin ışıklarına doğru uzaklaşır
			var z := -V * 22.4 + 45.0
			var zz := z - 48.0 * y
			var p := Vector3(cx(zz) - .5, lerpf(2.4, 8.5, y), zz)
			var h := Vector3(cx(zz - 95.0) + lerpf(0.0, 3.0, y), lerpf(1.2, 6.0, y), zz - 100.0)
			bak(p, h, lerpf(40.0, 34.0, y))
		_:
			pass

func plan_no() -> int:
	var no := 0
	while no < KESME.size() - 1 and T >= KESME[no + 1]: no += 1
	return no

# ---------------------------------------------------------------- başlık
func _ortu() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var W := get_viewport().get_visible_rect().size
	perde = ColorRect.new()
	perde.color = Color.BLACK
	perde.size = W
	ui.add_child(perde)
	var m := sm("""shader_type canvas_item;
uniform float an = 0.0;
void fragment(){
 float a = texture(TEXTURE, UV).a * COLOR.a;
 vec3 c = mix(vec3(.95, .96, .99), vec3(.62, .65, .70), smoothstep(.30, .70, SCREEN_UV.y));
 float x = SCREEN_UV.x - (an * 1.5 - .25);
 c = mix(c, vec3(1.0, .25, .22), exp(-pow((x + .09) * 9.0, 2.0)) * .75);
 c = mix(c, vec3(.3, .5, 1.0), exp(-pow((x - .09) * 9.0, 2.0)) * .75);
 COLOR = vec4(c, a);
}""")
	baslik = Control.new()
	baslik.size = W
	ui.add_child(baslik)
	for q in [["KONVOYU", .175, .35], ["SEN YÖNET", .175, .435], ["MEYDAN 47", .095, .575]]:
		var l := Label.new()
		l.text = q[0]
		l.add_theme_font_override("font", yazitipi())
		l.add_theme_font_size_override("font_size", int(W.x * q[1]))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = Vector2(W.x, W.y * .1)
		l.position.y = W.y * (q[2] - .05)
		l.material = m
		baslik.add_child(l)
	cizgi = ColorRect.new()
	cizgi.color = Color(.75, .1, .1)
	cizgi.size = Vector2(W.x * .22, 4)
	cizgi.position = Vector2(W.x * .28, W.y * .508)
	baslik.add_child(cizgi)
	var mavi := ColorRect.new()
	mavi.color = Color(.12, .3, .85)
	mavi.size = cizgi.size
	mavi.position = Vector2(W.x * .5, W.y * .508)
	baslik.add_child(mavi)
	kart_mat = m

func _ortu_ciz() -> void:
	var p := maxf(1.0 - smoothstep(0.0, .8, T), 0.0)
	if T >= KART: p = 1.0
	perde.color.a = p
	var g := smoothstep(KART, KART + .25, T)
	baslik.visible = T >= KART
	baslik.modulate.a = g
	kart_mat.set_shader_parameter("an", clampf((T - KART - .5) / 2.0, 0.0, 1.0))

# ---------------------------------------------------------------- akış
func kare(an: float) -> void:
	T = an
	t = an
	hiz = 1.0
	var no := plan_no()
	if no >= 11 and no - 11 < EK.size():
		var e: Array = EK[no - 11]
		hiz = e[1]
		t = e[0] + (T - KESME[no]) * hiz
	tunel.visible = no >= 11 and no <= 13
	_araclar()
	for s in siviller:
		var z: float = s[2] + t * 22.0
		s[0].position = Vector3(s[1] + cx(z), 0, z)
		s[0].rotation.y = PI + yon(z)
	_kamera()
	var z0 := -V * 2.64 - 9.0
	for i in 2:
		oncul[i].position = Vector3(cx(z0) + (-1.2 if i == 0 else 3.6), 1.6, z0 + 9.0 + 6.0 * clampf(1.0 - t / 2.0, 0.0, 1.0))
		var g := smoothstep(.1, .6, t) * (1.0 - smoothstep(1.9, 2.6, t))
		oncul[i].light_energy = (.3 + 3.2 * yumusak(.2, i == 0)) * g
		for q in 3:
			var x: Array = yansima[i][q]
			x[0].visible = g > 0.0
			x[1].set_shader_parameter("guc", (.1 + 1.1 * yumusak(.2 + q * .11, i == 0)) * g)
	for l in lambalar: l[1].visible = absf(l[0] - kam.global_position.z) < 190.0
	_ortu_ciz()

func _ready() -> void:
	_g.call_deferred()

func _g() -> void:
	var arg := OS.get_cmdline_user_args()
	var cik: String = arg[0]
	DirAccess.make_dir_recursive_absolute(cik)
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	vp.use_debanding = true
	RenderingServer.environment_set_ssr_roughness_quality(RenderingServer.ENV_SSR_ROUGHNESS_QUALITY_MEDIUM)
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_MEDIUM, false)
	_dunya()
	for k in GECE: araclar.append(_arac_kur(k))
	kam = Camera3D.new()
	attr = CameraAttributesPractical.new()
	kam.attributes = attr
	kam.near = .08
	kam.far = 2000.0
	add_child(kam)
	kam.current = true
	dolgu = OmniLight3D.new()
	dolgu.light_color = Color(.72, .80, 1.0)
	dolgu.omni_range = 7.0
	dolgu.light_specular = .25
	add_child(dolgu)
	# Açılışta konvoydan önce asfalta vuran kırmızı-mavi parıltılar.
	for i in 2:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, .03, .02) if i == 0 else Color(.04, .16, 1.0)
		l.omni_range = 16.0
		l.omni_attenuation = 1.0
		add_child(l)
		oncul.append(l)
		var seritler := []
		for q in 3:
			var m := sm("""shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
uniform vec3 renk;
uniform float guc = 0.0;
""" + GURULTU + """
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
 vec2 p = (UV - .5) * 2.0;
 float k = exp(-p.x * p.x * 7.0) * max(0.0, 1.0 - p.y * p.y);
 k *= .35 + .9 * smoothstep(.35, .75, gur(wp.xz * vec2(1.6, 7.0)));
 ALBEDO = renk * k * guc;
}""")
			m.set_shader_parameter("renk", Vector3(1.0, .03, .02) if i == 0 else Vector3(.03, .14, 1.0))
			var pm := PlaneMesh.new()
			pm.size = Vector2(.55 + q * .25, 7.0 + q * 2.5)
			pm.material = m
			var z0 := -V * 2.64 - 9.0
			var x: float = [-.5, -1.4, .3][q] if i == 0 else [2.2, 3.1, 1.6][q]
			seritler.append([dugum(pm, Vector3(cx(z0) + x, .02, z0 + 6.0 + q * 2.0)), m])
		yansima.append(seritler)
	_ortu()
	var liste: Array = []
	if arg.size() > 2: liste = range(int(arg[1]), int(arg[2]))
	elif arg.size() > 1: liste = Array(arg[1].split(",")).map(func(x): return int(float(x) * FPS))
	else: liste = range(int(SURE * FPS))
	var bas := Time.get_ticks_msec()
	var onceki := -9
	for n in liste:
		if n >= int((KART + .1) * FPS):
			# Kapanışta 3B sahne görünmez; çizdirmek boşa zaman.
			vp.disable_3d = true
		# Atlamalı karelerde serpinti ve ekran etkileri otursun diye birkaç ısınma karesi.
		if n != onceki + 1:
			for q in range(5, 0, -1):
				kare((n - q) / FPS)
				await get_tree().process_frame
		onceki = n
		kare(n / FPS)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_jpg("%s/f%05d.jpg" % [cik, n], .96)
	print("BITTI ", liste.size(), " kare, ", (Time.get_ticks_msec() - bas) / 1000.0, " sn")
	get_tree().quit()
