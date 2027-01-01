class_name Saha
extends Node3D
## Saha simülasyonu ve çizimi. Bir ihbarı ya da operasyonu yürütür, bitince "bitti" sinyali verir.

signal bitti(sonuc: Dictionary)
signal emir_gerek

const IZGARA := Rect2(-27, -40, 54, 99)      # _izgara ile aynı alan
const CADDE := [-97.25, -64.5, -31.75, 0.0, 31.75, 64.5, 97.25]
const YARI := 6.2
const CIZGI := 18.8
const DAG_NOKTA := [[-12, -8], [10, -18], [-24, -29], [8, -42], [30, -38], [43, -59], [13, -76], [-12, -65], [-35, -84], [-51, -62], [-62, -34], [-28, 9]]
const GAZ := {"pepper": [4.0, 2.6, 6.0, 3.8], "launcher": [13.0, 3.8, 9.0, 5.5], "capsule": [8.0, 4.8, 12.0, 5.0]}
const KALKANLI := ["shield", "rapid", "crisis", "jasayis"]
## Teçhizat: ad, eylem düğmesi, açıklama, ele alınan eşya, cephane anahtarı
const DONANIM := {"kalkan": ["Kalkan ve cop", "Kalkanla it", "En iyi korunma. Kalabalığı geri iter.", "kalkan", ""],
	"cop": ["Uzun cop", "Cop kullan", "Yakında iki kat etkili, korunma zayıf.", "cop", ""],
	"plastik": ["Plastik mermi", "Ateş", "15 metreden tek hedef. Gerginlik artar, ağır yaralama riski var.", "plastik", "plastik"],
	"gazatar": ["Gaz fişeği atar", "Gaz at", "13 metreden alan etkisi. Güven götürür.", "gazatar", "gaz"],
	"ses": ["Ses bombası", "Ses bombası at", "10 metreden kalabalığı dağıtır, kimse yaralanmaz.", "cop", "ses"]}
const CEPHANE := {"plastik": 60, "gaz": 5, "ses": 3}
## Önlem görevinde bir görevlinin caydırıcılığı
const CAYDIRMA := {"liaison": .09, "civil": .08, "k9": .07, "shield": .06, "jasayis": .06, "rapid": .055, "warden": .055, "gendarme": .05, "police": .045, "yunus": .04}
const HARFLER := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const RENKLER := ["1889ff", "9a5cff", "00c398", "ff8a25", "d957b4", "2ac6e0", "8fc31f", "ff5d6c"]
const HIZMET := {"med": 90, "fire": 91, "bus": 92}

var satir = null            # ihbar satırı; operasyonda null
var q: Dictionary           # ihbar ya da operasyon tanımı
var op := -1
var tur := ""
var asama := "yol"          # yol, sahada, son
var saat := 0.0
var limit := 120.0
var hedef := 60.0
var secili := 0
var secimsiz := false        # arayüzde birim seçilmeden başlanır, gelen ekip kendiliğinden seçilmez
var araba_secili = null     # seçili TOMA ya da helikopter
var kisiler: Array = []
var ekipler: Array = []
var araclar: Array = []
var noktalar: Array = []    # kavga bölgeleri / silahlı aşamalar / odalar
var isaretler: Array = []   # aranan, yaralı, rehine
var duvarlar: Array = []
var ambulans = null
var saglik: Saglik = null      # kazada sedye ekipleri
var kurtarma: Kurtarma = null  # sıkışan yaralı, merdivenli kurtarma
var tarama: Arama = null       # kayıp arama
var gerginlik := -1.0
var buyume := 0
var anons := 0.0
var toplam := 0
var cozulen := 0
var yarali := 0
var olu := 0
var gaz_say := 0
var cop_say := 0
var kontrol := 100.0
var gecis := 0
var dalga := 0
var ara := 0.0
var isler: Array = []
var asama_no := 0
var vip = null
var konvoy: Konvoy = null    # VIP koruma görevinde
var sef := Vector2(0, 9)
var mesaj := ""
var _mesaj_sn := 0.0
var _tik := 0.0
var _atis := 2.0
var _atis_no := 0
var _bit := 0.0
var _sorul := false
var taktik: Taktik = null   # silahlı olay düzeni
var mekan := "meydan"        # Mekan.VERI anahtarı
var _alp := false
var yangin: Yangin
var _mm := {}
var _efekt: Array = []
var _isik: Node3D
var sahne: Array = []       # gözaltı, sedye ve olay yerinden ayrılanlar (yalnız görüntü)
var _bak := 0.0
var efekt: Efekt
var taraftar: Array = []    # önlem görevinde maçtan çıkan, henüz kavgaya karışmamış kalabalık
var hazirlik := 0.0         # maçın bitmesine kalan süre
var cikis := []             # sıradaki çıkış dalgaları: [saat, kişi]
var arama := 0.0            # kapıda üst araması ilerlemesi
var kavga_say := 0
var sivil_yarali := 0
var plastik_say := 0
var bariyer_hak := 0
var skor := ""
var skor_etki := 1.0
var _grid: AStarGrid2D
var _gece := false
var _son_ciz := 0.0
var _cdt := 0.0             # son çizimden bu yana geçen saha süresi
var kapi: KapiKarari         # bina baskınında kapıdaki süreli karar
var karar: SahaKarari        # koruma, bomba ve kazada süreli karar
var tahliye: Tahliye         # bina baskını ve silahlı olayda yaralı taşıma
var sars := 0.0             # patlamada kameranın kısa sarsıntısı (ana.gd söndürür)
var _tuten: Array = []      # kazalı araçlardan çıkan buhar noktaları
var _hortum := {}
var _sef := {}
var _halka := {}
var _zaman := 0.0
var _merkez := Vector2.ZERO
var _astar := AStar2D.new()
var _oneri: Array = []
var sokak: Sokak = null      # sokak açma görevinin kuralları
var savunma: Savunma = null  # bina savunmasının haritası ve kuralları
var flas_hak := 0           # bina girişinde kullanılabilecek flaş bombası
var plan := {}              # olaydan önce ekiple yapılan plan (GorevPlani)
var baskin: Baskin = null
var joh = null              # Joh: rehine kurtarma taktikleri
var teslim_say := 0          # uyarıyla ya da flaşla silahını bırakanlar
var alarm := -1.0           # ilk girişten beri geçen süre, -1 henüz girilmedi
var _alarm_say := 0
var rehine_yarali := 0
var _kapilar := []
var engel: Engel            # katı cisimler: StaticBody3D
var gozalti: Gozalti
var ikmal: Ikmal
var dovus: Dovus
var _harf_no := 0
var halk: Halk
var gelisme: Gelisme
var havaya: Havaya          # uyarı ateşi
var duzen: Duzen            # sıra, içeri giriş ve kendiliğinden atış
var grup := ""              # birlikte yönetilen birlikler: "", cevik, polis, kutu
var kutu := []              # kareyle seçilen ekiplerin numaraları
var bicak: Bicak            # kavgada bıçak çeken kişi
var kusatma: Kusatma = null  # bina görevlerinde dış evre
var elebasi_al := 0
var takviye := 0
var mizac := ""             # kalabalığın huyu: "", otur, gezgin
var son_patlama := -99.0
var son_patlama_yer := Vector2.ZERO
var son_patlama_r := 22.0      # sivillerin ürktüğü uzaklık
var _gezgin := 14.0


# --- Kurulum -----------------------------------------------------------------

func _notification(ne: int) -> void:
	if ne == NOTIFICATION_PREDELETE and konvoy != null: konvoy.birak()

func kur_ihbar(r: Dictionary) -> void:
	satir = r
	q = Oyun.ihbar(r)
	tur = q.kind
	if q.has("sokak"):
		tur = "street"
		sokak = Sokak.new(self, q)
	if q.has("savun"):
		tur = "savun"
		savunma = Savunma.new(self, q)
	if q.has("konvoy") or q.has("miting") or q.has("harekat") or q.has("dag") or q.has("karayel"):
		tur = "konvoy"
		konvoy = Karayel.new(self) if q.has("karayel") else Dag.new(self) if q.has("dag") else Miting.new(self) if q.has("miting") else Harekat.new(self, q.harekat) if q.has("harekat") else Konvoy.new(self, q.konvoy)
	mekan = "" if konvoy != null and not konvoy is Miting else Mekan.sec(self)
	if tur == "fire":
		yangin = Yangin.new(self)
		tahliye = Tahliye.new(self)      # yaralı itfaiyeciyi arkadaşları ambulansa taşır
	var orman: bool = yangin != null and yangin.orman
	if orman: mekan = "orman"
	_alp = q.district == 2 and tur in ["search", "crash", "fire"] or mekan == "yayla" or orman
	if q.get("building", false): tur = "bina"
	_yardimcilar()
	if SahaKarari.gerekli(tur): karar = SahaKarari.new(self)
	_dunya(q.district, q.get("night", false))
	limit = q.get("hazirlik", 45) + 150.0 if tur == "guard" else 220.0 if tur == "search" else (130.0 if tur == "armed" else (120.0 if tur in ["fight", "fire"] else 100.0))
	if Oyun.buyuk(q) or q.has("dagilim"): limit = q.seconds * 2.0
	if konvoy != null: limit = 150.0
	if q.has("dagilim"): joh = Joh.new(self, r.get("paket", Oyun.k.get("joh_paket", "dengeli")))
	_olay_kur()
	_trafik()
	hedef = _hedef_sure()
	if tur != "savun": _mizac_sec()
	if tur == "bina":
		kusatma = Kusatma.new(self)
		kusatma.kur()
		baskin = Baskin.new(self)
		tahliye = Tahliye.new(self)
		kapi = KapiKarari.new(self)
		hedef += 35
	if konvoy == null: halk.kur()
	gelisme.kur()
	bicak.kur()
	if tur == "armed": taktik.kordon_kur()
	_oneri = r.birim.duplicate()
	for i in r.birim.size(): _arac_gonder(r.birim[i], i, r.gecen >= Oyun.YOL_SURESI)
	if konvoy != null: konvoy.kur()
	if r.gecen > Oyun.YOL_SURESI and not Oyun.emirsiz(r) and not tur in ["armed", "savun", "konvoy"]:
		# Uzaktan ilerleme sahaya taşınır.
		var f := clampf((r.gecen - 7.0) / (Oyun.sure(r) - 7.0), 0, .8)
		for i in int(kisiler.size() * f):
			kisiler.pop_front()
			cozulen += 1
		for i in int(isaretler.size() * f): _bitir_isaret(isaretler[i])
	soyle("Tim bölgeye intikal ediyor." if konvoy is Harekat else "Miting başlıyor." if konvoy is Miting else "Konvoy yola çıktı." if konvoy != null else "Ekip yaklaşıyor." if Oyun.emir_ister(r) else "Ekip iniyor.")

func kur_op(i: int, filo: Array) -> void:
	op = i
	q = Oyun.veri.operasyon[i]
	tur = "op"
	mekan = Mekan.sec(self)
	_yardimcilar()
	_dunya(q.get("district", 0), q.get("night", false))
	for j in 2: _ekip_kur("shield" if j == 0 else "police", 5, Vector2(-3.4 + j * 6.8, 4))
	for j in filo.size(): _arac_gonder(filo[j], j, false)
	for j in q.jobs.size():
		var a: Array = q.jobs[j]
		isler.append({"no": j + 1, "dalga": a[0], "tur": a[1], "yer": a[2], "p": Vector2(a[3], a[4]), "limit": a[5], "bas": -1.0, "ilerleme": 0.0, "tamam": false, "hizli": false, "arac": null, "ekip": null})
	for n in q.waves: toplam += n
	bariyer_hak = 3
	halk.kur()
	bicak.kur()
	dalga = -1
	ara = 33.0 if q.get("alert", false) else 17.0   # konvoyun meydana dönüş süresini karşılar
	soyle("Ekiplerini mavi çizginin önüne yerleştir. İlk dalga yaklaşıyor.", 5)

func _yardimcilar() -> void:
	gozalti = Gozalti.new(self)
	ikmal = Ikmal.new(self)
	dovus = Dovus.new(self)
	halk = Halk.new(self)
	gelisme = Gelisme.new(self)
	bicak = Bicak.new(self)
	duzen = Duzen.new(self)
	havaya = Havaya.new(self)

## Aynı görev her seferinde başka bir kalabalıkla oynanır; büyük kalabalıkta elebaşları vardır.
func _mizac_sec() -> void:
	if tur == "fight" and noktalar.size() == 1 and noktalar[0].turlar == 1 and vip == null and q.count >= 5:
		var son: String = Oyun.k.get("mizac_son", "")
		mizac = ["", "", "otur", "gezgin"].filter(func(x): return x == "" or x != son).pick_random()
		if mizac == "otur" and not (q.count >= 12): mizac = "gezgin"
		Oyun.k.mizac_son = mizac
		if mizac == "otur":
			gerginlik = 34.0
			for i in kisiler.size():
				var a: Dictionary = kisiler[i]
				a.otur = true
				a.ev = noktalar[0].p + Vector2((i % 8 - 3.5) * 1.05, (i / 8) * 1.05 - 1.5)
				a.p = a.ev
	if tur in ["fight", "street"] and q.count >= 12:
		var l := kisiler.filter(func(a): return not a.gel)
		l.shuffle()
		for a in l.slice(0, mini(3, 1 + int(q.count) / 40)):
			a.elebasi = true
			a.erase("otur")
			a.can *= 1.5
			a.top = a.can

func lider_say() -> int: return kisiler.filter(func(a): return a.has("elebasi")).size()
func giris_metni() -> String: return {"otur": "Kalabalık yola oturdu. Zor kullanmadan, gözaltıyla ya da anonsla kaldır.", "gezgin": "Kalabalık yerinde durmuyor. Ekipleri ayırıp yolunu kes."}.get(mizac, "")

func _olay_kur() -> void:
	toplam = q.count
	var s: String = q.get("scenario", "")
	if q.get("building", false):
		tur = "bina"
		_kat_kur()
		return
	match tur:
		"street": sokak.kur()
		"savun": savunma.kur()
		"fight":
			var yer := []
			match s:
				"capital": yer = [["Meydan", 0, -3, 24], ["Batı kapısı", -31.75, 0, 20], ["Gar", 0, -54, 18], ["Pasaj", 31.75, -18, 16], ["Metro", -64.5, -36, 14], ["Stadyum", 64.5, 18, 16]]
				"coast": yer = [["Liman", 0, -3, 20], ["İskele", -31.75, 0, 18], ["Gümrük", 31.75, 0, 16], ["Hal", 0, -54, 16], ["Depo", -64.5, -36, 16], ["Çarşı", 64.5, 36, 16], ["Marina", -97.25, 18, 14], ["Tersane", 97.25, -18, 12]]
				"storm": yer = [["Meydan", 0, -3, 24], ["Metro", -31.75, 0, 14], ["Çarşı", 31.75, -18, 14], ["Gar", 0, -54, 12]]
				"harbor": yer = [["Liman", 0, -3, 18], ["İskele", -31.75, -18, 12], ["Antrepo", 64.5, 0, 12]]
				"stadium": yer = [["Kuzey tribünü", 0, -13, 18], ["Batı kapısı", -14, 0, 10], ["Doğu kapısı", 14, 0, 10]]
				"duo": yer = [["Sahil yolu", -31.75, -18, 6], ["Balık pazarı", 31.75, 18, 6]]
				"district": yer = [["Pazar", 0, -36, 14], ["Gar", -64.5, 18, 8], ["Köprü", 64.5, -18, 6]]
				"riot": yer = [["Meydan", 0, -3, 40], ["İskele", 97.25, 18, 30], ["Çarşı", -97.25, -54, 24], ["Gar", 31.75, -72, 28], ["Park", -31.75, 36, 22]]
				"escort": yer = [["Rıhtım", 31.75, 0, 6], ["Kültür merkezi", 64.5, 0, 8]]
				"derby":
					for i in q.stages.size(): yer.append([q.stages[i], [0, 64.5, -64.5, 0][i], [-2, 18, -18, -72][i], q.parts[i]])
				_: yer = [[q.goal, 0, 0, q.count]]
			var tur_sayi: int = {"storm": 3, "harbor": 4, "capital": 4, "coast": 5}.get(s, 1)
			for a in yer: noktalar.append({"ad": a[0], "p": Vector2(a[1], a[2]), "n": a[3], "tur": 0, "turlar": tur_sayi, "sonra": 0.0, "tamam": false})
			toplam = 0
			for n in noktalar: _toplan(n)
			if s == "escort": vip = {"p": Vector2(-6, 0), "tamam": false}
			gerginlik = clampf(52 + q.count * .1, 52, 68) - (12.0 if Oyun.yapildi("park") else 0.0)
		"armed":
			var parca: Array = q.get("parts", [q.count])
			for i in parca.size(): noktalar.append({"ad": q.stages[i] if q.has("stages") else q.goal, "p": Vector2([0, 16, -16, 0][i], -12), "n": parca[i], "tamam": false})
			taktik = Taktik.new(self)
			tahliye = Tahliye.new(self)
			taktik.esya()
			_silahli_kur()
			limit += 45.0 + 25.0 * parca.size()
		"crash":
			saglik = Saglik.new(self)
			kurtarma = Kurtarma.new(self)
			var parca: Array = q.get("parts", [q.count])
			for i in parca.size(): noktalar.append({"ad": q.stages[i] if q.has("stages") else q.goal, "p": Vector2([0, 31.75, -31.75, 0][i], [0, 0, 0, -36][i]), "n": parca[i], "tamam": false})
			_kaza_kur()
		"fire":
			var parca: Array = q.get("parts", [q.count])
			for i in parca.size(): noktalar.append({"ad": q.stages[i] if q.has("stages") else q.goal, "p": Vector2([0, 31.75][i], [0, -36][i]) if i else Vector2.ZERO, "n": parca[i], "tamam": false})
			kurtarma = Kurtarma.new(self)
			yangin.kur()
		"guard": _onlem_kur()
		"bomb":
			noktalar.append({"ad": q.goal, "p": Vector2(0, -3), "n": q.count, "tamam": false})
			for i in q.count:
				isaretler.append(_isaret(Vector2(i * 5.0 - (q.count - 1) * 2.5, -3)))
				isaretler[i].dugum = _dekor(_paket(paket_turu(), i), isaretler[i].p, .4 - i * .9)
		"search":
			var yerler := []
			for i in mini(q.count, 5):
				var a: Array = DAG_NOKTA[i] if _alp else [[-13, -10], [18, 0], [-31.75, 0], [0, -24], [31.75, -18]][i]
				yerler.append(Vector2(a[0], a[1]))
			tarama = Arama.new(self)
			tarama.kur(yerler)

## Bomba ihbarındaki nesne: 0 çanta, 1 koli, 2 kablolu düzenek.
func paket_turu() -> int:
	var a: String = q.name.to_lower()
	return 1 if "koli" in a else 2 if "düzenek" in a else 0

func _paket(tur_: int, i: int) -> ArrayMesh:
	var c := Modeller.Kurucu.new()
	match tur_:
		0:      # sırt çantası: gövde, ön göz, kapak, askılar
			var k := Color("2c3a2a")
			c.kutu(0, 0, 0, .78, .82, .46, k, .84)
			c.kutu(0, .8, 0, .62, .12, .4, k.lightened(.08), .7)
			c.kutu(0, .1, -.29, .56, .38, .16, k.lightened(.14), .9)
			c.kutu(0, .3, -.375, .4, .03, .02, Color("c9b458"))
			c.kutu(0, .9, 0, .26, .1, .06, Color("14181f"))
			for x in [-.24, .24]: c.kutu(x, .06, .27, .1, .7, .07, Color("14181f"))
			c.kutu(.27, .5, -.25, .1, .07, .05, Color("ff3b30"))
		1:      # koli: karton, bant, etiket
			var k := Color("a9793f") if i % 2 == 0 else Color("94693a")
			c.kutu(0, 0, 0, 1.0, .72, .8, k)
			c.kutu(0, .715, 0, .13, .02, .81, Color("d9c79a"))
			c.kutu(0, .3, -.405, .13, .42, .02, Color("d9c79a"))
			c.kutu(.28, .4, -.41, .28, .18, .02, Color("eef0ea"))
			c.kutu(-.3, .73, .1, .3, .1, .2, Color("23272e"))
			c.kutu(-.3, .83, .1, .06, .06, .06, Color("ff3b30"))
		_:      # düzenek: metal bidon kutusu, borular, kablolar, sayaç
			c.kutu(0, 0, 0, .95, .34, .6, Color("4a4f45"))
			for z in [-.16, 0.0, .16]: c.kutu(-.08, .34, z, .62, .14, .13, Color("b23a2c"))
			for x in [-.3, .14]: c.kutu(x, .33, 0, .05, .17, .5, Color("1c2026"))
			c.kutu(.34, .34, 0, .2, .2, .3, Color("23272e"))
			c.kutu(.34, .4, -.16, .15, .09, .02, Color("ff3b30"))
			c.kutu(.12, .5, .06, .4, .03, .03, Color("f2c230"))
			c.kutu(.12, .5, -.06, .4, .03, .03, Color("2f6fd6"))
	return c.bitir()

func _isaret(p: Vector2) -> Dictionary: return {"p": p, "il": 0.0, "tamam": false, "oda": -1, "cikis": false}

func _silahli_kur() -> void:
	var n: Dictionary = noktalar[asama_no]
	for i in n.n:
		var sp: int = i % OpYeri.SIPER.size()
		_kisi(n.p + OpYeri.SIPER[sp] + Vector2(0, -1.05), 26, asama_no, true).sip = sp
	for i in ceili(n.n / 2.0): isaretler.append(_isaret(n.p + Vector2((i % 3 - 1) * 1.1, -2 - (i / 3) * 1.4)))
	_merkez = n.p

func _bitir_isaret(s: Dictionary) -> void:
	s.tamam = true
	if s.get("dugum") != null:
		s.dugum.queue_free()
		s.dugum = null


# --- Müdahale sahneleri ------------------------------------------------------
# Kurala etki etmez; görevlinin gözaltı, sedye taşıma gibi işlerini gösterir.

## Yatışan ya da teslim olan kişi: gözaltına alınır veya uzaklaşır.
func _ayril(a: Dictionary) -> void:
	if sahne.size() > 60: return
	if taktik != null:
		sahne.append({"p": a.p, "yon": a.yon, "no": a.no, "ey": Modeller.KELEPCE, "yol": [], "hiz": 2.6, "sn": 300.0, "silah": true, "tut": false, "gor": _gor(a), "tks": true})
		return
	var x = null
	for y in herkes():
		if y[0].tutsak != null or y[0].gorev != null or y[0].get("kap") != null or y[0].get("tasir") != null or y[1].tip in ["medic", "fire", "rescue"] or y[0].p.distance_to(a.p) > (12.0 if a.silah else 5.5): continue
		if x == null or y[0].p.distance_to(a.p) < x.p.distance_to(a.p): x = y[0]
	var t := {"p": a.p, "yon": a.yon, "no": a.no, "ey": Modeller.KELEPCE, "yol": [], "hiz": 2.0, "sn": 90.0, "silah": a.silah, "tut": false, "gor": _gor(a)}
	if x != null and (a.silah or gozalti.hep or satir.yontem != "calm" or a.no % 3 == 0):
		_yanina(x, t, "gozalti")
	else:
		t.ey = Modeller.YURU
		var f: Vector2 = (a.p - _merkez).normalized() if a.p.distance_to(_merkez) > .5 else Vector2.RIGHT
		t.yol = [a.p + f.rotated(randf_range(-.5, .5)) * 15]
		t.hiz = 2.0 if satir.yontem == "calm" else 4.4
		t.sn = 5.0
	sahne.append(t)

## Suçüstü yakalanan kişi en yakın boş görevliye verilir.
func sahne_gozalti(a: Dictionary) -> void:
	var t := {"p": a.p, "yon": a.yon, "no": a.no, "ey": Modeller.KELEPCE, "yol": [], "hiz": 2.6, "sn": 90.0, "silah": a.silah, "tut": false, "gor": _gor(a), "kap": true}
	var b := herkes().filter(func(x): return x[0].tutsak == null and x[0].gorev == null and x[0].get("kap") == null and x[0].get("tasir") == null and not x[1].tip in ["medic", "fire", "rescue"])
	b.sort_custom(func(x, y): return x[0].p.distance_to(a.p) < y[0].p.distance_to(a.p))
	if not b.is_empty(): _yanina(b[0][0], t, "gozalti")
	else: t.sn = 5.0
	gozalti.alinan += 1
	sahne.append(t)

func _yanina(u: Dictionary, t: Dictionary, is_: String) -> void:
	var f: Vector2 = u.p - t.p
	u.tutsak = t
	u.is_ = is_
	u.mud = 2.0
	u.yol = [t.p + (f.normalized() if f.length() > .1 else Vector2.DOWN) * .75]
	t.tut = true

func _birak_tutsak(u: Dictionary) -> void:
	if u.tutsak != null:
		u.tutsak.tut = false
		if u.is_ == "gozalti": gozalti.yerinde(u.tutsak)
	u.tutsak = null
	u.mud = 0.0

func _sahneler(dt: float) -> void:
	for t in sahne:
		t.sn -= dt
		if t.ey == Modeller.YURU or t.get("sedye", false):
			var once: Vector2 = t.p
			_yuru(t, t.hiz, dt)
			if t.p != once and not t.has("bin"): engel.carp(t, once, dt)
		else: engel.dur(t, dt)
		if t.ey == Modeller.YURU and t.yol.is_empty() and (not t.has("arac") or not t.tut): t.sn = 0.0
		if t.sn <= 0: gozalti.vazgec(t)
	sahne = sahne.filter(func(t): return t.sn > 0)
	for e in ekipler:
		for u in e.u:
			if u.tutsak == null: continue
			var t: Dictionary = u.tutsak
			if u.yere or t.sn <= 0:
				_birak_tutsak(u)
				if not u.yere: u.yol = duzen.donus(u, e)
				continue
			if not u.yol.is_empty() and u.mud > 0: continue
			if u.mud > 0:
				u.mud -= dt
				u.yon = _yone(t.p - u.p)
				if u.mud > 0: continue
				# Çevre hâlâ hareketliyse görevli hatta döner, kişi yerinde bekler.
				if duzen.mesgul(e) or not t.get("kap", false) and kisiler.any(func(a): return a.p.distance_to(u.p) < 9):
					_birak_tutsak(u)
					u.yol = duzen.donus(u, e)
					continue
				if u.is_ == "gozalti":
					if not t.get("kap", false): gozalti.alinan += 1
					if gozalti.gotur(t):
						if not t.get("kap", false): t.sn = 30.0
						continue
					if gozalti.yersiz():      # araçlar dolu: diz çöküp bekler
						t.kap = true
						_birak_tutsak(u)
						u.yol = duzen.donus(u, e)
						continue
				var h: Vector2 = ambulans.p if u.is_ == "sedye" and ambulans != null else (e.kaynak.p if e.kaynak != null else e.p)
				t.yol = yol(t.p, yola_cek(h + Vector2(0, -2.6)))
				if u.is_ == "gozalti": t.ey = Modeller.YURU
				t.kelepce = u.is_ == "gozalti"
				t.sn = 9.0
			var ark: Vector2 = t.p + Vector2(sin(t.yon), cos(t.yon)) * (1.05 if u.is_ == "sedye" else .7)
			var uz: float = u.p.distance_to(ark)
			u.p = u.p.move_toward(ark, (t.hiz + 1.4 + maxf(0, uz - 1.6) * 2.0) * dt)
			if _govde_alan.has_point(u.p): _arac_disi(u, dt)      # gözaltını araca bindiren kapıda kalır
			u.yon = t.yon if uz < .9 else lerp_angle(u.yon, _yone(t.p - u.p), minf(1, dt * 8))
			u.hareket = not t.yol.is_empty()
			if t.yol.is_empty() and (not t.has("arac") or gozalti.bin(t, dt)): t.sn = 0.0

func _yone(f: Vector2) -> float: return atan2(-f.x, -f.y)

const AMB_DURAK := Vector2(2.5, 9.0)      # kazada ambulans yaralıların gerisinde durur

func _kaza_kur() -> void:
	var n: Dictionary = noktalar[asama_no]
	var yarali_ := []
	for i in n.n:
		yarali_.append(_isaret(n.p + Vector2([-1.6, 2.2, -3.2, 3.4][i % 4], [1.4, 1.0, .4, 2.0][i % 4]) + Vector2(0, i / 4 * 1.2)))
		isaretler.append(yarali_[i])
	var arabalar := []
	for i in 2:
		var c: Vector2 = n.p + Vector2(-1.5 + i * 3.6, -1.9)
		var aci := .66 - i * 1.6
		_arac_dekor(93 + i, c, aci)
		arabalar.append([c, aci])
		var on := Vector2(-sin(aci), -cos(aci))
		_tuten.append(c + on * 1.7)
		for x in [-.7, .7]: efekt.leke(c - on * 4.2 + on.orthogonal() * x, Vector2(.26, 6.0), aci, 9999, Color(.08, .09, .11, .55), true)
		efekt.leke(c + on * 1.2, Vector2(2.4, 2.0), 0, 9999, Color(.12, .13, .16, .5))
	kurtarma.sikistir(yarali_, arabalar)
	_merkez = n.p
	# Yaralı yüklü ambulans önce hastaneye gider; dönüşte yeni noktaya kendisi gelir.
	if ambulans != null and not (saglik != null and saglik.birim.any(func(b): return is_same(b.a, ambulans) and b.hal == "hastane")): _amb_git(n.p + AMB_DURAK)

func _kat_kur() -> void:
	noktalar.clear()
	var oda: Array = q.floors[asama_no]
	for i in 4:
		var p := Vector2(-6.8 if i % 2 == 0 else 6.8, -11.5 if i < 2 else -2.5)
		var ng: int = q.dagilim[asama_no][i] if q.has("dagilim") else q.guards
		var nr: int = q.rehine[asama_no][i] if q.has("rehine") else q.perRoom
		noktalar.append({"ad": oda[i], "p": p, "n": ng, "tamam": false, "acik": false, "bilinen": not q.has("dagilim") or plan.has("dron"), "kesif": 0.0, "sersem": 0.0, "rehine": nr, "duvar": false, "goz": false})
		for j in ng: _kisi(p + Vector2((j - (ng - 1) / 2.0) * 2.2, -1.5), 21 if joh != null else 15, i, true)
		for j in nr:
			var s := _isaret(p + Vector2(signf(p.x) * 3.0, .4 + j * .9))
			s.oda = i
			isaretler.append(s)
	_merkez = Vector2(0, -7)
	alarm = -1.0
	_alarm_say = 0
	toplam = 0
	if q.has("dagilim"): for k in q.dagilim: for x in k: toplam += x
	else: toplam = q.guards * 4 * q.floors.size()
	if joh != null: joh.kat()
	_kapi_kur()

func _kisi(p: Vector2, can: float, nokta: int, silahli := false) -> Dictionary:
	if tur != "bina": p = engel.bosalt(p)
	var a := {"p": p, "ev": p, "can": can, "top": can, "nokta": nokta, "silah": silahli, "it": 0.0, "bek": randf_range(1.5, 4.5), "no": randi() % 1000, "gel": false, "git": 0.0, "yon": 0.0,
		"yol": [], "h": 1.0, "blok": 0.0, "gecikme": 0.0, "et": "", "et_sn": 0.0, "itme": Vector2.ZERO, "taraf": 0, "pol": null, "pd": 99.0}
	kisiler.append(a)
	return a

func _toplan(n: Dictionary) -> void:
	n.tur += 1
	n.sonra = 0.0
	var i := 0
	for m in noktalar.size(): if is_same(noktalar[m], n): i = m
	var uzak: bool = n.tur > 1
	var aci: float = ((i + n.tur) % 4) * TAU / 4
	for j in n.n:
		var s := 1.0 if j % 2 else -1.0
		var p: Vector2 = n.p + Vector2(s * (1.26 + (j / 2 % 3) * .82), (j / 6 - (n.n - 1) / 6 / 2.0) * .92)
		var can := 36.0 if noktalar.size() == 1 and n.n >= 12 else (30.0 if noktalar.size() == 1 else (27.0 if n.n > 16 else 23.0))
		var a := _kisi(p, can, i)
		a.taraf = int(s)
		if uzak:
			a.p = engel.bosalt(yola_cek(a.p + Vector2.from_angle(aci) * (13 + n.tur * 1.7)))      # sokaktan gelirler, binanın içinden değil
			a.gel = true
	toplam += n.n

func _hedef_sure() -> float:
	if tur == "bina": return q.floors.size() * 60.0
	if tur == "street": return sokak.hedef_sure()
	if tur == "savun": return savunma.hazirlik + savunma.say() * 70.0
	if tur == "guard": return q.get("hazirlik", 45) + 80.0
	if tur == "bomb": return 45.0 + q.count * 24
	var parca: int = q.parts.size() if q.has("parts") else 1
	if tur == "konvoy": return 75.0
	if tur == "fire": return roundf(limit * .6)
	if tur == "fight":
		if noktalar.size() > 1: return roundf(limit * (.5 if noktalar[0].turlar > 1 else .35))
		return roundf(30 + q.count * .9)
	if tur == "armed": return roundf(parca * 60 + q.count * 1.6)
	if tur == "search": return roundf(50 + mini(q.count, 5) * 16)
	return roundf(parca * 32 + q.count * 1.5)


# --- Dünya -------------------------------------------------------------------

var ayak_izi := []   # mekân yapılarının yere oturduğu dikdörtgenler

