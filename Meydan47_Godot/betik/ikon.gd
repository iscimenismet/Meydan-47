class_name Ikon
extends Control
## Emir düğmelerinin çizgi simgeleri. Web'de sistem yazı tipi olmadığı için yazı karakteri yerine kodla çizilir.

var tur := ""
var renk := Color.WHITE

func _init(t := "", r := Color.WHITE, b := 26.0) -> void:
	tur = t
	renk = r
	custom_minimum_size = Vector2(b, b)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _n(x: float, y: float) -> Vector2: return size / 2 + Vector2(x, y) * minf(size.x, size.y) / 24.0
func _cizgi(l: Array, kapali := false) -> void:
	var a := PackedVector2Array()
	for p in l: a.append(_n(p[0], p[1]))
	if kapali: a.append(a[0])
	draw_polyline(a, renk, _k(), true)
func _dolu(l: Array) -> void:
	var a := PackedVector2Array()
	for p in l: a.append(_n(p[0], p[1]))
	draw_colored_polygon(a, renk)
func _k() -> float: return minf(size.x, size.y) / 24.0 * 2.3
func _daire(x: float, y: float, r: float, dolu := false) -> void:
	if dolu: draw_circle(_n(x, y), r * size.y / 24.0, renk)
	else: draw_arc(_n(x, y), r * size.y / 24.0, 0, TAU, 28, renk, _k(), true)

