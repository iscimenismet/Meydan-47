class_name DagSinema
extends Sinema
## Helikopterle indirme ara sahnesi (Kartalkaya): dağların arasından yaklaşma, kabin içi şakalaşma, hazırlık,
## iniş ve timin atlayışı; sonunda kamera kesmeden oyunun bakışına yükselir. Saha simülasyonu durur.
## Geçilse de bitse de bitir() timi aynı yerlere indirir (Dag.film_bitti).

const ICERI := 4.6               # kabine geçiş
const DIS := 23.4                # tekrar dışarı
const KONMA := 25.5              # tekerlekler yerde
const KAPI := 25.9               # kapı kayar
const ATLA_AN := 26.7            # ilk komando kapıda
const ARA := .52                 # iki atlayış arası
const YUKSEL := 33.4             # oyun kamerasına dönüş
const SON := 36.0
const HIZ := 3.9                 # yerdeki koşu
const EN := 1.18                 # kabin yarı genişliği
# Konuşmalar: [an, KabinSoz sırası, konuşan koltuk, dinleyen koltuk]
const AKIS := [[5.4, 0, 0, 1], [8.3, 1, 1, 0], [11.2, 2, 0, 1], [14.1, 3, 1, 0], [16.8, 4, 2, 1]]
# Koltuklar: [x, z]. 0 Efe, 1 Can, 2 tim lideri.
const KOLTUK := [[-.8, .05], [.8, .05], [.8, -1.02], [-.8, -1.02], [-.8, 1.1], [.8, 1.1]]

var bakis_al: Callable            # (timin merkezi) → [kamera yeri, baktığı yer]; ana verir
var _d                            # Dag
var _kabin: Node3D
var _ic_kapi: Node3D
var _icerde: Array = []           # kabindeki altı komando
var _inenler: Array = []          # {r, h, k, yan, son, t0, yol, ...}
var _kapilar: Array = []          # [sürgülü kapı, açıklık, yön]
var _ot: MultiMeshInstance3D
var _ot_mat: ShaderMaterial
var _soz := 0
var _soz_bit := 0.0
var _soz_bas := -9.0
var _soz_no := -1
var _konusan := -1
var _dinleyen := -1
var _yer: Array = []              # helikopterlerin iniş yerleri
var _ses_an := {}

func _planla(_kisa: bool) -> void:
	_d = s.konvoy
	planlar = [{"sn": SON}]
	for h in _d.heliler: _yer.append(h.hedef)
	_kabin_kur()
	_inenler_kur()
	_kapi_kur()
	_ot_kur()

func _basla_plan() -> void:
	t = 0.0
	for x in _kutu.get_children():
		if x != _metin: x.visible = false
	_metin.text = "Kartalkaya semaları"
	_helis_uc(0.0)

# --- Kuruluş ------------------------------------------------------------------