var gunes: DirectionalLight3D
var kar_ := false
func _dunya(bolge: int, gece: bool) -> void:
	for x in CADDE.size():
		for z in range(-8, 8): _astar.add_point(x * 100 + z + 50, Vector2(CADDE[x], z * 18))
	for x in CADDE.size():
		for z in range(-8, 8):
			if z < 7: _astar.connect_points(x * 100 + z + 50, x * 100 + z + 51)
			if x < CADDE.size() - 1: _astar.connect_points(x * 100 + z + 50, (x + 1) * 100 + z + 50)
	engel = Engel.new()
	add_child(engel)
	var kar := bolge == 2 and not (yangin != null and yangin.orman)
	_gece = gece
	kar_ = kar
	Modeller.gokyuzu(gece, kar)
	efekt = Efekt.new()
	add_child(efekt)
	efekt.kur(gece, kar)
	var ortam := WorldEnvironment.new()
	var e := Environment.new()
	# Arka plan · gök, ufuk, yer ışığı · ortam gücü · güneş yönü, rengi, gücü · pozlama
	var h: Array = ["141a2c", "5468a0", "424c6c", "403d4a", .82, -47, -42, "b9c8f5", .6, 1.05]
	if kar: h = ["2a3557", "5470bd", "56689c", "4d5674", .85, -44, -42, "b4c8ff", .55, 1.1] if gece else ["c9d7e2", "8fb0d6", "c9d5e2", "9fb0c4", .62, -40, -48, "ffedd2", .95, .95]
	elif not gece:    # günün rastgele bir saati: sabah, ikindi, gün batımı, kapalı, öğle
		h = [["b9cad6", "7fa6d8", "c3cbd2", "8a8070", .78, -46, -42, "ffe2b4", 1.6, 1.05], ["cfc4b8", "8196cf", "cfbfb4", "8d7a68", .74, -32, -62, "ffcf92", 1.75, 1.05],
			["d9b8a2", "8a86cc", "d8b0a0", "84685c", .8, -26, 48, "ffb477", 1.7, 1.05], ["aeb7bd", "b4c4d4", "c0c8ce", "7d7c78", 1.05, -62, -20, "f0f0ee", .7, 1.08],
			["a9cbe2", "6f9fe0", "bccbd8", "8c8474", .76, -60, 25, "fff0d2", 1.75, 1.0]].pick_random()
	if gece and yangin != null and yangin.orman:    # gece ormanında ağaçlar ve yol seçilsin
		h[4] = 1.1
		h[8] = .85
		h[9] = 1.2
	# VIP otoban yolculuğu her seferinde aynı ışıkta: gün batımına yakın, uzun gölgeli, uzakta hafif pus.
	var aksam: bool = _yolda() and konvoy.uzun and konvoy.harita == "otoban" and not gece and not kar
	if aksam:
		h = ["d6b9a6", "7f8cc4", "d6ae96", "7c655a", .76, -19, 56, "ffb676", 1.75, 1.04]
		e.fog_enabled = true
		e.fog_mode = Environment.FOG_MODE_DEPTH
		e.fog_depth_begin = 60.0
		e.fog_depth_end = 420.0
		e.fog_light_color = Color("cdb3a6")
		e.fog_density = .5
		e.fog_sky_affect = 0.0
	e.background_color = Color(h[0])
	Isik.ortam(e, Color(h[1]), Color(h[2]), Color(h[3]), h[4], gece)
	Isik.ton(e, gece, Oyun.kal(), h[9])
	ortam.environment = e
	add_child(ortam)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(h[5], h[6], 0)
	g.light_color = Color(h[7])
	g.light_energy = h[8]
	g.shadow_blur = 1.0
	g.shadow_enabled = true
	g.directional_shadow_max_distance = 130
	g.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	gunes = g
	Doga.islat(1.0 if gece and not kar and tur != "bina" else 0.0)
	add_child(g)
	var b := Modeller.Kurucu.new()
	if sokak != null:
		sokak.zemin(b)
		if sokak.o.tema == "liman": Mekan._su(self, Vector2(90, -30), Vector2(131, 330), gece, -.03, true)
	elif savunma != null: savunma.zemin(b, kar)
	elif konvoy is Harekat: konvoy.zemin(b)
	elif _yolda():
		Yol.zemin(self, b, konvoy.harita)
		Yol.donati(self, b, konvoy.harita)
	elif yangin != null and yangin.orman: yangin.zemin(b)
	elif _alp:
		b.kutu(0, -.2, -30, 320, .2, 320, Color("c3ced6"))
		b.kutu(0, 0, 4, 12, .03, 12, Doga.renk("6d7680", Doga.ASFALT))
		b.kutu(-1.6, .03, 4, .7, .02, 5, Color("ffd257"))
		b.kutu(1.6, .03, 4, .7, .02, 5, Color("ffd257"))
		b.kutu(0, .03, 4, 3, .02, .7, Color("ffd257"))
	else:
		var yol := Doga.renk("76787a", Doga.ASFALT) if not kar else Doga.renk("8b969e", Doga.ASFALT)
		b.kutu(0, -.2, -10, 250, .2, 320, yol)
		var serit := Doga.renk("d8d7cd", Doga.BOYA)
		for x in CADDE:
			for z in range(-140, 126, 5): if absf(x) > 1 or absf(z) > 24: b.kutu(x, 0, z, .16, .02, 2.2, serit)
		for z in range(-8, 8):
			for x in range(-118, 119, 6): if absf(x) > 26 or absf(z * 18) > 24: b.kutu(x, 0, z * 18, 2.4, .02, .16, serit)
		# Kenar çizgileri ve meydana varan şeritlerde ok, dur çizgisi
		for x in CADDE:
			for s in [-1, 1]:
				for z in range(-8, 7): if absf(x) > 1 or absf(z * 18 + 9) > 24: b.kutu(x + s * 3.0, 0, z * 18 + 9, .1, .018, 8.6, serit)
		for z in [-31, 31]:
			for x in [1.5, 4.5]: Doga.ok(b, x * signf(z), z, signf(z))
			b.kutu(3.0 * signf(z), 0, z - signf(z) * 4.4, 5.6, .02, .34, serit)
			for i in 10: b.kutu(-5.4 + i * 1.2, 0, z - signf(z) * 6.0, .62, .022, 1.9, serit)
		if tur != "bina": Mekan.zemin(b, mekan, bolge, op < 0)
		# Kaldırımlar ve yaya geçitleri
		for xi in CADDE.size() - 1:
			for z in range(-8, 7):
				var x0: float = CADDE[xi]
				var m := Vector2((x0 + CADDE[xi + 1]) / 2, z * 18 + 9)
				if absf(m.x) < 20 and absf(m.y) < 24 or tur != "bina" and Mekan.deniz(mekan) and m.y < -20: continue
				var en: float = CADDE[xi + 1] - x0 - 12.0
				b.kutu(m.x, 0, m.y, en, .1, 9.0, Doga.renk("a39c91" if not kar else "cfdbe3", Doga.KILIT))
				b.kutu(m.x, 0, m.y, en + .24, .085, 9.24, Color("b9b7b0"))
				# Yol kenarında çim şeridi; park bloklarında bütün ada çimdir.
				var c := (xi * 7 + z * 5 + 40) % 7
				if Mekan.ada(mekan, m) != "": c = 3 if Mekan.ada(mekan, m) == "park" else 1
				if c == 3 or c == 6:
					b.kutu(m.x, .02, m.y, en - 1.2, .11, 7.8, Doga.renk("6a7a42", Doga.CIM))
					b.kutu(m.x, .03, m.y, en - 1.2, .115, 1.5, Doga.renk("a89d86", Doga.PARKE))
				else: for s in [-1, 1]: b.kutu(m.x, .02, m.y + s * 3.8, en - 2.6, .11, .95, Doga.renk("66753f", Doga.CIM))
				for s in [-1, 1]:
					if absf(m.x + s * (en / 2 + 1.2)) < 100: for i in 5: b.kutu(m.x + s * (en / 2 + 1.6), 0, m.y - 2.4 + i * 1.2, 1.8, .024, .6, serit)
		if op >= 0 or tur == "op":
			for i in 24: for j in 2: b.kutu(-5.75 + i * .5, .02, CIZGI + j * .5, .5, .02, .5, Color("2790f0") if (i + j) % 2 else Color.WHITE)
			for s in [-1, 1]: for i in 24: b.kutu(s * 31.75 - 5.75 + i * .5, .02, CIZGI, .5, .02, .5, Color("2790f0") if i % 2 else Color.WHITE)
	var yer := MeshInstance3D.new()
	yer.mesh = Yol.buk(konvoy, b.bitir()) if _yolda() else b.bitir()
	yer.set_surface_override_material(0, Doga.zemin_mat(kar))
	yer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(yer)
	var liste := {}
	var ekle := func(m: Mesh, p: Vector2, aci: float, olcek: Vector3):
		if not liste.has(m): liste[m] = []
		liste[m].append(Transform3D(Basis(Vector3.UP, aci).scaled(olcek), Vector3(p.x, 0, p.y)))
	var yuksek := func(m: Mesh, p: Vector2, y: float):
		if not liste.has(m): liste[m] = []
		liste[m].append(Transform3D(Basis(), Vector3(p.x, y, p.y)))
	var rs := RandomNumberGenerator.new()
	rs.seed = 47 + bolge
	if sokak != null: sokak.binalar(ekle, gece)
	elif savunma != null: savunma.binalar(ekle, gece, kar)
	elif konvoy is Harekat: konvoy.manzara(ekle, gece)
	elif _yolda(): Yol.manzara(ekle, rs, konvoy.harita, gece, konvoy)
	elif yangin != null and yangin.orman: yangin.manzara(ekle, rs, gece)
	elif _alp:
		for i in 190:
			var p := Vector2(rs.randf_range(-105, 105), rs.randf_range(-130, 50))
			var yakin := p.length() < 11 or (absf(p.x) < 11.5 and p.y > 0)
			for a in DAG_NOKTA: if p.distance_to(Vector2(a[0], a[1])) < 5: yakin = true
			if yakin: continue
			if i % 4 == 0 and absf(p.x) > 16:
				var o := rs.randf_range(4, 9)
				ekle.call(Modeller.dag(), p, rs.randf() * TAU, Vector3(o, o, o))
			elif i % 9 == 1: ekle.call(Sehir.kaya(), p, rs.randf() * TAU, Vector3.ONE * rs.randf_range(.8, 1.9))
			else: ekle.call(Modeller.agac(true), p, 0, Vector3.ONE * rs.randf_range(.8, 1.5))
		for a in [[-17, 14, .5], [18, 17, -.4], [24, 4, -1.2], [-26, -2, 1.1]]: ekle.call(Sehir.koyevi(absi(a[0]), gece), Vector2(a[0], a[1]), a[2], Vector3.ONE)
		for i in 7: ekle.call(Sehir.cit(), Vector2(-13.2, 6 + i * 3), PI / 2, Vector3.ONE)
	else:
		for xi in CADDE.size() - 1:
			for z in range(-8, 7):
				var x0: float = CADDE[xi]
				var en: float = CADDE[xi + 1] - x0
				var m := Vector2(x0 + en / 2, z * 18 + 9)
				if absf(m.x) < 20 and absf(m.y) < 24 or tur != "bina" and Mekan.bos_ada(mekan, m): continue
				var c := (xi * 7 + z * 5 + 40) % 7
				var doku := Mekan.ada(mekan, m)
				if doku == "park": c = 3
				elif doku != "" and (c == 3 or c == 6): c = 1
				var uzak := absf(m.x) > 40 or m.y < -34 or m.y > 34
				if c == 3 or c == 6:
					for i in 7: if c == 6 or i != 5: ekle.call(Modeller.agac(true) if kar else Doga.agac(i + z, uzak), m + Vector2(-8.4 + i * 2.8, (2.4 if i % 2 else -2.4) + rs.randf_range(-.5, .5)), rs.randf() * TAU, Vector3.ONE * rs.randf_range(1.0, 1.45))
					if not kar: for i in 6: for s in [-1, 1]: ekle.call(Doga.cali(i + s, uzak), m + Vector2(-7.6 + i * 3.04, s * 3.75), PI if i % 2 else 0.0, Vector3.ONE)
					for i in 2: ekle.call(Sehir.bank(), m + Vector2(-2.8 + i * 5.6 * (1.0 if c == 6 else .5), 2.3), 0, Vector3.ONE)
					ekle.call(Sehir.durak(), m + Vector2(6, 1.9 if c == 3 else -1.9), 0.0 if c == 3 else PI, Vector3.ONE)
				elif doku == "konteyner" or doku == "" and bolge == 1 and c % 2 == 0:
					if c == 0 and absf(m.x) > 40: ekle.call(Sehir.vinc(), m, 0, Vector3.ONE)
					else:
						for i in 3:
							var ks := Modeller.konteyner(i + c)
							for y in 1 + (i + c + absi(z)) % 3: yuksek.call(ks, m + Vector2(-6.4 + i * 6.4, 0), y * 2.24)
				elif doku == "depo" or doku == "" and bolge == 1: for i in 2: ekle.call(Sehir.depo(c + i + absi(z)), m + Vector2(-5 + i * 10, 0), 0, Vector3.ONE)
				elif doku == "koy" or kar and c != 5: for i in 2: ekle.call(Sehir.koyevi(c + i + absi(z), gece), m + Vector2(-4.9 + i * 9.8, 0), 0, Vector3.ONE)
				else:
					for i in 2:
						var uz := absf(m.x) > 50 or m.y < -58 or m.y > 40
						ekle.call(Sehir.bina(xi * 5 + z * 3 + i * 3 + 40, gece, kar, false, uz), m + Vector2(-4.9 + i * 9.8, 0), 0, Vector3.ONE)
						if not uz: halk.bina(xi * 5 + z * 3 + i * 3 + 40, m + Vector2(-4.9 + i * 9.8, 0), 0.0, false)
				# Kaldırım eşyası ve park etmiş araçlar
				if c != 3 and c != 6:
					for s in [-1, 1]:
						for i in 5:
							var yp := m + Vector2(-6.8 + i * 3.4, s * 3.8)
							if (i + c) % 3 == 0: ekle.call(Modeller.agac(true) if kar else Doga.agac(i + xi, uzak), yp, rs.randf() * TAU, Vector3.ONE * rs.randf_range(.85, 1.15))
							elif not kar and (i * 2 + c + s) % 5: ekle.call(Doga.cali(i, uzak), yp, 0, Vector3(1, rs.randf_range(.85, 1.15), .9))
				for s in [-1, 1]:
					var l := m + Vector2(s * 9.7, 2.7 * s)
					ekle.call(Sehir.lamba(gece), l, 0.0 if s > 0 else PI, Vector3.ONE)
					if gece: ekle.call(Sehir.lamba_havuzu(), l + Vector2(0, s * 1.2), 0, Vector3.ONE)
				if c == 3 or c == 6: pass
				elif (xi + z) % 2 == 0: ekle.call(Sehir.cop(), m + Vector2(0, 1.8), PI / 2, Vector3.ONE)
				else: ekle.call(Sehir.saksi(), m + Vector2(0, 2.2), 0, Vector3.ONE)
				if op < 0 and not (mekan == "meydan" and m.y > -30 and m.y < 0 and absf(m.x) < 20): for i in 3:
					if (c + i + absi(z)) % 3 != 1: ekle.call(Doga.trafikte(c * 3 + i * 5 + absi(z), uzak), m + Vector2(-6.5 + i * 6.3, 5.75), PI / 2, Vector3.ONE)
		for s in [-1, 1]:
			for z in [-5.3, 5.3]:
				if tur == "bina" or mekan in OpYeri.VERI or mekan in ["rihtim", "konteyner", "sanayi", "kavsak", "benzinlik", "koy", "sahne"] or z < 0 and mekan in ["park", "mahalle"]: continue
				for i in 3: ekle.call(Modeller.agac(true) if kar else Doga.agac(i + int(z) + s), Vector2(s * (13 + i * 4.3), z), i * 2.0 + z, Vector3.ONE * (.85 if kar else .8 + .08 * i))
				if not kar: for i in 4: ekle.call(Doga.cali(i), Vector2(s * (12.9 + i * 3.0), z + .1), 0, Vector3(1, .8, .85))
			if mekan in ["meydan", "carsi", "gar", "stadyum", "avm"]: for i in 2: ekle.call(Sehir.bank(), Vector2(s * (15.2 + i * 4.3), -3.9), 0, Vector3.ONE)
			for z in [-22, 22]:
				if z < 0 and Mekan.deniz(mekan): continue
				ekle.call(Sehir.lamba(gece), Vector2(s * 24.6, z), 0.0 if z < 0 else PI, Vector3.ONE)
				if gece: ekle.call(Sehir.lamba_havuzu(), Vector2(s * 24.6, z - signf(z) * 1.2), 0, Vector3.ONE)
				if tur != "bina": ekle.call(Doga.isik_direk(), Vector2(s * 7.2, z * 1.12), 0.0 if s < 0 else PI, Vector3.ONE)
	if sokak == null and savunma == null and tur != "bina" and not _yolda(): Mekan.kur(self, mekan, ekle, tur != "guard", gece, kar)
	_serp(liste)
	engel.liste("Cevre", liste)
	engel.izler("Mekan", ayak_izi)
	Doga.dip(liste, ayak_izi, Rect2(-40, -152, 80, 212) if sokak != null else Rect2(-64, -72, 128, 128), kar)
	_coklu("kopek", Modeller.kopek(), 12)
	var sb := Modeller.Kurucu.new()
	sb.kutu(0, .5, 0, .66, .08, 2.1, Color("ffb02e"))
	sb.kutu(0, .58, .1, .6, .1, 1.7, Color("f4f7fb"))
	for x in [-1, 1]: for z in [-.8, .8]: sb.kutu(x * .26, 0, z, .07, .5, .07, Color("5d6f80"))
	_coklu("sedye", sb.bitir(), 8)
	_isik = Node3D.new()
	add_child(_isik)

## Çevre bölge bölge toplanır; kadraj dışındaki bölge hiç çizilmez. Bölgede çok tekrarlanan ağ çoklu çizilir,
## az tekrarlananlar malzemesine göre tek ağda birleşir: telefonda çizim çağrısı azalır.
const TEKRAR := 4
func _serp(liste: Dictionary) -> void:
	var dunya := [Modeller.malzeme(0), Modeller.malzeme(1), Modeller.malzeme(2), Doga.yaprak_mat()]     # yalnız dünya konumuna bakan malzemeler
	var kovalar := {}
	for m: Mesh in liste:
		var bol := {}
		var birlesir: bool = m is ArrayMesh
		if birlesir: for y in m.get_surface_count(): birlesir = birlesir and m.surface_get_material(y) in dunya
		# Az sayıdaki birleşmeyen parçayı (park eden araçlar) karelere bölmek yalnız çizim çağrısını artırır.
		var tek: bool = not birlesir and liste[m].size() < 12
		for t in liste[m]:
			var h := Vector2i.ZERO if tek else Vector2i(clampi(roundi(t.origin.x / 72.0), -1, 1), roundi((t.origin.z + 3.0) / 66.0))
			if not bol.has(h): bol[h] = []
			bol[h].append(t if m != Sehir.lamba_havuzu() else t.translated(Vector3(0, .12, 0)))
		var alcak: bool = m.get_aabb().size.y < .75
		for h in bol:
			var l: Array = bol[h]
			if birlesir and l.size() < TEKRAR:
				for y in m.get_surface_count():
					var no: int = dunya.find(m.surface_get_material(y))
					# Cam, ışık ve alçak parçalar gölge düşürmez, ayrı ağda durur.
					var k := [h, alcak or no in [1, 2], no]
					if not kovalar.has(k):
						kovalar[k] = [SurfaceTool.new(), PackedVector2Array()]
					var kv: Array = kovalar[k]
					for t: Transform3D in l:
						kv[0].append_from(m, y, t)
						if no == 3:
							var yer_ := PackedVector2Array()
							yer_.resize(m.surface_get_array_len(y))
							yer_.fill(Vector2(t.origin.x, t.origin.z))
							kv[1].append_array(yer_)
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = m
			mm.instance_count = l.size()
			for i in l.size(): mm.set_instance_transform(i, l[i])
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			if alcak: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
	var aglar := {}
	for k in kovalar:
		var d: Array = kovalar[k][0].commit_to_arrays()
		d[Mesh.ARRAY_TANGENT] = null
		if k[2] == 3: d[Mesh.ARRAY_TEX_UV2] = kovalar[k][1]
		var ka := [k[0], k[1]]
		if not aglar.has(ka): aglar[ka] = ArrayMesh.new()
		aglar[ka].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
		aglar[ka].surface_set_material(aglar[ka].get_surface_count() - 1, dunya[k[2]])
	for ka in aglar:
		var n := MeshInstance3D.new()
		n.mesh = aglar[ka]
		if ka[1]: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)

## Olay yüzünden kesilen trafik: çevre caddelerde kuyruk. Tek noktalı olaylarda, geliş yolu dışında kurulur.
func _trafik() -> void:
	if op >= 0 or konvoy != null or sokak != null or savunma != null or _alp or tur in ["search", "bina", "op"] or noktalar.size() > 1: return
	var liste := {}
	var rs := RandomNumberGenerator.new()
	rs.seed = q.get("count", 1) * 13 + q.district
	for c in [[0.0, -122, -31, .9], [-31.75, -100, 62, .62], [31.75, -100, 62, .62]]:
		for s in [-4.55, -1.55, 1.55, 4.55]:
			var gel: bool = s < 0 if c[0] <= 0 else s > 0      # meydana gelen yön sıkışık, giden yön seyrek
			var z: float = c[2] - rs.randf_range(0, 2)
			while z > c[1]:
				var no := rs.randi() % 16
				var boy := 6.2 if no >= 13 else 4.6
				z -= boy * .5
				var p := Vector2(c[0] + s + rs.randf_range(-.14, .14), z)
				if (taktik == null or c[0] != 0 and z < -32) and (not Mekan.deniz(mekan) or z > 24) and rs.randf() < (c[3] if gel else .2) and not noktalar.any(func(n): return n.p.distance_to(p) < 16) and not isaretler.any(func(n): return n.p.distance_to(p) < 12):
					var m := Doga.trafikte(no, absf(z) > 48)
					if not liste.has(m): liste[m] = []
					liste[m].append(Transform3D(Basis(Vector3.UP, (PI if s < 0 else 0.0) + rs.randf_range(-.03, .03)), Vector3(p.x, 0, p.y)))
				z -= boy * .5 + rs.randf_range(.7, 1.8)
	_serp(liste)
	engel.liste("Trafik", liste)

func bina_kur() -> void:
	var b := Modeller.Kurucu.new()
	b.izle = true
	Sehir.kat_plani(b, q.get("ic", "otel"), q.floors[asama_no], noktalar.map(func(n): return n.duvar))
	var n := MeshInstance3D.new()
	n.name = "Kat"
	n.mesh = b.bitir()
	if has_node("Kat"):
		get_node("Kat").free()
	add_child(n)
	n.name = "Kat"
	if kusatma != null: n.visible = not kusatma.dis
	kat_izi = b.iz
	kat_engel()

## Katın duvarları, eşyası ve kapalı kapıları. Yapı dışarıdan çevrilmişken katı cisim dış kabuktur.
var kat_izi := []
var _kat_yer := -1
func kat_engel() -> void:
	engel.sil("Kat")
	engel.sil("Kabuk")
	if kusatma != null and kusatma.dis: engel.kutu("Kabuk", Vector2(0, -7.2), Vector2(24, 18.4))
	else: engel.izler("Kat", kat_izi)
	for i in 4: _kapi_engel(i)
	if _kat_yer == asama_no or kusatma != null and kusatma.dis: return
	# Kimse eşyanın ya da duvarın içinde başlamaz.
	_kat_yer = asama_no
	for a in kisiler: if a.nokta >= 0: a.p = engel.bosalt(a.p, Engel.DUNYA, _oda_alan(a.nokta))
	for x in isaretler: if not x.tamam and x.oda >= 0: x.p = engel.bosalt(x.p, Engel.DUNYA, _oda_alan(x.oda))

func _oda_alan(i: int) -> Rect2: return Rect2(noktalar[i].p - Vector2(3.9, 4.0), Vector2(7.8, 8.0))

func _kapi_engel(i: int) -> void:
	engel.sil("Kapi%d" % i)
	if noktalar[i].get("acik_kapi", false) or kusatma != null and kusatma.dis: return
	engel.kutu("Kapi%d" % i, Vector2(signf(noktalar[i].p.x) * 2.45, noktalar[i].p.y), Vector2(.2, 3.0))

var _golge := {}            # kişi ağlarının gölge kopyası
var _tam := {}              # yakın kadrajın ayrıntılı ağları
var _mm_dugum := {}
var _uzak := false
var _kal := 1               # bu karedeki görüntü kademesi
var _kadraj := Rect2()      # ekranda görünen yer; boşsa ayıklama yok

## Kamera ne görüyorsa ona göre çizilir: uzakta sade ağ, kadraj dışındaki kişiye hiç çizim yok.
func _kadraj_olc() -> void:
	_kadraj = Rect2()
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	if c == null or DisplayServer.get_name() == "headless": return
	var e := get_viewport().get_visible_rect().size
	var o := c.global_position
	var piksel := 1.75 * get_viewport().get_texture().get_height() / (2.0 * tan(deg_to_rad(c.fov) * .5))
	var yer := Vector3.ZERO
	var tamam := true
	for k in [Vector2(0, 0), Vector2(e.x, 0), Vector2(0, e.y), e]:
		var d := c.project_ray_normal(k)
		if d.y > -.12:
			tamam = false
			break
		var q := o - d * (o.y / d.y)
		_kadraj = Rect2(Vector2(q.x, q.z), Vector2.ZERO) if _kadraj.size == Vector2.ZERO and k == Vector2.ZERO else _kadraj.expand(Vector2(q.x, q.z))
	# Pay: boy, uzun akşam gölgesi ve kameranın bir kare geriden gelmesi.
	_kadraj = _kadraj.grow(27.0 if yangin != null and yangin.orman else 7.0) if tamam else Rect2()
	var orta := o - c.project_ray_normal(e * .5) * (o.y / minf(-.12, c.project_ray_normal(e * .5).y)) if tamam else o
	var boy := piksel / maxf(1.0, o.distance_to(orta)) if tamam else 999.0
	var uz: bool = boy < [96.0, 66.0, 42.0][_kal] * (1.1 if _uzak else 1.0)
	if uz == _uzak: return
	_uzak = uz
	for ad in _tam: _sadele(ad)

## Uzakta tek sade ağ hem görünür hem gölge düşürür; yakında ayrıntılı ağ ile sade gölge ayrı yazılır.
func _sadele(ad: String) -> void:
	_mm[ad].mesh = _golge[ad].mesh if _uzak else _tam[ad]
	_mm_dugum[ad].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _uzak else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _gorunur(p: Vector2) -> bool: return not _kadraj.has_area() or _kadraj.has_point(p)

func _coklu(ad: String, m: Mesh, n: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = ad != "sedye"
	mm.mesh = m
	mm.instance_count = n
	for i in n: mm.set_instance_color(i, Color.WHITE)
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-900, -10, -900), Vector3(1800, 120, 1800))
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	add_child(i)
	_mm[ad] = mm
	if not (ad.begins_with("h:") or ad.begins_with("u_")): return
	# Kişilerin gölgesi sade kopyadan düşer; uzak kadrajda kendileri de sade çizilir.
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := MultiMesh.new()
	g.transform_format = MultiMesh.TRANSFORM_3D
	g.use_colors = true
	g.use_custom_data = true
	g.mesh = Modeller.figur(ad if ad.begins_with("h:") else ad.substr(2), true)
	g.instance_count = n
	g.custom_aabb = mm.custom_aabb
	g.visible_instance_count = 0
	var gi := MultiMeshInstance3D.new()
	gi.multimesh = g
	gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(gi)
	_golge[ad] = g
	_tam[ad] = m
	_mm_dugum[ad] = i
	_sadele(ad)

## Konvoy görevleri şehrin değil kendi yol haritasında geçer.
func _yolda() -> bool: return konvoy != null and not konvoy is Miting

