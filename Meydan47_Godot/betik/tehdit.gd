class_name Tehdit
extends RefCounted
## Brifingdeki istihbarat: iki olasılık söylenir, oyuncu yalnız birine tedbir alır, görev sırasında
## biri gerçekten olur. Tedbir doğruysa prim gelir; yanlışsa oyuncu saniyeler içinde karar verir.

const SURE := 9.0          # karar süresi (oyun değil, gerçek saniye)

## bilgi: istihbarat cümlesi, tedbir: düğme, ad: olayın başlığı, tuttu: tedbir işe yarayınca, patladi: yaramayınca,
## zarar: yarala | guven | gergin | yay | sure
const TABLO := {
	"fenalasma": {"bilgi": "Rehinelerden biri kalp hastası olabilir", "tedbir": "Doktorlu tim · rehineye anında bakar", "ad": "REHİNE FENALAŞTI!", "tuttu": "Doktor içeri alındı, rehine nefes alıyor.", "patladi": "Rehinelerden biri yere yığıldı!", "zarar": "guven"},
	"tuzak": {"bilgi": "Kapılardan biri tuzaklanmış olabilir", "tedbir": "Bomba uzmanı · kapıları önceden yoklar", "ad": "TUZAKLI KAPI!", "tuttu": "Uzman teli kesti, tim içeri yürüdü.", "patladi": "Kapıda düzenek patladı!", "zarar": "yarala"},
	"sicrama": {"bilgi": "Kıvılcımlar ateş hattının gerisine sıçrayabilir", "tedbir": "Artçı gözetleme · sıçrayan odağı büyümeden bastırır", "ad": "KIVILCIM SIÇRADI!", "tuttu": "Artçı ekip yeni odağı büyümeden söndürdü.", "patladi": "Hattın gerisinde yeni bir odak parladı!", "zarar": "yay"},
	"pusu": {"bilgi": "Yakında pusuya yatmış biri olabilir", "tedbir": "Gözcü timi · pusuyu önceden görür", "ad": "PUSU!", "tuttu": "Gözcü gördü: pusucu ateş edemeden yakalandı.", "patladi": "Yandan ateş açıldı, tim açıkta!", "zarar": "yarala"},
	"yarali": {"bilgi": "Yaralı ya da hasta bir sivil olabilir", "tedbir": "Sağlık timi · yaralıya anında yetişir", "ad": "YARALI SİVİL!", "tuttu": "Sağlıkçılar saniyeler içinde yetişti. Hayatta.", "patladi": "Bir sivil yerde, yardım edecek kimse yok!", "zarar": "guven"},
	"kacak": {"bilgi": "Biri arka yoldan kaçmayı deneyebilir", "tedbir": "Kaçış yolu timi · yolu önceden tutar", "ad": "ŞÜPHELİ KAÇIYOR!", "tuttu": "Arka yol tutulmuştu: kaçan kucağımıza geldi.", "patladi": "Şüpheli arka yoldan sıyrılıyor!", "zarar": "sure"},
	"provokator": {"bilgi": "Kalabalığa kışkırtıcı karışmış olabilir", "tedbir": "Sivil ekip · kışkırtanı sessizce alır", "ad": "KIŞKIRTMA!", "tuttu": "Sivil ekip kışkırtanı kimse anlamadan aldı.", "patladi": "Biri kalabalığı ateşliyor!", "zarar": "gergin"},
	"tas": {"bilgi": "Taş ve şişe hazırlığı görülmüş", "tedbir": "Kalkan timi · yağmuru karşılar", "ad": "TAŞ YAĞMURU!", "tuttu": "Kalkanlar kapandı, tek çizik yok.", "patladi": "Taşlar yağıyor, ekip korumasız!", "zarar": "yarala"},
	"ruzgar": {"bilgi": "Meteoroloji rüzgârın dönebileceğini söylüyor", "tedbir": "Rüzgâr gözcüsü · dönmeden haber verir", "ad": "RÜZGÂR DÖNDÜ!", "tuttu": "Gözcü önceden bağırdı: hortumlar yeni cepheye döndü.", "patladi": "Alev bir anda yön değiştirdi!", "zarar": "yay"},
	"tup": {"bilgi": "İçeride gaz tüpü depolanmış olabilir", "tedbir": "Soğutma timi · tüpleri sulu tutar", "ad": "TÜP PATLADI!", "tuttu": "Tüpler soğuktu: patlama olmadı.", "patladi": "Patlama! Parçalar ekibin üstüne geliyor!", "zarar": "yarala"},
	"yol": {"bilgi": "Meraklı kalabalık yolu kapatabilir", "tedbir": "Trafik timi · yolu açık tutar", "ad": "YOL KAPANDI!", "tuttu": "Trafik timi şeridi açık tuttu: gecikme yok.", "patladi": "Kalabalık ve araçlar yolu kapattı!", "zarar": "sure"},
	"ikinci": {"bilgi": "Gözden kaçan ikinci bir tehlike olabilir", "tedbir": "Arama timi · çevreyi önceden tarar", "ad": "İKİNCİ TEHLİKE!", "tuttu": "Tarama timi bulmuştu: çevrildi, etkisiz.", "patladi": "Hiç beklenmeyen bir noktada patlama!", "zarar": "yarala"},
}
const HAVUZ := {"bina": ["pusu", "yarali", "kacak"], "silahli": ["pusu", "yarali", "kacak"], "operasyon": ["pusu", "ikinci", "yarali"],
	"toplum": ["provokator", "tas", "yarali"], "yangin": ["ruzgar", "tup", "yarali"], "diger": ["yarali", "yol", "ikinci"],
	"orman": ["ruzgar", "sicrama"],
	"rehine": ["fenalasma", "tuzak", "kacak"],
	"arama": ["yarali", "yol"]}      # aramada ekipler araçtadır: yalnız süre ve güven götürür