func _ag(parcalar: Array, ata: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = KomandoRig.birlestir(parcalar)
	ata.add_child(m)
	return m

## Kabin: taban, sıralar, pencereli yan duvarlar, tavan, kokpit ve iki pilot. Arazinin üstünde uçar.
func _kabin_kur() -> void:
	_kabin = Node3D.new()
	s.add_child(_kabin)
	var k := func(boy: Vector3, yer: Vector3, renk: Color, don := Vector3.ZERO): return KomandoRig.kutu(boy, yer, renk, don)
	var sac := Color("4a5138")
	var koyu := Color("24281d")
	var doseme := Color("3a3f2c")
	var l: Array = [k.call(Vector3(EN * 2 + .2, .08, 4.0), Vector3(0, -.04, -.2), Color("2f322a")),
		k.call(Vector3(EN * 2 + .2, .1, 3.7), Vector3(0, 1.82, .0), koyu), k.call(Vector3(EN * 2, 1.82, .1), Vector3(0, .91, 1.84), doseme)]
	for i in 9: l.append(k.call(Vector3(EN * 2, .008, .05), Vector3(0, .004, -1.7 + i * .42), Color("1b1d17")))      # kaymaz taban şeritleri
	# Sol duvarın orta bölümü sürgülü kapıdır: hazırlanırken açılır.
	_ic_kapi = Node3D.new()
	_kabin.add_child(_ic_kapi)
	_ag([k.call(Vector3(.08, .82, 1.15), Vector3(-EN - .1, .41, .02), sac), k.call(Vector3(.1, .72, .14), Vector3(-EN - .09, 1.17, -.55), sac),
		k.call(Vector3(.1, .72, .14), Vector3(-EN - .09, 1.17, .6), sac), k.call(Vector3(.08, .3, 1.15), Vector3(-EN - .1, 1.67, .02), sac)], _ic_kapi)
	for sx in [-1.0, 1.0]:
		if sx < 0:
			for z in [-1.2, 1.22]: l.append(k.call(Vector3(.08, .82, 1.26), Vector3(-EN - .04, .41, z), sac))
		else: l.append(k.call(Vector3(.08, .82, 3.7), Vector3(sx * (EN + .04), .41, 0), sac))
		l.append(k.call(Vector3(.08, .3, 3.7), Vector3(sx * (EN + .04), 1.67, 0), sac))
		for z in ([-1.8, 1.8] if sx < 0 else [-1.8, -.55, .6, 1.8]):
			l.append(k.call(Vector3(.1, .72, .14), Vector3(sx * (EN + .03), 1.17, z), sac))
		for z in ([-1.17, 1.2] if sx < 0 else [-1.17, .02, 1.2]):      # pencere fitilleri
			for y in [.83, 1.51]: l.append(k.call(Vector3(.03, .035, 1.02), Vector3(sx * (EN - .005), y, z), Color("14160f")))
			for i in 2: l.append(k.call(Vector3(.03, .68, .035), Vector3(sx * (EN - .005), 1.17, z - .5 + i), Color("14160f")))
		l.append(k.call(Vector3(.42, .07, 3.3), Vector3(sx * (EN - .24), .43, .04), Color("56492f")))      # oturma sırası
		for z in [-1.55, -.5, .55, 1.6]: l.append(k.call(Vector3(.34, .4, .05), Vector3(sx * (EN - .24), .2, z), Color("7a7d74")))
		l.append(k.call(Vector3(.06, .34, 3.3), Vector3(sx * (EN - .035), .62, .04), Color("6b5a38")))
		l.append(KomandoRig.boru(Vector3(sx * (EN - .07), 1.68, -1.7), Vector3(sx * (EN - .07), 1.68, 1.7), .022, .022, Color("9a9c92")))
		# Kayışlar ve yük fileleri.
		for i in 7: l.append(k.call(Vector3(.015, .7, .035), Vector3(sx * (EN - .03), 1.2, -1.55 + i * .52), Color("6f6440"), Vector3(sin(i * 1.7) * .08, 0, 0)))
		# Kokpit çerçevesi ve pilot koltukları.
		l.append(k.call(Vector3(.09, 1.82, .1), Vector3(sx * EN, .91, -1.86), sac))
		l.append(k.call(Vector3(.44, .95, .1), Vector3(sx * .52, .5, -2.1), koyu))
		l.append(KomandoRig.boru(Vector3(sx * .52, .85, -2.3), Vector3(sx * .52, 1.2, -2.3), .17, .2, Color("45492f")))
		l.append(KomandoRig.top(.14, Vector3(sx * .52, 1.38, -2.3), Color("6b6f58")))
		l.append(k.call(Vector3(.045, .08, .1), Vector3(sx * .66, 1.36, -2.3), Color("15160f")))
		l.append(k.call(Vector3(.05, 1.0, .06), Vector3(sx * .98, 1.34, -2.95), koyu, Vector3(.35, 0, 0)))
	l.append_array([k.call(Vector3(.07, 1.0, .06), Vector3(0, 1.34, -2.95), koyu, Vector3(.35, 0, 0)), k.call(Vector3(2.3, .42, .35), Vector3(0, .62, -2.85), Color("1b1e18")),
		k.call(Vector3(EN * 2, .08, 1.3), Vector3(0, 1.84, -2.45), koyu), k.call(Vector3(EN * 2, .08, 1.3), Vector3(0, .0, -2.5), Color("2f322a")),
		k.call(Vector3(.3, .12, .5), Vector3(0, 1.72, -1.7), Color("1b1e18"))])
	# Tavan boruları, kablo kanalları, lambalar, yangın tüpü ve ilk yardım çantası.
	for x in [-.6, -.2, .25, .7]: l.append(KomandoRig.boru(Vector3(x, 1.75, -1.75), Vector3(x, 1.75, 1.8), .018, .018, Color("3c4030")))
	for z in [-1.2, -.3, .6, 1.5]: l.append(k.call(Vector3(EN * 2, .05, .06), Vector3(0, 1.75, z), Color("1a1c14")))
	l.append_array([KomandoRig.boru(Vector3(-1.02, .1, 1.72), Vector3(-1.02, .52, 1.72), .075, .075, Color("a8322a")), k.call(Vector3(.3, .26, .08), Vector3(.8, 1.3, 1.76), Color("3f4527")),
		k.call(Vector3(.14, .04, .01), Vector3(.8, 1.3, 1.715), Color("e8e4d8")), k.call(Vector3(.04, .14, .01), Vector3(.8, 1.3, 1.715), Color("e8e4d8"))])
	_ag(l, _kabin)
	for x in [-.62, -.28, .28, .62]:      # kokpit göstergeleri
		var ek := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(.22, .12, .02)
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color("0c2a26")
		mm.emission_enabled = true
		mm.emission = Color("2fd9b0")
		mm.emission_energy_multiplier = .5
		q.material = mm
		ek.mesh = q
		ek.position = Vector3(x, .78, -2.66)
		ek.rotation.x = -.35
		_kabin.add_child(ek)
	for x in [[Vector3(0, 1.62, -.5), Color(1.0, .86, .66), 1.3, 2.8], [Vector3(0, 1.6, 1.1), Color(.82, .9, 1.0), .9, 2.4], [Vector3(-.3, 1.4, -1.9), Color(.8, .9, 1.0), .6, 2.0]]:
		var o := OmniLight3D.new()
		o.position = x[0]
		o.light_color = x[1]
		o.light_energy = x[2]
		o.omni_range = x[3]
		_kabin.add_child(o)
	for i in KOLTUK.size():
		var r := KomandoRig.new()
		_kabin.add_child(r)
		r.kur(i, false)
		r.position = Vector3(KOLTUK[i][0], 0, KOLTUK[i][1])
		r.rotation.y = PI / 2 if KOLTUK[i][0] > 0 else -PI / 2
		_icerde.append(r)
	_kabin.visible = false

## Kapının baktığı yön: iki helikopterin arasına, timin toplanacağı yere.
func _yan(sira: int) -> float: return -1.0 if sira == 1 else 1.0

## Helikopterden inecekler: her helikopterden altı kişi, oyundaki toplanma yerlerine koşar.
func _inenler_kur() -> void:
	for h in _d.heliler:
		var yan := _yan(h.sira)
		for k in 6:
			var r := KomandoRig.new()
			s.add_child(r)
			r.kur(h.sira * 6 + k)
			r.visible = false
			var g: int = h.sira * 6 + k
			var son: Vector2 = _d.toplanma(g / 4, g % 4)
			var bas: Vector2 = h.hedef
			_inenler.append({"r": r, "h": h.sira, "k": k, "yan": yan, "son": son, "t0": ATLA_AN + k * ARA + h.sira * .17,
				"ic": bas + Vector2(yan * .55, .65), "kenar": bas + Vector2(yan * 1.5, .65), "yer": bas + Vector2(yan * 2.7, .65 + (k % 3 - 1) * .45), "ses": 0})

## Modelin kapısı açılmaz: kayınca arkasında karanlık açıklık kalan bir sürgülü kapı gövdenin yanına eklenir.
func _kapi_kur() -> void:
	for h in _d.heliler:
		var yan := _yan(h.sira)
		var ac := _ag([KomandoRig.kutu(Vector3(.05, 1.5, 2.1), Vector3.ZERO, Color("07080a"))], h.a.dugum)
		ac.position = Vector3(yan * 1.33, 1.82, .67)
		ac.visible = false
		var p := _ag([KomandoRig.kutu(Vector3(.05, 1.52, 2.14), Vector3.ZERO, Color("343a26")), KomandoRig.kutu(Vector3(.056, .62, .72), Vector3(0, .34, -.5), Color("101a24")),
			KomandoRig.kutu(Vector3(.056, .62, .72), Vector3(0, .34, .5), Color("101a24")), KomandoRig.kutu(Vector3(.07, .05, .22), Vector3(0, -.2, -.85), Color("9a9c92"))], h.a.dugum)
		p.position = Vector3(yan * 1.37, 1.82, .67)
		p.visible = false
		_kapilar.append([p, ac, yan])

## İniş yerlerindeki otlar: pervane rüzgârında dışa yatıp titrer.
func _ot_kur() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var a := i * 1.3
		var x := Vector3(cos(a), 0, sin(a)) * .06
		for v in [[x + Vector3(-.018, 0, 0), 0.0], [x + Vector3(.018, 0, 0), 0.0], [x * 2.2 + Vector3(0, .28 + (i % 3) * .07, 0), 1.0]]:
			st.set_uv(Vector2(0, v[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec3 merkez[3];
uniform float guc = 0.0;
void vertex(){
 vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + INSTANCE_CUSTOM.xyz;
 vec2 it = vec2(0.0);
 for (int i = 0; i < 3; i++) {
  vec2 f = w.xz - merkez[i].xz; float d = length(f);
  it += (f / max(d, .01)) * smoothstep(15.0, 2.0, d);
 }
 float k = guc * (.65 + .35 * sin(TIME * 17.0 + w.x * 3.1 + w.z * 2.3));
 vec2 e = it * k * .3 + vec2(sin(TIME * 1.7 + w.x), 0.0) * .02;
 VERTEX.xz += e * UV.y;
 VERTEX.y *= 1.0 - min(length(e) * 2.0, .7) * UV.y;
}
void fragment(){ ALBEDO = pow(mix(vec3(.22,.26,.10), vec3(.62,.58,.28), UV.y) * COLOR.rgb, vec3(1.75)); ROUGHNESS = 1.0; SPECULAR = 0.0; }"""
	_ot_mat = ShaderMaterial.new()
	_ot_mat.shader = sh
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = st.commit()
	var rs := RandomNumberGenerator.new()
	rs.seed = 47
	var adet := 650 * _yer.size()
	mm.instance_count = adet
	for i in adet:
		var p: Vector2 = _yer[i % _yer.size()] + Vector2.from_angle(rs.randf() * TAU) * sqrt(rs.randf()) * 11.0
		var y: float = s.yer_y(p)
		var b := rs.randf_range(.6, 1.35)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(b, b, b)), Vector3(p.x, y - .02, p.y)))
		mm.set_instance_custom_data(i, Color(p.x, y, p.y, 0))
		mm.set_instance_color(i, Color(1, 1, 1).darkened(rs.randf() * .3))
	_ot = MultiMeshInstance3D.new()
	_ot.multimesh = mm
	_ot.material_override = _ot_mat
	_ot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(_ot)

# --- Helikopterler ------------------------------------------------------------

func _heli(i: int, p: Vector2, yuk: float, ha: float) -> void:
	var a: Dictionary = _d.heliler[i].a
	a.p = p
	a.hp = p
	a.onc = p
	a.yuk = yuk
	a.ha = ha

## Yaklaşma: vadiden güneye, alçalarak. İçerideyken dışarıdakiler pencereden görünür. Sonra dikine iniş.
func _helis_uc(an: float) -> void:
	for i in _d.heliler.size():
		if an < ICERI:
			var z: float = 92.0 + an * 11.0 - i * 17.0
			_heli(i, Vector2(DagHarita.orta(z) + [-4.0, 9.0, -13.0][i], z), lerpf(27.0, 20.0, an / ICERI) + i * 2.0, PI)
		elif an < DIS:
			var z: float = _kabin_z(an) + [0.0, -19.0, 17.0][i]
			_heli(i, Vector2(DagHarita.orta(z) + [0.0, 13.0, -13.0][i], z), _kabin_yuk(an) + i * 1.5, PI)
		else:
			# Konunca süspansiyon çöküp yaylanır.
			var son: float = KONMA + i * .22
			var yuk := lerpf(6.0, 0.0, 1.0 - pow(1.0 - clampf((an - DIS) / (son - DIS), 0.0, 1.0), 1.7))
			if an > son: yuk = -.14 * exp(-(an - son) * 3.2) * sin((an - son) * 10.0)
			_heli(i, _yer[i], yuk, 0.0)

func _kabin_z(an: float) -> float: return lerpf(116.0, 178.0, (an - ICERI) / (DIS - ICERI))
func _kabin_yuk(an: float) -> float: return lerpf(21.0, 12.0, smoothstep(ICERI, DIS, an))

# --- Kabin --------------------------------------------------------------------

func _konus(an: float) -> Array:
	if _soz_no < 0 or an > _soz_bit: return [0.0, 0.0]
	var x: Dictionary = KabinSoz.SOZ[_soz_no]
	var ta := an - _soz_bas
	var z: String = x.zarf
	var i := ta * 30.0
	var a := int(i)
	var v := 0.0
	if a >= 0 and a < z.length(): v = lerpf(float(z.unicode_at(a) - 48), float(z.unicode_at(mini(a + 1, z.length() - 1)) - 48), i - a) / 9.0
	var en := 0.0
	var m := .2
	for u in x.unlu:
		if absf(u[0] - ta) < m:
			m = absf(u[0] - ta)
			en = 1.0 if u[1] == "e" else -1.0 if u[1] == "o" else 0.0
	return [v, en]

func _yumusat(a: float, b: float, dt: float, hiz: float) -> float: return lerpf(a, b, 1.0 - exp(-dt * hiz))

## Rig'in kök uzayında verilen noktaya baş dönüşü: [yatay, dikey].
func _bak(r: KomandoRig, hedef: Vector3) -> Array:
	var f: Vector3 = hedef - (r.kalca + Vector3(0, .66, 0))
	return [clampf(angle_difference(r.donus, atan2(-f.x, -f.z)), -1.15, 1.15), clampf(atan2(f.y, Vector2(f.x, f.z).length()), -.6, .4)]

func _kabin_oyuncu(i: int, an: float, dt: float) -> void:
	var r: KomandoRig = _icerde[i]
	var faz := i * 1.93
	var sars := sin(an * 11.0 + faz) * .006 + sin(an * 23.0 + faz * 2.0) * .003 + maxf(0.0, sin(an * 1.3)) * sin(an * 17.0 + faz) * .006
	var sal := sin(an * 1.7 + faz) * .025 + sin(an * .9 + faz * 3.0) * .018
	var kalk := smoothstep(21.5 + i * .08, 22.6 + i * .08, an)
	var don := smoothstep(22.4, 23.3, an)
	var lider := i == 2
	var konusuyor := i == _konusan and an < _soz_bit
	# Efe'nin şakasına gülüşmeler.
	var gulme := smoothstep(11.6, 12.4, an) * (1.0 - smoothstep(16.6, 18.0, an))
	var kikirdi := maxf(0.0, sin(an * 19.0 + faz)) * (1.0 if an > 13.0 and an < 14.1 and i != 1 and i != 2 else 0.0)
	var ciddi := smoothstep(18.1, 18.9, an)
	r.kalca = Vector3(sal * (1.0 - kalk), lerpf(.56, .86, kalk) + sars + kikirdi * .012, lerpf(.04, -.06, kalk))
	r.egim = lerpf(.08 + sin(an * .7 + faz) * .03, .34, kalk) + sars * 2.0 - kikirdi * .03 + (.12 if konusuyor and i == 0 and an > 11.2 else 0.0)
	r.donus = sal * .7 * (1.0 - don)
	# Ayağa kalkınca açılan yan kapıya dönerler ve ona doğru toplanırlar.
	var otur_yon: float = PI / 2 if KOLTUK[i][0] > 0 else -PI / 2
	r.rotation.y = lerp_angle(otur_yon, PI / 2, don)
	var kapida := Vector3(KOLTUK[i][0] * (.5 if KOLTUK[i][0] > 0 else .75), 0, KOLTUK[i][1] * .8)
	r.position = Vector3(KOLTUK[i][0], 0, KOLTUK[i][1]).lerp(kapida, don)
	for a in 2:
		var sx := -1.0 if a == 0 else 1.0
		var adim := sin(don * TAU + a * PI) * .07 if don > 0 and don < 1 else 0.0
		r.ayak[a] = Vector3(sx * .15, .09 + maxf(0.0, adim), lerpf(-.46 - (.04 if a == i % 2 else 0.0), -.04 + sx * .1, kalk))
	var g := r.govde_yeri()
	var otur := Transform3D(Basis.from_euler(Vector3(-1.46, 0, sin(faz) * .06)), Vector3(.015, .8 + sars, -.3))
	var hazir: Transform3D = g * Transform3D(Basis.from_euler(Vector3(-.55, .72, 0)), Vector3(.06, .2, -.24))
	r.tufek = otur.interpolate_with(hazir, kalk)
	var sag: Vector3 = r.tufek * Vector3(.035, -.03, .05)
	var sol: Vector3 = r.tufek * Vector3(-.045, .0, -.26)
	# Ekipman kontrolü: sol el şarjör ceplerine, telsize; sağ el kask kayışına.
	var kontrol := smoothstep(20.0 + i * .06, 20.4 + i * .06, an) * (1.0 - smoothstep(21.2, 21.6, an))
	var pat := sin(an * 12.0 + faz) * .045
	sol = sol.lerp(g * Vector3(-.05 + pat, .2, -.27), kontrol)
	if i % 2: sag = sag.lerp(g * Vector3(.11, .62 + pat * .5, -.13), kontrol)
	# Tim lideri: açık avuç havaya, sonra iki kez kapıyı gösterir.
	if lider:
		var k := smoothstep(18.55, 18.95, an) * (1.0 - smoothstep(20.0, 20.4, an))
		var goster := smoothstep(19.35, 19.55, an)
		var vur := sin(clampf((an - 19.55) / .5, 0.0, 1.0) * TAU * 2.0) * .09 * goster
		var yukari: Vector3 = g * Vector3(.34, .72, -.24)
		var kapiya: Vector3 = g * Vector3(.42, .5 + vur, -.4 - vur)
		sag = sag.lerp(yukari.lerp(kapiya, goster), k)
		sol = sol.lerp(g * Vector3(-.02, .24, -.3), k)
	r.el[0] = sol
	r.el[1] = sag
	# Bakışlar.
	var hedef: Vector3 = Vector3(0, .9 + sin(an * .6 + faz) * .25, sin(an * .41 + faz * 2.0) * 1.5)
	if an < _soz_bit + .7 and _konusan >= 0:
		var kim := _dinleyen if i == _konusan else _konusan
		var o: KomandoRig = _icerde[kim]
		hedef = o.position + Vector3(0, 1.22, 0)
	if ciddi > .5 and i != 2 and an < 20.0: hedef = _icerde[2].position + Vector3(0, 1.25, 0)
	if lider and an > 18.0 and an < 20.0: hedef = Vector3(0, 1.1, .6)
	if kontrol > .3: hedef = r.position + Basis(Vector3.UP, r.rotation.y) * Vector3(0, .5, -.6)
	if don > .2: hedef = Vector3(-3.0, 1.0, .05)
	var yerel: Vector3 = r.transform.affine_inverse() * hedef
	var b := _bak(r, yerel)
	var ham := _konus(an) if konusuyor else [0.0, 0.0]
	r.bas_yaw = _yumusat(r.bas_yaw, b[0], dt, 6.0)
	r.bas_pit = _yumusat(r.bas_pit, b[1] + sars * 2.0 + (ham[0] * .06 if konusuyor else 0.0) + kikirdi * .12, dt, 8.0)
	if i == 1 and an > 14.3 and an < 15.9: r.bas_yaw += sin((an - 14.3) * 9.0) * .12      # "bir kere de duymayın": başını sallar
	r.goz_yon = Vector2(clampf((b[0] - r.bas_yaw) * 2.0, -1, 1), 0)
	r.agiz = _yumusat(r.agiz, maxf(ham[0], kikirdi * .45), dt, 28.0)
	r.agiz_en = _yumusat(r.agiz_en, ham[1], dt, 16.0)
	var gul := 0.0
	if i == 0: gul = .3 if an < 11.0 else gulme
	elif i == 1: gul = .25 if an > 8.3 and an < 11.0 else gulme * .55
	elif lider: gul = .5 * smoothstep(16.9, 17.6, an)
	else: gul = gulme * (.9 if i % 2 else .6)
	r.gulus = _yumusat(r.gulus, gul * (1.0 - ciddi), dt, 5.0)
	var kas := 0.0
	if konusuyor and i < 2: kas = .5 + sin(an * 5.0) * .5 if i == 0 else .3
	if i == 1 and an > 14.1 and an < 16.0: kas = -.5
	r.kas = _yumusat(r.kas, lerpf(kas, -1.0 if lider else -.45, ciddi), dt, 7.0)
	var kirp := fposmod(an + faz * 1.7, 2.6 + (i % 3) * .5)
	r.goz_kapak = 1.0 if kirp < .11 else (.3 * ciddi if lider else 0.0)
	r.uygula()

func _kabin_adim(an: float, dt: float) -> void:
	var z := _kabin_z(an)
	var p := Vector2(DagHarita.orta(z), z)
	_kabin.position = Vector3(p.x, s.yer_y(p) + _kabin_yuk(an), p.y)
	_kabin.rotation = Vector3(sin(an * 1.1) * .012 + sin(an * 2.9) * .004, PI + sin(an * .5) * .05, sin(an * .83) * .022)
	var ac := smoothstep(22.1, 23.0, an)
	_ic_kapi.position = Vector3(-.06 * minf(1.0, ac * 5.0), 0, ac * 1.2)
	for i in _icerde.size(): _kabin_oyuncu(i, an, dt)

# --- İnenler ------------------------------------------------------------------

func _yer3(p: Vector2, y := 0.0) -> Vector3: return Vector3(p.x, s.yer_y(p) + y, p.y)

## Koşan ya da duran komandonun duruşu. yol: gidilen mesafe (adımın fazı).
func _durus(r: KomandoRig, yol: float, kosu: float, coku: float) -> void:
	const ADIM := .8
	var faz := yol / ADIM * .5
	for a in 2:
		var sx := -1.0 if a == 0 else 1.0
		var u := fposmod(faz + a * .5, 1.0)
		var z := lerpf(-ADIM * .5, ADIM * .5, u * 2.0) if u < .5 else lerpf(ADIM * .5, -ADIM * .5, (u - .5) * 2.0)
		var y := .09 + (sin((u - .5) * TAU) * .2 if u >= .5 else 0.0)
		r.ayak[a] = Vector3(sx * .13, .09, sx * .06).lerp(Vector3(sx * .11, y, z), kosu)
		r.ayak_pit[a] = -.5 * sin((u - .5) * TAU) * kosu if u >= .5 else 0.0
	r.kalca = Vector3(0, .9 - .05 * kosu + absf(sin(faz * TAU)) * .045 * kosu, .02)
	r.egim = .06 + .26 * kosu
	r.donus = sin(faz * TAU) * .09 * kosu
	# Varınca tek dizinin üstüne çöker.
	if coku > 0:
		r.ayak[0] = r.ayak[0].lerp(Vector3(-.15, .09, -.3), coku)
		r.ayak[1] = r.ayak[1].lerp(Vector3(.17, .08, .42), coku)
		r.ayak_pit[1] = -1.2 * coku
		r.kalca = r.kalca.lerp(Vector3(0, .52, .06), coku)
		r.egim = lerpf(r.egim, .14, coku)
	var g := r.govde_yeri()
	r.tufek = g * Transform3D(Basis.from_euler(Vector3(-.5 + .35 * coku, .7 - .55 * coku, 0)), Vector3(.07, .2 + .06 * coku, -.25 - .03 * coku))
	r.el[1] = r.tufek * Vector3(.035, -.03, .05)
	r.el[0] = r.tufek * Vector3(-.045, .0, -.27)

func _inen(x: Dictionary, an: float) -> void:
	var r: KomandoRig = x.r
	var t0: float = x.t0
	r.visible = an > maxf(KAPI + .35, t0 - .45)
	if not r.visible: return
	var zemin: float = s.yer_y(x.kenar)
	var ic := Vector3(x.ic.x, zemin + 1.05, x.ic.y)
	var kenar := Vector3(x.kenar.x, zemin + 1.05, x.kenar.y)
	var konma := _yer3(x.yer)
	var yana: float = atan2(-x.yan, 0.0)
	var an0 := t0 + .45      # kapının ağzından atlayış
	var an1 := an0 + .46     # yere temas
	var an2 := an1 + .32     # toparlanıp koşuya geçer
	if an < an0:
		var k := clampf((an - t0 + .45) / .9, 0.0, 1.0)
		r.position = ic.lerp(kenar, smoothstep(0.0, 1.0, k))
		r.rotation.y = yana
		_durus(r, k * 1.0, .5 * sin(k * PI), 0.0)
		r.kalca.y = .66
		r.egim = .5
	elif an < an1:
		var k := (an - an0) / (an1 - an0)
		r.position = kenar.lerp(konma, k) + Vector3(0, sin(k * PI) * .25, 0)
		r.rotation.y = yana
		_durus(r, .4, 0.0, 0.0)
		r.kalca.y = lerpf(.66, .86, k)
		r.egim = lerpf(.5, .2, k)
		for a in 2: r.ayak[a].y = .09 + sin(k * PI) * .3
	else:
		var yol: Vector2 = x.son - x.yer
		var boy := yol.length()
		var ta := maxf(0.0, an - an2)
		# Yumuşak kalkış ve duruş.
		var git := minf(boy, HIZ * (ta - .25 * (1.0 - exp(-ta / .25))))
		var p: Vector2 = x.yer + yol * (git / maxf(.01, boy))
		r.position = _yer3(p)
		var ileri := atan2(-yol.x, -yol.y)
		var vardi := smoothstep(boy - .9, boy - .05, git)
		var son_yon := 0.0 + sin(x.k * 2.3) * .35      # kuzeye, kamp yönüne
		r.rotation.y = lerp_angle(lerp_angle(yana, ileri, smoothstep(0.0, .35, ta)), son_yon, vardi)
		var kosu := smoothstep(0.0, .3, ta) * (1.0 - vardi)
		_durus(r, git, kosu, vardi)
		var ez := 1.0 - clampf((an - an1) / .34, 0.0, 1.0)      # yere basınca dizler yaylanır
		r.kalca.y -= sin(ez * PI) * .24
		r.egim += sin(ez * PI) * .28
		if kosu > .5:
			var adim := int(git / .8)
			if adim != x.ses:
				x.ses = adim
				if x.k == 5 and x.h == 0: Ses.efekt("bot%d" % (1 + adim % 6), .35)
	if an >= an1 and an - an1 < .2 and not x.has("kondu"):
		x.kondu = true
		Ses.efekt("inis", .5)
		s.efekt.toz(konma + Vector3(0, .1, 0), Vector3(0, .5, 0), 8, Color(.76, .65, .48, .45), 1.1)
	r.bas_yaw = sin(an * 1.9 + x.k * 2.1) * .35
	r.bas_pit = -.05
	r.uygula()

# --- Oynatma ------------------------------------------------------------------

func _ses(ad: String, an: float, hedef: float, ses := .8) -> void:
	if an >= hedef and not _ses_an.has(ad + str(hedef)):
		_ses_an[ad + str(hedef)] = true
		Ses.efekt(ad, ses)

func ilerle(dt: float) -> void:
	if _bitti: return
	t += dt
	toplam += dt
	if t >= SON: return bitir()
	_helis_uc(t)
	var icerde := t >= ICERI and t < DIS
	_kabin.visible = icerde
	_d.heliler[0].a.dugum.visible = not icerde
	Ses.motor("heli", .24 if icerde else .6 if t < YUKSEL else .35)
	if not icerde: Ses.motor("k:dag", .22)
	_ses("mentese", t, KAPI, .8)
	_ses("kilit", t, KAPI + .55, .7)
	_ses("inis", t, KONMA, .9)
	_ses("ekipman", t, 20.1, .6)
	_ses("kapanis", t, 20.7, .4)
	_ses("ekipman", t, 21.6, .7)
	_ses("basamak", t, 22.3, .6)
	_ses("mentese", t, 22.1, .7)
	if t >= 18.1 and t - dt < 18.1: Ses.ton(72, 96, 4.0, .22)      # gerilim
	if _soz < AKIS.size() and t >= AKIS[_soz][0]:
		var a: Array = AKIS[_soz]
		var x: Dictionary = KabinSoz.SOZ[a[1]]
		_soz_no = a[1]
		_konusan = a[2]
		_dinleyen = a[3]
		_soz_bas = t
		_soz_bit = t + x.sn
		_metin.text = "%s: %s" % [x.kim, x.soz]
		_harf = 0.0
		Ses.kabin(x.ad)
		_soz += 1
	if icerde: _kabin_adim(t, dt)
	if t >= DIS - .2:
		for i in _kapilar.size():
			var k: Array = _kapilar[i]
			var ac := smoothstep(KAPI + i * .1, KAPI + .7 + i * .1, t)
			k[0].visible = true
			k[1].visible = ac > .02
			k[0].position.z = .67 + ac * 2.1
			# Gövde uçuş yönüne döner: kapının yerel yanı dünya yönünden hesaplanır.
			var yx: float = k[2] * signf(k[0].get_parent().global_transform.basis.x.x)
			k[0].position.x = yx * (1.37 + .09 * minf(1.0, ac * 5.0))
			k[1].position.x = yx * 1.33
		for x in _inenler: _inen(x, t)
		if t > KAPI - 2.0:
			for h in _d.heliler:
				if s.efekt.adet(3, dt) > 0: _d._pervane_tozu(h.a, dt * clampf((t - DIS) / 2.0, .3, 1.0))
	_ot_mat.set_shader_parameter("merkez", PackedVector3Array(range(3).map(func(i): return _yer3(_d.heliler[i].a.p) if i < _d.heliler.size() else Vector3(9999, 0, 9999))))
	_ot_mat.set_shader_parameter("guc", smoothstep(DIS - 1.0, KONMA, t) * (1.0 - .35 * smoothstep(KONMA, KONMA + 3.0, t)))
	_kamera(dt)
	# Kesmelerde kısa kararma.
	var kara := 0.0
	for an in [ICERI, DIS]: kara = maxf(kara, 1.0 - absf(t - an) / .28)
	_kara.color.a = maxf(clampf(1.0 - t / .6, 0.0, 1.0), clampf(kara, 0.0, 1.0))
	_harf += dt * 52
	_metin.visible_characters = int(_harf)
	_kutu.modulate.a = 1.0 if t < 3.5 or (icerde and t < _soz_bit + .5) else 0.0
	var bant := 1.0 - smoothstep(YUKSEL + 1.2, SON - .2, t)      # sinema kuşakları çekilir
	_ust.modulate.a = bant
	_alt.modulate.a = bant

func _bak_(goz: Vector3, hedef: Vector3, fov: float) -> void:
	kam.fov = fov
	kam.look_at_from_position(goz, hedef)

## Kabin içi plan: kabin uzayında göz ve bakış noktası.
func _ic_plan(goz: Vector3, hedef: Vector3, fov: float, titre := 1.0) -> void:
	var tit := Vector3(sin(t * 13.0) * .004 + sin(t * 31.0) * .002, sin(t * 17.0) * .005 + sin(t * 41.0) * .002, 0) * titre
	_bak_(_kabin.transform * (goz + tit), _kabin.transform * (hedef + tit * .6), fov)

func _bas(i: int) -> Vector3:
	var r: KomandoRig = _icerde[i]
	return r.transform * (r.govde_yeri() * Vector3(0, .63, -.02))

## Yakın plan: konuşanın yüzüne, karşı sıradan.
func _yakin(i: int, ta: float, sure: float, dikey_: bool) -> void:
	var y := _bas(i)
	var x: float = KOLTUK[i][0]
	var z := .5 if i != 2 else .72
	var goz := Vector3(-signf(x) * .2, y.y + .06, y.z + z)
	var k := clampf(ta / sure, 0.0, 1.0)
	_ic_plan(goz.lerp(y, .1 * k), y + Vector3(0, -.055, 0), 40.0 if dikey_ else 30.0, .6)

func _kamera(dt: float) -> void:
	var boy := get_viewport_rect().size
	var dik := boy.y > boy.x
	var h0: Dictionary = _d.heliler[0].a
	var a := _yer3(h0.p, h0.yuk + 2.0)
	var y0: Vector2 = _yer[0]
	var u := 1.28 if dik else 1.0
	kam.near = .3
	kam.h_offset = 0
	kam.v_offset = 0
	var tit := Vector3(sin(t * 19.0), sin(t * 23.0), 0) * .03
	if t < 2.5:
		# Vadinin ağzından: iki yanda dağlar, helikopterler üstümüze alçalır.
		var p := Vector2(DagHarita.orta(160.0) + 7.0, 160.0)
		_bak_(_yer3(p, 13.0 - t) + tit, a + Vector3(2, -1.0, 0), (38.0 if dik else 30.0) - t * 2.0)
	elif t < ICERI:
		var k := smoothstep(2.5, ICERI, t)
		_bak_(a + Vector3(17, 3.0, 13).lerp(Vector3(7.5, .2, 3.0), k) * u + tit, a + Vector3(0, -.2, 0), 46.0)
	elif t < DIS:
		kam.near = .05
		var genis := 82.0 if dik else 58.0
		if t < 6.1: _ic_plan(Vector3(0, 1.45, 1.72).lerp(Vector3(0, 1.38, 1.5), (t - ICERI) / 1.5), Vector3(0, .85, -.7), genis)
		elif t < 8.2: _yakin(0, t - 6.1, 2.1, dik)
		elif t < 11.1: _yakin(1, t - 8.2, 2.9, dik)
		elif t < 12.7: _yakin(0, t - 11.1, 1.6, dik)
		elif t < 14.0: _ic_plan(Vector3(.1, 1.42, 1.55), Vector3(-.15, .95, -.35), genis - 6.0)
		elif t < 16.6: _yakin(1, t - 14.0, 2.6, dik)
		elif t < 18.5: _yakin(2, t - 16.6, 1.9, dik)
		elif t < 21.6: _ic_plan(Vector3(-.28, 1.44, 1.5).lerp(Vector3(-.2, 1.36, 1.15), smoothstep(18.5, 21.6, t)), Vector3(.3, .9, -.75), genis - 6.0)
		else: _ic_plan(Vector3(.15, 1.5, 1.74), Vector3(0, .95, -.8), genis, 1.6)
	elif t < 26.3:
		# Alçaktan: toz bulutu içinde konan helikopter.
		var k := (t - DIS) / 2.9
		var p := y0 + Vector2(_yan(0) * 14.0, 8.5 - k * 2.0) * u
		_bak_(_yer3(p, 1.1) + tit * (1.0 + 2.0 * maxf(0.0, 1.0 - absf(t - KONMA) * 3.0)), _yer3(y0 + Vector2(0, -.5), 2.0 + maxf(0.0, h0.yuk) * .7), 46.0)
	elif t < 28.6:
		var k := smoothstep(26.3, 28.6, t)
		_bak_(_yer3(y0 + Vector2(_yan(0) * (10.0 - k * 1.4), 4.6), 1.7) + tit * .5, _yer3(y0 + Vector2(_yan(0) * 2.1, .65), 1.15), 50.0 if dik else 40.0)
	elif t < 29.9:
		# Botların yere teması.
		var x: Dictionary = _inenler[3]
		var p := _yer3(x.yer)
		_bak_(_yer3(x.yer + Vector2(_yan(0) * 2.3, 1.7), .34), p + Vector3(0, .34, 0), 44.0 if dik else 34.0)
	elif t < 31.3:
		_bak_(_yer3(y0 + Vector2(_yan(0) * 9.5, -9.0), 1.9) + tit * .5, _yer3(y0 + Vector2(_yan(0) * 3.6, -.8), 1.0), 50.0 if dik else 40.0)
	else:
		# Son inenin ardından, sonra kesmeden oyun kamerasına.
		var x: Dictionary = _inenler[5]
		var r: KomandoRig = x.r
		var yol: Vector2 = (x.son - x.yer).normalized()
		var ileri := Vector3(yol.x, 0, yol.y)
		var goz := r.position - ileri * 3.1 + Vector3(0, 2.0, 0) + ileri.cross(Vector3.UP) * .7
		var hedef := r.position + ileri * 4.0 + Vector3(0, .8, 0)
		if t - dt < 31.3 or not x.has("goz"):
			x.goz = goz
			x.hedef = hedef
		x.goz = x.goz.lerp(goz, minf(1.0, dt * 4.0))
		x.hedef = x.hedef.lerp(hedef, minf(1.0, dt * 4.0))
		var son := _oyun_bakisi()
		var k := smoothstep(YUKSEL, SON - .15, t)
		goz = x.goz.lerp(son[0], k) + Vector3(0, sin(k * PI) * 4.0, 0)
		_bak_(goz, x.hedef.lerp(son[1], smoothstep(0.0, .85, k)), lerpf(52.0 if dik else 46.0, 38.0, k))

## Timin indiği yerde oyunun bakacağı yer.
func _oyun_bakisi() -> Array:
	var c := Vector2.ZERO
	for x in _inenler: c += x.son / _inenler.size()
	return bakis_al.call(c + Vector2(0, -3))

func bitir() -> void:
	if _bitti: return
	_bitti = true
	Ses.sus()
	for x in _inenler: x.r.queue_free()
	_kabin.queue_free()
	_ot.queue_free()
	for k in _kapilar:
		k[0].queue_free()
		k[1].queue_free()
	_d.heliler[0].a.dugum.visible = true
	_d.film_bitti()
	s.konvoy_tasi()
	bitti.emit()
