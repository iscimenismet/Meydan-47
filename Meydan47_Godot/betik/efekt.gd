class_name Efekt
extends Node3D
## Sahadaki 3B efektler: gaz, su, alev, duman, kıvılcım, zemin izi.
## Parçacığın doğum bilgisi (yer, hız, ömür, boy) çoklu ağın dönüşüm matrisine yazılır, hareketini gölgelendirici hesaplar.
## İşlemci yalnız yeni parçacık doğarken çalışır. Zaman sahadan gelir; oyun durunca efekt de durur.

const PARCA := """shader_type spatial;
render_mode unshaded, KARISIM, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
uniform float zaman;
uniform float isik = 1.0;
uniform vec3 ruzgar = vec3(.55, .05, -.25);
uniform sampler2D doku : repeat_enable, filter_linear_mipmap;
varying vec4 renk;
varying vec3 bilgi;
varying float yer;
// matris: x hız · y (doğum, ömür, sürtünme) · z (ilk boy, son boy, çekim) · w yer.  INSTANCE_CUSTOM: x tohum, y tür, z rüzgâr payı, w uzama
void vertex(){
 vec3 h = MODEL_MATRIX[0].xyz, a = MODEL_MATRIX[1].xyz, s = MODEL_MATRIX[2].xyz, p = MODEL_MATRIX[3].xyz;
 float t = zaman - a.x, o = t / max(a.y, .001);
 vec3 v = h;
 if (a.z > .01) { float e = exp(-a.z * t); p += h * (1.0 - e) / a.z; v = h * e; } else p += h * t;
 p.y += .5 * s.z * t * t; v.y += s.z * t;
 p += ruzgar * INSTANCE_CUSTOM.z * t;
 if (INSTANCE_CUSTOM.y > .5 && INSTANCE_CUSTOM.y < 1.5) p.y = max(p.y, .15);
 float boy = mix(s.x, s.y, 1.0 - (1.0 - o) * (1.0 - o));
 if (o < 0.0 || o >= 1.0) boy = 0.0;
 vec3 g = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
 vec2 k = VERTEX.xy;
 if (INSTANCE_CUSTOM.w > .001) {
  vec3 gv = (VIEW_MATRIX * vec4(v, 0.0)).xyz;
  float l = length(gv.xy);
  vec2 d = l > .01 ? gv.xy / l : vec2(0.0, 1.0);
  k = vec2(-d.y, d.x) * k.x * boy + d * k.y * (boy + l * INSTANCE_CUSTOM.w);
 } else {
  float c = INSTANCE_CUSTOM.x * 6.283 + (INSTANCE_CUSTOM.y < 1.5 ? t * (INSTANCE_CUSTOM.x - .5) * 1.2 : 0.0);
  k = vec2(cos(c) * k.x - sin(c) * k.y, sin(c) * k.x + cos(c) * k.y) * boy;
 }
 yer = p.y + k.y * .7;
 g.xy += k;
 VERTEX = g;
 renk = COLOR;
 bilgi = vec3(o, INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y);
}
void fragment(){
 float o = bilgi.x, r = length(UV - .5) * 2.0;
 float n = texture(doku, UV * .55 + bilgi.y * 7.3 + vec2(o * .15, 0.0)).r;
 float a; vec3 k = renk.rgb;
 if (bilgi.z < 1.5) { // 0-1 duman, gaz
  a = smoothstep(1.0, .1, r + (n - .5) * 1.1);
  k *= (.72 + .5 * n) * isik;
  a *= smoothstep(0.0, .08, o) * (1.0 - smoothstep(.45, 1.0, o)) * smoothstep(-.05, .5, yer);
 } else if (bilgi.z < 2.5) { // 2 alev
  a = smoothstep(1.0, .25, r + (n - .5) * 1.2 + o * .35);
  k = mix(vec3(1.0, .86, .38), mix(vec3(1.0, .4, .04), vec3(.62, .07, .01), smoothstep(.4, .95, o)), smoothstep(.05, .5, o + r * .35));
  a *= smoothstep(0.0, .1, o) * (1.0 - o * o) * 1.25;
 } else if (bilgi.z < 3.5) { // 3 su, kıvılcım, iz
  a = smoothstep(1.0, .0, r) * (1.0 - smoothstep(.7, 1.0, o));
 } else { a = smoothstep(1.0, 0.0, r); a *= a * (1.0 - o); } // 4 parlama
 ALBEDO = k; ALPHA = a * renk.a;
}"""

