extends Node3D
## Araç: hızlanma, fren, yatma hissi, çarpışma ve güvenli inme noktası.

var ad := ""
var model: Node3D
var yari := Vector2(1.3, 2.5)    # yarım genişlik, yarım boy
var hiz := 0.0
var surucu := false
var yol: Array = []              # otomatik sürüş noktaları (Vector2)

func kur(m: Node3D, arac_adi: String, yari_olcu: Vector2) -> void:
	ad = arac_adi
	model = m
	yari = yari_olcu
	add_child(m)

func nokta() -> Vector2:
	return Vector2(position.x, position.z)

func ileri() -> Vector2:
	return Vector2(sin(rotation.y), cos(rotation.y))

func kose_noktalari(p: Vector2, yaw: float) -> Array:
	var i := Vector2(sin(yaw), cos(yaw))
	var s := Vector2(i.y, -i.x)
	var l: Array = []
	for a in [-1.0, 0.0, 1.0]:
		for b in [-1.0, 0.0, 1.0]:
			l.append(p + i * yari.y * a + s * yari.x * b)
	return l

func sur(gaz: float, direksiyon: float, fren: bool, dt: float, ag: RefCounted) -> void:
	var once := hiz
	if fren:
		hiz = move_toward(hiz, 0.0, 16.0 * dt)
	elif absf(gaz) > 0.15:
		hiz = move_toward(hiz, gaz * (13.0 if gaz > 0 else 5.0), (6.0 if signf(gaz) == signf(hiz) or hiz == 0.0 else 11.0) * dt)
	else:
		hiz = move_toward(hiz, 0.0, 3.0 * dt)
	var yaw := rotation.y - direksiyon * dt * 1.7 * clampf(hiz / 5.0, -1.0, 1.0)
	var p := nokta() + Vector2(sin(yaw), cos(yaw)) * hiz * dt
	var serbest := kose_noktalari(p, yaw).all(func(q): return ag.bos(q))
	if serbest:
		rotation.y = yaw
		position.x = p.x
		position.z = p.y
	else:
		hiz = -hiz * 0.15
	var ivme := (hiz - once) / maxf(dt, 0.001)
	model.rotation.x = lerpf(model.rotation.x, clampf(-ivme * 0.006, -0.06, 0.06), minf(1.0, dt * 6.0))
	model.rotation.z = lerpf(model.rotation.z, clampf(direksiyon * hiz * 0.006, -0.07, 0.07), minf(1.0, dt * 6.0))

func otomatik(dt: float, v: float) -> bool:
	## Yol noktalarını izler; bitince true.
	if yol.is_empty():
		return true
	var fark: Vector2 = yol[0] - nokta()
	if fark.length() < 0.5:
		yol.pop_front()
		return yol.is_empty()
	var d := fark.normalized() * minf(v * dt, fark.length())
	position.x += d.x
	position.z += d.y
	rotation.y = rotate_toward(rotation.y, atan2(fark.x, fark.y), dt * 2.5)
	return false

func inme_noktasi(ag: RefCounted) -> Vector2:
	## Önce sürücü yanı, sonra diğer yan, arka, ön. Hiçbiri boş değilse INF.
	var i := ileri()
	var s := Vector2(i.y, -i.x)
	for q in [nokta() + s * (yari.x + 1.0), nokta() - s * (yari.x + 1.0), nokta() - i * (yari.y + 1.0), nokta() + i * (yari.y + 1.0)]:
		if ag.bos(q):
			return q
	return Vector2.INF