func _dekor(m: Mesh, p: Vector2, aci: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = Vector3(p.x, 0, p.y)
	n.rotation.y = aci
	add_child(n)
	return n


func _dugum_yer(n: Node3D) -> Vector2: return Vector2(n.position.x, n.position.z)

func _arac_dekor(tip: int, p: Vector2, aci: float) -> MeshInstance3D:
	var n := Modeller.arac_dugum(tip)
	n.position = Vector3(p.x, 0, p.y)
	n.rotation.y = aci
	add_child(n)
	return n


# --- Yol ---------------------------------------------------------------------

func _acik(p: Vector2) -> bool: return absf(p.x) <= 26 and absf(p.y) <= 24
func _cadde(x: float) -> float:
	var y: float = CADDE[0]
	for a in CADDE: if absf(a - x) < absf(y - x): y = a
	return y
func yola_cek(p: Vector2) -> Vector2:
	if sokak != null: return sokak.cek(p)
	if savunma != null: return Savunma.cek(p)
	if _alp: return p.clamp(Vector2(-110, -130), Vector2(110, 50))
	if tur == "bina": return kusatma.cek(p) if kusatma != null else p.clamp(Vector2(-14.5, -15), Vector2(20, 22))
	p = p.clamp(Vector2(-103, -148), Vector2(103, 130))
	if _acik(p): return p
	var x := _cadde(p.x)
	var z := roundf(p.y / 18) * 18
	if absf(p.x - x) <= YARI - .5 or absf(p.y - z) <= YARI - .5: return p
	if absf(p.x - x) < absf(p.y - z): return Vector2(x + signf(p.x - x) * (YARI - .5), p.y)
	return Vector2(p.x, z + signf(p.y - z) * (YARI - .5))

func yol(a: Vector2, b: Vector2) -> Array:
	if tur == "bina": return _yol(a, b)
	var y := _yol(a, engel.bosalt(b))
	return y if savunma != null else engel.kacin(a, y)

## Bina ya da uzun duvarla kesilen sokak parçaları yol ağından çıkarılır.
var _ag_surum := -1
func _ag_yenile() -> void:
	if _ag_surum == engel.surum: return
	_ag_surum = engel.surum
	for x in CADDE.size():
		for z in range(-8, 8):
			var i := x * 100 + z + 50
			for j in ([i + 1] if z < 7 else []) + ([i + 100] if x < CADDE.size() - 1 else []):
				var on: bool = not engel.kapali(_astar.get_point_position(i), _astar.get_point_position(j))
				if on and not _astar.are_points_connected(i, j): _astar.connect_points(i, j)
				elif not on and _astar.are_points_connected(i, j): _astar.disconnect_points(i, j)

func _yol(a: Vector2, b: Vector2) -> Array:
	if tur == "bina":
		if kusatma == null: return _bina_yolu(a, b)
		var da := kusatma.disarida(a)
		var db := kusatma.disarida(b)
		if kusatma.dis or da and db: return kusatma.yol(a, b)
		if da: return kusatma.yol(a, Vector2(0, 5)) + _bina_yolu(Vector2(0, 5), b)
		if db: return _bina_yolu(a, Vector2(0, 5)) + kusatma.yol(Vector2(0, 5), b)
		return _bina_yolu(a, b)
	if sokak != null: return sokak.yol(a, b)
	if savunma != null: return _dolan(Savunma.cek(a), Savunma.cek(b), null, .55, false)
	# Dolanma ızgarası yalnız meydanın çevresini kaplar; dışındaki yollar cadde ağından gider,
	# yoksa uzaktaki hedefe düz yürünüp binaya takılınır.
	var icerde := IZGARA.has_point(a) and IZGARA.has_point(b)
	if _alp or (icerde and _acik(a) and _acik(b)):
		for x in araclar:
			if x.hava or not x.indi: continue
			var z := iz(x, .3)
			for i in 4: if Geometry2D.segment_intersects_segment(a, b, z[i], z[(i + 1) % 4]) != null: return _dolan(a, b, null, .55, false)
		if engel.keser(a, b): return _dolan(a, b, null, .55, false)
		return [b]
	_ag_yenile()
	var duz := not engel.kapali(a, b) and not engel.keser(a, b)
	if duz and absf(a.x - b.x) < 5 and absf(_cadde(a.x) - a.x) < YARI and absf(_cadde(b.x) - b.x) < YARI: return [b]
	if duz and absf(a.y - b.y) < 5 and absf(roundf(a.y / 18) * 18 - a.y) < YARI and absf(roundf(b.y / 18) * 18 - b.y) < YARI: return [b]
	var i := _astar.get_closest_point(a)
	var j := _astar.get_closest_point(b)
	var y: Array = Array(_astar.get_point_path(i, j))
	while y.size() > 1 and a.distance_to(y[1]) < y[0].distance_to(y[1]) and not engel.kapali(a, y[1]): y.pop_front()
	while y.size() > 1 and b.distance_to(y[-2]) < y[-1].distance_to(y[-2]) and not engel.kapali(b, y[-2]): y.pop_back()
	var kay := Vector2(clampf(b.x - _cadde(b.x), -4, 4), clampf(b.y - roundf(b.y / 18) * 18, -4, 4)) if not _acik(b) else Vector2.ZERO
	return y.map(func(p): return p + kay) + [b]

func oda_no(p: Vector2) -> int:
	if absf(p.x) > 11.3 or absf(p.x) < 2.4 or p.y > 2 or p.y < -16: return -1
	return (1 if p.x > 0 else 0) + (2 if p.y > -7 else 0)

## Bina çevresi dört parçadır: koridor, kapı önü ve iki yan. Odalar kapıdan, patlatılmışsa duvardan bağlanır.
func _bolge(p: Vector2) -> int: return 1 if p.y > 2 else (2 if p.x < -11.5 else (3 if p.x > 11.5 else 0))

func _oda_cikisi(i: int, disaridan := false) -> Array:
	var n: Dictionary = noktalar[i]
	var y := signf(n.p.x)
	if n.duvar and (not n.acik_kapi if n.has("acik_kapi") else true) or disaridan and n.duvar: return [Vector2(y * 9.8, n.p.y), Vector2(y * 12.6, n.p.y), 2 if y < 0 else 3]
	return [Vector2(y * 3.4, n.p.y), Vector2(y * 1.2, n.p.y), 0]

func _bina_yolu(a: Vector2, b: Vector2) -> Array:
	var u := oda_no(a)
	var w := oda_no(b)
	if u == w and (u >= 0 or _bolge(a) == _bolge(b)): return [b]
	var y := []
	var za := _bolge(a)
	var zb := _bolge(b)
	var son := []
	if u >= 0:
		var c := _oda_cikisi(u, zb > 1)
		y.append_array([c[0], c[1]])
		za = c[2]
	if w >= 0:
		var c := _oda_cikisi(w, za > 1)
		son = [c[1], c[0]]
		zb = c[2]
	if za != zb:
		if za > 1: y.append(Vector2(-13 if za == 2 else 13, 3.8))
		if za == 0 or zb == 0: y.append(Vector2(0, 2.8))
		if zb > 1: y.append(Vector2(-13 if zb == 2 else 13, 3.8))
	return y + son + [b]

func _yuru(a: Dictionary, hiz: float, dt: float) -> void:
	a.hareket = false
	var kalan := hiz * dt
	while kalan > 0 and not a.yol.is_empty():
		var f: Vector2 = a.yol[0] - a.p
		var d := f.length()
		if d > .01: a.yon = atan2(-f.x, -f.y)
		a.hareket = true
		if d <= kalan:
			a.p = a.yol.pop_front()
			kalan -= d
		else:
			a.p += f / d * kalan
			kalan = 0


## Yürüyen bir yeri izler (zırhlının yanı, TOMA'nın hattı): adımını o yerin hızına uydurur, varıp varıp durmaz.
func _izle(u: Dictionary, vmax: float, dt: float) -> void:
	var h: Vector2 = u.izle
	var hv: Vector2 = (h - u.get("iz_o", h)) / dt
	u.iz_o = h
	u.iz_v = u.get("iz_v", Vector2.ZERO).lerp(hv if hv.length() < 6 else Vector2.ZERO, minf(1, dt * 6))
	var f: Vector2 = h - u.p
	var d := f.length()
	var akan: bool = u.iz_v.length() > .15
	u.hareket = akan or d > (.07 if u.hareket else .45)
	if not u.hareket: return
	var v: Vector2 = u.iz_v + f * 1.7
	if not akan: v = f / maxf(d, .01) * clampf(d * 1.7, .6, vmax)
	u.p += (v.limit_length(vmax) * dt).limit_length(maxf(d, u.iz_v.length() * dt))
	u.yon = _yone(v) if d > 1.3 else u.get("iz_yon", 0.0)

## Görevliye izleyeceği yeri verir. Uzaktaysa önce yoldan yürür, yaklaşınca izlemeye geçer.
func izlet(u: Dictionary, h: Vector2, yon: float) -> void:
	u.izle = h
	u.iz_yon = yon
	var d: float = u.p.distance_to(h)
	if d < 2.2:
		if not u.yol.is_empty() and u.get("iz_yol", false): u.yol = []
		u.iz_yol = false
	elif u.yol.is_empty() and d > 3.6 or u.get("iz_yol", false) and not u.yol.is_empty() and u.yol[-1].distance_to(h) > 1.5:
		u.yol = yol(u.p, h)
		u.iz_yol = true

func izler(e: Dictionary, u: Dictionary) -> bool:
	return u.has("izle") and not u.has("nam") and u.yol.is_empty() and u.gorev == null and u.tutsak == null and u.get("kap") == null and (taktik != null or sokak != null and e.get("hatta", true) or konvoy is Harekat)

## Yerdeki araçların gövdesi: [merkez, ileri, yan, yarı boy, yarı en]. Kimse aracın içinden geçmez.
var _govde := []
var _govde_alan := Rect2()
func _govde_kur() -> void:
	_govde.clear()
	_govde_alan = Rect2()
	# Yoldaki ve hareket eden araç da katıdır; bina görevinde dışarıdakiler de.
	for a in araclar:
		if a.hava or a.tip == 7: continue
		var o := _olcu(a.tip)
		# Model, park hesabındaki ölçüden biraz büyüktür: gövde ona göre alınır.
		var yb := o.y * .5 + .3 + (.25 if a.tip != 40 else 0.0)
		var ye := o.x * .5 + .3 + (.12 if a.tip != 40 else 0.0)
		_govde.append([a.p, Vector2(-sin(a.ha), -cos(a.ha)), Vector2(cos(a.ha), -sin(a.ha)), yb, ye, Vector2(ye, yb).length_squared()])
		var yr: float = yb + 1.5
		var kt := Rect2(a.p - Vector2(yr, yr), Vector2(yr, yr) * 2)
		_govde_alan = kt if _govde.size() == 1 else _govde_alan.merge(kt)

## Gövdeye giren kişiyi en yakın kenara iter. Hedefi öbür yandaysa kenar boyunca kaydırıp dolaştırır.
## Uzun süre sıkışan kişi serbest bırakılır: olay hiçbir durumda kilitlenmez.
func _arac_disi(k: Dictionary, dt: float) -> void:
	var gider: bool = not k.yol.is_empty() if k.has("yere") else k.gel
	var girdi := false
	var kp: Vector2 = k.p
	for g in _govde:
		if kp.distance_squared_to(g[0]) > g[5] + 1.0: continue      # çoğu araç uzakta: hızlı eleme
		var d: Vector2 = k.p - g[0]
		var u := d.dot(g[1])
		var v := d.dot(g[2])
		var pu: float = g[3] - absf(u)
		var pv: float = g[4] - absf(v)
		if pu <= 0 or pv <= 0: continue
		girdi = true
		# Sıkışan yalnız yürürken geçer; duran kişi aracın içinde bırakılmaz.
		if gider and k.get("sik", 0.0) > 12: continue
		var yanda := pv <= pu
		var enc := 6.0 * dt        # derine giren kişi fırlatılmaz, yürür gibi çıkar
		k.p += g[2] * minf(pv, enc) * (1.0 if v >= 0 else -1.0) if yanda else g[1] * minf(pu, enc) * (1.0 if u >= 0 else -1.0)
		if not gider: continue
		var h: Vector2 = (k.yol[0] if k.has("yere") else k.ev) - g[0]
		var hu := h.dot(g[1])
		var hv := h.dot(g[2])
		if absf(hu) < g[3] and absf(hv) < g[4]:
			# Hedef gövdenin altında kaldı: en yakın yan kenar yeni hedef olur.
			var y: Vector2 = g[0] + g[1] * hu + g[2] * (g[4] + .1) * (1.0 if v >= 0 else -1.0)
			if k.has("yere"): k.yol[0] = y
			else: k.ev = y
		elif yanda and hv * v < 0: k.p -= g[1] * dt * 3.6
		elif not yanda and hu * u < 0: k.p += g[2] * dt * 3.6 * (1.0 if hv >= 0 else -1.0)
	if girdi and gider: k.sik = k.get("sik", 0.0) + dt
	elif not girdi: k.sik = maxf(0, k.get("sik", 0.0) - dt * .25) if k.get("sik", 0.0) <= 12 else 0.0


# --- Araç ve ekip ------------------------------------------------------------

## Köşeleri yumuşatılmış araç yolu.
func _yumusat(bas: Vector2, y: Array, r := 5.5) -> Array:
	var o := []
	var a := bas
	for i in y.size():
		var b: Vector2 = y[i]
		if i == y.size() - 1:
			o.append(b)
			break
		var c: Vector2 = y[i + 1]
		var k := minf(r, minf(a.distance_to(b), b.distance_to(c)) * .5)
		if k < .3 or absf((b - a).angle_to(c - b)) < .08:
			o.append(b)
			a = b
			continue
		var s := b + (a - b).normalized() * k
		var e := b + (c - b).normalized() * k
		for j in 7: o.append(s.lerp(b, j / 6.0).lerp(b.lerp(e, j / 6.0), j / 6.0))
		a = e
	return o

## Ağır araç dar yerde olduğu yerde dönmez: hedef arkadaysa kısa yolu geri geri gider,
## uzun yolda üç hamlede (ileri-yana, geri, ileri) döner. Yol atandıktan sonra çağrılır.
const GERI_HIZ := 3.6
func manevra(a: Dictionary) -> void:
	a.erase("manevra")
	if not a.tip in Oyun.ITFAIYE or a.yol.is_empty(): return
	var bas: float = a.get("bas", a.get("ha", 0.0))      # gövdenin baktığı yön
	var ileri := Vector2(-sin(bas), -cos(bas))
	# Yolun birkaç metre ilerisine bakar: ilk noktalar dibinde olabilir.
	var ilk: Vector2 = a.yol[-1] - a.p
	for q in a.yol:
		if a.p.distance_to(q) > 4.5:
			ilk = q - a.p
			break
	if ilk.length() < 1 or absf(ileri.angle_to(ilk)) < 1.9: return
	var boy := 0.0
	var once: Vector2 = a.p
	for q in a.yol:
		boy += once.distance_to(q)
		once = q
	var yan := ileri.orthogonal()
	if yan.dot(ilk) < 0: yan = -yan
	var y: Array = [a.p + ileri * 3.0 + yan * 1.6, a.p + ileri * 4.2 + yan * 3.2, a.p + ileri * .5 - yan * .4]
	# Kısa yol ya da dönecek yer yoksa (duvar, ağaç, araç) geri geri gider.
	var o := _olcu(a.tip)
	if boy <= 30 or y.any(func(q): return engel.arac_yuku(q, bas, o) > 0):
		a.manevra = {"yol": a.yol, "bas": 0, "son": a.yol.size()}
		return
	# Dönüşten sonra yolun geride kalan ilk noktasına uğramaz.
	var kalan: Array = a.yol.duplicate()
	while kalan.size() > 1 and a.p.distance_to(kalan[0]) < 5.5: kalan.pop_front()
	y.append_array(kalan)
	a.yol = y
	a.manevra = {"yol": y, "bas": 2, "son": 3}

## Araç sürüşü: kademeli hızlanır, viraja ve durağa göre önceden yavaşlar. İtfaiye ağırdır: yavaş kalkar,
## erken fren yapar, virajı ağır alır.
func _surus(a: Dictionary, vmax: float, dt: float) -> void:
	if a.yol.is_empty():
		a.hz = 0.0
		a.hareket = false
		return
	var agir: bool = a.tip in Oyun.ITFAIYE
	var kalkis := 3.8 if agir else 9.0
	var fren := 8.0 if agir else 22.0
	var viraj := 5.0 if agir else 9.0
	var m: Dictionary = a.manevra if a.has("manevra") and is_same(a.manevra.yol, a.yol) else {}
	var geri: bool = not m.is_empty() and m.bas <= 0 and m.son > 0
	var v := minf(vmax, GERI_HIZ) if geri else vmax
	var kal: float = a.p.distance_to(a.yol[0])
	var once: Vector2 = a.yol[0] - a.p
	for i in a.yol.size():
		var vk := .7
		if i < a.yol.size() - 1 and not (not m.is_empty() and (i == m.bas - 1 or i == m.son - 1)):      # vites değişiminde durur
			var f: Vector2 = a.yol[i + 1] - a.yol[i]
			var aci := absf(once.angle_to(f))
			vk = vmax if aci < .04 else clampf(sqrt(viraj * f.length() / aci), minf(3.0 if agir else 4.0, vmax), vmax)
			once = f
		v = minf(v, sqrt(vk * vk + fren * 1.4 * kal))
		if i == a.yol.size() - 1 or kal > 30: break
		kal += once.length()
	var hz: float = a.get("hz", 0.0)
	if vmax < .1:      # sırada öndekini bekliyor: fren yaparak durur
		a.hz = move_toward(hz, 0.0, fren * 1.8 * dt)
		if a.hz <= 0:
			a.hareket = false
			return
	else: a.hz = maxf(.7, move_toward(hz, v, (kalkis if v > hz else fren) * dt))
	a.geri = geri
	var n: int = a.yol.size()
	_yuru(a, a.hz, dt)
	if a.hareket:
		a.bas = wrapf(a.yon + (PI if geri else 0.0), -PI, PI)
		if a.yol.is_empty() and geri: a.ha = a.bas      # geri geri park eden burnunu çevirmez
	if not m.is_empty():
		var gecen: int = n - a.yol.size()
		m.bas -= gecen
		m.son -= gecen
		if gecen > 0 and (m.bas == 0 or m.son == 0): a.hz = 0.0

## Park yeri: araç türüne göre hedef bölge. Işık arabaları önde, ağır araçlar arkada, ambulans çıkışa yakın.
func _park_hedef(tip: int) -> Vector2:
	if taktik != null and not Oyun.veri.ekip[tip] in SALDIRI: return Vector2(18.5, 20)      # destek araçları geride durur
	if tip in [27, 21, 90]: return Vector2(8.5, 18)
	if yangin != null and yangin.fabrika and tip in Oyun.ITFAIYE: return Vector2(6.5, 8.5)
	if tip in Oyun.ITFAIYE: return Vector2(6.5, 11) if tur == "fire" else Vector2(21, 21)
	if tip == 24 and not tur in ["search", "crash", "fire"]: return Vector2(21, 21)
	if tip in [1, 17, 19, 20, 23, 37, 38, 39, 40]: return Vector2(8.5, 10.5)
	if tip in [2, 9, 12, 15, 16, 33, 34, 35, 41]: return Vector2(12.5, 11)
	if tip in [4, 11, 13, 29, 3, 31]: return Vector2(17, 17)
	return Vector2(6 if op < 0 else 8, 10.5)

func _olcu(tip: int) -> Vector2:
	if tip == 7: return Vector2(1.1, 2.3)
	if tip == 40 and sokak == null: return Vector2(6.8, 7.6)   # açık kanatlarıyla
	return Vector2(Modeller.ARAC[tip][1], Modeller.ARAC[tip][0]) if Modeller.ARAC.has(tip) else Vector2(2.2, 5)

## Aracın yerdeki izi. pay: her yandan bırakılan boşluk.
func _iz(p: Vector2, aci: float, o: Vector2, pay := 0.0) -> PackedVector2Array:
	var ileri := Vector2(-sin(aci), -cos(aci)) * (o.y * .5 + pay)
	var yan := Vector2(cos(aci), -sin(aci)) * (o.x * .5 + pay)
	return PackedVector2Array([p + ileri - yan, p + ileri + yan, p - ileri + yan, p - ileri - yan])

func iz(a: Dictionary, pay := 0.0) -> PackedVector2Array: return _iz(a.hp, a.ha, _olcu(a.tip), pay)

func _giris(p: Vector2, aci: float, L: float) -> Vector2: return p + Vector2(sin(aci), cos(aci)) * (L * .5 + 2.4)

func yer_uygun(tip: int, p: Vector2, aci: float, haric = null, siki := true) -> bool:
	if savunma != null: return savunma.yer_uygun(tip, p, aci, haric)
	var o := _olcu(tip)
	var z := _iz(p, aci, o, .25)
	for k in z:
		if tur == "bina":
			if k.y < 7 or k.y > 34 or absf(k.x) > 26: return false
		elif _alp:
			if k.y < 7.5 or k.y > 42 or absf(k.x) > 11.5: return false
		else:
			if absf(k.x) > 25.2 or absf(k.y) > 23.6 and absf(k.x) > 5.9 or k.y > 40 or k.y < -40: return false
			if absf(k.x) > 11.4 and absf(absf(k.y) - 5.3) < 1.3: return false
			if k.distance_to(Vector2(0, -2)) < 5.2 or taktik != null and k.y < 6: return false
		if op >= 0 and absf(k.x) < 5.2: return false
	if siki and not _alp and tur != "bina":
		for k in z: if absf(k.x) < 4.5 and k.y > 13.5: return false
	if siki and engel.arac_yuku(p, aci, o) >= 1: return false      # binanın, duvarın üstüne park edilmez
	var g := _giris(p, aci, o.y)
	for a in araclar:
		if a.hava or is_same(a, haric): continue
		# Orman yangınında büyük araçlar arasında daha geniş boşluk kalır.
		if not Geometry2D.intersect_polygons(z, iz(a, 1.1 if yangin != null and yangin.orman else .35)).is_empty(): return false
		if siki and (Geometry2D.is_point_in_polygon(g, iz(a, .8)) or Geometry2D.is_point_in_polygon(_giris(a.hp, a.ha, _olcu(a.tip).y), _iz(p, aci, o, .8))): return false
	return true

## En uygun boş yeri arar: [konum, açı].
func _yer_bul(tip: int, haric = null) -> Array:
	if savunma != null: return savunma.park(tip, haric)
	var h := _park_hedef(tip)
	if _alp: h = Vector2(4, 14)
	if tur == "bina": h = Vector2(h.x, 13)
	var en := [Vector2(3, 30), 0.0]
	var puan := 999.0
	for siki in [true, false]:
		for iy in 16:
			for ix in 25:
				for s in [-1, 1]:
					var p := Vector2(s * ix, 9.0 + iy)
					var d := p.distance_to(Vector2(s * h.x, h.y)) + (.01 if s < 0 else 0.0)
					if d >= puan: continue
					var aci: float = 0.0 if _alp or tur == "bina" else s * clampf((ix - 3) * .06, 0, .5)
					if not yer_uygun(tip, p, aci, haric, siki): continue
					puan = d
					en = [p, aci]
		if puan < 999: break
	return en

## Meydan ızgarası: park etmiş ve yer ayırmış araçlar kapalıdır.
func _izgara(haric, pay: float, arac: bool) -> AStarGrid2D:
	if _grid == null:
		_grid = AStarGrid2D.new()
		_grid.region = Rect2i(-27, -40, 55, 100) if savunma == null else Rect2i(-106, -120, 213, 204)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
	_grid.fill_solid_region(_grid.region, false)
	if savunma != null: Savunma.izgara(_grid, pay)
	elif not _alp and tur != "bina":
		_grid.fill_solid_region(Rect2i(-27, 24, 21, 36))
		_grid.fill_solid_region(Rect2i(7, 24, 21, 36))
		_grid.fill_solid_region(Rect2i(-27, -40, 21, 16))
		_grid.fill_solid_region(Rect2i(7, -40, 21, 16))
		if arac:
			for y in [-7, 4]:
				_grid.fill_solid_region(Rect2i(-24, y, 13, 3))
				_grid.fill_solid_region(Rect2i(12, y, 13, 3))
			_grid.fill_solid_region(Rect2i(-5, -6, 11, 9))
	for c in engel.hucreler(_grid.region, pay if arac else .5): _grid.set_point_solid(c, true)
	for a in araclar:
		if a.hava or is_same(a, haric) or not arac and not a.indi: continue
		var z := iz(a, pay)
		var k := Rect2(z[0], Vector2.ZERO)
		for q_ in z: k = k.expand(q_)
		for x in range(floori(k.position.x), ceili(k.end.x) + 1):
			for y in range(floori(k.position.y), ceili(k.end.y) + 1):
				var c := Vector2i(x, y)
				if _grid.is_in_boundsv(c) and Geometry2D.is_point_in_polygon(Vector2(x, y), z): _grid.set_point_solid(c, true)
	return _grid

func _gorur(g: AStarGrid2D, a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) * 2)
	for i in n + 1:
		var c := Vector2i(a.lerp(b, float(i) / maxi(1, n)).round())
		if g.is_in_boundsv(c) and g.is_point_solid(c): return false
	return true

## Izgarada dolanan, fazla noktaları atılmış yol.
func _dolan(a: Vector2, b: Vector2, haric, pay: float, arac: bool) -> Array:
	var g := _izgara(haric, pay, arac)
	var ba := Vector2i(a.round())
	var bb := Vector2i(b.round())
	if not g.is_in_boundsv(ba) or not g.is_in_boundsv(bb): return [b]
	g.set_point_solid(ba, false)
	g.set_point_solid(bb, false)
	if _gorur(g, a, b): return [b]
	var y := g.get_id_path(ba, bb, true)
	if y.size() < 2: return [b]
	var o := []
	var k := a
	var i := 0
	while i < y.size() - 1:
		var j := y.size() - 1
		if savunma != null:      # uzun yolda ileri doğru aranır, geriye tarama pahalıdır
			j = i + 1
			while j < y.size() - 1 and _gorur(g, k, Vector2(y[mini(j + 4, y.size() - 1)])): j = mini(j + 4, y.size() - 1)
		else: while j > i + 1 and not _gorur(g, k, Vector2(y[j])): j -= 1
		i = j
		k = Vector2(y[j])
		o.append(k)
	if not o.is_empty() and o[-1].distance_to(b) < 1.5: o.pop_back()
	return o + [b]

## Araç yolu: engelleri dolanır, park yerine arkadan düz girer.
func _park_yolu(a: Dictionary, bas: Vector2) -> Array:
	var o := _olcu(a.tip)
	# Önce arkadan düz giriş denenir. Yolu binaya değiyorsa daha kısa yanaşma, yandan giriş ve geniş pay sırayla denenir.
	var en := []
	var puan := 1e9
	var ileri := Vector2(-sin(a.ha), -cos(a.ha))
	var yan := Vector2(cos(a.ha), -sin(a.ha))
	var ic := -signf(a.hp.x) if absf(a.hp.x) > .5 else 1.0
	for m in [_giris(a.hp, a.ha, o.y), a.hp - ileri * o.y * .45, a.hp + yan * ic * o.y * .55 - ileri * o.y * .3, a.hp + yan * ic * o.y * .7, a.hp + yan * ic * o.y * .5 + ileri * o.y * .5, a.hp]:
		if puan < 1e9 and engel.arac_yuku(m, a.ha, Vector2(o.x, o.x)) > 0: continue
		for pay in [.45, 1.3]:
			for r in [4.5, 2.2]:
				var y := _dolan(bas, m, a, o.x * .5 + pay, true)
				if m != a.hp: y.append(a.hp)
				y = _yumusat(bas, y, r)
				var c := _yol_yuku(bas, y, a.ha, o, puan) + (.02 if pay > 1 else 0.0)
				if c < puan:
					puan = c
					en = y
				if puan < .1: return en
	return en

## Yol boyunca aracın katı cisimlere binme toplamı. En iyi puan aşılınca hesap bırakılır.
func _yol_yuku(bas: Vector2, y: Array, son_aci: float, o: Vector2, sinir_: float) -> float:
	var t := 0.0
	var a := bas
	var arka := bas - ((y[0] as Vector2) - bas).normalized() * o.y * .36
	for i in y.size():
		var b: Vector2 = y[i]
		var n := maxi(1, ceili(a.distance_to(b) / .8))
		for j in range(1, n + 1):
			var p := a.lerp(b, float(j) / n)
			arka = p - (p - arka).normalized() * o.y * .36      # gövde arka aksın izinden döner
			if (p - arka).length_squared() > .01: t += engel.arac_yuku(p, _yone(p - arka), o)
			if t > sinir_: return t
		a = b
	return t + engel.arac_yuku(a, son_aci, o)

## Aracı yeni yerine yollar. Yoldaysa rotası, park etmişse konumu değişir.
func yerlestir(a: Dictionary, p: Vector2, aci: float) -> void:
	a.hp = p
	a.ha = wrapf(aci, -PI, PI)
	if a.p.distance_to(p) > .5 or a.yol.size(): a.yol = _park_yolu(a, a.p)

func otomatik_yerles() -> void:
	if savunma != null: return savunma.otomatik()
	var l := araclar.filter(func(a): return not a.hava)
	for a in l: a.hp = Vector2(0, 500 + 20 * a.sira)
	l.sort_custom(func(x, y): return _olcu(x.tip).y > _olcu(y.tip).y)
	for a in l:
		var y := _yer_bul(a.tip, a)
		a.hp = y[0]
		a.ha = y[1]
	for a in l: a.yol = _park_yolu(a, a.p)

func bariyer_koy(p: Vector2, aci := 0.0) -> void:
	_duvar(p, 60.0, aci, Modeller.bariyer(), 2.65)

func _duvar(p: Vector2, can: float, aci: float, m: Mesh, en: float) -> void:
	duvarlar.append({"p": p, "can": can, "top": can, "aci": aci, "en": en, "dugum": _dekor(m, p, aci), "yik": 0.0, "sars": 0.0, "kur": 0.0, "sn": 0.0, "ad": "Bariyer%d" % duvarlar.size(), "kati": []})
	_duvar_engel(duvarlar[-1])
	Ses.gurultu("cop", .16, .25, .35)

## Ayaktaki bariyer katıdır: görevli içinden geçmez, ucundan dolanır. Kalabalığın itişi bariyer hattı kurallarındadır.
func _duvar_engel(d: Dictionary) -> void:
	var h := [d.p, d.aci] if d.can > 0 else []
	if d.kati == h: return
	d.kati = h
	engel.sil(d.ad)
	if not h.is_empty(): engel.kutu(d.ad, d.p, Vector2(d.en * 2, .3), -d.aci, Engel.HAT, 1.2)

func bariyer_cevir(d: Dictionary) -> void:
	d.aci = wrapf(d.aci + PI / 4, 0, PI)
	d.dugum.rotation.y = d.aci
	_duvar_engel(d)

## Bariyer hattı: kalabalık sarsar, arkasındaki polis tutar, devrilen bariyer yeniden kaldırılır.
func _duvarlar(dt: float, polis: Array) -> void:
	for d in duvarlar:
		d.sn += dt
		_duvar_engel(d)
		d.sars = maxf(0, d.sars - dt * 2.5)
		var tutan := polis.filter(func(x): return x[0].p.distance_to(d.p) < 4.6).size()
		if d.can > 0:
			d.yik = move_toward(d.yik, 0, dt * 1.6)
			var n := 0
			for a in kisiler:
				var y: Vector2 = (a.p - d.p).rotated(d.aci)
				if a.git != 0 or absf(y.x) > d.en + .35 or absf(y.y) > .8: continue
				a.blok = .2
				a.zorla = _zaman + .3
				a.can -= dt * .16 * mini(tutan, 6)   # bariyerin üstünden geri iterler
				n += 1
			if n > 0:
				d.can -= dt * .4 * n / (1 + .12 * mini(tutan, 6))
				d.sars = minf(1, d.sars + dt * 4)
				if d.can <= 0:
					d.can = 0.0
					d.kur = 0.0
					soyle("Bariyer devrildi. Boşluğu ekiple kapat.")
					Ses.gurultu("silah", .5, .3, .4)
			elif tutan > 1 and d.sars <= 0: d.can = minf(d.top, d.can + dt * 1.5)
		else:
			d.yik = move_toward(d.yik, 1, dt * 2.2)
			var bos := not kisiler.any(func(a): return a.p.distance_to(d.p) < 6)
			d.kur = d.kur + dt if tutan > 1 and bos else 0.0
			if d.kur > 4:
				d.can = d.top * .6
				soyle("Bariyer yeniden kaldırıldı.")

func _duvar_ciz() -> void:
	for d in duvarlar:
		var o: float = d.yik * d.yik
		var s: float = d.sars * sin(_zaman * 19 + d.p.x) * .06 + (1 - d.can / d.top) * .12 * (1 - o)
		d.dugum.rotation = Vector3(o * 1.45 + s, d.aci, 0)
		d.dugum.position.y = o * .1 + maxf(0, 1 - d.sn * 5) * 1.2

## Hava araçları üst üste asılı kalmaz. Bina baskınında yapıyı ve timleri kapatmamak için yanlarda bekler.
func _hava_yeri() -> Vector2:
	var n: int = araclar.filter(func(o): return o.hava).size()
	if tur == "bina": return Vector2(-19.0 if n % 2 == 0 else 19.0, 8.0 + (n / 2) * 12.0)
	return Vector2([-9.0, 9.0, 0.0][n % 3], 13.0 + (n / 3) * 9.0)

func _arac_gonder(tip: int, i: int, hazir: bool) -> void:
	var hava: bool = tip in Oyun.HAVA
	var y: Array = [Vector2(0, 40), 0.0] if sokak != null and not hava else _yer_bul(tip) if not hava else [_hava_yeri(), 0.0]
	var p: Vector2 = y[0]
	var bas := p + Vector2(0, 34 + (i % 5) * 5) if hava or _alp else Vector2(2.7 if i % 2 else -2.7, 40 + (i % 10) / 2 * 9.5)
	var a := {"tip": tip, "p": p if hazir else bas, "hp": p, "ha": y[1], "yol": [], "hz": 0.0 if hazir else 15.0, "su_sn": 0.0, "su_hedef": Vector3.ZERO, "yon": 0.0, "indi": false, "hava": hava, "su": false, "bek": 0.0, "gaz": 0.0, "hareket": false,
		"no": araclar.filter(func(o): return o.tip == tip).size() + 1, "yuk": (6.0 if tip == 30 else 9.0) if hava else 0.0, "dugum": null, "destek": hava and not tur in ["search", "bina"], "sira": i}
	if sokak != null and not hava:
		araclar.append(a)
		var f := sokak.ofset(a)
		araclar.pop_back()
		a.hp = Vector2(f.x, sokak.hat + f.y)
		a.p = a.hp if hazir else Vector2(f.x, maxf(a.hp.y + 24, 46 + i * 11))
		a.yol = [] if hazir else [a.hp]
	elif not hazir: a.yol = [p] if hava else (_park_yolu(a, bas) if bas.y < 58 else _yumusat(bas, [Vector2(bas.x, 50)]) + _park_yolu(a, Vector2(bas.x, 50)))
	var n := _arac_dekor(tip, a.p, 0)
	if hava and tip != 30 and _gece:
		var sp := SpotLight3D.new()
		sp.name = "Projektor"
		sp.spot_range = 34
		sp.spot_angle = 17
		sp.light_energy = 9
		sp.light_color = Color("fff3d6")
		sp.position = Vector3(0, .4, -1.8)
		sp.rotation.x = -PI / 2 + .3
		n.add_child(sp)
	a.dugum = n
	araclar.append(a)

func destek_cagir(tip: int) -> void:
	_oneri.append(tip)
	takviye += 1
	if satir != null: satir.birim.append(tip)
	_arac_gonder(tip, araclar.size(), false)
	if konvoy != null: konvoy.karsila(araclar[-1])
	soyle(Oyun.veri.arac[tip] + " yolda.")

func _ekip_kur(tip: String, n: int, p: Vector2, arac = null) -> Dictionary:
	var e := {"tip": tip, "u": [], "p": p, "nokta": -1, "mod": "", "izin": false, "gaz": 0.0, "no": ekipler.size(), "hn": _harf_no, "kapi": -1, "is": null, "kaynak": arac, "don": "", "degis": 0.0, "ates": false, "itis": 0.0, "mermi": {}}
	for i in n:
		e.u.append({"p": arac.p + Vector2(cos(arac.ha), -sin(arac.ha)) * ((i % 2) * 2.0 - 1.0) * (_olcu(arac.tip).x * .5 + .5) if arac != null else p, "yol": [], "can": 100.0, "yere": false, "yon": 0.0, "hareket": false, "koru": 0.0, "salla": 0.0, "bek": 0.0, "no": i, "gorev": null, "tutsak": null, "is_": "", "mud": 0.0, "hed": null, "hk": null, "hd": 99.0, "alev": null, "at": 9.0, "atis": ""})
	ekipler.append(e)
	_harf_no += 1
	if tip in Uniforma.DONANIMLI:
		e.don = Oyun.donanim(arac.tip if arac != null else 4)
		e.verildi = arac != null and Oyun.k.donanim.has(arac.tip) and e.don in ["plastik", "gazatar", "ses"]
		for k in CEPHANE: e.mermi[k] = roundi(CEPHANE[k] * (1 + .15 * Oyun.sv("depo")) * n / 8.0 * (1.0 if k == "plastik" else 8.0 / n))
	ikmal.ver(e)
	_diz(e, p)
	return e

func _kalkanli(e: Dictionary) -> bool: return e.don == "kalkan" and e.degis <= 0

## Ekibin teçhizatını değiştirir. Değişim sürerken ekip korumasızdır.
func donat(e: Dictionary, d: String) -> void:
	if e.don == "" or e.don == d: return
	e.don = d
	e.degis = 2.5
	# Atış yapan teçhizat verilince ekip ayrıca emir beklemez.
	e.verildi = d in ["plastik", "gazatar", "ses"]
	e.ates = e.verildi
	if tur == "op" and e.get("hat_oto", false): _hat_diz()
	soyle("%s ekibi %s kuşanıyor." % [harf(e), DONANIM[d][0].to_lower()])

## Seçili ekibin elindeki teçhizatla yaptığı eylem.
func silah_kullan(ekip = null) -> void:
	var e = ekip if ekip != null else secili_ekip()
	if e == null or e.degis > 0: return
	match e.don:
		"kalkan": _kalkan_it(e)
		"":
			gaz_sec()
		_:
			e.ates = not e.ates
			soyle(harf(e) + (" ekibi atışa başlıyor." if e.ates else " ekibi atışı kesti."))

func _en_yakin(p: Vector2, menzil: float):
	var en = null
	for a in kisiler:
		if a.git != 0 or a.silah or a.gecikme > 0: continue
		var d: float = a.p.distance_to(p)
		if d < menzil:
			menzil = d
			en = a
	return en

func _kalkan_it(e: Dictionary) -> void:
	if e.itis > 0: return
	var n := 0
	for a in kisiler:
		if a.git != 0 or a.silah: continue
		for u in saglam(e):
			if u.p.distance_to(a.p) > 3.4: continue
			var y: Vector2 = (a.p - u.p).normalized()
			a.ev += y * 1.6
			a.itme = (a.itme + y * .8).limit_length(1.6)
			a.can -= 2.5 if tur != "op" else .3
			a.it = 1.0
			a.et = "su"
			a.et_sn = .7
			n += 1
			break
	if n == 0: return soyle("Kalkan menzilinde kimse yok.")
	e.itis = 7.0
	for u in saglam(e):
		u.at = 0.0
		u.atis = "itis"
	Ses.gurultu("cop", .16, .3, .5)
	soyle("%d kişi geri itildi." % n)

func _ses_bombasi(e: Dictionary, hdf = null) -> void:
	var g := saglam(e)
	if g.is_empty() or e.gaz > 0: return
	if e.mermi.ses <= 0: return soyle("Ses bombası kalmadı.")
	var a = hdf if hdf != null else _en_yakin(g[0].p, 11.0)
	if a == null: return soyle("Hedef menzil dışında.")
	e.mermi.ses -= 1
	# Hedefe en yakın görevli atar.
	g.sort_custom(func(x, y): return x.p.distance_squared_to(a.p) < y.p.distance_squared_to(a.p))
	e.gaz = 6.0
	g[0].at = 0.0
	g[0].atis = "ses"
	g[0].yon = _yone(a.p - g[0].p)
	_efekt.append({"tur": "ses", "p": g[0].p, "h": a.p, "t": -.78, "sn": .8})   # el .78 sn sonra bırakır

func _patla(p: Vector2) -> void:
	sars = 1.0
	son_patlama = _zaman
	son_patlama_yer = p
	son_patlama_r = 22.0
	efekt.namlu(efekt.v3(p, .4), Vector3.UP)
	efekt.toz(efekt.v3(p, .3), Vector3(0, 2, 0), 16, Color(.92, .93, .95, .55), 2.4)
	efekt.leke(p, Vector2(2.2, 2.2), randf() * TAU, 40, Color(.08, .08, .1, .5))
	Ses.gurultu("silah", .5, .3, .7)
	for a in kisiler:
		if a.p.distance_to(p) > 5.2 or a.silah: continue
		a.can -= 5.0 if tur != "op" else .5
		a.it = 1.4
		a.et = "ses"
		a.et_sn = 1.8
		a.itme = (a.itme + (a.p - p + Vector2(.01, 0)).normalized() * .7).limit_length(1.6)
	if gerginlik >= 0: gerginlik = minf(100, gerginlik + 3)

## Flaş bombası: kör eden beyaz ışık, halka ve tiz çınlama. Yaralamaz.
func flas_patla(p: Vector2) -> void:
	sars = maxf(sars, .6)
	son_patlama = _zaman
	son_patlama_yer = p
	son_patlama_r = 22.0
	parlama = [p, _zaman]
	efekt.namlu(efekt.v3(p, .7), Vector3.UP)
	for i in 10: efekt.at("alev", efekt.v3(p, .7), efekt.rast(4.0) + Vector3(0, 1.5, 0), randf_range(.12, .25), .5, .08, Color(1.6, 1.6, 1.7), 2, -4, 1)
	efekt.toz(efekt.v3(p, .4), Vector3(0, 1.2, 0), 18, Color(.96, .97, 1.0, .6), 2.6)
	efekt.leke(p, Vector2(1.4, 1.4), randf() * TAU, 60, Color(.1, .1, .12, .5))
	Ses.gurultu("flas", .7, .62, .95)
	Ses.ton(3300, 3150, .9, .12, .06)

var parlama := []           # son flaş: [yer, an]
var baloncuk := []          # sahada görünen kısa söz: [yer, yazı, bitiş, renk]
func seslen(p: Vector2, t: String, sn := 1.6, renk_ := Color("d6202f")) -> void:
	baloncuk = baloncuk.filter(func(b): return b[2] > _zaman and b[0].distance_to(p) > .8)
	baloncuk.append([p, t, _zaman + sn, renk_])

## Plastik mermi ekibi: her görevli ayrı nişan alır. Yakın mesafe ağır yaralama riskini artırır.
func _plastik_ates(dt: float) -> void:
	for e in ekipler:
		if e.don != "plastik" or not e.ates or e.degis > 0: continue
		for u in e.u:
			u.dolum = u.get("dolum", randf() * 1.5) - dt
			if u.yere or u.dolum > 0 or u.hareket or u.tutsak != null: continue
			if e.mermi.plastik <= 0:
				e.ates = false
				soyle(harf(e) + " ekibinin plastik mermisi bitti.")
				break
			# Her görevli ayrı hedef seçer; aynı kişiye üst üste atış boşa gitmez.
			var on_ := kisiler.filter(func(x): return x.git == 0 and not x.silah and x.gecikme <= 0 and x.p.distance_to(u.p) < 15)
			if on_.is_empty(): continue
			var a: Dictionary = on_.pick_random()
			u.dolum = randf_range(1.7, 2.6)
			e.mermi.plastik -= 1
			u.at = 0.0
			u.atis = "plastik"
			u.yon = _yone(a.p - u.p)
			var on: Vector2 = (a.p - u.p).normalized()
			efekt.mermi_izi(efekt.v3(u.p + on * .8, 1.38), efekt.v3(a.p, 1.0), true)
			Ses.gurultu("pop", .12, .4, .4)
			plastik_say += 1
			if gerginlik >= 0: gerginlik = minf(100, gerginlik + .35)
			if randf() < .2: continue
			a.can -= 8.5 if tur != "op" else .8
			a.et = "cop"
			a.et_sn = .62
			a.it = maxf(a.it, .6)
			a.itme += on * .15
			if randf() < (.035 if u.p.distance_to(a.p) < 5 else .006):
				sivil_yarali += 1
				soyle("Plastik mermi bir kişiyi ağır yaraladı. Güven düşecek.", 4)

