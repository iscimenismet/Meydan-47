class_name Yol
extends RefCounted
## Konvoy görevlerinin yol haritaları: otoban, dağ geçidi, köprü. Konvoy x=0 şeridinde kuzeye (-z) gider.

const ADLAR := {"otoban": "Çevre otoyolu", "dag": "Dağ geçidi", "kopru": "Boğaz köprüsü"}

static func zemin(s, b, h: String) -> void:
	var asfalt := Doga.renk("6c6f73", Doga.ASFALT)
	var boya := Doga.renk("d8d7cd", Doga.BOYA)
	var cim := Doga.renk("6a7a42", Doga.CIM)
	var beton := Doga.renk("b4b2aa", Doga.BETON)
	match h:
		"otoban":
			b.kutu(0, -.22, -30, 320, .2, 320, cim)
			b.kutu(2.4, -.2, -30, 20, .2, 320, asfalt)
			b.kutu(-17.5, -.2, -30, 14, .2, 320, asfalt)
			for z in range(-150, 100, 5):
				for x in [-2.4, 2.4, 7.2, -17.5]: b.kutu(x, 0, z, .15, .02, 2.4, boya)
			for x in [-7.2, 11.9, -11.0, -24.0]: b.kutu(x, 0, -30, .18, .018, 320, Doga.renk("d9b84a", Doga.BOYA))
			for z in range(-150, 100, 4):
				b.kutu(-8.9, 0, z, .7, .45, 3.9, beton)
				b.kutu(-8.9, .45, z, .3, .45, 3.9, beton)
				for x in [13.4, -25.6]:      # çelik bariyer
					b.kutu(x, 0, z, .12, .75, .12, Color("7f8890"))
					b.kutu(x, .55, z + 2, .08, .28, 4.0, Color("aab3bb"))
			# Üst geçit ve yön levhası
			for x in [-27.0, -8.9, 15.5]: b.kutu(x, 0, -135, 1.4, 5.2, 2.4, beton)
			b.kutu(-5.8, 5.2, -135, 46, .8, 6, beton)
			for x in [-6.0, 12.6]: b.kutu(x, 0, -120, .3, 6.4, .3, Color("7f8890"))
			b.kutu(3.3, 5.4, -120, 19, 2.0, .2, Color("1c6b4a"))
		"dag":
			b.kutu(0, -.22, -30, 320, .2, 320, Doga.renk("7d7a62", Doga.TOPRAK))
			b.kutu(0, -.2, -30, 12.4, .2, 320, asfalt)
			for s2 in [-1, 1]:
				b.kutu(s2 * 9.6, -.195, -30, 6.8, .2, 320, Doga.renk("8d8069", Doga.TOPRAK))
				b.kutu(s2 * 5.7, 0, -30, .16, .018, 320, boya)
			for z in range(-150, 100, 6): b.kutu(2.4, 0, z, .15, .02, 2.6, Doga.renk("d9b84a", Doga.BOYA))
			for z in range(-150, 100, 3):
				b.kutu(14.6, 0, z, .3, .8, .3, Color("e8e6df"))
				b.kutu(14.6, .8, z, .32, .18, .32, Color("c8342f"))
		"kopru":
			b.kutu(0, -.2, -30, 22, .2, 320, asfalt)
			for z in range(-150, 100, 5):
				for x in [-4.8, -2.4, 2.4, 4.8]: b.kutu(x, 0, z, .14, .02, 2.4, boya)
			for s2 in [-1, 1]:
				b.kutu(s2 * 9.4, 0, -30, 2.6, .16, 320, Doga.renk("a39c91", Doga.KILIT))
				b.kutu(s2 * 10.9, 0, -30, .3, 1.0, 320, Color("a8b0b8"))
				for z in range(-150, 100, 3): b.kutu(s2 * 10.9, 1.0, z, .18, .35, .18, Color("8b949d"))
				# Kuleler ve askı halatları
				for z in [-62.0, 34.0]:
					b.kutu(s2 * 12.2, -3, z, 1.8, 19, 1.8, Color("b8432f"))
					# Ana halat kuleden açıklığa sarkar; askılar ondan tabliyeye iner.
					for i in range(-30, 31):
						var zz: float = z + i * 1.3
						var y := 1.6 + 14.4 * pow(absf(i) / 30.0 - 1.0, 2)
						b.kutu(s2 * 11.6, 1.0 + y - .25, zz, .2, .5, 1.36, Color("b8432f"))
						if i % 4 == 0: b.kutu(s2 * 11.6, 1.0, zz, .07, y, .07, Color("c9563f"))
			for x in [-70.0, 70.0]: Mekan._su(s, Vector2(x, -30), Vector2(117, 330), s._gece, -.1)

static func manzara(ekle: Callable, rs: RandomNumberGenerator, h: String, gece: bool) -> void:
	match h:
		"otoban":
			for i in 420:
				var p := Vector2(rs.randf_range(17, 90) * (1.0 if i % 3 else -1.5) , rs.randf_range(-150, 80))
				if p.x < 0 and p.x > -29: continue
				if i % 11 == 0: ekle.call(Sehir.koyevi(i, gece), p, rs.randf() * TAU, Vector3.ONE)
				else: ekle.call(Doga.agac(i, absf(p.x) > 34), p, rs.randf() * TAU, Vector3.ONE * rs.randf_range(.9, 1.5))
			for z in range(-132, 90, 22): ekle.call(Sehir.lamba(gece), Vector2(-9.7, z), PI, Vector3.ONE)
			for i in 8: ekle.call(Doga.trafikte(i * 7 + 2), Vector2(-14.0 if i % 2 else -20.5, -84 + i * 19), PI, Vector3.ONE)
		"dag":
			for i in 260:
				var yan := -1.0 if i % 2 else 1.0
				var x := rs.randf_range(16.5, 46)
				var o := rs.randf_range(1.2, 2.2) + (x - 16.0) * .14
				ekle.call(Sehir.kaya(), Vector2(yan * x, rs.randf_range(-150, 80)), rs.randf() * TAU, Vector3(o, o * rs.randf_range(1.0, 1.7), o))
			for i in 380:
				var yan := -1.0 if i % 2 else 1.0
				ekle.call(Yangin.cam(), Vector2(yan * rs.randf_range(13.5, 70), rs.randf_range(-150, 80)), rs.randf() * TAU, Vector3.ONE * rs.randf_range(.8, 1.4))
			for i in 120:
				var yan := -1.0 if i % 2 else 1.0
				ekle.call(Sehir.kaya(), Vector2(yan * rs.randf_range(12.0, 15.0), rs.randf_range(-100, 60)), rs.randf() * TAU, Vector3.ONE * rs.randf_range(.25, .7))
