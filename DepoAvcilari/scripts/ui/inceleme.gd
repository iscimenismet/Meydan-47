class_name Inceleme
extends SubViewportContainer
## Tek bir modeli kendi dünyasında gösterir: parmakla döndür, iki parmak / tekerlekle yakınlaştır.

var model: Node3D
var pivot := Node3D.new()
var kamera := Camera3D.new()
var vp := SubViewport.new()
var surukleme: Callable  # boş değilse döndürmek yerine bu çağrılır (temizlik, bant kesme)
var _uzak := 2.2
var _parmak: Dictionary = {}

func _init(yuk: int = 760) -> void:
	custom_minimum_size = Vector2(0, yuk)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#1b222b")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#dfe8f5")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	vp.add_child(we)
	for a in [[Vector3(-42, -30, 0), 1.2], [Vector3(-15, 140, 0), 0.6]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = a[0]
		l.light_energy = a[1]
		vp.add_child(l)
	kamera.fov = 38.0
	kamera.keep_aspect = Camera3D.KEEP_WIDTH
	vp.add_child(kamera)
	vp.add_child(pivot)

## Modeli ortalayıp çerçeveye sığdırır.
func goster(n: Node3D, pay: float = 1.0) -> void:
	for c in pivot.get_children():
		c.queue_free()
	model = n
	pivot.add_child(n)
	var a := Modeller.sinir(n)
	var k: float = 1.0 / maxf(0.01, maxf(a.size.x, maxf(a.size.y, a.size.z)))
	n.scale = n.scale * k
	n.position = -a.get_center() * k
	pivot.rotation = Vector3(0, -0.5, 0)
	_uzak = 2.2 * pay
	_kamera()

func _kamera() -> void:
	kamera.position = Vector3(0, _uzak * 0.42, _uzak * 0.91)
	kamera.rotation = Vector3(-0.43, 0, 0)

func yakinlas(k: float) -> void:
	_uzak = clampf(_uzak * k, 0.9, 4.0)
	_kamera()

## Bırakılışı kaçan parmak (iPhone her dokunuşa yeni numara verir) sürüklemeyi kilitlemesin.
func _process(_dt: float) -> void:
	if not _parmak.is_empty() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_parmak.clear()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_parmak[e.index] = e.position
		else:
			_parmak.erase(e.index)
	elif e is InputEventScreenDrag:
		if _parmak.size() >= 2 and _parmak.has(e.index):
			var diger: Vector2 = Vector2.ZERO
			for i in _parmak:
				if i != e.index:
					diger = _parmak[i]
					break
			var once: float = _parmak[e.index].distance_to(diger)
			var simdi: float = e.position.distance_to(diger)
			if simdi > 1.0:
				yakinlas(once / simdi)
		_parmak[e.index] = e.position
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			yakinlas(0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			yakinlas(1.1)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT and _parmak.size() < 2:
		if surukleme.is_valid():
			surukleme.call(e.relative)
		else:
			pivot.rotation.y += e.relative.x * 0.008
			pivot.rotation.x = clampf(pivot.rotation.x + e.relative.y * 0.006, -1.4, 1.4)
