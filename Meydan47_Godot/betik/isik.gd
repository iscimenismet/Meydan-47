class_name Isik
## Sahnenin ışık düzeni: yönlü ortam ışığı, ton eğrisi, parlama, yakına göre keskinleşen gölge, ıslak zemin.

## Ekranda görünen gök.
const GOK := """shader_type sky;
uniform vec3 gtepe : source_color; uniform vec3 gufuk : source_color;
uniform float yildiz = 0.0;
float r3(vec3 p){ p = fract(p * .1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
void sky(){
 float y = EYEDIR.y;
 {
  COLOR = mix(gufuk, gtepe, pow(clamp(y * 1.6, 0.0, 1.0), .5));
  vec3 q = EYEDIR * 160.0, h = floor(q);
  COLOR += yildiz * step(.9975, r3(h)) * smoothstep(.45, .1, length(fract(q) - .5)) * smoothstep(.12, .45, y);
 }
}"""

## tepe: gökten gelen ışık, ufuk: yandan, yer: zeminden seken.
static func ortam(e: Environment, tepe: Color, ufuk: Color, yer: Color, guc: float, gece := false) -> void:
	var sh := Shader.new()
	sh.code = GOK
	var gk := ShaderMaterial.new()
	gk.shader = sh
	var arka := e.background_color
	for x in [["gtepe", Color("070b18") if gece else arka.lerp(tepe, .75)], ["gufuk", Color("2b2f45") if gece else arka], ["yildiz", .5 if gece else 0.0]]:
		gk.set_shader_parameter(x[0], x[1])
	e.sky = Sky.new()
	e.sky.sky_material = gk
	e.sky.radiance_size = Sky.RADIANCE_SIZE_32
	e.background_mode = Environment.BG_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	# Yapılar ve zemin yönlü ortam ışığını gölgelendiricide hesaplar (gök haritası örneklemekten ucuz); kalanlar düz ortam rengini alır.
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = tepe.lerp(ufuk, .55)
	e.ambient_light_energy = guc * 1.9
	for m in [Modeller.malzeme(0), Modeller.malzeme(1), Modeller.hava_boyasi(42), Modeller.hava_boyasi(43), Doga.zemin_mat(false), Doga.zemin_mat(true), Doga.zemin_mat(false, "k")]:
		for x in [["h_tepe", tepe], ["h_ufuk", ufuk], ["h_yer", yer]]:
			var c: Color = x[1].srgb_to_linear().lerp(x[1], .5)     # gölgede renk ve okunurluk kalsın
			m.set_shader_parameter(x[0], Vector3(c.r, c.g, c.b) * guc * 1.4)

## Ton eğrisi parlak yeri yumuşak kapatır; parlama yalnız gerçekten parlak olana (lamba, çakar, alev, cam) işler.
static func ton(e: Environment, gece: bool, kalite: int, poz := 1.0) -> void:
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = poz
	e.tonemap_white = 3.2
	e.glow_enabled = kalite > 0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.glow_intensity = 1.0 if gece else .35
	e.glow_strength = 1.0
	e.glow_bloom = .0
	e.glow_hdr_threshold = .68 if gece else .95
	e.glow_hdr_scale = 2.0

## Gölge haritası görülen alana sığdırılır: yakınlaşınca gölge keskinleşir.
static func golge(g: DirectionalLight3D, uzaklik: float) -> void:
	var m := clampf(snappedf(uzaklik * 1.75 + 8.0, 8.0), 40.0, 230.0)
	if not is_equal_approx(g.directional_shadow_max_distance, m): g.directional_shadow_max_distance = m

static func kalite(kok: Node, n: int) -> void:
	for w in kok.find_children("*", "WorldEnvironment", true, false): w.environment.glow_enabled = n > 0
