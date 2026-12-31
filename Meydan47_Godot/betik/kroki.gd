class_name Kroki
extends Control
## Plan anlatımındaki kuşbakışı çizim: odalar ya da toplanma noktaları, araçlar, alev ve rüzgâr.
## Güneş alttadır: oyuncunun araçları altta, hedef yukarıdadır (oyun kamerasıyla aynı yön).

var s                      # Saha
var durak: Dictionary      # anlatılan durak

func _init(saha, x: Dictionary) -> void:
	s = saha
	durak = x
	custom_minimum_size.y = 170 if Engine.get_main_loop().root.size.y > Engine.get_main_loop().root.size.x else 120
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func _draw() -> void:
	var t := GorevPlani.tur(s)
	# Ölçek hedefe göre alınır; uzaktaki araçlar ve ambulans çerçevenin kenarında gösterilir.
	var alevler: Array = s.yangin.yanan() if t == "yangin" else []
	var alan := Rect2(s.noktalar[0].p if not s.noktalar.is_empty() else durak.p, Vector2.ZERO)
	for n in s.noktalar.slice(0, 4): alan = alan.expand(n.p)
	for c in alevler: alan = alan.expand(c.yer)
	alan = alan.grow(5.0 if t == "bina" else 12.0)
	var k := minf(size.x / alan.size.x, size.y / alan.size.y)
	var o := size * .5 - alan.get_center() * k
	var yer := func(p: Vector2) -> Vector2: return (o + p * k).clamp(Vector2(8, 8), size - Vector2(8, 8))
	var f := Arayuz.baslik_font
	draw_rect(Rect2(Vector2.ZERO, size), Color("0f2745"))
	for i in mini(4, s.noktalar.size()):
		var n: Dictionary = s.noktalar[i]
		var q: Vector2 = yer.call(n.p)
		if t == "bina":
			# Oda kutusu; keşfedilmemiş odanın içi yazılmaz.
			var b := Vector2(clampf(6.4 * k, 78.0, size.x * .34), clampf(5.6 * k, 32.0, size.y * .36))
			var r := Rect2(q - b * .5, b)
			draw_rect(r, Color("2a5585"))
			draw_rect(r, Color("8fb8e0"), false, 1.5)
			draw_string(f, r.position + Vector2(3, 13), n.ad, HORIZONTAL_ALIGNMENT_LEFT, b.x - 4, 12)
			draw_string(f, r.position + Vector2(3, 27), "%d silah · %d rehine" % [n.n, n.rehine] if n.bilinen else "?", HORIZONTAL_ALIGNMENT_LEFT, b.x - 4, 11, Color("ffd257"))
			if s.plan.get("nis", -1) == i: draw_arc(q, 9, 0, TAU, 20, Color("ff5a5a"), 2.0)
		else:
			draw_circle(q, maxf(7.0, 4.0 * k), Color(.35, .6, .9, .35))
			if t != "yangin": draw_string(f, q + Vector2(-50, -10), n.ad, HORIZONTAL_ALIGNMENT_CENTER, 100, 12)
	for c in alevler: draw_circle(yer.call(c.yer), clampf(2.0 * k, 2.0, 6.0), Color("ff6a2a"))
	if t == "yangin":
		var r: Vector2 = s.yangin.ruzgar.normalized()
		var a := Vector2(26, 26)
		draw_line(a - r * 16, a + r * 16, Color.WHITE, 2.0)
		draw_colored_polygon(PackedVector2Array([a + r * 22, a + r * 11 + r.orthogonal() * 6, a + r * 11 - r.orthogonal() * 6]), Color.WHITE)
		draw_string(f, Vector2(6, 58), "Rüzgâr", HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	for a in s.araclar:
		if a.hava: continue
		draw_rect(Rect2(yer.call(a.p) - Vector2(4, 4), Vector2(8, 8)), Color("6fd08c"))
	if t == "bina":
		var g: Vector2 = yer.call(Vector2(0, 6))
		draw_colored_polygon(PackedVector2Array([g + Vector2(0, -8), g + Vector2(7, 4), g + Vector2(-7, 4)]), Color("ffd257"))
		draw_string(f, g + Vector2(10, 5), "Giriş", HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	draw_arc(yer.call(durak.p), 14, 0, TAU, 28, Color("ffd257"), 2.5)
