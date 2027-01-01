class_name UstCizim
extends Control
## Sahadaki etiketler ve efektler. 3B konumları ekrana izdüşürür.

var saha: Saha
var kam: Camera3D
var ekip_yer := []
var nokta_yer := []
var is_yer := []
var sag := 74.0             # sağdaki düğme sütununun kapladığı en
var sol := 18.0
var bilgi_alt := 0.0         # sol üstteki görev bilgisinin alt kenarı: rüzgâr oku bunun altında durur
var yerlesim := false      # araç yerleşimi açıkken izler çizilir
var tutulan = null
var kare = null            # kareyle seçerken ekrandaki alan
var kare_ekip := []
var isaret = null          # plan anlatımında gösterilen durak

func _ready() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
# Kamera duruyorken etiketler iki karede bir çizilir; kayarken her karede.
var _kam_son := Transform3D()
var _tek := false
func _process(_d: float) -> void:
	if not is_visible_in_tree(): return
	_tek = not _tek
	var oynadi: bool = kam != null and not kam.global_transform.is_equal_approx(_kam_son)
	if kam != null: _kam_son = kam.global_transform
	if _tek or oynadi or yerlesim or kare != null: queue_redraw()
func nok(p: Vector2, y := 0.0) -> Vector2:
	if saha != null: y += saha.yer_y(p)
	# Kameranın arkasında kalan nokta ekran dışına atılır.
	if (Vector3(p.x, y, p.y) - kam.global_position).dot(-kam.global_basis.z) < .5: return Vector2(-9999, -9999)
	return kam.unproject_position(Vector3(p.x, y, p.y))
func boy(p: Vector2) -> float: return nok(p).distance_to(nok(p, 1.0))

func etiket(p: Vector2, yazi: String, renk: Color, b := 15) -> Rect2:
	var g := Arayuz.baslik_font.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, b)
	var r := Rect2(p - Vector2(g.x / 2 + 8, g.y / 2 + 1), Vector2(g.x + 16, g.y + 2))
	if r.position.y < 66.0 and r.position.x < size.x * .62: return Rect2()      # sol üstteki görev başlığının üstüne binmez
	draw_style_box(_kutu(renk), r)
	draw_string(Arayuz.baslik_font, Vector2(r.position.x + 8, p.y + b * .34), yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, b)
	return r

## Aynı karede çizilen öteki etiketlerin üstüne binmeyen etiket: çakışıyorsa yukarı kayar.
var _dolu: Array[Rect2] = []
func ayri_etiket(p: Vector2, yazi: String, renk: Color, b := 15) -> Rect2:
	var g := Arayuz.baslik_font.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, b)
	for i in 6:
		var r := Rect2(p - g / 2, g).grow(5)
		if not _dolu.any(func(x): return x.intersects(r)): break
		p.y -= g.y + 8
	_dolu.append(Rect2(p - g / 2, g).grow(5))
	return etiket(p, yazi, renk, b)

## Ekran dışında kalan hedefin adı kenarda okla durur ve dokunulabilir.
## Aynı kenara düşen adlar üst üste binmesin diye aşağı kaydırılır.
var _kenarda := []
func hedef_etiket(p: Vector2, yon: Vector2, yazi: String, renk: Color, b := 17) -> Rect2:
	var g := Arayuz.baslik_font.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, b)
	var alan := Rect2(g.x / 2 + 26, 104, size.x - g.x - 52, size.y - 104 - 150)
	if Rect2(g.x / 2 + 12, 88, size.x - g.x - 12 - sag, size.y - 100).has_point(p) or alan.size.x < 40 or alan.size.y < 60: return etiket(p, yazi, renk, b)
	# Kameranın arkasındaki nokta için yön, haritadaki konumdan bulunur.
	var h := p if p.x > -9000 else size / 2 + (yon - Vector2(kam.global_position.x, kam.global_position.z)).normalized() * 4000
	var o := size / 2
	var v := h - o
	var k := minf(absf((alan.end.x if v.x > 0 else alan.position.x) - o.x) / maxf(absf(v.x), .01), absf((alan.end.y if v.y > 0 else alan.position.y) - o.y) / maxf(absf(v.y), .01))
	var q := o + v * minf(k, 1.0)
	# Sağdaki düğme sütununun altında kalmasın.
	q.x = minf(q.x, size.x - g.x / 2 - sag - 10)
	for i in 6:
		var r := Rect2(q - g / 2, g).grow(6)
		if not _kenarda.any(func(x): return x.intersects(r)): break
		q.y += g.y + 12 if q.y < size.y * .6 else -(g.y + 12)
	_kenarda.append(Rect2(q - g / 2, g).grow(6))
	var son := etiket(q, yazi, renk, b)
	var d := v.normalized()
	var u := q + Vector2(d.x * (g.x / 2 + 20), d.y * (g.y / 2 + 13)) if absf(d.x) > absf(d.y) else q + Vector2(0, signf(d.y) * (g.y / 2 + 14))
	draw_colored_polygon(PackedVector2Array([u + d * 9, u + d.orthogonal() * 7 - d * 4, u - d.orthogonal() * 7 - d * 4]), Color.WHITE)
	return son

