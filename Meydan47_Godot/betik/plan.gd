class_name BaskinPlani
extends RefCounted
## Baskından önce timle yapılan konuşma. Her adımda bir görevli konuşur, oyuncu bir yol seçer.
## Seçimlerin hepsinin kazancı ve bedeli vardır; plan yapmadan girmek eski davranışla aynıdır.

## Sıradaki adımlar: {kim, soz, secenek: [[yazı, kod, timin cevabı]]}.
static func adimlar(s) -> Array:
	var q: Dictionary = s.q
	var kesif: bool = q.has("dagilim")      # odaların içi bilinmeyen görevler
	var sureli: bool = q.has("alarm")
	var ilk := []
	if kesif: ilk.append(["Dron uçur: Bütün odalar görülür, ama gürültüden şaşırtma yarıya iner", "dron", "Dron havada. Sesi duyacaklar, hazır olun."])
	ilk.append(["Sessiz yaklaş: İlk anda daha uzun şaşırırlar, flaş 2 azalır", "sessiz", "Parmak ucunda gireceğiz. Flaşı az alıyoruz."])
	ilk.append(["Hızlı ve kalabalık: Flaş 3 artar, şaşırtma kısalır", "hizli", "Flaşları yüklenin, gürültüyü umursamıyoruz."])
	return [
		{"kim": "Tim komutanı", "soz": "Şefim, içeride %d silahlı olduğu söyleniyor, %d kat. %s Nasıl yaklaşalım?" % [q.count, q.floors.size(), "Hangi odada kim var, bilmiyoruz." if kesif else "Kat planı elimizde."], "secenek": ilk},
		{"kim": "Teçhizat sorumlusu", "soz": "Ne kuşanalım?", "secenek": [
			["Ağır yelek ve kalkan: Görevliler %25 az hasar alır, flaş 2 azalır", "yelek", "Ağır yelekleri giyiyoruz."],
			["Fazladan flaş: Flaş 4 artar, koruma aynı kalır", "flas", "Flaş çantaları hazır."]]},
		{"kim": "Müzakereci" if sureli else "Sağlık amiri", "soz": "Dışarıda neyi hazır tutayım?", "secenek": [
			["Müzakereci oyalasın: Teslim olan artar%s" % (", rehine süresi 10 sn uzar" if sureli else ""), "muzakere", "Telefonla meşgul edeceğim."],
			["Ambulans kapıda beklesin: Yaralıya hemen bakılır", "ambulans", "Ambulansı şimdiden çağırıyorum."]]}]

static func uygula(s, kod: String) -> void:
	match kod:
		"dron":
			s.plan.dron = true
			s.plan.saskin = .5
			for n in s.noktalar:
				if n.has("bilinen"): n.bilinen = true
		"sessiz":
			s.plan.saskin = 1.6
			s.plan.flas = s.plan.get("flas", 0) - 2
		"hizli":
			s.plan.saskin = .6
			s.plan.flas = s.plan.get("flas", 0) + 3
		"yelek":
			s.plan.hasar = .75
			s.plan.flas = s.plan.get("flas", 0) - 2
		"flas": s.plan.flas = s.plan.get("flas", 0) + 4
		"muzakere":
			s.plan.teslim = 1.6
			s.plan.sure = 10.0
		"ambulans": s.ambulans_cagir()
