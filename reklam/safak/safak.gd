extends SceneTree
## Meydan 47 · Şafak Operasyonu: 30 sn reklam sineması. Oyunu değiştirmez.
## Her şey film zamanının (T) işlevidir; aynı T her zaman aynı kareyi verir.
## Kullanım: -- çıktı_klasörü kare_baş kare_son [adım]

const FPS := 60.0
const INIS1 := Vector2(-7.0, 170.0)
const INIS2 := Vector2(8.0, 156.0)

var O; var ana; var s; var M; var U; var Y; var IF
var cam: Camera3D
var helis: Array = []
var erler: Array = []
var post: ShaderMaterial
var toz: MultiMesh
var ot_mat: ShaderMaterial
var gun := Vector3.ZERO
var T := 0.0
var yakin_agac: Array = []

# --- yardımcılar -------------------------------------------------------------
func yer(x: float, z: float) -> float: return Y.yer(Vector2(x, z))
func V(x: float, h: float, z: float) -> Vector3: return Vector3(x, yer(x, z) + h, z)
func sm(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)
func ease_(u: float) -> float: u = clampf(u, 0.0, 1.0); return u * u * (3.0 - 2.0 * u)
func gur(t: float, k: float) -> float: return sin(t * 7.3 + k) * .5 + sin(t * 13.1 + k * 2.7) * .3 + sin(t * 23.9 + k * 5.1) * .2
func h01(n: float) -> float: return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)

# --- gölgelendiriciler -------------------------------------------------------
const GOK := """shader_type sky;
uniform vec3 gun_yon; uniform float zaman = 0.0;
float r(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(r(i), r(i+vec2(1,0)), f.x), mix(r(i+vec2(0,1)), r(i+vec2(1,1)), f.x), f.y); }
float fbm(vec2 p){ float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++){ s += a*n(p); p *= 2.03; a *= 0.5; } return s; }
void sky(){
 vec3 d = EYEDIR; float y = max(d.y, 0.0);
 float g = max(dot(d, normalize(gun_yon)), 0.0);
 vec3 c = mix(vec3(0.52, 0.47, 0.55), vec3(0.17, 0.26, 0.44), pow(clamp(y*2.2, 0.0, 1.0), 0.7));
 c = mix(c, vec3(0.09, 0.14, 0.28), clamp((y-0.45)*1.8, 0.0, 1.0));
 c += vec3(1.0, 0.52, 0.2) * pow(g, 5.0) * 0.85 + vec3(1.0, 0.8, 0.5) * pow(g, 60.0) * 0.8;
 c += vec3(1.0, 0.93, 0.75) * smoothstep(0.9993, 0.9997, g) * 3.0;
 if (d.y > 0.02) {
  vec2 p = d.xz / (d.y + 0.12) * 1.3 + vec2(zaman * 0.006, 0.0);
  float b = smoothstep(0.5, 0.82, fbm(p * vec2(0.8, 2.1))) * smoothstep(0.02, 0.12, d.y);
  vec3 bc = mix(vec3(0.24, 0.24, 0.36), vec3(1.0, 0.56, 0.32), pow(g, 2.0) * 0.9 + 0.08);
  c = mix(c, bc, b * 0.8);
 }
 COLOR = c;
}"""