## Savunmada sokaklar harf, ekipler sayı ile anılır.
func harf(e: Dictionary) -> String:
	if savunma != null: return str(e.no + 1)
	var i: int = e.get("hn", e.no)
	return HARFLER[i % 26] + (str(e.yari) if e.has("yari") else "" if i < 26 else "2")
func renk(e: Dictionary) -> Color: return Color(RENKLER[e.no % RENKLER.size()])
func saglam(e: Dictionary) -> Array: return e.u.filter(func(u): return not u.yere)
func ekip_adi(e: Dictionary) -> String: return Uniforma.BIRIM[e.tip][6] if Uniforma.TAM.has(e.tip) else Oyun.veri.birim[e.tip]

## Dizilişteki sütun sayısı.
func _sutun(e: Dictionary) -> int:
	var n := saglam(e).size()
	var sut: int = maxi(1, mini(6, ceili(n / (2.0 if n > 6 else 1.0))))
	if savunma != null: return mini(n, Savunma.HAT)
	return sut if sokak == null else mini(sut, sokak._sut)

func _diz(e: Dictionary, p: Vector2, izle := false) -> void:
	e.p = p
	var a := saglam(e)
	var sut := _sutun(e)
	for i in a.size():
		if a[i].gorev != null or a[i].tutsak != null or a[i].get("kap") != null or a[i].get("tasir") != null: continue
		var s := i / sut
		var satirdaki := mini(sut, a.size() - s * sut)
		var kay := Vector2((i % sut - (satirdaki - 1) / 2.0) * 1.0, s * 1.05)
		if savunma != null: kay = (kay * Vector2(1.16, 1.0)).rotated(Savunma.donus(Savunma.cephe(p)))
		if tur == "bina": kay = Vector2(((i % 3) - 1) * .8, (i / 3) * .8)
		if tur in ["armed", "bina"] and e.tip in SALDIRI:   # kalkanlı önde, arkası ikili kol
			kay = Vector2.ZERO if i == 0 else Vector2(.42 if i % 2 else -.42, .8 + ((i - 1) / 2) * .85)
			if a.size() <= 8: kay = Taktik.sira(i)
		if izle:
			izlet(a[i], yola_cek(p + kay), 0.0)
			continue
		a[i].erase("izle")
		a[i].yol = yol(a[i].p, yola_cek(p + kay))

func _hedefe(e: Dictionary, p: Vector2) -> void:
	e.erase("bosta")
	e.mod = ""
	e.kapi = -1
	_diz(e, yola_cek(p))

func ekip_yuru(e: Dictionary, p: Vector2) -> void:
	Ses.saha(["anlasildi", "emredersin"].pick_random(), 5.0)
	if geride(e): return soyle("%s bu olaya girmez, aracının yanında bekler." % ("İtfaiye" if e.tip == "fire" else "Arama kurtarma"))
	if taktik != null:
		if giren(e): taktik.yonlendir(e, p)
		else: soyle("Özel birim içeride. Bu ekip dış çemberde kalıyor.")
		return
	e.nokta = -1
	e.is = null
	if e.has("yg"): e.yg.is = ""
	e.hat_oto = false
	e.hatta = false
	e.ara = -1
	_hedefe(e, p)

func bolgeye(e: Dictionary, i: int) -> void:
	if geride(e): return soyle("%s bu olaya girmez, aracının yanında bekler." % ("İtfaiye" if e.tip == "fire" else "Arama kurtarma"))
	if taktik != null:
		if asama == "yol": baslat()
		return
	if sokak != null: return sokak.bolge(e, i)
	if savunma != null: return savunma.tut(e, i)
	if i < 0 or i >= noktalar.size() or noktalar[i].tamam: return
	e.izin = true
	if yangin != null:
		if e.has("yg"): e.yg.is = ""
		if e.tip == "fire":
			var y := yangin.yanan()
			if y.is_empty(): return
			y.sort_custom(func(a, b): return a.p.distance_to(noktalar[i].p) < b.p.distance_to(noktalar[i].p))
			return yangin._ver(e, "sondur", y[0])
	if tur in ["fight", "guard"]:
		e.erase("bosta")
		e.mod = ""
		e.nokta = i
		duzen.kur(i)
	else:
		var kac := ekipler.filter(func(o): return not is_same(o, e) and o.nokta == i).size()
		_hedefe(e, noktalar[i].p + Vector2(((kac % 3) - 1) * 2.4 * minf(kac, 1), 2.2 + kac * 1.1))
		e.nokta = i
	if asama == "yol": baslat()

func dagit() -> void:
	var acik := range(noktalar.size()).filter(func(i): return not noktalar[i].tamam)
	if acik.is_empty(): return
	for e in ekipler:
		if e.nokta >= 0 and not noktalar[e.nokta].tamam or saglam(e).is_empty() or geride(e): continue
		acik.sort_custom(func(a, b): return _yuk(a) < _yuk(b))
		bolgeye(e, acik[0])
	soyle("Ekipler bölgelere dağıldı.")

const BOS_BEKLE := 5.0
## Noktasını temizleyen ekip, başında kimse olmayan kavgaya kendi geçer; yoksa olay orada kilitlenir.
## Oyuncunun elle yürüttüğü veya beklettiği ekibe dokunmaz.
func _bostakiler() -> void:
	if sokak == null and savunma == null and not satir.yontem in ["", "wait"] and kisiler.size() <= 8: _kalanlar()
	if sokak != null or savunma != null or noktalar.size() < 2 or satir.yontem in ["", "wait"]: return
	for e in ekipler:
		if e.nokta >= 0 or not e.has("bosta") or saat - e.bosta < BOS_BEKLE or e.mod == "bekle" or geride(e) or saglam(e).is_empty(): continue
		var acik := range(noktalar.size()).filter(func(i): return not noktalar[i].tamam and kisiler.any(func(a): return a.nokta == i))
		if acik.is_empty(): return
		# Önce sahipsiz nokta, sonra kişi başına en az ekip düşen, sonra yakın olan.
		var puan := func(i: int) -> float: return _yuk(i) * 60 + e.p.distance_to(noktalar[i].p) * .1
		acik.sort_custom(func(a, b): return puan.call(a) < puan.call(b))
		bolgeye(e, acik[0])
		soyle("%s ekibi kendiliğinden geçiyor: %s." % [harf(e), noktalar[acik[0]].ad], 4)

## Son birkaç kişi kalınca yanında kimse olmayan ekip onlara yürür; olay köşede kalan iki kişi yüzünden uzamaz.
func _kalanlar() -> void:
	for e in ekipler:
		var l := saglam(e)
		if e.mod == "bekle" or geride(e) or l.is_empty() or e.tip in ["medic", "fire", "rescue"] or e.nokta >= 0 and duzen.kip() == "gir": continue
		var en = null
		var m := 1e9
		for a in kisiler:
			for u in l:
				var d: float = u.p.distance_squared_to(a.p)
				if d < m:
					m = d
					en = a
		if en == null: return
		if m < 30 or not e.has("uzak"): e.uzak = saat
		if saat - e.uzak < 5: continue
		e.uzak = saat
		ekip_yuru(e, yola_cek(en.p))

## Zeminin yüksekliği; yalnız orman görevinde sıfırdan farklıdır.
func yer_y(p: Vector2) -> float: return yangin.yer_y(p) if yangin != null else konvoy.yer_y(p) if konvoy is Dag else 0.0
## Zemin düz değilse dokunulan yer ışınla aranır.
func yukseltili() -> bool: return konvoy is Dag or yangin != null and yangin.orman

func _yuk(i: int) -> float:
	var n := .01
	for e in ekipler: if e.nokta == i: n += saglam(e).size()
	return n / maxf(1, noktalar[i].n)

## Seçili ekibi olaya yollar.
## Sahada çevreyi tutabilecek ekip yok: tek çare telsiz.
func cevresiz() -> bool: return not ekipler.any(func(e): return not e.tip in ["medic", "fire", "rescue", "eod"] and not saglam(e).is_empty())

func mudahale() -> void:
	if sokak != null:
		if asama == "yol": baslat()
		return sokak.ilerle_dur()
	var e = secili_ekip()
	if e == null:
		# Birim seçili değilse emir bütün ekiplere gider.
		for o in ekipler: if not o.get("cevre", false) and not saglam(o).is_empty(): _mudahale_et(o)
		if asama == "yol": baslat()
		return soyle("Bütün ekipler ilerliyor.")
	_mudahale_et(e)
	if asama == "yol": baslat()
	soyle(harf(e) + " ekibi ilerliyor.")

func _mudahale_et(e: Dictionary) -> void:
	if yangin != null and e.tip == "fire": return yangin.sondur()
	match tur:
		"fight", "armed", "crash", "fire", "guard":
			var i := asama_no
			if tur in ["fight", "guard"]:
				var acik := range(noktalar.size()).filter(func(j): return not noktalar[j].tamam)
				if acik.is_empty(): return
				acik.sort_custom(func(a, b): return e.p.distance_to(noktalar[a].p) < e.p.distance_to(noktalar[b].p))
				i = acik[0]
			bolgeye(e, i)
		"search": soyle("Haritada arama alanına dokun.")
		"bomb": _bomba_yerles(e)
		"op": ekip_yuru(e, e.p + Vector2(0, -4))
		"bina": soyle("Kat planında bir odaya dokun.")

func bekle() -> void:
	var e = secili_ekip()
	if e == null: return
	e.mod = "bekle"
	for u in e.u: u.yol = []
	e.p = e.u[0].p
	soyle(harf(e) + " ekibi bekliyor.")

## Birlikte seçilen ekipler.
func grup_ekip() -> Array:
	return ekipler.filter(func(e): return grup != "" and (e.no in kutu if grup == "kutu" else grubu(e) == grup) and not saglam(e).is_empty())

## Seçili ekipler: tek ekip, kart grubu ya da kareyle seçilenler.
func secililer() -> Array:
	var e = secili_ekip()
	return [e] if e != null else grup_ekip()

## Kareyle seçilebilen ekip.
func secilir(e: Dictionary) -> bool: return not geride(e) and not saglam(e).is_empty() and not (taktik != null and not giren(e))

## Dokunulan yer bir kalabalığın içindeyse noktası, değilse -1.
func kalabaligi(p: Vector2) -> int:
	if not tur in ["fight", "guard"]: return -1
	for i in noktalar.size():
		var o: Array = duzen._olc(i) if not noktalar[i].tamam else []
		if not o.is_empty() and o[0].distance_to(p) < o[1]: return i
	return -1

func grubu(e: Dictionary) -> String:
	if e.get("cevre", false) or tur in ["armed", "bina"]: return ""
	return "cevik" if Duzen.cevik(e) else "polis" if e.tip in ["police", "gendarme", "warden", "yunus", "traffic"] else ""

func grup_yuru(p: Vector2) -> void:
	for x in duzen.yerler(grup_ekip(), p, 9.0 if sokak != null else 24.0):
		var k: Vector2 = x[1]
		if savunma != null: k = p + (k - p).rotated(Savunma.donus(Savunma.cephe(p)))
		ekip_yuru(x[0], k)

func secili_ekip(): return ekipler[secili] if secili >= 0 and secili < ekipler.size() else null

func baslat() -> void:
	if asama == "yol":
		asama = "sahada"
		Ses.telsiz()

## Yöntem emri: kavga ve silahlı olaylarda bütün ekiplere işler.
func emir(yontem: String) -> void:
	Oyun.emir_ver(satir, yontem)
	for e in ekipler:
		e.izin = yontem != "wait"
		e.ates = yontem == "baton" and e.don == "cop" or e.don in ["plastik", "gazatar", "ses"] and yontem != "wait" and (e.get("verildi", false) or yontem in ["baton", "plastic", "gas"])
		if e.mod == "bekle" and yontem != "wait" and not geride(e): e.mod = ""
		if yontem == "plastic" and e.don != "":
			if e.don != "plastik": donat(e, "plastik")
			e.ates = true
		elif yontem == "gas" and e.don == "kalkan" and e.tip in ["rapid", "crisis"]: donat(e, "gazatar")
	if yontem == "wait":
		biber_hep = false
		return
	baslat()
	if taktik != null and yontem == "calm": taktik.cagri()
	if sokak != null:
		sokak.ilerle = true
		return
	if savunma != null: return
	for e in ekipler:
		if tur == "bina" or geride(e): continue
		if tur == "armed": continue
		if e.nokta < 0 and e.tip != "medic":
			if noktalar.size() > 1 and tur in ["fight", "guard"]: dagit()
			else: bolgeye(e, asama_no if tur == "armed" else 0)

func anons_yap(sessiz := false) -> void:
	if anons > 0 or asama != "sahada": return
	anons = 12.0
	if gerginlik >= 0: gerginlik = maxf(0, gerginlik - 12 * beceri())
	if savunma != null:
		for a in kisiler: if a.git == 0 and not a.has("bekle") and randf() < .35: a.can -= 5.0; a.it = 1.6
	if tur == "op":
		for a in kisiler: if a.p.distance_to(sef) < 13: a.can -= .85; a.it = .77
	if not sessiz: soyle("Anons yapıldı.")
	Ses.ton(700, 310, .6)

func ambulans_cagir() -> void:
	if ambulans != null: return
	var h := _merkez + Vector2(4.5, 3.5)
	for e in ekipler:
		for u in e.u: if u.yere: h = u.p + Vector2(2.5, 1)
	if tur == "crash": h = _merkez + AMB_DURAK
	if tur == "bina": h = Vector2(5, 7)
	if taktik != null: h = Vector2(5.4, Tahliye.GERI + 1.0)
	if sokak != null: h = Vector2(5.4, sokak.hat + 6)
	ambulans = {"tip": 90, "p": Vector2(2.7, clampf(h.y + 30, 56, 59)) if savunma == null and sokak == null else yola_cek(Vector2(h.x, h.y + 36)), "yol": [], "yon": 0.0, "hz": 14.0, "hareket": false, "dugum": null, "bek": 0.0}
	ambulans.dugum = _arac_dekor(90, ambulans.p, 0)
	_amb_git(h)
	Ses.siren()
	soyle("Ambulans yolda.")

## Ambulans da binaları ve park etmiş araçları dolanır.
func _amb_yolu(p: Vector2, a = null) -> Array:
	if a == null: a = ambulans
	var o := _olcu(90)
	# Durağı duvara ya da bir cisme biniyorsa yanındaki ilk açık yere kayar.
	var tam := Vector2(o.y, o.y) * .8
	if engel.arac_yuku(p, 0, tam) >= 1:
		for i in 24:
			var q := yola_cek(p + Vector2.from_angle(i * 2.4) * (1.5 + i * .3))
			if engel.arac_yuku(q, 0, tam) < 1:
				p = q
				break
	var en := []
	var puan := 1e9
	for pay in [.45, 1.2]:
		for r in [4.5, 2.2]:
			# Izgaranın dışındaki durağa önce kenara kadar dolanarak, oradan düz gidilir.
			var ic := Rect2(-26, -39, 52, 98) if savunma == null else Rect2(-105, -119, 210, 202)
			var b0: Vector2 = a.p.clamp(ic.position, ic.end)
			var h0 := p.clamp(ic.position, ic.end)
			var ham := _dolan(b0, h0, a, o.x * .5 + pay, true)
			if b0 != a.p: ham.push_front(b0)
			if h0 != p: ham.append(p)
			var y := _yumusat(a.p, ham, r)
			var son: Vector2 = p - (y[-2] if y.size() > 1 else a.p)
			var c := _yol_yuku(a.p, y, _yone(son), o, puan)
			if c < puan:
				puan = c
				en = y
			if puan < .1: return en
	return en

## Yangında ambulansın bekleyeceği yer: ormanda yol kenarı, şehirde alevin güneyi.
func amb_duragi(p: Vector2) -> Vector2:
	if yangin != null and yangin.orman: return yangin.yol_duragi(p)
	var alev: Array = yangin.yanan() if yangin != null else []
	var q := p + Vector2(2.0, 3.0)
	for i in 14:
		if alev.all(func(c): return c.yer.distance_to(q) > 12.0): break
		q.y += 2.0
	return yola_cek(q)

func _amb_git(p: Vector2) -> void:
	if tur == "fire":      # ambulans alevin ve ağaçların içine girmez; yaralı ona taşınır
		var d := amb_duragi(p)
		ambulans.bekyer = d
		if ambulans.p.distance_to(d) < 3.0: ambulans.yol = []
		elif yangin.orman: ambulans.yol = yangin.yoldan(ambulans.p, d)
		else: ambulans.yol = _amb_yolu(d)
		return
	if taktik != null:      # ambulans ateş hattına girmez, timin arkasında bekler
		p = Vector2(clampf(p.x * .6, -14, 14), _merkez.y + 26)
		ambulans.yol = [] if ambulans.p.distance_to(p) < 1 else _amb_yolu(p)
		return
	ambulans.yol = _amb_yolu(yola_cek(p)) if tur != "bina" and sokak == null else [Vector2(5, 7) if tur == "bina" else Vector2(5.4, sokak.hat + 6)]

## Gazı yalnız çevik kuvvet ve gaz fişeği kuşanmış ekip atar.
func gaz_at(p: Vector2, kaynak: Dictionary) -> bool:
	var g: Array = GAZ["pepper" if kaynak.don != "gazatar" else ("capsule" if kaynak.tip == "responder" else "launcher")]
	var a := saglam(kaynak)
	var c: Vector2 = a[0].p if not a.is_empty() else kaynak.p
	if kaynak.don != "gazatar": for u in a: if u.p.distance_squared_to(p) < c.distance_squared_to(p): c = u.p
	if kaynak.gaz > 0 or c.distance_to(p) > g[0] + 3: return false
	if kaynak.degis > 0: return false
	if kaynak.don == "gazatar":
		if kaynak.mermi.gaz <= 0:
			soyle(harf(kaynak) + " ekibinin gaz fişeği bitti.")
			return false
		kaynak.mermi.gaz -= 1
	else:
		if kaynak.tup <= 0: return false
		kaynak.tup -= 1
		if kaynak.tup == 0: soyle(harf(kaynak) + " ekibinin biber gazı bitti.")
	var alt: String = "firlatici" if kaynak.don == "gazatar" else "sprey"
	# Elden spreyi yan yana üç görevliye kadar sıkar; fırlatıcıyı tek görevli kullanır.
	var kimler := []
	if not a.is_empty():
		var l := a.filter(func(u): return u.tutsak == null and u.salla <= 0 and not u.hareket)
		if l.is_empty(): l = a
		l.sort_custom(func(x, y): return x.p.distance_squared_to(p) < y.p.distance_squared_to(p))
		for i in mini(l.size(), 3 if alt == "sprey" else 1):
			var u: Dictionary = l[i]
			if i > 0 and u.p.distance_to(p) > 7.5: break
			u.at = -.16 * i
			u.atis = alt
			u.sh = p + (u.p - l[0].p) * .45
			u.yon = _yone(u.sh - u.p)
			kimler.append(u)
	kaynak.gaz = g[2] * (1 - .1 * Oyun.sv("depo"))
	gaz_say += 1
	if gerginlik >= 0: gerginlik = minf(100, gerginlik + 4)
	var f := {"tur": "gaz", "p": p, "r": g[1], "t": 0.0, "sn": 3.2, "guc": g[3], "alt": alt, "kim": kimler, "ucus": .42 if alt == "sprey" else clampf(c.distance_to(p) / 15.0, .4, 1.0) + .35, "gec": 0.0, "kap": []}
	if alt == "firlatici":
		if not kimler.is_empty(): c = kimler[0].p
		var bas := efekt.v3(c, 1.55)
		var yon := efekt.v3((p - c).normalized())
		f.kap.append({"a": bas + yon * .8, "b": p, "sap": randf() * TAU, "g": .35, "yon": yon, "arac": null})
		Ses.gurultu("tis", 1.6, .92, .16, .8)
	else: Ses.gurultu("tis", 1.1, .95, .24, .3)
	_efekt.append(f)
	return true

func _gaz_atar(e: Dictionary) -> bool: return (e.tip in BIBERLI or e.don == "gazatar") and not saglam(e).is_empty()

## Tek düğme, seçime bakmadan herkese işler: bütün ekipler elindeki biber gazını sıkar, gaz fişeği olan fişek atar. Yeniden basınca keser.
const BIBERLI := ["shield", "rapid", "crisis", "jasayis", "police", "warden", "gendarme", "yunus", "traffic", "k9", "civil", "responder"]
var biber_hep := false          # sonradan gelen ekip de katılır
var _biber_sn := 0.0
func gazcilar() -> Array: return ekipler.filter(_gaz_atar)
func biber_acik() -> bool: return biber_hep or ekipler.any(func(e): return e.don == "gazatar" and e.ates)
func biber_degis() -> void:
	var l := gazcilar()
	if l.is_empty(): return soyle("Sahada biber gazı taşıyan ekip yok.")
	var ac := not biber_acik()
	biber_hep = ac
	for e in l:
		if e.don == "gazatar":
			e.ates = ac
			e.verildi = ac
	if ac: baslat()
	Ses.telsiz()
	soyle(("Bütün ekipler" if l.size() > 1 else harf(l[0]) + " ekibi") + (" biber gazı sıkıyor." if ac else " gazı kesti."), 4)

func _biber_adim(dt: float) -> void:
	_biber_sn -= dt
	if not biber_hep or _biber_sn > 0 or kisiler.is_empty(): return
	_biber_sn = .3
	for e in ekipler:
		if e.don == "gazatar" or e.tup <= 0 or e.gaz > 0 or e.degis > 0 or not _gaz_atar(e) or geride(e): continue
		var g := saglam(e).filter(func(u): return u.tutsak == null and u.get("kap") == null)
		var en = null
		var m: float = GAZ.pepper[0] + 1.0
		for a in kisiler:
			if a.silah or a.git != 0 or a.gecikme > 0 or a.has("kapan") or sokak != null and sokak.siper(a) <= .4: continue
			if _efekt.any(func(f): return f.tur == "gaz" and f.p.distance_to(a.p) < 2.2): continue
			for u in g:
				var d: float = u.p.distance_to(a.p)
				if d < m:
					m = d
					en = a
		if en != null and gaz_at(en.p, e): return

## Birim seçili değilken gazı kalabalığa en yakın hazır ekip atar.
func _gazci():
	var en = null
	var m := 1e9
	for e in ekipler:
		if e.gaz > 0 or ikmal.kaldi(e) <= 0 or not _gaz_atar(e): continue
		var u: Vector2 = saglam(e)[0].p
		for a in kisiler:
			var d: float = a.p.distance_squared_to(u)
			if not a.silah and d < m:
				m = d
				en = e
	return en

func gaz_sec(ekip = null) -> void:
	if ekip == null and grup != "":
		for o in grup_ekip(): if o.gaz <= 0 and _gaz_atar(o): gaz_sec(o)
		return
	var e = ekip if ekip != null else secili_ekip()
	if e == null: e = _gazci()
	if e == null or e.gaz > 0: return
	if ikmal.kaldi(e) <= 0: return ikmal.neden()
	var en = null
	for a in kisiler: if not a.silah and (en == null or a.p.distance_squared_to(e.p) < en.p.distance_squared_to(e.p)): en = a
	if en == null or not gaz_at(en.p, e):
		if _mesaj_sn < 2.9: soyle("Hedef gaz menzilinin dışında.")

## Biber gazı topu: açıkken önündeki koniye püskürtür, tank boşalınca kendini doldurur.
const BIBER := {"menzil": 17.0, "aci": .3, "guc": 3.6, "bosal": 11.0, "dol": 5.0}
func _biber(a: Dictionary, dt: float) -> void:
	a.depo = a.get("depo", 100.0)
	var acik: bool = a.su or satir != null and satir.yontem == "gas"
	var m: float = BIBER.menzil + (5.0 if sokak != null else 0.0)
	var h = _taret_hedefi(a, m) if acik and not a.get("dolum", false) else null
	if h == null:
		a.depo = minf(100, a.depo + BIBER.dol * dt)
		if a.depo > 45: a.dolum = false
		return
	a.nisan = h.p
	# Taret dönmeden gaz etki etmez.
	if absf(wrapf(_yone(h.p - a.p) - a.get("tyon", _yone(h.p - a.p)), -PI, PI)) > .2: return
	a.depo = maxf(0, a.depo - BIBER.bosal * dt)
	if a.depo <= 0:
		a.dolum = true
		soyle("Biber gazı tankı boşaldı. Basınç doluyor.")
	a.su_sn = .3
	a.su_kim = h
	a.bek -= dt
	if a.bek <= 0:
		a.bek = 5.0
		gaz_say += 1
		if gerginlik >= 0: gerginlik = minf(100, gerginlik + 3.5)
		Ses.gurultu("tis", 2.6, .85, .26, .1)
	var y: Vector2 = (h.p - a.p).normalized()
	for x in kisiler:
		var f: Vector2 = x.p - a.p
		if x.silah or f.length() > m + 2 or absf(y.angle_to(f)) > BIBER.aci: continue
		x.can -= BIBER.guc * dt * (1.0 if tur != "op" else .35) * (sokak.siper(x) if sokak != null else 1.0)
		x.it = maxf(x.it, .5)
		if x.et != "cop" or x.et_sn <= 0:
			x.et = "gaz"
			x.et_sn = 1.8
		x.itme = (x.itme + y * dt * 1.8).limit_length(1.7)

## Ses yayını: önündeki dar açıda herkesi durdurur, gazdan daha az gerginlik üretir.
func _ses_yayini(a: Dictionary, dt: float) -> void:
	a.bek -= dt
	if not a.su or a.bek > 0: return
	var h = _taret_hedefi(a, 20.0 + (5.0 if sokak != null else 0.0))
	if h == null: return
	a.nisan = h.p
	if absf(wrapf(_yone(h.p - a.p) - a.get("tyon", _yone(h.p - a.p)), -PI, PI)) > .2: return
	a.bek = 6.0
	a.dalga = true
	Ses.ton(760, 1180, .9, .16)
	if gerginlik >= 0: gerginlik = minf(100, gerginlik + 1)
	var y: Vector2 = (h.p - a.p).normalized()
	for x in kisiler:
		var f: Vector2 = x.p - a.p
		if x.silah or f.length() > 22.0 + (5.0 if sokak != null else 0.0) or absf(y.angle_to(f)) > .5: continue
		x.can -= (3.2 if tur != "op" else .5) * (sokak.siper(x) if sokak != null else 1.0)
		x.it = maxf(x.it, 1.6)
		if x.et != "cop" or x.et_sn <= 0:
			x.et = "ses"
			x.et_sn = 1.9
		x.itme = (x.itme + y * .5).limit_length(1.6)

func _taret_hedefi(a: Dictionary, m: float):
	var en = null
	for h in kisiler:
		if h.git > 0 or h.silah or h.gecikme > 0 or h.has("bekle"): continue
		var d: float = h.p.distance_to(a.p)
		if d < m:
			m = d
			en = h
	return en

## Karttan ya da üstüne dokunarak seçilen araçlar.
func kumandali(a: Dictionary) -> bool: return a.tip == 1 or a.hava and not a.tip in Yangin.UCAKLAR or yangin != null and a.tip in Yangin.POMPA or a.tip in Oyun.KUMANDALI and tur in ["fight", "guard", "op", "street", "savun"]

func su_ac() -> void:
	if araba_secili != null and araba_secili.tip in [37, 39]:
		araba_secili.su = not araba_secili.su
		if araba_secili.tip == 37: soyle("Biber gazı topu açık. Önündeki koniye püskürtür." if araba_secili.su else "Biber gazı kapalı.")
		else: soyle("Ses yayını açık. Altı saniyede bir dalga gönderir." if araba_secili.su else "Ses yayını kapalı.")
		return
	if araba_secili != null and araba_secili.tip in Araclar.SILAHLI:
		araba_secili.su = not araba_secili.su
		return soyle("Kule boya topu atıyor. Menzil 19 metre." if araba_secili.su else "Kule ateşi kesti.")
	if araba_secili != null and araba_secili.tip == 1:
		araba_secili.su = not araba_secili.su
		soyle("Su açık. Menzildeki kalabalık geri itilir." if araba_secili.su else "Su kapalı.")

func hava_modu() -> void:
	if araba_secili == null: return
	araba_secili.destek = not araba_secili.destek
	soyle("Helikopter kalabalığı izliyor." if araba_secili.destek else "Helikopter konumunda bekliyor.")

func arac_yuru(p: Vector2) -> void:
	var a = araba_secili
	if a == null: return
	if sokak != null and not a.hava: return soyle("Araçlar hatla birlikte ilerler.")
	a.destek = false
	if yangin != null and a.tip == Yangin.HELI: return yangin.heli_at(p)
	if a.hava:
		a.yol = [p]
		return
	var h := yola_cek(p)
	if yangin != null and yangin.orman:      # araç orman yollarından çıkmaz
		a.elle = true
		return yangin.yola_sur(a, p)
	if savunma != null:
		h = Savunma.cek(p, _olcu(a.tip).x * .5 + .3)
		return yerlestir(a, h, _yone(Savunma.cephe(h)))
	var y := _dolan(a.p, h, a, _olcu(a.tip).x * .5 + .3, true) if _acik(a.p) and _acik(h) and not _alp else yol(a.p, h)
	a.yol = _yumusat(a.p, y)
	a.hp = h
	a.ha = _yone(h - (y[-2] if y.size() > 1 else a.p))
	manevra(a)

func odaya(i: int) -> void:
	var e = secili_ekip()
	if tur != "bina": return
	if kusatma != null and kusatma.dis: kusatma.gir()
	if joh != null and joh.nis_sec: return joh.nisanci_sec(i)
	if e == null: return
	if e.has("cev"): e.cev = -1
	e.yedek = false
	for o in ekipler: if not is_same(o, e) and o.kapi == i: return soyle("Bu kapıda başka bir tim var.")
	if noktalar[i].tamam: return soyle("Bu oda temizlendi.")
	baslat()
	baskin.kapiya(e, i)
	soyle("%s timi %s kapısına gidiyor, varınca girecek." % [harf(e), noktalar[i].ad])

## Yerini alan timler beklemeden girer.
func iceri_gir() -> void:
	if kusatma != null and kusatma.dis: return kusatma.gir()
	baskin.hemen = true

## Giriş üç adımdır: kapıda sesli uyarı, içeri flaş, sonra giriş.
func gir_simdi(timler: Array) -> void:
	var l := timler.filter(func(e): return e.kapi >= 0 and not e.has("ihtar"))
	if l.is_empty() and not timler.any(func(e): return e.has("ihtar")): soyle("Önce bir tim seç ve odaya dokun.")
	for e in l: baskin.ihtar(e)

## Uyarısı yapılmış timler odaya girer.
func dal(timler: Array) -> void:
	var n := 0
	for e in timler:
		if e.kapi < 0: continue
		var nk: Dictionary = noktalar[e.kapi]
		nk.acik = true
		nk.bilinen = true
		if alarm < 0: alarm = 0.0
		# Aynı anda girilen odalarda şüpheliler hazırlıksız yakalanır; flaş süreyi uzatır.
		nk.sersem = .8 if alarm < 2.5 else 0.0
		if joh != null:
			nk.sersem = joh.saskinlik() + (0.0 if joh.alarmda else nk.sersem)
			joh.nisanci_ates(e.kapi)
		var duvardan: bool = joh != null and joh.giris(e) == "duvar"
		if e.get("sessiz", false): nk.sersem += 2.0 if alarm < 2.5 else 1.5      # haber almadan yakalanırlar
		if e.get("flas", false):
			nk.sersem += 2.4
			flas_patla(nk.p + Vector2(0, -.4))
			baskin.flas_sonu(e.kapi)
		nk.sersem *= plan.get("saskin", 1.0)
		if plan.get("nis", -1) == e.kapi and plan.get("nis_kat", -1) != asama_no: _nisanci_vur(kisiler.filter(func(a): return a.nokta == e.kapi and a.can > 0 and not a.has("lider")))
		# Sersemleyen ya da silahını kaldırmayan kişiye ateş edilmez: teslim olması için süre tanınır.
		nk.serbest = _zaman + (.9 if e.get("sessiz", false) else maxf(.9, nk.sersem * .8))
		if duvardan: joh.patlat(e, e.kapi)
		else: _kapi_ac(e.kapi)
		baskin.yayil(e, e.kapi)
		kapi.uygula(e.kapi)
		e.erase("giris_t")
		e.kapi = -1
		n += 1
	if n: 
		baslat()
		if joh != null: joh.esgudum = maxi(joh.esgudum, n)
		if kusatma != null: kusatma.kacis()
		soyle("%d tim içeri giriyor." % n)
		Ses.ton(180, 60, .3)

## Plandaki nişancının tek atışı (binada her katta bir).
func _nisanci_vur(hedefler: Array) -> void:
	if hedefler.is_empty(): return
	var a: Dictionary = hedefler.pick_random()
	a.can = 0.0
	plan.nis_kat = asama_no
	plan.erase("nis_acik")
	_ates(a.p + Vector2(0, 14), a.p, false)
	seslen(a.p, "Nişancı!", 2.5, Color("8a6100"))
	soyle("Nişancı bir silahlıyı etkisizleştirdi.", 3.5)

## Operasyonda yardım bekleyen, henüz kimse yollanmamış ilk ihbar.
func bekleyen_is():
	for j in isler:
		if j.bas < 0 or j.tamam: continue
		if j.tur in ["post", "bus"]:
			if j.ekip == null: return j
		elif j.tur == "air":
			if not araclar.any(func(h): return h.hava and (h.p.distance_to(j.p) < 6 or not h.yol.is_empty() and h.yol[-1].distance_to(j.p) < 1)): return j
		elif j.arac == null: return j
	return null

func ise_gonder(j: Dictionary) -> void:
	if j.tamam or j.bas < 0: return
	if HIZMET.has(j.tur) and j.arac == null:
		var p: Vector2 = j.p
		j.arac = {"tip": HIZMET[j.tur], "hz": 12.0, "p": p + Vector2(signf(p.x + .1) * 30, 0), "yol": [p + Vector2(3.4, 0)], "yon": 0.0, "hareket": false, "dugum": null}
		j.arac.dugum = _arac_dekor(HIZMET[j.tur], j.arac.p, 0)
	if j.tur == "air":
		var h := araclar.filter(func(a): return a.hava)
		if h.is_empty(): _arac_gonder(5, araclar.size(), false)
		h = araclar.filter(func(a): return a.hava)
		h[0].destek = false
		h[0].yol = [j.p]
	if j.tur in ["post", "bus"]:
		# Ekip seçili değilse boştaki en yakın ekip gider.
		var e = secili_ekip()
		if e == null:
			for o in ekipler:
				if o.is != null or saglam(o).size() < 2 or o.tip in ["medic", "fire", "eod"]: continue
				if e == null or o.p.distance_to(j.p) < e.p.distance_to(j.p): e = o
		if e == null: return soyle("Boşta ekip yok. Telsiz’den destek iste.")
		ekip_yuru(e, j.p + Vector2(0, 1.5))
		e.is = j
		j.ekip = e
	Ses.siren()
	soyle(j.yer + " için destek yola çıktı.")

func soyle(t: String, sn := 3.0) -> void:
	mesaj = t
	_mesaj_sn = sn
	for x in SOZLU:
		if t.contains(x[0]):
			Ses.saha(x[1])
			break


