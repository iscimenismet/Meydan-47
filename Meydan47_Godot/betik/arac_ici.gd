class_name AracIci
## Zırhlının arka kapısı ve askeri helikopterin sürgülü kapısı açılınca görünen iç mekân.
## Hazır modeller kapalı birer kabuktur: kapı yeri gövdeden kesilir, kesilen dış sac kapının kendisi olur
## (kapalıyken araç eskisiyle aynı görünür), arkasına döşeme, sıralar, lambalar ve oturan komandolar kurulur.

const IC_RENK := Color("5b6048")
const DOSEME := Color("2f332c")
const METAL := Color("1d201b")
const BEZ := Color("6d6446")

static var _kesik: Dictionary = {}       # anahtar -> [kalan ağ, kesilen ağ]

## Ağı kutuyla ikiye ayırır: [kutunun dışı, kutunun içi]. Üçgenler kutu yüzlerinde kırpılır.
static func kes(ag: Mesh, kutu: AABB, anahtar: String) -> Array:
	if _kesik.has(anahtar): return _kesik[anahtar]
	var duzlem := []      # [eksen, sınır, yön]: (p[eksen] - sınır) * yön > 0 ise kutunun dışı
	for e in 3:
		duzlem.append([e, kutu.position[e], -1.0])
		duzlem.append([e, kutu.end[e], 1.0])
	var dis := ArrayMesh.new()
	var ic := ArrayMesh.new()
	for y in ag.get_surface_count():
		var d := ag.surface_get_arrays(y)
		var kose: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var sira: PackedInt32Array = d[Mesh.ARRAY_INDEX] if d[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if sira.is_empty(): sira = PackedInt32Array(range(kose.size()))
		var alan := [_bos(), _bos()]
		for i in range(0, sira.size(), 3):
			var uc := [_al(d, sira[i]), _al(d, sira[i + 1]), _al(d, sira[i + 2])]
			var tk := AABB(uc[0][0], Vector3.ZERO).expand(uc[1][0]).expand(uc[2][0])
			if not tk.intersects(kutu):
				_ekle(alan[0], uc)
				continue
			var cok: Array = uc
			for q in duzlem:
				var on := []
				var arka := []
				for j in cok.size():
					var a: Array = cok[j]
					var b: Array = cok[(j + 1) % cok.size()]
					var fa: float = (a[0][q[0]] - q[1]) * q[2]
					var fb: float = (b[0][q[0]] - q[1]) * q[2]
					if fa > 0: on.append(a)
					else: arka.append(a)
					if (fa > 0) != (fb > 0):
						var k := _ara(a, b, fa / (fa - fb))
						on.append(k)
						arka.append(k)
				if on.size() >= 3: _ekle(alan[0], on)
				cok = arka
				if cok.size() < 3: break
			if cok.size() >= 3: _ekle(alan[1], cok)
		for n in 2:
			var hedef: ArrayMesh = [dis, ic][n]
			var v: Array = alan[n]
			if v[0].is_empty():      # yüzey sırası bozulmasın
				for i in 3: _nokta(v, [Vector3.ZERO, Vector3.UP, Color.BLACK, Vector2.ZERO, Vector2.ZERO])
			var c := []
			c.resize(Mesh.ARRAY_MAX)
			c[Mesh.ARRAY_VERTEX] = v[0]
			c[Mesh.ARRAY_NORMAL] = v[1]
			if d[Mesh.ARRAY_COLOR] != null: c[Mesh.ARRAY_COLOR] = v[2]
			if d[Mesh.ARRAY_TEX_UV] != null: c[Mesh.ARRAY_TEX_UV] = v[3]
			if d[Mesh.ARRAY_TEX_UV2] != null: c[Mesh.ARRAY_TEX_UV2] = v[4]
			hedef.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, c)
			hedef.surface_set_material(y, ag.surface_get_material(y))
	_kesik[anahtar] = [dis, ic]
	return _kesik[anahtar]

static func _bos() -> Array: return [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array()]

static func _al(d: Array, i: int) -> Array:
	return [d[Mesh.ARRAY_VERTEX][i], d[Mesh.ARRAY_NORMAL][i], d[Mesh.ARRAY_COLOR][i] if d[Mesh.ARRAY_COLOR] != null else Color.WHITE,
		d[Mesh.ARRAY_TEX_UV][i] if d[Mesh.ARRAY_TEX_UV] != null else Vector2.ZERO, d[Mesh.ARRAY_TEX_UV2][i] if d[Mesh.ARRAY_TEX_UV2] != null else Vector2.ZERO]

static func _ara(a: Array, b: Array, t: float) -> Array:
	return [a[0].lerp(b[0], t), a[1].lerp(b[1], t).normalized(), a[2].lerp(b[2], t), a[3].lerp(b[3], t), a[4].lerp(b[4], t)]

static func _nokta(v: Array, p: Array) -> void:
	for k in 5: v[k].append(p[k])

