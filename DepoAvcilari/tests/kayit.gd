extends SceneTree
## Kayıt güvenliği: yarıda çıkma, bozuk dosya, eski sürüm, çift ödeme/çift satış.
var hata := 0
var O

func _initialize() -> void:
	_git.call_deferred()

func bak(k: bool, m: String) -> void:
	print(("GEÇTİ  " if k else "KALDI  ") + m)
	if not k:
		hata += 1

func yeniden_ac() -> void:
	O.d = {}
	O.d = O._bos()
	O.yukle()

func _git() -> void:
	O = root.get_node("Oyun")
	O.yol = "user://test_kayit2.json"
	O.sil()
	O.yeni_oyun("Test", "Dükkân", 0)
	# 1) artırma sırasında çıkış
	var no: int = O.d.ilanlar[0].no
	O.muzayede_baslat(no)
	var icerik: String = JSON.stringify(O.d.aktif.depo.esyalar.map(func(o): return [o.uid, o.tip]))
	var m = O.muzayede_kur()
	m.oyuncu_teklif(m.sonraki_teklif(), O.d.para)
	O.muzayede_kaydet(m)
	var fiyat: int = m.fiyat
	yeniden_ac()
	var m2 = O.muzayede_kur()
	bak(O.d.aktif.asama == "muzayede" and m2.fiyat == fiyat and m2.lider == -1, "artırma kaldığı fiyattan sürer")
	bak(JSON.stringify(O.d.aktif.depo.esyalar.map(func(o): return [o.uid, o.tip])) == icerik, "depo içeriği değişmez")
	# 2) satın alma: tek ödeme
	var para: int = O.d.para
	bak(O.muzayede_bitir(m2), "depo kazanılır")
	var sonra: int = O.d.para
	O.muzayede_bitir(m2)
	bak(O.d.para == sonra and para > sonra and O.d.islemler.filter(func(i): return str(i[1]).ends_with("satın alma")).size() == 1, "ödeme yalnız bir kez alınır")
	yeniden_ac()
	bak(O.d.aktif.asama == "depo" and O.d.para == sonra, "satın aldıktan sonra çıkış: depo ve para yerinde")
	bak(not O.muzayede_baslat(no), "aynı depo ikinci kez alınamaz")
	# 3) kutu açarken çıkış
	var k: int = O.d.aktif.depo.konteynerler.size() - 1
	var ilk: Array = O.kutu_ac(k)
	var sayac: int = O.d.istat.kutu
	yeniden_ac()
	bak(O.d.aktif.depo.konteynerler[k].acildi and O.kutu_ac(k).is_empty() and O.d.istat.kutu == sayac, "aynı kutu iki kez açılmaz")
	var uid: String = ilk[0].uid
	bak(O.yukle_kamyona(uid) and not O.yukle_kamyona(uid) and O.yerinde_sat(uid) == 0, "yüklenen eşya tekrar yüklenemez/satılamaz")
	yeniden_ac()
	bak(uid in O.d.aktif.kamyon, "kamyondaki yük korunur")
	O.depodan_ayril()
	bak(O.depodan_ayril().is_empty() and O.envanter(uid).size() > 0, "depodan bir kez ayrılınır, eşya dükkânda")
	# 4) satış ve tamir
	para = O.d.para
	bak(O.sat(uid, 1000) and not O.sat(uid, 1000) and O.d.para == para + 1000, "aynı ürün iki kez satılamaz")
	yeniden_ac()
	bak(O.envanter(uid).is_empty() and O.d.para == para + 1000, "satıştan sonra çıkış: tutarlı")
	# 5) bozuk kayıt: yedek devreye girer
	O.kaydet()
	O.kaydet()
	var beklenen: int = O.d.para
	var f := FileAccess.open(O.yol, FileAccess.WRITE)
	f.store_string("{\"para\": 12, yarım")
	f.close()
	yeniden_ac()
	bak(O.d.para == beklenen, "bozuk kayıt yedekten döner")
	# 6) yarım kalan geçici dosya eski kaydı bozmaz
	f = FileAccess.open(O.yol + ".tmp", FileAccess.WRITE)
	f.store_string("{")
	f.close()
	O.kaydet()
	yeniden_ac()
	bak(O.d.para == beklenen, "yarım geçici dosya zararsız")
	# 7) eski sürüm: eksik alanlar tamamlanır
	f = FileAccess.open(O.yol, FileAccess.WRITE)
	f.store_string(JSON.stringify({"para": 7777, "basladi": true, "yetenek": {"deger": 2}}))
	f.close()
	yeniden_ac()
	bak(O.d.para == 7777 and O.d.yetenek.deger == 2 and O.d.yetenek.tamir == 0 and O.d.has("koleksiyon"), "eski kayıt yüklenir")
	# 8) parasız oyuncu toparlanır
	O.d.para = 0
	bak(O.teslimat_isi() and O.d.para >= 1600 and not O.teslimat_isi(), "teslimat işi günde bir kez para verir")
	O.sil()
	print("KAYIT hata=", hata)
	quit(hata)
