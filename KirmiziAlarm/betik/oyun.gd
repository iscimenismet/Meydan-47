extends Node
## Kurallar: ekonomi, inşaat, personel, araç, görev ve kayıt. Ekrana dokunmaz.

signal degisti                      # para, personel, bina listesi
signal bildirim(metin: String, ses: String)
signal bina_eklendi(b: Dictionary)
signal bina_bitti(b: Dictionary)
signal arac_geldi(a: Dictionary)
signal gorev_basladi(g: Dictionary)
signal gorev_bitti(g: Dictionary, basari: bool)

const KAYIT := "user://kayit.json"
const SAAT_SN := 12.0               # bir oyun saati kaç gerçek saniye
const EN_YUKSEK := 5
const GOREV_ARA := 100.0            # görevler arası süre (sn)
const KABUL_SURE := 60.0            # yanıt verilmezse görev yanar
const KATIL_SURE := 120.0           # bizzat katılınca olay yerine varma süresi

# ad, bedel, inşaat süresi (sn), işlevi
const BINA := {
	"Komuta": ["Komuta merkezi", 600000, 45, "Üs yönetimi"],
	"Kogus": ["Koğuş", 350000, 30, "+25 personel kapasitesi"],
	"Yemekhane": ["Yemekhane", 300000, 30, "Moral +8"],
	"Revir": ["Revir", 400000, 35, "Yaralı görevlerinde başarı"],
	"Hangar": ["Helikopter hangarı", 900000, 60, "+1 helikopter yeri"],
	"Garaj": ["Araç garajı", 350000, 30, "+2 araç yeri"],
	"Atolye": ["Bakım atölyesi", 300000, 30, "Bina gideri %5 azalır"],
	"Depo": ["Lojistik deposu", 250000, 25, "Günlük +5.000 TL"],
	"Muhabere": ["Haberleşme merkezi", 450000, 35, "Yeni görevler açar"],
	"Itfaiye": ["İtfaiye merkezi", 400000, 35, "Yangında başarı"],
	"Kantin": ["Kantin", 150000, 20, "Moral +4, günlük +5.000 TL"],
	"Guvenlik": ["Güvenlik binası", 200000, 20, "VIP görevinde başarı"],
	"KopekMerkezi": ["Köpek eğitim merkezi", 300000, 30, "Arama görevinde başarı"],
	"Terminal": ["Terminal", 750000, 50, "Günlük +15.000 TL"],
}
const PERSONEL := {          # ad, işe alma bedeli
	"asker": ["Asker", 15000], "subay": ["Subay", 60000], "saglik": ["Sağlıkçı", 40000],
	"teknik": ["Teknisyen", 35000], "itfaiye": ["İtfaiyeci", 35000], "surucu": ["Sürücü", 25000],
	"pilot": ["Pilot", 80000],
}
const MAAS := 2500
const ARAC := {              # ad, bedel
	"Arazi": ["Arazi aracı", 250000], "Kamyon": ["Askerî kamyon", 300000], "Ambulans": ["Ambulans", 350000],
	"Itfaiye": ["İtfaiye aracı", 450000], "Zirhli": ["Zırhlı araç", 700000], "Otobus": ["Personel otobüsü", 300000],
	"Tanker": ["Yakıt tankeri", 350000], "Tank": ["Tank", 1500000], "Helikopter": ["Helikopter", 1200000],
}
# yer: olay noktası (x, z). gerek: gönderilecek ekip. bonus: başarıyı artıran bina.
const GOREV := {
	"hangar": {"ad": "Hangar yangını", "yer": [24.0, -5.0], "gerek": {"asker": 4, "teknik": 1}, "bonus": "Itfaiye", "odul": 150000, "is": "Yangını söndür", "ses": "Merkez1", "muhabere": false},
	"kaza": {"ad": "Araç kazası", "yer": [-46.0, 4.0], "gerek": {"saglik": 1, "surucu": 1}, "bonus": "Revir", "odul": 120000, "is": "Yaralıyı tahliye et", "ses": "Merkez2", "muhabere": false},
	"elektrik": {"ad": "Elektrik kesintisi", "yer": [38.0, 4.0], "gerek": {"teknik": 2}, "bonus": "Atolye", "odul": 90000, "is": "Jeneratörü onar", "ses": "Merkez5", "muhabere": false},
	"kayip": {"ad": "Kayıp personel", "yer": [-36.0, -36.0], "gerek": {"asker": 6, "saglik": 1}, "bonus": "KopekMerkezi", "odul": 200000, "is": "Ormanda ara", "ses": "Merkez5", "muhabere": true},
	"koy": {"ad": "Köyden yardım talebi", "yer": [48.0, 13.0], "gerek": {"asker": 8, "surucu": 1}, "bonus": "Depo", "odul": 180000, "is": "Yardımı teslim et", "ses": "Merkez5", "muhabere": true},
	"vip": {"ad": "VIP ziyareti", "yer": [10.0, 10.0], "gerek": {"asker": 6, "subay": 1}, "bonus": "Guvenlik", "odul": 220000, "is": "Konuğu karşıla", "ses": "Merkez3", "muhabere": true},
}

