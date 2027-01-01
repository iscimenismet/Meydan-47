class_name DepoUretici
## Tohumdan depo üretir. Aynı tohum her zaman aynı içeriği verir; teklif içeriği değiştiremez.
## esya: {uid, tip, kon, sahte, sapma, yer}  yer: "acik" ya da konteyner sırası.

const KONTEYNER := {
	"koli": {"ad": "Bantlı koli", "sigar": 2, "kap": 3},
	"bavul": {"ad": "Deri bavul", "sigar": 2, "kap": 2},
	"sandik": {"ad": "Pirinç köşeli sandık", "sigar": 2, "kap": 3},
	"alet_cantasi": {"ad": "Takım çantası", "sigar": 1, "kap": 2},
	"kasa": {"ad": "Şifreli kasa", "sigar": 1, "kap": 2},
}

static func uret(tohum: int, boyut: int, tur_id: String = "", seviye: int = 1) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	var d := Veri.denge()
	var turler: Array = Veri.depolar().turler
	var tur: Dictionary = turler[r.randi() % turler.size()] if tur_id == "" else Veri.depo_turu(tur_id)
	var b: Dictionary = d.boyutlar[boyut]
	var adet := r.randi_range(int(b.esya[0]), int(b.esya[1]))
	var esyalar: Array = []
	var konteynerler: Array = []
	var kucukler: Array = []
	var acik_alan := 0.0
	var alan_siniri: float = [9.0, 18.0, 32.0][boyut]
	for i in adet:
		var e := _sec(r, tur.agirlik, seviye)
		var o := {"uid": "%d-%d" % [tohum, i], "tip": e.id,
			"kon": clampf(r.randfn(0.55, 0.22), 0.05, 0.98),
			"sahte": r.randf() < float(e.sahte), "sapma": r.randf_range(-1.0, 1.0), "yer": "acik"}
		esyalar.append(o)
		if int(e.hacim) <= 1 or (int(e.hacim) == 2 and r.randf() < 0.5):
			if r.randf() < 0.88:
				kucukler.append(o)
				continue
		acik_alan += float(e.hacim)
		if acik_alan > alan_siniri:
			kucukler.append(o)  # yer kalmadı: koliye girer
	# Küçükleri konteynerlere dağıt.
	var ozel_kasa := r.randf() < (0.18 if boyut > 0 else 0.08)
	for o in kucukler:
		var hacim := int(Veri.esya(o.tip).hacim)
		var hedef := -1
		for k in konteynerler.size():
			var kt: Dictionary = konteynerler[k]
			if kt.dolu < int(KONTEYNER[kt.tip].kap) and hacim <= int(KONTEYNER[kt.tip].sigar) and r.randf() < 0.75:
				hedef = k
				break
		if hedef < 0:
			var tip := "koli"
			var z := r.randf()
			if ozel_kasa and hacim <= 1:
				tip = "kasa"
				ozel_kasa = false
			elif z < 0.12:
				tip = "bavul"
			elif z < 0.2 and hacim <= 2:
				tip = "sandik"
			elif z < 0.28 and hacim <= 1:
				tip = "alet_cantasi"
			konteynerler.append({"tip": tip, "dolu": 0, "acildi": false,
				"etiket": _etiket(r, tur) if tip == "koli" else "", "ipucu": "", "gorunum": ""})
			hedef = konteynerler.size() - 1
		konteynerler[hedef].dolu += 1
		o.yer = str(hedef)
	# Boş koliler: her kutu dolu olmaz.
	for i in r.randi_range(0, 1 + boyut):
		konteynerler.append({"tip": "koli", "dolu": 0, "acildi": false, "etiket": _etiket(r, tur), "ipucu": "", "gorunum": ""})
	# Etiketlerin bir kısmı içeriğin kategorisini gerçekten ele verir (gözlem ödülü).
	for k in konteynerler.size():
		var kt: Dictionary = konteynerler[k]
		if kt.tip == "koli" and r.randf() < 0.6:
			for o in esyalar:
				if o.yer == str(k):
					kt.ipucu = Veri.esya(o.tip).kat
					kt.etiket = Veri.kat_ad(kt.ipucu).to_upper()
					break
	# Dış görünüş: dikkatli bakan boş kutuyu çoğu kez ayırt eder (%75 isabet).
	for kt in konteynerler:
		if kt.tip == "koli":
			var bos: bool = int(kt.dolu) == 0
			if r.randf() > 0.75:
				bos = not bos
			kt.gorunum = "hafif" if bos else "dolgun"
	# Gizli bölme: mobilyanın içinde bir küçük sürpriz.
	for o in esyalar:
		if o.yer == "acik" and o.tip in ["deri_koltuk", "komodin", "masa", "sandik", "radyo"] and r.randf() < 0.3:
			var adlar := ["cep_saati", "paralar", "yuzuk", "kolye", "pul", "cizgi_roman"]
			var tip: String = adlar[r.randi() % adlar.size()]
			o.gizli = {"uid": o.uid + "-g", "tip": tip, "kon": r.randf_range(0.4, 0.9),
				"sahte": r.randf() < float(Veri.esya(tip).sahte), "sapma": r.randf_range(-1.0, 1.0), "yer": "acik"}
	return {"tohum": tohum, "boyut": boyut, "tur": tur.id, "esyalar": esyalar, "konteynerler": konteynerler}

