extends "res://safak.gd"
## Ses için: kare kare helikopterlerin kameraya göre yeri ve asker adımları (görüntü çizmeden).
func _g():
	await kur()
	oyun_gizle()
	for c in ana.get_children():
		if c is CanvasItem: c.visible = false
	var cik := {"h": [], "adim": []}
	var onceki := {}
	for f in 1651:
		guncelle(f / FPS)
		var c: Camera3D = root.get_camera_3d()
		var satir := []
		for i in 2:
			var h: Dictionary = helis[i]
			var l: Vector3 = c.global_transform.affine_inverse() * (h.kok.global_position + Vector3(0, 2.5, 0))
			satir.append([l.x, l.y, l.z, 1 if h.kok.visible else 0, h.p.y - yer(h.p.x, h.p.z)])
		cik.h.append(satir)
		if true:
			for e in erler:
				if not e.d.visible: continue
				var eylem: int = e.eylem
				var l: Vector3 = c.global_transform.affine_inverse() * (e.p as Vector3)
				var ybas: float = e.p.y - yer(e.p.x, e.p.z)
				var o: Array = onceki.get(e.no, [eylem, 0, 0.0, e.p])
				var yol: float = o[2] + (o[3] as Vector3).distance_to(e.p)
				if o[0] == M.ATLA and eylem != M.ATLA: cik.adim.append([f / FPS, l.x, l.length(), 1])
				var adim := int(yol / .85)
				if (eylem == M.KOSU or eylem == M.NISAN_YURU or eylem == M.DAG_YURU) and adim != o[1] and ybas < .3: cik.adim.append([f / FPS, l.x, l.length(), 0])
				onceki[e.no] = [eylem, adim, yol, e.p]
	var fa := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE); fa.store_string(JSON.stringify(cik)); fa.close()
	print("DOKUM ", cik.adim.size()); quit()