var k := {}                  # oyuncunun kaydı
var gorev := {}              # açık görev ({} yoksa); kaydedilmez
var kayit_acik := true
var _sonraki_gorev := 40.0
var _kayit_sure := 0.0

func _ready() -> void:
	if not yukle():
		yeni_oyun()

func yeni_oyun() -> void:
	k = {"surum": 1, "para": 2500000, "gun": 1, "saat": 8.0, "moral": 65.0, "basari": 0, "basarisiz": 0,
		"personel": {"asker": 19, "subay": 2, "saglik": 1, "teknik": 2, "itfaiye": 0, "surucu": 1, "pilot": 0},
		"binalar": [_bina("Komuta", 0, -14, 0, 1), _bina("Hangar", 24, -21, 0, 1), _bina("Kogus", -18, -14, 0, 1)],
		"araclar": [_arac("Arazi", 1, -2, -41), _arac("Kamyon", -9, -4, 18), _arac("Helikopter", 16, 0, -50)]}
	gorev = {}
	_sonraki_gorev = 40.0
	degisti.emit()

func _bina(tip: String, x: float, z: float, yaw: float, seviye: int) -> Dictionary:
	return {"tip": tip, "x": x, "z": z, "yaw": yaw, "seviye": seviye, "kalan": 0.0}

func _arac(tip: String, x: float, z: float, yaw: float) -> Dictionary:
	return {"tip": tip, "x": x, "z": z, "yaw": yaw}

# --- sayımlar ---

func seviye(tip: String) -> int:
	## Bu türden biten binaların toplam seviyesi.
	var t := 0
	for b in k.binalar:
		if b.tip == tip:
			t += int(b.seviye)
	return t

func kapasite() -> int:
	return 25 * maxi(1, seviye("Kogus"))

func mevcut() -> int:
	var t := 0
	for n in k.personel.values():
		t += int(n)
	return t

func arac_sayisi(hava: bool) -> int:
	return k.araclar.filter(func(a): return (a.tip == "Helikopter") == hava).size()

func arac_yeri(hava: bool) -> int:
	return seviye("Hangar") if hava else 4 + 2 * seviye("Garaj")

func gelir() -> int:
	return 120000 + 15000 * seviye("Terminal") + 5000 * (seviye("Kantin") + seviye("Depo"))

func gider() -> int:
	var bina := 0
	for b in k.binalar:
		bina += 4000 * int(b.seviye)
	return mevcut() * MAAS + int(bina * maxf(0.5, 1.0 - 0.05 * seviye("Atolye")))

func hedef_moral() -> float:
	var m: float = 55.0 + 8 * seviye("Yemekhane") + 4 * seviye("Kantin")
	if mevcut() > kapasite():
		m -= 20.0
	if k.para < 0:
		m -= 25.0
	return clampf(m, 10.0, 100.0)

