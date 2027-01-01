extends SceneTree
## 600 depo: iç içe geçme, havada kalma, duvardan taşma sayımı.
func _initialize() -> void:
	_git.call_deferred()

func _git() -> void:
	var toplam := 0
	var ic_ice := 0
	var havada := 0
	var tasan := 0
	var disari := 0
	var Y = load("res://scripts/gorsel/yerlesim.gd")
	for i in 600:
		var depo := DepoUretici.uret(5000 + i, i % 3)
		var n := Node3D.new()
		root.add_child(n)
		var s: Dictionary = Y.kur(n, depo)
		var kutular: Array = []
		for id in s.dugumler:
			var t: Node3D = s.dugumler[id]
			var b: Vector3 = t.get_meta("boyut")
			if absf(sin(t.rotation.y)) > 0.7:
				b = Vector3(b.z, b.y, b.x)
			kutular.append(AABB(t.position - Vector3(b.x / 2, 0, b.z / 2), b))
		for a in kutular.size():
			toplam += 1
			var p: AABB = kutular[a]
			if p.position.x < -s.en / 2 - 0.05 or p.end.x > s.en / 2 + 0.05 or p.position.z < -s.boy - 0.05:
				tasan += 1
			if p.end.z > 0.06:
				disari += 1
			var dayanak := p.position.y < 0.01
			for b2 in kutular.size():
				if a == b2:
					continue
				var q: AABB = kutular[b2]
				var k := p.intersection(q)  # temas sayılmaz: hacim eşiği aşağıda
				if b2 > a and k.size.x > 0.06 and k.size.y > 0.06 and k.size.z > 0.06:
					ic_ice += 1
				if absf(q.end.y - p.position.y) < 0.03 and p.intersection(AABB(Vector3(q.position.x, p.position.y, q.position.z), Vector3(q.size.x, 0.01, q.size.z))).size.x > 0:
					dayanak = true
			if not dayanak:
				havada += 1
		n.free()
	print("nesne=", toplam, " iç_içe=", ic_ice, " havada=", havada, " duvardan_taşan=", tasan, " eşik_dışı=", disari)
	quit()
