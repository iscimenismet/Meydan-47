extends Node3D
## Bir personel: hedefe yürür, animasyon değiştirir, komutana selam verir.

const DONGU := ["Idle", "Walk", "Run", "Sprint", "March", "Carry", "Talk"]

var rota: Array = []          # devriye noktaları (Vector3)
var sira := 0
var bekleme := "Idle"         # durunca oynayan klip
var yuru := "Walk"
var hiz := 1.4
var ictima = null             # alarmda gidilecek nokta
var selam := 0.0              # selamın kalan süresi
var selam_arasi := 0.0
var _oyuncu: AnimationPlayer
var _klip := ""

func kur(model: Node3D) -> void:
	add_child(model)
	_oyuncu = model.find_children("*", "AnimationPlayer", true, false)[0]
	for ad in DONGU:
		_oyuncu.get_animation(ad).loop_mode = Animation.LOOP_LINEAR
	oyna("Idle")

func oyna(ad: String) -> void:
	if ad == _klip:
		return
	_klip = ad
	_oyuncu.play(ad, 0.25)

func selam_ver() -> void:
	selam = _oyuncu.get_animation("Salute").length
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
	var v := 3.6 if ictima != null else hiz
	position += fark.normalized() * minf(v * dt, fark.length())
	don(fark, dt)
	oyna("Run" if ictima != null else yuru)
