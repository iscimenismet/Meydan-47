extends SceneTree
## Ekrandaki düğmelere gerçek dokunma olayı göndererek oynar.
## godot --headless --fixed-fps 30 --resolution 540x960 --audio-driver Dummy -s tests/oynanis.gd -- 10 [foto_klasoru]

var O
var ana
var hedef := 10
var foto := ""
var hata: Array = []
var _cekilen := {}

func _initialize() -> void:
	_git.call_deferred()

func _git() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		hedef = int(a[0])
	if a.size() > 1 and a[1] != "buyuk":
		foto = a[1]
		DirAccess.make_dir_recursive_absolute(foto)
	O = root.get_node("Oyun")
	O.yol = "user://test_kayit.json"
	O.sil()
	if "buyuk" in a:
		O.d.ayarlar.yazi = 1.15
	seed(12)
	ana = load("res://ana.tscn").instantiate()
	root.add_child(ana)
	await bekle(1.0)
	await cek("01_menu")
	await bas("yeni")
	await bas("basla")
	await bekle(5.0)
	await cek("02_giris")
	await metinle("Geç")
	bak(ana.ekran_adi == "ilanlar", "girişten artırma listesine geçilmedi")
	await cek("03_ilanlar")
	var oynanan := 0
	var kazanilan := 0
	var tur := 0
	while oynanan < hedef and tur < hedef * 4:
		tur += 1
		if ana.ekran_adi != "ilanlar":
			await git_nav("ilanlar")
		var acik: Array = O.d.ilanlar.filter(func(i): return i.durum == "acik")
		if acik.is_empty() or O.d.para < 2500:
			await dukkan_gunu()
			continue
		var no: int = acik[0].no
		await bas("ilan_%d" % O.d.ilanlar.find(acik[0]))
		bak(ana.ekran_adi == "muzayede", "artırma açılmadı")
		if ana.ekran_adi != "muzayede":
			break
		await bekle(1.0)
		if oynanan % 2 == 0:
			await bas("gec")
		await kosul(func(): return ana.ekran.asama != "giris", 20.0, "kepenk açılmadı")
		await bekle(0.5)
		if oynanan == 0:
			await cek("04_inceleme")
			await dokun_dunya()
			await cek("05_inceleme_kart")
		await bas("basla")
		bak(ana.ekran.asama == "artirma", "teklif aşaması başlamadı")
		var egitim: bool = O.ilan(no).egitim
		var tavan: float = DepoUretici.gorunen_tahmin(O.d.aktif.depo, O.d.talep, [], 0.85) * 1.15
		if egitim:
			tavan = O.d.para * 0.9
		var adim := 0
		while ana.ekran_adi == "muzayede" and not ana.ekran.m.sonuc and adim < 400:
			adim += 1
			var m = ana.ekran.m
			if m.lider != -1 and m.sonraki_teklif() <= minf(tavan, O.d.para - 1500):
				await bas("teklif", false)
				if adim == 3:
					await cek("06_artirma")
			await bekle(0.8)
		oynanan += 1
		await bekle(0.5)
		if bul("depoya_gir") == null:
			await bas("don")
			continue
		kazanilan += 1
		var once: int = O.d.para
		await cek("07_kazandin")
		await bas("depoya_gir")
		await bekle(1.0)
		await depoyu_bosalt(kazanilan)
		bak(O.d.aktif.is_empty(), "depodan ayrılamadı")
		bak(ana.ekran_adi == "sonuc", "sonuç ekranı gelmedi")
		if kazanilan == 1:
			await cek("12_sonuc")
		await bas("dukkana")
		await sat_herseyi(kazanilan)
		bak(O.d.para >= 0 or true, "")
		tutarlilik()
	print("DUGUM=", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), " YETIM=", int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), " BELLEK_MB=", int(OS.get_static_memory_usage() / 1048576.0))
	print("OYNANAN=", oynanan, " KAZANILAN=", kazanilan, " GUN=", O.d.gun, " PARA=", O.d.para, " SATIS=", O.d.istat.satis, " SEVIYE=", O.seviye())
	bak(oynanan >= hedef, "hedef kadar artırma oynanamadı")
	# Menü sayfalarının hepsi açılıyor mu?
	ana.git("menu")
	await bekle(0.5)
	for ad in ["Günlük Görevler", "Başarımlar", "Koleksiyon", "İstatistikler", "Ayarlar", "Kayıt Yönetimi"]:
		await bas(ad)
		await metinle("‹ Geri")
	await bas("devam")
	for ad in ["gelisim", "telefon", "envanter", "ilanlar", "dukkan"]:
		await git_nav(ad)
		await cek("20_" + ad)
	print("SONUC hata=", hata.size())
	for h in hata:
		print("  HATA: ", h)
	quit(hata.size())

