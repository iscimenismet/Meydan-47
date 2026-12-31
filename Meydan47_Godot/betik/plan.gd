class_name GorevPlani
extends RefCounted
## Olaydan önce ekiple yapılan konuşma ve harita üzerinde anlatım. Her adımda bir görevli konuşur,
## oyuncu bir yol seçer. Seçimler saha.plan'a yazılır; tedbir ve istihbarat Tehdit sınıfındadır.

## Brifing ve plan yalnız büyük olayda yapılır: büyük çaplı görevler, rehine, bina savunması,
## konvoy ve operasyonlar. Sıradan kavga, küçük yangın, kaza ve arama doğrudan sahada başlar.
static func buyuk(s) -> bool:
	if s.op >= 0 or s.konvoy != null: return true
	var q: Dictionary = s.q
	if rehineli(q) or q.has("savun"): return true
	# "major" sayılan küçük toplumsal olaylar (devriye, yağma) büyük değildir.
	return q.get("major", false) and not (q.kind == "fight" and q.count < 60)

static func rehineli(q: Dictionary) -> bool: return q.has("dagilim")

## Ekibin görevden önce söylediği yol haritası; adımlar sahadaki düğmelerle aynı adı kullanır.
static func yapilacaklar(s) -> Array:
	var q: Dictionary = s.q
	if s.op >= 0: return ["Ekipleri mavi çizginin önüne yerleştireceğiz.", "Dalgaları durdururken gelen ihbarlara ekip yollayacağız.", "Barikat hakkını zor dalgaya saklayacağız."]
	if s.konvoy is Karayel: return ["Zırhlılardan sırayla inip araçların yanında yer alacağız.", "Araçlarla ilerleyeceğiz; temasta siper alacağız, araç silahı serbest.", "Kamp ağzından sonra yaya girip mağaraları arayacağız.", "Yaralıyı araca taşıyıp Araçlara bin ile döneceğiz."]
	if s.konvoy is Dag: return ["Helikopterle inip vadinin iki yanından sızacağız.", "Kampa girerken Sis at ve El bombası kullanacağız.", "Kamp temizlenince Tahliye ile döneceğiz."]
	if s.konvoy is Harekat: return ["Zırhlının arkasından sıçramalı ilerleyeceğiz.", "Siperden ateş edip mevzileri el bombasıyla susturacağız.", "Sıkışırsak Helikopter ya da Takviye tim isteyeceğiz."]
	if s.konvoy is Miting: return ["Kalkanı konuşmacının önünde hazır tutacağız.", "Nişancı çatıları izleyecek.", "Şüpheliyi ateş açmadan Yakala ile alacağız."]
	if s.konvoy != null: return ["Konvoy düzeninde ilerleyip yamaçları gözleyeceğiz.", "Pusuda Sis at, sonra öndeki tehdidi temizleyeceğiz.", "Yolu aç ile çıkacağız; artçı geride koruyacak."]
	if rehineli(q): return ["Çıkışları tutacağız, kimse kaçamayacak.", "Sessiz, Çağrılı ya da Flaşlı girişi sen seçeceksin.", "Rehineli odaya flaşla girip rehineyi koruyacağız.", "Rehineleri ve yaralıları dışarı çıkaracağız."]
	if q.has("savun"): return ["Hattı kur ile sokak ağızlarını tutacağız.", "Barikatları yerleştirip Hazırım diyeceğiz.", "TOMA ile dalgayı kıracak, Anons ile gerginliği indireceğiz.", "Kapı zayıflarsa yedek ekip kaydıracağız."]
	match tur(s):
		"bina": return ["Binayı dört yandan saracağız.", "Katları sırayla, oda oda temizleyeceğiz.", "Yaralı olursa ambulans isteyeceğiz."]
		"yangin":
			if q.get("fabrika", false): return ["Önce mahsur kalanları kurtaracağız.", "Tankları Soğut ile patlamadan koruyacağız.", "Sonra alevi Söndür; su bitince Su iste."]
			return ["Önce yoldaki evleri Tahliye edeceğiz.", "Uçak ve helikopter rüzgârın önünü kesecek.", "İtfaiye yoldan girip Söndür; su bitince Su iste."]
		"toplum": return ["Ekipler kalabalığı iki yandan tutacak.", "Önce Anons ve Sakinleştir.", "Dağılmazsa Müdahale; elebaşlarına Gözaltı."]
		"silahli": return ["Araçla git ile bölgelere siperden yaklaşacağız.", "Önce Teslim çağrısı, direnirse Silahla gir.", "Bölgeleri tek tek temizleyeceğiz."]
	if s.tarama != null: return ["Ekipleri noktalara sırayla yollayacağız.", "Helikopter yalnız yolladığın yeri tarayacak.", "Bulunana ambulans yetiştireceğiz."]
	return ["Ambulansı hemen çağıracağız.", "Sıkışanları itfaiye çıkaracak.", "Yolu güvene alıp trafiği açacağız."]