var s                       # Saha
var olasi: Array            # brifingde söylenen iki olasılık; ilki daha güçlü
var gercek: String
var tedbir := ""
var an := 0.0               # görev saatinde olacağı an
var oldu := false
var acik = null             # ekrandaki olay: {ad, soz, iyi, sn, sec, no}
var sonuc := ""             # sonuç penceresindeki tek satır
var _no := 0

func _init(saha, tur: String) -> void:
	s = saha
	var orman: bool = s.q.get("orman", false)
	var l: Array = HAVUZ["orman" if orman else "rehine" if GorevPlani.rehineli(s.q) else "arama" if s.tarama != null else tur].duplicate()
	l.shuffle()
	olasi = l.slice(0, 2)
	gercek = olasi[0] if randf() < .65 else olasi[1]
	an = s.saat + randf_range(6.0, 13.0)

func adim(_dt: float) -> void:
	if oldu or s.asama != "sahada": return
	# Savunmada olay kalabalık gelmeden yaşanmaz: hazırlık bitince sayılır.
	if s.savunma != null and s.savunma.hazirlik > 0:
		an = s.saat + s.savunma.hazirlik + 8.0
		return
	# Konvoy ve harekâtta olay temas başlamadan (yolda, inişte, sızmada) yaşanmaz.
	if s.konvoy != null and not s.konvoy is Miting and s.konvoy.evre in ["yol", "inis", "sizma"]:
		an = s.saat + 3.0
		return
	# Kazanılmış görevin kapanışında ve başka bir süreli karar ekrandayken beklenir.
	if s.saat < an or s._bit > 0 or s.karar != null and s.karar.acik != null or s.kapi != null and s.kapi.acik != null: return
	if _ekip().is_empty() and s.araclar.is_empty(): return
	oldu = true
	var t: Dictionary = TABLO[gercek]
	var p := _yer()
	if tedbir == gercek:
		var prim: int = 60 + 30 * Oyun.rutbe()
		Oyun.kazan(prim, 10, 1.5)
		if gercek == "pusu": s._ates(p + Vector2(0, 12), p, false)
		sonuc = "Plan tuttu: %s +%s" % [t.tuttu, Oyun.lira(prim)]
		_goster({"ad": "PLAN TUTTU", "soz": "%s  +%s" % [t.tuttu, Oyun.lira(prim)], "iyi": true, "sn": 3.5, "sec": [], "p": p})
		Ses.zafer()
	else:
		sonuc = "%s Buna tedbir alınmamıştı." % t.patladi
		_goster({"ad": t.ad, "soz": t.patladi + " Emriniz?", "iyi": false, "sn": SURE, "sec": ["Toparlan · 25 sn kaybet", "Üstüne git · riskli"], "p": p})
		Ses.siren()

