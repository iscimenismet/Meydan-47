extends SceneTree
# -- idler yontem tekrar
var O
func _initialize(): _g.call_deferred()
func _g():
	O = root.get_node("Oyun"); O.kayit_acik = false; O.k.ses = false
	var c := OS.get_cmdline_user_args(); var S = load("res://betik/saha.gd")
	for id in Array(c[0].split(",")).map(func(x): return int(x)):
		for y in c[1].split(","):
			var win := 0; var ne := {}; var ts := []; var yr := 0; var yl := 0; var su := 100.0
			for k in int(c[2]):
				seed(100 + id + k * 1000)
				var s = S.new(); root.add_child(s); var q = O.veri.ihbar[id]
				var r = O.yeni_satir(id); r.birim = O.filo_kur(r, true) if false else q.fleet.duplicate(); O.saha_ihbari = r; s.kur_ihbar(r)
				await process_frame
				var son := {}; s.bitti.connect(func(x): son.merge(x)); var t := 0.0; var n := 0
				while son.is_empty() and t < 500:
					s.adimla(.0333); t += .0333; n += 1
					if n % 60 == 0: s.ciz(); await process_frame
					if n % (int(OS.get_environment("ADIM")) if OS.get_environment("ADIM") != "" else 45) == 0:
						if s.ambulans == null and s.yarali > 0: s.ambulans_cagir()
						var yy = s.yangin
						for a in yy.pompalar(): su = minf(su, yy.depo(a))
						if y == "hic": continue
						var bo: Array = s.ekipler.filter(func(e): return e.tip == "fire" and yy._is(e).is == "" and not s.saglam(e).is_empty())
						if y == "tek":
							if n % 900 == 0 or n == 450 or n == 540: yy.sondur()
							continue
						if not bo.is_empty() and (n % 90 == 0 or OS.get_environment("ADIM") != ""): s.secili = bo[0].no; yy.sondur(); s.secili = -1
						if y == "orta":
							if n % 450 == 0: yy.kurtar()
							if n % 300 == 0: yy.su_iste()
							continue
						if not yy.kisiler().is_empty() and not s.ekipler.any(func(e): return yy._is(e).is == "kurtar"): yy.kurtar()
						var ta = yy.tanklar.filter(func(x): return not x.pat and x.isi > 55)
						if not ta.is_empty() and not s.ekipler.any(func(e): return yy._is(e).is == "sogut"): yy.sogut()
						if yy.pompalar().any(func(a): return yy.depo(a) < 30 and not a.has("dol")): yy.su_iste()
						var al = yy.yanan()
						if al.is_empty(): continue
						var best = al[0]; var pu := -INF      # puan hesaplanamasa da hedef boş kalmaz
						for a in al:
							var m := 0.0
							for b in al: if b.yer.distance_to(a.yer) < 6.6: m += b.guc
							m += yy.ruzgar.dot(a.yer) * .02
							if m > pu: pu = m; best = a
						if yy.bekleme(yy.heliler()) == 0: yy.heli_at(best.yer + yy.ruzgar * 2)
						if yy.bekleme(yy.ucaklar()) == 0:
							s.herkes()
							yy.ucak_at(best.yer + yy.ruzgar * 3)
							if yy._altinda():
								for e in s.ekipler: if e.u.any(func(u): return yy._serit(u.p)): s.ekip_yuru(e, e.p + Vector2(0, 12))
				if son.get("ok", false): win += 1
				else: ne[s.neden if s.neden != "" else "sure"] = ne.get(s.neden if s.neden != "" else "sure", 0) + 1
				ts.append(int(s.saat)); yr += s.yarali; yl += son.get("stars", 0)
				s.free()
			print("Y %d %s kazan %d/%s yildiz %.1f sure %s yarali %.1f su %d %s" % [id, y, win, c[2], yl / float(c[2]), ts, yr / float(c[2]), su, ne])
	quit()
