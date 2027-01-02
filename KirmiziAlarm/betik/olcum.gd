extends Node
## Kare süresi ölçümü (yamadaki fps.mjs yöntemi): 5 sn ısınma, 30 sn örnek.
## İki saniyelik kesinti olursa baştan başlar. GPU süresini ölçmez.

signal bitti(sonuc: Dictionary)

const ISINMA := 5.0
const SURE := 30.0

var etiket := ""
var acik := false
var _bas := -1
var _once := -1
var _kareler: Array = []     # [ms, çizim çağrısı, üçgen]

func basla(ad: String) -> void:
	etiket = ad
	acik = true
	_bas = -1
	_once = -1
	_kareler = []

func kalan() -> int:
	if _bas < 0:
		return int(ISINMA + SURE)
	return maxi(0, int(ISINMA + SURE - (Time.get_ticks_usec() - _bas) / 1e6))

func _process(_dt: float) -> void:
	if acik:
		ornekle(Time.get_ticks_usec())

func ornekle(simdi: int) -> void:
	if _once >= 0 and simdi - _once > 2000000:
		basla(etiket)
	if _bas < 0:
		_bas = simdi
	var gecen := (simdi - _bas) / 1e6
	if gecen >= ISINMA and _once >= 0 and simdi > _once:
		_kareler.append([(simdi - _once) / 1000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	_once = simdi
	if gecen >= ISINMA + SURE and not _kareler.is_empty():
		acik = false
		bitti.emit(ozet())

func ozet() -> Dictionary:
	var ms: Array = _kareler.map(func(a): return a[0])
	ms.sort()
	var top := [0.0, 0.0, 0.0]
	for a in _kareler:
		for i in 3:
			top[i] += a[i]
	var n := _kareler.size()
	var ekran := get_viewport().get_visible_rect().size
	if DisplayServer.get_name() != "headless":
		ekran = Vector2(DisplayServer.window_get_size())
	return {"etiket": etiket, "kare": n, "fps": snappedf(1000.0 * n / top[0], 0.01),
		"p95ms": snappedf(ms[int(ceil(0.95 * n)) - 1], 0.01),
		"50ms_ustu": ms.filter(func(t): return t > 50.0).size(),
		"cizim": int(top[1] / n), "ucgen": int(top[2] / n),
		"tampon": "%dx%d" % [ekran.x, ekran.y]}
