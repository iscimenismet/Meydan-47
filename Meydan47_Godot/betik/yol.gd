class_name Yol
extends RefCounted
## Konvoy görevlerinin yol haritaları: otoban, dağ geçidi, köprü. Konvoy x=0 şeridinde kuzeye (-z) gider.
## Yol, konvoyun çıktığı konutun gerisinden varılan konutun ötesine kadar uzanır.

const ADLAR := {"otoban": "Çevre otoyolu", "dag": "Dağ geçidi", "kopru": "Boğaz köprüsü"}

static func zemin(s, b, h: String) -> void:
	var asfalt := Doga.renk("6c6f73", Doga.ASFALT)
	var boya := Doga.renk("d8d7cd", Doga.BOYA)
	var cim := Doga.renk("6a7a42", Doga.CIM)
	var beton := Doga.renk("b4b2aa", Doga.BETON)
	var bas := -240.0
	var son: float = s.konvoy.yol_sonu
	var boy := son - bas
	var o := (son + bas) * .5
	var k: Array = _konutlar(s.konvoy)
	match h:
		"otoban":
			b.kutu(0, -.22, o, 320, .2, boy, cim)
			b.kutu(2.4, -.2, o, 20, .2, boy, asfalt)
			b.kutu(-17.5, -.2, o, 14, .2, boy, asfalt)
			for z in range(-240, int(son), 5):
				for x in [-2.4, 2.4, 7.2, -17.5]: b.kutu(x, 0, z, .15, .02, 2.4, boya)
			for x in [-7.2, 11.9, -11.0, -24.0]: b.kutu(x, 0, o, .18, .018, boy, Doga.renk("d9b84a", Doga.BOYA))
			for z in range(-240, int(son), 4):
				b.kutu(-8.9, 0, z, .7, .45, 3.9, beton)
				b.kutu(-8.9, .45, z, .3, .45, 3.9, beton)
				for x in [13.4, -25.6]:      # çelik bariyer
					if x > 0 and _konutta(k, z): continue
					b.kutu(x, 0, z, .12, .75, .12, Color("7f8890"))
					b.kutu(x, .55, z + 2, .08, .28, 4.0, Color("aab3bb"))
			# Üst geçit ve yön levhası
			for x in [-27.0, -8.9, 15.5]: b.kutu(x, 0, -222, 1.4, 5.2, 2.4, beton)
			b.kutu(-5.8, 5.2, -222, 46, .8, 6, beton)
			for x in [-6.0, 12.6]: b.kutu(x, 0, -208, .3, 6.4, .3, Color("7f8890"))
			b.kutu(3.3, 5.4, -208, 19, 2.0, .2, Color("1c6b4a"))
		"dag":
			b.kutu(0, -.22, o, 320, .2, boy, Doga.renk("7d7a62", Doga.TOPRAK))
			b.kutu(0, -.2, o, 12.4, .2, boy, asfalt)
			for s2 in [-1, 1]:
				b.kutu(s2 * 9.6, -.195, o, 6.8, .2, boy, Doga.renk("8d8069", Doga.TOPRAK))
				b.kutu(s2 * 5.7, 0, o, .16, .018, boy, boya)
			for z in range(-240, int(son), 6): b.kutu(2.4, 0, z, .15, .02, 2.6, Doga.renk("d9b84a", Doga.BOYA))
			for z in range(-240, int(son), 3):
				if _konutta(k, z): continue
				b.kutu(14.6, 0, z, .3, .8, .3, Color("e8e6df"))
				b.kutu(14.6, .8, z, .32, .18, .32, Color("c8342f"))
		"kopru":
			b.kutu(0, -.2, o, 22, .2, boy, asfalt)
			for z in range(-240, int(son), 5):
				for x in [-4.8, -2.4, 2.4, 4.8]: b.kutu(x, 0, z, .14, .02, 2.4, boya)
			for s2 in [-1, 1]:
				b.kutu(s2 * 9.4, 0, o, 2.6, .16, boy, Doga.renk("a39c91", Doga.KILIT))
				for z in range(-240, int(son), 3):      # korkuluk konutların önünde açıktır
					if s2 > 0 and _konutta(k, z): continue
					b.kutu(s2 * 10.9, 0, z, .3, 1.0, 3.02, Color("a8b0b8"))
					b.kutu(s2 * 10.9, 1.0, z, .18, .35, .18, Color("8b949d"))
				# Kuleler ve askı halatları
				for i_ in int(boy / 96.0):
					var z: float = -158.0 + i_ * 96.0
					if s2 > 0 and (_konutta(k, z) or _konutta(k, z - 25.0) or _konutta(k, z + 25.0)): continue
					b.kutu(s2 * 12.2, -3, z, 1.8, 19, 1.8, Color("b8432f"))
					# Ana halat kuleden açıklığa sarkar; askılar ondan tabliyeye iner.
					for i in range(-30, 31):
						var zz: float = z + i * 1.3
						var y := 1.6 + 14.4 * pow(absf(i) / 30.0 - 1.0, 2)
						b.kutu(s2 * 11.6, 1.0 + y - .25, zz, .2, .5, 1.36, Color("b8432f"))
						if i % 4 == 0: b.kutu(s2 * 11.6, 1.0, zz, .07, y, .07, Color("c9563f"))
			for x in [-70.0, 70.0]: Mekan._su(s, Vector2(x, o), Vector2(117, boy), s._gece, -.1)