const SON := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled;
uniform sampler2D ekran : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D derin : hint_depth_texture, filter_nearest;
uniform sampler2D gurultu : repeat_enable, filter_linear_mipmap;
uniform float zaman = 0.0; uniform vec3 gun_yon; uniform vec2 gun_uv = vec2(0.5); uniform float gun_gor = 0.0;
uniform float sis = 1.0; uniform float hava_k = 0.0022; uniform float duvar = 0.0; uniform float duvar_uzak = 60.0; uniform float dof_uzak = 0.0; uniform float odak = 20.0;
void vertex(){ POSITION = vec4(VERTEX.xy, 0.0, 1.0); }
float ng(vec2 p){ return texture(gurultu, p).r; }
void fragment(){
 float d = textureLod(derin, SCREEN_UV, 0.0).r;
 vec3 ndc = vec3(SCREEN_UV, d) * 2.0 - 1.0;
 vec4 w4 = INV_VIEW_MATRIX * INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
 vec3 w = w4.xyz / w4.w; vec3 g = INV_VIEW_MATRIX[3].xyz;
 bool gok = d > 0.99999;
 vec3 yon = normalize(w - g); float L = gok ? 500.0 : min(length(w - g), 500.0);
 // alan derinliği
 float bul = 0.0;
 if (dof_uzak > 0.0) bul = clamp(abs(L - odak) / max(odak, 1.0) - 0.35, 0.0, 1.0) * dof_uzak;
 vec3 c = textureLod(ekran, SCREEN_UV, bul).rgb;
 if (bul > 0.05) { vec2 px = vec2(1.0) / VIEWPORT_SIZE * bul * 2.2;
  c = (c + textureLod(ekran, SCREEN_UV + vec2(px.x, px.y), bul).rgb + textureLod(ekran, SCREEN_UV - vec2(px.x, px.y), bul).rgb + textureLod(ekran, SCREEN_UV + vec2(px.x, -px.y), bul).rgb + textureLod(ekran, SCREEN_UV - vec2(px.x, -px.y), bul).rgb) / 5.0; }
 float gy = max(dot(yon, normalize(gun_yon)), 0.0);
 // dağ tepelerine turuncu, vadiye soğuk mavi
 if (!gok) {
  float taban = mix(0.0, 10.0, smoothstep(150.0, -105.0, w.z));
  float yuk = w.y - taban;
  float tepe = smoothstep(14.0, 44.0, yuk) * smoothstep(55.0, 95.0, L);
  c *= mix(vec3(0.80, 0.88, 1.08), vec3(1.30, 0.98, 0.72), tepe);
 }
 // atmosferik perspektif
 float hava = gok ? 0.0 : 1.0 - exp(-L * hava_k);
 vec3 hava_c = mix(vec3(0.30, 0.38, 0.56), vec3(0.95, 0.62, 0.42), pow(gy, 3.0));
 c = mix(c, hava_c, hava);
 // vadi sisi: ışın boyunca yoğunluk
 float top = 0.0; float adim = min(L, 260.0) / 7.0;
 for (int i = 0; i < 7; i++) {
  float t = adim * (float(i) + 0.6);
  vec3 p = g + yon * t;
  float taban = mix(0.0, 10.0, smoothstep(150.0, -105.0, p.z));
  float h = p.y - taban;
  float n = ng(p.xz * 0.006 + vec2(zaman * 0.012, zaman * 0.004)) * 0.75 + ng(p.xz * 0.021 - vec2(zaman * 0.02, 0.0)) * 0.25;
  float yog = smoothstep(16.0, 0.0, h + (0.5 - n) * 18.0) * smoothstep(0.30, 0.68, n) * smoothstep(8.0, 45.0, t);
  yog += duvar * smoothstep(duvar_uzak, duvar_uzak + 35.0, t) * smoothstep(46.0, 6.0, h) * (0.35 + n);
  top += yog * adim;
 }
 float s = 1.0 - exp(-top * 0.032 * sis);
 vec3 sis_c = mix(vec3(0.38, 0.45, 0.60), vec3(1.0, 0.70, 0.48), pow(gy, 4.0));
 c = mix(c, sis_c, clamp(s, 0.0, 0.96));
 // güneş huzmeleri
 if (gun_gor > 0.0) {
  vec2 dv = (gun_uv - SCREEN_UV) / 22.0; vec2 p = SCREEN_UV; float isik = 0.0;
  for (int i = 0; i < 22; i++) { p += dv; if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) continue; isik += step(0.99999, textureLod(derin, p, 0.0).r) * (1.0 - float(i) / 26.0); }
  float yak = exp(-length((SCREEN_UV - gun_uv) * vec2(0.56, 1.0)) * 2.4);
  c += vec3(1.0, 0.66, 0.36) * isik / 22.0 * yak * 0.75 * gun_gor;
 }
 // renk düzenleme
 float l = dot(c, vec3(0.299, 0.587, 0.114));
 c = mix(vec3(l), c, 0.92);
 c = mix(c * vec3(0.90, 0.98, 1.10), c * vec3(1.06, 1.0, 0.90), smoothstep(0.15, 0.75, l));
 c = clamp((c - 0.5) * 1.07 + 0.5, 0.0, 1.0);
 c *= 1.0 - 0.42 * pow(length((SCREEN_UV - 0.5) * vec2(1.0, 1.15)), 2.3);
 c += (fract(sin(dot(SCREEN_UV + fract(zaman), vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.018;
 ALBEDO = c;
}"""

const GOVDE := """shader_type spatial;
render_mode specular_schlick_ggx;
uniform bool doku_boya = false;
uniform sampler2D boya : filter_linear_mipmap, repeat_enable, source_color;
varying vec3 ym;
void vertex(){ ym = VERTEX; }
float r(vec3 p){ p = fract(p * .1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n(vec3 p){ vec3 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f);
 return mix(mix(mix(r(i), r(i+vec3(1,0,0)), f.x), mix(r(i+vec3(0,1,0)), r(i+vec3(1,1,0)), f.x), f.y), mix(mix(r(i+vec3(0,0,1)), r(i+vec3(1,0,1)), f.x), mix(r(i+vec3(0,1,1)), r(i+vec3(1,1,1)), f.x), f.y), f.z); }
void fragment(){
 vec3 yesil = vec3(0.215, 0.250, 0.150);
 vec3 c = COLOR.rgb; bool cam_ = false; bool metal = false;
 vec3 renk = yesil;
 if (!doku_boya) {
  float mx = max(c.r, max(c.g, c.b)), mn = min(c.r, min(c.g, c.b));
  if (c.b > c.r + 0.03 && mx < 0.45) { cam_ = true; renk = vec3(0.025, 0.045, 0.065); }
  else if (mx > 0.75 && mn > 0.7) { renk = vec3(0.42, 0.43, 0.42); }
  else if (c.r > 0.5 && c.b < 0.35) { renk = yesil * 1.12; }
  else if (c.r > 0.6 && c.g < 0.3) { renk = vec3(0.45, 0.03, 0.03); EMISSION = vec3(0.35, 0.0, 0.0); }
  else if (c.g > 0.6 && c.r < 0.3) { renk = vec3(0.03, 0.4, 0.2); EMISSION = vec3(0.0, 0.3, 0.1); }
  else if (mx < 0.2) { renk = vec3(0.03, 0.032, 0.035); }
  else if (c.b > c.g) { renk = vec3(0.16, 0.17, 0.18); metal = true; }
  else renk = yesil * (0.85 + mx * 0.4);
 }
 // panel çizgileri, boya lekesi ve aşınma
 float leke = n(ym * 1.4) * 0.6 + n(ym * 5.0) * 0.4;
 if (!cam_) {
  renk *= 0.82 + leke * 0.36;
  float cz = abs(fract(ym.z * 0.95) - 0.5), cy = abs(fract(ym.y * 1.35 + 0.2) - 0.5);
  renk *= 1.0 - 0.35 * (step(0.487, cz) + step(0.488, cy));
  float asinma = smoothstep(0.74, 0.86, n(ym * 9.0)) * smoothstep(0.45, 0.7, n(ym * 1.1 + 7.0));
  renk = mix(renk, vec3(0.20, 0.21, 0.19), asinma * 0.55);
  renk = mix(renk, vec3(0.16, 0.12, 0.08), smoothstep(1.5, 0.7, ym.y) * leke * 0.4);
 }
 ALBEDO = renk;
 ROUGHNESS = cam_ ? 0.07 : (metal ? 0.38 : 0.62);
 METALLIC = cam_ ? 0.55 : (metal ? 0.6 : 0.12);
 SPECULAR = cam_ ? 0.9 : 0.35;
 float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
 EMISSION += (cam_ ? vec3(0.28, 0.23, 0.22) : vec3(0.16, 0.17, 0.22)) * rim + renk * vec3(0.34, 0.38, 0.50);
}"""

const TOZ := """shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D gurultu : repeat_enable;
varying vec2 kay;
void vertex(){
 kay = INSTANCE_CUSTOM.xy;
 float sc = length(MODEL_MATRIX[0].xyz);
 MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sc, INV_VIEW_MATRIX[1] * sc, INV_VIEW_MATRIX[2] * sc, MODEL_MATRIX[3]);
}
void fragment(){
 vec2 q = UV - 0.5;
 float n = texture(gurultu, UV * 0.55 + kay).r;
 float a = smoothstep(0.5, 0.05, length(q) + (n - 0.5) * 0.35);
 ALBEDO = COLOR.rgb * (0.86 + n * 0.28);
 ALPHA = a * COLOR.a;
 ALPHA *= smoothstep(0.6, 2.5, -VERTEX.z);
}"""

const OT := """shader_type spatial;
render_mode cull_disabled;
uniform float zaman = 0.0; uniform vec3 rotor1; uniform vec3 rotor2; uniform float guc1 = 0.0; uniform float guc2 = 0.0;
varying float uc;
void vertex(){
 uc = UV.y;
 vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 vec3 kok = MODEL_MATRIX[3].xyz;
 vec2 it = vec2(sin(zaman * 2.1 + kok.x * 0.7 + kok.z * 0.4), cos(zaman * 1.6 + kok.z * 0.9)) * 0.07;
 vec3 rr[2] = { rotor1, rotor2 }; float gg[2] = { guc1, guc2 };
 for (int i = 0; i < 2; i++) {
  vec2 u = kok.xz - rr[i].xz; float L = length(u);
  float k = gg[i] * smoothstep(26.0, 3.0, L);
  it += normalize(u + vec2(0.001)) * k * (0.5 + 0.28 * sin(zaman * 22.0 - L * 1.4 + kok.x * 3.0));
 }
 vec3 yerel = (inverse(MODEL_MATRIX) * vec4(w + vec3(it.x, -length(it) * 0.35, it.y) * uc * uc, 1.0)).xyz;
 VERTEX = yerel;
}
void fragment(){
 ALBEDO = mix(vec3(0.10, 0.09, 0.04), COLOR.rgb, uc);
 ROUGHNESS = 0.9; SPECULAR = 0.05;
 NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
 EMISSION = COLOR.rgb * vec3(1.0, 0.7, 0.4) * uc * uc * 0.035;
}"""

# --- kurulum -----------------------------------------------------------------
func _initialize(): _g.call_deferred()

func mat(kod: String) -> ShaderMaterial:
	var sh := Shader.new(); sh.code = kod
	var m := ShaderMaterial.new(); m.shader = sh
	return m

func mi(ag: Mesh, yer_: Vector3, kok: Node, m: Material = null) -> MeshInstance3D:
	var d := MeshInstance3D.new(); d.mesh = ag; d.position = yer_
	if m != null: d.material_override = m
	kok.add_child(d); return d

func duz(c: Color, e := 0.0, r := .6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r
	if e > 0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
	return m

func bayrak() -> ImageTexture:
	var im := Image.create(300, 200, false, Image.FORMAT_RGB8)
	for y in 200:
		for x in 300:
			var p := Vector2(x, y)
			var c := Color("e30a17")
			if p.distance_to(Vector2(100, 100)) < 50 and p.distance_to(Vector2(112.5, 100)) > 40: c = Color.WHITE
			im.set_pixel(x, y, c)
	var yildiz := PackedVector2Array()
	for i in 10:
		var a := PI + i * PI / 5.0
		yildiz.append(Vector2(170, 100) + Vector2(cos(a), sin(a)) * (25.0 if i % 2 == 0 else 10.0))
	for y in range(70, 130):
		for x in range(140, 200):
			if Geometry2D.is_point_in_polygon(Vector2(x, y), yildiz): im.set_pixel(x, y, Color.WHITE)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func kutu(b: Vector3, p: Vector3, kok: Node, m: Material) -> MeshInstance3D:
	var k := BoxMesh.new(); k.size = b
	return mi(k, p, kok, m)

func heli_kur(no: int, kapi_yan: float) -> Dictionary:
	var h := Node3D.new(); root.add_child(h)
	var ic := Node3D.new(); h.add_child(ic)
	var parca := {}
	IF.kopter(14, func(ad, ag, p):
		var d := MeshInstance3D.new(); d.name = ad; d.mesh = ag; d.position = p; ic.add_child(d); parca[ad] = d
		return d)
	var g: MeshInstance3D = parca["Govde14"]
	var gm := mat(GOVDE)
	for i in g.mesh.get_surface_count():
		var ad: String = g.mesh.surface_get_name(i)
		var m := gm.duplicate()
		if ad != "duz": m.set_shader_parameter("doku_boya", true)
		g.set_surface_override_material(i, m)
	var yesil := mat(GOVDE); yesil.set_shader_parameter("doku_boya", true)
	# kuyruk rotoru ve pervane düğümleri oyunun kendi ağlarıdır
	var bm := StandardMaterial3D.new(); bm.albedo_texture = bayrak(); bm.roughness = .55
	bm.emission_enabled = true; bm.emission_texture = bm.albedo_texture; bm.emission_energy_multiplier = .18
	var karanlik := duz(Color(.006, .008, .012), 0.0, 1.0)
	karanlik.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var kapi: Node3D = null
	for yan in [-1.0, 1.0]:
		var q := QuadMesh.new(); q.size = Vector2(1.05, .7)
		var f := mi(q, Vector3(yan * 1.375, 1.95, 2.55), ic, bm); f.rotation.y = yan * PI / 2
		var l := Label3D.new(); l.text = "TSK · %d" % (4701 + no); l.font = load("res://font/BarlowCondensed.ttf")
		l.font_size = 96; l.pixel_size = .0042; l.modulate = Color(.72, .74, .68); l.outline_size = 0; l.shaded = true; l.double_sided = false
		l.position = Vector3(yan * 1.382, 1.42, 2.55); l.rotation.y = yan * PI / 2; ic.add_child(l)
		var isik := SphereMesh.new(); isik.radius = .05; isik.height = .1
		mi(isik, Vector3(yan * 1.9, 1.35, 7.4), ic, duz(Color(1, .1, .05) if yan < 0 else Color(.05, 1, .3), 3.0))
	# yan kapı: karanlık kabin, eşik ve geriye kayan sürgülü kapı
	var x := kapi_yan * 1.36
	kutu(Vector3(.04, 1.55, 1.95), Vector3(x, 1.86, .15), ic, karanlik)
	kutu(Vector3(.09, .07, 2.05), Vector3(x + kapi_yan * .03, 1.07, .15), ic, duz(Color(.12, .13, .12), 0, .4))
	kutu(Vector3(.09, .07, 2.05), Vector3(x + kapi_yan * .03, 2.66, .15), ic, duz(Color(.06, .07, .05), 0, .5))
	kapi = Node3D.new(); ic.add_child(kapi)
	kutu(Vector3(.06, 1.55, 1.95), Vector3(x + kapi_yan * .07, 1.86, .15), kapi, yesil)
	kutu(Vector3(.02, .5, .7), Vector3(x + kapi_yan * .11, 2.08, .15), kapi, duz(Color(.03, .05, .07), 0, .08))
	var flas := SphereMesh.new(); flas.radius = .13; flas.height = .26
	var f1 := mi(flas, Vector3(0, 3.35, 6.5), ic, duz(Color(1, .08, .04), 5.0))
	var disk: MeshInstance3D = parca["Disk"]
	return {"kok": h, "ic": ic, "rotor": parca["Pervane"], "kuyruk": parca["KuyrukModel"], "kapi": kapi, "yan": kapi_yan, "flas": f1, "disk": disk, "p": Vector3.ZERO, "yaw": 0.0}

func er_kur(no: int, heli: int, sira: int) -> Dictionary:
	var d: MultiMeshInstance3D = M.figur_dugum("komando", M.DUR, no, "*")
	root.add_child(d)
	d.extra_cull_margin = 3.0
	return {"d": d, "heli": heli, "sira": sira, "no": no, "p": Vector3.ZERO, "esya": U.BIRIM["komando"][3], "boy": .98 + h01(no * 3.1) * .07}

func poz(e: Dictionary, p: Vector3, yaw: float, eylem: int, faz: float) -> void:
	e.p = p; e.eylem = eylem
	e.d.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * e.boy), p)
	var mm: MultiMesh = e.d.multimesh
	mm.set_instance_color(0, Color(1, 1, 1, eylem + .97))
	mm.set_instance_custom_data(0, M.ozel_birim(eylem, faz, e.esya, U.fark(e.no)))

func ot_agi() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new(); r.seed = 11
	for i in 16:
		var a := r.randf() * TAU; var k := Vector3(cos(a), 0, sin(a)) * r.randf() * .16
		var en := Vector3(-sin(a), 0, cos(a)) * .016
		var uc := k + Vector3(cos(a) * r.randf_range(.03, .18), r.randf_range(.28, .62), sin(a) * r.randf_range(.03, .18))
		var orta := k.lerp(uc, .55) + Vector3(0, .04, 0)
		var c := Color(.45, .36, .17).lerp(Color(.24, .27, .12), r.randf())
		for v in [[k - en, 0.0], [k + en, 0.0], [orta + en * .6, .55], [k - en, 0.0], [orta + en * .6, .55], [orta - en * .6, .55], [orta - en * .6, .55], [orta + en * .6, .55], [uc, 1.0]]:
			st.set_color(c); st.set_uv(Vector2(0, v[1])); st.set_normal(Vector3.UP); st.add_vertex(v[0])
	return st.commit()

func otlar(merkezler: Array) -> void:
	ot_mat = mat(OT)
	var ag := ot_agi()
	var r := RandomNumberGenerator.new(); r.seed = 5
	for m in merkezler:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = ag
		mm.instance_count = int(m[2])
		for i in mm.instance_count:
			var a := r.randf() * TAU; var d := sqrt(r.randf()) * float(m[1])
			var x: float = m[0].x + cos(a) * d; var z: float = m[0].y + sin(a) * d
			var o := r.randf_range(.55, 1.15)
			for L in [INIS1, INIS2, Vector2(-6.3, 171.0)]:
				var uz := Vector2(x, z).distance_to(L)
				if uz < 16.0: o *= lerpf(.48, .75, clampf((uz - 5.0) / 11.0, 0.0, 1.0))
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(o, o, o)), Vector3(x, yer(x, z) - .03, z)))
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = ot_mat; n.add_to_group("ot")
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(n)
	var tas := SphereMesh.new(); tas.radius = 1.0; tas.height = 1.5; tas.radial_segments = 7; tas.rings = 3
	for m in merkezler:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = tas
		mm.instance_count = 420 if m[1] > 20.0 else 130
		for i in mm.instance_count:
			var x: float = m[0].x + r.randf_range(-1, 1) * float(m[1]); var z: float = m[0].y + r.randf_range(-1, 1) * float(m[1])
			var o := r.randf_range(.04, .13) * (2.6 if i % 23 == 0 else 1.0)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(o * 1.3, o * .7, o)), Vector3(x, yer(x, z) + o * .2, z)))
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = duz(Color(.24, .22, .20), 0, .95)
		root.add_child(n)

func cam_agaci(p: Vector3, boy: float) -> void:
	var k := Node3D.new(); k.position = p; root.add_child(k)
	var govde := CylinderMesh.new(); govde.top_radius = .06; govde.bottom_radius = .2; govde.height = boy; govde.radial_segments = 7
	mi(govde, Vector3(0, boy * .5, 0), k, duz(Color(.10, .07, .05), 0, .95))
	var r := RandomNumberGenerator.new(); r.seed = int(p.x * 13 + p.z * 7)
	var igne := mat(OT)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dallar := 120
	for i in dallar:
		var u := float(i) / dallar
		var y := boy * (.16 + u * .86)
		var a := i * 2.4 + r.randf()
		var L := (1.0 - u) * boy * .34 + .35
		var yon := Vector3(cos(a), 0, sin(a)); var yan := Vector3(-sin(a), 0, cos(a))
		var kok := Vector3(0, y, 0)
		for j in 11:
			var w := float(j) / 11.0
			var q := kok + yon * L * w + Vector3(0, -L * w * w * .34, 0)
			for sag in [-1.0, 1.0]:
				var uc: Vector3 = q + yan * sag * L * .34 * (1.0 - w * .7) + yon * L * .14 + Vector3(0, -.04, 0)
				var c := Color(.05, .10, .06).lerp(Color(.13, .19, .09), r.randf())
				for v in [[q - yon * .2, .1], [q + yon * .2, .1], [uc, .45]]:
					st.set_color(c); st.set_uv(Vector2(0, v[1])); st.set_normal(Vector3.UP); st.add_vertex(v[0])
	var d := mi(st.commit(), Vector3.ZERO, k, igne)
	yakin_agac.append({"d": k, "m": igne, "f": p.x + p.z})

func ortam_kur() -> void:
	gun = Vector3(.42, .17, -.89).normalized()
	var e: Environment
	for w in s.find_children("*", "WorldEnvironment", true, false): e = w.environment
	var I = load("res://betik/isik.gd")
	I.ortam(e, Color("6f86c4"), Color("b08a8c"), Color("54483c"), .74)
	var gk := mat(GOK.replace("shader_type sky;", "shader_type sky;"))
	gk.set_shader_parameter("gun_yon", gun)
	e.sky = Sky.new(); e.sky.sky_material = gk
	e.background_mode = Environment.BG_SKY
	e.fog_enabled = false
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8a92b4"); e.ambient_light_energy = .85
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.08
	e.glow_enabled = true; e.glow_intensity = .45; e.glow_hdr_threshold = .9; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	s.gunes.look_at_from_position(Vector3.ZERO, -Vector3(.55, .30, -.78).normalized(), Vector3.UP)
	s.gunes.light_color = Color("ffb46e")
	s.gunes.light_energy = 2.25
	s.gunes.shadow_blur = 1.4
	# karşı yönden soğuk dolgu: gövdeler ve yüzler karanlıkta kaybolmasın
	var dolgu := DirectionalLight3D.new(); root.add_child(dolgu)
	dolgu.look_at_from_position(Vector3.ZERO, -Vector3(-.6, .45, .65).normalized(), Vector3.UP)
	dolgu.light_color = Color("8ea6e0"); dolgu.light_energy = .85
	dolgu_isik = dolgu; dolgu.shadow_enabled = false
	yuz_isigi = DirectionalLight3D.new(); root.add_child(yuz_isigi)
	yuz_isigi.light_color = Color("c9b8b0"); yuz_isigi.light_energy = .55; yuz_isigi.shadow_enabled = false; yuz_isigi.visible = false
	post = mat(SON)
	var gt := NoiseTexture2D.new(); var fn := FastNoiseLite.new(); fn.seed = 3; fn.frequency = .012; fn.fractal_octaves = 4
	gt.noise = fn; gt.seamless = true; gt.width = 512; gt.height = 512
	post.set_shader_parameter("gurultu", gt)
	post.set_shader_parameter("gun_yon", gun)
	post.render_priority = -128
	var q := QuadMesh.new(); q.size = Vector2(2, 2)
	var pq := mi(q, Vector3.ZERO, root, post)
	pq.extra_cull_margin = 16000.0
	pq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# toz
	var tm := mat(TOZ); tm.set_shader_parameter("gurultu", gt); tm.render_priority = 2
	toz = MultiMesh.new(); toz.transform_format = MultiMesh.TRANSFORM_3D; toz.use_colors = true; toz.use_custom_data = true
	var tq := QuadMesh.new(); tq.size = Vector2(1, 1); toz.mesh = tq
	toz.instance_count = 2600
	var tn := MultiMeshInstance3D.new(); tn.multimesh = toz; tn.material_override = tm
	tn.custom_aabb = AABB(Vector3(-300, -50, -300), Vector3(600, 200, 600))
	tn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tn)
	gk.set_shader_parameter("zaman", 0.0)

# --- helikopter yolları -------------------------------------------------------
## Vadinin üstünde uçuş: yükseklik zemine göre.
func ucus(x: float, h: float, z: float) -> Vector3: return Vector3(x, yer(Y.orta(z), z) + h, z)

## [yer, dönüş(0 = kuzeye), yunuslama, yatış]
func heli_yolu(i: int, t: float) -> Array:
	var ini: Vector2 = INIS1 if i == 0 else INIS2
	if t < 5.10:                              # sisten çıkış: güneye, kameraya doğru
		var t0 := 2.57
		var z := -12.0 + (t - t0) * 30.0 if i == 0 else -72.0 + (t - t0) * 30.0
		var x: float = Y.orta(z) * .4 + (0.0 if i == 0 else -11.0)
		var h := (13.0 if i == 0 else 17.0) + sin(t * 1.3 + i) * .6
		return [ucus(x, h, z), PI, -.09, sin(t * .9 + i * 2) * .05]
	if t < 7.65:
		var z := 150.0 - (t - 5.10) * 34.0 + i * 34.0
		var x: float = Y.orta(z) * .55 + i * 10.0
		var h := 21.0 + i * 5.0 + sin(t * 1.7 + i) * .7
		return [ucus(x, h, z), -.02 * cos(z * .021), -.1, -.06 * sin((t - 5.1) * 1.5 + i)]
	if t < 10.27:
		var gec := 8.30 if i == 0 else 9.31
		var z := 20.0 - (t - gec) * 38.0
		var h := 10.5 + i * 2.0
		return [Vector3(Y.orta(20.0) + (-1.0 if i == 0 else 3.5), yer(Y.orta(20.0), 20.0) + h, z), 0.0, -.13, (-.07 if i == 0 else .08) * sin(t * 2.0)]
	if t < 12.34:
		var z := -55.0 - (t - 10.27) * 13.0 - i * 16.0
		var p := ucus(-9.0 + i * 17.0, 34.0 + i * 5.0, z)
		if i == 1 and t > 12.0:                # kadrajın önünden geçen gövde: doğal geçiş
			var u := (t - 12.0) / .34
			p = Vector3(-17.0 + u * 27.0, yer(0, -30) + 39.5 - u * 1.5, -51.0 - u * 2.0)
			return [p, -PI / 2.0, -.05, .1]
		return [p, 0.0, -.07, .03 * sin(t * 1.4 + i)]
	if t < 14.71:
		var yav := t - 12.34
		var z := ini.y - 34.0 + yav * 9.0 - yav * yav * 1.7 - (0.0 if i == 0 else 6.0)
		return [Vector3(ini.x + i * 9.0, yer(ini.x, ini.y) + 24.0 + i * 5.0 - yav * 1.8, z), 0.0, .03 + yav * .025, .03 * sin(t * 1.8 + i)]
	# iniş
	var temas := 18.97 if i == 0 else 19.80
	var h := 0.0
	var pitch := 0.0
	if t < temas:
		var u := clampf((t - 14.71) / (temas - 14.71), 0.0, 1.0)
		h = (1.0 - u) * (1.0 - u) * (12.5 + i * 5.0) + (1.0 - u) * .8
		pitch = .055 * (1.0 - ease_((u - .55) / .45)) + .015
	else:
		var d := t - temas
		h = -.11 * exp(-d * 5.0) * sin(d * 14.0)
		pitch = .015 * exp(-d * 4.0)
	var z := ini.y - (1.0 - ease_((t - 14.71) / 3.6)) * 7.0
	return [Vector3(ini.x, yer(ini.x, ini.y) + h, z), 0.0, pitch, .02 * sin(t * 2.0 + i) * clampf((temas - t) * .5, 0.0, 1.0)]

func heli_guncelle(t: float) -> void:
	for i in 2:
		var h: Dictionary = helis[i]
		var q := heli_yolu(i, t)
		var p: Vector3 = q[0]
		var havada := 1.0 if t < (18.97 if i == 0 else 19.80) else 0.0
		p += Vector3(gur(t * 1.7, i * 3.0) * .03, gur(t * 2.3, i * 5.0) * .045, 0) * (havada * .9 + .1)
		h.p = p; h.yaw = q[1]
		h.kok.transform = Transform3D(Basis(Vector3.UP, q[1]) * Basis(Vector3.RIGHT, q[2]) * Basis(Vector3.BACK, q[3]), p)
		h.rotor.rotation.y = t * 33.0 + i * .7
		h.kuyruk.rotation.x = t * 47.0 + i
		h.disk.visible = true
		h.flas.visible = fposmod(t + i * .31, 1.1) < .09
		var ac := 1.0 if t >= 12.34 else 0.0
		h.kapi.position.z = ac * 2.15
		h.kok.visible = t >= (1.75 if i == 0 else 2.9)

# --- komandolar --------------------------------------------------------------
## Toplanma düzeni: iki beşli kama, kuzeye bakar.
func dizi(no: int) -> Vector2:
	var l := [Vector2(-4.6, 188.0), Vector2(-6.4, 190.0), Vector2(-2.8, 190.2), Vector2(-7.9, 192.4), Vector2(-1.6, 192.6),
		Vector2(3.6, 187.0), Vector2(1.8, 189.4), Vector2(5.4, 189.2), Vector2(.9, 192.0), Vector2(6.9, 191.6)]
	return Vector2(l[no].x * .62, l[no].y)

func er_guncelle(t: float) -> void:
	for e in erler:
		var h: Dictionary = helis[e.heli]
		var yan: float = h.yan
		var k: int = e.sira
		var no: int = e.no
		e.d.visible = false
		if t < 12.34: continue
		var hb: Transform3D = h.kok.transform
		var cikis: float = 19.75 + k * .36 + e.heli * .17          # kapıdan atlama anı
		if e.heli == 1: cikis = max(cikis, 20.05 + k * .36)
		var atla_sure := .45
		if t < cikis:
			if k > 2 and t < 19.0: continue
			# kabinde: kapı ağzında çömelmiş bekler
			var z := [.15, -.6, .9, -.2, .5][k] as float
			var ic := 1.24 if k < 3 else .9
			if k == 0 and t < 14.71: ic = 1.42
			var p: Vector3 = hb * Vector3(yan * ic, .55 if k > 0 else .62, z)
			poz(e, p, h.yaw - yan * PI / 2.0 + (.25 if k == 1 else (-.3 if k == 2 else 0.0)), M.SURUS if k > 0 or t < 14.71 else M.COMEL, t * 1.4 + no)
			e.d.visible = true
			continue
		e.d.visible = true
		var ini: Vector2 = INIS1 if e.heli == 0 else INIS2
		var kapi := Vector3(ini.x + yan * 1.35, yer(ini.x, ini.y) + .95, ini.y + .15 + (k - 2) * .22)
		var yere := Vector2(ini.x + yan * (2.7 + (k % 2) * .5), ini.y + .4 + (k - 2) * .7)
		var yy := yer(yere.x, yere.y)
		var bas: float = cikis + atla_sure
		if t < bas:
			var u: float = (t - cikis) / atla_sure
			var p := kapi.lerp(Vector3(yere.x, yy, yere.y), u)
			p.y = lerpf(kapi.y, yy, u * u) + sin(u * PI) * .22
			poz(e, p, -yan * PI / 2.0, M.ATLA, u * 3.0)
			continue
		# koşu: kapının önünden toplanma yerine
		var hedef := dizi(no)
		var ara := Vector2(ini.x + yan * 5.0, ini.y + 7.0 + k * .4)
		var var_ := minf(23.75, bas + 2.35 + (4 - k) * .06)
		var bekle := .55 if no == 0 else .12
		var u := clampf((t - bas - bekle) / max(.4, var_ - bas - bekle), 0.0, 1.0)
		var w := u * u * (1.6 - .6 * u) if u < 1.0 else 1.0
		var a := yere.lerp(ara, w); var b := ara.lerp(hedef, w)
		var p := a.lerp(b, w)
		var ileri := (ara - yere).lerp(hedef - ara, w)
		var yaw := atan2(-ileri.x, -ileri.y)
		var eylem: int = M.KOSU
		var yol := yere.distance_to(ara) + ara.distance_to(hedef)
		var faz := w * yol * 2.5 + no * 1.3
		if t < bas + bekle:
			eylem = M.COMEL; faz = 0.0; yaw = -yan * PI / 2.0
		elif u >= 1.0:
			eylem = M.TETIKTE if no % 3 != 0 else M.GOZLE
			faz = t * 1.6 + no * 2.1
			yaw = 0.0 + (h01(no * 9.7) - .5) * .9
		elif u > .86:
			eylem = M.NISAN_YURU
			yaw = lerp_angle(yaw, 0.0, (u - .86) / .14)
		var q := Vector3(p.x, yer(p.x, p.y), p.y)
		poz(e, q, yaw, eylem, faz)

# --- toz ve ot rüzgârı --------------------------------------------------------
func rotor_gucu(i: int, t: float) -> Array:
	var h: Dictionary = helis[i]
	var p: Vector3 = h.p
	var z := yer(p.x, p.z)
	var g := clampf(1.0 - (p.y - z - 1.0) / 16.0, 0.0, 1.0)
	return [Vector3(p.x, z, p.z + .3), g]

func toz_guncelle(t: float) -> void:
	var n := 0
	var bas := Color(.62, .49, .34)
	for i in 2:
		var temas := 18.97 if i == 0 else 19.80
		var adet := 1000
		var gecis := t >= 7.65 and t < 10.27
		for k in adet:
			var omur := 1.5 + h01(k * 1.7 + i) * 1.1
			var dogum := floorf((t + h01(k * 3.3 + i * 7) * omur) / omur) * omur - h01(k * 3.3 + i * 7) * omur
			var yas := t - dogum
			var u := yas / omur
			var h: Dictionary = helis[i]
			var q := heli_yolu(i, dogum)
			var hp: Vector3 = q[0]
			var zemin := yer(hp.x, hp.z)
			var g := clampf(1.0 - (hp.y - zemin - 1.0) / 11.0, 0.0, 1.0)
			if gecis: g = clampf(g * 3.0, 0.0, .5) if absf(hp.z - 20.0) < 16.0 else 0.0
			elif dogum < 15.6: g = 0.0
			elif dogum < 16.24: g *= sm(15.6, 16.24, dogum) * .45
			if dogum > temas: g *= lerpf(1.0, .28, sm(temas, temas + 2.2, dogum))
			if g <= .02: continue
			var a := h01(k * 5.1 + i) * TAU
			var r0 := 1.5 + h01(k * 7.7) * 4.5
			var hiz := (4.0 + h01(k * 2.9) * 7.0) * g
			var d := r0 + hiz * (1.0 - exp(-yas * 1.4)) / 1.4 * 1.6
			var x := hp.x + cos(a + yas * .35) * d
			var z := hp.z + sin(a + yas * .35) * d
			var yuk := .12 + h01(k * 11.3) * .5 + u * u * (1.2 + h01(k * 13.7) * 2.6) * g + maxf(0.0, d - 7.0) * .06
			var boy := (.35 + h01(k * 4.4) * .5) * (.6 + u * 2.6)
			if h01(k * 17.0) < .16:      # savrulan küçük taş ve çöp
				boy = .05 + h01(k) * .05; yuk = .1 + sin(minf(u * 1.4, 1.0) * PI) * (.3 + h01(k * 2.2)) * g
			var al := g * sm(0.0, .18, u) * (1.0 - u) * (.52 if boy > .2 else .9)
			toz.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * boy), Vector3(x, yer(x, z) + yuk, z)))
			var c := bas.lerp(Color(.92, .70, .45), h01(k * 6.1) * .6) if boy > .2 else Color(.28, .22, .14)
			toz.set_instance_color(n, Color(c.r, c.g, c.b, al))
			toz.set_instance_custom_data(n, Color(h01(k * 8.8), h01(k * 9.9), 0, 0))
			n += 1
	if t >= 10.27 and t < 12.34:
		for j in [Vector2(-14, -176), Vector2(12, -198), Vector2(22, -168)]:
			for k in 34:
				var yas := fposmod(t * .55 + k / 34.0 + j.x, 1.0)
				var x: float = j.x + yas * yas * 6.0 + sin(k * 2.1) * yas
				var boy := .9 + yas * 4.2
				toz.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * boy), Vector3(x, yer(j.x, j.y) + 1.0 + yas * 15.0, j.y)))
				toz.set_instance_color(n, Color(.30, .28, .32, sm(0.0, .1, yas) * (1.0 - yas) * .8))
				toz.set_instance_custom_data(n, Color(h01(k * 8.8), h01(k * 9.9), 0, 0))
				n += 1
	# bot tozu
	for e in erler:
		var ilk: float = 20.20 + (e.sira * .36 if e.heli == 0 else .17 + e.sira * .36)
		var d: float = t - ilk
		if d < 0 or d > 1.1: continue
		for k in 22:
			if n >= toz.instance_count: break
			var a := h01(k * 3.7 + e.no) * TAU
			var r := .15 + (1.0 - exp(-d * 4.0)) * (.4 + h01(k + e.no) * .5)
			var ini: Vector2 = INIS1 if e.heli == 0 else INIS2
			var yan: float = helis[e.heli].yan
			var m := Vector2(ini.x + yan * (2.7 + (e.sira % 2) * .5), ini.y + .4 + (e.sira - 2) * .7)
			var x := m.x + cos(a) * r; var z := m.y + sin(a) * r
			var boy: float = .1 + d * .45
			toz.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * boy), Vector3(x, yer(x, z) + .06 + d * .18 * h01(k * 5.0), z)))
			toz.set_instance_color(n, Color(.72, .58, .40, (1.0 - d / 1.1) * .55))
			toz.set_instance_custom_data(n, Color(h01(k * 8.8), h01(k * 9.9), 0, 0))
			n += 1
	# havada uçuşan ince toz: güneşte parlar
	for k in 220:
		if n >= toz.instance_count: break
		var c := cam.global_position
		var f := -cam.global_transform.basis.z
		var p := c + f * (3.0 + h01(k * 2.1) * 16.0) + cam.global_transform.basis.x * (h01(k * 3.1) - .5) * 9.0 + cam.global_transform.basis.y * (h01(k * 4.1) - .5) * 15.0
		p += Vector3(sin(t * .7 + k), sin(t * .5 + k * 2.0), cos(t * .6 + k)) * .35
		toz.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * (.012 + h01(k) * .018)), p))
		toz.set_instance_color(n, Color(1.0, .82, .55, .35))
		toz.set_instance_custom_data(n, Color(0, 0, 0, 0))
		n += 1
	toz.visible_instance_count = n

# --- kamera ------------------------------------------------------------------
## [konum, bakış, dikey görüş açısı, sarsıntı, odak uzaklığı, bulanıklık]
func kamera(t: float) -> Array:
	var h1: Vector3 = helis[0].p
	var h2: Vector3 = helis[1].p
	var b1: Transform3D = helis[0].kok.transform
	if t < 2.57:                              # 01 vadi, sis, otlar ve çam dalı
		var u := ease_((t - .47) / 2.4)
		var p := V(9.0, 1.25, 66.0).lerp(V(7.4, 1.35, 60.0), u)
		return [p, V(1.0, 10.0, -20.0), 50.0, .004, 30.0, 0.0]
	if t < 5.10:                              # 02 sisin içinden; 4.73 üstümüzden geçer
		var d := 0.0
		if t < 4.25: d = lerpf(34.0, 13.0, ease_((t - 2.57) / 1.68))
		else: d = lerpf(13.0, -4.0, clampf((t - 4.25) / .85, 0.0, 1.0))
		var p := Vector3(h1.x + 2.6, h1.y - lerpf(3.2, 5.2, ease_((t - 3.2) / 1.5)), h1.z + d)
		var bak := h1 + Vector3(0, 2.0, -1.0 - ease_((t - 4.5) / .6) * 3.0)
		var sar := .02 + .22 * exp(-pow((t - 4.73) * 3.6, 2.0))
		return [p, bak, 54.0, sar, maxf(8.0, d), 0.0]
	if t < 7.65:                              # 03 sol ön çapraz -> yan gövde, bayrak
		var u := ease_((t - 6.30) / .95)
		var ofs := Vector3(-14.0, 2.6, -15.5).lerp(Vector3(-17.5, 1.1, 2.5), u)
		var bak := h1 + Vector3(0, 2.1, 0).lerp(Vector3(0, 2.0, 1.6), u)
		return [h1 + ofs + Vector3(gur(t, 1), gur(t, 2), 0) * .12, bak, lerpf(50.0, 42.0, u), .012, 18.0, 1.3]
	if t < 10.27:                             # 04 ağaçların dibinden
		var cx: float = Y.orta(20.0) + 3.2
		var p := V(cx, .62, 22.0)
		var ilk := p + Vector3(-.5, 7.5, 5.0)
		var bak := ilk
		if t >= 7.95:
			var hedef := h1.lerp(h2, ease_((t - 9.0) / .28))
			bak = ilk.lerp(hedef + Vector3(0, 1.0, 0), ease_((t - 7.95) / .3))
			if t > 9.5: bak = bak.lerp(Vector3(p.x - 2.0, p.y + 6.0, p.z - 45.0), ease_((t - 9.5) / .65))
		var sar := .01 + .2 * exp(-pow((t - 8.32) * 3.2, 2.0)) + .16 * exp(-pow((t - 9.33) * 3.2, 2.0))
		return [p, bak, 62.0, sar, 30.0, 0.0]
	if t < 12.34:                             # 05 hedef bölge
		var u := ease_((t - 10.27) / 2.0)
		var p := Vector3(0, yer(0, -30) + 46.0, -22.0).lerp(Vector3(0, yer(0, -30) + 43.0, -38.0), u)
		var fov := 40.0 - 13.0 * ease_((t - 11.6) / .6)
		return [p, Vector3(1.0, 20.0 - 6.0 * ease_((t - 11.6) / .6), -190.0), fov, .008, 100.0, 0.0]
	if t < 14.71:                             # 06 açık kapı -> gövde boyunca geri
		var yan: float = helis[0].yan
		var u := ease_((t - 13.85) / .86)
		var ofs := Vector3(yan * lerpf(6.4, 5.6, ease_((t - 12.34) / 1.5)), 2.15, -2.2).lerp(Vector3(yan * 10.5, 3.6, 13.0), u)
		var bak := Vector3(yan * 1.2, 1.75, .25).lerp(Vector3(0, 2.6, 4.0), u)
		return [b1 * ofs, b1 * bak, lerpf(46.0, 54.0, u), .018, 6.0, 1.6]
	var g := yer(INIS1.x, INIS1.y)
	if t < 17.09:                             # 07 yerden, iniş ve toz
		var u := ease_((t - 14.71) / 2.38)
		var p := V(INIS1.x + 13.0, .55, INIS1.y - 17.0).lerp(V(INIS1.x + 11.6, .62, INIS1.y - 15.2), u)
		var bak := Vector3(INIS1.x, g + lerpf(9.5, 4.2, u), INIS1.y - 1.0)
		return [p, bak, 58.0, .006 + .03 * sm(16.0, 16.6, t), 20.0, 0.25]
	if t < 20.02:                             # 08 ön sağ çapraz, tekerleğe yaklaşma
		var u := ease_((t - 17.09) / 2.4)
		var p := V(INIS1.x + 12.0, .82, INIS1.y - 14.5).lerp(V(INIS1.x + 7.2, .8, INIS1.y - 8.6), u)
		var bak := Vector3(INIS1.x + .5, g + 2.7, INIS1.y - 1.5).lerp(Vector3(INIS1.x + 1.2, g + 1.9, INIS1.y - .6), u)
		var sar := .005 + .09 * exp(-maxf(0.0, t - 18.97) * 7.0) * float(t >= 18.97) + .05 * exp(-maxf(0.0, t - 19.8) * 7.0) * float(t >= 19.8)
		var v := ease_((t - 19.55) / .47)
		p = p.lerp(V(INIS1.x + 8.2, .6, INIS1.y - 1.8), v)
		bak = bak.lerp(Vector3(INIS1.x + 2.2, g + 1.1, INIS1.y - .8), v)
		return [p, bak, lerpf(56.0, 50.0, u), sar, 9.0, 0.25]
	var bot := Vector3(INIS1.x + helis[0].yan * 2.7, g, INIS1.y - 1.0)
	if t < 21.30:                             # 09 ilk bot toprakta -> omzun arkasından
		var u := ease_((t - 20.62) / .68)
		var er: Vector3 = erler[0].p
		var p := (bot + Vector3(3.9, .42, -2.5)).lerp(er + Vector3(2.0, 2.9, -4.6), u)
		var bak := (bot + Vector3(-.1, .5, .1)).lerp(er + Vector3(-.3, 1.1, 3.5), u)
		return [p, bak, lerpf(34.0, 50.0, u), .004 + .025 * exp(-maxf(0.0, t - 20.2) * 8.0), 3.1, 1.6]
	if t < 22.85:                             # 09b iki helikopterden iniş
		var u := ease_((t - 21.30) / 1.55)
		var p := V(1.4, 3.6, 203.0).lerp(V(.6, 4.0, 204.5), u)
		var bak := Vector3(0, g + 2.3, 170.0)
		return [p, bak, 60.0, .012, 22.0, .6]
	# 10 operasyon ekibi
	var u := ease_((t - 22.85) / 1.42)
	var p := V(-.4, 3.5, 201.0).lerp(V(-.2, 4.2, 205.0), u)
	var yuksel := ease_((t - 23.85) / .9)
	p.y += yuksel * yuksel * 5.0
	return [p, Vector3(.2, g + 3.6, 166.0), 58.0, .004, 20.0, 0.0]

# --- sahne 11 ve 12: komandoların yürüyüşü ------------------------------------
const GECIS := 24.27
const CEPHE := 25.50
var yuz_isigi: DirectionalLight3D
var dolgu_isik: DirectionalLight3D
var ui: Array = []
## 11: kampa (kuzeye) yürüyüş. Öndeki asker (no 5) sağda ve açıkta: sağ kolundaki bayrak görünür.
const YUR1 := [Vector2(0.2, 186.6), Vector2(-1.8, 187.6), Vector2(-3.6, 188.9), Vector2(-0.8, 189.6), Vector2(-5.0, 190.5),
	Vector2(2.6, 184.8), Vector2(0.9, 188.4), Vector2(-2.4, 191.0), Vector2(0.0, 191.8), Vector2(-4.0, 192.4)]
## 12: kameraya doğru kama düzeni; helikopterler ve güneş arkalarında. İlk değer öndekine göre yer.
const YUR2 := [Vector2(0, 0), Vector2(-0.68, -1.4), Vector2(0.72, -1.7), Vector2(-1.0, -3.3), Vector2(1.05, -3.5),
	Vector2(0.02, -3.0), Vector2(-0.4, -4.9), Vector2(0.5, -5.3), Vector2(-1.25, -6.2), Vector2(1.3, -6.5)]
const HIZ1 := 0.80      # hafif ağır çekim
const HIZ2 := 0.90
const ADIM := 3.7       # yürüyüş fazı / metre: ayak kaymaz

func yuruyus(t: float) -> void:
	for e in erler:
		var no: int = e.no
		var p: Vector2; var yaw := 0.0; var yol := 0.0
		if t < CEPHE:
			yol = (t - GECIS + .35) * HIZ1
			p = YUR1[no] + Vector2(0, -yol)
		else:
			yol = (t - CEPHE) * HIZ2
			p = Vector2(-1.0, 188.4) + YUR2[no] + Vector2(0, yol)
			yaw = PI
		e.d.visible = true
		poz(e, Vector3(p.x, yer(p.x, p.y), p.y), yaw + (h01(no * 5.3) - .5) * .08, M.DAG_YURU, yol * ADIM + no * 1.9)

func yuruyus_kamera(t: float) -> Array:
	if t < CEPHE:                             # 11 arkadan omuz hizası -> yandan bayrak
		var u := ease_((t - GECIS) / (CEPHE - GECIS - .18))
		var on: Vector3 = erler[5].p
		var omuz: Vector3 = on + Vector3(.41, 1.04, 0) * (erler[5].boy as float)
		var p0 := V(0.5, 1.72, 195.0 - (t - GECIS) * HIZ1)
		var p1 := V(3.2, 1.62, 188.6)
		var p2: Vector3 = omuz + Vector3(1.05, .22, 1.22)
		var p := p0.lerp(p1, u).lerp(p1.lerp(p2, u), u)
		var bak0 := V(2.6, 1.75, 170.0)
		var bak1: Vector3 = omuz + Vector3(-.22, .05, -.28)
		return [p, bak0.lerp(bak1, ease_(u * 1.08)), lerpf(50.0, 40.0, u), .006, lerpf(8.0, 1.8, u), lerpf(0.4, 1.5, u)]
	# 12 yerden 50 cm, askerlerle birlikte geri; 26.25'ten sonra üstlerinden vadiye
	var onz := 188.4 + (t - CEPHE) * HIZ2
	var p := V(-1.0, .52, onz + 5.0)
	var bak := Vector3(-.6, yer(-.6, 180.0) + 2.7, 170.0)
	var w := clampf((t - 26.22) / (27.51 - 26.22), 0.0, 1.0)
	var wy := ease_(pow(w, .8))
	var wz := w * w * (2.2 - 1.2 * w)
	p.z = lerpf(p.z, 180.5, wz)
	p.x = lerpf(p.x, .9, ease_(w * 1.6))
	p.y += wy * 10.0
	bak = bak.lerp(Vector3(0.5, yer(0, 60.0) + 7.0, 60.0), ease_(w * 1.15))
	return [p, bak, lerpf(61.0, 58.0, w), .005, lerpf(5.0, 40.0, w), .6 * (1.0 - w)]

func guncelle(t: float) -> void:
	T = t
	heli_guncelle(t)
	var k: Array
	if t < GECIS:
		er_guncelle(t)
		k = kamera(t)
	else:
		yuruyus(t)
		k = yuruyus_kamera(t)
	# yürüyüş planlarında kameradan yumuşak dolgu: yüzler ve sırt karanlıkta kalmasın
	yuz_isigi.visible = t >= GECIS
	dolgu_isik.light_color = Color("b4b0bc") if t >= 14.71 else Color("8ea6e0")
	if t >= GECIS:
		var yon: Vector3 = ((k[1] as Vector3) - (k[0] as Vector3)).normalized()
		yuz_isigi.look_at_from_position(Vector3.ZERO, Vector3(yon.x, -.25, yon.z), Vector3.UP)
	var p: Vector3 = k[0]; var b: Vector3 = k[1]
	var sar: float = k[3]
	p.y = maxf(p.y, yer(p.x, p.z) + .22)
	cam.fov = k[2]
	cam.look_at_from_position(p, b + Vector3(gur(t, 11), gur(t, 23), gur(t, 37)) * sar * 2.2, Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, gur(t, 51) * sar * .05)
	toz_guncelle(t)
	var r1 := rotor_gucu(0, t); var r2 := rotor_gucu(1, t)
	var om: Array = [ot_mat]
	for a in yakin_agac:
		om.append(a.m)
		a.d.rotation.z = sin(t * 1.4 + a.f) * .008 + (r1[1] * .02 * sin(t * 17.0) if a.d.position.distance_to(r1[0]) < 22.0 else 0.0)
	for m in om:
		m.set_shader_parameter("zaman", t)
		m.set_shader_parameter("rotor1", r1[0]); m.set_shader_parameter("guc1", r1[1] * 1.15)
		m.set_shader_parameter("rotor2", r2[0]); m.set_shader_parameter("guc2", r2[1] * 1.15)
	# sis, güneş, alan derinliği
	var sis := 1.0; var duvar := 0.0; var uzak := 60.0
	if t < 2.57: sis = 1.25; duvar = 1.25; uzak = 66.0 - ease_((t - 1.6) / .97) * 6.0
	elif t < 5.10: sis = 1.0; duvar = lerpf(1.3, .35, ease_((t - 2.9) / 1.6)); uzak = lerpf(34.0, 80.0, ease_((t - 2.57) / 1.4))
	elif t < 10.27: sis = .85
	elif t < 12.34: sis = .32
	elif t < 14.71: sis = .7
	elif t < GECIS: sis = .5
	elif t < CEPHE: sis = .45
	else: sis = lerpf(.5, 1.0, ease_((t - 26.3) / 1.0))
	post.set_shader_parameter("sis", sis)
	post.set_shader_parameter("hava_k", .0009 if t >= 10.27 and t < 12.34 else .0022)
	post.set_shader_parameter("duvar", duvar)
	post.set_shader_parameter("duvar_uzak", uzak)
	post.set_shader_parameter("zaman", t)
	post.set_shader_parameter("odak", k[4])
	post.set_shader_parameter("dof_uzak", k[5])
	var gp := cam.global_position + gun * 300.0
	var gor := 0.0
	if not cam.is_position_behind(gp):
		var uv := cam.unproject_position(gp) / root.get_visible_rect().size
		post.set_shader_parameter("gun_uv", uv)
		gor = 1.0 - clampf(maxf(absf(uv.x - .5) - .6, absf(uv.y - .5) - .6) * 2.5, 0.0, 1.0)
	post.set_shader_parameter("gun_gor", gor * (1.6 if t >= GECIS else 1.0))
	s.gunes.directional_shadow_max_distance = 320.0 if t >= 10.27 and t < 12.34 else 110.0

func kur() -> void:
	O = root.get_node("Oyun"); O.kayit_acik = false; O.k.ses = false; O.k.rehber = 99; O.k.sinema = 0; O.k.kalite = 2; O.k.fps = 0
	M = load("res://betik/modeller.gd"); U = load("res://betik/uniforma.gd"); Y = load("res://betik/dag_harita.gd"); IF = load("res://betik/itfaiye.gd")
	seed(2047)
	ana = load("res://ana.tscn").instantiate(); root.add_child(ana); ana.telefon = true
	for i in 5: await process_frame
	ana._boyut()
	var r = O.yeni_satir(104); r.birim = O.veri.ihbar[104].fleet.duplicate()
	ana._saha_ac(r)
	s = ana.saha
	# oyunun simülasyonu tim iniş yapana kadar ekransız ilerler
	var n := 0
	while s.konvoy.evre != "pusu" and n < 3000:
		s.adimla(.0333); n += 1
	ana.durdu = true
	ana.set_process(false)
	s.set_process(false)
	cam = Camera3D.new(); root.add_child(cam); cam.near = .12; cam.far = 1500.0
	ortam_kur()
	helis = [heli_kur(0, 1.0), heli_kur(1, -1.0)]
	for i in 10: erler.append(er_kur(i, i / 5, i % 5))
	otlar([[Vector2(9.0, 62.0), 11.0, 900], [Vector2(Y.orta(20.0) + 2.0, 20.0), 12.0, 1100], [Vector2(-3.0, 166.0), 24.0, 7500], [Vector2(0.0, 194.0), 17.0, 1800]])
	# oyunun iri soluk ot tutamları yakın planda kâğıt gibi duruyor: kamera yakınında kaldır
	for nd in s.find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = nd.multimesh
		if mm.mesh == null or mm.mesh.get_aabb().size.y < .4 or mm.mesh.get_aabb().size.y > .85 or mm.instance_count < 2000: continue
		for i in mm.instance_count:
			var tr: Transform3D = nd.global_transform * mm.get_instance_transform(i)
			var p := Vector2(tr.origin.x, tr.origin.z)
			for L in [[INIS1, 30.0], [INIS2, 26.0], [Vector2(0, 195), 22.0], [Vector2(9, 62), 14.0], [Vector2(Y.orta(20.0) + 3.0, 20.0), 14.0]]:
				if p.distance_to(L[0]) < L[1]:
					var t2 := mm.get_instance_transform(i)
					mm.set_instance_transform(i, Transform3D(t2.basis.scaled(Vector3.ZERO), t2.origin)); break
	cam_agaci(V(12.3, -.1, 59.5), 6.0)
	# ön plan çamları
	for a in [[14.6, 55.0, 7.5], [16.5, 44.0, 9.5], [-14.0, 40.0, 8.0], [Y.orta(20.0) + 8.2, 17.0, 8.5], [Y.orta(20.0) - 7.5, 12.0, 10.0], [Y.orta(20.0) + 9.5, 30.0, 7.0], [Y.orta(20.0) - 9.0, 28.0, 8.0],
			[-27.0, 160.0, 9.0], [-24.0, 184.0, 7.0], [25.0, 176.0, 8.5], [27.0, 150.0, 10.0], [22.0, 196.0, 7.5]]:
		cam_agaci(V(a[0], -.1, a[1]), a[2])

## Oyunun kendi birlikleri: sinema boyunca sahne dışında bekler.
func oyun_gizle() -> void:
	for e in s.ekipler:
		for u in e.u: u.p = Vector2(0, 900.0); u.yol = []
	gizle_araclar()

func gizle_araclar() -> void:
	for a in s.araclar: a.dugum.visible = false
	for h in s.konvoy.heliler: h.a.dugum.visible = false

func _g():
	var a := OS.get_cmdline_user_args()
	await kur()
	oyun_gizle()
	for c in ana.get_children():
		if c is CanvasItem: c.visible = false
	s.ciz()
	gizle_araclar()
	cam.make_current()
	var liste: Array
	if a[1].contains(","): liste = Array(a[1].split(",")).map(func(x): return int(x))
	else: liste = range(int(a[1]), int(a[2]), int(a[3]) if a.size() > 3 else 1)
	var t0 := Time.get_ticks_msec()
	for f in liste:
		var ad := "%s/%05d.jpg" % [a[0], f]
		if FileAccess.file_exists(ad): continue
		RenderingServer.render_loop_enabled = false     # kayda girmeyen kareleri çizme
		guncelle(f / FPS)
		await process_frame
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [a[0], f], .95)
	print("BITTI ", liste.size(), " kare ", (Time.get_ticks_msec() - t0) / 1000.0, " sn")
	quit()