## Ekrandaki iletiyle birlikte duyulan saha sözü (ses/saha).
const SOZLU := [["BOMBA", "bomba"], ["Temas", "temas"], ["PUSU", "temas"], ["görevli yaralandı", "yaralimiz"], ["görevli vuruldu", "yaralimiz"], ["Yaralı var", "yaralimiz"],
	["Ambulans yolda", "ambulans_yolda"], ["İkinci ambulans yolda", "ambulans_yolda"], ["Takviye komando", "destek_yolda"], ["Helikopter çağrıldı", "heli_geliyor"], ["helikopteri havada", "heli_geliyor"],
	["helikopter havada", "heli_geliyor"], ["ekibi aleve", "hortum"], ["ekip aleve", "hortum"], ["sivil yaralandı", "sivil_uyari"], ["Sivil yaralandı", "sivil_uyari"],
	["Gerginlik tavan", "dagilin"], ["Kaçmaya çalışan", "supheli_tamam"], ["Şüpheli teslim", "supheli_tamam"], ["Elebaşı gözaltında", "supheli_tamam"],
	["Şüpheli etkisiz", "supheli_tamam"], ["rehine serbest", "rehine_tamam"], ["alevlendi", "yangin_ihbar"], ["Kamp temiz", "bolge_temiz"]]


# --- Simülasyon --------------------------------------------------------------

func beceri() -> float:
	var g := 0.0
	if satir != null: g = Oyun.amir_gucu(satir.amir, satir) * (1.6 if Oyun.amir_uygun(satir.amir, satir) else .6)
	return (1 + Oyun.etki("egitim")) * (1 + g) * (1.15 if araclar.any(func(a): return a.tip == 29 and a.indi) else 1.0)

func herkes() -> Array:
	var a := []
	for e in ekipler: for u in e.u: if not u.yere: a.append([u, e])
	return a

## Açılış filminde yalnız görüntü oynar: saat, hasar ve emirler ilerlemez.
func canlandir(dt: float) -> void:
	_ara = false
	_art = 0.0
	_zaman += dt

## Film aracı yer değiştirince tekerlek ve yön hesabı eski konuma göre savrulmasın.
func konvoy_tasi() -> void:
	for a in araclar:
		if not a.has("g"): continue
		a.g.arka += a.p - a.g.son
		a.g.son = a.p
		a.g.hz = 0.0
		a.g.ivme = 0.0

## Açık sürümün saha hileleri.
func _hileler() -> void:
	if not Oyun.hile("cephane"): return
	for e in ekipler:
		# Gaz ayrı hiledir; açık değilse tüp ve fişek sayılıdır.
		if Oyun.hile("gaz"):
			e.gaz = minf(e.gaz, 2.0)
			e.tup = 99
		for m in e.mermi: if m != "gaz" or Oyun.hile("gaz"): e.mermi[m] = maxi(e.mermi[m], 99)
	for a in araclar:
		a.gaz = minf(a.get("gaz", 0.0), 2.0)
		if a.has("depo"): a.depo = 100.0
	if tur == "bina": flas_hak = 9
	if joh != null: joh.patlayici = maxi(joh.patlayici, 4)
	if tur in ["guard", "street", "savun"] or op >= 0: bariyer_hak = 9

func hemen_kazan() -> void:
	if asama == "son": return
	if op >= 0: _op_son(true)
	else: _sonuc(true)

## Kurallar saniyede 30 sabit adımla işler, çizim ekran hızında akar. Araçlar iki adım arasında ara değerle çizilir.
const ADIM := 1.0 / 30.0
var _art := 0.0
var _evre := 0
var _ara := false
func ilerlet(dt: float) -> void:
	_ara = true
	_art += dt
	# Adımın iki yarısı ayrı karelere düşer; bütün iş tek kareye yığılıp takılma yapmaz.
	while asama != "son":
		if _evre == 1:
			if _art < ADIM * .5: break
			_evre = 0
			_adim_b(ADIM)
		else:
			if _art < ADIM: break
			for a in araclar: a.onc = a.p
			if ambulans != null: ambulans.onc = ambulans.p
			if saglik != null: for a in saglik.ekler(): a.onc = a.p
			for j in isler: if j.arac != null: j.arac.onc = j.arac.p
			_art -= ADIM
			_evre = 1
			_adim_a(ADIM)
	if asama == "son": _art = 0.0

func adimla(dt: float) -> void:
	_adim_a(dt)
	_adim_b(dt)

func _adim_a(dt: float) -> void:
	if asama == "son": return
	if Oyun.acik: _hileler()
	_zaman += dt
	_mesaj_sn -= dt
	while not _seri.is_empty() and _seri.any(func(x): return x[0] <= _zaman):
		for x in _seri.duplicate():
			if x[0] > _zaman: continue
			_seri.erase(x)
			if x.size() > 4: efekt.mermi_izi(x[4], efekt.v3(x[2], 1.15), x[3])      # araç kulesinden
			else: _ates(x[1], x[2], x[3])
	anons = maxf(0, anons - dt)
	for a in araclar.duplicate(): _arac_adimi(a, dt)
	if taktik != null: taktik.adim(dt)
	if karar != null: karar.adim(dt)
	if plan.get("nis_acik", false) and asama == "sahada" and saat > 6.0: _nisanci_vur(kisiler.filter(func(a): return a.silah and a.can > 0 and a.git == 0 and not a.has("lider")))
	if konvoy != null: konvoy.adim(dt)
	_govde_kur()
	for e in ekipler:
		e.gaz = maxf(0, e.gaz - dt)
		e.degis = maxf(0, e.degis - dt)
		e.itis = maxf(0, e.itis - dt)
		var h: float = 5.2 if e.tip in ["yunus", "responder", "medic", "warden", "rescue", "k9", "fire", "civil"] else (3.4 if _kalkanli(e) or e.tip in ["special", "joh", "joak", "eod"] else 4.2)
		for u in e.u:
			u.koru = maxf(0, u.koru - dt)
			if u.salla > 0:
				u.salla = maxf(0, u.salla - dt)
			if u.yere: continue
			u.at += dt
			if u.tutsak != null and u.mud <= 0:
				if _govde_alan.has_point(u.p): _arac_disi(u, dt)      # kelepçe takarken de aracın içinde durmaz
				continue
			if u.get("gec", 0.0) > 0:
				u.gec -= dt
				if u.gec <= 0: u.ic = false
				u.hareket = false
				continue
			var once: Vector2 = u.p
			if yangin != null and yangin.tut(u, e): pass
			elif izler(e, u): _izle(u, 3.4, dt)
			else: _yuru(u, (4.2 if u.gorev.has("bek") else 3.0) if u.gorev != null else (4.9 if tur == "bina" and (e.kapi >= 0 or e.nokta >= 0) else 2.3 if sokak != null and e.get("hatta", true) and u.tutsak == null and u.get("kap") == null and not u.yol.is_empty() and u.p.distance_to(u.yol[-1]) < 1.6 else ((5.2 if u.get("kos", 0.0) > _zaman else h) if u.get("kap") == null else Gozalti.KOSU)) * u.get("tempo", 1.0), dt)
			if u.gorev != null and tur == "bina" and not u.gorev.has("bek"): u.gorev.p = u.gorev.p.lerp(u.p - Vector2(sin(u.yon), cos(u.yon)) * -.75, minf(1, dt * 8))
			if u.p != once: engel.carp(u, once, dt, 3)
			elif u.yol.is_empty() and u.tutsak == null and not u.has("uzan"): engel.dur(u, dt, .3)
			if _govde_alan.has_point(u.p) or u.get("sik", 0.0) > 0: _arac_disi(u, dt)
	if ambulans != null: _saglik(dt)
	if saglik != null: saglik.adim(dt)
	if kurtarma != null: kurtarma.adim(dt)
	if tarama != null: tarama.adim(dt)
	_efektler(dt)
	gozalti.adim(dt)
	_biber_adim(dt)
	ikmal.adim(dt)
	_sahneler(dt)
	halk.adim(dt)
	if kusatma != null: kusatma.adim(dt)
	if baskin != null: baskin.adim(dt)
	if tahliye != null: tahliye.adim(dt)      # yürüyüşten sonra: taşıyanların yerini o belirler
	_bak -= dt
	if _bak <= 0:
		_bak = .3
		_bakis()
	if asama == "sahada" or tur == "op":
		saat += dt
		_tik += dt
		_kisi_yuru(dt)

func _adim_b(dt: float) -> void:
	if asama == "son": return
	if konvoy != null: return      # kalabalık kuralları yok; bitişi konvoy verir
	if asama == "sahada" or tur == "op":
		if tur != "op" and not _govde.is_empty():
			var ka := _govde_alan
			for a in kisiler: if a.git == 0 and (ka.has_point(a.p) or a.get("sik", 0.0) > 0) and not a.has("bekle"): _arac_disi(a, dt)
		if tur in ["fight", "guard"]:
			dovus.esle(dt)
			dovus.es_vur()
		dovus.adim(dt)
		if _tik >= .1:
			_kurallar(_tik)
			_tik = 0.0
		bicak.adim(dt)
		if tur in ["fight", "guard", "street", "savun", "op"]: duzen.adim(dt)
		if tur in Havaya.KAPSAM: havaya.adim(dt)
		if satir != null and not tur in ["op", "savun"]:
			if not bicak.aktif(): gelisme.adim(dt)      # iki acil olay üst üste binmez
			if mizac == "gezgin": _gezgin_adim(dt)
	if not tur in ["op", "savun"] and asama == "sahada": _bitis(dt)

## Gezgin kalabalık arada bir topluca yer değiştirir.
func _gezgin_adim(dt: float) -> void:
	_gezgin -= dt
	if _gezgin > 0 or kisiler.size() < 4: return
	_gezgin = randf_range(13, 20)
	var m := Vector2.ZERO
	for a in kisiler: m += a.ev / kisiler.size()
	var h := Vector2(randf_range(-9, 9), randf_range(-8, 3))
	if h.distance_to(m) < 5: h = Vector2(-signf(m.x + .1) * 8, m.y)
	for a in kisiler:
		if a.git != 0: continue
		a.ev += h - m
		a.gel = true
	soyle("Kalabalık yer değiştiriyor.")

## Cop hedefe değdiği anda hasar işlenir; savrulma ve sesi dövüş düzeni verir.
func _cop_degdi(a: Dictionary, guc: float) -> void:
	if a.can <= 0 or a.git != 0: return
	a.can -= 1.45 * guc
	cop_say += 1

## Yakındaki görevli önündekine vurur: kalkanlı iter ya da copla vurur, uzun silahlı iter.
func dovus_polis(x: Array, a: Dictionary, bek := 1.0) -> void:
	var u: Dictionary = x[0]
	if x[1].tip in ["medic", "liaison", "traffic", "civil"] or u.salla > 0 or u.get("dv_bek", 0.0) > _zaman or u.tutsak != null or dovus.mesgul(a): return
	var k := _kalkanli(x[1])
	var ne := "itis" if x[1].tip in SALDIRI and not k else ("kalkan" if k and randf() < .45 else "cop")
	if dovus.basla(u, a, ne): u.salla = .9
	u.dv_bek = _zaman + randf_range(1.1, 2.4) * bek

## Kalabalıktan biri görevliye saldırır; darbe değince f işler.
func dovus_halk(a: Dictionary, x: Array, f := Callable()) -> bool:
	return a.et_sn <= 0 and dovus.basla(a, x[0], dovus.tip(a, _isyan_esya(a.no) if _isyan() else ""), _kalkanli(x[1]), f)

## Duran görevlileri en yakın hedefe çevirir.
func _bakis() -> void:
	# Yakınlık sıkışık dizilerde ölçülür; kalabalıkta kişi başına sözlük okumak takılma yapıyordu.
	var kl := []
	var kp := PackedVector2Array()
	for a in kisiler:
		a.pol = null
		a.pd = 99.0
		if a.git != 0 or a.gecikme > 0: continue
		kl.append(a)
		kp.append(a.p)
	var kd := PackedFloat32Array()
	kd.resize(kl.size())
	kd.fill(99.0 * 99.0)
	var kk := []
	kk.resize(kl.size())
	for x in herkes():
		var u: Dictionary = x[0]
		u.hed = null
		u.hk = null
		u.hd = 99.0
		var up: Vector2 = u.p
		var en := 99.0 * 99.0
		var ei := -1
		for i in kp.size():
			var d := kp[i].distance_squared_to(up)
			if d < en:
				en = d
				ei = i
			if d < kd[i]:
				kd[i] = d
				kk[i] = u
		if ei >= 0:
			u.hd = sqrt(en)
			u.hed = kp[ei]
			u.hk = kl[ei]
		if tur in ["crash", "fire"]:      # aramada kayıplara bakılmaz, yeri belli olur
			for s in isaretler:
				if s.tamam: continue
				var d: float = s.p.distance_to(u.p)
				if d < u.hd:
					u.hd = d
					u.hed = s.p
		if u.hed != null and not u.hareket and u.tutsak == null and u.get("kap") == null and u.hd < (MENZIL_BAK if taktik != null and x[1].tip in SALDIRI else 16.0) and u.salla <= 0 and u.at > 1.3: u.yon = _yone(u.hed - u.p)
		# Cop emrinde görevli hedefe sokulur; grup merkezinden fazla uzaklaşmaz.
		if u.get("kap") == null and duzen.kip() == "" and tur in ["street"] and u.hk != null and u.get("kos", 0.0) < _zaman and not u.has("hav") and (satir.yontem == "baton" or x[1].don == "cop" and x[1].ates) and x[1].izin and (x[1].nokta >= 0 or sokak != null and sokak.siper(u.hk) == 1) and x[1].mod != "bekle" and u.yol.is_empty() and u.salla <= 0 and u.tutsak == null and not x[1].tip in ["medic", "liaison"]:
			if u.hd > 1.7 and u.hd < 6 and u.hk.p.distance_to(x[1].p) < 7: u.yol = [u.hk.p + (u.p - u.hk.p).normalized().rotated((u.no % 4 - 1.5) * .7) * 1.35]
	for i in kl.size():
		if kk[i] == null: continue
		kl[i].pd = sqrt(kd[i])
		kl[i].pol = kk[i]

## Konvoyda öndeki araca yaklaşınca onun hızına iner.
func _takip(a: Dictionary) -> float:
	var v := 19.0
	if a.yol.is_empty(): return v
	var y: Vector2 = (a.yol[0] - a.p).normalized()
	for o in araclar:
		if o.hava or o.indi or is_same(o, a): continue
		var f: Vector2 = o.p - a.p
		var on := f.dot(y)
		if on <= .5 or on > 16 or absf(f.cross(y)) > 2.6: continue
		v = minf(v, maxf(1.0, o.hz + (on - 9.5) * 2.2))
	return v

## Arka kapıdan teker teker inerler; binada da aracın yanında kalkanlı önde kol olurlar.
func _sirayla_in(e: Dictionary, a: Dictionary, ilk := 0) -> void:
	var o := _olcu(a.tip)
	var arka: Vector2 = a.p + Vector2(sin(a.ha), cos(a.ha)) * (o.y * .5 + .6)
	var yan := -1.0 if a.p.x > 0 else 1.0
	e.yan = yan
	for j in e.u.size():
		var u: Dictionary = e.u[j]
		u.p = arka
		u.ic = true
		u.gec = .25 + (ilk + j) * .38
		u.yol = [arka + Vector2(cos(a.ha), -sin(a.ha)) * yan * (o.x * .5 + .9), Taktik.kol(a.p, a.ha, o.y, o.x, yan, ilk + j, maxi(e.u.size() + ilk, Oyun.veri.koltuk[a.tip]))]
	if tur == "bina": e.p = e.u[0].yol[-1]

func _arac_adimi(a: Dictionary, dt: float) -> void:
	a.gaz = maxf(0, a.gaz - dt)
	a.su_sn = maxf(0, a.su_sn - dt)
	if konvoy != null: return konvoy.arac_adimi(a, dt)
	if yangin != null and (a.tip == Yangin.HELI or a.tip in Yangin.UCAKLAR): return yangin.hava_adim(a, dt)
	_surus(a, 15.0 if a.hava else yangin.arac_hizi(a, dt) if yangin != null and yangin.orman else (2.3 if sokak != null and a.indi else _takip(a)), dt)      # toprak yolda ağır gidilir
	if a.hava:
		if a.destek and a.yol.is_empty() and not kisiler.is_empty() and randf() < dt:
			var h: Dictionary = kisiler.pick_random()
			if h.p.distance_to(a.p) > 6: a.yol = [h.p + Vector2(3, -2).rotated(a.sira * 2.1)]
		if tur == "search" and a.yol.is_empty(): baslat()      # helikopter yalnız yollanan yere gider
	if not a.yol.is_empty() or a.indi: return
	a.indi = true
	if a.tip in Araclar.SILAHLI and tur in ["savun", "street", "op"]: a.su = true
	if savunma != null and a.tip in [1, 37, 39]: a.su = true      # savunmada su kendiliğinden açılır, istenirse kapatılır
	var n: int = Oyun.veri.koltuk[a.tip]
	if savunma != null and a.tip in [3, 40]:
		bariyer_hak += 2
		baslat()
		if n == 0: return
	elif a.tip == 40:
		if sokak != null:
			bariyer_hak += 1
			return
		var p: Vector2 = Vector2(0, 2) if tur == "op" else (noktalar[duvarlar.size() % noktalar.size()].p + Vector2(0, 4.6) if not noktalar.is_empty() else a.p + Vector2(0, -6))
		for i in 3: _duvar(p + Vector2((i - 1) * 3.7, 0), 120.0, 0.0, Modeller.celik_panel(), 1.85)
		if tur == "guard": bariyer_hak += 3
		return
	if a.tip == 3 and savunma == null:
		if sokak != null:
			bariyer_hak += 1
			return
		var p: Vector2 = Vector2(-5 + duvarlar.size() * 10, 2) if tur == "op" else (noktalar[duvarlar.size() % noktalar.size()].p + Vector2(0, 4.4) if not noktalar.is_empty() else a.p + Vector2(0, -4))
		bariyer_koy(p)
		if tur == "guard": bariyer_hak += 3
		return
	if n == 0 or (a.hava and tur == "search"): return
	if a.tip == 27 and ambulans == null and tur != "bina":
		ambulans = a
		araclar.erase(a)
		if tur == "crash": _amb_git(_merkez + AMB_DURAK)
	var tip: String = Oyun.veri.ekip[a.tip]
	if satir != null and q.district == 2 and tip in ["police", "yunus"]: tip = "gendarme"
	var on: Vector2 = a.p + Vector2(-sin(a.ha), -cos(a.ha)) * (_olcu(a.tip).y * .5 + 1.6)
	# Baskında helikopter yanda bekler ama timini ön kapının önüne indirir.
	if a.hava and tur == "bina": on = Vector2(-2.0 if a.p.x < 0 else 2.0, 9.0)
	# Baskında tim ikiye bölünür: biri odaya girerken öbürü koridoru tutar.
	var iki: bool = tur == "bina" and tip in SALDIRI and n >= 6
	var e := _ekip_kur(tip, ceili(n / 2.0) if iki else n, on, a)
	if iki:
		var e2 := _ekip_kur(tip, n / 2, on, a)
		_harf_no -= 1
		e.es = e2
		e2.es = e
		for j in [e, e2]:
			j.hn = e.hn
			j.yari = 1 if is_same(j, e) else 2
		_sirayla_in(e2, a, e.u.size())
	if not secimsiz and secili_ekip() == null: secili = e.no
	Ses.telsiz()
	if tur in ["armed", "bina"] and not a.hava and giren(e): _sirayla_in(e, a)
	if tur == "bina" and joh == null and tip in ["joh", "joak", "special"]: flas_hak += 3
	if geride(e):
		# İtfaiye ve arama ekibi kendi aracının yanında bekler, kalabalığa ya da çatışmaya girmez.
		e.hatta = false
		e.mod = "bekle"
		if satir != null and satir.yontem != "": baslat()
		return
	if tur == "bina" and not giren(e) and e.tip != "medic":
		e.cevre = true
		e.cev = 0
		_diz(e, Vector2([-5.0, 5.0, -8.5, 8.5][e.no % 4], 11.5))
	if savunma != null: savunma.yerles(e)
	elif tur in ["guard", "bomb"]:
		if tur == "guard": _onlem_yerles(e)
		else: _bomba_yerles(e)
		baslat()
	elif tur in ["search", "crash", "fire"]:
		if not secimsiz and ekipler.size() == 1: secili = e.no
		if tur == "search": pass      # ekip emir bekler
		elif e.tip != "fire" or yangin == null: bolgeye(e, asama_no)      # itfaiye emir bekler
		baslat()
	elif satir != null:
		if satir.yontem == "":
			if not _sorul:
				_sorul = true
				emir_gerek.emit()
		else: emir(satir.yontem)
	else:
		e.hat_oto = true
		_hat_diz()

## Meydandaki ana hat: kalkanlılar önde, atıcılar arkasında, polis en geride. Gelen ekip hatta katılır, elle yürütülen ayrılır.
func _hat_diz() -> void:
	for x in duzen.yerler(ekipler.filter(func(o): return o.get("hat_oto", true) and o.is == null and not geride(o) and not saglam(o).is_empty()), Vector2(0, 3), 26.0):
		if not x[0].has("hat_oto") or x[0].p.distance_to(x[1]) > .4: ekip_yuru(x[0], x[1])
		x[0].hat_oto = true

func _vur(u: Dictionary, e: Dictionary, n: float) -> void:
	if u.yere or u.koru > 0 or Oyun.hile("zirh"): return
	n *= plan.get("hasar", 1.0)
	var k: float = (.82 if e.tip in ["soldier", "special", "joh", "joak", "komando"] else 1.0) * ((.6 if e.tip == "eod" else (.76 if _kalkanli(e) else (.92 if e.don != "" else 1.0)))) * (1 - Oyun.etki("depo"))
	for a in araclar: if a.hava and a.destek and a.p.distance_to(u.p) < 11: k *= .75; break
	for a in araclar: if a.tip == 40 and a.indi and a.p.distance_to(u.p) < 9: k *= .7; break
	if e.get("sok", false): k *= 1.2
	if oncu(e, u):
		k *= .42
		Ses.gurultu("cop", .08, .8, .35)
	u.can -= n * k * .65
	u.koru = .58
	if havaya != null: havaya.darbe(u, e)
	if u.can > 0: return
	u.can = 0.0
	u.yere = true
	u.erase("hav")
	u.yol = []
	if u.gorev != null:
		u.gorev.cikis = false
		u.gorev.erase("bek")
		u.gorev = null
	yarali += 1
	soyle("Bir görevli yaralandı!" if konvoy != null else "Yaralı var. Ambulans’a bas.")
	Ses.ton(250, 90, .34)

func _saglik(dt: float) -> void:
	_surus(ambulans, 17, dt)
	ambulans.bek -= dt
	if not ambulans.yol.is_empty(): return
	var uzak = null
	var mesgul := false
	for e in ekipler:
		for u in e.u:
			if u.can >= 100: continue
			if u.yere and tahliye != null and not tahliye.tedaviye_hazir(u): continue      # önce geriye taşınır
			if tur == "fire" and u.yere and tahliye.tasiniyor(u): continue      # ambulans yerinde bekler
			# Yangında taşıyacak kimse kalmadıysa sağlıkçı yaralıya yürür (BEKLEME sonrası).
			if tur == "bina" or tur == "fire" and u.yere and not u.get("disarda", false) and u.p.distance_to(ambulans.p) < 40.0 or u.p.distance_to(ambulans.p) < ((26.0 if u.yere else 13.0) if sokak != null else 19.0 if taktik != null else 8.2):
				u.can = minf(100, u.can + dt * ((7.5 if tur in ["bina", "armed"] else 20.0) if u.yere else (4.0 if tur in ["bina", "armed"] else 11.0)) * (1 + Oyun.etki("revir") + (.3 if Oyun.yapildi("hastane") else 0.0)))
				if u.yere and u.can >= 98: _kalk(u, e)
				elif u.yere: mesgul = true
			elif u.yere and (uzak == null or u.p.distance_to(ambulans.p) < uzak.p.distance_to(ambulans.p)): uzak = u
	if uzak != null and not mesgul and ambulans.bek <= 0 and tur != "crash":
		ambulans.bek = 2.0
		_amb_git(uzak.p + Vector2(2, 1))

func _kalk(u: Dictionary, e: Dictionary) -> void:
	u.yere = false
	u.can = 100.0
	u.koru = 4.0
	u.yol = duzen.donus(u, e)

func _kisi_yuru(dt: float) -> void:
	for a in kisiler:
		var once: Vector2 = a.p
		_kisi_adim(a, dt)
		if a.git > 0: continue
		if a.p != once: engel.carp(a, once, dt)
		else: engel.dur(a, dt)

func _kisi_adim(a: Dictionary, dt: float) -> void:
	a.it = maxf(0, a.it - dt)
	a.et_sn = maxf(0, a.et_sn - dt)
	if a.itme != Vector2.ZERO: a.itme = a.itme * exp(-1.3 * dt) if a.itme.length_squared() > .0004 else Vector2.ZERO
	if a.git > 0:
		a.git -= dt
		a.p += Vector2(signf(a.p.x + .01) * 2.2, -2.8) * dt
		a.yon = _yone(Vector2(signf(a.p.x + .01) * 2.2, -2.8))
		return
	if tur == "bina":
		if noktalar[a.nokta].sersem <= 0: _yuru(a, 4.4, dt)
		else: a.hareket = false
		return
	if savunma != null:
		savunma.yuru(a, dt)
		return
	if tur == "op":
		if a.gecikme > 0:
			a.gecikme -= dt
			return
		if dovus.yerde(a) or a.git > 0: return      # etkisiz kalan olduğu yerde kaybolur, yürüyüp duvara girmez
		var h: float = a.h * (-2.0 if a.it > 0 else (0.0 if a.blok > 0 else 1.0))
		a.blok = maxf(0, a.blok - dt)
		if a.yol.is_empty(): return
		var f: Vector2 = a.yol[0] - a.p
		var d := f.length()
		if d > .01:
			a.p += f / d * h * dt * (2.0 if absf(a.p.x) > 40 or a.p.y < -40 else 1.0)
			a.yon = atan2(-f.x, -f.y) + (PI if h < 0 and a.et != "su" else 0.0)
		if d < .5: a.yol.pop_front()
	elif a.gel:
		# Yolundaki cismi ve binayı dolanır; yer değişince yol yeniden bulunur.
		if a.get("gy_h") != a.ev:
			a.gy_h = a.ev
			a.gy = [a.ev] if tur == "bina" or sokak != null or savunma != null else yol(a.p, a.ev) if engel.kapali(a.p, a.ev) else engel.kacin(a.p, [a.ev])
		while a.gy.size() > 1 and a.p.distance_to(a.gy[0]) < .35: a.gy.pop_front()
		var f: Vector2 = (a.gy[0] if a.gy.size() > 1 else a.ev) - a.p
		var tut := false
		for d in duvarlar: if d.can > 0 and d.p.distance_to(a.p) < 2.3: tut = true
		if a.gy.size() <= 1 and f.length() < .3 or tut: a.gel = false
		else:
			a.p += f.normalized() * dt * (.5 if a.it > 0 else (3.6 if taktik != null else 2.3))
			a.yon = _yone(f)
		if tut: a.ev = a.p
	elif a.has("otur"):
		a.p = a.p.lerp(a.ev, minf(1, dt * 3))
		a.yon = PI
	elif not a.silah:
		if dovus.yerde(a): return
		var bak: Vector2 = Vector2(-a.taraf, 0) if a.taraf != 0 else Vector2(0, 1)
		var yer: Vector2 = a.ev + Vector2(.16 * cos(_zaman * .9 + a.no), .14 * sin(_zaman * .7 + a.no * 1.7))
		if a.get("es") != null:
			yer = dovus.es_yeri(a)
			bak = a.es.p - a.p
		elif a.pol != null and a.pd < 13: bak = a.pol.p - a.p
		if a.it > 0 and bak.length() > .05: yer -= bak.normalized() * .8
		# Araya giren görevli iki tarafı birbirinden uzaklaştırır; dibine girilen kişi yer açar.
		if a.pol != null and a.pd < 2.4:
			if a.taraf != 0 and satir != null and satir.yontem == "calm" and a.get("ayri", 0.0) < 2.0:
				a.ayri = a.get("ayri", 0.0) + dt * .55
				a.ev.x += a.taraf * dt * .55
			var ay: Vector2 = a.p - a.pol.p
			if ay.length() < .95 and ay.length() > .02: yer = a.p + ay.normalized() * .6
		var kork: bool = a.get("kork", 0.0) > _zaman
		if kork:
			# Havaya ateşten ürken, silahtan uzağa kaçar ve sırtını döner.
			var k: Vector2 = (a.ev - a.kork_p).normalized()
			yer = a.ev + k * a.kork_u
			bak = k
		a.p = a.p.lerp(yer, minf(1, dt * 2.6))
		a.yon = _yone(bak)
		if a.can < a.top * .4: a.yon += 1.4 if a.no % 2 else -1.4

## n > 1: otomatik silahla seri atış. Kalan mermiler kısa aralıkla çıkar.
var _seri := []
func _ates(a: Vector2, b: Vector2, kirmizi: bool, n := 1) -> void:
	for i in range(1, n): _seri.append([_zaman + i * .085, a, b + Vector2(randf_range(-.35, .35), randf_range(-.35, .35)), kirmizi])
	efekt.mermi_izi(efekt.v3(a, 1.38), efekt.v3(b, 1.15), kirmizi)
	Ses.gurultu("silah", .28, .35, .5)

func _kurallar(dt: float) -> void:
	var polis := herkes()
	match tur:
		"fight": _kavga(dt, polis)
		"armed": _silahli(dt, polis)
		"bina": _bina(dt, polis)
		"op": _operasyon(dt, polis)
		"guard":
			_onlem(dt, polis)
			_kavga(dt, polis)
		"street":
			sokak.adim(dt, polis)
			_kavga(dt, polis)
		"savun": savunma.adim(dt, polis)
	if asama == "son": return
	if tur in ["fight", "guard", "street", "savun"]: _duvarlar(dt, polis)
	if tur in ["fight", "guard", "op", "street", "savun"]: _plastik_ates(dt)
	if tur in ["search", "crash", "bomb"]: _isaretleme(dt, polis)
	if tur == "fire": yangin.adim(dt, polis)
	if tur in ["fight", "guard"] and q.count >= 12 or tur in ["op", "street", "savun"]: _firlat(dt, polis)
	for a in araclar:
		if a.tip == 1 and a.su and (a.yol.is_empty() or sokak != null and a.indi): _su(a, dt)
		if a.tip in Araclar.TARET and a.indi and tur in ["fight", "guard", "op", "street", "savun"]:
			if a.tip == 37 and (a.yol.is_empty() or sokak != null): _biber(a, dt)
			elif a.tip == 39 and (a.yol.is_empty() or sokak != null): _ses_yayini(a, dt)
			if a.tip != 37 or a.su_sn <= 0:
				var th = _taret_hedefi(a, 26.0)
				if th != null: a.nisan = th.p
				if a.tip in Araclar.SILAHLI: _boya_topu(a, th, dt)
	var hekim := polis.filter(func(x): return x[1].tip == "medic")
	if not hekim.is_empty():
		for e in ekipler:
			for u in e.u:
				if u.can < 100 and hekim.any(func(x): return x[0].p.distance_to(u.p) < 5.5):
					u.can = minf(100, u.can + dt * 13)
					if u.yere and u.can >= 88: _kalk(u, e)

## Kulenin namlu ucu, dünyada.
func namlu(a: Dictionary) -> Vector3:
	var k: Vector3 = Basis(Vector3.UP, a.yon) * Araclar.taret_yeri(a.tip) + Basis(Vector3.UP, a.get("tyon", a.yon)) * Araclar.TARET[a.tip][1]
	return Vector3(a.p.x, 0, a.p.y) + k

## Taret hedefe döndü mü?
func nisanda(a: Dictionary, p: Vector2) -> bool: return absf(wrapf(_yone(p - a.p) - a.get("tyon", _yone(p - a.p)), -PI, PI)) < .14

## Zırhlının kulesi kalabalığa boya topu atar: geri iter, direnci biraz kırar, yaralamaz.
func _boya_topu(a: Dictionary, h, dt: float) -> void:
	a.bek -= dt
	if not a.su or a.bek > 0 or h == null or h.p.distance_to(a.p) > 19 or not nisanda(a, h.p): return
	a.bek = randf_range(.85, 1.2)
	if a.has("g"): a.g.tep = .55
	efekt.mermi_izi(namlu(a), efekt.v3(h.p, 1.0), true)
	Ses.gurultu("pop", .12, .4, .45)
	h.can -= 4.5 if tur != "op" else .6
	h.et = "cop"
	h.et_sn = .5
	h.it = maxf(h.it, .7)
	h.itme = (h.itme + (h.p - a.p).normalized() * .25).limit_length(1.4)

func _su(a: Dictionary, dt: float) -> void:
	for f in _efekt: if f.tur == "ates" and f.p.distance_to(a.p) < 14: f.t += dt * 6
	if sokak != null and sokak.su(a, dt): return
	if savunma != null and savunma.su(a, dt): return
	a.bek -= dt
	if a.bek > 0: return
	for h in kisiler:
		if h.git > 0 or h.p.distance_to(a.p) > 13: continue
		a.bek = 2.6
		a.su_sn = 2.7
		a.su_kim = h
		for x in kisiler:
			if x.p.distance_to(h.p) < 3:
				x.can -= .7 if tur == "op" else 5.0
				x.it = 1.0
				x.et = "su"
				x.et_sn = 1.5
				x.itme = (x.itme + (x.p - a.p).normalized() * 1.5).limit_length(2.4)
		if gerginlik >= 0: gerginlik = minf(100, gerginlik + 1.2)
		Ses.gurultu("su", 2.4, .7, .2)
		return

func _firlat(dt: float, polis: Array) -> void:
	_atis -= dt
	if _atis > 0 or kisiler.is_empty() or polis.is_empty(): return
	_atis = .4
	for j in 12:
		var a: Dictionary = kisiler.pick_random()
		if a.git > 0 or a.it > 0 or a.has("otur") or a.has("bekle"): continue
		var h = null
		for x in polis: if x[0].p.distance_to(a.p) < (11 if savunma == null else 14): h = x; break
		if h == null: continue
		var s: String = ["tas", "sopa", "ates", "tas", "sopa", "tas"][_atis_no % 6]
		_atis_no += 1
		a.at = _zaman
		a.yon = _yone(h[0].p - a.p)
		var hd: Vector2 = h[0].p
		if sokak != null:
			var tm = sokak.toma_hedefi()
			if tm != null: hd = tm.p + Vector2(randf_range(-.8, .8), randf_range(-3.2, 0))
		_efekt.append({"tur": "at", "ne": s, "p": a.p, "h": hd, "t": 0.0, "sn": 1.6 if s == "ates" else 1.1})
		_atis = 1.5 if toplam >= 700 else (2.1 if toplam >= 360 else (2.6 if toplam >= 200 else 3.1))
		return