## Konutların durduğu z aralıkları: oraya bariyer, ağaç ve kaya konmaz.
static func _konutlar(k) -> Array:
	return [Vector2(k.oncu_z - 16.0, k.oncu_z + 56.0), Vector2(k.varis - 18.0, k.varis + 14.0)]

static func _konutta(k: Array, z: float) -> bool: return k.any(func(a): return z > a.x and z < a.y)

static func manzara(ekle_: Callable, rs: RandomNumberGenerator, h: String, gece: bool, konvoy) -> void:
	var k := _konutlar(konvoy)
	var son: float = konvoy.yol_sonu - 20.0
	var kat := (son + 230.0) / 230.0       # uzun yolda aynı sıklık
	var ekle := func(m: Mesh, p: Vector2, aci: float, olcek: Vector3):
		if p.x > 0 and p.x < 38.0 and _konutta(k, p.y): return
		ekle_.call(m, p, aci, olcek)
	match h:
		"otoban":
			for i in int(420 * kat):
				var p := Vector2(rs.randf_range(17, 90) * (1.0 if i % 3 else -1.5) , rs.randf_range(-230, son))
				if p.x < 0 and p.x > -29: continue
				if i % 11 == 0: ekle.call(Sehir.koyevi(i, gece), p, rs.randf() * TAU, Vector3.ONE)
				else: ekle.call(Doga.agac(i, absf(p.x) > 34), p, rs.randf() * TAU, Vector3.ONE * rs.randf_range(.9, 1.5))
			for z in range(-220, int(son), 22): ekle.call(Sehir.lamba(gece), Vector2(-9.7, z), PI, Vector3.ONE)
			for i in 8: ekle.call(Doga.trafikte(i * 7 + 2), Vector2(-14.0 if i % 2 else -20.5, -84 + i * 19), PI, Vector3.ONE)
		"dag":
			for i in int(200 * kat):
				var yan := -1.0 if i % 2 else 1.0
				var x := rs.randf_range(16.5, 46)
				var o := rs.randf_range(1.2, 2.2) + (x - 16.0) * .14
				ekle.call(Sehir.kaya(), Vector2(yan * x, rs.randf_range(-230, son)), rs.randf() * TAU, Vector3(o, o * rs.randf_range(1.0, 1.7), o))
			for i in int(300 * kat):
				var yan := -1.0 if i % 2 else 1.0
				ekle.call(Yangin.cam(), Vector2(yan * rs.randf_range(13.5, 70), rs.randf_range(-230, son)), rs.randf() * TAU, Vector3.ONE * rs.randf_range(.8, 1.4))
			for i in int(90 * kat):
				var yan := -1.0 if i % 2 else 1.0
				ekle.call(Sehir.kaya(), Vector2(yan * rs.randf_range(12.0, 15.0), rs.randf_range(-230, son)), rs.randf() * TAU, Vector3.ONE * rs.randf_range(.25, .7))