static func liste(s) -> String:
	var l := yapilacaklar(s)
	var t := ""
	for i in l.size(): t += ("\n" if i else "") + "%d. %s" % [i + 1, l[i]]
	return t

## Görevin plan türü.
static func tur(s) -> String:
	if s.op >= 0 or s.konvoy != null: return "operasyon"
	match s.tur:
		"bina": return "bina"
		"fight", "street", "savun", "guard": return "toplum"
		"fire": return "yangin"
		"armed": return "silahli"
	return "diger"

static func baslik(s) -> String: return {"bina": "Baskın planı", "toplum": "Olay planı", "yangin": "Yangın planı", "silahli": "Operasyon planı", "operasyon": "Operasyon planı", "diger": "Olay planı"}[tur(s)]

## İki karar: önce hangi olasılığa tedbir alınacağı, sonra nasıl yaklaşılacağı.
## {kim, soz, secenek: [[yazı, kod, görevlinin cevabı]]}
static func adimlar(s) -> Array:
	var l := []
	if s.tehdit != null:
		var t: Array = s.tehdit.olasi
		var sec := []
		for x in t: sec.append([Tehdit.TABLO[x].tedbir, "tedbir_" + x, "Anlaşıldı, timi yolluyorum."])
		l.append({"kim": "İstihbarat", "soz": "Şefim, iki ihtimal var. %s; daha zayıf ihtimalle: %s. Yalnız birine tim ayırabiliriz." % [Tehdit.TABLO[t[0]].bilgi, Tehdit.TABLO[t[1]].bilgi.to_lower()], "secenek": sec})
	match tur(s):
		"bina":
			l.append({"kim": "Tim komutanı", "soz": "İçeride %d silahlı olduğu söyleniyor, %d kat. Nasıl gireriz?" % [s.q.count, s.q.floors.size()], "secenek": [
				["Nişancı yerleştir · odayı haritadan seç", "nisanci", "Nişancı yerini alıyor."],
				["Sessiz yaklaş · uzun şaşkınlık, flaş −2", "sessiz", "Parmak ucunda gireceğiz."],
				["Kalabalık gir · flaş +3, kısa şaşkınlık", "hizli", "Flaşları yüklenin."]]})
		"toplum":
			var y := [["Kalkanlı hat · görevli hasarı −%25, gerginlik +5", "kalkan", "Kalkanlar önde."]]
			if s.gerginlik >= 0: y.push_front(["Önce konuşalım · gerginlik −15", "konus", "Ben öne çıkıp konuşurum."])
			else: y.push_front(["Hafif ve çevik · hasar +%10, gaz +2", "hafif", "Hızlı hareket edeceğiz."])
			y.append(["Fazla biber gazı · her ekibe +3 sıkım", "gaz", "Tüpler dolu çıkıyoruz."])
			l.append({"kim": "Ekip amiri", "soz": "Kalabalık bekliyor. Nasıl yaklaşalım?", "secenek": y})
		"yangin":
			l.append({"kim": "İtfaiye amiri", "soz": "Alev büyüyor. Suyu nasıl kullanalım?", "secenek": [
				["Yüksek basınç · su etkisi +%25, tüketim +%30", "basinc", "Basıncı açıyoruz."],
				["Tanker hazır beklesin · su %30 daha yavaş biter", "tanker", "Tankeri çağırdım."],
				["Yangın şeridi aç · alev %15 yavaş yayılır", "serit", "Testereler çalışıyor."]]})
		"silahli":
			l.append({"kim": "Tim komutanı", "soz": "Silahlı şüpheliler var. Nasıl yaklaşalım?", "secenek": [
				["Nişancı yerleştir · bir silahlıyı erken indirir", "nisanci_acik", "Nişancı çatıda."],
				["Ağır yelek · görevli hasarı −%25", "baslik25", "Yelekler giyiliyor."]]})
		_:
			l.append({"kim": "Ekip amiri", "soz": "Yola çıkmadan: nasıl kuşanalım?", "secenek": [
				["Ağır teçhizat · hasar −%25, süreden 10 sn gider", "agir", "Tam teçhizat çıkıyoruz."],
				["Hafif teçhizat · süreye 10 sn eklenir, hasar +%10", "seri", "Hafif ve hızlı."]]})
	return l

