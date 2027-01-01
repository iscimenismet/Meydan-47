extends Node
## Oyunun kuralları ve kalıcı durumu: kariyer, vardiya, görevler, kayıt.
## Sahne ve arayüz bu düğümü okur; durum yalnızca buradan değişir.

signal cuzdan_degisti
signal haber(metin: String)
signal vardiya_bitti(rapor: Dictionary)
signal uzaklastirildi(ceza: int, xp: int)
signal karar_geldi(karar: Array)

var _kayit := "user://meydan47.dat"
const YOL_SURESI := 7.0
const SILAHLI := [2, 9, 12, 15, 16, 34, 41]
const ITFAIYE := [25, 26, 44, 45]
## Eskiden bedava verilen araçlar: o kayıtlara sonradan eklenirken yine verilir, yeni oyuncu satın alır.
const ESKI_BEDAVA := {25: 1, 44: 1, 45: 1}
## Bu olaylar listedeki araçlardan en az biri olmadan çözülemez.
const GEREK := {"armed": [9, 34, 41, 15, 2, 12, 16], "fire": ITFAIYE, "bomb": [35]}
const HAVA := [5, 14, 30, 42, 43, 46, 47]
const ASKERI_HAVA := [46]      # yalnız askeri harekâtta gönderilir
const ASKERI := [12, 13, 34]   # biri filodaysa harekât görevi gelir
const HAREKAT_ACIK := false    # askeri harekât görevleri ve F-16 şimdilik kapalı; true yapınca geri gelir
## Tek gaz aracı kaldı. Eski gaz araçları kayıtlarda karşılığıyla değiştirilir, bedeli kasaya döner.
## Kampanya: sırayla açılan 30 görev. Her beşincisi planlı büyük operasyondur, aradakiler kısa işlerdir.
const KAMPANYA := [0, 1, 49, 36, 79, 65, 72, 3, 58, 85, 50, 7, 55, 57, 90, 25, 70, 66, 56, 98, 75, 54, 59, 26, 81, 46, 41, 53, 69, 105]
const EMEKLI := {17: 37, 19: 37, 38: 37, 20: 11, 23: 11}
## Sahada seçilip elle kullanılan araçlar: TOMA, gaz aracı, ses yayını, kuleli zırhlılar.
const KUMANDALI := [1, 37, 39, 2, 12, 15, 16, 33, 34, 41]
const YONTEM := {"calm": "Ayır ve sakinleştir", "baton": "Cop", "plastic": "Plastik mermi", "gas": "Gaz", "gun": "Silah", "wait": "Bekle"}
const SON_OPLAR := [5, 7, 8, 9]
const ODEME := [0, 115, 165, 225, 295, 375, 465, 560]
const DENEYIM := [0, 20, 27, 36, 47, 60, 76, 95]

var veri: Dictionary
var k: Dictionary          # kariyer
var v: Dictionary          # vardiya
var saha_ihbari = null     # oyuncunun şu an sahada yönettiği ihbar
var odunc: Array = []      # operasyonda il merkezinin verdiği araçlar
var kayit_acik := true
## Her şeyin açık olduğu kişisel sürüm: "acik" özelliğiyle dışa aktarılır ya da --acik ile çalıştırılır.
var acik := OS.has_feature("acik") or "--acik" in OS.get_cmdline_user_args()
const SINIRSIZ := 99999999
var _kayit_bekle := 0.0

## Bekleme ve dayanma payı: zorluk ayarı ve her yeni sezonla biraz daralır.
func pay_zor() -> float: return veri.zorluk[k.zorluk][1] * pow(.93, mini(6, k.sezon - 1))
func pay_odul() -> float: return veri.zorluk[k.zorluk][2] * (1.0 + .12 * mini(6, k.sezon - 1))

## Hikâye bittikten sonra aynı kadroyla yeniden başlar; para birikimi sıfırlanır, kent zorlaşır.
func yeni_sezon() -> void:
	k.sezon += 1
	k.final = 0
	k.bolum = 0
	k.adim = {}
	k.op = {}
	k.mektup = false
	k.para = mini(k.para, 2000)
	k.guven = minf(k.guven, 60.0)
	k.son = []
	kaydet()

func hile(ad: String) -> bool: return acik and k.get("hile", {}).get(ad, false)
func seri_payi() -> float: return .05 * clampi(k.get("temiz_seri", 0) - 1, 0, 5)
## Günün ilk açılışındaki ödül. Art arda günler ödülü büyütür (en çok yedi gün), ara verilirse başa döner.
## Saat geri alınırsa ödül verilmez. Boş sözlük: bugün verecek bir şey yok.
func gunluk_odul(gun: int) -> Dictionary:
	var g: Dictionary = k.get("gunluk", {"gun": 0, "seri": 0})
	if gun <= int(g.gun): return {}
	var seri := int(g.seri) + 1 if gun == int(g.gun) + 1 else 1
	k.gunluk = {"gun": gun, "seri": seri}
	var para := 50 + 30 * (mini(seri, 7) - 1)
	kazan(para)
	kaydet()
	return {"para": para, "seri": seri}

func kasa() -> String: return "₺ Sınırsız" if acik else lira(k.para)


func _ready() -> void:
	if acik: _kayit = "user://meydan47_acik.dat"
	veri = _tamsayi(JSON.parse_string(FileAccess.get_file_as_string("res://veri/oyun.json")))
	if acik: for i in veri.sinir.size(): if i != 37 and not i in EMEKLI: veri.sinir[i] = maxi(veri.sinir[i], 9)
	if not HAREKAT_ACIK:
		for i in ASKERI_HAVA:
			veri.sira.erase(i)
			veri.sinir[i] = 0
	k = yeni_kariyer()
	v = bos_vardiya()
	_yukle()


## Çakar gölgelendiricisinin TIME değeriyle aynı akan saat.
var cakar_saat := 0.0

## Geçerli görüntü kademesi: seçilen ayar, telefon yetişemezse geçici olarak daha aşağıda.
var kal_tavan := 2
func kal() -> int: return mini(k.kalite, kal_tavan)

func _process(dt: float) -> void:
	cakar_saat = fmod(cakar_saat + dt, 3600.0)
	if acik: k.para = SINIRSIZ     # açık sürümde kasa hiç eksilmez

## JSON bütün sayıları ondalık okur; tam olanları tamsayıya çevirir.
func _tamsayi(x):
	match typeof(x):
		TYPE_DICTIONARY:
			for a in x: x[a] = _tamsayi(x[a])
		TYPE_ARRAY:
			for i in x.size(): x[i] = _tamsayi(x[i])
		TYPE_FLOAT:
			if x == floorf(x): return int(x)
	return x


# --- Kayıt -------------------------------------------------------------------

func yeni_kariyer() -> Dictionary:
	var filo := []
	for g in veri.garaj: filo.append(g[2])
	var y := {"s": 1, "xp": 0, "para": 500, "guven": 60.0, "vardiya": 0, "filo": filo, "gel": {},
		"kadro": {0: _amir(1), 1: _amir(1)}, "bolum": 0, "adim": {}, "mektup": false, "madalya": {}, "sayac": {},
		"son": [], "zorluk": 1, "sezon": 1, "final": 0, "gordu": {}, "rehber": 0, "ceza": 0, "proje": {}, "op": {}, "terfi": 0, "son_gorev": [], "karar": [], "ses": true, "donanim": {}, "joh": {}, "joh_paket": "dengeli", "yerlesim": 0, "sinema": 1, "sinema_gor": {}, "kalite": 1 if telefon() else 2, "kal_yeni": 1, "fps": 0}
	if acik: _hepsini_ac(y)
	return y

## Rütbe, para, araçlar, amirler, geliştirmeler ve kent projeleri sonuna kadar açılır.
func _hepsini_ac(y: Dictionary) -> void:
	y.xp = maxi(y.xp, veri.rutbe[-1][1])
	y.para = SINIRSIZ
	if not y.has("hile"): y.hile = {"cephane": true, "zirh": false}
	y.guven = maxf(y.guven, 60.0)
	y.vardiya = maxi(y.vardiya, 3)
	y.rehber = 99
	y.mektup = true
	for i in veri.garaj.size(): y.filo[i] = veri.sinir[i]
	for i in veri.amir.size(): y.kadro[i] = _amir(5)
	for g in veri.gelistirme: y.gel[g.id] = g.cost.size()
	for q in veri.proje: y.proje[q.id] = true

