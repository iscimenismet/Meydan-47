extends SceneTree
## Meydan 47 içerik sayımı. Oyunun yüklenmiş verisini okur ve her görevi gerçekten başlatır.
## Kullanım (Meydan47_Godot/ içinden):  godot --headless --audio-driver Dummy -s /yol/Sayilari_Dogrula.gd -- CIKTI_KLASORU
var O
func _initialize(): _g.call_deferred()

func baslat(ihbar: int, op: int) -> bool:
	var s = load("res://betik/saha.gd").new(); root.add_child(s)
	if op < 0:
		var r = O.yeni_satir(ihbar); r.yontem = "calm"; r.birim = O.veri.ihbar[ihbar].fleet.duplicate()
		O.saha_ihbari = r; s.kur_ihbar(r)
	else:
		s.kur_op(op, O.veri.operasyon[op].fleet.duplicate())
	for i in 90: s.adimla(.0333)
	await process_frame
	var tamam: bool = s.asama != "" and (not s.ekipler.is_empty() or not s.araclar.is_empty())
	s.queue_free(); O.saha_ihbari = null
	await process_frame
	return tamam

func _g():
	var cikti: String = OS.get_cmdline_user_args()[0]
	O = root.get_node("Oyun"); O.kayit_acik = false; O.k.ses = false
	assert(not O.acik, "açık/hile modunda sayılmaz")
	var V = O.veri
	var arac := []; var ekip := {}; var gorev := []; var disarda := []
	for i in V.arac.size():
		var neden := ""
		if i in O.EMEKLI: neden = "emekli tür (kayıtta %d ile değiştirilir)" % O.EMEKLI[i]
		elif not i in V.sira or V.sinir[i] <= 0: neden = "mağazada yok / sınırı 0 (kapalı içerik)"
		elif V.garaj[i][0] > V.rutbe.size(): neden = "rütbesi ulaşılamaz"
		if neden != "": disarda.append({"tur": "araç", "kimlik": i, "ad": V.arac[i], "neden": neden}); continue
		arac.append({"kimlik": i, "ad": V.arac[i], "kaynak": "veri/oyun.json: arac[%d], garaj[%d]; kayıtta k.filo[%d]" % [i, i, i],
			"erisim": "Karakol › Filo (rütbe: %s)" % V.rutbe[V.garaj[i][0] - 1][0], "gerekce": "ayrı adı ve görevi olan, satın alınıp sevk edilen tür: " + V.rol[i]})
		if V.koltuk[i] > 0:
			var e: String = V.ekip[i]
			if not ekip.has(e): ekip[e] = {"kimlik": e, "ad": V.birim.get(e, e), "kaynak": "veri/oyun.json: ekip[] ve birim", "erisim": [], "gerekce": "sahada ayrı seçilen personel sınıfı"}
			ekip[e].erisim.append(V.arac[i])
	var adlar := {}
	for i in V.ihbar.size():
		var q: Dictionary = V.ihbar[i]
		if q.has("harekat") and not O.HAREKAT_ACIK:
			disarda.append({"tur": "görev", "kimlik": i, "ad": q.name, "neden": "askeri harekât, HAREKAT_ACIK=false"}); continue
		if O.kademe(q) > V.rutbe.size():
			disarda.append({"tur": "görev", "kimlik": i, "ad": q.name, "neden": "rütbesi ulaşılamaz"}); continue
		if not await baslat(i, -1):
			disarda.append({"tur": "görev", "kimlik": i, "ad": q.name, "neden": "başlatılamadı"}); continue
		var k: int = O.KAMPANYA.find(i)
		gorev.append({"kimlik": "ihbar:%d" % i, "ad": q.name, "kaynak": "veri/oyun.json: ihbar[%d]; betik/oyun.gd vardiya_baslat" % i,
			"erisim": ("Kampanya %d ve vardiya ihbarı" % (k + 1)) if k >= 0 else "Vardiya ihbarı (havuzdan)", "gerekce": "ayrı kayıt, sahada başlatıldı"})
		adlar[q.name] = adlar.get(q.name, 0) + 1
	var ihbar_n := gorev.size()
	for j in V.operasyon.size():
		var ad: String = V.operasyon[j].title
		if not await baslat(-1, j):
			disarda.append({"tur": "görev", "kimlik": j, "ad": ad, "neden": "operasyon başlatılamadı"}); continue
		gorev.append({"kimlik": "operasyon:%d" % j, "ad": ad, "kaynak": "veri/oyun.json: operasyon[%d]; kayıtta k.op" % j,
			"erisim": "Karakol › Operasyon (hikâye bölümleri açar)", "gerekce": "ayrı kayıt, sahada başlatıldı"})
		adlar[ad] = adlar.get(ad, 0) + 1
	var surum: String = ProjectSettings.get_setting("application/config/version")
	var sonuc := {"surum": surum, "baslangic_sahnesi": ProjectSettings.get_setting("application/run/main_scene"),
		"arac_turu": arac.size(), "ekip_turu": ekip.size(), "gorev": gorev.size(), "gorev_ihbar": ihbar_n, "gorev_operasyon": gorev.size() - ihbar_n,
		"kampanya": O.KAMPANYA.size(), "kapsam": "Normal ilerlemeyle açılabilen içerik; hile/açık mod kapalı"}
	var f := FileAccess.open(cikti + "/sayilar.json", FileAccess.WRITE); f.store_string(JSON.stringify(sonuc, "  ")); f.close()
	var t := "# Meydan 47 sayım raporu\n\nSürüm %s · başlangıç sahnesi %s · commit %s\n\n" % [surum, sonuc.baslangic_sahnesi, OS.get_environment("COMMIT")]
	t += "| Araç türü | Ekip türü | Görev |\n|---|---|---|\n| %d | %d | %d (%d ihbar + %d operasyon) |\n\n" % [arac.size(), ekip.size(), gorev.size(), ihbar_n, gorev.size() - ihbar_n]
	var cift := adlar.keys().filter(func(a): return adlar[a] > 1)
	t += "Aynı adlı görev kaydı: %s. Açılış denetimi: her görev 3 sn (90 adım) sahada çalıştırıldı; baştan sona oynanıp bitirildiği sınanmadı.\n" % (", ".join(cift) if cift else "yok")
	for g in [["Araç türleri", arac], ["Ekip türleri", ekip.values()], ["Görevler", gorev]]:
		t += "\n## %s (%d)\n\n| Kimlik | Ad | Kaynak / kayıt | Erişim | Gerekçe |\n|---|---|---|---|---|\n" % [g[0], g[1].size()]
		for x in g[1]: t += "| %s | %s | %s | %s | %s |\n" % [x.kimlik, x.ad, x.kaynak, ", ".join(x.erisim) if x.erisim is Array else x.erisim, x.gerekce]
	t += "\n## Dışarıda bırakılanlar\n\n| Tür | Kimlik | Ad | Neden |\n|---|---|---|---|\n"
	for x in disarda: t += "| %s | %s | %s | %s |\n" % [x.tur, x.kimlik, x.ad, x.neden]
	f = FileAccess.open(cikti + "/Sayim_Raporu.md", FileAccess.WRITE); f.store_string(t); f.close()
	print("SONUC ", JSON.stringify(sonuc)); quit()