func _efektler(dt: float) -> void:
	for f in _efekt:
		if f.tur == "gaz" and f.gec < f.ucus:
			f.gec += dt      # kapsül havada, gaz henüz etkisiz
			continue
		f.t += dt
		if f.tur == "gaz":
			for a in kisiler:
				if a.p.distance_to(f.p) < f.r and not a.silah:
					a.can -= f.guc * dt / f.sn * (1.0 if tur != "op" else .4) * 2.2
					a.it = maxf(a.it, .5)
					if a.et != "cop" or a.et_sn <= 0:
						a.et = "gaz"
						a.et_sn = 2.2
					a.itme = (a.itme + (a.p - f.p + Vector2(.01, 0)).normalized() * dt * 1.6).limit_length(1.5)
		if f.tur == "ates" and f.t < f.sn:
			for x in herkes(): if x[0].p.distance_to(f.p) < 1.4: _vur(x[0], x[1], 13)
		if f.tur == "ses" and f.t >= f.sn: _patla(f.h)
		if f.tur == "flas" and f.t >= f.sn and taktik != null: taktik.flas_patladi(f.h)
		if f.tur == "at" and f.t >= f.sn:
			for x in herkes():
				if x[0].p.distance_to(f.h) > 1.2: continue
				_vur(x[0], x[1], {"tas": 48, "sopa": 54, "ates": 34}[f.ne])
				if f.ne != "ates": break
			if sokak != null: sokak.isabet(f.h, f.ne)
			efekt.sil(f)
			if f.ne == "ates":
				_efekt.append({"tur": "ates", "p": f.h, "t": 0.0, "sn": 5.8})
				efekt.leke(f.h, Vector2(3.2, 3.0), randf() * TAU, 60, Color(.05, .05, .06, .75))
				for i in 14: efekt.at("alev", efekt.v3(f.h, .2), efekt.rast(3.5) + Vector3(0, 3, 0), randf_range(.3, .6), .5, .15, Color.WHITE, 2, -5, 1)
				Ses.gurultu("alev", .7, .75, .4)
			else:
				efekt.toz(efekt.v3(f.h, .1), Vector3.ZERO, 5, Color(.75, .74, .7, .4), .7)
				Ses.gurultu("cop", .1, .45, .22)
	for f in _efekt:
		if f.t < f.sn: continue
		efekt.sil(f)
		for k in f.get("kap", []): efekt.sil(k)
	_efekt = _efekt.filter(func(f): return f.t < f.sn)

const MENZIL_YAKIN := 3.4
func _kavga(dt: float, polis: Array) -> void:
	var yontem: String = satir.yontem
	if yontem == "calm" and anons <= 0 and gerginlik > 25: anons_yap(true)      # sakinleştirirken megafonu ekip kendisi kullanır
	var yetkili := polis.filter(func(x): return x[1].izin and yontem != "wait" and yontem != "")
	var isi := 1.28 - .0078 * gerginlik
	var guclu: bool = q.count >= 12
	var ustun := araclar.filter(func(a): return a.hava)
	# Ekip ekip kutulanır: kişinin uzağındaki ekibin üyeleri tek tek ölçülmez.
	var yer_ := PackedVector2Array()
	var kutu := []          # [alan, ilk, son]
	for x in yetkili:
		var up: Vector2 = x[0].p
		if kutu.is_empty() or not is_same(kutu[-1][3], x[1]): kutu.append([Rect2(up, Vector2.ZERO), yer_.size(), 0, x[1], 1.45 if _kalkanli(x[1]) else (1.36 if x[1].tip == "warden" else 1.0), .18 if x[1].tip == "liaison" else 0.0, (yontem == "baton" or x[1].ates and x[1].don == "cop") and x[1].degis <= 0])
		kutu[-1][0] = kutu[-1][0].expand(up)
		yer_.append(up)
		kutu[-1][2] = yer_.size()
	# İçeri girilen düzende yalnız dibindekine etki edilir; uzaktan kimse yatışmaz.
	var menzil := MENZIL_YAKIN if duzen.kip() == "gir" else 6.35
	var guc_k := (.094 if guclu else .16) * (1.5 if duzen.kip() == "gir" else 1.0)
	for k in kutu: k[0] = k[0].grow(menzil)
	menzil *= menzil
	var yakin := PackedByteArray()
	yakin.resize(yer_.size())
	for a in kisiler:
		var n := 0
		var guc := 0.0
		var arac := 0.0
		var ilk = null
		var ap: Vector2 = a.p
		for k in kutu:
			if not k[0].has_point(ap): continue
			var once := n
			var cop: bool = k[6]
			for i in range(k[1], k[2]):
				var d := yer_[i].distance_squared_to(ap)
				if d > menzil: continue
				n += 1
				yakin[i] = 1
				if ilk == null or d < 3.2: ilk = yetkili[i]
				if cop and d < 3.24:
					var x: Array = yetkili[i]
					if x[0].salla > 0: continue
					if x[0].get("dv_bek", 0.0) <= _zaman and not dovus.yerde(a):
						var gc := 2.0 if x[1].don == "cop" else 1.0
						if dovus.basla(x[0], a, "cop", false, _cop_degdi.bind(a, gc)):
							x[0].salla = .95
							x[0].dv_bek = _zaman + randf_range(.95, 1.35)
							a.es = null
			guc += k[4] * (n - once)
			arac += k[5] * (n - once)
		if n == 0:
			a.can = minf(a.top, a.can + .3 * dt)
			continue
		var ek := (.45 if anons > 6 else 0.0) + (.26 if a.it > 0 else 0.0) + minf(arac, .42)
		if ustun.any(func(h): return h.p.distance_to(a.p) < 11): ek += .18
		var sp := sokak.siper(a) if sokak != null else 1.0
		a.can -= dt * (.68 + minf(.88, guc * guc_k) + ek) * isi * beceri() * sp
		if sp < 1: continue
		for d in duvarlar: if d.can > 0 and d.p.distance_to(a.p) < 5: a.it = maxf(a.it, .2)
		a.bek -= dt
		if a.bek <= 0 and ilk != null and not a.has("otur") and ilk[0].p.distance_to(a.p) < 2.6:
			a.bek = (5.0 if yontem == "calm" else 3.6) if dovus_halk(a, ilk, _vur.bind(ilk[0], ilk[1], 11.0)) else .15
	if yontem == "baton":
		for e in ekipler:
			if e.izin and e.don == "kalkan" and e.itis <= 0 and e.degis <= 0 and kisiler.any(func(a): return (duzen.kip() != "" or a.p.distance_to(e.p) < 6) and saglam(e).any(func(u): return u.p.distance_to(a.p) < 3)): _kalkan_it(e)
	if yontem == "gas":
		for e in ekipler:
			if e.izin and e.gaz <= 0 and _gaz_atar(e):
				for a in kisiler: if a.p.distance_to(saglam(e)[0].p) < 6: gaz_at(a.p, e); break
	var biten := kisiler.filter(func(a): return a.can <= 0)
	kisiler = kisiler.filter(func(a): return a.can > 0)
	for a in biten: _ayril(a)
	cozulen += biten.size()
	_gerginlik(dt, yakin.count(1), yetkili, yontem)
	for i in noktalar.size():
		var n: Dictionary = noktalar[i]
		if n.tamam or n.get("bekliyor", false) or kisiler.any(func(a): return a.nokta == i): continue
		if n.tur < n.turlar:
			if n.sonra == 0:
				n.sonra = saat + 7
				soyle("%s · %d. dalga 7 sn sonra geliyor." % [n.ad, n.tur + 1])
			elif saat >= n.sonra: _toplan(n)
			continue
		n.tamam = true
		if noktalar.size() > 1: soyle(n.ad + " güvenli.")
		for e in ekipler: if e.nokta == i:
			e.nokta = -1
			e.bosta = saat
	_bostakiler()
	# Görevli ekip bölgede uzakta kalanlara yaklaşır.
	for e in ekipler:
		if duzen.kip() in ["gir", "hat"]: break
		if e.nokta < 0 or e.mod == "bekle" or not e.izin or sokak != null and not noktalar[e.nokta].get("bekliyor", false) and kisiler.is_empty(): continue
		var s := saglam(e)
		if s.is_empty() or s.any(func(u): return not u.yol.is_empty() and u.tutsak == null and u.get("kap") == null): continue
		for a in kisiler:
			if a.nokta == e.nokta and not a.gel and not s.any(func(u): return u.p.distance_to(a.p) < 5.9):
				_diz(e, a.p + Vector2(0, 1.5))
				break
	if vip != null and not vip.tamam:
		var engel := noktalar.any(func(n): return not n.tamam and n.p.x - vip.p.x < 10)
		if not engel and not polis.is_empty(): vip.p.x += dt * 3.2
		if vip.p.x > 76: vip.tamam = true

func _gerginlik(dt: float, yakin: int, yetkili: Array, yontem: String) -> void:
	if kisiler.is_empty(): return
	var ort := clampf(yakin * 2.3 / kisiler.size(), 0, 1)
	var d := 1.9 * (1 - ort) - .85 * ort - minf(1.2, yetkili.filter(func(x): return x[1].tip == "liaison").size() * .4) - (1.0 if anons > 7 else 0.0)
	if yakin > 0 and yontem == "baton": d += 1.25
	d += .14 * lider_say()
	if araclar.any(func(a): return a.hava and a.destek): d -= .35
	d *= beceri() * Oyun.pay_zor() if d < 0 else Oyun.veri.zorluk[Oyun.k.zorluk][2]
	if d > 0: d *= plan.get("gergin", 1.0)
	gerginlik = clampf(gerginlik + d * dt, 0, 100)
	if gerginlik < 100: return
	if buyume >= 3:
		gerginlik = 92
		return
	buyume += 1
	gerginlik = 66
	var acik := range(noktalar.size()).filter(func(i): return not noktalar[i].tamam and (not tur in ["guard", "street"] or kisiler.any(func(a): return a.nokta == i)))
	if acik.is_empty(): return
	var i: int = acik.pick_random()
	var n := clampi(roundi(noktalar[i].n * .2), 3, 12)
	var aci := Vector2.from_angle(randf() * TAU) * 13
	for j in n:
		var a := _kisi(noktalar[i].p + Vector2((1 if j % 2 else -1) * (1.5 + j % 3 * .7), j / 2 * .7 - 1), kisiler[0].top, i)
		if sokak == null: a.taraf = 1 if j % 2 else -1
		a.p += aci
		if sokak == null and savunma == null and tur != "bina": a.p = engel.bosalt(yola_cek(a.p))
		if sokak != null:
			a.ev = sokak._yer(mini(i, sokak.barikatlar.size() - 1), randi() % 18) if i < sokak.barikatlar.size() and not sokak.barikatlar[i].kirik else noktalar[i].p + Vector2(randf_range(-3, 3), randf_range(-6, -4))
			a.p = a.ev + Vector2(0, -15)
		a.gel = true
	toplam += n
	soyle("Gerginlik tavan yaptı, %d kişi daha katıldı. Anons yap veya takviye iste." % n, 4)
	Ses.telsiz()

func otomatik(e: Dictionary, u: Dictionary) -> int: return 3 if e.tip in UZUN_SILAH and e.don == "" and not oncu(e, u) else 1

var _reh_sn := 0.0
## Çatışma uzadıkça ortada kalan siviller vurulur. Yarıdan çoğu yaralanırsa olay kaybedilir.
func _rehin(dt: float, catis: bool) -> void:
	if not catis: return
	_reh_sn += dt * (1.0 if satir.yontem == "gun" else .6)
	if _reh_sn < 34.0 * Oyun.pay_zor(): return
	_reh_sn = 0.0
	var r := isaretler.filter(func(s): return not s.tamam and not s.has("vuruk"))
	if r.is_empty(): return
	r[0].vuruk = true
	rehine_yarali += 1
	soyle("Çatışma uzadı, bir sivil yaralandı.", 4)
	if rehine_yarali * 2 > isaretler.size() and rehine_yarali > 1:
		neden = "Sivillerin çoğu yaralandı."
		_sonuc(false)

func _silahli(dt: float, polis: Array) -> void:
	taktik.catis(dt, polis)
	if asama == "son": return
	_teslim()
	if kisiler.is_empty():
		for s in isaretler:
			if s.tamam or polis.is_empty(): continue
			s.p.y += dt * 1.8
			s.il = clampf((s.p.y - noktalar[asama_no].p.y + 2) / 9, 0, 1)
			if s.il >= 1: s.tamam = true
		if isaretler.all(func(s): return s.tamam): _sonraki_asama()

func _teslim() -> void:
	var biten := kisiler.filter(func(a): return a.can <= 0)
	kisiler = kisiler.filter(func(a): return a.can > 0)
	if not biten.is_empty():
		for a in biten:
			if tur == "bina": baskin.teslim(a)
			else: _ayril(a)
		cozulen += biten.size()
		soyle("Şüpheli etkisiz, kelepçeleniyor." if tur == "bina" else "Şüpheli teslim oldu.")

func _sonraki_asama() -> void:
	if noktalar[asama_no].tamam: return
	noktalar[asama_no].tamam = true
	if asama_no + 1 >= noktalar.size(): return
	asama_no += 1
	if tur == "armed": _silahli_kur()
	else: _kaza_kur()
	soyle("%s · Ekipler yeni noktaya geçiyor." % noktalar[asama_no].ad, 4)
	if tur == "armed": return taktik.asama_basla()
	for e in ekipler: bolgeye(e, asama_no)

func _kapi_kur() -> void:
	for d in _kapilar: d.queue_free()
	_kapilar.clear()
	for i in 4:
		var b := Modeller.Kurucu.new()
		for y in [-.76, .76]:
			b.kutu(0, 0, y, .14, 1.15, 1.46, Color("7a4f30"))
			b.kutu(0, .3, y, .18, .5, 1.0, Color("93623e"))
			b.kutu(0, .55, -signf(y) * .16, .26, .07, .16, Color("d0a03a"))
		_kapilar.append(_dekor(b.bitir(), Vector2(signf(noktalar[i].p.x) * 2.45, noktalar[i].p.y), 0))

func _kapi_ac(i: int) -> void:
	var s := signf(noktalar[i].p.x)
	if noktalar[i].get("acik_kapi", false): return
	noktalar[i].acik_kapi = true
	engel.sil("Kapi%d" % i)
	_kapilar[i].rotation.z = -s * PI * .49
	_kapilar[i].position += Vector3(s * .2, .14, 0)
	efekt.toz(Vector3(s * 2.6, .5, noktalar[i].p.y), Vector3(s * 1.5, .5, 0), 8, Color(.75, .7, .62, .5), 1.4)
	Ses.gurultu("silah", .25, .3, .4)

## Keşif: kapıya yanaşan tim ve dron odadakileri görünür kılar. Alarmdan sonra bekletilen rehineler tehlikededir.
func _kesif(dt: float) -> void:
	for i in 4:
		var n: Dictionary = noktalar[i]
		n.sersem = maxf(0, n.sersem - dt)
		if n.bilinen: continue
		for e in ekipler: if e.kapi == i and e.u.all(func(u): return u.yere or u.yol.is_empty()): n.kesif += dt / (2.5 if joh == null or joh.giris(e) == "kapi" else 5.0)
		if n.kesif >= 1:
			n.bilinen = true
			soyle("%s · %d silahlı, %d rehine." % [n.ad, n.n, n.rehine])
	if araclar.any(func(a): return a.tip == 30 and a.yol.is_empty()):
		for n in noktalar:
			if n.bilinen: continue
			n.kesif += dt / 4.0
			break
	if alarm < 0 or not q.has("alarm"): return
	alarm += dt
	if alarm < q.alarm + plan.get("sure", 0.0) + 9.0 * _alarm_say: return
	for i in 4:
		if not kisiler.any(func(a): return a.nokta == i): continue
		var r := isaretler.filter(func(s): return s.oda == i and not s.tamam and not s.has("yara"))
		if r.is_empty(): continue
		_alarm_say += 1
		r[0].yara = true
		rehine_yarali += 1
		return soyle("%s içinde bir rehine yaralandı. Geciken odaya hemen gir." % noktalar[i].ad, 4)

func _bina(dt: float, polis: Array) -> void:
	if kusatma != null and kusatma.dis: return
	_kesif(dt)
	if joh != null:
		joh.adim(dt)
		if asama == "son": return
	baskin.catisma(dt)
	if tukendi(): return
	for e in ekipler:
		if e.nokta < 0 or kisiler.any(func(a): return a.nokta == e.nokta): continue
		for s in isaretler:
			if s.tamam or s.cikis or s.oda != e.nokta: continue
			var r = null
			for u in saglam(e): if u.gorev == null and u.tutsak == null and u.get("tasir") == null and oda_no(u.p) == e.nokta and (r == null or u.p.distance_to(s.p) < r.p.distance_to(s.p)): r = u
			if r == null: break
			s.cikis = true
			s.bek = true
			r.gorev = s
			var ya: Vector2 = s.p + Vector2(-signf(s.p.x) * .6, .1)
			r.yol = [ya] + yol(ya, Vector2((s.oda % 2) * 1.6 - .8, 6.5))
	_teslim()
	for x in polis:
		var u: Dictionary = x[0]
		if u.gorev == null: continue
		if u.gorev.has("bek"):
			if u.p.distance_to(u.gorev.p) < .95: u.gorev.erase("bek")
		if u.yol.is_empty():
			u.gorev.tamam = true
			u.gorev = null
			u.yol = yol(u.p, x[1].p + Vector2((u.no % 3 - 1) * .8, u.no / 3 * .8))
	for i in 4: noktalar[i].tamam = not kisiler.any(func(a): return a.nokta == i) and isaretler.all(func(s): return s.oda != i or s.tamam)
	if noktalar.all(func(n): return n.tamam) and asama_no + 1 < q.floors.size():
		baskin.kat_degis()
		asama_no += 1
		_kat_kur()
		bina_kur()
		var i := 0
		for e in ekipler:
			if e.get("cev", -1) >= 0 or e.get("cevre", false) and e.nokta < 0 and e.kapi < 0: continue
			e.nokta = -1
			e.kapi = -1
			e.p = Vector2(-.9 + (i % 2) * 1.8, 1.0 + i / 2 * 2.6)
			for j in e.u.size():
				e.u[j].p = e.p + Vector2((j % 2) - .5, j / 2) * .8
				e.u[j].yol = []
			i += 1
		soyle(("%d. kata çıkıldı." if baskin.oto else "%d. kata çıkıldı. Timleri yeni kapılara gönder.") % (asama_no + 1), 4)

func _isaretleme(dt: float, polis: Array) -> void:
	for i in isaretler.size():
		var s: Dictionary = isaretler[i]
		if s.tamam or tur in ["crash", "search"]: continue      # saglik.gd ve arama.gd yürütür
		var hiz := 0.0
		if tur == "bomb":
			var uzman := polis.filter(func(x): return x[1].tip == "eod" and x[0].p.distance_to(s.p) < 3.2).size()
			var kordon := polis.filter(func(x): return x[1].tip != "eod" and x[0].p.distance_to(s.p) > 6.5 and x[0].p.distance_to(s.p) < 15).size()
			hiz = .026 * uzman * (1.5 if kordon >= 4 else 1.0)
			if polis.any(func(x): return x[1].tip != "eod" and x[0].p.distance_to(s.p) < 5): hiz *= .5
		s.il += dt * hiz * (1 + Oyun.amir_gucu(satir.amir, satir))
		if s.il < 1: continue
		_bitir_isaret(s)
		Ses.telsiz()
		if tur == "bomb":
			_patla(s.p)
			soyle("Paket kontrollü patlatıldı.")
			for e in ekipler: if e.tip == "eod": _bomba_yerles(e)
	if tur == "bomb" and isaretler.all(func(s): return s.tamam): _sonraki_asama()

func _bitis(dt: float) -> void:
	var tamam: bool = not bicak.aktif() and kisiler.is_empty() and taraftar.is_empty() and isaretler.all(func(s): return s.tamam) and (tur == "search" or noktalar.all(func(n): return n.tamam or tur == "street" and sokak.aktif() == null and n.p.y > sokak.hat - 14 and not sokak.aralar.any(func(a): return a.durum == 1))) and (vip == null or vip.tamam)
	var yerde := ekipler.any(func(e): return e.u.any(func(u): return u.yere))
	if tamam and not yerde:
		_bit += dt
		if gozalti.gerek() and _bit < 15.0: return      # oyuncuya araç istemesi için süre
		if _bit > (16.0 if sahne.any(func(t): return t.get("tut", false) and t.has("arac")) else 5.0 if sahne.any(func(t): return t.get("tut", false)) else .8): _sonuc(true)
		return
	elif tamam and ambulans == null:
		# Geriye yalnız yaralı kaldıysa olay unutulan bir düğme yüzünden kaybedilmez.
		_bit += dt
		if _bit > 8.0:
			_bit = 0.0
			ambulans_cagir()
	if saat >= limit: _sonuc(false)

## Kaybedilen olayda tek ve somut öneri: oyuncu neyi değiştireceğini bilsin.
func kayip_ipucu() -> String:
	var g := 0
	for e in ekipler: g += saglam(e).size()
	var kalan := kisiler.size()
	if konvoy != null: return konvoy.kayip_ipucu()
	if tur == "bina": return "Daha çok tim götür, girişte flaş kullan. Yaralı artınca Geri çekil, toparlanınca yeniden gir."
	if tur == "armed": return "Zırhlı araçla ve özel birimle git. Önce Teslim çağrısı yap, yaralı artınca Geri çekil."
	if tarama != null: return "Arama alanlarına ayrı ekipler yolla, Seslen’le cevap dinle. Gelen sesin üstüne git."
	if tur == "savun": return "Kalabalık gelmeden Hattı kur’a bas, her dalgada yeniden bas. TOMA varsa Su sık."
	if tur == "street" and sokak.aktif() != null: return "Barikat açılamadı. TOMA ya da zırhlı araç götür, hat dayanınca Koçla’ya bas."
	if yangin != null: return yangin.kayip_ipucu()
	if ekipler.is_empty(): return "Ekip geç kaldı. İhbara daha erken çıkar."
	if kalan > 0:
		if g * 2 < kalan: return "%d görevliye %d kişi düştü. Telsiz’den çevik ekip iste." % [g, kalan]
		if gozalti.alinan == 0: return "%d kişi dağılmadı. Ekipler içerideyken Gözaltı’na bas." % kalan
		if satir.yontem != "calm": return "%d kişi dağılmadı. Daha erken müdahale et, Telsiz’den takviye iste." % kalan
		return "%d kişi dağılmadı. Sakinleştir yavaş kalırsa Müdahale et’e geç." % kalan
	return "Ekipleri işin yanına gönder, yaralı varsa Ambulans’a hemen bas."

## Üç yıldızı bozmayan yaralı sayısı: baskında kat başına, silahlı olayda bölge başına bir.
func pay() -> int:
	if tur == "bina": return q.floors.size()
	if tur == "armed": return noktalar.size()
	if tur == "konvoy": return 6 if konvoy is Harekat else 2      # harekâtta çatışma ağırdır
	return q.count / 60 if satir != null else 0

func _sonuc(ok: bool) -> void:
	asama = "son"
	dovus.kapat()
	var kacan: int = (kusatma.kacan_say if kusatma != null else 0)
	if ok and konvoy is Konvoy and konvoy.uzun: Ses.saha("vip_guvende", 1.0)
	elif ok: Ses.saha("yangin_sondu" if yangin != null else "rehine_tamam" if kusatma != null else "bolge_temiz")
	var temiz := yarali <= pay() and olu == 0 and sivil_yarali == 0 and rehine_yarali == 0 and kacan == 0
	gelisme.kapat()
	bicak.kapat()
	havaya.kapat()
	saat -= _bit
	var hizli := saat <= hedef and olu == 0
	if tur == "guard": hizli = kavga_say == 0
	if tur == "savun": hizli = savunma.kapi >= 80
	var guven := 0.0
	if tur in ["fight", "guard", "street", "savun"]:
		guven = maxf(-6, -gaz_say * (1.6 if q.count < 15 else .45) - minf(2, cop_say * .05)) + (1.5 if gaz_say == 0 and cop_say == 0 and olu == 0 else 0.0) - minf(60, olu * 6) - minf(8, sivil_yarali * 2.0) - minf(2.0, plastik_say * .03)
	elif satir.yontem == "calm": guven = 1.0
	guven -= rehine_yarali * 2.5 + kacan * 1.5
	# Araç bulunmadığı için götürülemeyenler bırakılır.
	var serbest: int = gozalti.acikta()
	guven -= minf(4.0, serbest * .15)
	guven += gelisme.guven + bicak.guven + havaya.guven
	# Konvoyda geride bırakılan ekip sağ kurtulmazsa bir yıldız kırılır.
	var artci_kayip: bool = konvoy != null and ok and not konvoy.artci_saglam()
	bitti.emit({"ok": ok, "local": true, "artci_kayip": artci_kayip, "stars": maxi(1, 1 + int(temiz) + int(hizli) - int(artci_kayip) - (karar.kacan if karar != null else 0)), "temiz": temiz, "hizli": hizli, "trust": guven, "dead": olu, "injuries": yarali, "neden": neden, "ipucu": "" if ok else kayip_ipucu(), "hava": havaya.sayi, "gas": gaz_say, "guns": 1 if olu else 0, "sivil": sivil_yarali, "rehine": rehine_yarali, "itfaiye_ek": kurtarma.odenek() if kurtarma != null else 0, "esgudum": joh.esgudum if joh != null else 0, "fark": joh != null and joh.alarmda, "kavga": kavga_say, "sure": ceili(saat), "ek": ok and gelisme.sonuc(), "karar_dogru": karar.dogru if karar != null else 0, "karar_toplam": karar.dogru + karar.kacan if karar != null else 0, "kapi_dogru": kapi.dogru if kapi != null else 0, "kapi_toplam": kapi.toplam if kapi != null else 0, "kapi_pay": kapi.pay() if kapi != null else karar.pay() if karar != null else 0.0, "ek_yazi": gelisme.ek_yazi(), "gozalti": gozalti.alinan, "serbest": serbest, "kacan": kacan, "olay": gelisme.biten.map(func(b): return [Gelisme.LISTE[b[0]][0], b[1], Gelisme.LISTE[b[0]][9 if b[1] else 10]]) + bicak.sonuc.map(func(b): return ["Bıçak", b[1], b[0]])})

## Uzaktan ekrana dönerken ilerlemeyi satıra yazar.
func birak() -> void:
	if satir == null: return
	var f := 0.0
	if toplam > 0 and not tur in ["search", "crash", "guard", "bomb"]: f = float(cozulen) / toplam
	elif not isaretler.is_empty(): f = float(isaretler.filter(func(s): return s.tamam).size()) / isaretler.size()
	satir.gecen = maxf(satir.gecen, clampf(7 + f * (Oyun.sure(satir) - 7), 0, Oyun.sure(satir) - 2)) if not ekipler.is_empty() else satir.gecen


# --- Önlem görevi ------------------------------------------------------------
# Maç bitmeden yerleşilir. Her noktanın kavga olasılığı görevli, bariyer, araç ve aramayla düşer.

func _onlem_kur() -> void:
	hazirlik = q.get("hazirlik", 45)
	bariyer_hak = 3
	noktalar.append({"ad": q.get("kapi", "Stadyum kapısı"), "p": Vector2(0, -15), "n": 0, "tamam": false, "kapi": true, "bekliyor": true, "tur": 1, "turlar": 1, "sonra": 0.0, "kavga": 0})
	for y in [["Meydan", 0, -2], [q.get("cikislar", ["Metro", "Otobüs"])[0], -19, 0], [q.get("cikislar", ["Metro", "Otobüs"])[1], 19, 0]]:
		noktalar.append({"ad": y[0], "p": Vector2(y[1], y[2]), "n": q.count / 3, "tamam": false, "bekliyor": true, "tur": 1, "turlar": 1, "sonra": 0.0, "kavga": 0})
	toplam = 0
	gerginlik = 34.0 - (8.0 if Oyun.yapildi("park") else 0.0)
	if satir.yontem == "": satir.yontem = "calm"
	_merkez = Vector2(0, -4)
	# stadyum cephesi: kapı kemeri, tribün, ışık direkleri
	var b := Modeller.Kurucu.new()
	var ak := Color("e8eef4")
	for s in [-1, 1]:
		b.kutu(s * 4.6, 0, -25.5, 1.4, 6.5, 2.2, Color("2a5fa8"))
		b.kutu(s * 10.5, 0, -27, 10.4, 5.2, 4.5, ak)
		for i in 5: b.kutu(s * (6.6 + i * 2), .4, -24.7, .3, 4.4, .3, Color("2a5fa8"))
		for i in 4: b.kutu(s * 10.5, 5.2 + i * .7, -28.5 - i * 1.6, 10.4 + i * .3, .7, 1.6, Color("d8342f") if s < 0 else Color("2f7fe0"))
		b.kutu(s * 15.6, 0, -29, .5, 15, .5, Color("7d8c9b"))
		b.kutu(s * 15.6, 14.4, -28.8, 3.4, 1.7, .5, Color("31404f"))
		b.k = 2
		for i in 8: b.kutu(s * 15.6 - 1.2 + (i % 4) * .8, 14.6 + (i / 4) * .75, -28.5, .56, .5, .1, Color("fff6cf"))
		b.k = 0
		for i in 3: b.kutu(s * 2.1 * (i - 0) * .7 + s * .5, 0, -24.4, .08, 1.1, 1.8, Color("8d9dac"))
	b.kutu(0, 6.5, -25.5, 11.4, 1.9, 2.4, Color("1f4a86"))
	_dekor(b.bitir(), Vector2.ZERO, 0)
	var l := Modeller._yazi(q.get("tabela", "STADYUM"), Color.WHITE, .019)
	l.position = Vector3(0, 7.45, -24.25)
	add_child(l)
	var n: int = q.count
	for i in 3: cikis.append([i * 13.0, n / 3])

## Gelen ekip en açık noktaya gider: önce kapı, sonra riski en yüksek yer.
func _onlem_yerles(e: Dictionary) -> void:
	var i := 0
	if ekipler.any(func(o): return o.nokta == 0 and not is_same(o, e)) or e.tip in KALKANLI:
		i = 1
		# Yoldaki ekipler de sayılır, yoksa art arda gelenler aynı noktaya yığılır.
		var yuk := func(j: int) -> float:
			var t := 0.0
			for o in ekipler: if o.nokta == j: t += CAYDIRMA.get(o.tip, .035) * saglam(o).size()
			return t
		for j in [2, 3]: if yuk.call(j) < yuk.call(i): i = j
	bolgeye(e, i)

func _bomba_yerles(e: Dictionary) -> void:
	if e.tip == "eod":
		for s in isaretler:
			if not s.tamam:
				ekip_yuru(e, s.p + Vector2(0, 1.6))
				return
		ekip_yuru(e, Vector2(3, 9))
	else: ekip_yuru(e, _merkez + Vector2.from_angle(PI * .5 + (e.no % 5 - 2) * .75) * 10)

## Noktada kavga çıkma olasılığı (bütün çıkış boyunca).
func risk(i: int) -> float:
	var n: Dictionary = noktalar[i]
	if n.get("kapi", false): return 0.0
	var c := .25 * arama + (.1 if anons > 5 else 0.0)
	for e in ekipler: for u in e.u: if not u.yere and u.p.distance_to(n.p) < 8.5: c += CAYDIRMA.get(e.tip, .035)
	for d in duvarlar: if d.can > 0 and d.p.distance_to(n.p) < 7: c += .1
	for a in araclar:
		if a.hava and a.p.distance_to(n.p) < 14: c += .07
		elif a.indi and a.yol.is_empty() and a.p.distance_to(n.p) < 10: c += .08 if a.tip == 1 else .035
	return clampf(q.get("risk", .7) * skor_etki * exp(-2.6 * c) + (.08 if not kisiler.is_empty() else 0.0), .02, .95)

func maci_bitir() -> void: hazirlik = minf(hazirlik, 2.0)

func _onlem(dt: float, polis: Array) -> void:
	var kapida := polis.filter(func(x): return x[0].p.distance_to(noktalar[0].p) < 7).size()
	arama = minf(1, arama + dt * minf(8, kapida) * (.007 if hazirlik > 0 else .003))
	if hazirlik > 0:
		hazirlik -= dt
		if hazirlik > 0: return
		if q.has("mac"):
			var a := randi() % 4
			var b := randi() % 4
			skor = "%s %d - %d %s" % [q.mac[0], a, b, q.mac[1]]
			skor_etki = 1.15 if absi(a - b) == 1 else (.9 if a == b else 1.0)
			soyle("Maç bitti! " + skor + (". Kaybeden taraf öfkeli." if absi(a - b) == 1 else "."), 5)
		else: soyle("Kalabalık dağılıyor. Yerlerinizi koruyun.", 5)
		Ses.ton(1900, 1850, .7)
		for c in cikis: c[0] += saat
	while not cikis.is_empty() and saat >= cikis[0][0]:
		var c: Array = cikis.pop_front()
		for i in c[1]:
			var t: int = i % 2
			var bati: bool = (t == 0) != (i % 9 == 0)
			var s := -1.0 if bati else 1.0
			var y := Vector2(randf_range(-2.6, 2.6), randf_range(-1.5, 1.5))
			taraftar.append({"p": Vector2(randf_range(-2.4, 2.4), -24 - i / 4 * .9), "yol": [Vector2(y.x, -14), Vector2(y.x * 1.2 + s, -3 + y.y), Vector2(s * 19, y.y), Vector2(s * 62, y.y * 1.6)], "hiz": randf_range(2.6, 3.3), "takim": t, "no": randi() % 1000, "yon": 0.0, "hareket": true, "dalga": cikis.size(), "nk": 2 if bati else 3})
	for t in taraftar: _yuru(t, t.hiz, dt)
	# Her dalga bir noktaya ilk vardığında bir kez zar atılır; toplam olasılık ekranda görünen riske eşittir.
	for i in [1, 2, 3]:
		var n: Dictionary = noktalar[i]
		for t in taraftar:
			var ad := "d%d" % t.dalga
			if n.has(ad) or (i > 1 and t.nk != i) or t.p.distance_to(n.p) > 2.5: continue
			n[ad] = true
			if randf() < 1 - pow(1 - risk(i), 1 / 3.0): _kavga_cik(i, t.dalga)
			break
	taraftar = taraftar.filter(func(t): return not t.yol.is_empty())
	if cikis.is_empty() and taraftar.is_empty():
		for n in noktalar: n.bekliyor = false

func _kavga_cik(i: int, dalga_: int) -> void:
	var n: Dictionary = noktalar[i]
	var g := taraftar.filter(func(t): return t.dalga == dalga_ and t.p.distance_to(n.p) < 13)
	g.sort_custom(func(a, b): return a.p.distance_to(n.p) < b.p.distance_to(n.p))
	g = g.slice(0, clampi(roundi(g.size() * (.75 - .35 * arama)), 4, 16))
	for t in g:
		var a := _kisi(t.p, 23.0 - 5 * arama, i)
		a.ev = n.p + Vector2((-1 if t.takim == 0 else 1) * randf_range(.7, 2.8), randf_range(-2.2, 2.2))
		a.no = t.no / 2 * 2 + t.takim
		a.gel = true
		a.takim = t.takim
		a.taraf = -1 if t.takim == 0 else 1
		taraftar.erase(t)
	toplam += g.size()
	kavga_say += 1
	gerginlik = clampf(gerginlik + 14, 40, 90)
	soyle("%s · Kavga çıktı! En yakın ekibi gönder." % n.ad, 5)
	Ses.telsiz()
	if not _sorul:
		_sorul = true
		emir_gerek.emit()


# --- Operasyon ---------------------------------------------------------------

