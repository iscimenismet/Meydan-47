class_name Muzayede
## Açık artırma kuralları (ekransız da çalışır). Rakipler yalnız görünene bakarak karar verir.

signal teklif_geldi(kim: int, tutar: int)  # kim: -1 oyuncu, 0.. rakip sırası
signal sayim(adim: int)                    # 1, 2
signal bitti(kazanan: int, tutar: int)     # kazanan: -2 satılamadı

const SURE := 9.0

var depo: Dictionary
var rakipler: Array = []  # {d, tavan, dusun, cekildi, gerilim}
var acilis := 0
var fiyat := 0
var lider := -2
var kalan := SURE
var sonuc := false
var oyuncu_cekildi := false
var oto_tavan := 0
var teklif_sayisi := 0
var _adim := 0
var _r := RandomNumberGenerator.new()

## hafiza: rakip adı -> oyuncuyla kaç kez kapıştığı (inatlaşma).
func kur(d: Dictionary, rakip_verisi: Array, talep: Dictionary, hafiza: Dictionary = {}, tohum: int = 0) -> void:
	depo = d
	_r.seed = tohum if tohum != 0 else int(d.tohum) + 99
	var b: Dictionary = Veri.denge().boyutlar[d.boyut]
	var genel := DepoUretici.gorunen_tahmin(d, talep)
	acilis = maxi(500, int(genel * 0.18 / 500.0) * 500)
	fiyat = acilis
	rakipler = []
	for v in rakip_verisi:
		var kendi := DepoUretici.gorunen_tahmin(d, talep, v.uzman, float(v.dogruluk) * 0.4)
		var hata: float = _r.randfn(0.0, (1.0 - float(v.dogruluk)) * 0.55)
		var uzman_k := 1.0
		for o in d.esyalar:
			if o.yer == "acik" and Veri.esya(o.tip).kat in v.uzman:
				uzman_k = 1.1
				break
		var inat: float = minf(0.15, 0.03 * int(hafiza.get(v.ad, 0)) * float(v.rekabet))
		var tavan: float = kendi * maxf(0.35, 1.0 + hata) * float(v.risk) * uzman_k * (float(Veri.denge().rakip_carpani) + inat) - float(b.nakliye)
		tavan = minf(tavan, float(v.nakit) * 0.65)
		rakipler.append({"d": v, "tavan": int(tavan), "dusun": _r.randf_range(0.7, 2.5), "cekildi": false, "gerilim": 0.0})

func sonraki_teklif() -> int:
	return fiyat if lider == -2 else fiyat + Ekonomi.artis(fiyat)

## Oyuncunun teklifi. Geçersizse false: bakiye yetmiyor, zaten lider, çekildi ya da bitti.
func oyuncu_teklif(tutar: int, bakiye: int) -> bool:
	if sonuc or oyuncu_cekildi or lider == -1 or tutar < sonraki_teklif() or tutar > bakiye:
		return false
	_teklif(-1, tutar)
	return true

func cekil() -> void:
	oyuncu_cekildi = true
	oto_tavan = 0

func _teklif(kim: int, tutar: int) -> void:
	fiyat = tutar
	lider = kim
	kalan = SURE
	_adim = 0
	teklif_sayisi += 1
	for x in rakipler:
		x.dusun = _r.randf_range(0.8, 2.0) + float(x.d.sabir) * _r.randf_range(0.0, 3.0)
	teklif_geldi.emit(kim, tutar)

func adimla(dt: float, bakiye: int = 0) -> void:
	if sonuc:
		return
	kalan -= dt
	if oto_tavan > 0 and lider != -1 and not oyuncu_cekildi and kalan < SURE - 1.0:
		var t := sonraki_teklif()
		if t <= oto_tavan:
			oyuncu_teklif(t, bakiye)
	for i in rakipler.size():
		var x: Dictionary = rakipler[i]
		if x.cekildi or lider == i:
			continue
		x.dusun -= dt
		if x.dusun > 0.0:
			continue
		var t := sonraki_teklif()
		var tavan: int = x.tavan
		# Blöfçü, tavanının biraz üstüne çıkıp kaçabilir.
		if _r.randf() < float(x.d.blof) * 0.25:
			tavan = int(tavan * 1.18)
		if t > tavan:
			if t > int(x.tavan * 1.2):
				x.cekildi = true
			x.dusun = 99.0
			continue
		# Bazen son ana saklanır.
		if float(x.d.sabir) > 0.65 and kalan > 3.5 and _r.randf() < 0.5:
			x.dusun = kalan - _r.randf_range(1.0, 3.0)
			continue
		var sicrama := 0
		if _r.randf() < float(x.d.rekabet) * 0.18 and t + Ekonomi.artis(t) * 2 <= x.tavan:
			sicrama = Ekonomi.artis(t) * 2
		_teklif(i, t + sicrama)
		return  # aynı anda tek teklif
	if _adim == 0 and kalan < 4.5 and lider != -2:
		_adim = 1
		sayim.emit(1)
	elif _adim == 1 and kalan < 2.2:
		_adim = 2
		sayim.emit(2)
	if kalan <= 0.0:
		sonuc = true
		bitti.emit(lider, fiyat)