const LEKE := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform float zaman;
uniform sampler2D doku : repeat_enable, filter_linear_mipmap;
varying vec4 b;
varying vec3 r;
void vertex(){ b = INSTANCE_CUSTOM; r = COLOR.rgb * 1.0; b.w = COLOR.a; }
void fragment(){
 float o = clamp((zaman - b.x) / b.y, 0.0, 1.0);
 float n = texture(doku, UV * .7 + b.z).r;
 float a;
 if (b.z > 5.0) a = smoothstep(.5, .3, abs(UV.x - .5)) * smoothstep(0.0, .15, UV.y) * smoothstep(1.0, .85, UV.y);
 else a = smoothstep(1.0, .55, length(UV - .5) * 2.0 + (n - .5) * .9);
 ALBEDO = r; ALPHA = a * b.w * smoothstep(0.0, .5, zaman - b.x) * (1.0 - smoothstep(.55, 1.0, o));
}"""

## Cop vuruşunun kısa süreli kavisi.
const YAY := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float zaman;
varying float t;
void vertex(){ t = (zaman - INSTANCE_CUSTOM.x) / .2; if (t < 0.0 || t > 1.0) VERTEX = vec3(0.0); }
void fragment(){ float bas = min(1.0, t * 1.9); float a = smoothstep(bas - .75, bas, UV.x) * step(UV.x, bas) * (1.0 - t); ALBEDO = vec3(1.0); ALPHA = a * (.1 + .4 * UV.y) * .55; }"""

var zaman := 0.0
var _kat := {}
var _mat: Array = []
var _dugum := {}