## Gerçek zamanla işler: süre dolarsa ekip hazırlıksız yakalanır.
func say(dt: float) -> void:
	if acik == null: return
	acik.sn -= dt
	if acik.sn > 0: return
	if acik.iyi: acik = null
	else: sec(-1)

func sec(i: int) -> void:
	if acik == null or acik.iyi: return
	var p: Vector2 = acik.p
	acik = null
	if i == 0:
		s.saat += 25.0
		s.soyle("Toparlandık. Zaman kaybettik ama herkes ayakta.", 4)
	elif i == 1 and randf() < .45:
		s.soyle("Riske girdik ve tuttu. Kimse zarar görmedi.", 4)
	else: _zarar(TABLO[gercek].zarar, p, 1 if i == 1 else 2)

func _zarar(tur: String, p: Vector2, n: int) -> void:
	if tur == "gergin" and s.gerginlik < 0: tur = "yarala"
	if tur == "yay" and (s.yangin == null or s.yangin.yanan().is_empty()): tur = "yarala"
	# Tim bütünüyle düşmez. Vurulacak kimse yoksa bedel zaman olur.
	if tur == "yarala" and _ekip().size() <= 3: tur = "sure"
	match tur:
		"yarala":
			var l := _ekip()
			l.shuffle()
			var once: int = s.yarali
			for x in l.slice(0, mini(l.size() - 3, n)):
				if s.konvoy != null: s.konvoy._koruma_vur(x[0], 200.0)
				else: s._vur(x[0], x[1], 200.0)
			s._patla(p)
			s.soyle("Yaralımız var!" if s.yarali > once else "Kıl payı: kimse vurulmadı.", 4)
		"guven":
			Oyun.kazan(0, 0, -3.0 * n)
			s.soyle("Sivil geç müdahale yüzünden ağırlaştı. Güven düştü.", 4)
		"gergin":
			s.gerginlik = minf(95, s.gerginlik + 15.0 * n)
			s.soyle("Kalabalık gerildi!", 4)
		"yay":
			var l: Array = s.yangin.yanan()
			for c in l: c.guc = minf(1.0, c.guc + .15 * n)
			s.yangin.ruzgar = s.yangin.ruzgar.rotated(PI * .5)
			s._patla(p)
			s.soyle("Alev büyüdü, yön değiştirdi!", 4)
		"sure":
			s.saat += 20.0 * n
			s.soyle("Değerli zaman kaybettik.", 4)

func _goster(x: Dictionary) -> void:
	_no += 1
	x.no = _no
	acik = x
	s.seslen(x.p, x.ad, 3.0, Color("1f7a3d") if x.iyi else Color("a3231b"))

## [görevli, ekip] çiftleri: ayakta olanlar.
func _ekip() -> Array:
	var l := []
	for e in s.ekipler:
		for u in e.u:
			if not u.yere and u.tutsak == null: l.append([u, e])
	return l

func _yer() -> Vector2:
	# Kamera boş zemine değil bir görevliye bakar.
	var l := _ekip()
	if not l.is_empty(): return l[l.size() / 2][0].p
	return s.araclar[0].p if not s.araclar.is_empty() else Vector2.ZERO