# --- satın alma ---

func _ode(bedel: int) -> bool:
	if k.para < bedel:
		bildirim.emit("Bütçe yetersiz: %s TL gerekiyor." % para(bedel), "Uyari")
		return false
	k.para -= bedel
	return true

static func para(n) -> String:
	var s := str(absi(int(n)))
	for i in range(s.length() - 3, 0, -3):
		s = s.insert(i, ".")
	return ("-" if n < 0 else "") + s

func insa_et(tip: String, x: float, z: float, yaw: float) -> bool:
	if not _ode(BINA[tip][1]):
		return false
	var b := _bina(tip, x, z, yaw, 0)
	b.kalan = float(BINA[tip][2])
	k.binalar.append(b)
	bina_eklendi.emit(b)
	bildirim.emit("%s inşaatı başladı." % BINA[tip][0], "Insaat")
	_degisti()
	return true

func yukseltme_bedeli(b: Dictionary) -> int:
	return int(BINA[b.tip][1] * 0.6 * int(b.seviye))

func yukselt(b: Dictionary) -> bool:
	if b.kalan > 0.0 or int(b.seviye) >= EN_YUKSEK or not _ode(yukseltme_bedeli(b)):
		return false
	b.kalan = float(BINA[b.tip][2])
	bildirim.emit("%s yükseltiliyor." % BINA[b.tip][0], "Insaat")
	_degisti()
	return true

func ise_al(tip: String) -> bool:
	if mevcut() >= kapasite():
		bildirim.emit("Koğuş dolu. Yeni koğuş kur ya da yükselt.", "Uyari")
		return false
	if not _ode(PERSONEL[tip][1]):
		return false
	k.personel[tip] = int(k.personel[tip]) + 1
	_degisti()
	return true

func arac_al(tip: String) -> bool:
	var hava := tip == "Helikopter"
	if arac_sayisi(hava) >= arac_yeri(hava):
		bildirim.emit("Yer yok: %s gerekiyor." % ("hangar" if hava else "garaj"), "Uyari")
		return false
	if not _ode(ARAC[tip][1]):
		return false
	# kara aracı doğu kapısından gelip park sırasına gider
	var n := arac_sayisi(hava)
	var a := _arac(tip, 16.0 + 12.0 * (n - 1) if hava else -40.0 + 5.0 * (n % 14), 0.0 if hava else 11.0, -50.0 if hava else 180.0)
	k.araclar.append(a)
	arac_geldi.emit(a)
	bildirim.emit("%s yola çıktı." % ARAC[tip][0], "Onay")
	_degisti()
	return true

# --- görevler ---

func uygun_gorevler() -> Array:
	return GOREV.keys().filter(func(id): return not GOREV[id].muhabere or seviye("Muhabere") > 0)

func gorev_baslat(id := "") -> bool:
	if not gorev.is_empty():
		return false
	if id == "":
		id = uygun_gorevler().pick_random()
	gorev = {"id": id, "durum": "bekliyor", "sure": KABUL_SURE, "ek": 0.0, "karar": false}
	gorev.merge(GOREV[id])
	gorev_basladi.emit(gorev)
	bildirim.emit("ALARM: %s!" % gorev.ad, gorev.ses)
	return true

func ekip_yeter() -> bool:
	for tip in gorev.gerek:
		if int(k.personel[tip]) < gorev.gerek[tip]:
			return false
	return true

func eksik() -> String:
	var l: Array[String] = []
	for tip in gorev.gerek:
		var n: int = gorev.gerek[tip] - int(k.personel[tip])
		if n > 0:
			l.append("%d %s" % [n, PERSONEL[tip][0]])
	return ", ".join(l)

func ihtimal() -> float:
	return clampf(0.40 + 0.12 * seviye(gorev.bonus) + (k.moral - 50.0) * 0.005 + gorev.ek, 0.05, 0.95)

