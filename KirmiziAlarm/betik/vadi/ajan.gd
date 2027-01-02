extends Node3D
## Bir asker (dost, komutan ya da rakip): model, animasyon, yol izleme, can.

const DONGU := ["Idle", "Look", "Walk", "Run", "Sprint", "CrouchIdle", "CrouchWalk", "Ready", "Aim", "Fire", "MG_Idle", "MG_Fire", "Seated", "RifleWalk", "RifleRun"]
const SILAHLI := ["CrouchWalk", "Ready", "Aim", "Fire", "Reload", "RifleWalk", "RifleRun"]
const HIZ := {"Walk": 1.4, "Run": 3.6, "Sprint": 5.5, "RifleWalk": 1.4, "RifleRun": 3.4, "CrouchWalk": 1.1}
const YAKIN := 14.0
const UZAK := 18.0

var id := ""
var ad := ""
var taraf := "dost"          # dost, dusman
var can := 100.0
var azami := 100.0
var dustu := false
var emir := "nobet"
var gorev := ""
var hedef := Vector2.ZERO
var kaide := -1
var yardim_id := ""
var yol := PackedVector2Array()
var yol_i := 0
var ates_bekle := 0.0
var mermi := 12
var doldur := 0.0
var sure := 0.0              # genel sayaç (kurtarma, etkileşim, yere düşme)
var durus := 0.0             # rakibin ateş için durduğu süre
var tam_zorla := false       # oyuncu ve seçili asker tam modelle çizilir
var takilma := 0.0
var _son := Vector2.ZERO
var _modeller: Array = []
var _oyuncular: Array = []
var _tufek: Array = []
var _aski: Array = []
var _tam := true
var _klip := ""
var _birik := 0.0
var _kare := 0
var isaret: Label3D
var _cubuk: Label3D

func kur(tam: Node3D, sade: Node3D, dusman := false) -> void:
	taraf = "dusman" if dusman else "dost"
	for m in [sade, tam]:
		add_child(m)
		var o: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
		o.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for a in o.get_animation_list():
			var an := o.get_animation(a)
			an.loop_mode = Animation.LOOP_LINEAR if a in DONGU else Animation.LOOP_NONE
			# silah ölçek izi ara değerlerde uzayıp kısalmasın: görünürlüğü kod yönetir
			for i in range(an.get_track_count() - 1, -1, -1):
				if an.track_get_type(i) == Animation.TYPE_SCALE_3D and str(an.track_get_path(i)).ends_with("Rifle"):
					an.remove_track(i)
		var t: Node3D = m.find_child("Rifle", true, false)
		t.scale = Vector3.ONE
		_tufek.append(t)
		var isk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		_aski.append(_sirt_silahi(isk, t))
		if dusman:
			_dusman_giydir(isk, m)
		_modeller.append(m)
		_oyuncular.append(o)
	_modeller[0].visible = false
	isaret = Label3D.new()
	isaret.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	isaret.no_depth_test = true
	isaret.fixed_size = true
	isaret.pixel_size = 0.0011
	isaret.font_size = 22
	isaret.outline_size = 8
	isaret.position.y = 2.25
	isaret.text = "▼" if dusman else "●"
	isaret.modulate = Color(1.0, 0.3, 0.2) if dusman else Color(0.4, 1.0, 0.6)
	add_child(isaret)
	_cubuk = isaret.duplicate()
	_cubuk.position.y = 2.6
	_cubuk.text = ""
	add_child(_cubuk)
	oyna("Idle")
	_oyuncular[1].seek(randf() * 2.0, true)

func _sirt_silahi(isk: Skeleton3D, tufek: Node3D) -> Node3D:
	## Telsiz ve selam sırasında silah sırtta asılı görünür.
	var bag := BoneAttachment3D.new()
	isk.add_child(bag)
	bag.bone_name = "Chest"
	var m := MeshInstance3D.new()
	m.mesh = tufek.find_children("*", "MeshInstance3D", true, false)[0].mesh if not (tufek is MeshInstance3D) else tufek.mesh
	m.position = Vector3(0.02, 0.0, -0.27)
	m.rotation_degrees = Vector3(-90, 0, 28)
	bag.add_child(m)
	return bag

