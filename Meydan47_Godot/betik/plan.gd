class_name GorevPlani
extends RefCounted
## Olaydan önce ekiple yapılan konuşma ve harita üzerinde anlatım. Her adımda bir görevli konuşur,
## oyuncu bir yol seçer. Seçimler saha.plan'a yazılır; plansız girmek eski davranışla aynıdır.

## Bu görevde plan yapılır mı, hangi türden: bina, toplum, yangin, silahli ya da boş.
static func tur(s) -> String:
	if s.op >= 0 or s.konvoy != null: return ""
	match s.tur:
		"bina": return "bina"
		"fight", "street", "savun", "guard": return "toplum"
		"fire": return "yangin"
		"armed": return "silahli"
	return ""

static func baslik(s) -> String: return {"bina": "Baskın planı", "toplum": "Olay planı", "yangin": "Yangın planı", "silahli": "Operasyon planı"}[tur(s)]

## {kim, soz, secenek: [[yazı, kod, görevlinin cevabı]]}
static func adimlar(s) -> Array:
	var amb := ["Ambulans · kapıda hazır beklesin", "ambulans", "Ambulansı şimdiden çağırıyorum."]
	match tur(s):
		"bina":
			var q: Dictionary = s.q
			var sureli: bool = q.has("alarm")
			return [
				{"kim": "Tim komutanı", "soz": "Şefim, içeride %d silahlı olduğu söyleniyor, %d kat. Nasıl yaklaşalım?" % [q.count, q.floors.size()], "secenek": [
					["Nişancı yerleştir · odayı haritadan seç", "nisanci", "Nişancı yerini alıyor."],
					["Sessiz yaklaş · uzun şaşkınlık, flaş −2", "sessiz", "Parmak ucunda gireceğiz. Flaşı az alıyoruz."],
					["Kalabalık gir · flaş +3, kısa şaşkınlık", "hizli", "Flaşları yüklenin, gürültüyü umursamıyoruz."]]},
				{"kim": "Teçhizat sorumlusu", "soz": "Ne kuşanalım?", "secenek": [
					["Ağır yelek · hasar −%25, flaş −2", "yelek", "Ağır yelekleri giyiyoruz."],
					["Fazla flaş · flaş +4", "flas", "Flaş çantaları hazır."]]},
				{"kim": "Müzakereci" if sureli else "Sağlık amiri", "soz": "Dışarıda neyi hazır tutayım?", "secenek": [
					["Müzakereci · teslim artar" + (", süre +10 sn" if sureli else ""), "muzakere", "Telefonla meşgul edeceğim."], amb]}]
		"toplum":
			var yaklasim := [["Kalkanlı hat · görevli hasarı −%25, gerginlik +5", "kalkan", "Kalkanlar önde."]]
			if s.gerginlik >= 0: yaklasim.push_front(["Önce konuşalım · gerginlik −15", "konus", "Ben öne çıkıp konuşurum."])
			else: yaklasim.push_front(["Hafif ve çevik · hasar +%10, gaz +2", "hafif", "Hızlı hareket edeceğiz."])
			return [
				{"kim": "Ekip amiri", "soz": "Şefim, kalabalık bekliyor. Nasıl yaklaşalım?", "secenek": yaklasim},
				{"kim": "Teçhizat sorumlusu", "soz": "Gaz ve teçhizat?", "secenek": [
					["Fazla biber gazı · her ekibe +3 sıkım", "gaz", "Tüpler dolu çıkıyoruz."],
					["Koruyucu başlık · görevli hasarı −%15", "baslik", "Başlıklar takılıyor."]]},
				{"kim": "Sağlık amiri", "soz": "Geride neyi hazır tutayım?", "secenek": [
					amb, ["Megafon ekibi · gerginlik yavaş yükselir", "megafon", "Anons arabası hazır."]]}]
		"yangin":
			return [
				{"kim": "İtfaiye amiri", "soz": "Şefim, alev büyüyor. Suyu nasıl kullanalım?", "secenek": [
					["Yüksek basınç · su etkisi +%25, tüketim +%30", "basinc", "Basıncı açıyoruz."],
					["Tanker hazır beklesin · su %30 daha yavaş biter", "tanker", "Tankeri çağırdım."]]},
				{"kim": "Kesme ekibi amiri", "soz": "Geride ne yapalım?", "secenek": [
					["Yangın şeridi aç · alev %15 yavaş yayılır, giriş yok", "serit", "Testereler çalışıyor."],
					["Ambulans · kapıda hazır beklesin", "ambulans", "Ambulansı şimdiden çağırıyorum."]]}]
		"silahli":
			return [
				{"kim": "Tim komutanı", "soz": "Şefim, silahlı şüpheliler var. Nasıl yaklaşalım?", "secenek": [
					["Nişancı yerleştir · bir silahlıyı erken etkisizleştirir", "nisanci_acik", "Nişancı çatıda."],
					["Ağır yelek · görevli hasarı −%25", "baslik25", "Yelekler giyiliyor."]]},
				{"kim": "Sağlık amiri", "soz": "Geride ne hazır olsun?", "secenek": [amb,
					["Müzakereci · gerginlik yavaş yükselir", "megafon", "Ben konuşmaya başlıyorum."]]}]
	return []

static func uygula(s, kod: String, oda := -1) -> void:
	for a in adimlar(s):
		for x in a.secenek:
			if x[1] != kod: continue
			if not s.plan.has("secim"):
				s.plan.secim = []
				s.plan.ozet = []
			s.plan.secim.append([kod, oda])
			s.plan.ozet.append(String(x[0]).get_slice(" · ", 0))
	match kod:
		"nisanci":
			s.plan.nis = oda
			if oda >= 0 and oda < s.noktalar.size(): s.noktalar[oda].bilinen = true
		"nisanci_acik": s.plan.nis_acik = true
		"sessiz":
			s.plan.saskin = 1.6
			s.flas_hak -= 2
		"hizli":
			s.plan.saskin = .6
			s.flas_hak += 3
		"yelek":
			s.plan.hasar = .75
			s.flas_hak -= 2
		# Ceza henüz gelmemiş timlerin flaşından da düşebilsin diye sayı eksiye inebilir.
		"flas": s.flas_hak += 4
		"muzakere":
			s.plan.teslim = 1.6
			s.plan.sure = 10.0
		"ambulans": s.ambulans_cagir()
		"konus": s.gerginlik = maxf(0, s.gerginlik - 15)
		"kalkan":
			s.plan.hasar = .75
			if s.gerginlik >= 0: s.gerginlik = minf(95, s.gerginlik + 5)
		"hafif":
			s.plan.hasar = 1.1
			_gaz(s, 2)
		"gaz": _gaz(s, 3)
		"baslik": s.plan.hasar = s.plan.get("hasar", 1.0) * .85
		"baslik25": s.plan.hasar = .75
		"megafon": s.plan.gergin = .7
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
	else:
		for n in s.noktalar.slice(0, 4):
			var say: int = s.kisiler.filter(func(a): return a.p.distance_to(n.p) < 9).size()
			l.append({"p": n.p, "uzak": .8, "ad": n.ad, "soz": "%s: %s." % [n.ad, "%d kişi toplanmış" % say if say > 0 else "henüz sakin, gözümüz burada olacak"]})
	var arac: Array = s.araclar.filter(func(a): return not a.hava)
	if not arac.is_empty():
		var m := Vector2.ZERO
		for a in arac: m += a.p
		l.append({"p": m / arac.size(), "uzak": .8, "ad": "Araçlarımız", "soz": "Ekipler ve araçlar buradan çıkacak."})
	return l
