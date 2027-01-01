class_name Olcum
extends RefCounted
## Cihazda tutulan adsız oyun kaydı: oturum süresi, ilk görevin ne zaman bittiği, yarıda bırakılan
## görevler ve 1. / 7. gün geri dönüş. Hiçbir yere gönderilmez; kimlik, konum ya da cihaz bilgisi tutulmaz.

static func _bos() -> Dictionary:
	return {"ilk_gun": 0, "oturum": 0, "sn": 0.0, "son_sn": 0.0, "ilk_gorev_sn": -1.0, "birakilan": {}, "gun1": false, "gun7": false}

static func kayit(k: Dictionary) -> Dictionary:
	if not k.has("olcum"): k.olcum = _bos()
	return k.olcum

## bugun: 1970'ten beri gün sayısı.
static func oturum_ac(k: Dictionary, bugun: int) -> void:
	var o := kayit(k)
	if o.ilk_gun == 0: o.ilk_gun = bugun
	o.oturum += 1
	o.son_sn = 0.0
	if bugun - int(o.ilk_gun) == 1: o.gun1 = true
	if bugun - int(o.ilk_gun) == 7: o.gun7 = true

static func gecti(k: Dictionary, dt: float) -> void:
	var o := kayit(k)
	o.sn += dt
	o.son_sn += dt

static func gorev_bitti(k: Dictionary, basarili: bool) -> void:
	var o := kayit(k)
	if basarili and o.ilk_gorev_sn < 0: o.ilk_gorev_sn = o.sn

static func birakildi(k: Dictionary, ad: String) -> void:
	var o := kayit(k)
	o.birakilan[ad] = int(o.birakilan.get(ad, 0)) + 1

static func ozet(k: Dictionary) -> String:
	var o := kayit(k)
	var b: Array = o.birakilan.keys()
	b.sort_custom(func(x, y): return o.birakilan[x] > o.birakilan[y])
	return "Oturum: %d · toplam %d dk · bu oturum %d dk\nİlk görev: %s\nYarıda bırakılan: %s\n1. gün dönüş: %s · 7. gün dönüş: %s" % [o.oturum, roundi(o.sn / 60.0), roundi(o.son_sn / 60.0), "henüz yok" if o.ilk_gorev_sn < 0 else "%d. saniyede tamamlandı" % roundi(o.ilk_gorev_sn), "yok" if b.is_empty() else ", ".join(b.slice(0, 3).map(func(x): return "%s (%d)" % [x, o.birakilan[x]])), "evet" if o.gun1 else "hayır", "evet" if o.gun7 else "hayır"]