static func uygula(s, kod: String, oda := -1) -> void:
	for a in adimlar(s):
		for x in a.secenek:
			if x[1] != kod: continue
			if not s.plan.has("ozet"): s.plan.ozet = []
			s.plan.ozet.append(String(x[0]).get_slice(" · ", 0))
	if kod.begins_with("tedbir_"):
		s.tehdit.tedbir = kod.substr(7)
		return
	match kod:
		"nisanci":
			s.plan.nis = oda
			if oda >= 0 and oda < s.noktalar.size(): s.noktalar[oda].bilinen = true
		"nisanci_acik": s.plan.nis_acik = true
		"sessiz":
			s.plan.saskin = 1.6
			s.flas_hak -= 2      # henüz gelmemiş timlerin flaşından da düşebilsin diye eksiye inebilir
		"hizli":
			s.plan.saskin = .6
			s.flas_hak += 3
		"konus": s.gerginlik = maxf(0, s.gerginlik - 15)
		"kalkan":
			s.plan.hasar = .75
			if s.gerginlik >= 0: s.gerginlik = minf(95, s.gerginlik + 5)
		"hafif":
			s.plan.hasar = 1.1
			_gaz(s, 2)
		"gaz": _gaz(s, 3)
		"baslik25": s.plan.hasar = .75
		"agir":
			s.plan.hasar = .75
			s.saat += 10.0
		"seri":
			s.plan.hasar = 1.1
			s.saat -= 10.0
		"basinc":
			s.plan.guc = 1.25
			s.plan.su = 1.3
		"tanker": s.plan.su = .7
		"serit": s.plan.yayil = .85

## Sahadaki ekiplere hemen, sonradan gelenlere varınca eklenir.
static func _gaz(s, n: int) -> void:
	s.plan.gaz = s.plan.get("gaz", 0) + n
	for e in s.ekipler: e.tup += n

## Harita anlatımının durakları: {p, uzak, ad, soz}. Konumlar sahadan okunur.
static func duraklar(s) -> Array:
	var l := []
	var t := tur(s)
	if t == "bina":
		l.append({"p": Vector2(0, -4), "uzak": 1.0, "ad": "Bina", "soz": "Hedef bu bina. %d kat; her katı sırayla temizleyeceğiz." % s.q.floors.size()})
		l.append({"p": Vector2(0, 5), "uzak": .7, "ad": "Giriş", "soz": "Timler burada toplanıp içeri girecek."})
		for n in s.noktalar:
			l.append({"p": n.p, "uzak": 1.0, "kroki": true, "ad": n.ad, "soz": "%s: %s." % [n.ad, "%d silahlı, %d rehine" % [n.n, n.rehine] if n.bilinen else "içinde kim var bilmiyoruz"]})
		l.append({"p": Vector2(5, 7), "uzak": .7, "ad": "Ambulans noktası", "soz": "Yaralı olursa ambulans burada karşılar."})
		return l
	if t == "yangin":
		var al: Array = s.yangin.yanan()
		if not al.is_empty():
			var o := Vector2.ZERO
			for a in al: o += a.yer
			o /= al.size()
			l.append({"p": o, "uzak": 1.0, "ad": "Yangın", "soz": "%d noktada alev var." % al.size()})
			var r: Vector2 = s.yangin.ruzgar.normalized()
			l.append({"p": o + r * 10.0, "uzak": .8, "ad": "Rüzgârın önü", "soz": "Rüzgâr alevi bu yöne sürüyor. Önünü keselim."})
		for k in s.yangin.kisiler().slice(0, 2): l.append({"p": k.p, "uzak": .6, "ad": "Mahsur", "soz": "Burada kurtarılmayı bekleyen biri var."})
		for x in s.yangin.tanklar.slice(0, 1): l.append({"p": x.p, "uzak": .6, "ad": "Gaz tankı", "soz": "Tank ısınırsa patlar. Soğutmayı unutmayın."})
	elif s.konvoy != null:
		l.append({"p": s.konvoy.odak_noktasi(), "uzak": .9, "ad": "Konvoy", "soz": "%s. Gözünüz yolda ve yamaçlarda olsun." % s.q.get("goal", "Hedefe varacağız")})
	else:
		for n in s.noktalar.slice(0, 4):
			var say: int = s.kisiler.filter(func(a): return a.p.distance_to(n.p) < 9).size()
			l.append({"p": n.p, "uzak": .8, "ad": n.ad, "soz": "%s: %s." % [n.ad, "%d kişi toplanmış" % say if say > 0 else "henüz sakin, gözümüz burada olacak"]})
	var arac: Array = s.araclar.filter(func(a): return not a.hava)
	if not arac.is_empty():
		var m := Vector2.ZERO
		for a in arac: m += a.p
		l.append({"p": m / arac.size(), "uzak": .8, "ad": "Araçlarımız", "soz": "Ekipler ve araçlar buradan çıkacak."})
	if not l.is_empty():
		var y: Dictionary = l[0].duplicate()
		y.ad = "Ne yapacağız"
		y.soz = liste(s)
		l.append(y)
	if s.tehdit != null and not l.is_empty():
		var x: Dictionary = l[0].duplicate()
		x.ad = "İstihbarat"
		x.soz = "%s. Daha zayıf ihtimal: %s." % [Tehdit.TABLO[s.tehdit.olasi[0]].bilgi, Tehdit.TABLO[s.tehdit.olasi[1]].bilgi.to_lower()]
		l.append(x)
	return l