func _dalga_baslat() -> void:
	dalga += 1
	asama = "sahada"
	ara = 0.0
	var yonler: String = q.directions[dalga]
	var sira := [0, 0, 0, 0, 0, 0, 0]
	for i in q.waves[dalga]:
		var d := int(yonler[i % yonler.length()])
		var r: int = sira[d]
		sira[d] += 1
		var s := -1.0 if d in [0, 3, 5] else 1.0
		var serit := (r % 5 - 2) * 1.5
		var g := r / 5
		var uc := s * (1 + absf(serit) * 1.1)
		var a := _kisi(Vector2.ZERO, .81 + maxi(0, Oyun.op_sirasi().find(op)) * .05 + dalga * .032, 0)
		match d:
			0, 1:
				a.p = Vector2(s * (30 + g * 1.5), serit)
				a.yol = [Vector2(uc, serit)]
			2:
				a.p = Vector2(serit, -34 - g * 1.5)
				a.yol = [Vector2(serit, -10), Vector2(uc, 0)]
			3, 4:
				a.p = Vector2(s * (38 + g * 1.7), -18 + serit)
				a.yol = [Vector2(uc, -18 + serit), Vector2(uc, 0)]
			_:
				a.p = Vector2(s * 31.75 + serit, -40 - g * 1.5)
				a.yan = r < mini(19, 9 + op * 2)
				a.yol = [] if a.yan else [Vector2(a.p.x, serit), Vector2(uc, serit)]
				if a.yan: uc = a.p.x
		a.yol.append(Vector2(uc, CIZGI + 1.5))
		a.yol = engel.kacin(a.p, a.yol)
		a.h = 1.12 + randf() * .33 + .035 * minf(op, 6)
		a.dir = d
	for j in isler: if j.dalga == dalga + 1: j.bas = saat
	soyle("%d. dalga · %s" % [dalga + 1, yon_adi(dalga)], 4)
	Ses.telsiz()

func yon_adi(i: int) -> String:
	var a := PackedStringArray()
	for c in q.directions[i]:
		var ad: String = ["Batı", "Doğu", "Kuzey", "Pazar", "Gar", "Batı bulvarı", "Doğu bulvarı"][int(c)]
		if not ad in a: a.append(ad)
	return " · ".join(a)

## Sıradaki veya süren dalganın kullandığı yan bulvarlar: batı, doğu.
func yan_tehdit() -> Array:
	var i := mini(dalga + (1 if ara > 0 else 0), q.waves.size() - 1)
	return ["5" in q.directions[maxi(0, i)], "6" in q.directions[maxi(0, i)]]

func _yan_var(i: int) -> bool: return kisiler.any(func(k): return k.get("yan", false) and k.git == 0 and (k.p.x > 0) == (i == 1))

## Boştaki ekipleri dalganın yönüne göre dizer: açık her yan bulvara bir ekip, kalanlar meydan çıkışına.
## Dalga sırasında basılırsa yalnız o an kalabalık olan bulvarlar sayılır.
## Hat, süren ya da sıradaki dalga için kurulmadıysa oyuncuya hatırlatılır.
var _hat_dalga := -9
func hat_dalgasi() -> int: return savunma.dalga + int(savunma.ara > 0) if savunma != null else dalga + int(ara > 0 or dalga < 0)
func hat_gerek() -> bool: return _hat_dalga != hat_dalgasi()

func hat_kur() -> void:
	_hat_dalga = hat_dalgasi()
	var bos := ekipler.filter(func(e): return e.is == null and not saglam(e).is_empty())
	bos.sort_custom(func(a, b): return int(Duzen.onde(a)) * 100 + saglam(a).size() > int(Duzen.onde(b)) * 100 + saglam(b).size())
	var y := yan_tehdit() if ara > 0 or dalga < 0 else [_yan_var(0), _yan_var(1)]
	var yan := []
	for i in 2: if y[i]: yan.append(i)
	if bos.size() <= yan.size() + 1: yan.clear()
	for i in bos.size():
		if i < yan.size():
			ekip_yuru(bos[i], Vector2([-31.75, 31.75][yan[i]], 4))
			bos[i].yan_hat = yan[i]
	for e in bos.slice(yan.size()):
		e.yan_hat = -1
		e.erase("hat_oto")
	_hat_diz()
	soyle("Hat kuruldu%s." % (" · yan bulvarlar tutuluyor" if not yan.is_empty() else ""))

func _hatta(e: Dictionary) -> void:
	e.yan_hat = -1
	e.hat_oto = true
	_hat_diz()

## Bulvarı boşaltan ekip kendiliğinden meydan çıkışına döner. Oyuncu ekibi başka yere yolladıysa karışılmaz.
func _yan_donus() -> void:
	if ara > 0: return
	for e in ekipler:
		var i: int = e.get("yan_hat", -1)
		if i < 0 or e.is != null or _yan_var(i): continue
		if e.p.distance_to(Vector2([-31.75, 31.75][i], 4)) < 6: _hatta(e)
		e.yan_hat = -1

func _operasyon(dt: float, polis: Array) -> void:
	if ara > 0:
		ara -= dt
		if ara <= 0: _dalga_baslat()
	for x in polis:
		var en = null
		var m := 54.0 if x[1].tip == "liaison" else 14.8
		var tut := 2.7 if _kalkanli(x[1]) else 1.3
		for a in kisiler:
			if a.git > 0: continue
			var d: float = x[0].p.distance_squared_to(a.p)
			if d < tut and a.get("tutul", 0.0) < 6.2:
				a.blok = .2
				a.tutul = a.get("tutul", 0.0) + dt
			if d < m:
				m = d
				en = a
		if en != null and m < 3.4 and en.git == 0:
			dovus_polis(x, en)
			if randf() < dt * .3: dovus_halk(en, x)
		if en != null: en.can -= dt * (1.46 if x[1].tip in ["soldier", "special", "joh", "joak", "komando"] else 1.12) * (1.3 if x[0].p.distance_to(sef) < 5 else 1.0) * (1 + Oyun.etki("egitim"))
	_duvarlar(dt, polis)
	for h in araclar:
		if h.hava and h.destek: for a in kisiler: if a.p.distance_to(h.p) < 8: a.can -= .17 * dt; a.blok = maxf(a.blok, .04)
	for a in kisiler:
		if a.git == 0 and a.can <= 0:
			a.git = 1.3
			cozulen += 1
		elif a.p.y > CIZGI and a.git == 0:
			a.git = -1.0
			gecis += 1
			kontrol = maxf(0, kontrol - 10)
			Ses.ton(175, 83, .28)
	kisiler = kisiler.filter(func(a): return a.git >= 0 and not (a.can <= 0 and a.git <= .1))
	_yan_donus()
	for j in isler: _is(j, dt, polis)
	if kontrol <= 0: return _op_son(false)
	if dalga < 0 or not kisiler.is_empty() or ara > 0 or bicak.aktif(): return
	if dalga + 1 < q.waves.size():
		ara = 8.0
		var y := yan_tehdit()
		soyle("Sıradaki dalga · " + yon_adi(dalga + 1) + (" · Yan bulvar açık, Hattı kur." if y[0] or y[1] else ""), 6)
	elif isler.all(func(j): return j.tamam):
		if ekipler.any(func(e): return e.u.any(func(u): return u.yere)):
			if ambulans == null: ambulans_cagir()
		else: _op_son(true)
	elif fmod(saat, 8) < dt: soyle("Meydan güvende. Kalan ihbarları tamamla.")

func _is(j: Dictionary, dt: float, polis: Array) -> void:
	if j.arac != null: _surus(j.arac, 13.0, dt)
	if j.tamam or j.bas < 0: return
	var yakin := polis.filter(func(x): return x[0].p.distance_to(j.p) < 5.7).size() >= 2
	# İşe giden ekip geri çağrıldıysa ya da düştüyse iş yeniden boşa çıkar.
	if j.ekip != null and (not is_same(j.ekip.is, j) or saglam(j.ekip).size() < 2): j.ekip = null
	var calis := false
	match j.tur:
		"air": calis = araclar.any(func(a): return a.hava and a.p.distance_to(j.p) < 6)
		"post": calis = yakin
		"bus": calis = yakin and j.arac != null and j.arac.yol.is_empty()
		_: calis = j.arac != null and j.arac.yol.is_empty()
	if calis: j.ilerleme += dt / Oyun.veri.hizmet[j.tur][2]
	if j.ilerleme < 1: return
	j.tamam = true
	j.hizli = saat - j.bas <= j.limit
	kontrol = minf(100, kontrol + 10)
	if j.arac != null: j.arac.yol = [j.p + Vector2(signf(j.p.x + .1) * 40, 0)]
	if j.ekip != null and j.ekip.is != null:
		var e: Dictionary = j.ekip
		_hatta(e)
	for h in araclar: if h.hava and j.tur == "air": h.destek = true
	soyle(j.yer + " · Yardım tamamlandı. Kontrol +10")
	Ses.telsiz()

func _op_son(ok: bool) -> void:
	asama = "son"
	dovus.kapat()
	bicak.kapat()
	havaya.kapat()
	if bicak.guven + havaya.guven != 0: Oyun.kazan(0, 0, bicak.guven + havaya.guven)
	var zamaninda := isler.all(func(j): return j.hizli)
	bitti.emit({"ok": ok, "op": op, "stars": 1 + int(gecis == 0) + int(zamaninda), "gecis": gecis, "zamaninda": isler.filter(func(j): return j.hizli).size(), "is": isler.size(), "injuries": yarali, "dead": olu, "sure": ceili(saat)})


# --- Çizim -------------------------------------------------------------------

const ADIMLI := [Modeller.KOSAR, Modeller.YOKUS, Modeller.INIS_YURU, Modeller.KAYA_YURU, Modeller.EGIL_YURU, Modeller.TOPALLA, Modeller.DAG_YURU]      # adımı gidilen yola bağlı dağ yürüyüşleri
const YERINDE := [Modeller.GARD, Modeller.TAHRIK, Modeller.DUR, Modeller.YUMRUK, Modeller.KALKAN]      # yer değiştirince yürüyen duruşlar

## Figürü çizer. o: kişinin kendi kaydı; dönüş, adım fazı ve poz geçişi burada saklanır.
func _kukla(ad: String, n: int, o: Dictionary, p: Vector2, yon: float, y: float, x: Array, esya_ek: Array, egik := 0.0) -> void:
	var v = o.get("_v")
	if v == null:
		v = {"c": p, "boy": randf_range(.955, 1.045), "en": randf_range(.9, 1.0), "yon": yon, "ad": randf() * 6.0, "h": 0.0, "e": x[0], "eo": x[0], "w": 1.0, "dg": false, "atla": false, "ek": 0.0, "n": -1, "ad2": "", "uz": false, "kal": -1}
		o._v = v
	var ey: int = x[0]
	var faz: float = x[1]
	var cdt: float = _cdt + v.ek
	v.ek = 0.0
	if cdt > 0:
		# Çizilen yer hedefi yumuşak izler: kalkış, duruş ve dönüşler keskin olmaz.
		var onc: Vector2 = v.c
		v.c = p if p.distance_to(v.c) > 2.5 else v.c.lerp(p, 1 - exp(-10 * cdt))
		var yol_ := onc.distance_to(v.c)
		if yol_ > 2.5: yol_ = 0.0
		v.h = lerpf(v.h, yol_ / cdt, minf(1, cdt * 12))
		# Geri çekilen adımını geriye atar.
		var geri: bool = (v.c - onc).dot(Vector2(-sin(v.yon), -cos(v.yon))) < -.25 * yol_
		v.ad = fposmod(v.ad + yol_ * (2.6 if v.e == Modeller.KOSU or v.e == Modeller.KOSAR else 4.0 * o.get("adim", 1.0)) * (-1 if geri and v.h < 2.4 else 1), TAU * 10)
		v.yon = lerp_angle(v.yon, yon, 1 - exp(-7.5 * cdt))
	# Adım, gidilen yola bağlıdır; ayak kaymaz. Hızlanınca koşuya geçer.
	if v.h > (.42 if v.e != Modeller.YURU else .3) and ey in YERINDE: ey = Modeller.YURU
	if ey == Modeller.NISAN_YURU:
		faz = v.ad
		if v.h < .2: ey = Modeller.NISAN
		elif v.h > 3.6: ey = Modeller.KOSU
	if ey in ADIMLI:
		faz = v.ad
		if v.h < .2: ey = Modeller.TETIKTE
	if ey == Modeller.YURU or ey == Modeller.TASI or ey == Modeller.KELEPCE_YURU:
		faz = v.ad
		if ey == Modeller.YURU:
			if v.h < .2: ey = Modeller.DUR
			elif v.h > (2.5 if v.e == Modeller.KOSU else 2.9): ey = Modeller.KOSU
	if ey != v.e:
		v.eo = v.e if v.w > .4 else v.eo
		v.e = ey
		v.w = 0.0
	v.w = minf(1, v.w + cdt / (.5 if Modeller.YATIS in [ey, v.eo] else (.09 if ey in [Modeller.SARSIL, Modeller.ATES, Modeller.DIZ_ATES, Modeller.DUS] else .2)))
	if n < 0:                   # kadraj dışında: durum yürür, çizim yok
		v.dg = false
		return
	var dg: bool = v.w >= 1 and v.h < .25 and absf(wrapf(v.yon - yon, -PI, PI)) < .2
	v.atla = true if v.dg else dg and randi() % 2 == 0      # kalabalığın yarısı öbür kareye düşer
	v.dg = dg
	v.n = n
	v.ad2 = ad if ad.begins_with("h:") else ad.substr(2)
	v.uz = _uzak
	v.kal = _kal
	var t := Basis(Vector3.UP, v.yon)
	var c: Vector2 = v.c + o.get("kay", Vector2.ZERO)
	if egik != 0: t = t * Basis(Vector3.BACK, egik)
	var yer := Transform3D(t * Basis.from_scale(Vector3(v.en, v.boy, v.en) * 1.1 * o.get("ol", 1.0)), Vector3(c.x, y + yer_y(c), c.y))
	var oz := (Modeller.ozel_birim(ey, faz, x[2], esya_ek[0]) if esya_ek.size() == 1 else Modeller.ozel(ey, faz, x[2], esya_ek[0], esya_ek[1], esya_ek[2], esya_ek[3], esya_ek[4] if esya_ek.size() > 4 else 0))
	oz.r += 64.0 * o.get("bak", 0)
	var gc := Color(1, 1, 1, v.eo + v.w * .97)
	var mm: MultiMesh = _mm[ad]
	mm.set_instance_transform(n, yer)
	mm.set_instance_custom_data(n, oz)
	mm.set_instance_color(n, gc)
	if _uzak or _kal == 0: return
	mm = _golge[ad]
	mm.set_instance_transform(n, yer)
	mm.set_instance_custom_data(n, oz)
	mm.set_instance_color(n, gc)

var _halk_say := {}

## Sivil figürü, başlığına göre ayrılmış hafif ağa yazılır.
func _halk(o: Dictionary, p: Vector2, yon: float, y: float, x: Array, gor: Array) -> void:
	var ad: String = "h:" + gor[0] + (":takim" if o.has("takim_elbise") else ":b" if o.has("bicak") else ":s" if x[2] in ["tufek", "tabanca", "cop"] else "")
	if not _mm.has(ad): _coklu(ad, Modeller.figur(ad), 400)
	if not _gorunur(p): return _kukla(ad, -1, o, p, yon, y, x, gor)
	var n: int = _halk_say.get(ad, 0)
	if n >= 400: return
	_halk_say[ad] = n + 1
	_kukla(ad, n, o, p, yon, y, x, gor)

## Toplumsal olay mı: isyancılar yüzünü örter, elinde pankart, sopa ya da meşale taşır.
func _isyan() -> bool: return tur in ["op", "savun"] or sokak != null or tur == "fight" and q.get("count", 0) >= 12

const ORTU := ["karmaske", "bandana", "kapuson", "kisa", "gozluk", "bandana2", "kapuson", "baretli", "karmaske", "uzun", "bandana", "kapuson", "gozluk", "bere2", "bandana2", "karmaske"]
func _isyanci(no: int, gomlek: int) -> Array:
	var k: String = ORTU[no % 16]
	return [k, gomlek, [4, 7, 1, 4, 2, 0, 7, 3][no / 5 % 8], no / 7 % 4, (1 if k == "kapuson" or no / 3 % 5 == 0 else 0) | (2 if no / 11 % 4 == 0 else 0)]
## Kişinin görünüşü. Dağılsa da gözaltına alınsa da aynı kıyafetle kalır.
func _gor(a: Dictionary) -> Array:
	if a.has("gor"): return a.gor
	var kirmizi := [16, 18, 17, 24]
	var sari := [20, 31, 28, 27]
	var g: int = [16, 19][a.takim] if a.has("takim") else 26 if a.silah else ([16, 17, 18, 24, 25, 26, 21, 29][a.no % 8] if tur == "op" else (kirmizi if a.no % 2 == 0 else sari)[a.no / 2 % 4])
	a.gor = _isyanci(a.no, g if a.has("takim") else [25, 16, 30, 29, 18, 22, 23, 26][a.no / 2 % 8]) if _isyan() else (["karmaske", 26, 7, a.no % 4, 0] if a.silah else _sivil(a.no, g))
	return a.gor

func _isyan_esya(no: int) -> String: return ["sopa", "", "pankart", "", "", "mesale" if _gece or no % 3 == 0 else "", "sopa", "", ""][no / 2 % 9]

## Sivil görünüşü kişi numarasından türer, böylece her karede aynı kalır.
func _sivil(no: int, gomlek := -1) -> Array:
	return [["kisa", "uzun", "bere2", "kisa", "uzun"][no / 3 % 5], gomlek if gomlek >= 0 else 16 + no % 14, no / 5 % 8, no / 7 % 4]

func _kisi_eylem(a: Dictionary) -> Array:
	var f: float = _zaman * 6 + a.no
	var atis: float = _zaman - a.get("at", -9.0)
	if a.git > 0: return [Modeller.YURU, 0.0, ""]
	if a.silah and noktalar.size() > a.nokta and noktalar[a.nokta].get("sersem", 0.0) > 0 and noktalar[a.nokta].get("acik", false): return [Modeller.GOZ, _zaman * 3.2 + a.no, ""]
	if a.silah and _zaman - a.get("vurul", -9.0) < .28: return [Modeller.SARSIL, (_zaman - a.vurul) / .28, ""]
	if a.silah and tur == "bina" and a.has("ates_an") and not a.get("hareket", false): return [Modeller.DIZ_ATES, _zaman - a.ates_an, "tufek" if a.no % 3 == 0 or a.get("lider", false) else "tabanca"]
	if a.silah and taktik != null:
		var es: String = "tufek" if a.no % 3 == 0 else "tabanca"
		if a.gel: return [Modeller.NISAN_YURU, 0.0, es]
		if a.get("giz", false): return [Modeller.DIZ_NISAN, f * .4, es]
		return [Modeller.ATES, _zaman - a.ates_an, es] if _zaman - a.get("ates_an", -9.0) < .5 else [Modeller.NISAN, f * .4, es]
	if a.silah: return [Modeller.NISAN_YURU if a.get("hareket", false) else Modeller.NISAN, f * .4, "tufek" if a.no % 3 == 0 or a.get("lider", false) else "tabanca"]
	var dv := dovus.eylem(a)
	if a.get("kork", 0.0) > _zaman and (dv.is_empty() or dv[0] != Modeller.DUS): return [Modeller.COMEL if a.kork_u < 1 else Modeller.DUR, _zaman * 3 + a.no, ""]
	if not dv.is_empty(): return [dv[0], dv[1], _isyan_esya(a.no) if _isyan() and dv[0] != Modeller.DUS else ""]
	if a.et_sn > 0:
		match a.et:
			"cop": return [Modeller.SARSIL, a.no % 2 * 3 + clampf(1 - a.et_sn / .62, 0, .99), ""]
			"su": return [Modeller.SU, f, ""]
			"gaz": return [Modeller.GOZ, _zaman * 3.2 + a.no, ""]
			"ses": return [Modeller.COMEL, _zaman * 3, ""]
	if atis < .7: return [Modeller.FIRLAT, atis / .7, "tas" if atis < .35 else ""]
	if tur == "savun" and not a.has("bekle"):
		if a.has("elebasi") and a.blok <= 0 and a.no % 2: return [Modeller.YURU, 0.0, "megafon"]
		return [Modeller.YURU, 0.0, _isyan_esya(a.no)] if a.hareket else _dovus_durus(a)
	if tur == "op":
		if a.blok > 0: return _dovus_durus(a)
		return [Modeller.YURU, 0.0, _isyan_esya(a.no)]
	if a.gel: return [Modeller.YURU, 0.0, ""]
	if a.has("otur"): return [Modeller.COMEL, _zaman * 1.2 + a.no, ""]
	if a.has("elebasi"): return [Modeller.ANONS, f * .7, "megafon"]
	if a.can < a.top * .4: return [Modeller.DUR, _zaman * 1.5 + a.no, ""]
	return _dovus_durus(a)

## Vurmayan kişinin duruşu: engele yüklenir, rakibi yakındaysa gardını alır, değilse kışkırtır.
func _dovus_durus(a: Dictionary) -> Array:
	var es := _isyan_esya(a.no) if _isyan() else ""
	var f: float = _zaman * 5.2 + a.no
	if a.get("zorla", -1.0) > _zaman: return [Modeller.ZORLA, f, ""]
	if a.pd < 2.6 or a.get("es") != null: return [Modeller.GARD, f, es]
	match int(a.no + _zaman * .14) % 5:
		0: return [Modeller.YUMRUK, f, es]
		1: return [Modeller.DUR, _zaman * 1.6 + a.no, es]
	return [Modeller.TAHRIK, f, es]

## Uzun silahlı ekipte ön sıra diz çöker, arka sıra üstünden nişan alır.
func _dizde(e: Dictionary, u: Dictionary) -> bool: return not u.hareket and u.yol.is_empty() and e.u.size() > 3 and u.no < mini(_sutun(e), e.u.size() / 2)

## Silahlı olayda içeri girebilen birimler. Gerisi çevreyi tutar.
const SALDIRI := ["special", "joh", "joak", "soldier", "komando"]
const GERIDE := ["fire", "rescue"]          # yangın ve arama dışında olaya karışmayan birimler

func _saldiri_var() -> bool:
	return ekipler.any(func(e): return e.tip in SALDIRI and not saglam(e).is_empty()) or araclar.any(func(a): return not a.indi and Oyun.veri.koltuk[a.tip] > 0 and Oyun.veri.ekip[a.tip] in SALDIRI)

## Bu ekip silahlı şüpheliye girer mi? Özel birim yoksa polis ve jandarma girer.
func giren(e: Dictionary) -> bool:
	if e.get("cevre", false) and ekipler.any(func(o): return not o.get("cevre", false) and not o.tip in GERIDE + ["medic", "traffic", "liaison", "civil"] and not saglam(o).is_empty()): return false
	if e.tip in GERIDE or e.tip in ["medic", "liaison", "eod"]: return false
	return e.tip in SALDIRI or not _saldiri_var()

func geride(e: Dictionary) -> bool: return e.tip in GERIDE and not tur in ["fire", "search", "crash"]

## Timin öncüsü balistik kalkan taşır; vurulursa kalkanı sıradaki alır.
func oncu(e: Dictionary, u: Dictionary) -> bool:
	if not tur in ["armed", "bina"] or not e.tip in SALDIRI: return false
	for o in e.u: if not o.yere and o.gorev == null and o.tutsak == null: return is_same(o, u)
	return false

## Giren timlerde aynı anda yerde kalan sayısı ve kayıp sınırı. Takviye sınırı yükseltir, ambulans sayıyı düşürür.
const KAYIP := .4               # baskın
const KAYIP_SOKAK := .6         # silahlı olay: tim küçük
var neden := ""
var _kirik := false
func kayip() -> Array:
	var top := 0
	var yer := 0
	for e in ekipler:
		if e.get("cevre", false) or e.tip in GERIDE + ["medic", "liaison", "eod"] or tur == "armed" and _saldiri_tip and not e.tip in SALDIRI: continue
		top += e.u.size()
		for u in e.u: if u.yere: yer += 1
	return [yer, maxi(3, ceili(top * (KAYIP if tur == "bina" else KAYIP_SOKAK)))]
var _saldiri_tip := false

func tukendi() -> bool:
	if tur == "armed" and ekipler.any(func(e): return e.tip in SALDIRI): _saldiri_tip = true
	var k := kayip()
	if k[0] >= k[1]:
		neden = "Tim dağıldı: %d görevli aynı anda yaralı kaldı." % k[0]
		_sonuc(false)
		return true
	var az: bool = k[0] > 0 and k[0] >= k[1] - 2
	if az and not _kirik:
		soyle("Tim kırılıyor, %d / %d yaralı. Geri çekil, ambulans toparlasın." % k, 5)
		Ses.ton(300, 700, .4)
	_kirik = az
	return false

func kayip_yazi() -> String:
	var k := kayip()
	return "" if k[0] == 0 else "Yaralı %d / %d%s. " % [k[0], k[1], "" if ambulans != null else " · Ambulans çağır"]

var _sarili := false
func tutulan_yan() -> int: return taktik.tutulan()
func silahli_ipucu() -> String: return taktik.ipucu()

const MENZIL_BAK := 27.0
const UZUN_SILAH := Uniforma.UZUN_SILAH
func _ekip_eylem(e: Dictionary, u: Dictionary) -> Array:
	var f: float = _zaman * 5 + u.no * 1.9
	var esya: String = Uniforma.BIRIM[e.tip][3] if e.don == "" else DONANIM[e.don][3]
	var yontem: String = satir.yontem if satir != null else "baton"
	if e.don == "cop" and e.ates: yontem = "baton"
	var kalkan: bool = e.don == "kalkan" or oncu(e, u) or u.get("kalkanli", false)
	if kalkan: esya = "kalkan"
	var kavga: bool = tur in ["fight", "guard"]
	if konvoy is Dag and u.has("rol"): return konvoy.tim.eylem(konvoy, u)
	if u.yere: return [Modeller.YATIS, 0.0, ""]
	if konvoy != null and konvoy.toren != null and konvoy.toren.acik and u.has("poz"): return [u.poz, f * .2, ""]
	if konvoy != null and konvoy.toren != null and konvoy.toren.acik: return [Modeller.YURU if u.hareket else Modeller.DUR, f * .2, ""]      # uğurlama: silah çekilmez
	if u.get("kalkanli", false): return [Modeller.YURU if u.hareket else Modeller.KALKAN, 0.0 if u.hareket else f, "kalkan"]      # harekâtta öndeki
	if u.has("nam"):
		var tb := "tufek" if e.tip in UZUN_SILAH and e.don == "" else "tabanca"
		if u.hareket: return [Modeller.NISAN_YURU, 0.0, tb]
		var oa: float = _zaman - u.get("ates_an", -9.0)
		return [Modeller.ATES, oa, tb] if oa < .5 else [Modeller.NISAN, f, tb]
	if u.has("hav"): return [Modeller.HAVA, _zaman - u.get("ates_an", -9.0), "tabanca"]
	if u.tutsak != null:
		if u.mud > 0 and u.yol.is_empty(): return [Modeller.TEDAVI, _zaman * 7, ""]
		if u.mud <= 0: return [Modeller.TASI, 0.0, ""]
	var dv := dovus.eylem(u)
	if not dv.is_empty(): return [dv[0], dv[1], "kalkan" if kalkan else ("cop" if not e.tip in SALDIRI else esya)]
	if sokak != null and sokak.sokuyor(u, e): return [Modeller.SOK, _zaman * .62 + u.no * .37, ""]
	if u.at < 1.6 and u.atis == "sprey": return [Modeller.SPREY, maxf(0, u.at), "sprey"]
	if e.degis > 0 and not u.hareket:
		var o: float = 1 - e.degis / 2.5 + (u.no % 4) * .06
		return [Modeller.KUSAN, clampf(o * 1.7, 0, 1), esya if o > .25 else ""] if o < .55 else [Modeller.DUR, f * .3, esya]
	var uzun: bool = esya in ["plastik", "gazatar"]
	if u.at < (1.95 if u.atis == "firlatici" else .9) and u.atis in ["firlatici", "plastik"]: return [Modeller.DIZ_ATES if _dizde(e, u) else Modeller.ATES, u.at, "gazatar" if u.atis == "firlatici" else "plastik"]
	if u.at < 1.1 and u.atis == "ses": return [Modeller.BOMBA, u.at / 1.1, "tas" if u.at < .8 else ""]
	if u.at < .8 and u.atis == "itis": return [Modeller.KALKAN_VUR, u.at / .8, "kalkan"]
	if u.hareket and uzun and u.hd < 17: return [Modeller.NISAN_YURU, 0.0, esya]
	if taktik != null and e.get("cevre", false): return [Modeller.YURU if u.hareket else Modeller.DUR, f * .3, "tabanca" if u.no == 1 else ""]
	if kalkan and tur in ["armed", "bina"] and not oncu(e, u): return [Modeller.YURU, 0.0, esya] if u.hareket else [Modeller.KALKAN if u.hd < 15 else Modeller.DUR, f, esya]
	if u.hareket and tur in ["armed", "bina"] and u.hd < (MENZIL_BAK if taktik != null else 16.0) and e.tip != "medic": return [Modeller.NISAN_YURU, 0.0, esya if kalkan else ("tufek" if e.tip in UZUN_SILAH else "tabanca")]
	if u.hareket and konvoy is Dag: return [Modeller.NISAN_YURU if u.hd < 34 else Modeller.YURU, 0.0, "tufek"]
	if u.hareket: return [Modeller.YURU, 0.0, "cop" if yontem == "baton" and kavga and esya == "" else esya]
	match tur:
		"konvoy":
			# Mitingdeki koruma silah çekmez: kalabalığa döner, biri kulaklığından konuşur.
			if konvoy is Miting and not u.hareket:
				u.yon = PI
				return [Modeller.ANONS if (u.no + e.no) % 4 == 0 else Modeller.DUR, f * .2, ""]
			var ot2: float = _zaman - u.get("ates_an", -9.0)
			if ot2 < .5: return [Modeller.DIZ_ATES if u.no % 2 else Modeller.ATES, ot2, "tufek" if e.tip in UZUN_SILAH else "tabanca"]
			if konvoy is Konvoy and konvoy.uzun and u.get("kapida", false) and u.get("siper", false) and not u.hareket:
				# Kapının ardında eğilip doğrulur: doğrulunca camın üstünden bakar.
				return [Modeller.NISAN if fmod(f + u.no * .7, 3.2) < 1.5 else Modeller.DIZ_NISAN, f, "tufek" if e.tip in UZUN_SILAH else "tabanca"]
			# Konvoyda silahlı ekip başını tutup çömelmez: diz çöküp silahı doğrultur.
			if u.get("siper", false) and not u.hareket: return [Modeller.DIZ_NISAN, 0.0, "tufek" if e.tip in UZUN_SILAH else "tabanca"]
			if konvoy != null and not konvoy is Miting: return [Modeller.DIZ_NISAN if u.no % 2 else Modeller.NISAN, f, "tufek" if e.tip in UZUN_SILAH else "tabanca"]
			if u.hd < 40: return [Modeller.DIZ_NISAN if u.no % 2 and not u.hareket else Modeller.NISAN, f, "tufek" if e.tip in UZUN_SILAH else "tabanca"]
		"fire":
			if e.tip == "fire": return [Modeller.HORTUM, f, esya] if u.alev != null else [Modeller.DUR, f * .3, ""]
			if u.hd < 14 and u.no % 2 == 0: return [Modeller.TRAFIK, f * .5, esya]
		"crash":
			if e.tip == "traffic" and u.no > 0: return [Modeller.TRAFIK, f * .7, esya]
			if u.hd < 7 and u.no < 2 and ambulans != null: return [Modeller.TEDAVI, f, ""]
		"armed", "bina":
			if taktik != null and giren(e) and u.hd < MENZIL_BAK:
				var ot: float = _zaman - u.get("ates_an", -9.0)
				var es: String = esya if kalkan else ("tufek" if e.tip in UZUN_SILAH else "tabanca")
				if u.get("sira", 0) > 5: return [Modeller.DIZ_NISAN, f, es]
				if ot < .5 and not kalkan: return [Modeller.DIZ_ATES if u.get("diz", false) else Modeller.ATES, ot, es]
				return [Modeller.DIZ_NISAN if u.get("diz", false) and not kalkan else Modeller.NISAN, f, es]
			if tur == "bina" and not kalkan and _zaman - u.get("ates_an", -9.0) < .45: return [Modeller.ATES, _zaman - u.ates_an, "tufek" if e.tip in UZUN_SILAH else "tabanca"]
			if u.hd < 15 and e.tip != "medic": return [Modeller.DIZ_NISAN if _dizde(e, u) and not kalkan and e.tip in UZUN_SILAH else Modeller.NISAN, f, esya if kalkan else ("tufek" if e.tip in UZUN_SILAH else "tabanca")]
		"bomb":
			if e.tip == "eod" and u.hd < 3.4: return [Modeller.TEDAVI, f * .5, ""]
			if e.tip != "eod" and u.no % 2 == 0: return [Modeller.TRAFIK, f * .4, esya]
		"fight", "op", "guard", "savun":
			if tur == "guard" and kisiler.is_empty():
				if e.nokta == 0 and hazirlik > 0 and e.don == "": return [Modeller.SAKIN, f * .5, ""] if u.no % 2 else [Modeller.TRAFIK, f * .4, ""]
				return [Modeller.DUR, f * .3, esya]
			if e.don in ["plastik", "gazatar"] and u.hd < 15: return [(Modeller.DIZ_NISAN if _dizde(e, u) else Modeller.NISAN) if e.ates or u.hd < 11 else Modeller.DUR, f, esya]
			if u.hd < 7.5:
				if e.tip == "liaison": return [Modeller.ANONS, f, esya]
				if e.tip in ["medic", "soldier", "special", "joh", "joak", "komando"]: return [Modeller.NISAN if e.tip != "medic" else Modeller.DUR, f, esya]
				if not kalkan and (tur in ["op", "savun"] and u.hd < 2.8 or yontem == "baton" and kavga and u.hd < 4): return [Modeller.GARD, f, "cop"]
				if kalkan: return [Modeller.KALKAN, f, esya]
				if yontem in ["wait", ""]: return [Modeller.DUR, f * .3, esya]
				return [Modeller.SAKIN, f * .8, "cop" if yontem == "baton" else esya]
	if e.tip == "medic":
		for x in ekipler: for y in x.u: if y.yere and y.p.distance_to(u.p) < 5.5: return [Modeller.TEDAVI, f, ""]
	return [Modeller.DUR, f * .3, esya]

## Birim başına ayrı çoklu ağ; ilk görüldüğünde kurulur.
func _birim_mm(tip: String) -> String:
	var ad := "u_" + tip
	if not _mm.has(ad): _coklu(ad, Modeller.figur(tip), 200)
	return ad

func _say_yaz(ad: String, n: int) -> void:
	_mm[ad].visible_instance_count = n
	_golge[ad].visible_instance_count = n if _kal > 0 and not _uzak else 0

func _sirala(say: Dictionary, tip: String) -> int:
	var n: int = mini(199, say.get(tip, 0))
	say[tip] = n + 1
	return n

func ciz() -> void:
	_kal = Oyun.kal()
	_zaman += _art
	_ciz()
	_zaman -= _art

var _izler: KarIzi
var _kid := 0
## Karda dışarıda yürüyen herkes iz bırakır; bina içine girenler bırakmaz.
func _kar_izi() -> void:
	if _cdt <= 0: return
	if _izler == null:
		_izler = KarIzi.new()
		add_child(_izler)
	var iceride := tur == "bina" and (kusatma == null or not kusatma.dis)
	var l := []
	var ekle := func(o: Dictionary):
		if o.get("ic", false) or o.get("yere", false): return
		var p: Vector2 = o.p
		if iceride and p.y < 2.4 and p.y > -16.3 and absf(p.x) < 11.5: return
		if not _gorunur(p): return
		if not o.has("_kid"):
			_kid += 1
			o._kid = _kid
		l.append([o._kid, p, yer_y(p)])
	for e in ekipler: for u in e.u: ekle.call(u)
	for a in kisiler: if a.git <= 0: ekle.call(a)
	_izler.adim(l, efekt, _cdt)