var _kutular := {}
func _kutu(c: Color) -> StyleBoxFlat:
	if not _kutular.has(c):
		var s := Arayuz.kutu(c, 7, Color.TRANSPARENT, 0)
		s.border_color = Color("0b2140")
		s.set_border_width_all(2)
		_kutular[c] = s
	return _kutular[c]

func _halka(p: Vector2, r: float, c: Color, dolu := .2) -> void:
	var a := PackedVector2Array()
	for i in 29:
		a.append(nok(p + Vector2.from_angle(i * TAU / 28) * r))
		if a[i].x < -9000: return
	if a[0].distance_to(a[14]) < 3 or a[7].distance_to(a[21]) < 3: return
	if dolu > 0: draw_colored_polygon(a.slice(0, 28), Color(c, dolu))
	draw_polyline(a, c, 2, true)

## Seçili görevlinin ayak önündeki yay; kişinin üstünü örtmez.
func _yay(p: Vector2, r: float, c: Color) -> void:
	var a := PackedVector2Array()
	for i in 11:
		a.append(nok(p + Vector2.from_angle(PI * (.02 + i * .096)) * r))
		if a[i].x < -9000: return
	if a[0].distance_to(a[10]) < 3: return
	draw_polyline(a, c, 3, true)

func _draw() -> void:
	ekip_yer.clear()
	nokta_yer.clear()
	_kenarda.clear()
	_dolu.clear()
	is_yer.clear()
	if saha == null or kam == null: return
	if isaret != null and not isaret.has("kroki"):      # oda durakları çatıda değil, krokide gösterilir
		_halka(isaret.p, 2.6, Color(1, .82, .34, .95), .22)
		etiket(nok(isaret.p, 3.4), isaret.ad, Color("8a6100"), 16)
	var t := Time.get_ticks_msec() / 1000.0
	if Oyun.k.fps == 1:
		var olcek := roundi(get_viewport().scaling_3d_scale * 100)
		draw_string_outline(Arayuz.baslik_font, Vector2(sol, 122), "%d FPS · görüntü %%%d" % [Engine.get_frames_per_second(), olcek], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 6, Color("0b2140"))
		draw_string(Arayuz.baslik_font, Vector2(sol, 122), "%d FPS · görüntü %%%d" % [Engine.get_frames_per_second(), olcek], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("9fe8c0"))
	var e = saha.secili_ekip()
	if e != null and saha.araba_secili == null:
		for u in e.u:
			if not u.yere: _yay(u.p, .55, saha.renk(e))
		var u = saha.saglam(e)
		if not u.is_empty() and not u[0].yol.is_empty() and u[0].p.distance_to(u[0].yol[-1]) > 2.5:
			var y := PackedVector2Array([nok(u[0].p)])
			for p in u[0].yol: y.append(nok(p))
			for i in y.size() - 1: draw_dashed_line(y[i], y[i + 1], Color(1, 1, 1, .8), 2.5, 8)
			_halka(u[0].yol[-1], .8, Color.WHITE)
	for o in saha.grup_ekip(): for u in o.u: if not u.yere: _yay(u.p, .55, saha.renk(o))
	if saha.araba_secili != null: _halka(saha.araba_secili.p, 3.2, Color("55f0ff"))
	if saha.tarama != null: saha.tarama.ciz_ust(self, t)
	for s in saha.isaretler:
		if s.tamam or saha.tarama != null: continue
		if saha.sokak != null: etiket(nok(s.p, 2.5), "Mahsur" + (" %%%d" % int(s.il * 100) if s.il > 0 else ""), Color("057b82"), 13)
		if s.oda < 0 and saha.yangin == null: _halka(s.p, 1.1 + .15 * sin(t * 4), Color("1fd6c4"))
		if saha.tur in ["search", "crash", "bomb"]:
			var p := nok(s.p, 2.7)
			if s.has("alindi"): continue
			if s.has("sik"):
				etiket(p, "Sıkışmış" + (" %%%d" % int(s.sik.il * 100) if s.sik.il > 0 else " · %d" % ceili(s.durum)), Color("b42839"), 14)
				continue
			etiket(p, {"crash": "Yaralı", "bomb": ["Şüpheli çanta", "Şüpheli koli", "Düzenek"][saha.paket_turu()]}[saha.tur] + (" %%%d" % int(s.il * 100) if s.il > 0 else ""), Color("057b82"), 14)
	if saha.konvoy != null: saha.konvoy.ciz_ust(self)
	if saha.yangin != null:
		saha.yangin.ciz_ust(self, t)
		if saha.yangin.orman or saha.yangin.fabrika: saha.yangin.ruzgar_ciz(self, Vector2(sol + 20, maxf(118 if size.y < size.x else 104, bilgi_alt + 22)))
	for f in saha.efektler():
		var o: float = f.t / f.sn
		match f.tur:
			"ates": _halka(f.p, 1.3, Color("ff5b2e"), .0)
			"at": _halka(f.h, 1.1, Color("ff5040"), .1 + .25 * o)
	var sil := []
	for a in saha.kisiler:
		if saha.gizli(a.nokta): continue
		# Yan yana duran silahlıların yazısı üst üste binmesin; biri yeter.
		var yan: bool = a.silah and not a.get("lider", false) and sil.any(func(q): return q.distance_squared_to(a.p) < 9)
		if a.silah and not yan: sil.append(a.p)
		if a.silah and not yan: etiket(nok(a.p, 2.5), "Elebaşı" if a.get("lider", false) else "Silahlı", Color("7a1230") if a.get("lider", false) else Color("b42839"), 13)
		if a.has("elebasi"): etiket(nok(a.p, 2.7), "Elebaşı", Color("7a1230"), 13)
		if a.top > 5 and a.can < a.top:
			var p := nok(a.p, 2.05)
			var g := boy(a.p) * .9
			if g > 9:
				draw_rect(Rect2(p - Vector2(g / 2, 0), Vector2(g, 3)), Color("641836"))
				draw_rect(Rect2(p - Vector2(g / 2, 0), Vector2(g * a.can / a.top, 3)), Color("ffc02d"))
	for d in saha.duvarlar:
		if d.can <= 0: etiket(nok(d.p, .8), "Devrildi" if d.kur <= 0 else "Kaldırılıyor", Color("bf3543"), 13)
		elif d.can < d.top - .5:
			var p := nok(d.p, 1.7)
			draw_rect(Rect2(p - Vector2(19, 1), Vector2(38, 6)), Color("0b2140"))
			draw_rect(Rect2(p - Vector2(18, 0), Vector2(36 * d.can / d.top, 4)), Color("5cc8ff"))
	for x in saha.ekipler:
		for u in x.u:
			if u.yere: etiket(nok(u.p, 1.4), "+", Color("d71b3b"), 15)
			elif u.can < 100:
				var p := nok(u.p, 2.1)
				var g := boy(u.p) * .9
				draw_rect(Rect2(p - Vector2(g / 2, 0), Vector2(g, 3)), Color("92223e"))
				draw_rect(Rect2(p - Vector2(g / 2, 0), Vector2(g * u.can / 100, 3)), Color("64e8a7"))
	if saha.kusatma != null:
		for i in 4:
			var et: Array = saha.kusatma.etiket(i)
			var kp: Vector2 = Kusatma.NOKTA[i][1]
			if saha.kusatma.dis: _halka(kp, 4.6, et[1].lightened(.25), .1)
			elif et[0].ends_with("✓"): continue      # içeri girildikten sonra tutulmuş yanın yazısı tim etiketlerini örtmesin
			nokta_yer.append([etiket(nok(kp, 5.6 if i == 1 else 2.0), et[0], et[1], 15 if saha.kusatma.dis else 12), 100 + i])
		for a in saha.kusatma.kacak: etiket(nok(a.p, 2.5), "Kaçıyor", Color("b42839"), 14)
	if saha.havaya.acil() and saha.havaya.saldiri != null:
		var su: Dictionary = saha.havaya.saldiri[0]
		_halka(su.p, 1.0, Color("ffd257"), .15)
		etiket(nok(su.p, 3.4), "Polise saldırı", Color("b0122a"), 15)
	if saha.bicak.k != null:
		_halka(saha.bicak.k.p, .9, Color("ff3b3b"), .0)
		etiket(nok(saha.bicak.k.p, 3.9), saha.bicak.etiket(), Color("b0122a"), 16)
	for a in saha.gelisme.etiketler():
		var gp := nok(a[0], 3.0)
		var gr := etiket(gp, a[1], a[2], 15)
		if a[3] > 0:
			draw_rect(Rect2(gr.position + Vector2(2, gr.size.y + 2), Vector2(gr.size.x - 4, 5)), Color("0b2140"))
			draw_rect(Rect2(gr.position + Vector2(2, gr.size.y + 2), Vector2((gr.size.x - 4) * clampf(a[3], 0, 1), 5)), Color("49d17a"))
		if a[1] != "Basın": _halka(a[0], 5.6, a[2].lightened(.2), .08)
	for i in saha.noktalar.size():
		if saha.kusatma != null and saha.kusatma.dis: break
		var n: Dictionary = saha.noktalar[i]
		if saha.tur in ["armed", "crash"] and i != saha.asama_no: continue
		if saha.yangin != null and saha.noktalar.size() < 2: continue
		if saha.sokak != null:
			var et: Array = saha.sokak.etiket(i)
			if not et.is_empty():
				var kt := etiket(nok(n.p + Vector2(0, 0 if i < saha.sokak.barikatlar.size() else -1), 2.4), et[0], et[1], 16)
				nokta_yer.append([kt, i])
				if i < saha.sokak.barikatlar.size() and not saha.sokak.barikatlar[i].kirik:
					# üç bölümün sağlığı: sol, orta, sağ
					var g := (kt.size.x - 8) / 3
					for j in 3:
						var kr := Rect2(kt.position + Vector2(2 + j * (g + 2), kt.size.y + 3), Vector2(g, 6))
						draw_rect(kr.grow(1), Color("0b2140"))
						var o: float = saha.sokak.barikatlar[i].bol[j] / 100.0
						draw_rect(Rect2(kr.position, Vector2(g * o, 6)), Color("f08a24") if o > .4 else Color("ffd257"))
			if i >= saha.sokak.barikatlar.size() and saha.sokak.aralar[i - saha.sokak.barikatlar.size()].durum == 1: _halka(n.p, 4.4, Color("ffd257"), .12)
			continue
		if saha.savunma != null:
			var g: Array = saha.savunma.etiket(i)
			nokta_yer.append([hedef_etiket(nok(g[0], 2.6), g[0], g[1], g[2]), i])
			if yerlesim or saha.savunma.hazirlik > 0: _halka(n.p, 6.6, g[2].lightened(.3), .08)
			continue
		if saha.noktalar.size() == 1: break
		var kalan: int = saha.kisiler.filter(func(a): return a.nokta == i).size()
		var y: String = n.ad + (" ✓" if n.tamam else " · %d" % kalan)
		var zemin := Color("048369") if n.tamam else Color("bf3543")
		if saha.gizli(i):
			y = "%s · ?%s" % [n.ad, " keşif %%%d" % int(minf(1, n.kesif) * 100) if n.kesif > 0 else ""]
			zemin = Color("33506b")
			if n.get("goz", false): y = "%s · %d silahlı · rehine ?" % [n.ad, kalan]
		elif saha.tur == "bina" and not n.tamam and n.get("rehine", 0) > 0: y = "%s · %d silahlı · %d rehine" % [n.ad, kalan, saha.isaretler.filter(func(x): return x.oda == i and not x.tamam).size()]
		if saha.tur == "guard" and not n.tamam:
			if n.get("kapi", false):
				y = "%s · arama %%%d" % [n.ad, int(saha.arama * 100)]
				zemin = Color("1769b5")
			elif kalan == 0:
				var o: float = saha.risk(i)
				y = "%s · kavga riski %%%d" % [n.ad, roundi(o * 100)]
				zemin = Color("0a7d5c") if o < .2 else (Color("b7791a") if o < .45 else Color("bf3543"))
			else: y = "%s · KAVGA · %d" % [n.ad, kalan]
			if kalan == 0 and not n.get("kapi", false): _halka(n.p, 8.5, Color(zemin.lightened(.3), .55), .07)
		if not n.tamam and n.get("sonra", 0.0) > 0: y = "%s · %d sn" % [n.ad, maxi(0, ceili(n.sonra - saha.saat))]
		nokta_yer.append([hedef_etiket(nok(n.p + Vector2(0, -4.4), 1.5), n.p, y, zemin) if saha.tur != "bina" else etiket(nok(n.p + Vector2(0, -4.4), 1.5), y, zemin, 17), i])
	for j in saha.isler:
		if j.bas < 0 or j.tamam: continue
		var c := Color(Oyun.veri.hizmet[j.tur][3])
		_halka(j.p, 3, c)
		is_yer.append([hedef_etiket(nok(j.p, 3), j.p, "%d · %s %%%d" % [j.no, j.yer, int(j.ilerleme * 100)], c, 16), j])
	if saha.joh != null and saha.joh.nisanci >= 0:
		var j = saha.joh
		var c := Color("ff4a4a", .85) if j.nis_sn <= 0 else Color("ffd257", .45)
		draw_dashed_line(nok(j.nis_p, 1.2), nok(saha.noktalar[j.nisanci].p, .9), c, 2.0, 9)
		etiket(nok(j.nis_p, 2.6), "Nişancı" + (" %d sn" % ceili(j.nis_sn) if j.nis_sn > 0 else ""), Color("5c4a1e"), 14)
	if saha.savunma != null:
		var sv: Savunma = saha.savunma
		var bp := nok(Vector2(0, -9), 9.5)
		for q in nokta_yer:      # sokak adıyla üst üste binerse altına iner
			if q[0].grow_individual(95, 16, 95, 16).has_point(bp): bp.y = q[0].end.y + 16
		var kr := etiket(bp, "%s · %%%d" % [sv.ad(), ceili(sv.kapi)], Color("0a7d5c") if sv.kapi > 60 else (Color("b7791a") if sv.kapi > 30 else Color("bf3543")), 16)
		draw_rect(Rect2(kr.position + Vector2(2, kr.size.y + 2), Vector2(kr.size.x - 4, 5)), Color("0b2140"))
		draw_rect(Rect2(kr.position + Vector2(2, kr.size.y + 2), Vector2((kr.size.x - 4) * sv.kapi / 100.0, 5)), Color("49d17a") if sv.kapi > 40 else Color("ff5a52"))
	if saha.vip != null and not saha.vip.tamam: etiket(nok(saha.vip.p, 2.7), "Konuk", Color("6a3fd0"), 15)
	# Bina önünde şefin etiketi ön kapı sayacını kapatmasın.
	if saha.kusatma == null and saha.konvoy == null: etiket(nok(saha.sef, 2.5), "Şef", Color("a86a00"), 14)
	for a in saha.araclar:
		if a.tip == 1: etiket(nok(a.p, 3.6), "TOMA" + (" · su" if a.su else ""), Color("1769b5"), 13)
		elif a.tip == 37: etiket(nok(a.p, 4.1), "Gaz aracı" + (" · sıkıyor" if a.su_sn > 0 else ""), Color("b4530a"), 13)
		elif a.tip == 39: etiket(nok(a.p, 4.1), "Ses aracı" + (" · yayında" if a.su else ""), Color("5a34b0"), 13)
		elif a.tip in Oyun.ITFAIYE and (saha.yangin == null or not a.indi or Oyun.hile("gaz")): etiket(nok(a.p, 3.8), "İtfaiye", Color("b11a1a"), 13)
		if a.get("yolcu", 0) > 0: etiket(nok(a.p, 4.6), "%d gözaltı" % a.yolcu, Color("33506b"), 12)
	# Flaş ışığı yalnız patlama yerinde parlar, ekranın tamamı beyazlamaz.
	if not saha.parlama.is_empty():
		var o: float = 1 - (saha._zaman - saha.parlama[1]) / .4
		if o > 0:
			var m := nok(saha.parlama[0], .8)
			var r := boy(saha.parlama[0])
			for i in 5: draw_circle(m, r * (1.0 + i * 1.1), Color(1, 1, 1, .34 * o * (1 - i * .17)))
	if yerlesim: _yerlesim_ciz()
	if saha.ambulans != null: etiket(nok(saha.ambulans.p, 3.4), "112", Color("b11a34"), 14)
	for x in saha.ekipler:
		var u = saha.saglam(x)
		if u.is_empty() or saha.konvoy is Dag: continue      # dağda tim tek parça: tek etiket Dag çizer
		var p := nok(u[0].p, 3.0)
		for q in ekip_yer: if q[0].grow(2).has_point(p): p.y -= 24
		for q in nokta_yer: if q[0].grow_individual(20, 13, 20, 13).has_point(p): p.y = q[0].position.y - 15      # bölge adını örtmez
		ekip_yer.append([etiket(p, "%s · %d%s" % [saha.harf(x), u.size(), " ▪" if x.mod == "bekle" else ""], saha.renk(x).darkened(.15), 16), x.no])
	# Sözler en üstte durur, tim etiketlerini ve birbirini örtmez.
	var soz := []
	for b in saha.baloncuk:
		var kalan: float = b[2] - saha._zaman
		if kalan <= 0: continue
		var p := nok(b[0], 3.2)
		var g := Arayuz.baslik_font.get_string_size(b[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18) + Vector2(18, 4)
		for i in 5:
			var r := Rect2(p - g / 2, g)
			var l := ekip_yer.map(func(q): return q[0]) + soz
			var c := l.filter(func(q): return q.intersects(r))
			if c.is_empty(): break
			p.y = c[0].position.y - g.y / 2 - 3
		soz.append(etiket(p, b[1], Color(b[3], minf(1, kalan * 4)), 18))

## Araç izleri: yeşil uygun, kırmızı çakışıyor. Ok burnu gösterir.
	if kare != null:
		for x in kare_ekip: for u in saha.ekipler[x].u: if not u.yere: _yay(u.p, .6, Color.WHITE)
		draw_rect(kare, Color(.33, .8, 1, .16))
		draw_rect(kare, Color("8fe3ff"), false, 2.5)
		var n: int = kare_ekip.reduce(func(t_, x): return t_ + saha.saglam(saha.ekipler[x]).size(), 0)
		if n > 0: etiket(Vector2(kare.get_center().x, kare.position.y - 14), "%d ekip · %d görevli" % [kare_ekip.size(), n], Color("1769b5"), 16)

func _yerlesim_ciz() -> void:
	for a in saha.araclar:
		if a.hava: continue
		var ok: bool = saha.yer_uygun(a.tip, a.hp, a.ha, a, false)
		var c := Color("ff5a52") if not ok else (Color("ffd257") if is_same(a, tutulan) else Color("55f0c3"))
		var z := PackedVector2Array()
		for p in saha.iz(a): z.append(nok(p))
		if z[0].x < -9000 or z[1].x < -9000 or z[2].x < -9000 or z[3].x < -9000: continue
		draw_colored_polygon(z, Color(c, .3))
		z.append(z[0])
		draw_polyline(z, c, 3, true)
		var on := Vector2(-sin(a.ha), -cos(a.ha))
		var L: float = saha._olcu(a.tip).y * .5
		draw_polyline(PackedVector2Array([nok(a.hp + on * L + on.orthogonal() * .8), nok(a.hp + on * (L + 1.1)), nok(a.hp + on * L - on.orthogonal() * .8)]), c, 3, true)
		etiket(nok(a.hp), Oyun.veri.arac[a.tip], Color("0d2747"), 14)