func kur(gece: bool, kar: bool) -> void:
	var g := FastNoiseLite.new()
	g.seed = 47
	g.frequency = .035
	g.fractal_octaves = 4
	var im := g.get_seamless_image(128, 128)
	im.generate_mipmaps()
	var doku := ImageTexture.create_from_image(im)
	var dort := ArrayMesh.new()
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-.5, .5, 0), Vector3(.5, .5, 0), Vector3(.5, -.5, 0), Vector3(-.5, -.5, 0)])
	d[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	d[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	d[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	dort.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	for x in [["duman", 1300, "blend_mix", 2], ["su", 1500, "blend_mix", 1], ["kopuk", 900, "blend_mix", 3], ["alev", 900, "blend_mix", 3], ["parlama", 260, "blend_add", 4]]:
		_katman(x[0], dort, x[1], PARCA.replace("KARISIM", x[2]), x[3], doku)
		_mat[-1].set_shader_parameter("isik", .88 if gece else 1.0)
	var p := PlaneMesh.new()
	p.size = Vector2.ONE
	_katman("leke", p, 120, LEKE, -1, doku)
	_katman("yay", _yay_agi(), 24, YAY, 4, doku)

func _katman(ad: String, m: Mesh, n: int, kod: String, sira: int, doku: Texture2D) -> void:
	var sh := Shader.new()
	sh.code = kod
	var mt := ShaderMaterial.new()
	mt.shader = sh
	mt.render_priority = sira
	mt.set_shader_parameter("doku", doku)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = n
	var bos := Transform3D(Basis(Vector3.ZERO, Vector3(-99, 1, 0), Vector3.ZERO), Vector3.ZERO)
	for i in n:
		mm.set_instance_transform(i, bos)
		mm.set_instance_custom_data(i, Color(-99, .1, 0, 0))
	mm.custom_aabb = AABB(Vector3(-900, -10, -900), Vector3(1800, 120, 1800))
	var d := MultiMeshInstance3D.new()
	d.multimesh = mm
	d.material_override = mt
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(d)
	_kat[ad] = [mm, 0, n]
	_mat.append(mt)

func _yay_agi() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		for x in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var u: float = (i + x[0]) / 14.0
			var a := lerpf(2.5, .75, u)
			var r := lerpf(.6, 1.02, x[1])
			st.set_uv(Vector2(u, x[1]))
			st.add_vertex(Vector3(lerpf(.3, -.12, u), 1.14 - cos(a) * r, -sin(a) * r))
	return st.commit()

func ilerle(z: float) -> void:
	zaman = z
	for m in _mat: m.set_shader_parameter("zaman", z)

## Bir parçacık doğurur. tur: 0 duman, 1 yere çöken gaz, 2 alev, 3 su ve kıvılcım, 4 parlama.
func at(kat: String, p: Vector3, hiz: Vector3, omur: float, b0: float, b1: float, renk: Color, tur := 0, cekim := 0.0, surt := 0.0, ruzgar := 1.0, uzama := 0.0, gecikme := 0.0) -> void:
	var k: Array = _kat[kat]
	var i: int = k[1]
	k[1] = (i + 1) % k[2]
	k[0].set_instance_transform(i, Transform3D(Basis(hiz, Vector3(zaman + gecikme, omur, surt), Vector3(b0, b1, cekim)), p))
	k[0].set_instance_color(i, renk)
	k[0].set_instance_custom_data(i, Color(randf(), tur, ruzgar, uzama))

func leke(p: Vector2, boy: Vector2, aci: float, omur: float, renk: Color, serit := false) -> void:
	var k: Array = _kat.leke
	var i: int = k[1]
	k[1] = (i + 1) % k[2]
	k[0].set_instance_transform(i, Transform3D(Basis(Vector3.UP, aci) * Basis.from_scale(Vector3(boy.x, 1, boy.y)), Vector3(p.x, .058 + (i % 12) * .0012, p.y)))
	k[0].set_instance_color(i, renk)
	k[0].set_instance_custom_data(i, Color(zaman, omur, 6.0 if serit else randf() * 4, 0))

func rast(r: float) -> Vector3: return Vector3(randf_range(-r, r), randf_range(-r, r), randf_range(-r, r))

## Saniyede n parçacık için bu adımda kaç tane doğacağı.
func adet(n: float, dt: float) -> int:
	var x := n * dt
	return int(x) + int(randf() < x - floorf(x))

func v3(p: Vector2, y := 0.0) -> Vector3: return Vector3(p.x, y, p.y)


# --- Hazır efektler ----------------------------------------------------------

func cop_yayi(p: Vector2, yon: float, ters: bool) -> void:
	var k: Array = _kat.yay
	var i: int = k[1]
	k[1] = (i + 1) % k[2]
	k[0].set_instance_transform(i, Transform3D(Basis(Vector3.UP, yon) * Basis(Vector3.BACK, .5 if ters else -.35) * Basis.from_scale(Vector3(-1 if ters else 1, 1, 1) * 1.12), v3(p)))
	k[0].set_instance_custom_data(i, Color(zaman, 0, 0, 0))

func darbe(p: Vector2, yon: Vector2) -> void:
	var o := v3(p, .85)
	at("parlama", o, Vector3.ZERO, .12, .5, 1.0, Color(1, .95, .8, .55), 4)
	for i in 5: at("duman", o + rast(.1), v3(yon * randf_range(.6, 1.8), randf_range(.2, 1.0)) + rast(.5), randf_range(.25, .45), .1, .4, Color(.86, .82, .75, .5), 0, -1.0, 3.0, .2)

## Elden sıkılan sprey: memede ince, ileride açılan damlacıklı koni ve arkasında asılı kalan sis.
func sprey(a: Vector3, b: Vector3, dt: float) -> void:
	var f := b - a
	var l := maxf(f.length(), .5)
	var y := f / l
	for i in adet(190, dt):
		var h := y * randf_range(9.5, 12) + rast(.95)
		at("su", a + y * randf() * .25, h, minf(.62, l / 8.5) * randf_range(.75, 1.1), .045, .2, Color(1, .66, .3, .6), 3, -1.2, 1.4, .1, .05)
	for i in adet(70, dt):
		var h := y * randf_range(6.5, 9.5) + rast(.8)
		at("duman", a + y * .12, h, randf_range(.55, 1.1), .08, randf_range(.9, 1.6), Color(1, .7, .4, .34), 0, -.25, 2.3, .4)
	for i in adet(14, dt): at("parlama", a, y * 1.5, .06, .1, .22, Color(1, .85, .6, .35), 4)

## Araç üstündeki biber gazı topu: uzun, yayılan turuncu huzme.
func biber_huzmesi(a: Vector3, b: Vector3, dt: float) -> void:
	var f := b - a
	var l := maxf(f.length(), 1.0)
	var y := f / l
	var hz := 17.0
	for i in adet(190, dt):
		at("su", a + _agiz(y) + y * randf() * .8, y * randf_range(hz * .9, hz * 1.15) + rast(1.3), l / hz * randf_range(.7, 1.05), .1, .42, Color(1, .62, .26, .55), 3, -1.0, .3, .1, .05)
	for i in adet(120, dt):
		at("duman", a + _agiz(y) + y * randf() * .5, y * randf_range(hz * .75, hz) + rast(1.5), l / hz * randf_range(1.0, 1.7), .5, randf_range(2.1, 3.2), Color(1, .66, .34, .3), 0, -.2, .75, .4)
	# Hedefte yayılan yer sisi
	for i in adet(26, dt):
		var u := Vector2.from_angle(randf() * TAU) * randf_range(.4, 2.4)
		at("duman", b + Vector3(u.x * .6, randf_range(-.6, .2), u.y * .6), v3(u * .9 + Vector2(y.x, y.z) * 1.4, randf_range(.1, .6)), randf_range(1.6, 2.8), .8, randf_range(2.2, 3.4), Color(.98, .72, .42, randf_range(.2, .34)), 1, .05, 1.0, 1.0, 0, l / hz)

## Türbin ağzında rastgele nokta.
func _agiz(y: Vector3) -> Vector3:
	var u := y.cross(Vector3.UP).normalized()
	var t := randf() * TAU
	return (u * cos(t) + u.cross(y) * sin(t)) * sqrt(randf()) * .55

## Ses yayını: panelden çıkan yay biçimli hava dalgası.
func ses_dalgasi(a: Vector3, yon: Vector2) -> void:
	for h in 3:
		for i in 26:
			var u := yon.rotated((i / 25.0 - .5) * 1.0)
			at("duman", a + v3(u * .5), v3(u * 15.0, -a.y * .55), .85, .18, .75, Color(.86, .84, 1, .42), 0, 0, 0, 0, 0, h * .16)

## Yerde biriken gaz bulutu. o: 0-1 ilerleme.
func gaz_bulutu(p: Vector2, r: float, o: float, dt: float, renk := Color(.9, .92, .87)) -> void:
	var guc := 1.0 - smoothstep(.6, 1.0, o)
	for i in adet(16 + r * 4, dt * guc):
		var a := Vector2.from_angle(randf() * TAU)
		var ic := randf() * r * .45
		at("duman", v3(p + a * ic, randf_range(.2, .5)), v3(a * r * randf_range(.25, .75), randf_range(.25, .9)), randf_range(2.0, 3.6), .5, randf_range(1.9, 3.3), Color(renk, randf_range(.22, .4)), 1, .06, 1.1, 1.0)
	# Kapsülün ağzından fışkıran yoğun jet
	for i in adet(26, dt * guc):
		at("duman", v3(p, .15), v3(Vector2.from_angle(randf() * .7 + p.x) * randf_range(1.5, 3), randf_range(1.5, 3.2)), randf_range(.7, 1.2), .15, 1.1, Color(renk.lightened(.3), .5), 0, 0, 2.2, .8)

func su_huzmesi(a: Vector3, b: Vector3, dt: float, ince := false) -> void:
	var yatay := Vector2(b.x - a.x, b.z - a.z).length()
	var hz := 13.0 if ince else 19.0
	var t := maxf(.12, yatay / hz)
	var g := -9.0
	var v := (b - a) / t
	v.y = (b.y - a.y - .5 * g * t * t) / t
	var ad := a + v.normalized() * .1
	for i in adet(110 if ince else 190, dt):
		at("su", ad + v * randf() * dt, v + rast(.3 if ince else .55), t * randf_range(.96, 1.06), .1 if ince else .16, .26 if ince else .6, Color(.86, .95, 1, .55), 3, g, 0, 0, .05)
	for i in adet(14 if ince else 40, dt):
		at("duman", ad + v * randf() * t * .5, v * .5 + rast(.8), t + .25, .2, 1.0 if ince else 1.7, Color(.88, .95, 1, .15), 0, -2, .8, .3)
	# Çarpma noktasında saçılma ve sis
	for i in adet(22 if ince else 75, dt):
		var y := Vector3(v.x, 0, v.z).normalized()
		at("su", b + rast(.25), y * randf_range(.5, 4) + Vector3(randf_range(-3, 3), randf_range(1, 4.5), randf_range(-3, 3)) * (.5 if ince else 1.0), randf_range(.25, .55), .09, .16, Color(.9, .97, 1, .75), 3, -11, .4, 0, .03, t)
	for i in adet(9 if ince else 20, dt):
		at("duman", b + rast(.4), Vector3(v.x, 1.5, v.z) * .12 + rast(.7), randf_range(.5, 1.0), .5, 1.4 if ince else 2.6, Color(.93, .97, 1, .26), 0, 0, 1, .7, 0, t)

func alev(p: Vector3, boy: float, dt: float, genis := .45, duman := true) -> void:
	for i in adet(34, dt):
		var r := Vector3(randf_range(-genis, genis), randf_range(-.1, .15), randf_range(-genis, genis) * .7) * boy
		at("alev", p + r, Vector3(randf_range(-.25, .25), randf_range(1.6, 3.3) * boy, randf_range(-.25, .25)), randf_range(.45, .85), 1.35 * boy, .35 * boy, Color(1, 1, 1, .9), 2, .8, .3, .5)
	for i in adet(3, dt): at("alev", p + rast(.4), Vector3(randf_range(-.8, .8), randf_range(2, 4.5), randf_range(-.8, .8)), randf_range(.8, 1.7), .07, .03, Color(1, .6, .2, 1), 3, .3, .6, 1.2, .02)
	for i in adet(1.5, dt): at("parlama", p + Vector3(0, .5, .2) * boy, Vector3.ZERO, .7, 5.0 * boy, 5.4 * boy, Color(1, .42, .1, .13), 4)
	if duman:
		for i in adet(6, dt): at("duman", p + Vector3(randf_range(-.4, .4), 1.5 * boy, 0), Vector3(randf_range(-.3, .3), randf_range(1.8, 2.8), randf_range(-.3, .3)), randf_range(2.2, 3.8), .7 * boy, randf_range(2.4, 3.7) * boy, Color(.24, .24, .27, .36), 0, .15, .25, 1.5)

## Sönen ya da ıslanan alevden çıkan beyaz buhar.
func buhar(p: Vector3, n: float, dt: float, c := Color(.92, .94, .97, .3)) -> void:
	for i in adet(n, dt): at("duman", p + rast(.3), Vector3(randf_range(-.3, .3), randf_range(1.2, 2.4), randf_range(-.3, .3)), randf_range(1.0, 2.0), .3, randf_range(1.4, 2.2), c, 0, .1, .5, 1.2)

func namlu(a: Vector3, y: Vector3) -> void:
	at("parlama", a, y * .6, .07, .8, 1.1, Color(1, .82, .4, 1), 4)
	at("parlama", a, Vector3.ZERO, .1, 4.5, 5, Color(1, .6, .25, .22), 4)
	for i in 5: at("duman", a, y * randf_range(1, 3.5) + rast(.3), randf_range(.4, .9), .12, .7, Color(.8, .8, .82, .35), 0, .2, 2.4, .7)

func mermi_izi(a: Vector3, b: Vector3, kirmizi: bool) -> void:
	var f := b - a
	var y := f.normalized()
	namlu(a + y * .75, y)
	at("alev", a + y * .8, y * 70, maxf(.03, f.length() / 70), .07, .07, Color(1, .5, .25, 1) if kirmizi else Color(1, .92, .55, 1), 3, 0, 0, 0, .035)
	for i in 4: at("alev", b, rast(2.5) - y * 2 + Vector3(0, 2, 0), randf_range(.12, .3), .05, .03, Color(1, .75, .35, 1), 3, -9, 0, 0, .03)

func toz(p: Vector3, hiz: Vector3, n: int, c := Color(.72, .68, .6, .3), boy := 1.4) -> void:
	for i in n: at("duman", p + rast(.2), hiz + rast(.5) + Vector3(0, .4, 0), randf_range(.5, 1.1), .25, boy, c, 1, 0, 1.8, .6)

## Uçan cisim: taş, sopa, molotof ya da gaz kapsülü. Efekt bitince saha "sil" çağırır.
func cisim(f: Dictionary, ne: String, p: Vector3, aci: float) -> void:
	if not f.has("dugum"):
		var b := Modeller.Kurucu.new()
		match ne:
			"tas":
				b.koni(0, 0, 0, .17, .15, Color("7b8794"), 5)
				b.koni(0, 0, 0, .17, -.12, Color("5c6875"), 5)
			"sopa": b.kutu(0, -.45, 0, .08, .9, .08, Color("8a5a35"))
			"kapsul":
				b.kutu(0, -.13, 0, .13, .26, .13, Color("aeb9c4"))
				b.kutu(0, -.02, 0, .14, .06, .14, Color("e8c02c"))
			_:
				b.kutu(0, -.15, 0, .13, .24, .13, Color("3f8a55"))
				b.kutu(0, .09, 0, .05, .14, .05, Color("e9e2c8"))
		var ad := "c_" + ne
		if not _dugum.has(ad): _dugum[ad] = b.bitir()
		var d := MeshInstance3D.new()
		d.mesh = _dugum[ad]
		d.scale = Vector3.ONE * 1.35
		add_child(d)
		f.dugum = d
	f.dugum.position = p
	f.dugum.rotation = Vector3(aci, f.get("sap", 0.0), aci * .4)

func sil(f: Dictionary) -> void:
	if f.has("dugum") and is_instance_valid(f.dugum): f.dugum.queue_free()
	f.erase("dugum")