static func _etiket(r: RandomNumberGenerator, tur: Dictionary) -> String:
	var genel := ["EV", "MUHTELİF", "TAŞINMA", "DEPO"]
	if r.randf() < 0.5:
		return tur.etiketler[r.randi() % tur.etiketler.size()]
	return genel[r.randi() % genel.size()]

static func _sec(r: RandomNumberGenerator, agirlik: Dictionary, seviye: int) -> Dictionary:
	var olas: Array = Veri.denge().nadirlik_olasilik
	var toplam := 0.0
	for x in olas:
		toplam += x
	var z := r.randf() * toplam
	var nadir := 0
	for i in olas.size():
		z -= olas[i]
		if z <= 0.0:
			nadir = i
			break
	while nadir >= 0:
		var havuz: Array = []
		var w: Array = []
		var s := 0.0
		for e in Veri.esyalar():
			if int(e.nadir) == nadir and agirlik.has(e.kat):
				havuz.append(e)
				s += float(agirlik[e.kat])
				w.append(s)
		if not havuz.is_empty():
			var t := r.randf() * s
			for i in havuz.size():
				if t <= w[i]:
					return havuz[i]
			return havuz[-1]
		nadir -= 1
	return Veri.esyalar()[0]

## Kapıdan görülebilene dayanan değer tahmini. Gizli içerik hiç okunmaz.
## dikkat: 0..1 — etiket ipuçlarından ne kadar yararlanıldığı.
static func gorunen_tahmin(depo: Dictionary, talep: Dictionary, uzman: Array = [], dikkat: float = 0.0) -> float:
	var t := 0.0
	for o in depo.esyalar:
		if o.yer == "acik":
			var a := Ekonomi.tahmin(o, talep, 2)
			var v: float = (a[0] + a[1]) * 0.5
			if float(Veri.esya(o.tip).sahte) > 0.15:
				v *= 1.0 - float(Veri.esya(o.tip).sahte) * 0.7
			t += v * (1.12 if Veri.esya(o.tip).kat in uzman else 1.0)
	var ort := tur_ortalamasi(depo.tur)
	for k in depo.konteynerler:
		var c: float = ort * (2.0 if k.tip == "kasa" else (1.3 if k.tip == "sandik" else 1.0))
		if dikkat > 0.0:
			if k.ipucu != "":
				c = lerpf(c, kategori_ortalamasi(k.ipucu), dikkat)
			if k.gorunum == "hafif":
				c *= 1.0 - 0.7 * dikkat
			elif k.gorunum == "dolgun":
				c *= 1.0 + 0.2 * dikkat
		t += c
	return t

static var _ort: Dictionary = {}

## Bir depo türünde bir konteynerden beklenen ortalama değer (küçük eşyalardan).
static func tur_ortalamasi(tur_id: String) -> float:
	if not _ort.has(tur_id):
		var r := RandomNumberGenerator.new()
		r.seed = 4747
		var t := 0.0
		var n := 0
		for i in 600:
			var e := _sec(r, Veri.depo_turu(tur_id).agirlik, 1)
			if int(e.hacim) <= 2:
				t += float(e.tl) * 0.7 * (1.0 - float(e.sahte) * 0.8)
				n += 1
		_ort[tur_id] = t / maxi(1, n) * 1.2
	return _ort[tur_id]

static func kategori_ortalamasi(kat: String) -> float:
	var anahtar := "k:" + kat
	if not _ort.has(anahtar):
		var t := 0.0
		var w := 0.0
		var olas: Array = Veri.denge().nadirlik_olasilik
		for e in Veri.esyalar():
			if e.kat == kat and int(e.hacim) <= 2:
				var p: float = olas[int(e.nadir)]
				t += float(e.tl) * 0.7 * p
				w += p
		_ort[anahtar] = t / maxf(0.001, w) * 1.4
	return _ort[anahtar]
