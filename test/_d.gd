extends SceneTree
# -- parca/kac  [idler virgullu | hepsi] [oyna | bos | yanlis | ikisi]
# Her görevi bir kez oynayan, bir kez hiç emir vermeyen oyuncuyla koşar, değişmezleri denetler (tohum: TH ortam değişkeni).
# Boş oyuncu da kazanırsa (ya da operasyon bitmezse) ekipleri köşeye çeken "yanlis" oyuncu kaybeden koşu olur.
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
		if not u.yol.is_empty() and not u.get("yere", false) and u.get("gec", 0.0) <= 0 and u.get("tutsak") == null and u.get("git", 0.0) <= 0 and u.get("blok", 0.0) <= 0 and not s.dovus.yerde(u) and not u.has("bekle") and u.get("tutuk") == null:
			if u.p.distance_to(k[2]) > .5: k[2] = u.p; k[1] = 0.0
			else:
				k[1] += dt
				if k[1] > 6: bul(id, "takili " + x[0], "t=%.0f p=%.1f,%.1f h=%s" % [s._zaman, u.p.x, u.p.y, u.yol[0]]); print("YOL ", u.yol, " kapida=", u.get("kapida"), " evre=", s.konvoy.evre, " ileri=", s.konvoy.ileri, "\nARAC ", s.araclar.map(func(a): return [a.tip, a.p, a.yol]), "\nENGEL ", s.konvoy.engeller); k[1] = 0.0
		else: k[1] = 0.0; k[2] = u.p
	if s.get("engel") != null and not (s.kusatma != null and s.kusatma.dis):
		for x in L: if not x[1].get("ic", false) and not x[1].get("yere", false) and x[1].get("git", 0.0) == 0.0 and s.engel.cikis(x[1].p).length() > .45 and x[1].get('serbest_sn',0.0)<=0 and not _kabuk(s, x[1].p): bul(id, "ICINDE " + x[0], "t=%.0f %.1f,%.1f" % [s._zaman, x[1].p.x, x[1].p.y]); DR[str(id)+x[0]] = maxf(DR.get(str(id)+x[0], 0.0), s.engel.cikis(x[1].p).length())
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
	var Oy = load("res://../test/oyuncu.gd")
	var ozet := {}
	O = root.get_node("Oyun"); O.kayit_acik = false; O.k.ses = false
	var c := OS.get_cmdline_user_args(); var S = load("res://betik/saha.gd")
	var pr := c[0].split("/"); var T0 := Time.get_ticks_msec()
	var ids := range(O.veri.ihbar.size()).map(func(i): return i)
	for i in O.veri.operasyon.size(): ids.append(1000 + i)
	if c.size() > 1 and c[1] != "hepsi": ids = Array(c[1].split(",")).map(func(x): return int(x))
	var kipler := ["oyna", "bos"] if c.size() < 3 or c[2] == "ikisi" else [c[2]]
	for id in ids:
		if id % int(pr[1]) != int(pr[0]): continue
		if id < 1000 and O.veri.ihbar[id].has("harekat"): continue
		var sira := kipler.duplicate()
		var k := 0
		while k < sira.size():
			var kip: String = sira[k]
			k += 1
			seed(100 + id + int(OS.get_environment("TH")) * 1000)
			var s = S.new(); root.add_child(s); var q
			if id >= 1000: q = O.veri.operasyon[id - 1000]; s.kur_op(id - 1000, q.fleet)
			else:
				q = O.veri.ihbar[id]
				var r = O.yeni_satir(id); r.birim = q.fleet.duplicate()
				r.yontem = "" if kip == "bos" else {"fight": "calm", "armed": "gun"}.get(q.kind, "")
				O.saha_ihbari = r; s.kur_ihbar(r); if s.tur == "bina": s.bina_kur()
			await process_frame
			var son := {}; s.bitti.connect(func(x): son.merge(x)); var t := 0.0; var m := {}; var n := 0
			while son.is_empty() and t < 900:
				s.adimla(.0333); t += .0333; n += 1
				if n % 3 == 0: bak(s, id, m, .1)
				if n % 30 == 0: s.ciz(); await process_frame
				if kip == "oyna" and n % 15 == 0: Oy.oyna(s, n)
				# Boş oyuncu yalnız görevi başlatır, emir vermez.
				elif kip == "bos" and n % 15 == 0 and s.asama != "sahada" and s.asama != "son" and t > 32: s.baslat()
				if kip == "yanlis" and n % 45 == 0 and s.asama != "son":
					if s.asama != "sahada" and t > 32: s.baslat()
					for e in s.ekipler: s.ekip_yuru(e, Vector2(14 if e.no % 2 else -14, 12))
			if son.is_empty(): bul(id, "BITMEDI " + kip, s.asama)
			var tur: String = "operasyon" if id >= 1000 else q.kind + ("+sokak" if q.has("sokak") else "+savun" if q.has("savun") else "+konvoy" if q.has("konvoy") else "+miting" if q.has("miting") else "+dag" if q.has("dag") else "+bina" if q.has("building") else "+orman" if q.has("orman") else "")
			if not ozet.has(tur): ozet[tur] = {"oyna": [0, 0], "bos": [0, 0], "yanlis": [0, 0]}
			ozet[tur][kip][0] += int(son.get("ok", false))
			ozet[tur][kip][1] += 1
			print("SON %d %s %s ok=%s y=%s yar=%s cag=%.0f neden=%s" % [id, tur, kip, son.get("ok"), son.get("stars"), son.get("injuries"), t, s.neden])
			if kip == "bos" and c.size() < 3 and (son.get("ok", false) or son.is_empty()): sira.append("yanlis")
			s.free()
			O.saha_ihbari = null
	for tur in ozet:
		var o: Dictionary = ozet[tur]
		print("OZET %-14s oynayan %d/%d, boş %d/%d, yanlış %d/%d kazandı" % [tur, o.oyna[0], o.oyna[1], o.bos[0], o.bos[1], o.yanlis[0], o.yanlis[1]])
	for k in B: print("BULGU ", k, " x", B[k][0], " ", B[k][1])
	print("DERIN ", DR)
	print("BITTI ", (Time.get_ticks_msec() - T0) / 1000); quit()
