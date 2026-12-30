extends SceneTree
# -- parca/kac  [idler virgullu | hepsi] [yontem]   her görevi oynar, değişmezleri denetler
var O; var B := {}; var DR := {}
func _initialize(): _g.call_deferred()
func bul(id, k: String, ek := "") -> void:
	var a := "%s|%s" % [id, k]
	if not B.has(a): B[a] = [0, ek]
	B[a][0] += 1
func bak(s, id, m: Dictionary, dt: float) -> void:
	var L := []
	for e in s.ekipler: for u in e.u: L.append(["P" + e.tip, u, e])
	for a in s.kisiler: L.append(["S", a, null])
	for x in L:
		var u: Dictionary = x[1]
		if not u.p.is_finite(): bul(id, "NaN " + x[0]); continue
		if not u.has("_k"): u._k = [u.p, 0.0, u.p]; continue
		var k: Array = u._k
		var d: float = u.p.distance_to(k[0])
		if d > 1.2 and s.asama_no == m.get("kat", 0) and not u.get("ic", false) and not k.size() > 3: bul(id, "isinlanma " + x[0], "t=%.0f %.1f,%.1f>%.1f,%.1f" % [s._zaman, k[0].x, k[0].y, u.p.x, u.p.y])
		k[0] = u.p
		# yolu var ama 6 sn yer değiştirmiyor
		if not u.yol.is_empty() and not u.get("yere", false) and u.get("gec", 0.0) <= 0 and u.get("tutsak") == null and u.get("git", 0.0) <= 0 and u.get("blok", 0.0) <= 0 and not s.dovus.yerde(u):
			if u.p.distance_to(k[2]) > .5: k[2] = u.p; k[1] = 0.0
			else:
				k[1] += dt
				if k[1] > 6: bul(id, "takili " + x[0], "t=%.0f p=%.1f,%.1f h=%s" % [s._zaman, u.p.x, u.p.y, u.yol[0]]); k[1] = 0.0
		else: k[1] = 0.0; k[2] = u.p
	if s.get("engel") != null and not (s.kusatma != null and s.kusatma.dis):
		for x in L: if not x[1].get("ic", false) and not x[1].get("yere", false) and s.engel.cikis(x[1].p).length() > .45 and x[1].get('serbest_sn',0.0)<=0 and not _kabuk(s, x[1].p): bul(id, "ICINDE " + x[0], "t=%.0f %.1f,%.1f" % [s._zaman, x[1].p.x, x[1].p.y]); DR[str(id)+x[0]] = maxf(DR.get(str(id)+x[0], 0.0), s.engel.cikis(x[1].p).length())
	m.kat = s.asama_no
	for a in s.araclar:
		if not a.p.is_finite(): bul(id, "NaN arac")
		if not a.has("_k"): a._k = [a.p, 0.0]; continue
		if a.p.distance_to(a._k[0]) > 2.5: bul(id, "arac isinlanma %d" % a.tip, "t=%.0f %s>%s" % [s._zaman, a._k[0], a.p])
		if not a.yol.is_empty() and a.p.distance_to(a._k[0]) < .002:
			a._k[1] += dt
			if a._k[1] > 8: bul(id, "arac takili %d" % a.tip, "t=%.0f %s" % [s._zaman, a.p]); a._k[1] = 0.0
		else: a._k[1] = 0.0
		a._k[0] = a.p
## Binanın dış kabuğu (24×18): içeri girilmeden önce odalardakiler zaten binanın içindedir.
func _kabuk(s, p: Vector2) -> bool:
	return s.tur == "bina" and s.engel._kova.get(Vector2i(p.floor()), []).any(func(k): return k[1].x > 20 and k[1].y > 15)

func _g():
	O = root.get_node("Oyun"); O.kayit_acik = false; O.k.ses = false
	var c := OS.get_cmdline_user_args(); var S = load("res://betik/saha.gd")
	var pr := c[0].split("/"); var T0 := Time.get_ticks_msec()
	var ids := range(O.veri.ihbar.size()).map(func(i): return i)
	for i in O.veri.operasyon.size(): ids.append(1000 + i)
	if c.size() > 1 and c[1] != "hepsi": ids = Array(c[1].split(",")).map(func(x): return int(x))
	for id in ids:
		if id % int(pr[1]) != int(pr[0]): continue
		seed(100 + id + int(OS.get_environment("TH")) * 1000)
		var s = S.new(); root.add_child(s); var q; var y := ""
		if id >= 1000: q = O.veri.operasyon[id - 1000]; s.kur_op(id - 1000, q.fleet)
		else:
			q = O.veri.ihbar[id]; y = c[2] if c.size() > 2 else {"fight": "gas", "armed": "gun"}.get(q.kind, "")
			var r = O.yeni_satir(id); r.birim = q.fleet.duplicate(); r.yontem = y; O.saha_ihbari = r; s.kur_ihbar(r); if s.tur == "bina": s.bina_kur()
		await process_frame
		var son := {}; s.bitti.connect(func(x): son.merge(x)); var t := 0.0; var m := {}; var n := 0; var yk := 0
		while son.is_empty() and t < 600:
			s.adimla(.033); t += .033; n += 1
			if n % 3 == 0: bak(s, id, m, .1)
			if n % 30 == 0: s.ciz(); await process_frame
			if s.asama == "sahada" and n % 15 == 0:
				s.anons_yap()
				if s.ambulans == null and (s.tur == "crash" or s.yarali > 0): s.ambulans_cagir()
				if s.tur == "bina" and OS.get_environment("GIRIS") != "": s.baskin.giris = OS.get_environment("GIRIS")
				if s.tur == "bina" and not s.baskin.oto: s.baskin.bas()
				for a in s.araclar: if a.tip == 1: a.su = true
				if OS.get_environment("HATKUR") != "" and n % 300 == 0 and (s.savunma != null or s.tur == "op"): (s.savunma.hat_kur if s.savunma != null else s.hat_kur).call()
				if s.tur == "op": for j in s.isler: if j.bas >= 0 and j.arac == null and j.ekip == null: s.secili = s.ekipler.size() - 1; s.ise_gonder(j)
			elif s.tur == "bina" and t > 32: s.baslat()
			yk = maxi(yk, s.yarali)
		if son.is_empty(): bul(id, "BITMEDI", s.asama)
		print("SON %d %s/%s ok=%s y=%s yar=%s sure=%s cag=%.0f neden=%s" % [id, s.tur, y, son.get("ok"), son.get("stars"), son.get("injuries"), son.get("sure"), t, s.neden])
		s.free()
	for k in B: print("BULGU ", k, " x", B[k][0], " ", B[k][1])
	print("DERIN ", DR)
	print("BITTI ", (Time.get_ticks_msec() - T0) / 1000); quit()
