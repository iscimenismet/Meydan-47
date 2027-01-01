class_name Ekonomi
## Değer hesapları. Saf fonksiyonlar: ekransız simülasyon da bunları kullanır.

const KONDISYON := [
	[0.10, "Hurda", 0.10], [0.25, "Çok kötü", 0.25], [0.40, "Kötü", 0.45], [0.58, "Orta", 0.65],
	[0.74, "İyi", 0.85], [0.90, "Çok iyi", 1.00], [1.01, "Kusursuz", 1.20]]

static func kondisyon_ad(k: float) -> String:
	for s in KONDISYON:
		if k < s[0]:
			return s[1]
	return "Kusursuz"

## Basamaklar arasında yumuşak geçiş: küçük bir tamir her zaman bir şey kazandırır.
static func kondisyon_carpani(k: float) -> float:
	var x := [0.0, 0.18, 0.33, 0.49, 0.66, 0.82, 1.0]
	var y := [0.10, 0.25, 0.45, 0.65, 0.85, 1.0, 1.2]
	for i in range(1, x.size()):
		if k <= x[i]:
			return lerpf(y[i - 1], y[i], (k - x[i - 1]) / (x[i] - x[i - 1]))
	return 1.2

## Gerçek piyasa değeri. Nadirlik taban fiyata zaten yansıtıldığı için tekrar çarpılmaz.
static func deger(o: Dictionary, talep: Dictionary = {}) -> int:
	var e := Veri.esya(o.tip)
	var v: float = float(e.tl) * float(Veri.denge().deger_carpani)
	v *= kondisyon_carpani(o.kon)
	v *= float(talep.get(e.kat, 1.0))
	if o.get("sahte", false):
		v *= float(Veri.denge().sahte_deger)
	if o.get("temiz", false):
		v *= 1.0 + float(Veri.denge().temizlik_bonusu)
	return maxi(20, int(round(v / 10.0)) * 10)

## Oyuncuya gösterilen aralık. Ekspertiz edilen eşyada kesin değer; sahtelik bilinmiyorsa
## aralık gerçek ürün varsayımıyla verilir.
static func tahmin(o: Dictionary, talep: Dictionary, seviye: int = 0) -> Array:
	var v := deger(o, talep)
	if o.get("ekspertiz", false):
		return [v, v]
	if o.get("sahte", false):
		v = int(v / float(Veri.denge().sahte_deger))
	var g: float = maxf(0.08, 0.45 - 0.07 * seviye)
	if float(Veri.esya(o.tip).sahte) > 0.15:
		g += 0.15
	var s: float = float(o.get("sapma", 0.0)) * g * 0.8
	return [int(v * (1.0 + s - g) / 10) * 10, int(v * (1.0 + s + g) / 10) * 10]

static func tamir_bedeli(o: Dictionary, seviye: int = 0) -> int:
	var e := Veri.esya(o.tip)
	var b: float = float(e.tl) * float(Veri.denge().tamir_orani) * (1.0 - o.kon + 0.2) * (1.0 - 0.08 * seviye)
	return maxi(50, int(round(b / 10.0)) * 10)

static func tamir_sonrasi(o: Dictionary) -> float:
	return minf(0.92, float(o.kon) + 0.3)

static func ekspertiz_bedeli(o: Dictionary) -> int:
	var d := Veri.denge()
	return maxi(int(d.ekspertiz_min), int(round(float(Veri.esya(o.tip).tl) * float(d.ekspertiz_orani) / 10.0)) * 10)

static func artis(fiyat: int) -> int:
	if fiyat < 5000:
		return 250
	if fiyat < 15000:
		return 500
	if fiyat < 40000:
		return 1000
	return 2500