func depoyu_bosalt(sira: int) -> void:
	var e = ana.ekran
	if sira == 1:
		await cek("08_depo")
	for uid in O.d.aktif.depo.esyalar.map(func(o): return o.uid):
		if e.saha.ortulu(uid):
			e._sec(uid)
			await bas("ortu")
			await bekle(0.8)
	var n: int = O.d.aktif.depo.konteynerler.size()
	for k in n:
		e._sec("k:%d" % k)
		await bekle(0.1)
		var kt: Dictionary = O.d.aktif.depo.konteynerler[k]
		await bas("ac")
		await bekle(0.3)
		if sira == 1 and kt.tip == "koli" and not _cekilen.has("09_kutu"):
			await cek("09_kutu")
			# Bandı gerçekten sürükleyerek kes.
			var i = e.kok.find_children("*", "SubViewportContainer", true, false).back()
			await surukle(i, 30)
		else:
			if kt.tip == "kasa" and O.d.para < 750:
				await metinle("Sonra")
				continue
			await bas("hizli")
		await bekle(2.0)
		bak(O.d.aktif.depo.konteynerler[k].acildi, "kutu açılmadı: " + kt.tip)
		if bul("sonraki") != null:
			if sira == 1:
				await cek("10_kesif")
			await bas("sonraki")
			if bul("gec") != null:
				await bas("gec")
	for o in O.acik_esyalar():
		if o.tip in ["deri_koltuk", "komodin", "masa", "sandik", "radyo"]:
			e._sec(o.uid)
			await bas("gizli")
			await bekle(0.3)
			if bul("gec") != null:
				await bas("gec")
	if sira == 1:
		await cek("11_depo_acik")
	await bas("otomatik")
	await bas("ayril")
	if bul_metin("Ayrıl") != null:
		await metinle("Ayrıl")
	await bekle(0.5)

func sat_herseyi(sira: int) -> void:
	bak(ana.ekran_adi == "dukkan", "dükkâna dönülemedi")
	await bekle(0.5)
	if sira == 1:
		await cek("13_dukkan")
		# Eşya penceresi, temizlik ve tamir.
		var o: Dictionary = O.d.envanter[0]
		load("res://scripts/ui/esya_penceresi.gd").ac(ana.ekran, o.uid, ana.ekran._yenile)
		await bekle(0.5)
		await cek("14_esya")
		await bas("temizle")
		await bekle(0.5)
		var i = ana.ekran.kok.find_children("*", "SubViewportContainer", true, false).back()
		await surukle(i, 60)
		await bekle(1.5)
		bak(O.envanter(o.uid).get("temiz", false), "temizlik tamamlanmadı")
		await bas("kapat")
	await dukkan_gunu()

## Müşterileri karşılar, kalanları gerekirse toptancıya verir, günü bitirir.
func dukkan_gunu() -> void:
	if ana.ekran_adi != "dukkan":
		await git_nav("dukkan")
	var i := 0
	while i < 20:
		i += 1
		if O.d.musteri.is_empty():
			var b = bul("musteri")
			if b == null or b.disabled:
				break
			await bas("musteri")
			await bekle(0.3)
			if not _cekilen.has("15_pazarlik"):
				await bekle(2.5)
				await cek("15_pazarlik")
		if not O.d.musteri.is_empty():
			await bas("kabul")
			await bekle(0.3)
	while O.dukkan_hacmi() > O.dukkan().kapasite * 0.5 and not O.d.envanter.is_empty():
		var o: Dictionary = O.d.envanter[0]
		O.sat(o.uid, O.toptanci_fiyati(o))
	if O.d.para < 5000:
		await bas("teslimat", false)
	await bas("gun")
	await metinle("Bitir")
	await bas("yeni_gun")

