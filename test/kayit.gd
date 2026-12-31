extends SceneTree
# Kayıt, aktarım, süre ve ekonomi değişmezleri. Gerçek kayda dokunmaz.
var O
var hata := 0
var say := 0
func _initialize(): _g.call_deferred()

func bekle(ad: String, kosul: bool, ek = "") -> void:
	say += 1
	if not kosul:
		hata += 1
		print("HATA  ", ad, "  ", ek)

func kur() -> void:
	O.sifirla()
	O.vardiya_baslat()

func _g():
	O = root.get_node("Oyun")
	O.acik = false
	O._kayit = "user://test_kayit.dat"
	for u in ["", ".bak", ".tmp", ".onceki", ".bozuk"]: DirAccess.remove_absolute(O._kayit + u)
	O.k = O.yeni_kariyer()
	O.k.ses = false

	# --- aktarım: açık vardiya korunur
	kur()
	var r: Dictionary = O.v.satir[0]
	O.vardiya_adimi(1.0, false)
	O.ekip_gonder(r, O.filo_kur(r))
	for i in 40: O.vardiya_adimi(.25, false)
	O.v.satir[1].bekle = 17.5
	var once := [O.v.satir.size(), O.v.no, r.birim.duplicate(), r.gecen, r.amir, O.v.gorev.size(), O.k.vardiya, O.v.satir[1].bekle]
	var kod: String = O.kayit_kodu()
	O.sifirla()
	bekle("kod yüklenir", O.kod_yukle(kod))
	bekle("ihbar sayısı korunur", O.v.satir.size() == once[0] and O.v.acik, "%d/%d" % [O.v.satir.size(), once[0]])
	var y: Dictionary = O.v.satir[0]
	bekle("ekip, süre, amir, görev korunur", O.v.no == once[1] and y.birim == once[2] and is_equal_approx(y.gecen, once[3]) and y.amir == once[4] and O.v.gorev.size() == once[5] and O.k.vardiya == once[6] and O.v.satir[1].bekle == once[7])

	# --- eski kod (yalnız kariyer)
	O.k.para = 1234
	var eski := Marshalls.variant_to_base64({"k": O.k.duplicate(true)})
	O.sifirla()
	bekle("eski kod yüklenir", O.kod_yukle(eski) and O.k.para == 1234 and not O.v.acik)
	bekle("yüklemeden öncekine dönülür", O.onceki_var() and O.oncekine_don() and O.k.para == 500)

	# --- bozuk kodlar kariyeri silmez
	O.k.para = 999
	var bozuk := ["", "abc", "A".repeat(64), kod.left(kod.length() - 40), Marshalls.variant_to_base64({"k": {"s": 1, "filo": []}}),
		Marshalls.variant_to_base64({"k": O.k.duplicate(true), "v": {"satir": [{"id": 9999}], "gorev": [], "log": {}}})]
	var tur: Dictionary = O.k.duplicate(true)
	tur.para = "çok"
	bozuk.append(Marshalls.variant_to_base64({"k": tur}))
	for i in bozuk.size():
		bekle("bozuk kod %d reddedilir" % i, not O.kod_yukle(bozuk[i]) and O.k.para == 999)

	# --- yazma güvenliği: asıl dosya bozulursa yedek okunur
	O.k.para = 700
	O.kaydet()
	O.kaydet()
	var f := FileAccess.open(O._kayit, FileAccess.WRITE)
	f.store_string("bozuk dosya icerigi 1234567890")
	f.close()
	O.k = O.yeni_kariyer()
	O._yukle()
	bekle("bozuk kayıtta yedek okunur", O.k.para == 700 and O.yedekten and FileAccess.file_exists(O._kayit + ".bozuk"), O.k.para)

	# --- süre: süreyle ilgisi olmayan karar süreye dokunmaz
	kur()
	O.vardiya_adimi(.1, false)
	var a: Dictionary = O.v.satir[0]
	var b: Dictionary = O.v.satir[1]
	a.bekle = 3.0
	var b0: float = b.bekle
	O.karar_uygula(O.veri.karar[0][2][0])
	bekle("Açık konuş 3 sn'yi değiştirmez", a.bekle == 3.0 and b.bekle == b0, a.bekle)
	O.karar_uygula(["x", {"delay": 9}, ""])
	bekle("gecikme 3 sn'yi 12'ye çıkarmaz", a.bekle <= 3.0 and b.bekle == b0, "%s %s" % [a.bekle, b.bekle])
	a.bekle = a.bekle_top
	O.karar_uygula(["x", {"wait": 20}, ""])
	bekle("bonus gösterge tavanını büyütür", a.bekle <= a.bekle_top and b.bekle == b0, "%s/%s" % [a.bekle, a.bekle_top])

	# --- bekleme süresi bonustan bağımsız
	kur()
	O.vardiya_adimi(.1, false)
	a = O.v.satir[0]
	for i in 20: O.vardiya_adimi(.1, false)
	O.karar_uygula(["x", {"wait": 30}, ""])
	bekle("beklenen süre eksiye düşmez", a.get("beklenen", -1.0) > 1.5 and a.beklenen < 3.0, a.get("beklenen"))

	# --- ekonomi: kasadan büyük ceza
	kur()
	O.vardiya_adimi(.1, false)
	a = O.v.satir[0]
	O.k.para = 50
	O.v.log.bas = 50
	a.ceza = 400
	O.kapat(a, {"ok": false})
	bekle("kasa eksiye düşmez", O.k.para == 0, O.k.para)
	bekle("tahsil edilen ayrı", O.v.log.ceza == 400 and O.v.log.ceza_odenen == 50, "%s %s" % [O.v.log.get("ceza"), O.v.log.get("ceza_odenen")])
	var g0: int = O.k.para
	bekle("aynı olay iki kez ödemez", O.kapat(a, {"ok": true}).is_empty() and O.k.para == g0)

	# --- rapor hesapları: rastgele 30 vardiya
	var rapor := [null]
	O.vardiya_bitti.connect(func(x): rapor[0] = x)
	var uymayan := 0
	for n in 30:
		O.sifirla()
		if n % 3 == 0: O.k.para = 0
		O.vardiya_baslat()
		for s in O.v.satir:
			if not O.v.acik: break
			s.gelis = 0.0
			if randf() < .2: O.karar_uygula(["x", {"money": randi_range(-300, 200)}, ""])
			if randf() < .15: O.arac_al(0)
			if randf() < .2: s.ceza = 400
			if randf() < .2: O.destek_al(s)
			O.kapat(s, {"ok": randf() < .6, "missed": randf() < .2})
		rapor[0] = null
		O.vardiya_kapat()
		var p = rapor[0]
		if p == null: continue
		var gorev_para := 0
		for m in p.gorev: if m.tamam: gorev_para += p.gorev_para
		var top: int = p.bas + p.olaylar - p.harcama - p.ceza_odenen + p.alim + p.taban + p.prim + gorev_para + p.diger - p.odenen
		if top != p.son or p.son != O.k.para or p.son < 0: uymayan += 1
	bekle("vardiya raporu kasayla uyuşur", uymayan == 0, uymayan)

	# --- art arda basma ve yetersiz filo
	kur()
	O.vardiya_adimi(.1, false)
	a = O.v.satir[0]
	O.k.para = 100000
	O.destek_al(a)
	var kalan: int = O.k.para
	bekle("destek iki kez ödetmez", not O.destek_al(a) and O.k.para == kalan)
	O.kapat(a, {"ok": true})
	var n0: int = a.birim.size()
	O.ekip_gonder(a, [0])
	bekle("kapanan olaya ekip gitmez", a.birim.size() == n0)
	var s0: Dictionary = O.yeni_satir(0)
	bekle("boş filo açıklanır", O.eksik(s0, []) != "")
	for i in O.veri.ihbar.size():
		var q: Dictionary = O.veri.ihbar[i]
		if q.kind in ["armed", "fire", "bomb"] and not q.has("dag") and not q.get("hava", false):
			bekle("eksik araç türü söylenir %d" % i, "gerekir" in O.eksik(O.yeni_satir(i), [0]), O.eksik(O.yeni_satir(i), [0]))
			break
	O.k.para = 0
	bekle("sıfır parada destek yok", not O.destek_al(O.v.satir[1]) and O.k.para == 0)

	for u in ["", ".bak", ".tmp", ".onceki", ".bozuk"]: DirAccess.remove_absolute(O._kayit + u)
	print("KAYIT TESTİ: %d denetim, %d hata" % [say, hata])
	quit(1 if hata else 0)