func _draw() -> void:
	match tur:
		"kalkan": _cizgi([[0, -10], [8, -7], [8, 1], [5, 7], [0, 10], [-5, 7], [-8, 1], [-8, -7]], true)
		"cop":
			_cizgi([[-8, 9], [8, -9]])
			_cizgi([[-7, 1], [1, 8]])
		"konus":
			_cizgi([[-9, -8], [9, -8], [9, 4], [0, 4], [-5, 9], [-5, 4], [-9, 4]], true)
			for x in [-4, 0, 4]: _daire(x, -2, 1.3, true)
		"kelepce":
			_daire(-5.5, 3, 5)
			_daire(5.5, 3, 5)
			_cizgi([[-4, -2], [-2, -7], [2, -7], [4, -2]])
		"gaz":
			_cizgi([[-4, 10], [-4, -2], [4, -2], [4, 10]], true)
			_cizgi([[0, -2], [0, -6], [6, -6]])
			for p in [[-5, -8], [-9, -4], [-9, -9]]: _daire(p[0], p[1], 1.5, true)
		"su":
			_cizgi([[0, -10], [6, 0], [6, 5], [3, 9], [-3, 9], [-6, 5], [-6, 0]], true)
		"telsiz":
			_cizgi([[-5, -4], [6, -4], [6, 10], [-5, 10]], true)
			_cizgi([[-3, -4], [-3, -11]])
			_cizgi([[-2, 0], [3, 0]])
			_daire(.5, 5, 1.8, true)
		"megafon":
			_cizgi([[-9, -3], [-3, -3], [6, -9], [6, 9], [-3, 3], [-9, 3]], true)
			_cizgi([[-5, 4], [-4, 10]])
			_cizgi([[10, -3], [10, 3]])
		"bariyer":
			_cizgi([[-10, -5], [10, -5], [10, 2], [-10, 2]], true)
			for x in [-5, 2]: _cizgi([[x, 2], [x + 5, -5]])
			for x in [-7, 7]: _cizgi([[x, 2], [x, 9]])
		"kapi":
			_cizgi([[-7, 10], [-7, -10], [6, -10], [6, 10]])
			_cizgi([[-10, 10], [10, 10]])
			_daire(2, 0, 1.5, true)
		"yardim":
			_dolu([[-3, -9], [3, -9], [3, -3], [9, -3], [9, 3], [3, 3], [3, 9], [-3, 9], [-3, 3], [-9, 3], [-9, -3], [-3, -3]])
		"diger": for x in [-7, 0, 7]: _daire(x, 0, 2.2, true)
		"ileri":
			_cizgi([[0, 10], [0, -9]])
			_cizgi([[-7, -2], [0, -9], [7, -2]])
		"geri":
			_cizgi([[0, -10], [0, 9]])
			_cizgi([[-7, 2], [0, 9], [7, 2]])
		"dur": _dolu([[-7, -7], [7, -7], [7, 7], [-7, 7]])
		"hat":
			for x in [-7, 0, 7]:
				_daire(x, -5, 2.4)
				_cizgi([[x, -1], [x, 5]])
			_cizgi([[-10, 9], [10, 9]])
		"koc":
			_cizgi([[-10, 0], [3, 0]])
			_cizgi([[-2, -5], [3, 0], [-2, 5]])
			_cizgi([[8, -10], [6, -4], [9, 1], [6, 6], [8, 10]])
		"carpi":
			_cizgi([[-7, -7], [7, 7]])
			_cizgi([[7, -7], [-7, 7]])
		"tamam": _cizgi([[-9, 1], [-3, 7], [9, -7]])
		"dondur":
			draw_arc(_n(0, 0), 8 * size.y / 24.0, -.4, TAU * .72, 24, renk, _k(), true)
			_cizgi([[9, -9], [8, -3], [2, -4]])
		"arac":
			_cizgi([[-10, 5], [-10, -4], [3, -4], [7, 0], [10, 1], [10, 5]], true)
			_daire(-5, 6, 2.6, true)
			_daire(5, 6, 2.6, true)
		"hedef":
			_daire(0, 0, 7)
			for p in [[0, -1], [0, 1], [-1, 0], [1, 0]]: _cizgi([[p[0] * 4, p[1] * 4], [p[0] * 11, p[1] * 11]])
		"havaya":
			_cizgi([[-4, 10], [1, 10], [1, -3], [-4, -3]], true)
			_cizgi([[1, 3], [9, 6], [9, 10], [1, 8]])
			_cizgi([[-1.5, -6], [-1.5, -11]])
			_cizgi([[-6, -6], [-9, -9]])
			_cizgi([[3, -6], [6, -9]])
		"tabanca":
			_cizgi([[-10, -6], [10, -6], [10, -1], [1, -1], [-2, 9], [-8, 9], [-5, -1], [-10, -1]], true)
			_cizgi([[1, -1], [1, 4], [-1, 4]])
		"kask":
			_cizgi([[-9, 3], [-9, -2], [-5, -8], [0, -9.5], [5, -8], [9, -2], [9, 3]], true)
			_cizgi([[-6, 3], [-6, 8], [6, 8], [6, 3]])
		"kol":
			for x in [-8, 0, 8]: _daire(x, -4, 2.4, true)
			_cizgi([[-9, 6], [8, 6]])
			_cizgi([[4, 2], [9, 6], [4, 10]])
		"goz":
			_cizgi([[-10, 0], [-5, -5], [0, -6.5], [5, -5], [10, 0], [5, 5], [0, 6.5], [-5, 5]], true)
			_daire(0, 0, 2.4, true)
		"ekip":
			_daire(0, -5, 4)
			_cizgi([[-8, 9], [-7, 3], [0, 1], [7, 3], [8, 9]])
		"heli":
			_cizgi([[-11, -8], [9, -8]])
			_cizgi([[-1, -8], [-1, -4]])
			_cizgi([[-7, -4], [3, -4], [5, -1], [11, -2], [11, 1], [4, 3], [0, 5], [-6, 5], [-9, 1]], true)
			_cizgi([[-7, 9], [3, 9]])
		"ucak":
			_cizgi([[0, -10], [2, -7], [2, -2], [11, 3], [11, 5], [2, 3], [1.5, 7], [4, 9], [4, 10], [-4, 10], [-4, 9], [-1.5, 7], [-2, 3], [-11, 5], [-11, 3], [-2, -2], [-2, -7]], true)
		"kurtar":
			_daire(-4, -6, 3)
			_cizgi([[-9, 9], [-8, 1], [0, 1], [1, 9]])
			_cizgi([[4, 0], [11, 0]])
			_cizgi([[8, -4], [11.5, 0], [8, 4]])
		"tank":
			_cizgi([[-9, -5], [5, -5], [9, -2], [9, 3], [5, 6], [-9, 6]], true)
			_cizgi([[-4, -5], [-4, 6]])
			_cizgi([[-6, 6], [-6, 10]])
			_cizgi([[5, 6], [5, 10]])
			_cizgi([[2, -5], [2, -9]])
		"depo":
			_cizgi([[-7, -8], [7, -8], [6, 9], [-6, 9]], true)
			_cizgi([[-6.5, 0], [-3, -2], [0, 0], [3, -2], [6.5, 0]])
		_: _daire(0, 0, 4, true)