## Dışbükey çokgeni yelpaze olarak ekler; köşe sırası (ön yüz) korunur.
static func _ekle(v: Array, cok: Array) -> void:
	for i in range(1, cok.size() - 1):
		_nokta(v, cok[0])
		_nokta(v, cok[i])
		_nokta(v, cok[i + 1])

static func _dugum(ag: Mesh, ata: Node3D, malzeme: Material = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ag
	if malzeme != null: m.material_override = malzeme
	ata.add_child(m)
	return m

static func _isik(ata: Node3D, yer: Vector3, renk: Color, guc: float, menzil: float) -> void:
	var l := OmniLight3D.new()
	l.position = yer
	l.light_color = renk
	l.light_energy = guc
	l.omni_range = menzil
	l.omni_attenuation = 1.4
	l.light_specular = .2
	ata.add_child(l)

static func _lamba(ata: Node3D, boy: Vector3, yer: Vector3, renk: Color) -> void:
	var k := BoxMesh.new()
	k.size = boy
	var mat := StandardMaterial3D.new()
	mat.albedo_color = renk
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	k.material = mat
	_dugum(k, ata).position = yer

## Oturan komando. yon: baktığı yön (dönüş açısı).
static func _otur(ata: Node3D, no: int, yer: Vector3, yon: float) -> KomandoRig:
	var r := KomandoRig.new()
	ata.add_child(r)
	r.kur(no)
	r.position = yer
	r.rotation.y = yon
	r.scale = Vector3.ONE * .9
	r.otur(0.0, 0.0, 0.0, no * 1.7)
	r.bas_yaw = sin(no * 2.3) * .4
	r.uygula()
	return r

# --- Zırhlı -------------------------------------------------------------------

const YUZ := 3.2                 # arka sacın z'si
const ESIK := 1.02               # kapı eşiği

## Zırhlının arkasını keser. Döner: {"kapi": menteşe, "ic": iç mekân, "tim": oturanlar}
static func zirhli(d: MeshInstance3D, koltuk := 4) -> Dictionary:
	var k := kes(d.mesh, AABB(Vector3(-.66, ESIK, 2.55), Vector3(1.32, 1.32, 1.2)), "zirhli")
	d.mesh = k[0]
	var mentese := Node3D.new()
	mentese.position = Vector3(0, ESIK, YUZ)
	d.add_child(mentese)
	_dugum(k[1], mentese).position = -mentese.position
	var b := Modeller.Kurucu.new()      # kapının iç yüzü: kaymaz çıtalı rampa
	b.kutu(0, .02, -.05, 1.3, 1.28, .05, Color("484d38"))
	for i in 5: b.kutu(0, .16 + i * .24, -.09, 1.1, .045, .03, METAL)
	for x in [-.6, .6]: b.kutu(x, .04, -.09, .07, 1.22, .03, METAL)
	_dugum(b.bitir(), mentese)

	var ic := Node3D.new()
	d.add_child(ic)
	b = Modeller.Kurucu.new()
	var z0 := .35
	var z1 := YUZ - .12
	var orta := (z0 + z1) * .5
	var boy := z1 - z0
	b.kutu(0, ESIK - .07, orta, 1.74, .07, boy, DOSEME)
	for i in 6: b.kutu(0, ESIK, z0 + .2 + i * .44, 1.0, .012, .06, METAL)
	b.kutu(0, 2.44, orta, 1.74, .05, boy, IC_RENK.darkened(.25))
	for s in [-1.0, 1.0]:
		b.kutu(s * .89, ESIK, orta, .05, 1.42, boy, IC_RENK)
		b.kutu(s * .68, ESIK + .32, orta, .36, .09, boy - .2, BEZ)              # sıra
		b.kutu(s * .84, ESIK + .46, orta, .07, .5, boy - .2, BEZ.darkened(.15))  # sırtlık
		for i in 4: b.kutu(s * .7, ESIK, z0 + .3 + i * .68, .05, .32, .05, METAL)
		for i in 3: b.kutu(s * .855, ESIK + 1.04, z0 + .5 + i * .8, .02, .16, .34, Color("0d1a22"))      # mazgal camı
		b.kutu(s * .8, 2.34, orta, .05, .05, boy - .2, METAL)                    # tutamak borusu
		b.kutu(s * .77, ESIK, z1 + .02, .22, 1.42, .2, IC_RENK.darkened(.35))     # kapı kasası
	b.kutu(0, ESIK + 1.32, z1 + .02, 1.76, .12, .2, IC_RENK.darkened(.35))
	b.kutu(0, ESIK, z0, 1.74, 1.42, .06, IC_RENK.darkened(.1))                    # ön bölme
	b.kutu(0, ESIK + .05, z0 + .05, .56, 1.1, .03, METAL)                          # sürücü geçişi
	for i in 3: b.kutu(-.62 + i * .1, ESIK + .2, z0 + .1, .05, .8, .06, METAL)     # silahlık
	b.kutu(.6, ESIK + .7, z0 + .08, .32, .3, .1, Color("7a2d22"))                  # ilk yardım
	b.kutu(.6, ESIK + .82, z0 + .14, .2, .06, .02, Color("d8d8d0"))
	_dugum(b.bitir(), ic)
	_lamba(ic, Vector3(.5, .03, .14), Vector3(0, 2.41, orta - .5), Color("fff1c8"))
	_lamba(ic, Vector3(.5, .03, .14), Vector3(0, 2.41, orta + .7), Color("fff1c8"))
	_lamba(ic, Vector3(.09, .09, .04), Vector3(.42, 2.22, z0 + .07), Color("ff3b2a"))
	_isik(ic, Vector3(0, 2.2, orta + .5), Color("ffe6b8"), 1.6, 2.6)
	var tim := []
	for i in koltuk:
		var s := -1.0 if i % 2 == 0 else 1.0
		tim.append(_otur(ic, i, Vector3(s * .5, ESIK - .06, 1.25 + (i / 2) * .82), s * PI / 2))
	ic.visible = false
	return {"kapi": mentese, "ic": ic, "tim": tim}

# --- Askeri helikopter --------------------------------------------------------

const KAPI_Z := Vector2(-.36, 1.7)       # kapının ön ve arka kenarı
const KAPI_Y := Vector2(1.08, 2.56)

## Helikopterin bir yanını keser. yan: kapının bulunduğu yerel x yönü.
## Döner: {"kapi": sürgülü kapı (kapalıyken x = 0, z = 0), "ic": iç mekân}
static func helikopter(d: Node3D, yan: float) -> Dictionary:
	var govde: MeshInstance3D = d.get_node("Govde/Ic/Govde14")
	var tam := govde.mesh
	var x0 := .7 if yan > 0 else -2.0
	var k := kes(tam, AABB(Vector3(x0, KAPI_Y.x, KAPI_Z.x), Vector3(1.3, KAPI_Y.y - KAPI_Y.x, KAPI_Z.y - KAPI_Z.x)), "heli%d" % int(yan))
	govde.mesh = k[0]
	var kapi := Node3D.new()
	govde.add_child(kapi)
	_dugum(k[1], kapi)

	var ic := Node3D.new()
	govde.add_child(ic)
	var b := Modeller.Kurucu.new()
	var z0 := KAPI_Z.x - .16
	var z1 := KAPI_Z.y + .16
	var orta := (z0 + z1) * .5
	var boy := z1 - z0
	var taban := KAPI_Y.x - .02
	b.kutu(0, taban - .08, orta, 2.28, .08, boy, DOSEME)
	for i in 6: b.kutu(0, taban, z0 + .2 + i * .36, 2.0, .012, .05, METAL)
	b.kutu(0, KAPI_Y.y + .02, orta, 2.2, .05, boy, Color("7b8068"))             # tavan yalıtımı
	for i in 4: b.kutu(0, KAPI_Y.y - .03, z0 + .3 + i * .55, 2.1, .05, .06, METAL)
	b.kutu(-yan * 1.14, taban, orta, .05, 1.5, boy, IC_RENK)                     # karşı duvar
	for i in 2: b.kutu(-yan * 1.108, taban + .82, orta - .5 + i, .02, .46, .62, Color("8fb4c8"))      # karşı camlar
	b.kutu(0, taban, z0, 2.28, 1.5, .06, IC_RENK.darkened(.15))                  # kokpit bölmesi
	b.kutu(0, taban + .1, z0 + .05, .62, 1.3, .03, METAL)
	b.kutu(0, taban, z1, 2.28, 1.5, .06, IC_RENK.darkened(.1))
	for i in 3: b.kutu(-.5 + i * .5, taban + .5, z1 - .06, .36, .5, .06, BEZ.darkened(.2))     # arka koltuk sırtları
	b.kutu(0, taban + .34, z1 - .2, 1.7, .08, .34, BEZ)
	b.kutu(-yan * .88, taban + .34, orta, .36, .08, boy - .3, BEZ)               # karşı sıra
	b.kutu(-yan * 1.07, taban + .48, orta, .06, .52, boy - .3, BEZ.darkened(.15))
	for i in 5: b.kutu(-yan * .9, taban + .9, z0 + .25 + i * .42, .03, .5, .05, Color("a8472f"))    # koşum kayışları
	_dugum(b.bitir(), ic)
	_lamba(ic, Vector3(.3, .03, .12), Vector3(-yan * .3, KAPI_Y.y - .06, orta), Color("fff1c8"))
	_lamba(ic, Vector3(.08, .08, .04), Vector3(-yan * .5, KAPI_Y.y - .14, z0 + .06), Color("52ff7a"))
	_isik(ic, Vector3(yan * .25, KAPI_Y.y - .25, orta), Color("ffe6b8"), 1.8, 2.8)
	ic.visible = false
	return {"kapi": kapi, "ic": ic, "yan": yan}

## Sürgülü kapının açıklığı (0 kapalı, 1 açık): önce dışarı çıkar, sonra geriye kayar.
static func surgu(q: Dictionary, ac: float) -> void:
	q.kapi.position = Vector3(q.yan * .1 * minf(1.0, ac * 5.0), 0, ac * (KAPI_Z.y - KAPI_Z.x))
	q.ic.visible = ac > .02
