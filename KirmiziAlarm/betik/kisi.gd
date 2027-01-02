extends Node3D
## Bir personel: hedefe yürür, animasyon değiştirir, komutana selam verir.
## Yakın plan modeli olan tiplerde kameraya göre model değiştirir.

const DONGU := ["Idle", "Walk", "Run", "Sprint", "March", "Carry", "Talk"]
const YAKIN := 12.0          # bu mesafeden yakında ayrıntılı model
const UZAK := 15.0           # bu mesafeden uzakta sade model

var tur := "asker"
var rota: Array = []          # devriye noktaları (Vector3)
var sira := 0
var bekleme := "Idle"         # durunca oynayan klip
var yuru := "Walk"
var hiz := 1.4
var ictima = null             # alarmda gidilecek nokta
var selam := 0.0              # selamın kalan süresi
var selam_arasi := 0.0
var yakinda := false
var _modeller: Array = []     # [uzak] ya da [uzak, yakın]
var _oyuncular: Array = []
var _klip := ""

func kur(model: Node3D, yakin_model: Node3D = null) -> void:
	for m in [model, yakin_model]:
		if m == null:
			continue
		add_child(m)
		var o: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
		for ad in DONGU:
			o.get_animation(ad).loop_mode = Animation.LOOP_LINEAR
		m.visible = _modeller.is_empty()
		o.active = m.visible
		_modeller.append(m)
		_oyuncular.append(o)
	oyna("Idle")

func ayrinti(kamera: Vector3) -> void:
	if _modeller.size() < 2:
		return
	var d := kamera.distance_to(global_position + Vector3(0, 1, 0))
	var yeni := d < (UZAK if yakinda else YAKIN)
	if yeni == yakinda:
		return
	yakinda = yeni
	var eski: AnimationPlayer = _oyuncular[int(not yeni)]
	var o: AnimationPlayer = _oyuncular[int(yeni)]
	var an := eski.current_animation_position if eski.current_animation != "" else 0.0
	_modeller[0].visible = not yeni
	_modeller[1].visible = yeni
	o.active = true
	o.play(_klip)
	o.seek(an, true)
	eski.active = false

func oyna(ad: String) -> void:
	if ad == _klip:
		return
	_klip = ad
	var o: AnimationPlayer = _oyuncular[int(yakinda)]
	o.play(ad, 0.25)

func selam_ver() -> void:
	selam = _oyuncular[0].get_animation("Salute").length
	selam_arasi = 20.0
	_klip = ""
	oyna("Salute")

func don(yon: Vector3, dt: float) -> void:
	if yon.length_squared() > 0.0001:
		rotation.y = rotate_toward(rotation.y, atan2(yon.x, yon.z), dt * 5.0)

func adimla(dt: float) -> void:
	selam_arasi = maxf(0.0, selam_arasi - dt)
	if selam > 0.0:
		selam -= dt
		return
	var hedef = ictima
	if hedef == null and not rota.is_empty():
		hedef = rota[sira]
	if hedef == null:
		oyna(bekleme)
		return
	var fark: Vector3 = hedef - position
	if fark.length() < 0.25:
		if ictima == null:
			sira = (sira + 1) % rota.size()
		else:
			oyna("Idle")
			don(Vector3(0, 0, 1), dt)
		return
	var v := 5.0 if ictima != null else hiz
	position += fark.normalized() * minf(v * dt, fark.length())
	don(fark, dt)
	oyna("Run" if ictima != null else yuru)