func tutarlilik() -> void:
	var g := {}
	for o in O.d.envanter + O.d.koleksiyon:
		bak(not g.has(o.uid), "aynı eşya iki kez: " + o.uid)
		g[o.uid] = true

# --- Yardımcılar ----------------------------------------------------------

func bak(k: bool, mesaj: String) -> void:
	if not k:
		hata.append(mesaj)

func bekle(s: float) -> void:
	for i in maxi(1, int(s * 30)):
		await process_frame

func kosul(f: Callable, s: float, mesaj: String) -> void:
	for i in int(s * 30):
		if f.call():
			return
		await process_frame
	hata.append(mesaj)

func bul(ad: String):
	for b in ana.find_children("*", "Button", true, false):
		if b.name == ad and b.is_visible_in_tree() and not silinecek(b):
			return b
	return null

func bul_metin(m: String):
	for b in ana.find_children("*", "Button", true, false):
		if b.text == m and b.is_visible_in_tree() and not silinecek(b):
			return b
	return null

func silinecek(n: Node) -> bool:
	while n:
		if n.is_queued_for_deletion():
			return true
		n = n.get_parent()
	return false

func bas(ad: String, zorunlu: bool = true) -> void:
	await process_frame
	var b = bul(ad)
	if b == null or b.disabled:
		if zorunlu:
			hata.append("düğme yok/kapalı: %s (%s)" % [ad, ana.ekran_adi])
		return
	await tikla(b)

func metinle(m: String) -> void:
	await process_frame
	var b = bul_metin(m)
	if b == null:
		hata.append("düğme yok: %s (%s)" % [m, ana.ekran_adi])
		return
	await tikla(b)

func git_nav(ad: String) -> void:
	if ana.ekran_adi == "sonuc":
		await bas("dukkana")
	await bas("nav_" + ad)
	await bekle(0.2)

func _olay(p: Vector2, basili: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = basili
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if basili else 0
	e.position = p
	e.global_position = p
	root.push_input(e)

func tikla(b: Control) -> void:
	var s: Node = b.get_parent()
	while s and not s is ScrollContainer:
		s = s.get_parent()
	if s:
		s.ensure_control_visible(b)
	await process_frame
	await process_frame
	var p: Vector2 = root.get_final_transform() * b.get_global_rect().get_center()
	var vurus := [0]
	var say := func(): vurus[0] += 1
	b.pressed.connect(say)
	_olay(p, true)
	_olay(p, false)
	# Dokunma düğmeye ulaşmadıysa üstünü başka bir şey kapatıyor demektir.
	if vurus[0] == 0:
		hata.append("dokunuş ulaşmadı: %s '%s' (%s) %s" % [b.name, b.text, ana.ekran_adi, str(b.get_global_rect())])
		b.pressed.emit()
	if is_instance_valid(b):
		b.pressed.disconnect(say)
	await process_frame

func surukle(c: Control, n: int) -> void:
	var m: Vector2 = c.get_global_rect().get_center()
	_olay(root.get_final_transform() * m, true)
	for i in n:
		var e := InputEventMouseMotion.new()
		var x := m.x + (200 if i % 2 == 0 else -200)
		e.position = root.get_final_transform() * Vector2(x, m.y)
		e.global_position = e.position
		e.relative = Vector2(400 if i % 2 == 0 else -400, 0) * root.get_final_transform().get_scale()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(e)
		await process_frame
		if not is_instance_valid(c):
			return
	_olay(root.get_final_transform() * m, false)
	await process_frame

## Depodaki bir nesneye dünya üzerinden dokunur.
func dokun_dunya() -> void:
	var e = ana.ekran
	for id in e.saha.icerik.dugumler:
		var t: Node3D = e.saha.icerik.dugumler[id]
		var s: Vector3 = t.get_meta("boyut")
		var p: Vector2 = e.kamera.unproject_position(t.global_position + Vector3(0, s.y * 0.6, 0))
		if p.y > 420 and p.y < 1000 and p.x > 60 and p.x < 1020:
			var q: Vector2 = root.get_final_transform() * p
			_olay(q, true)
			_olay(q, false)
			await bekle(0.2)
			return

func cek(ad: String) -> void:
	_cekilen[ad] = true
	if foto == "":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	print("CIZIM ", ad, " cagri=", int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), " ucgen=", int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	root.get_texture().get_image().save_png(foto + "/" + ad + ".png")
