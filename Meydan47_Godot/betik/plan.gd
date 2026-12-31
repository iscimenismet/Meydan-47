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
	if kesif: ilk.append(["Dron uçur · odalar görülür, şaşırtma yarı", "dron", "Dron havada. Sesi duyacaklar, hazır olun."])
	ilk.append(["Sessiz yaklaş · uzun şaşkınlık, flaş −2", "sessiz", "Parmak ucunda gireceğiz. Flaşı az alıyoruz."])
	ilk.append(["Kalabalık gir · flaş +3, kısa şaşkınlık", "hizli", "Flaşları yüklenin, gürültüyü umursamıyoruz."])
	return [
		{"kim": "Tim komutanı", "soz": "Şefim, içeride %d silahlı olduğu söyleniyor, %d kat. %s Nasıl yaklaşalım?" % [q.count, q.floors.size(), "Hangi odada kim var, bilmiyoruz." if kesif else "Kat planı elimizde."], "secenek": ilk},
		{"kim": "Teçhizat sorumlusu", "soz": "Ne kuşanalım?", "secenek": [
			["Ağır yelek · hasar −%25, flaş −2", "yelek", "Ağır yelekleri giyiyoruz."],
			["Fazla flaş · flaş +4", "flas", "Flaş çantaları hazır."]]},
		{"kim": "Müzakereci" if sureli else "Sağlık amiri", "soz": "Dışarıda neyi hazır tutayım?", "secenek": [
			["Müzakereci · teslim artar" + (", süre +10 sn" if sureli else ""), "muzakere", "Telefonla meşgul edeceğim."],
			["Ambulans · kapıda hazır beklesin", "ambulans", "Ambulansı şimdiden çağırıyorum."]]}]

static func uygula(s, kod: String) -> void:
	match kod:
		"dron":
			s.plan.dron = true
			s.plan.saskin = .5
			for n in s.noktalar:
				if n.has("bilinen"): n.bilinen = true
		"sessiz":
			s.plan.saskin = 1.6
			s.flas_hak -= 2
		"hizli":
			s.plan.saskin = .6
			s.flas_hak += 3
		"yelek":
			s.plan.hasar = .75
			s.flas_hak -= 2
		# Ceza, henüz gelmemiş timlerin flaşından da düşülebilsin diye sayı eksiye inebilir.
		"flas": s.flas_hak += 4
		"muzakere":
			s.plan.teslim = 1.6
			s.plan.sure = 10.0
		"ambulans": s.ambulans_cagir()
