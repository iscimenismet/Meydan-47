extends SceneTree
## Ekransız uçtan uca deneme: godot --headless --fixed-fps 30 --audio-driver Dummy -s test/bot.gd
var hata := 0
var O: Node
var a: Node

func _initialize(): _g.call_deferred()

func bak(kosul: bool, ad: String):
	print("%s %s" % ["tamam" if kosul else "HATA ", ad])
	if not kosul: hata += 1

func bekle(s: float):
	for i in int(s * 30): await process_frame

func _g():
	O = root.get_node("Oyun")
	O.kayit_acik = false
	O.yeni_oyun()
	a = load("res://ana.tscn").instantiate(); root.add_child(a)
	await bekle(1)
	bak(a.binalar.size() == 3 and a.araclar.size() == 3, "başlangıç üssü")
	bak(O.mevcut() == 25 and O.kapasite() == 25, "25 personel, kapasite 25")
	bak(not O.ise_al("asker"), "koğuş doluyken işe alınmaz")
	var yurume: Vector3 = a.komutan.position
	a._joy = Vector2(0, -0.8); a._joy_parmak = 0
	await bekle(1.5)
	a._joy = Vector2.ZERO; a._joy_parmak = -1
	bak(a.komutan.position.distance_to(yurume) > 2.0, "komutan kolla yürür")
	# inşaat
	a.harita_degistir(); a.yerlesim_basla("Kogus")
	a.yerlesim_tasi(Vector3(0, 0, -14))
	bak(not a.yer_uygun(a._hayalet_rect()), "alan dışına kurulmaz")
	a.yerlesim_tasi(Vector3(0, 0, 30))
	var once: int = O.k.para
	a.yerlesim_onayla()
	bak(a.binalar.size() == 4 and O.k.para == once - 350000, "koğuş inşaatı ödendi")
	a.yerlesim_basla("Revir"); a.yerlesim_tasi(Vector3(0, 0, 30))
	bak(not a.yer_uygun(a._hayalet_rect()), "binalar üst üste binmez")
	a.yerlesim_iptal()
	await bekle(31)
	bak(O.kapasite() == 50, "inşaat bitti, kapasite 50")
	bak(O.ise_al("itfaiye"), "işe alım")
	bak(O.yukselt(O.k.binalar[3]), "yükseltme başladı")
	await bekle(31)
	bak(int(O.k.binalar[3].seviye) == 2 and O.kapasite() == 75, "seviye 2")
	a.harita_degistir()
	# araç satın alma ve sürüş
	bak(O.arac_al("Ambulans"), "ambulans alındı")
	await bekle(16)
	bak(not a.araclar[-1].hedefe, "ambulans park etti")
	a.komutan.position = a.araclar[0].dugum.position + a.araclar[0].dugum.basis.x * 2.4
	bak(a.yakin_arac() != null, "araç yakında")
	a.bin()
	var bas: Vector3 = a.surulen.dugum.position
	a._joy = Vector2(0, -1); a._joy_parmak = 0
	await bekle(1.5)
	a._joy = Vector2.ZERO; a._joy_parmak = -1
	bak(a.surulen.dugum.position.distance_to(bas) > 3.0, "araç yol aldı")
	await bekle(2)
	a.in_arac()
	bak(a.surulen == null and a.komutan.visible, "araçtan indi")
	# bina içi
	for i in a.binalar.size():
		a.komutan.position = a.binalar[i].kapi
		bak(a.yakin_kapi() != null, "kapı bulundu: " + a.binalar[i].veri.tip)
		a.gir(); await bekle(0.5)
		bak(a.oda != null and a._serbest(a.komutan.position), "içeride: " + a.binalar[i].veri.tip)
		a.komutan.position = a.oda.masa
		bak(a.masada() and a._serbest(a.oda.masa), "masa erişilir")
		a.oda_kullan(); await bekle(0.2); a.cik(); await bekle(0.2)
		bak(a.oda == null and a._serbest(a.komutan.position), "çıktı")
	# görevler
	if not O.gorev.is_empty(): O.gorev_tamamla(false)
	O.gorev_baslat("hangar"); once = O.k.para
	a.gorev_yanitla("katil")
	a.komutan.position = Vector3(24, 0, -5)
	bak(a.gorevde(), "olay yerinde")
	a.mudahale = true
	await bekle(7)
	bak(O.gorev.is_empty() and O.k.para == once + 225000, "bizzat: 1,5 kat ödül")
	seed(1)
	for yol in ["gonder", "uzaktan"]:
		O.gorev_baslat("hangar"); var n: int = O.k.basari + O.k.basarisiz
		a.gorev_yanitla(yol)
		bak(a._ekip.size() == 5, "ekip yola çıktı: " + yol)
		if yol == "uzaktan": O.takviye(true)
		await bekle(31)
		bak(O.gorev.is_empty() and O.k.basari + O.k.basarisiz == n + 1 and a._ekip.is_empty(), "sonuçlandı: " + yol)
	for id in O.GOREV:
		var y: Array = O.GOREV[id].yer
		bak(a._serbest(Vector3(y[0], 0, y[1])), "olay yeri yürünebilir: " + id)
	O.gorev_baslat("kaza")
	await bekle(61)
	bak(O.gorev.is_empty(), "yanıtsız görev yanar")
	# gün hesabı
	O.k.saat = 23.99; var g: int = O.k.gun
	await bekle(1)
	bak(O.k.gun == g + 1, "gün döndü")
	# kayıt
	O.kayit_acik = true
	var eski: String = ""
	if FileAccess.file_exists(O.KAYIT): eski = FileAccess.get_file_as_string(O.KAYIT)
	O.kaydet()
	var beklenen := JSON.stringify(O.k)
	# yüklenen kayıt aynı metni vermeli
	O.yeni_oyun()
	bak(O.yukle() and O.k.binalar.size() == 4 and O.k.araclar.size() == 4 and JSON.stringify(O.k) == beklenen, "kaydet ve yükle")
	if eski == "": DirAccess.remove_absolute(O.KAYIT)
	else: FileAccess.open(O.KAYIT, FileAccess.WRITE).store_string(eski)
	O.kayit_acik = false
	# yakın/uzak model
	var er: Node3D = a.personel.filter(func(p): return p.tur == "asker")[0]
	er.ayrinti(er.global_position + Vector3(0, 1, 5)); bak(er.yakinda, "yakında ayrıntılı model")
	er.ayrinti(er.global_position + Vector3(0, 1, 40)); bak(not er.yakinda, "uzakta sade model")
	# ölçüm modülü: sentetik 20 ms kareler
	var olc = load("res://betik/olcum.gd").new(); root.add_child(olc)
	var sonuc := {}
	olc.bitti.connect(func(r): sonuc.merge(r))
	olc.etiket = "sentetik"
	for i in 1760: olc.ornekle(1000000 + i * 20000)
	bak(sonuc.get("fps") == 50.0 and sonuc.get("p95ms") == 20.0, "ölçüm hesabı %s" % sonuc.get("fps"))
	print("SONUC hata=", hata)
	quit(1 if hata else 0)