func yanitla(yol: String) -> bool:
	## yol: "gonder", "uzaktan", "katil"
	if gorev.is_empty() or gorev.durum != "bekliyor":
		return false
	if yol != "katil" and not ekip_yeter():
		bildirim.emit("Ekip eksik: %s." % eksik(), "Uyari")
		return false
	gorev.durum = yol
	if yol == "katil":
		gorev.sure = KATIL_SURE
	else:
		gorev.sure = 30.0
		if yol == "uzaktan":
			gorev.ek = 0.10
	bildirim.emit("Görev yerine!" if yol == "katil" else "Ekip yola çıktı.", "Komutan4" if yol == "katil" else "Personel3")
	return true

func takviye(gonder: bool) -> void:
	## Uzaktan yönetimde yarı yolda verilen tek karar.
	if gorev.is_empty() or gorev.karar:
		return
	gorev.karar = true
	if gonder and _ode(25000):
		gorev.ek += 0.20
		_degisti()

func gorev_tamamla(basari: bool, katsayi := 1.0) -> void:
	if gorev.is_empty():
		return
	var g := gorev
	gorev = {}
	_sonraki_gorev = GOREV_ARA
	if basari:
		k.para += int(g.odul * katsayi)
		k.basari += 1
		k.moral = minf(100.0, k.moral + 3.0)
		bildirim.emit("%s başarıyla bitti: +%s TL" % [g.ad, para(g.odul * katsayi)], "Onay")
	else:
		k.para -= int(g.odul * 0.25)
		k.basarisiz += 1
		k.moral = maxf(0.0, k.moral - 6.0)
		bildirim.emit("%s başarısız: -%s TL hasar." % [g.ad, para(g.odul * 0.25)], "Iptal")
	gorev_bitti.emit(g, basari)
	_degisti()

# --- zaman ---

func adimla(dt: float) -> void:
	k.saat += dt / SAAT_SN
	if k.saat >= 24.0:
		k.saat -= 24.0
		k.gun += 1
		var fark := gelir() - gider()
		k.para += fark
		k.moral = move_toward(k.moral, hedef_moral(), 10.0)
		bildirim.emit("Gün %d hesabı: %s%s TL" % [k.gun, "+" if fark >= 0 else "", para(fark)], "Mesaj")
		degisti.emit()
	for b in k.binalar:
		if b.kalan > 0.0:
			b.kalan = maxf(0.0, b.kalan - dt)
			if b.kalan == 0.0:
				b.seviye = int(b.seviye) + 1
				bina_bitti.emit(b)
				bildirim.emit("%s hazır (seviye %d)." % [BINA[b.tip][0], b.seviye], "Onay")
				_degisti()
	if gorev.is_empty():
		_sonraki_gorev -= dt
		if _sonraki_gorev <= 0.0:
			gorev_baslat()
	else:
		gorev.sure -= dt
		if gorev.sure <= 0.0:
			gorev_tamamla(gorev.durum in ["gonder", "uzaktan"] and randf() < ihtimal())
	_kayit_sure += dt
	if _kayit_sure > 10.0:
		kaydet()

# --- kayıt ---

func _degisti() -> void:
	kaydet()
	degisti.emit()

func kaydet() -> void:
	_kayit_sure = 0.0
	if not kayit_acik:
		return
	var f := FileAccess.open(KAYIT, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(k))

func yukle() -> bool:
	if not FileAccess.file_exists(KAYIT):
		return false
	var v = JSON.parse_string(FileAccess.get_file_as_string(KAYIT))
	if not (v is Dictionary and v.has("para") and v.has("binalar")):
		return false
	k = v
	for a in ["surum", "para", "gun", "basari", "basarisiz"]:
		k[a] = int(k[a])
	for a in k.personel:
		k.personel[a] = int(k.personel[a])
	for b in k.binalar:
		b.seviye = int(b.seviye)
	gorev = {}
	degisti.emit()
	return true