func telefon() -> bool: return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") or "--telefon" in OS.get_cmdline_user_args()

## Aracın ekibine sahaya çıkarken verilen teçhizat.
func donanim(tip: int) -> String:
	return k.donanim.get(tip, "gazatar" if veri.ekip[tip] in ["gas", "responder"] else "kalkan")

func _amir(sv: int) -> Dictionary: return {"sv": sv, "xp": 0.0, "yorgun": 0.0, "yarali": 0}

func bos_vardiya() -> Dictionary: return {"no": 0, "acik": false, "satir": [], "gorev": [], "log": {}}

## Kayıt önce geçici dosyaya yazılır, sonra asıl dosyanın yerine geçer; bir önceki sağlam kayıt yedekte kalır.
func kaydet() -> void:
	if not kayit_acik: return
	var f := FileAccess.open(_kayit + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_var({"k": k, "v": v})
	var tamam := f.get_error() == OK
	f.close()
	if not tamam: return
	if FileAccess.file_exists(_kayit): DirAccess.copy_absolute(_kayit, _kayit + ".bak")
	DirAccess.rename_absolute(_kayit + ".tmp", _kayit)

func _oku(yol: String):
	if not FileAccess.file_exists(yol): return null
	var f := FileAccess.open(yol, FileAccess.READ)
	if f == null or f.get_length() < 8: return null
	var d = f.get_var()
	return d if _gecerli(d) else null

## Bozuk ya da yabancı veri kariyerin üstüne yazılmaz: türler ve sınırlar denetlenir.
func _gecerli(d) -> bool:
	if not (d is Dictionary and d.get("k") is Dictionary and d.k.get("s") == 1): return false
	var filo = d.k.get("filo")
	if not (filo is Array and filo.size() >= 25 and filo.size() <= veri.garaj.size() and filo.all(func(x): return x is int or x is float)): return false
	var ornek := yeni_kariyer()
	for a in ornek:
		if not d.k.has(a): continue
		var t := typeof(ornek[a])
		var u := typeof(d.k[a])
		if t != u and not (t in [TYPE_INT, TYPE_FLOAT] and u in [TYPE_INT, TYPE_FLOAT]): return false
	for q in d.k.get("kadro", {}).values():
		if not (q is Dictionary and q.has("sv") and q.has("yorgun") and q.has("yarali")): return false
	if not d.has("v"): return true
	var w = d.v
	if not (w is Dictionary and w.get("satir") is Array and w.get("gorev") is Array and w.get("log") is Dictionary): return false
	for r in w.satir:
		if not (r is Dictionary and r.get("id") is int and r.id >= 0 and r.id < veri.ihbar.size() and r.get("birim") is Array and r.get("kapali") is int): return false
		if not (r.birim + r.get("odunc", [])).all(func(x): return x is int and x >= 0 and x < veri.garaj.size()): return false
	return true

func _al(d: Dictionary) -> void:
	_filo_tamamla(d.k)
	k = yeni_kariyer()
	k.merge(d.k, true)
	v = bos_vardiya()
	if d.has("v"): v.merge(d.v, true)
	if not HAREKAT_ACIK: v.satir = v.satir.filter(func(r): return not veri.ihbar[r.id].has("harekat"))
	for i in v.satir.size():
		var r: Dictionary = yeni_satir(v.satir[i].id)
		r.merge(v.satir[i], true)
		r.birim = r.birim.map(func(a): return EMEKLI.get(a, a))
		v.satir[i] = r

var yedekten := false          # açılışta asıl kayıt okunamadıysa

func _yukle() -> void:
	if not kayit_acik: return
	var d = _oku(_kayit)
	if d == null:
		if FileAccess.file_exists(_kayit):      # bozuk dosya saklanır, yedeğin üstüne kopyalanmaz
			DirAccess.rename_absolute(_kayit, _kayit + ".bozuk")
			yedekten = true
		d = _oku(_kayit + ".bak")
		if d == null: return
	# Eski sürüm takılınca ayarı kalıcı olarak "Hızlı"ya indiriyordu; bir kez geri alınır.
	var eski: bool = not d.k.has("kal_yeni")
	_al(d)
	if eski: k.kalite = maxi(k.kalite, 1)
	k.kal_yeni = 1
	if acik: _hepsini_ac(k)

## Eski kayıtlarda bulunmayan araç türlerini başlangıç sayısıyla ekler.
func _filo_tamamla(e: Dictionary) -> void:
	for i in range(e.filo.size(), veri.garaj.size()): e.filo.append(ESKI_BEDAVA.get(i, veri.garaj[i][2]))
	for i in EMEKLI:
		if e.filo[i] > 0: e.para = e.get("para", 0) + e.filo[i] * veri.garaj[i][1]
		e.filo[i] = 0
	e.filo[37] = mini(e.filo[37], veri.sinir[37])
	if not HAREKAT_ACIK:      # satın alınmış F-16'nın parası geri verilir
		for i in ASKERI_HAVA:
			if e.filo[i] > 0: e.para = e.get("para", 0) + e.filo[i] * veri.garaj[i][1]
			e.filo[i] = 0

## Kod kariyeri ve açık vardiyayı birlikte taşır. Sahada yönetilen olay masadan sürer.
func kayit_kodu() -> String: return Marshalls.variant_to_base64({"k": k, "v": v})

func kod_yukle(kod: String) -> bool:
	kod = kod.strip_edges()
	if kod.length() < 40 or kod.length() % 4 != 0: return false
	var d = Marshalls.base64_to_variant(kod)
	if not _gecerli(d): return false
	# Yüklemeden önceki durum saklanır: yanlış kod yapıştırılırsa geri dönülebilir.
	if kayit_acik:
		var f := FileAccess.open(_kayit + ".onceki", FileAccess.WRITE)
		if f: f.store_var({"k": k, "v": v})
	var kalite: int = k.kalite
	saha_ihbari = null
	_al(d)
	k.kalite = kalite
	if acik: _hepsini_ac(k)
	kaydet()
	cuzdan_degisti.emit()
	return true

func onceki_var() -> bool: return FileAccess.file_exists(_kayit + ".onceki")

## Son kod yüklemesini geri alır.
func oncekine_don() -> bool:
	var d = _oku(_kayit + ".onceki")
	if d == null: return false
	saha_ihbari = null
	_al(d)
	kaydet()
	cuzdan_degisti.emit()
	return true

func sifirla() -> void:
	k = yeni_kariyer()
	v = bos_vardiya()
	saha_ihbari = null
	kaydet()
	cuzdan_degisti.emit()


# --- Kariyer -----------------------------------------------------------------

func rutbe() -> int:
	var r := 1
	for i in veri.rutbe.size():
		if k.xp >= veri.rutbe[i][1]: r = i + 1
	return r

func rutbe_adi() -> String: return veri.rutbe[rutbe() - 1][0]

func rutbe_orani() -> float:
	var r := rutbe()
	if r >= veri.rutbe.size(): return 1.0
	var a: float = veri.rutbe[r - 1][1]
	return (k.xp - a) / (veri.rutbe[r][1] - a)

func sv(id: String) -> int: return k.gel.get(id, 0)
func gel(id: String) -> Dictionary:
	for g in veri.gelistirme:
		if g.id == id: return g
	return {}
func etki(id: String) -> float: return sv(id) * gel(id).per / 100.0
func yapildi(id: String) -> bool: return k.proje.has(id)
func lira(n: float) -> String:
	var s := str(absi(roundi(n)))
	var o := ""
	while s.length() > 3:
		o = "." + s.right(3) + o
		s = s.left(-3)
	return ("−" if n < 0 else "") + "₺" + s + o
func isaret(n: float) -> String:
	return ("+" if n > 0 else "−" if n < 0 else "") + str(snappedf(absf(n), 0.1)).trim_suffix(".0").replace(".", ",")
func sayac(a: String, n: int = 1) -> void: k.sayac[a] = k.sayac.get(a, 0) + n

func filo_siniri(i: int) -> int: return veri.sinir[i] if acik else mini(veri.sinir[i], 2 + sv("garaj"))
func arac_fiyati(i: int) -> int: return roundi(veri.garaj[i][1] * (1.0 + .22 * k.filo[i]) / 10.0) * 10
func kapasite(i: int) -> int: return mini(veri.sinir[i], k.filo[i] + odunc.count(i))

func kazan(para: float = 0, xp: float = 0, guven: float = 0) -> Dictionary:
	var once := rutbe()
	# Güven yükseldikçe kazanmak zorlaşır, kaybetmek kolay kalır.
	if guven > 0: guven *= (1.0 + etki("halkla")) * clampf(1.25 - k.guven / 100.0, .2, 1.0)
	else: guven *= 1.0 - .1 * sv("halkla")
	var kasa_once: int = k.para
	k.para = maxi(0, roundi(k.para + para))
	var gercek: int = k.para - kasa_once      # ceza kasadakinden büyükse yalnız olan alınır
	k.xp = maxi(0, roundi(k.xp + xp))
	k.guven = clampf(snappedf(k.guven + guven, .1), 0, 100)
	if acik:
		k.para = SINIRSIZ
		k.guven = maxf(k.guven, 25.0)
	if v.acik:
		v.log.para += roundi(para)
		v.log.gelir = v.log.get("gelir", 0) + maxi(0, gercek)
		v.log.gider = v.log.get("gider", 0) + maxi(0, -gercek)
		v.log.xp += roundi(xp)
	if rutbe() > once:
		k.terfi = rutbe()
		olay("rank", {"rank": rutbe()})
	kaydet()
	cuzdan_degisti.emit()
	return {"para": roundi(para), "gercek": gercek, "xp": roundi(xp), "guven": snappedf(guven, .1)}

func arac_al(i: int) -> bool:
	var p := arac_fiyati(i)
	if rutbe() < veri.garaj[i][0] or k.filo[i] >= filo_siniri(i) or k.para < p: return false
	if i in ITFAIYE and itfaiye_sayisi() == 0: haber.emit("İtfaiyen kuruldu. Sonraki vardiyadan itibaren yangın ihbarları gelecek.")
	k.filo[i] += 1
	k.para -= p
	sayac("bought")
	olay("buy", {})
	cuzdan_degisti.emit()
	return true

func arac_sat(i: int) -> bool:
	if k.filo[i] <= veri.garaj[i][2] or mesgul(i) >= k.filo[i]: return false
	k.filo[i] -= 1
	k.para += roundi(arac_fiyati(i) * .6)
	kaydet()
	cuzdan_degisti.emit()
	return true

func gelisir_mi(id: String) -> bool:
	var g := gel(id)
	var n := sv(id)
	return n < g.cost.size() and rutbe() >= g.rank[n] and k.para >= g.cost[n]

func gelistir(id: String) -> bool:
	if not gelisir_mi(id): return false
	k.para -= gel(id).cost[sv(id)]
	k.gel[id] = sv(id) + 1
	olay("upgrade", {})
	cuzdan_degisti.emit()
	return true

func proje_yap(q: Dictionary) -> bool:
	if yapildi(q.id) or rutbe() < q.rank or k.para < q.cost: return false
	k.para -= q.cost
	k.proje[q.id] = true
	olay("upgrade", {})
	cuzdan_degisti.emit()
	return true

func bakim() -> int:
	if acik: return 0
	var s := 0.0
	for i in veri.garaj.size(): s += k.filo[i] * veri.garaj[i][1]
	return roundi(s * .028)


# --- Kadro -------------------------------------------------------------------

func amir_xp(seviye: int) -> int: return 45 * seviye

func amir_mesgul(i: int) -> bool:
	for r in v.satir:
		if r.amir == i and (r.kapali == 0 or r.donus > 0): return true
	return false

func amir_hazir(i: int) -> bool: return k.kadro.has(i) and k.kadro[i].yarali == 0 and not amir_mesgul(i)

func amir_uygun(i: int, r: Dictionary) -> bool:
	if i < 0: return false
	var t: String = veri.sinif[veri.amir[i][1]].kind
	return t == "*" or t == ihbar(r).kind

func amir_gucu(i: int, r: Dictionary) -> float:
	if i < 0 or not k.kadro.has(i): return 0.0
	var q: Dictionary = k.kadro[i]
	var g: float = .07 + .03 * q.sv if amir_uygun(i, r) and veri.amir[i][1] != "intikal" else .02 + .012 * q.sv
	return g * .4 if q.yorgun >= 75 else g

func en_iyi_amir(r: Dictionary) -> int:
	var en := -1
	var puan := .02
	for i in k.kadro:
		if not amir_hazir(i): continue
		var p: float = amir_gucu(i, r) - k.kadro[i].yorgun * .0006
		if p > puan:
			puan = p
			en = i
	return en

func amir_gelis(i: int, xp: float) -> void:
	if not k.kadro.has(i): return
	var q: Dictionary = k.kadro[i]
	q.xp += xp
	while q.sv < 5 and q.xp >= amir_xp(q.sv):
		q.xp -= amir_xp(q.sv)
		q.sv += 1
		haber.emit("%s · %d. seviye" % [veri.amir[i][0], q.sv])
		olay("lead", {"lv": q.sv})

func amir_al(i: int) -> bool:
	var a: Array = veri.amir[i]
	if k.kadro.has(i) or rutbe() < a[2] or k.para < a[3]: return false
	k.para -= a[3]
	k.kadro[i] = _amir(2 if a[2] > 3 else 1)
	olay("hire", {})
	cuzdan_degisti.emit()
	return true

func egitim_fiyati(i: int) -> int: return 90 + k.kadro[i].sv * 70

func amir_egit(i: int) -> bool:
	if not k.kadro.has(i) or k.kadro[i].sv >= 5 or k.para < egitim_fiyati(i): return false
	k.para -= egitim_fiyati(i)
	amir_gelis(i, 30)
	kaydet()
	cuzdan_degisti.emit()
	return true


# --- Görevler ----------------------------------------------------------------

func kampanya_acik(n: int) -> bool: return acik or n == 0 or k.get("kampanya", {}).has(n - 1)
func kampanya_sirada() -> int:
	for n in KAMPANYA.size():
		if not k.get("kampanya", {}).has(n): return n
	return KAMPANYA.size() - 1

## Ödül yalnız ilk başarıda verilir; yıldız sayısı yükselirse kaydedilir.
func kampanya_bitir(n: int, yildiz: int) -> Array:
	if not k.has("kampanya"): k.kampanya = {}
	var odul := [0, 0]
	if not k.kampanya.has(n):
		var kat := 2 if (n + 1) % 5 == 0 else 1
		odul = [(150 + 20 * n) * kat, (15 + n) * kat]
		kazan(odul[0], odul[1], 1)
	k.kampanya[n] = maxi(yildiz, k.kampanya.get(n, 0))
	kaydet()
	return odul

func bolum() -> Dictionary: return veri.hikaye[k.bolum] if k.bolum < veri.hikaye.size() else {}
func adim(i: int) -> int: return k.adim.get(i, 0)
func adimlar_tamam() -> bool:
	var q := bolum()
	if q.is_empty(): return false
	for i in q.steps.size():
		if adim(i) < q.steps[i].n: return false
	return true

func op_sirasi() -> Array:
	var a := []
	for q in veri.hikaye: a.append(q.op)
	return a + SON_OPLAR

func op_acik(i: int) -> bool:
	if acik or k.op.has(i): return true
	for b in veri.hikaye.size():
		if veri.hikaye[b].op == i: return b < k.bolum or (b == k.bolum and adimlar_tamam())
	return k.bolum >= veri.hikaye.size()

func op_odul(i: int) -> Array:
	var s := op_sirasi().find(i)
	return [450 + s * 170, 60 + s * 22]

func _konusarak(d: Dictionary) -> bool: return d.get("ok", false) and d.get("kind") == "fight" and d.get("method") == "calm"

## Hikâye adımlarının koşulları. Anahtar: "bölüm.adım".
func _hikaye_kosulu(b: int, a: int, d: Dictionary) -> bool:
	match "%d.%d" % [b, a]:
		"0.1": return d.local
		"0.2": return _konusarak(d)
		"1.0": return d.ok and d.district == 1
		"1.1": return d.missed == 0
		"2.0": return d.ok and d.kind == "search"
		"2.1": return d.lv >= 2
		"2.2": return d.v >= 65
		"3.0": return d.ok and d.kind == "armed"
		"3.1": return d.local and d.stars == 3
		"4.0": return d.ok and d.major
		"4.1": return d.dead == 0
		"4.2": return d.pairs >= 5
		"5.1": return d.v >= 75
	return true

func _gorev_kosulu(id: String, d: Dictionary) -> bool:
	match id:
		"hizli": return d.waited < 25
		"saha": return d.ok and d.local
		"yildiz": return d.local and d.stars == 3
		"sakin": return _konusarak(d)
		"kacirma": return d.missed == 0
		"gazsiz": return d.gas == 0 and d.guns == 0
		"saglam": return d.local and d.ok and d.injuries == 0
		"kaza": return d.ok and d.kind == "crash"
		"arama": return d.ok and d.kind == "search"
		"yangin": return d.ok and d.kind == "fire"
		"silahli": return d.ok and d.kind == "armed" and d.method == "calm"
		"onlem": return d.ok and d.kind == "guard" and d.kavga == 0
		"paket": return d.ok and d.kind == "bomb"
		"sokak": return d.ok and d.sokak
		"rehine": return d.ok and d.rehine
		"uzman": return d.ok and d.expert
		"seri": return d.ok
		"guven": return d.trust > 0
	return true

func gorev(id: String) -> Dictionary:
	for t in veri.gorev:
		if t.id == id: return t
	return {}

## Tek olay akışı: hikâye, vardiya görevleri ve madalyalar buradan ilerler.
func olay(ev: String, d: Dictionary) -> void:
	if ev == "solve" and d.ok:
		sayac("solved")
		if d.local: sayac("local")
		if d.local and d.stars == 3: sayac("stars3")
		if _konusarak(d): sayac("calm")
		if d.kind in ["search", "armed", "fire", "bomb"]: sayac(d.kind)
		if d.kind == "guard" and d.kavga == 0: sayac("onlem")
		if d.sokak: sayac("sokak")
		if d.rehine: sayac("rehine")
		sayac("saved", d.saved)
	elif ev == "joh":
		sayac("rehine")
		k.sayac["joh"] = k.joh.size()
		k.sayac["joh3"] = k.joh.values().count(3)
	elif ev == "shift":
		sayac("shifts")
		if d.missed == 0: sayac("clean")
	elif ev == "hire": sayac("hired")
	elif ev == "upgrade": sayac("upgrades")
	elif ev == "rank" and d.rank == veri.rutbe.size(): k.sayac["toprank"] = 1
	if k.guven >= 90: k.sayac["trust90"] = 1
	k.sayac["ops"] = maxi(k.sayac.get("ops", 0), k.op.size())
	var q := bolum()
	if not q.is_empty():
		var cift: int = k.filo.filter(func(n): return n >= 2).size()
		var olgu := {ev: d, "trust": {"v": k.guven}, "fleet": {"pairs": cift}}
		for i in q.steps.size():
			var s: Dictionary = q.steps[i]
			var eski := adim(i)
			if eski >= s.n: continue
			var yeni := eski
			if s.has("stat"): yeni = mini(s.n, k.sayac.get(s.stat, 0))
			elif olgu.has(s.ev):
				if _hikaye_kosulu(k.bolum, i, olgu[s.ev]): yeni = eski + 1
				elif s.get("streak", false): yeni = 0
			k.adim[i] = yeni
			if yeni >= s.n:
				haber.emit("Görev tamam · " + s.t)
				if adimlar_tamam(): haber.emit("Bölüm operasyonu açıldı · " + veri.operasyon[q.op].title)
	if v.acik:
		for m in v.gorev:
			var t := gorev(m.id)
			if m.tamam or t.ev != ev: continue
			if _gorev_kosulu(m.id, d): m.n += 1
			elif t.get("streak", false): m.n = 0
			if m.n >= t.n:
				m.tamam = true
				haber.emit("Vardiya görevi tamam · " + t.t)
	for i in veri.madalya.size():
		var m: Array = veri.madalya[i]
		if k.madalya.has(i) or k.sayac.get(m[2], 0) < m[3]: continue
		k.madalya[i] = true
		k.para += m[4]
		haber.emit("Madalya · %s · %s" % [m[0], lira(m[4])])
	kaydet()

func gorev_odulu() -> Array: return [70 + rutbe() * 45, 12 + rutbe() * 4]

func bolum_kapat() -> Dictionary:
	var q := bolum()
	if q.is_empty() or not adimlar_tamam() or not k.op.has(q.op): return {}
	k.bolum += 1
	k.adim = {}
	k.mektup = false
	kazan(q.money, q.xp, 3)
	return q

func _gorev_sec() -> Array:
	var turler := {}
	for r in v.satir: turler[ihbar(r).kind] = turler.get(ihbar(r).kind, 0) + 1
	var havuz: Array = veri.gorev.filter(func(t):
		if t.get("rank", 1) > rutbe() or t.id in k.son_gorev: return false
		if t.id == "kaza" and not turler.has("crash"): return false
		if t.id == "yangin" and not turler.has("fire"): return false
		if t.id == "onlem" and not turler.has("guard"): return false
		if t.id == "paket" and not turler.has("bomb"): return false
		if t.id == "sokak" and not v.satir.any(func(r): return ihbar(r).has("sokak")): return false
		if t.id == "rehine" and not v.satir.any(func(r): return ihbar(r).get("building", false)): return false
		if t.id == "arama" and not turler.has("search"): return false
		if t.id == "silahli" and not turler.has("armed"): return false
		return not (t.id == "sakin" and turler.get("fight", 0) < 2))
	havuz.shuffle()
	var a := []
	k.son_gorev = []
	for t in havuz.slice(0, 3):
		a.append({"id": t.id, "n": 0, "tamam": false})
		k.son_gorev.append(t.id)
	return a


# --- Vardiya: ihbarlar --------------------------------------------------------

func ihbar(r: Dictionary) -> Dictionary: return veri.ihbar[r.id]
func kosul(r: Dictionary) -> Dictionary: return veri.kosul[r.kosul]
func buyuk(q: Dictionary) -> bool: return q.get("major", false)
func kod_no(q: Dictionary) -> int:
	if buyuk(q) or q.get("building", false) or q.kind in ["armed", "bomb"]: return 2
	return 0 if q.kind == "fight" and q.count < 15 or q.kind == "guard" and q.count < 30 else 1

func kademe(q: Dictionary) -> int:
	if q.has("kademe"): return q.kademe
	var t := 1
	for a in q.fleet: t = maxi(t, veri.garaj[a][0])
	if q.get("building", false): t = maxi(t, 5)
	if q.get("scenario") == "capital": t = 6
	if q.get("scenario") == "coast": t = 7
	return maxi(t, 3) if buyuk(q) else t

func sure(r: Dictionary) -> int: return roundi(24 + minf(82, ihbar(r).seconds * .42))
func guc(liste: Array) -> int:
	var s := 0
	for a in liste: s += veri.guc[a]
	return s
func ihtiyac(r: Dictionary) -> int: return roundi(guc(ihbar(r).fleet) * (1.0 + .35 * r.buyudu))
func emir_ister(r: Dictionary) -> bool: return ihbar(r).kind in ["fight", "armed"]
func emirsiz(r: Dictionary) -> bool: return emir_ister(r) and r.yontem in ["", "wait"]
func gitti(r: Dictionary) -> bool: return r.kapali == 0 and not r.birim.is_empty()
func izin_ister(r: Dictionary) -> bool: return gitti(r) and emir_ister(r) and r.yontem == "" and r.gecen >= YOL_SURESI

func yeterli(r: Dictionary, ek: Array = []) -> bool:
	var q := ihbar(r)
	var b: Array = r.birim + ek
	if q.get("hava", false): return b.any(func(x): return x in YANGIN_HAVA)
	if q.has("dag"): return 14 in b      # komandoları askeri helikopter getirir
	if q.has("karayel"): return 34 in b  # kaç zırhlı gideceğine oyuncu karar verir
	if GEREK.has(q.kind) and not b.any(func(a): return a in GEREK[q.kind]): return false
	if q.kind == "search" and r.buyudu == 0 and b.any(func(a): return a in HAVA): return true
	return guc(b) >= ihtiyac(r)

## Filo göreve yetmiyorsa nedeni; yetiyorsa boş.
func eksik(r: Dictionary, f: Array) -> String:
	var q := ihbar(r)
	var b: Array = r.birim + f
	if b.is_empty(): return "Hiç araç seçilmedi."
	if q.has("dag"): return "" if 14 in b else "Askeri helikopter gerekir."
	if q.has("karayel"): return "" if 34 in b else "JÖH zırhlısı gerekir."
	if q.get("hava", false): return "" if b.any(func(x): return x in YANGIN_HAVA) else "Yangın helikopteri ya da uçağı gerekir."
	if GEREK.has(q.kind) and not b.any(func(a): return a in GEREK[q.kind]):
		return {"armed": "PÖH, JÖH ya da zırhlı araç gerekir.", "fire": "İtfaiye aracı gerekir.", "bomb": "Bomba imha aracı gerekir."}[q.kind]
	if not yeterli(r, f): return "Ekip gücü yetmiyor: %d / %d." % [guc(b), ihtiyac(r)]
	return ""

func itfaiye_sayisi() -> int:
	var n := 0
	for a in ITFAIYE: n += k.filo[a]
	return n

## Küçük yangın tek itfaiye aracıyla, büyüğü en az ikiyle gelir.
func yangina_hazir(q: Dictionary) -> bool:
	if q.get("hava", false): return YANGIN_HAVA.any(func(a): return k.filo[a] > 0)
	return q.kind != "fire" or itfaiye_sayisi() >= mini(2, q.fleet.filter(func(a): return a in ITFAIYE).size())

func mesgul(i: int) -> int:
	var n := 0
	for r in v.satir:
		if r.kapali == 0 or r.donus > 0: n += maxi(0, r.birim.count(i) - r.odunc.count(i))
	return n
func bos(i: int) -> int: return maxi(0, kapasite(i) - mesgul(i))

## Olay türüne göre işe en çok yarayan araçlar, önem sırasıyla.
## Yangın helikopteri ve uçağı yalnız yangına gider.
const YANGIN_HAVA := [42, 43, 47]
const TERCIH := {"guard": [36, 22, 0, 32, 28, 6, 11, 33, 4, 7], "bomb": [35, 0, 32, 8, 22, 6], "fight": [22, 0, 32, 7, 10, 11, 4, 6, 18, 37], "fire": [25, 45, 26, 44, 24, 42, 43, 47, 0, 27, 6, 22], "crash": [27, 25, 8, 31, 21, 0, 6, 22, 7, 11],
	"search": [24, 28, 5, 14, 6, 22, 7, 0], "harekat": [13, 34, 12, 46, 14, 16], "armed": [9, 34, 41, 15, 2, 12, 16, 0, 6, 22]}

## Eldeki araçlardan makul filo. Önce önerilen denenir. Boş dizi: çözüm yok.
func filo_kur(r: Dictionary, hepsi := false) -> Array:
	var q := ihbar(r)
	var kalan := []
	for i in veri.garaj.size(): kalan.append(k.filo[i] if hepsi else bos(i))
	if q.get("hava", false):      # zirveye yalnız hava aracı gider
		var hv := []
		for a in q.fleet:
			if kalan[a] > 0:
				kalan[a] -= 1
				hv.append(a)
		return hv
	if q.has("dag"):
		var h := []
		for i in mini(int(kalan[14]), 2): h.append(14)
		return h
	if r.buyudu == 0 and r.birim.is_empty():
		var tam := true
		for a in q.fleet:
			if kalan[a] < q.fleet.count(a): tam = false
		if tam:
			var f: Array = q.fleet.duplicate()
			# Kazaya sağlıkçısız, yangına polissiz gidilmez: boşta varsa öneriye eklenir.
			var ek: Array = {"crash": [[27, 21], ["medic"]], "fire": [[0, 6, 22, 32], ["police", "warden", "gendarme"]]}.get(q.kind, [])
			if not ek.is_empty() and not f.any(func(a): return veri.ekip[a] in ek[1]):
				for a in ek[0]:
					if kalan[a] > 0:
						f.append(a)
						break
			return f
	var tercih: Array = TERCIH.harekat if q.has("harekat") else [14] if q.has("dag") else TERCIH[q.kind]
	var sec := []
	if GEREK.has(q.kind) and not r.birim.any(func(a): return a in GEREK[q.kind]):
		for a in GEREK[q.kind]:
			if kalan[a] > 0:
				kalan[a] -= 1
				sec.append(a)
				break
		if sec.is_empty(): return []
	for a in q.fleet + tercih + veri.sira:
		if a in YANGIN_HAVA and q.kind != "fire": continue
		if a == 47 and 43 in sec: continue      # büyük uçak gidiyorsa küçüğü kendiliğinden eklenmez
		if a in ASKERI_HAVA and not q.has("harekat") or q.has("dag") and a != 14: continue
		while not yeterli(r, sec) and sec.size() < 9 and kalan[a] > 0 and veri.guc[a] > 0:
			kalan[a] -= 1
			sec.append(a)
	if not yeterli(r, sec): return []
	for a in q.fleet:
		if veri.guc[a] == 0 and kalan[a] > 0:
			kalan[a] -= 1
			sec.append(a)
	return sec

## Öneri gönderilirse uzaktan başarı olasılığı.
func ihtimal(r: Dictionary, birim: Array) -> float:
	var x := r.duplicate()
	x.birim = birim
	x.amir = en_iyi_amir(r)
	return basari(x, "calm" if emir_ister(r) else r.yontem)

## Kasadaki parayla alınacak en yararlı araç. -1: öneri yok.
func oneri() -> int:
	for x in ([[25, 1]] if itfaiye_sayisi() == 0 else []) + [[27, 1], [35, 1], [11, 1], [28, 1], [1, 1], [9, 1], [37, 1], [22, 2], [27, 2], [33, 1], [34, 1], [15, 1], [39, 1], [6, 2]]:
		var i: int = x[0]
		if i in veri.sira and k.filo[i] < mini(x[1], filo_siniri(i)) and rutbe() >= veri.garaj[i][0] and k.para >= arac_fiyati(i): return i
	return -1

func destek_fiyati(r: Dictionary) -> int:
	var s := 0.0
	for a in ihbar(r).fleet: s += veri.garaj[a][1]
	return roundi(s * .13 / 10) * 10 + 40

func yeni_satir(id: int) -> Dictionary:
	return {"id": id, "birim": [], "odunc": [], "gecen": 0.0, "kapali": 0, "gelis": 0.0, "bekle": 90.0, "bekle_top": 90.0, "kosul": 0,
		"amir": -1, "buyudu": 0, "dur": 0.0, "donus": 0.0, "yer": 0, "yontem": "", "yildiz": 0, "ceza": 0}

func vardiya_baslat() -> void:
	var n: int = k.vardiya + 1
	var ilk := n == 1
	var ru := rutbe()
	var toplam: int = 5 if ilk else mini(14, 5 + int((n - 1) * .45) + ru / 2)
	var idler := []
	if ilk:
		for ad in ["Pazar yerinde kavga", "Zincirleme kaza", "Çarşıda dükkân yangını" if itfaiye_sayisi() > 0 else "Kayıp çocuklar", "Çarşıda kavga", "Kıyı yolunda kavga"]:
			for i in veri.ihbar.size():
				if veri.ihbar[i].name == ad: idler.append(i)
	else:
		var havuz := []
		for i in veri.ihbar.size():
			if kademe(veri.ihbar[i]) > ru or veri.ihbar[i].has("harekat") and not HAREKAT_ACIK: continue
			var bu := yeni_satir(i)
			# Kendi filosu yetmeyen büyük olay, il merkezinden destek alacak parası varsa yine gelir.
			if (not veri.ihbar[i].has("harekat") or ASKERI.any(func(x): return k.filo[x] > 0)) and (not veri.ihbar[i].has("dag") or k.filo[14] > 0) and yangina_hazir(veri.ihbar[i]) and not filo_kur(bu, true).is_empty() or (buyuk(veri.ihbar[i]) and k.para >= destek_fiyati(bu) * 1.5): havuz.append(i)
		var buyukler := 0
		if n in [2, 3]:   # ikinci vardiya önlem görevini, üçüncü sokak açmayı tanıtır
			for i in havuz:
				if veri.ihbar[i].name == ["Hazırlık maçı çıkışı", "Mahalle yolunda barikat"][n - 2]: idler.append(i)
			for i in idler: havuz.erase(i)
		while idler.size() < toplam and not havuz.is_empty():
			var ag := []
			var s := 0.0
			for i in havuz:
				var q: Dictionary = veri.ihbar[i]
				var w := 1.0 + .55 * kademe(q)
				# oyunun ağırlığı toplumsal olaylarda: kavga, önlem ve sokak açma daha sık gelir
				if q.kind in ["fight", "guard"]: w *= 2.2 if q.has("sokak") or q.count >= 12 or q.kind == "guard" else 1.3
				elif q.get("building", false) or q.has("rehine"): w *= .5
				var es: int = k.son.find(i)
				if es >= 0: w *= .03 if es < 14 else .2
				elif not k.gordu.has(i) and n > 6: w *= 3.0   # hiç oynanmamış görev öne geçer
				# Aynı tür olay art arda gelmez.
				if not idler.is_empty() and veri.ihbar[idler[-1]].kind == q.kind and veri.ihbar[idler[-1]].has("sokak") == q.has("sokak"): w *= .3
				if buyuk(q): w *= .05 if buyukler > 0 or n % 2 == 1 else 1.5
				for o in idler:
					if veri.ihbar[o].kind == q.kind and veri.ihbar[o].district == q.district:
						w *= .45
						break
				ag.append(w)
				s += w
			var x := randf() * s
			var j := 0
			while j < ag.size() - 1 and x > ag[j]:
				x -= ag[j]
				j += 1
			if buyuk(veri.ihbar[havuz[j]]): buyukler += 1
			idler.append(havuz.pop_at(j))
		# Büyük olaylar vardiyanın sonuna kalır.
		idler = idler.filter(func(i): return not buyuk(veri.ihbar[i])) + idler.filter(func(i): return buyuk(veri.ihbar[i]))
	var zor: float = pay_zor() * maxf(.68, 1.0 - n * .012)
	v = {"no": n, "acik": true, "satir": [], "gorev": [], "karar": 0 if ilk else (2 if ru > 2 else 1), "karar_sure": randf_range(32, 56),
		"log": {"bas": k.para, "gelir": 0, "gider": 0, "ceza": 0, "ceza_odenen": 0, "para": 0, "xp": 0, "gaz": 0, "silah": 0, "olu": 0, "yarali": 0, "guven0": k.guven}}
	var an := 0.0
	# Açık sürümde VIP koruma her vardiyanın ilk ihbarıdır: aramadan denenebilsin.
	if acik:
		for i in range(veri.ihbar.size() - 1, -1, -1):
			if veri.ihbar[i].has("konvoy") or veri.ihbar[i].has("miting"):
				idler.erase(i)
				idler.push_front(i)
		for i in range(veri.ihbar.size() - 1, -1, -1):
			if veri.ihbar[i].has("dag") or veri.ihbar[i].has("karayel") or HAREKAT_ACIK and veri.ihbar[i].has("harekat"):
				idler.erase(i)
				idler.push_front(i)
	for j in idler.size():
		var q: Dictionary = veri.ihbar[idler[j]]
		var r := yeni_satir(idler[j])
		r.kosul = 0 if ilk or randf() > .3 else randi_range(1, veri.kosul.size() - 1)
		r.gelis = maxf(an, .01)
		r.bekle = float(roundi(veri.kod[kod_no(q)][2] * (1 + etki("telsiz")) * (1.1 if yapildi("kamera") else 1.0) * zor * kosul(r).get("wait", 1.0) * (1.6 if ilk else 1.0)))
		r.bekle_top = r.bekle
		v.satir.append(r)
		if j == 0: an = 18.0 if ilk else 7.0
		else: an += ((22.0 if ilk else 15.0) + randf() * 13 + (9.0 if buyuk(q) else 0.0)) * maxf(.6, 1 - n * .02)
	k.vardiya = n
	k.son = (idler + k.son).slice(0, 40)
	for i in idler: k.gordu[i] = 1
	for q in k.kadro.values():
		q.yorgun = maxf(0, q.yorgun - 55 - 25 * sv("revir"))
		q.yarali = maxi(0, q.yarali - (2 if yapildi("hastane") else 1))
	v.gorev = _gorev_sec()
	kaydet()
	haber.emit("%d. vardiya başladı. %d ihbar bekleniyor." % [n, idler.size()])

func ekip_gonder(r: Dictionary, birim: Array, amir := -1) -> void:
	if r.kapali != 0: return
	var ilk: bool = r.birim.is_empty()
	r.birim = r.birim + birim
	r.dur = 0.0
	if ilk:
		r.gecen = 0.0
		r.amir = amir if amir >= 0 and amir_hazir(amir) else en_iyi_amir(r)
		if r.amir >= 0: k.kadro[r.amir].yorgun = minf(100, k.kadro[r.amir].yorgun + 22)
		olay("send", {"waited": r.get("beklenen", 0.0)})
	kaydet()
	Ses.siren()
	Ses.saha("ekip_yolda")

func destek_al(r: Dictionary, amir := -1) -> bool:
	var p := destek_fiyati(r)
	if k.para < p or r.kapali != 0 or not r.odunc.is_empty(): return false      # art arda basış ikinci kez ödetmez
	kazan(-p)
	r.odunc = ihbar(r).fleet.duplicate()
	ekip_gonder(r, r.odunc, amir)
	return true

func basari(r: Dictionary, yontem: String) -> float:
	var q := ihbar(r)
	var kalabalik: bool = q.count >= 30
	var p: float = .7 + .26 * (minf(1.7, float(guc(r.birim)) / maxi(1, ihtiyac(r))) - 1) + amir_gucu(r.amir, r) + etki("egitim")
	p -= maxi(0, kademe(q) - rutbe() + 1) * .03 + (.08 if buyuk(q) else 0.0) + (.1 if q.get("building", false) else 0.0)
	if q.kind == "fight": p += ({"calm": -.12, "baton": .03, "plastic": .1, "gas": .15, "gun": .18} if kalabalik else {"calm": .02, "baton": .08, "plastic": .11, "gas": .13, "gun": .18}).get(yontem, 0.0)
	if q.kind == "armed": p += {"calm": -.03, "gun": .09}.get(yontem, 0.0)
	return clampf(p, .15, .97)

func guven_bedeli(r: Dictionary, yontem: String) -> float:
	var q := ihbar(r)
	var kucuk: bool = q.count < 15
	if q.kind == "armed": return 1.5 if yontem == "calm" else 0.0
	if q.kind != "fight": return 0.0
	return {"calm": 1.5, "baton": -2.0 if kucuk else -1.0, "plastic": -5.0 if kucuk else -2.5, "gas": -4.0 if kucuk else -1.5, "gun": -18.0}.get(yontem, 0.0)

func odeme_carpani() -> float: return .7 + .6 * k.guven / 100.0
func tahmini_odul(r: Dictionary) -> float:
	var q := ihbar(r)
	return ODEME[kademe(q)] * (1.4 if buyuk(q) else 1.0) * kosul(r).get("pay", 1.0) * odeme_carpani() * (1 + etki("mali")) * pay_odul()

## Kazada belediyeden itfaiye çağırmanın bedeli ve kendi aracınla sıkışan çıkarmanın ek ödeneği.
func itfaiye_ucreti(q: Dictionary) -> int: return roundi(ODEME[kademe(q)] * .04) * 10
func itfaiye_odenegi(q: Dictionary) -> int: return roundi(ODEME[kademe(q)] * .035) * 10

## sonuc: ok, local, stars, missed, trust(isteğe bağlı), dead, injuries, gas, guns
func kapat(r: Dictionary, s: Dictionary) -> Dictionary:
	if r.kapali != 0: return {}
	var q := ihbar(r)
	var t := kademe(q)
	var m := kosul(r)
	var ok: bool = s.get("ok", false)
	var yerel: bool = s.get("local", false)
	var yildiz: int = s.get("stars", 2)
	var kacti: bool = s.get("missed", false)
	r.kapali = 3 if kacti else (4 if not ok else (2 if yerel else 1))
	r.yildiz = yildiz if ok else 0
	r.donus = 0.0 if r.birim.is_empty() else 13.0 / (1 + etki("garaj"))
	var para := 0.0
	var xp := 5.0
	var guven: float
	if ok:
		para = tahmini_odul(r) * ([0, 1.15, 1.35, 1.6][yildiz] if yerel else 1.0)
		xp = DENEYIM[t] * (1.6 if buyuk(q) else 1.0) * m.get("xp", 1.0) * ([0, 1.1, 1.3, 1.5][yildiz] if yerel else 1.0)
		guven = ([0, .5, 1.5, 2.5][yildiz] if yerel else 1.0) + s.get("trust", guven_bedeli(r, r.yontem))
	else: guven = -([3.0, 4.5, 6.5] if kacti else [3.5, 5.0, 7.0])[kod_no(q)] + s.get("trust", 0.0)
	# Üç yıldızlı görevler art arda geldikçe ödenek artar, en çok yüzde 25.
	if yerel:
		k.temiz_seri = k.get("temiz_seri", 0) + 1 if ok and yildiz == 3 else 0
		para *= 1.0 + seri_payi()
	if s.get("ek", false):
		para *= 1.15
		xp *= 1.15
	para *= 1.0 + s.get("kapi_pay", 0.0)
	if ok: para += s.get("itfaiye_ek", 0)
	var g := kazan(para, xp, guven * m.get("trust", 1.0))
	if r.ceza > 0:      # ceza ödenekten ayrı kesilir; rapor yazılanı ve tahsil edileni ayrı gösterir
		var c := kazan(-r.ceza)
		if v.acik:
			v.log.ceza = v.log.get("ceza", 0) + r.ceza
			v.log.ceza_odenen = v.log.get("ceza_odenen", 0) - c.gercek
		g.para += c.para
	v.log.gaz += s.get("gas", 1 if not yerel and r.yontem == "gas" else 0)
	v.log.silah += s.get("guns", 1 if not yerel and r.yontem == "gun" and q.kind == "fight" else 0)
	v.log.olu += s.get("dead", 0)
	v.log.yarali += s.get("injuries", 0)
	if r.amir >= 0:
		amir_gelis(r.amir, (14 if ok else 6) * (1.4 if amir_uygun(r.amir, r) else 1.0) * (1 + t * .12))
		if not ok and q.kind == "armed" and randf() < .35:
			k.kadro[r.amir].yarali = maxi(1, 3 - sv("revir"))
			haber.emit(veri.amir[r.amir][0] + " yaralandı.")
	var kurtulan := 0
	if ok and q.kind != "fight": kurtulan = _toplam(q.rehine) if q.has("rehine") else ceili(q.count / 2.0) if q.kind == "armed" else q.count
	olay("solve", {"ok": ok, "local": yerel, "stars": yildiz, "kind": q.kind, "method": r.yontem, "district": q.district, "major": buyuk(q), "sokak": q.has("sokak"), "rehine": q.get("building", false),
		"injuries": s.get("injuries", 0), "kavga": s.get("kavga", 0 if randf() < .5 else 1), "expert": r.amir >= 0 and amir_uygun(r.amir, r) and veri.amir[r.amir][1] != "intikal", "saved": kurtulan})
	if not yerel: haber.emit("%s %s · Güven %s" % [q.name, "yanıtsız kaldı" if kacti else ("çözüldü · " + lira(g.para) if ok else "başarısız"), isaret(g.guven)])
	if ok: Ses.para()
	else: Ses.ton(230, 90, .35)
	if k.guven <= 0: _uzaklastir()
	return g

func _toplam(l: Array) -> int:
	var n := 0
	for x in l: for y in x: n += y
	return n

func _uzaklastir() -> void:
	if not v.acik: return
	for r in v.satir:
		if r.kapali == 0: r.kapali = 4
		r.donus = 0.0
	v.acik = false
	k.ceza += 1
	var ceza := roundi(k.para * .25)
	var kayip := roundi((k.xp - veri.rutbe[rutbe() - 1][1]) * .4)
	k.para -= ceza
	k.xp -= kayip
	k.guven = 38.0
	saha_ihbari = null
	kaydet()
	cuzdan_degisti.emit()
	uzaklastirildi.emit(ceza, kayip)

func hiz(r: Dictionary) -> float:
	if not emir_ister(r): return 1.0
	if emirsiz(r): return 0.0
	return {"calm": 1.0, "baton": 1.15}.get(r.yontem, 1.3)

func yol_hizi(r: Dictionary) -> float:
	var h: float = (1 + etki("garaj")) * kosul(r).get("road", 1.0)
	if yapildi("liman") and ihbar(r).district == 1: h *= 1.5
	if r.amir >= 0 and veri.amir[r.amir][1] == "intikal": h *= 1.2 + .06 * k.kadro[r.amir].sv
	return h

func sabir(r: Dictionary) -> float:
	return roundf((55.0 if r.yontem == "wait" else (38.0 if yeterli(r) else 58.0)) * (1 + etki("telsiz") * .6) * pay_zor())

func emir_ver(r: Dictionary, yontem: String) -> void:
	r.yontem = yontem
	r.dur = 0.0
	if yontem == "gun" and ihbar(r).kind == "fight" and not is_same(r, saha_ihbari): r.ceza = 400
	kaydet()

func satirlar() -> Array:
	var oncelik := func(r): return 0 if izin_ister(r) or (gitti(r) and r.gecen >= YOL_SURESI and not yeterli(r)) else (1 if r.birim.is_empty() else 2)
	var a: Array = v.satir.filter(func(r): return r.kapali == 0 and r.gelis <= 0)
	a.sort_custom(func(x, y):
		var p: int = oncelik.call(x)
		var o: int = oncelik.call(y)
		if p != o: return p < o
		return x.bekle < y.bekle if p == 1 else x.yer < y.yer)
	return a

func _gel(r: Dictionary) -> void:
	r.gelis = 0.0
	var d: int = ihbar(r).district
	var dolu := []
	for o in v.satir:
		if not is_same(o, r) and o.kapali == 0 and o.gelis <= 0 and ihbar(o).district == d: dolu.append(o.yer)
	r.yer = randi() % 4
	for i in 4:
		if not i in dolu:
			r.yer = i
			break
	haber.emit("112 · %s · %s" % [ihbar(r).name, veri.kod[kod_no(ihbar(r))][0]])
	Ses.telsiz()
	Ses.saha("merkez_ihbar", 20.0)

func _uzaktan(r: Dictionary, dt: float) -> void:
	if r.gecen < YOL_SURESI:
		r.gecen = minf(YOL_SURESI, r.gecen + dt * yol_hizi(r))
		if r.gecen < YOL_SURESI: return
		if emir_ister(r) and r.yontem == "":
			if sv("kriz") > 0:
				r.yontem = "calm"
				haber.emit("Kriz Masası · %s için sakinleştirme emri verdi." % ihbar(r).name)
			else:
				haber.emit(ihbar(r).name + " · Müdahale izni istiyoruz.")
				Ses.telsiz()
		elif not yeterli(r): haber.emit(ihbar(r).name + " için destek gerekiyor.")
		return
	if yeterli(r) and not emirsiz(r):
		r.dur = 0.0
		r.gecen += dt * hiz(r)
		if r.gecen < sure(r): return
		# İlk vardiyada merkeze bırakılan olay büyümez: oyuncu önce düzeni öğrenir.
		if randf() < basari(r, r.yontem) or k.vardiya == 0: kapat(r, {"ok": true})
		elif r.buyudu > 0: kapat(r, {"ok": false})
		else:
			r.buyudu = 1
			r.gecen = sure(r) * .45
			haber.emit(ihbar(r).name + " büyüdü · Takviye gönder veya kendin git.")
			Ses.ton(420, 210, .4)
		return
	r.dur += dt
	if r.dur < sabir(r): return
	if not yeterli(r) or r.yontem == "wait": kapat(r, {"ok": false})
	else:
		r.yontem = "calm"
		r.dur = 0.0
		kazan(0, 0, -1.5)
		haber.emit(ihbar(r).name + " · Yanıt gelmedi, ekip kendi kararıyla girdi.")

## Ana ekran, şehir haritası açıkken tam hızda, oyuncu sahadayken yavaş çağırır.
func vardiya_adimi(dt: float, masada: bool) -> void:
	if not v.acik: return
	for r in v.satir:
		if r.donus > 0: r.donus = maxf(0, r.donus - dt)
		if r.kapali != 0: continue
		if r.gelis > 0:
			r.gelis -= dt
			if r.gelis <= 0: _gel(r)
			continue
		if is_same(r, saha_ihbari): continue
		if r.birim.is_empty():
			if not masada and r.bekle > 25 and r.bekle - dt <= 25: haber.emit("%s bekliyor · Şehir’e bas, ekip gönder." % ihbar(r).name)
			r.bekle -= dt
			r.beklenen = r.get("beklenen", 0.0) + dt      # süre bonusundan bağımsız, gerçek bekleme
			if sv("kriz") > 1 and r.bekle < r.bekle_top * .35 and kod_no(ihbar(r)) < 2:
				var f := filo_kur(r)
				if not f.is_empty():
					ekip_gonder(r, f)
					haber.emit("Kriz Masası · %s için ekip çıkardı." % ihbar(r).name)
					continue
			if r.bekle <= 0: kapat(r, {"ok": false, "missed": true})
		else: _uzaktan(r, dt)
		if not v.acik: return
	_kayit_bekle += dt
	if _kayit_bekle > 3:
		_kayit_bekle = 0
		kaydet()
	if not masada: return
	if v.karar > 0:
		v.karar_sure -= dt
		if v.karar_sure <= 0:
			v.karar -= 1
			v.karar_sure = randf_range(70, 100)
			_karar_sec()
	if saha_ihbari == null and v.satir.all(func(r): return r.kapali != 0): vardiya_kapat()

func _karar_sec() -> void:
	var a := range(veri.karar.size()).filter(func(i): return not i in k.karar)
	if a.is_empty():
		k.karar = []
		a = range(veri.karar.size())
	var i: int = a.pick_random()
	k.karar.append(i)
	karar_geldi.emit(veri.karar[i])

func karar_uygula(secenek: Array) -> String:
	var e: Dictionary = secenek[1]
	var son: String = secenek[2]
	if e.has("chance"):
		var iyi: bool = randf() < e.chance
		e = e.win if iyi else e.lose
		son = ("İşe yaradı. " if iyi else "Ters tepti. ") + karar_ozeti(e)
	kazan(e.get("money", 0), e.get("xp", 0), e.get("trust", 0))
	if e.has("rest"):
		for q in k.kadro.values(): q.yorgun = maxf(0, q.yorgun - e.rest)
	var fark: float = e.get("wait", 0) - e.get("delay", 0)
	for r in v.satir:
		if r.kapali != 0 or not r.birim.is_empty(): continue
		if e.has("road") and r.kosul == 2: r.kosul = 0
		# Süre etkisi yalnız süre kararlarında ve yalnız gelmiş ihbarlarda işler.
		if fark == 0 or r.gelis > 0: continue
		r.bekle = maxf(minf(r.bekle, 12.0), r.bekle + fark)
		r.bekle_top = maxf(r.bekle_top, r.bekle)      # zaman göstergesi taşmaz
	return son

func karar_ozeti(e: Dictionary) -> String:
	var a := PackedStringArray()
	if e.has("money"): a.append(("+" if e.money > 0 else "") + lira(e.money))
	if e.has("trust"): a.append("Güven " + isaret(e.trust))
	if e.has("xp"): a.append("+%d deneyim" % e.xp)
	if e.has("rest"): a.append("Amirler dinlenir")
	if e.has("wait"): a.append(isaret(e.wait) + " sn yanıt süresi")
	if e.has("delay"): a.append("İhbarlar %d sn kaybeder" % e.delay)
	if e.has("road"): a.append("Hızlı intikal")
	if e.has("chance"): a.append("Şansa bağlı · %%%d" % roundi(e.chance * 100))
	return "Etkisiz" if a.is_empty() else " · ".join(a)

func vardiya_kapat() -> void:
	if not v.acik: return
	var L: Dictionary = v.log
	var n: int = v.satir.size()
	var cozulen: int = v.satir.filter(func(r): return r.kapali in [1, 2]).size()
	var kacan: int = v.satir.filter(func(r): return r.kapali == 3).size()
	var oran := float(cozulen) / n
	var taban := roundi((90 + rutbe() * 60) * oran * odeme_carpani())
	var maas := 0
	for q in k.kadro.values(): maas += 12 + q.sv * 8
	var bk := bakim()
	# Güven, ilgilenilmezse yavaşça ortalamaya döner.
	if not yapildi("genclik") and k.guven > 55: k.guven = snappedf(k.guven - (k.guven - 55) * .07, .1)
	var fark: float = k.guven - L.guven0
	olay("shift", {"missed": kacan, "gas": L.gaz, "guns": L.silah, "dead": L.olu, "trust": fark})
	var biten: int = v.gorev.filter(func(m): return m.tamam).size()
	var odul := gorev_odulu()
	var harf := "A" if oran == 1.0 and fark >= 0 else ("B" if oran >= .8 else ("C" if oran >= .6 else "D"))
	var prim := roundi(taban * .6) if harf == "A" else 0
	var once: int = k.para
	var gelir: int = L.get("gelir", maxi(0, L.para))
	var gider: int = L.get("gider", maxi(0, -L.para))
	var ceza_odenen: int = L.get("ceza_odenen", 0)
	var bas: int = L.get("bas", once - gelir + gider)
	# Önce gelir, sonra gider: kasa yetmezse ne kadarının ödendiği belli olur.
	var a := kazan(taban + prim + biten * odul[0], 15 + rutbe() * 5 * oran + biten * odul[1])
	var b := kazan(-(maas + bk))
	v.acik = false
	kaydet()
	vardiya_bitti.emit({"no": v.no, "harf": harf, "cozulen": cozulen, "toplam": n, "kacan": kacan, "basarisiz": n - cozulen - kacan,
		"olaylar": gelir, "harcama": gider - ceza_odenen, "ceza": L.get("ceza", 0), "ceza_odenen": ceza_odenen, "alim": once - (bas + gelir - gider),
		"odenen": -b.gercek, "diger": k.para - (once + a.gercek + b.gercek), "bas": bas, "son": k.para,
		"taban": taban, "prim": prim, "gorev": v.gorev, "gorev_para": odul[0], "maas": maas, "bakim": bk, "g0": L.guven0, "g1": k.guven})

## Rehine kurtarma seferi: görevler sırayla açılır, vardiya dışında oynanır.
func joh_sirasi() -> Array: return range(veri.ihbar.size()).filter(func(i): return veri.ihbar[i].has("dagilim"))
func joh_acik(i: int) -> bool:
	var l := joh_sirasi()
	var n := l.find(i)
	return acik or n == 0 or k.joh.has(i) or k.joh.has(l[n - 1])
func joh_odul(i: int) -> Array:
	var n := joh_sirasi().find(i)
	return [320 + n * 110, 40 + n * 16]
func joh_bitir(i: int, s: Dictionary) -> Dictionary:
	if not s.ok: return kazan(0, 0, -1.5)
	var ilk: bool = not k.joh.has(i)
	var eski: int = k.joh.get(i, 0)
	k.joh[i] = maxi(eski, s.stars)
	var p := joh_odul(i)
	var f: float = 1 + .15 * (s.stars - 1) if ilk else .2 + .2 * maxi(0, s.stars - eski)
	var g := kazan(p[0] * f, p[1] * f, (3 if ilk else .5) - s.rehine * .8)
	olay("joh", {"i": i})
	return g

## Operasyon sonucu. Dönen değer ekranda gösterilir.
func op_bitir(i: int, ok: bool, yildiz: int, olu: int) -> Dictionary:
	if not ok: return kazan(0, 0, -2)
	var ilk: bool = not k.op.has(i)
	var eski: int = k.op.get(i, 0)
	k.op[i] = maxi(eski, yildiz)
	var p := op_odul(i)
	var f := 1 + .15 * (yildiz - 1) if ilk else .2 + .2 * maxi(0, yildiz - eski)
	var g := kazan(p[0] * f, p[1] * f, (4 if ilk else 1) - minf(30, olu * 4))
	olay("op", {"i": i})
	return g