func _dusman_giydir(isk: Skeleton3D, model: Node3D) -> void:
	## Rakip yalnız renkle ayrılmasın: büyük sırt çantası, kukuleta, koyu kıyafet.
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mat = mi.mesh.surface_get_material(i)
			if mat is BaseMaterial3D:
				var kopya: BaseMaterial3D = mat.duplicate()
				kopya.albedo_color = Color(0.36, 0.30, 0.34)
				mi.set_surface_override_material(i, kopya)
	var koyu := StandardMaterial3D.new()
	koyu.albedo_color = Color(0.16, 0.07, 0.07)
	for p in [["Chest", Vector3(0, 0.02, -0.26), Vector3(0.42, 0.5, 0.24), false], ["Head", Vector3(0, 0.12, -0.02), Vector3(0.36, 0.34, 0.36), true]]:
		var bag := BoneAttachment3D.new()
		isk.add_child(bag)
		bag.bone_name = p[0]
		var m := MeshInstance3D.new()
		if p[3]:
			var k := SphereMesh.new()
			k.radius = p[2].x / 2
			k.height = p[2].y
			k.radial_segments = 10
			k.rings = 5
			m.mesh = k
		else:
			var k := BoxMesh.new()
			k.size = p[2]
			m.mesh = k
		m.material_override = koyu
		m.position = p[1]
		bag.add_child(m)

func oyna(klip: String, hiz := 1.0) -> void:
	var o: AnimationPlayer = _oyuncular[int(_tam)]
	o.speed_scale = hiz
	if klip == _klip:
		return
	_klip = klip
	o.play(klip, 0.18)
	_silah_guncelle()

func klip() -> String:
	return _klip

func bastan(klip_adi: String) -> void:
	_klip = ""
	oyna(klip_adi)

func _silah_guncelle() -> void:
	var elde := _klip in SILAHLI
	for i in 2:
		_tufek[i].visible = elde
		_aski[i].visible = not elde and not _klip.begins_with("MG_") and _klip != "Seated"

func ciz(dt: float, kamera: Vector3) -> void:
	## Ayrıntı seviyesi ve animasyon güncelleme sıklığı.
	var d := kamera.distance_to(global_position)
	var tam := tam_zorla or d < (UZAK if _tam else YAKIN)
	if tam != _tam:
		var eski: AnimationPlayer = _oyuncular[int(_tam)]
		var oran := 0.0
		if eski.current_animation != "":
			oran = eski.current_animation_position / maxf(0.01, eski.current_animation_length)
		_tam = tam
		_modeller[1].visible = tam
		_modeller[0].visible = not tam
		var o: AnimationPlayer = _oyuncular[int(tam)]
		o.speed_scale = eski.speed_scale
		o.play(_klip)
		o.seek(oran * o.current_animation_length, true)
	_birik += dt
	_kare += 1
	if _kare % (1 if d < 20.0 else (2 if d < 45.0 else 4)) == 0:
		_oyuncular[int(_tam)].advance(_birik)
		_birik = 0.0

func nokta() -> Vector2:
	return Vector2(position.x, position.z)

func git(p: Vector2, ag: RefCounted) -> bool:
	yol = ag.bul(nokta(), p)
	yol_i = 0
	takilma = 0.0
	_son = nokta()
	return not yol.is_empty()

func dur() -> void:
	yol = PackedVector2Array()
	yol_i = 0

func vardi() -> bool:
	return yol_i >= yol.size()

func yurut(dt: float, hiz: float, ag: RefCounted) -> void:
	if vardi():
		return
	var h := yol[yol_i]
	var fark := h - nokta()
	var adim := hiz * dt
	if fark.length() <= adim + 0.05:
		position.x = h.x
		position.z = h.y
		yol_i += 1
	else:
		var y := fark.normalized() * adim
		position.x += y.x
		position.z += y.y
	don(fark, dt, 7.0)
	takilma += dt
	if takilma > 2.5:      # ilerleyemiyorsa yolu yeniden kur, olmazsa sonraki noktaya geç
		if _son.distance_to(nokta()) < 0.4 and not vardi():
			var son_hedef := yol[yol.size() - 1]
			if not git(son_hedef, ag) or yol.size() < 2:
				position.x = son_hedef.x
				position.z = son_hedef.y
				dur()
		_son = nokta()
		takilma = 0.0

func don(yon: Vector2, dt: float, hiz := 7.0) -> void:
	if yon.length_squared() > 0.0001:
		rotation.y = rotate_toward(rotation.y, atan2(yon.x, yon.y), dt * hiz)

func hasar(n: float) -> void:
	if dustu:
		return
	can = maxf(0.0, can - n)
	if can == 0.0:
		dusur()

func dusur() -> void:
	dustu = true
	dur()
	sure = 0.0
	bastan("CrouchDown")
	isaret.text = "✚" if taraf == "dost" else ""

func kaldir(yeni_can := 50.0) -> void:
	dustu = false
	can = yeni_can
	isaret.text = "●"
	bastan("StandUp")

func cubuk_yaz(metin: String, renk := Color.WHITE) -> void:
	_cubuk.text = metin
	_cubuk.modulate = renk