## Ekran dışındaki kişinin yalnız yeri tutulur; duruşu ve çizimi hesaplanmaz.
func _sakla(o: Dictionary, p: Vector2, yon: float) -> void:
	var v = o.get("_v")
	if v == null: return
	v.c = p
	v.yon = yon

## Yerinde duran kişi iki karede bir yenilenir; ara karede çoklu ağdaki yeri olduğu gibi kalır.
func _durgun(o: Dictionary, p: Vector2, say: Dictionary) -> bool:
	var v = o.get("_v")
	if v == null or not v.dg or _cdt > .04 or _cdt <= 0: return false
	if v.atla:
		v.atla = false
		var n: int = say.get(v.ad2, 0)
		if n == v.n and v.uz == _uzak and v.kal == _kal and v.c.distance_squared_to(p) < .04 and not dovus.mesgul(o) and o.get("et_sn", 0.0) <= 0:
			say[v.ad2] = n + 1
			v.ek = _cdt
			return true
	return false

func _ciz() -> void:
	_cdt = clampf(_zaman - _son_ciz, 0, .2)
	_son_ciz = _zaman
	efekt.ilerle(_zaman)
	_kadraj_olc()
	if kar_: _kar_izi()
	_duvar_ciz()
	_halk_say.clear()
	var i := 0
	for a in kisiler:
		if i >= 690: break
		if a.gecikme > 0 or gizli(a.nokta): continue
		if not _gorunur(a.p):
			_sakla(a, a.p + a.itme, a.yon)
			continue
		if _durgun(a, a.p + a.itme, _halk_say):
			i += 1
			continue
		_halk(a, a.p + a.itme, a.yon, 0, _kisi_eylem(a), _gor(a))
		i += 1
	var sd := 0
	for s in isaretler:
		if tur == "bomb": break      # paketin kendi modeli var, insan çizilmez
		if s.tamam or s.has("alev") or s.has("alindi") or i >= 700 or gizli(s.oda): continue
		if tarama != null:
			if not s.bulundu: continue
			for j in s.arka.size():
				var on: Vector2 = s.arka[j - 1] if j > 0 else s.bulan.p
				_halk({"no": s.no + j}, s.arka[j], _yone(on - s.arka[j]), 0, [Modeller.YURU if s.bulan.has("u") else Modeller.YUMRUK, _zaman * 4 + j, ""], _sivil(s.no + j, 19 + (s.no + j) % 5))
				i += 1
			continue
		if s.has("sik"):
			_halk(s, s.p, _yone(s.sik.arac - s.p), 0, [Modeller.COMEL, _zaman * 3, ""], _sivil(int(absf(s.p.x * 7)) + 3, 19))
			i += 1
			continue
		if s.has("kat"):      # penceredeki kişi; merdivendeyken sepetle birlikte iner
			var yer := Vector3(s.pen.x, s.kat - 1.0, s.pen.y)
			if s.has("merdiven"):
				for a in araclar: if a.has("kur") and is_same(a.kur.k, s) and a.kur.hal == "in": yer = a.kur.tut
			_halk(s, Vector2(yer.x, yer.z), PI, yer.y, [Modeller.YUMRUK if not s.has("merdiven") else Modeller.DUR, _zaman * 5, ""], _sivil(int(absf(s.p.x * 7)) + 3, 19))
			i += 1
			continue
		var ey: int = Modeller.YURU if s.cikis and not s.has("bek") else {"crash": Modeller.YATIS, "search": Modeller.YUMRUK, "fire": Modeller.GOZ if s.get("nefes", 99) < 20 else Modeller.YUMRUK}.get(tur, Modeller.COMEL)
		if tur == "armed" and s.il > 0: ey = Modeller.YURU
		_halk(s, s.p, (1.9 if s.p.x > 0 else -1.2) if tur == "crash" else PI, 0, [ey, _zaman * 5, ""], _sivil(int(absf(s.p.x * 7)) + 3 if not s.has("no") else s.no, 19 + int(s.get("no", 0)) % 5))
		if not s.has("no"): s.no = int(absf(s.p.x * 7 + s.p.y * 3))
		i += 1
	for t in sahne:
		if i >= 770: break
		var sed: bool = t.get("sedye", false) and t.sn < 9.01 and t.tut
		if sed and sd < 8:
			_mm.sedye.set_instance_transform(sd, Transform3D(Basis(Vector3.UP, t.yon), Vector3(t.p.x, 0, t.p.y)))
			sd += 1
		_halk(t, t.p, t.yon, .55 if sed else t.get("y", 0.0), [Modeller.KELEPCE_YURU if t.get("kelepce", false) else t.ey, _zaman * 4 + t.no, ""], t.gor if t.has("gor") else _sivil(t.no, 26 if t.get("silah", false) else -1))
		i += 1
	if saglik != null:
		for x in saglik.sedyeler():
			if sd >= 8: break
			_mm.sedye.set_instance_transform(sd, Transform3D(Basis(Vector3.UP, x[1]), Vector3(x[0].x, 0, x[0].y)))
			sd += 1
			_halk(x[2], x[0], x[1], .55, [Modeller.YATIS, 0.0, ""], _sivil(int(x[2].il * 7) + 3, 19))
			i += 1
	_mm.sedye.visible_instance_count = sd
	for t in taraftar:
		if i >= 775: break
		if not _gorunur(t.p):
			_sakla(t, t.p, t.yon)
			continue
		_halk(t, t.p, t.yon, 0, [Modeller.YUMRUK if t.no % 11 == 0 and fposmod(_zaman + t.no, 5) < 2 else Modeller.YURU, _zaman * 5 + t.no, ""], _sivil(t.no, [16, 19][t.takim]))
		i += 1
	if vip != null and not vip.tamam:
		_halk(vip, vip.p, -PI / 2, 0, [Modeller.YURU, 0.0, ""], _sivil(1, 25))
		i += 1
	halk.ciz()
	gelisme.ciz()
	bicak.ciz()
	if kusatma != null: kusatma.ciz()
	if konvoy != null: konvoy.ciz()
	for ad in _mm: if ad.begins_with("h:"): _say_yaz(ad, _halk_say.get(ad, 0))
	var say := {}
	var k := 0
	for e in ekipler:
		for u in e.u:
			if u.has("_v") and e.tip != "k9" and not _gorunur(u.p):
				_sakla(u, u.p, u.yon)
				continue
			if e.tip != "k9" and not u.hareket and not u.yere and u.salla <= 0 and u.at > 2 and _durgun(u, u.p, say): continue
			if not u.has("fark"): u.fark = [Uniforma.fark(e.no * 131 + u.no * 17 + 5)]
			_kukla(_birim_mm(e.tip), _sirala(say, e.tip) if _gorunur(u.p) else -1, u, u.p, u.yon, u.get("atla", 0.0) + u.get("tirman", 0.0), _ekip_eylem(e, u), u.fark, u.get("egik", 0.0))
			if e.tip == "k9" and not u.yere and k < 12:
				var yn: float = u._v.yon
				var c: Vector2 = u.p + Vector2(cos(yn), -sin(yn)) * .8 - Vector2(sin(yn), cos(yn)) * .5
				_mm.kopek.set_instance_transform(k, Transform3D(Basis(Vector3.UP, yn), Vector3(c.x, 0, c.y)))
				_mm.kopek.set_instance_custom_data(k, Color(fposmod(u._v.ad * 1.6, TAU * 5), clampf(u._v.h / 3.0, 0, 1), 1.0 if tur == "search" and u._v.h < 1 else 0.0, 0))
				k += 1
	_mm.kopek.visible_instance_count = k
	for a in araclar:
		if a.tip != 7 or a.indi: continue
		# Yunuslar motosikletle gelir, durunca iner.
		for j in 2:
			var o: Dictionary = a.get_or_add("s%d" % j, {})
			var yn: float = a.dugum.rotation.y
			_kukla(_birim_mm("yunus"), _sirala(say, "yunus"), o, a.p + Vector2(sin(yn), cos(yn)) * (.02 + j * .42), yn, .2, [Modeller.SURUS, 0.0, ""], [Uniforma.fark(j)], a.g.egim.y if a.has("g") else 0.0)
			o._v.yon = yn
	if konvoy == null: _kukla(_birim_mm("chief"), _sirala(say, "chief"), _sef, sef, 0, 0, [Modeller.ANONS if anons > 8 else (Modeller.YURU if sokak != null and sokak.yuruyor else Modeller.DUR), _zaman * (4.0 if sokak != null else 2.0), "megafon" if anons > 8 else ""], [Vector2i.ZERO])
	if joh != null and joh.nisanci >= 0:
		var hd: Vector2 = noktalar[joh.nisanci].p - joh.nis_p
		_kukla(_birim_mm("joh"), _sirala(say, "joh"), joh.nis, joh.nis_p, _yone(hd), 0, [Modeller.NISAN, _zaman, Uniforma.BIRIM.joh[3]], [Uniforma.fark(77)])
	if saglik != null:
		for x in saglik.figurler():
			var f: Dictionary = x[0]
			_kukla(_birim_mm("medic"), _sirala(say, "medic"), f, f.p, f.yon, 0, [x[1], _zaman * 5 + f.no, ""], [Uniforma.fark(f.no)])
	for ad in _mm: if ad.begins_with("u_"): _say_yaz(ad, say.get(ad.substr(2), 0))
	for a in araclar + ([ambulans] if ambulans != null else []) + (saglik.ekler() if saglik != null else []) + isler.filter(func(j): return j.arac != null).map(func(j): return j.arac):
		var gp: Vector2 = a.p
		if _ara and a.has("onc") and gp.distance_squared_to(a.onc) < 9.0: a.p = a.onc.lerp(gp, _art / ADIM)
		_arac_ciz(a, _cdt)
		a.p = gp
	if _cdt > 0: _efekt_ciz(_cdt)

var _cakarli := []          # [araç, lamba renkleri, faz]
var _vuru: Array[OmniLight3D] = []
## Çakarın insanlara ve duvarlara vuran ışığı: görüşe en yakın iki araçta birer kırmızı mavi lamba.
func cakar_isigi(bak: Vector2) -> void:
	if not _gece or Oyun.kal() == 0 or _cakarli.is_empty():
		for l in _vuru: l.visible = false
		return
	while _vuru.size() < 4:
		var l := OmniLight3D.new()
		l.omni_range = 17.0
		l.omni_attenuation = 1.2
		l.light_specular = .4
		l.shadow_enabled = false
		add_child(l)
		_vuru.append(l)
	var s := _cakarli.filter(func(x): return is_instance_valid(x[0].dugum) and x[0].dugum.visible)
	s.sort_custom(func(x, y): return x[0].p.distance_squared_to(bak) < y[0].p.distance_squared_to(bak))
	var z: float = Oyun.cakar_saat
	for i in 2:
		var var_ := i < s.size()
		for y in 2:
			var l := _vuru[i * 2 + y]
			l.visible = var_
			if not var_: continue
			var d: Node3D = s[i][0].dugum
			l.position = d.position + d.basis * Vector3(-2.2 if y == 0 else 2.2, s[i][1][2] + .7, 0)
			l.light_color = s[i][1][y]
			l.light_energy = 3.2 * pow(maxf(0.0, sin(TAU * (fposmod((z + s[i][2]) * 1.25, 1.0) + y * .5))), .7)

## Araç duruşu: yön arka aksın izinden, yatma ivmeden, tekerlek dönüşü gidilen yoldan hesaplanır.
func _arac_ciz(a: Dictionary, dt: float) -> void:
	var d: MeshInstance3D = a.dugum
	var hava: bool = a.get("hava", false)
	var L: float = Modeller.ARAC[a.tip][0] if Modeller.ARAC.has(a.tip) else (1.6 if a.tip == 7 else 4.0)
	if not a.has("g"):
		var ilk: Vector2 = (a.yol[0] - a.p).normalized() if not a.yol.is_empty() else Vector2(-sin(a.get("ha", 0.0)), -cos(a.get("ha", 0.0)))
		a.g = {"arka": a.p - ilk * L * .36, "son": a.p, "donme": 0.0, "hz": 0.0, "ivme": 0.0, "egim": Vector2.ZERO, "eh": Vector2.ZERO, "dir": 0.0, "yon": _yone(ilk), "kule": 0.0, "mrd": 0.0, "ivh": Vector2.ZERO, "hv": Vector2.ZERO}
		d.rotation.y = a.g.yon
		if not hava:
			var h := Modeller.isik_havuzu(L)
			var ic_: Node3D = d.get_node("Govde")
			Modeller.deger(h, "tepe", 1.0)
			Modeller.deger(h, "far", .34 if _gece else 0.0)
			var fz := fposmod(a.p.x * .37 + a.p.y * .61 + a.tip * .23, 9.0)
			var lr := Modeller.lamba_rengi(a.get("lamba", a.tip))
			if lr.is_empty(): Modeller.deger(h, "tepe", 0.0)
			else:
				Modeller.deger(h, "guc", .85 if _gece else .3)
				Modeller.deger(h, "islak", 1.3 if _gece and not kar_ else 0.0)
				Modeller.deger(h, "yuk", lr[2])
				for x in 2: Modeller.deger(h, "r%d" % (x + 1), Vector3(pow(lr[x].r, 1.7), pow(lr[x].g, 1.7), pow(lr[x].b, 1.7)))
				var pr := Modeller.parilti(a.get("lamba", a.tip))
				Modeller.deger(pr, "boy", 3.4 if _gece else 1.7)
				Modeller.deger(pr, "faz", fz)
				pr.position = -ic_.position
				ic_.add_child(pr)
				_cakarli.append([a, lr, fz])
			Modeller.deger(h, "faz", fz)
			Modeller.deger(d, "faz", fz)
			d.add_child(h)
		Modeller.deger(d, "tepe", 1.0)
	var g: Dictionary = a.g
	# Yerine oturmuş araçta hesaplanacak bir şey yok; yalnız kulesi işler.
	var otur: bool = not hava and a.tip != 7 and sokak == null and a.p == g.son and g.hz < .01 and absf(g.ivme) < .05 and g.eh.length_squared() < .0001 and g.egim.length_squared() < .0001 and a.get("indi", false) and not a.has("ka") and (savunma == null or absf(wrapf(a.get("ha", g.yon) - g.yon, -PI, PI)) < .01)
	if otur and g.get("otur", false):
		if dt > 0: _su_topu(a, d, dt)
		return
	g.otur = otur and dt > 0
	var ic: Node3D = d.get_node("Govde")
	if dt > 0:
		var f: Vector2 = a.p - g.son
		var yol_ := f.length()
		if yol_ > 8:
			g.arka += f
			yol_ = 0.0
		g.son = a.p
		var hz := yol_ / dt
		g.ivme = lerpf(g.ivme, clampf((hz - g.hz) / dt, -14, 14), minf(1, dt * 9))
		g.hz = hz
		var geri_: bool = a.get("geri", false)
		if geri_ != g.get("geri", false) and yol_ > .0005:
			g.geri = geri_
			g.arka = a.p * 2.0 - g.arka - f * 2.0      # iz noktası gövdenin öbür ucuna geçer
		var vites := -1.0 if g.get("geri", false) else 1.0
		var hedef_e := Vector2.ZERO
		if hava:
			var hv := f / dt if yol_ > 0 else Vector2.ZERO
			g.ivh = g.ivh.lerp((hv - g.hv) / dt, minf(1, dt * 4))
			g.hv = hv
			if hz > .6 and not a.tip in Yangin.UCAKLAR: g.yon = lerp_angle(g.yon, _yone(f), 1 - exp(-2.6 * dt))
			# Gövde gittiği yöne burun verir, frenlerken geriye yaslanır.
			var ileri := Vector2(-sin(g.yon), -cos(g.yon))
			var it: Vector2 = hv * .017 + g.ivh * .012
			hedef_e = Vector2(-clampf(it.dot(ileri), -.4, .4), -clampf(it.dot(Vector2(-ileri.y, ileri.x)), -.4, .4))
			g.egim = g.egim.lerp(hedef_e, 1 - exp(-3 * dt))
		else:
			# Sokakta yerine oturan araç barikata doğrulur, eğik kalmaz.
			if a.has("ka"):
				g.dir = lerpf(g.dir, clampf(wrapf(a.ha - g.yon, -PI, PI) * 14.0, -.5, .5), minf(1, dt * 8))
				g.yon = a.ha
				g.arka = a.p - Vector2(-sin(g.yon), -cos(g.yon)) * L * .36
			elif (sokak != null and a.yol.size() <= 1 or savunma != null and a.yol.is_empty()) and a.get("indi", false) and a.has("ha"):
				g.yon = lerp_angle(g.yon, a.ha, 1 - exp(-1.6 * dt))
				g.arka = a.p - Vector2(-sin(g.yon), -cos(g.yon)) * L * .36
			if yol_ > .0005 and not a.has("ka"):
				var iz: Vector2 = a.p - g.arka
				g.arka = a.p - iz.normalized() * L * (.46 if a.tip in Oyun.ITFAIYE else .36)
				var yeni := _yone(iz * vites)
				var don := wrapf(yeni - g.yon, -PI, PI)
				g.yon = yeni
				var yonelim := wrapf(_yone(f * vites) - yeni, -PI, PI) * vites
				g.dir = lerpf(g.dir, clampf(yonelim * 1.4, -.62, .62), minf(1, dt * 10))
				hedef_e.y = clampf(don / dt * hz * .011, -.42 if a.tip == 7 else -.075, .42 if a.tip == 7 else .075) * (1 if a.tip == 7 else -1)
			hedef_e.x = clampf(g.ivme * .0055, -.06, .05)
			# Yaylanma: frenden sonra gövde bir iki kez salınıp oturur.
			g.eh += ((hedef_e - g.egim) * 95.0 - g.eh * 8.5) * minf(dt, .034)
			g.egim += g.eh * minf(dt, .034)
			g.donme = fposmod(g.donme + yol_ * vites, 1000.0)
			if g.ivme < -4.5 and hz > 1.5:
				var geri := Vector2(sin(g.yon), cos(g.yon)) * L * .34
				for s in [-.8, .8]: efekt.toz(efekt.v3(a.p + geri + geri.orthogonal().normalized() * s, .1), efekt.v3(f / dt * .25), efekt.adet(14, dt), Color(.85, .87, .9, .3) if kar_ else Color(.74, .74, .74, .24), 1.5)
	d.position = Vector3(a.p.x, yer_y(a.p) + a.get("yuk", 0.0) + (sin(_zaman * 1.5 + a.get("sira", 0)) * .25 if hava else 0.0), a.p.y)
	if a.tip in Yangin.UCAKLAR: d.position.y = a.get("yuk", 14.0)      # araziyi izlemez, sallanmaz
	d.rotation.y = g.yon
	if not hava and (yangin != null and yangin.orman or konvoy is Karayel):
		# Yamaçtaki araç zemine oturur.
		var n := Vector3(yer_y(a.p - Vector2(1.5, 0)) - yer_y(a.p + Vector2(1.5, 0)), 3.0, yer_y(a.p - Vector2(0, 1.5)) - yer_y(a.p + Vector2(0, 1.5))).normalized()
		d.basis = Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, g.yon)
		d.position.y += .2 if a.p.y < 0 else 0.0
	if a.tip == 7 and a.get("indi", false): g.egim = g.egim.lerp(Vector2(0, .2), minf(1, dt * 4))
	if a.tip in Yangin.UCAKLAR: g.egim = Vector2.ZERO      # uçak hızından burun vermez, düz süzülür
	# Toprak yolda giden ağır araç sarsılır.
	var sars := 0.0
	if not hava and a.p.y < -2 and yangin != null and yangin.orman and g.hz > .5: sars = minf(1.0, g.hz / 8.0)
	ic.rotation = Vector3(g.egim.x + sin(g.donme * 2.3) * .006 * sars, 0, g.egim.y + sin(g.donme * 1.4 + 1.0) * .011 * sars)
	Modeller.deger(d, "egim", g.egim)
	if hava:
		var kok: Node3D = ic.get_node("Ic")
		for n in kok.get_children():
			if n.name.begins_with("Pervane"): n.rotation.y = _zaman * (31.0 if a.tip != 30 else 47.0)
			elif n.name == "Kuyruk": n.rotation = Vector3(_zaman * 43.0, 0, PI / 2)
			elif n.name == "KuyrukModel": n.rotation.x = _zaman * 43.0
			elif n.name.begins_with("Pal"): n.rotation.z = _zaman * 37.0
		if dt > 0: _motor_sesi(a)
		if a.tip != 30 and not a.tip in Yangin.UCAKLAR and dt > 0:
			for i in efekt.adet(9, dt):
				var y := Vector2.from_angle(randf() * TAU)
				efekt.toz(efekt.v3(a.p + y * randf_range(1.5, 3.5), .1 + yer_y(a.p)), efekt.v3(y * 5), 1, Color(.95, .97, 1, .22) if kar_ else Color(.8, .77, .7, .13), 2.2)
		return
	Modeller.deger(d, "donme", g.donme)
	Modeller.deger(d, "direksiyon", g.dir)
	Modeller.deger(d, "fren", 1.0 if g.ivme < -1.5 or g.hz < .05 and not a.get("indi", true) else 0.0)
	if dt > 0: _su_topu(a, d, dt)

## Helikopter pervanesi ve uçak motoru: yaklaşırken yükselir, uzaklaşırken söner.
func _motor_sesi(a: Dictionary) -> void:
	if a.tip == 30: return
	if not a.tip in Yangin.UCAKLAR: return Ses.motor("heli", .3 if a.yol.is_empty() and a.get("hal", "") != "dok" else .6)
	if a.get("hal", "") == "ucus": Ses.motor("ucak", clampf(1.0 - absf(a.u) / 300.0, .05, 1.0) * .85)
	elif a.get("hal", "") == "gel" and a.bek < 5: Ses.motor("ucak", .04 + (5.0 - a.bek) * .025)

## TOMA ve itfaiye su topu hedefe döner, namlu hizalanınca su çıkar. Merdiven yangında kalkar.
func _su_topu(a: Dictionary, d: MeshInstance3D, dt: float) -> void:
	var ic := d.get_node("Govde/Ic")
	if a.tip in Araclar.TARET: return _taret(a, d, ic.get_node("Kule"), dt)
	if a.tip == 40:
		# Kanatlar yolda ön plakanın üstüne katlıdır, araç yerleşince yanlara açılır.
		a.g.kule = move_toward(a.g.kule, 1.0 if a.indi and a.yol.is_empty() else 0.0, dt * .55)
		var o := smoothstep(0.0, 1.0, a.g.kule)
		for s in [-1, 1]: ic.get_node("Kanat%d" % s).rotation.y = s * PI * (1 - o)
		return
	var n: Node3D = null
	var uc := Vector3(0, .32, -1.55)
	if ic.has_node("Kule"): n = ic.get_node("Kule")
	elif ic.has_node("Merdiven"): n = ic.get_node("Merdiven")
	else: return
	var acik: bool = a.get("su_sn", 0.0) > 0 and (a.yol.is_empty() or sokak != null and a.indi)
	if a.tip == 1 and tur != "fire":
		if not a.su: acik = false
		if a.get("su_kim") != null and acik: a.su_hedef = a.su_hedef.lerp(efekt.v3(a.su_kim.p + a.su_kim.itme, .9), minf(1, dt * 5)) if a.su_hedef != Vector3.ZERO else efekt.v3(a.su_kim.p, .9)
	var hd: Vector3 = a.get("su_hedef", Vector3.ZERO)
	var f := Vector2(hd.x, hd.z) - Vector2(n.global_position.x, n.global_position.z)
	var ist := wrapf(_yone(f) - d.rotation.y, -PI, PI) if acik else 0.0
	if a.tip == 26 and a.has("kur") and a.kur.hal != "sur": return _merdiven_kur(a, d, n, dt)
	a.g.kule = rotate_toward(a.g.kule, ist, dt * (2.4 if a.tip != 26 else .7))
	if a.tip == 26:
		a.g.mrd = move_toward(a.g.mrd, 1.0 if tur == "fire" and a.indi and a.yol.is_empty() else 0.0, dt * (.28 if a.yol.is_empty() else .7))      # yolda merdiven toplanır
		var m := smoothstep(0.0, 1.0, a.g.mrd)
		n.rotation = Vector3(m * .62, a.g.kule * m, 0)
		n.get_node("Uzanti").position.z = -5.2 * smoothstep(.35, 1.0, a.g.mrd)
		uc = Vector3(0, .7, -12.2)
		if a.g.mrd < 1: acik = false
	else: n.rotation = Vector3(clampf(f.length() * .012, 0, .22) if acik else 0.0, a.g.kule, 0)
	a.su_hiz = acik and absf(wrapf(a.g.kule - ist, -PI, PI)) < .2
	if not a.su_hiz: return
	if a.tip == 1: for s in [-.22, .22]: efekt.su_huzmesi(n.global_transform * (uc + Vector3(s, 0, 0)), hd + n.global_basis.x * s * 3.0, dt * .6, false)
	else: efekt.su_huzmesi(n.global_transform * uc, hd, dt, true)
	if yangin != null and yangin.orman and a.tip != 1: efekt.su_huzmesi(n.global_transform * (uc + Vector3(.2, 0, 0)), hd + n.global_basis.x, dt, true)      # ağaçların arasından seçilsin
	if randf() < dt * .4: efekt.leke(Vector2(hd.x, hd.z) + Vector2(randf_range(-1, 1), randf_range(-1, 1)), Vector2.ONE * randf_range(2.5, 4.5), randf() * TAU, 22, Color(.1, .16, .26, .13 if _gece else .2))

## Kurtarmada merdiven sepeti hedefe götürür: döner, açısını ve boyunu ayarlar.
func _merdiven_kur(a: Dictionary, d: MeshInstance3D, n: Node3D, dt: float) -> void:
	var f: Vector3 = a.kur.tut - n.global_position
	var yatay := Vector2(f.x, f.z)
	a.g.kule = rotate_toward(a.g.kule, wrapf(_yone(yatay) - d.rotation.y, -PI, PI), dt * 1.6)
	a.g.mrd = move_toward(a.g.mrd, 1.0, dt * .5)
	var boy := Vector3(yatay.length(), f.y, 0).length()
	var uzama := clampf(boy - 7.0, 0.0, 9.0)
	n.rotation = Vector3(atan2(f.y, maxf(1.0, yatay.length())) * a.g.mrd, a.g.kule, 0)
	var u: Node3D = n.get_node("Uzanti")
	u.position.z = lerpf(u.position.z, -uzama, minf(1, dt * 3))
	a.su_hiz = false

## Dönen taret: hedefi izler, atışta geri teper. Biber topu ve ses paneli de buradan çizilir.
func _taret(a: Dictionary, d: MeshInstance3D, n: Node3D, dt: float) -> void:
	var T: Array = Araclar.TARET[a.tip]
	var hed = a.get("nisan")
	var ist := 0.0
	if a.tip in Araclar.SILAHLI and a.indi and tur in ["armed", "bina"]: ist = sin(_zaman * .45 + a.sira * 1.7) * .7      # hedef yokken çevreyi tarar
	if hed != null and a.indi and (not kisiler.is_empty() or konvoy != null): ist = wrapf(_yone(hed - a.p) - d.rotation.y, -PI, PI)
	a.g.kule = rotate_toward(a.g.kule, ist, dt * 2.6)
	a.g.tep = maxf(0, a.g.get("tep", 0.0) - dt * 4.5)
	var hiz_ := sin(_zaman * 55) * .006 if a.tip == 37 and a.su_sn > 0 else 0.0
	var egim := 0.0
	if a.tip in [37, 39] and hed != null and a.indi: egim = clampf(-1.4 / maxf(3.0, hed.distance_to(a.p)), -.32, 0)
	n.rotation = Vector3(egim + a.g.tep * .07 + hiz_, a.g.kule, 0)
	n.position = Araclar.taret_yeri(a.tip) + Vector3(sin(a.g.kule), 0, cos(a.g.kule)) * (a.g.tep * .16 + absf(hiz_) * 3)
	a.tyon = d.rotation.y + a.g.kule
	if a.tip == 37:
		# Pervane sıkarken hızlanır, kesilince yavaşlayarak durur.
		a.g.fan = move_toward(a.g.get("fan", 0.0), 26.0 if a.su_sn > 0 else 0.0, dt * (30.0 if a.su_sn > 0 else 9.0))
		n.get_node("Fan").rotation.z += a.g.fan * dt
	if a.tip == 37 and a.su_sn > 0 and dt > 0:
		if absf(wrapf(a.g.kule - ist, -PI, PI)) < .2: efekt.biber_huzmesi(n.global_transform * T[1], efekt.v3(hed + (hed - a.p).normalized() * 2.5 + Vector2(sin(_zaman * 2.1), cos(_zaman * 1.6)) * .9, .9 if sokak == null else 2.9), dt)
	if a.get("dalga", false):
		a.dalga = false
		a.g.tep = .6
		efekt.ses_dalgasi(n.global_transform * T[1], Vector2(-sin(a.tyon), -cos(a.tyon)))

## Kapsül namludan çıktığı an: parlama, duman, ses, taretin geri tepmesi.
func _kapsul_cikti(k: Dictionary) -> void:
	if k.arac != null and k.arac.tip in Araclar.TARET:
		var n: Node3D = k.arac.dugum.get_node("Govde/Ic/Kule")
		k.a = n.global_transform * (Araclar.TARET[k.arac.tip][1] + Vector3(randf_range(-.4, .4), 0, 0))
		k.arac.g.tep = 1.0
	efekt.namlu(k.a, k.yon)
	efekt.toz(k.a, k.yon * 2.5, 4, Color(.93, .93, .9, .45), .9)
	Ses.gurultu("pop", .22, .5, .5)

func _efekt_ciz(dt: float) -> void:
	for f in _efekt:
		match f.tur:
			"gaz":
				if f.alt == "sprey":
					for u in f.kim:
						if u.at < .34 or u.at > 1.3 or u.atis != "sprey" or u.yere: continue
						# Huzme elin süpürme hareketini izler.
						var yn: float = (u._v.yon if u.has("_v") else u.yon) + sin((u.at - .3) * 7.0) * .24
						var ileri := Vector2(-sin(yn), -cos(yn))
						var l: float = maxf(1.6, u.sh.distance_to(u.p))
						efekt.sprey(efekt.v3(u.p + ileri * 1.0 + Vector2(-ileri.y, ileri.x) * .24, 1.5), efekt.v3(u.p + ileri * l, 1.35), dt)
					if f.t > .35: efekt.gaz_bulutu(f.p, f.r * .7, .35 + .65 * f.t / f.sn, dt * .55, Color(.95, .82, .62))
				else:
					for k in f.kap:
						if f.gec < k.g: continue
						if not k.has("cikti"):
							k.cikti = true
							_kapsul_cikti(k)
						var o := clampf((f.gec - k.g) / (f.ucus - k.g), 0, 1)
						var y := Vector3(k.a).lerp(efekt.v3(k.b, .1), o)
						y.y += sin(o * PI) * 2.6
						# Yere düşünce sekip yuvarlanır.
						if o >= 1:
							var z := minf(1, f.t * 1.6)
							y = efekt.v3(k.b + Vector2.from_angle(k.sap) * .7 * (1 - (1 - z) * (1 - z)), .1 + absf(sin(z * PI * 2)) * .5 * (1 - z))
						efekt.cisim(k, "kapsul", y, _zaman * 17 * (1 - minf(1, f.t * 1.6)) + 1.5)
						if f.gec < f.ucus:
							for i in efekt.adet(38, dt): efekt.at("duman", y, efekt.rast(.3), randf_range(.4, .8), .12, .6, Color(.92, .93, .9, .45), 0, 0, 0, .6)
						else: efekt.gaz_bulutu(Vector2(y.x, y.z), f.r, f.t / f.sn, dt / f.kap.size() * (1.0 if f.kap.size() == 1 else 1.7))
			"ates":
				var o: float = 1 - smoothstep(.7, 1.0, f.t / f.sn)
				for j in 3: efekt.alev(efekt.v3(f.p + Vector2.from_angle(j * 2.1) * .55, .15), .75 * o + .15, dt * .6, .6, j == 0)
			"ses", "flas":
				if f.t < 0: continue
				var o: float = f.t / f.sn
				efekt.cisim(f, "kapsul", efekt.v3(f.p.lerp(f.h, o), lerpf(1.7, .2, o) + sin(o * PI) * (2.6 if f.tur == "ses" else .5 if tur == "bina" else 3.0)), _zaman * 15)
			"at":
				var o: float = f.t / f.sn
				var y := efekt.v3(f.p.lerp(f.h, o), lerpf(1.7, .5, o) + sin(o * PI) * 3.6)
				efekt.cisim(f, "molotof" if f.ne == "ates" else f.ne, y, _zaman * 11)
				if f.ne == "ates":
					for i in efekt.adet(50, dt): efekt.at("alev", y + Vector3(0, .15, 0), efekt.rast(.4) + Vector3(0, .8, 0), .35, .45, .1, Color.WHITE, 2, 1, 0, .4)
	if yangin != null: yangin.ciz(dt)
	if sokak != null: sokak.ciz(dt)
	for p in _tuten: efekt.buhar(efekt.v3(p, .95), 5, dt, Color(.85, .87, .9, .25))
	if tur == "fire":
		for e in ekipler:
			if e.tip != "fire": continue
			for u in e.u:
				if u.yere: continue
				if u.alev != null and not u.hareket and u.has("_v"):
					var il := Vector2(-sin(u._v.yon), -cos(u._v.yon))
					var s: Dictionary = u.alev
					if not s.tamam: efekt.su_huzmesi(efekt.v3(u.p + il * .9 + Vector2(-il.y, il.x) * .2, 1.15 + yer_y(u.p)), Vector3(s.yer.x, s.y + .3 + yer_y(s.yer), s.yer.y), dt * .7, true)
			_hortum_ciz(e)

## Araçtan ilk itfaiyeciye uzanan su hortumu.
func _hortum_ciz(e: Dictionary) -> void:
	var g := saglam(e)
	if e.kaynak == null or g.is_empty(): return
	if not _hortum.has(e.no):
		var m := MeshInstance3D.new()
		m.mesh = ImmediateMesh.new()
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("c98a1b")
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material_override = mt
		add_child(m)
		_hortum[e.no] = m
	var im: ImmediateMesh = _hortum[e.no].mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var a: Vector2 = e.kaynak.p + Vector2(1.3, .5)
	var b: Vector2 = g[0].p + Vector2(.25, .2)
	var f := b - a
	var yan := f.orthogonal().normalized()
	for i in 25:
		var o := i / 24.0
		var p := a + f * o + yan * sin(o * TAU * 1.25) * 1.1 * sin(o * PI)
		var y := .1 + .9 * pow(1 - o, 14) + .95 * pow(o, 16)
		im.surface_set_normal(Vector3.UP)
		im.surface_add_vertex(efekt.v3(p + yan * .09, y + yer_y(p)))
		im.surface_set_normal(Vector3.UP)
		im.surface_add_vertex(efekt.v3(p - yan * .09, y + yer_y(p)))
	im.surface_end()

func efektler() -> Array: return _efekt
func gizli(oda: int) -> bool: return kusatma != null and kusatma.dis and oda >= 0 or tur == "bina" and oda >= 0 and not noktalar[oda].bilinen
