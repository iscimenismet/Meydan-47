class_name Gelisme
extends RefCounted
## Her oynayışta değişen olaylar: görev ortasında çıkan gelişme ve isteğe bağlı ek hedef.
## Son çıkanlar kayda yazılır, aynı gelişme arka arkaya gelmez.

## ad, etiket, süre, gereken görevli, gereken saniye, türler, güven ödülü, güven cezası, çıkış, başarı, başarısızlık
const LISTE := {
	"basin": ["Basın ekibi", "Basın", 0.0, 0, 0.0, ["fight", "street", "guard"], 3.0, 3.0, "Basın ekibi geldi, canlı yayındasın. Bundan sonra gaz, cop ve plastik mermi güveni düşürür.", "Canlı yayında zor kullanılmadı.", "Zor kullanımı canlı yayına girdi."],
	"kundak": ["Araç kundaklama", "Aracı yakacaklar", 26.0, 2, 1.5, ["fight", "guard", "street"], 1.0, 2.0, "Bir grup park hâlindeki aracı yakmaya gidiyor. İki görevli yetişsin.", "Kundakçılar kaçtı, araç kurtuldu.", "Araç ateşe verildi. Kalabalık cesaretlendi."],
	"cocuk": ["Kayıp çocuk", "Kayıp çocuk", 34.0, 1, 3.0, ["fight", "guard", "street"], 2.0, 1.5, "Kalabalığın kıyısında ailesini kaybetmiş bir çocuk var. Bir ekip al onu.", "Çocuk güvende, ailesine teslim edildi.", "Çocuğu bir esnaf içeri aldı. Aile tepkili."],
	"bayilan": ["Bayılan gösterici", "Bayıldı", 40.0, 1, 5.0, ["fight", "street"], 2.0, 2.5, "Bir gösterici bayıldı. Yanına görevli gönder, ambulans çağırırsan daha hızlı olur.", "Bayılan kişi kendine geldi. Ortam yumuşadı.", "Bayılan kişiye geç kalındı. Kalabalık öfkeli."],
	"yagma": ["Dükkân yağması", "Yağma", 30.0, 2, 1.0, ["fight", "guard"], 1.5, 2.0, "Karışıklıktan yararlananlar dükkâna giriyor. İki görevli yeter.", "Yağmacılar suçüstü yakalandı.", "Dükkân boşaltıldı, faillerin yarısı kaçtı."],
	"karsit": ["Karşıt grup", "Karşıt grup", 22.0, 4, 2.0, ["fight"], 1.0, 0.5, "Karşıt bir grup meydana yürüyor. Dört görevliyle ya da bariyerle önünü kes.", "Karşıt grup geri döndü.", "Karşıt grup kavgaya karıştı."],
	"merak": ["Meraklı kalabalık", "Meraklılar", 30.0, 2, 3.0, ["crash", "fire", "bomb"], 1.0, 1.5, "Meraklılar olay yerine doluşuyor. İki görevli çevreyi açsın.", "Çevre açıldı, ekipler rahat çalışıyor.", "Meraklılar ekiplerin önünü kapattı."],
	"ikinci": ["İkinci yer", "", 0.0, 0, 0.0, ["search", "crash"], 0.0, 0.0, "Merkeze yeni bilgi geldi: listede olmayan bir kişi daha var.", "", ""],
}
## Ek hedefler: yazı, türler
const EK := {
	"gazsiz": ["Gaz kullanmadan bitir", ["fight", "guard", "street"]],
	"copsuz": ["Cop ve plastik mermi kullanma", ["fight", "guard"]],
	"gozalti": ["%d kişiyi gözaltına al", ["fight", "street"]],
	"elebasi": ["Elebaşını gözaltına al", ["fight", "street"]],
	"takviyesiz": ["Takviye çağırma", ["fight", "armed", "fire", "crash", "guard", "street"]],
	"hizli": ["%d saniyede bitir", ["fight", "armed", "fire", "crash", "search", "bomb", "street"]],
	"tahliye": ["Dışarı çıkan misafirleri karşıla", ["bina"]],
	"kacansiz": ["Kimse kaçmasın", ["bina"]],
	"cevre": ["Girmeden önce dört yanı tut", ["bina"]]}

var s                        # Saha
var bekleyen := []           # [saat, kimlik]
var aktif := []
var biten := []              # [kimlik, başarı]
var ek := ""
var ek_sayi := 0
var guven := 0.0
var _dekor := {}

func _init(saha) -> void: s = saha

static func _sec(aday: Array, son: Array) -> String:
	var l := aday.filter(func(x): return not x in son)
	if l.is_empty(): l = aday
	return "" if l.is_empty() else l.pick_random()

func kur() -> void:
	if s.satir == null: return
	var son: Array = Oyun.k.get("gelisme_son", [])
	var n: int = s.q.get("count", 1)
	var aday := LISTE.keys().filter(func(x): return s.tur in LISTE[x][5] and (x != "karsit" or s.noktalar.size() == 1) and (x != "kundak" or n >= 5) and (x != "yagma" or s.q.district != 2) and not (x == "merak" and s.q.get("orman", false)))
	var kac := 0 if aday.is_empty() else (2 if n >= 24 and s.tur in ["fight", "guard", "street"] else 1)
	for i in kac:
		var g := _sec(aday, son)
		if g == "": break
		aday.erase(g)
		son.push_front(g)
		bekleyen.append([(9.0 if s.tur != "guard" else 20.0) + i * 24 + randf() * 12, g])
	var ea := EK.keys().filter(func(x): return s.tur in EK[x][1])
	if s.lider_say() == 0: ea.erase("elebasi")
	if s.kusatma == null: for x in ["tahliye", "kacansiz", "cevre"]: ea.erase(x)
	if not ea.is_empty():
		ek = _sec(ea, son)
		son.push_front(ek)
		ek_sayi = clampi(roundi(n * .15), 2, 12) if ek == "gozalti" else int(s.hedef * .85 / 5) * 5
	Oyun.k.gelisme_son = son.slice(0, 7)

func ek_yazi() -> String:
	if ek == "": return ""
	var t: String = EK[ek][0]
	return t % ek_sayi if "%d" in t else t

## 1 tamam, 0 sürüyor, -1 kaçtı
func ek_durum() -> int:
	match ek:
		"gazsiz": return -1 if s.gaz_say > 0 else 0
		"copsuz": return -1 if s.cop_say > 0 or s.plastik_say > 0 else 0
		"gozalti": return 1 if s.gozalti.alinan >= ek_sayi else 0
		"elebasi": return 1 if s.elebasi_al > 0 else (-1 if s.lider_say() == 0 else 0)
		"takviyesiz": return -1 if s.takviye > 0 else 0
		"hizli": return -1 if s.saat - s._bit > ek_sayi else 0
		"tahliye": return -1 if s.kusatma.tahliye_kacan > 0 or not s.kusatma.dis and s.kusatma.tahliye == 0 else (1 if not s.kusatma.dis else 0)
		"kacansiz": return -1 if s.kusatma.kacan_say > 0 else 0
		"cevre": return 1 if s.kusatma.tamdi else (0 if s.kusatma.dis else -1)
	return 0

func sonuc() -> bool: return ek != "" and (ek_durum() == 1 or ek_durum() == 0 and ek in ["gazsiz", "copsuz", "takviyesiz", "hizli", "kacansiz"])

# --- Akış --------------------------------------------------------------------

func _yer(g: String) -> Vector2:
	var yan := 1.0 if randf() < .5 else -1.0
	if s.sokak != null:
		var h: float = s.sokak.hat
		match g:
			"kundak": return Vector2(yan * 4.6, h + 17)
			"basin": return Vector2(yan * 8.6, h + 7)
		return Vector2(yan * 4.8, h + 11)
	var m: Vector2 = s.noktalar[0].p if not s.noktalar.is_empty() else s._merkez
	match g:
		"kundak": return Vector2(yan * 20, 1.5 if s.tur != "guard" else 8.0)
		"basin": return Vector2(m.x + yan * 13, m.y + 7) if s.noktalar.size() == 1 else m + Vector2(yan * 5, 9)
		"yagma": return Vector2(yan * 15.0, -21.2)
		"karsit": return Vector2(yan * 21, 0)
		"merak": return m + Vector2(yan * 8, 5)
	return m + Vector2(yan * 7.5, 3.5)

func adim(dt: float) -> void:
	for b in bekleyen.duplicate():
		if s.saat < b[0]: continue
		if s.tur == "guard" and s.kisiler.size() < 3 and not b[1] in ["cocuk", "basin", "ikinci"]:
			b[0] = s.saat + 5.0      # kalabalık gelmeden olay çıkmaz
			continue
		if s.tur in ["fight", "street"] and s.kisiler.size() < 3 or s._bit > 0:
			bekleyen.erase(b)
			continue
		bekleyen.erase(b)
		_basla(b[1])
	for a in aktif.duplicate():
		_yurut(a, dt)
	for a in biten: for k in a[2]: if not k.yol.is_empty(): s._yuru(k, k.hiz, dt)

func _basla(g: String) -> void:
	var L: Array = LISTE[g]
	s.soyle(L[8] if L[3] == 0 or s.tur == "bina" or not s.cevresiz() else L[1] + " geldi. Telsiz’den ekip iste, çevreyi açsın.", 6)
	Ses.telsiz()
	if g == "ikinci":
		var x: Dictionary = s._isaret(s._merkez + Vector2(4.4, 1.0) if s.tur == "crash" else (Vector2(30, -62) if s._alp else Vector2(-31.75, 18)))
		# Aramada ikinci yer de bir arama alanıdır: yeri bilinmez.
		if s.tarama != null: s.tarama.ekle(x.p, 2)
		else: s.isaretler.append(x)
		s.limit += 30 if s.tarama == null else 50
		s.hedef += 18 if s.tarama == null else 30
		biten.append([g, true, []])
		return
	var a := {"id": g, "p": _yer(g), "sn": L[2], "il": 0.0, "kisi": [], "gaz0": s.gaz_say, "cop0": s.cop_say + s.plastik_say}
	var kac: int = {"basin": 3, "kundak": 4, "cocuk": 1, "bayilan": 1, "yagma": 5, "karsit": clampi(s.toplam / 5, 4, 10), "merak": 7}[g]
	for i in kac:
		var bas: Vector2 = a.p + Vector2((i % 3 - 1) * .9, (i / 3) * .9)
		var dis := Vector2(signf(a.p.x + .01) * (16 if s.sokak == null else 3), 5 if s.sokak == null else 16)
		if g in ["cocuk", "bayilan"]: dis = Vector2.ZERO
		if g == "karsit": dis = Vector2(signf(a.p.x) * 26, 0)
		var k := {"p": bas + dis, "yol": [bas] if dis != Vector2.ZERO else [], "yon": 0.0, "no": randi() % 1000, "hiz": 3.2 if g != "karsit" else 1.7, "hareket": false}
		if g == "cocuk": k.ol = .72
		a.kisi.append(k)
	if g == "kundak":
		a.dugum = s._arac_dekor([93, 94, 95][randi() % 3], a.p + Vector2(0, -2.2 if s.sokak == null else 0), PI / 2 if s.sokak == null else 0.0)
	aktif.append(a)

func _yurut(a: Dictionary, dt: float) -> void:
	var L: Array = LISTE[a.id]
	for k in a.kisi: if not k.yol.is_empty(): s._yuru(k, k.hiz, dt)
	if a.id == "basin": return
	a.sn -= dt
	var yakin: int = s.herkes().filter(func(x): return x[0].p.distance_to(a.p) < 5.6).size()
	if a.id == "karsit": yakin += 4 * s.duvarlar.filter(func(d): return d.can > 0 and d.p.distance_to(a.p) < 8).size()
	if a.id == "bayilan" and s.ambulans != null: a.il += dt * .6
	if yakin >= L[3]: a.il += dt
	if a.il >= L[4]: return _bitir(a, true)
	if a.sn <= 0: _bitir(a, false)

func _bitir(a: Dictionary, ok: bool) -> void:
	aktif.erase(a)
	var L: Array = LISTE[a.id]
	guven += L[6] if ok else -L[7]
	s.soyle(L[9] if ok else L[10], 5)
	Ses.telsiz()
	var kalan := []
	match a.id:
		"kundak":
			if not ok:
				s._efekt.append({"tur": "ates", "p": s._dugum_yer(a.dugum), "t": 0.0, "sn": 60.0, "buyuk": true})
				if s.gerginlik >= 0: s.gerginlik = minf(95, s.gerginlik + 10)
		"bayilan": if s.gerginlik >= 0: s.gerginlik = clampf(s.gerginlik + (-10 if ok else 12), 0, 95)
		"yagma":
			if ok:
				for k in a.kisi:
					var x: Dictionary = s._kisi(k.p, 1.0, 0)
					s.kisiler.erase(x)
					x.no = k.no
					s.sahne_gozalti(x)
				a.kisi = []
		"karsit":
			if not ok:
				for k in a.kisi:
					var x: Dictionary = s._kisi(k.p, 26.0, 0)
					x.no = k.no
					x.ev = s.noktalar[0].p + Vector2(randf_range(-4, 4), randf_range(-3, 3))
					x.gel = true
				s.toplam += a.kisi.size()
				s.gerginlik = minf(95, s.gerginlik + 8)
				a.kisi = []
	for k in a.kisi:
		k.hiz = 4.4 if a.id in ["kundak", "yagma", "karsit"] else 1.8
		k.yol = [k.p + Vector2(signf(k.p.x + .01) * 26, 9 if s.sokak == null else 30)]
		if a.id == "cocuk" and ok: k.yol = [Vector2(k.p.x * .6, k.p.y + 12)]
		kalan.append(k)
	biten.append([a.id, ok, kalan])

## Görev biterken basın gibi süresiz gelişmeler hesaplanır.
func kapat() -> void:
	for a in aktif:
		if a.id != "basin": continue
		var ok: bool = s.gaz_say == a.gaz0 and s.cop_say + s.plastik_say == a.cop0
		guven += LISTE.basin[6] if ok else -LISTE.basin[7]
		biten.append(["basin", ok, []])
	aktif = aktif.filter(func(a): return a.id != "basin")

## Etiket için: [yer, yazı, renk, ilerleme]
func etiketler() -> Array:
	var y := []
	for a in aktif:
		var L: Array = LISTE[a.id]
		y.append([a.p, L[1] if L[2] == 0 else "%s · %d sn" % [L[1], ceili(a.sn)], Color("5a34b0") if a.id == "basin" else Color("c2410c"), a.il / L[4] if L[4] > 0 else 0.0])
	return y

func ciz() -> void:
	var t: float = s._zaman
	for a in aktif:
		for k in a.kisi:
			var x := [Modeller.YURU, 0.0, ""]
			if k.yol.is_empty():
				match a.id:
					"basin": x = [Modeller.CEK, t + k.no, ""]
					"kundak", "yagma": x = [Modeller.YUMRUK if k.no % 2 else Modeller.TEDAVI, t * 5 + k.no, "mesale" if a.id == "kundak" and k.no % 2 else ""]
					"bayilan": x = [Modeller.YATIS, 0.0, ""]
					"karsit": x = [Modeller.YUMRUK, t * 5 + k.no, "sopa" if k.no % 3 == 0 else ""]
					"cocuk": x = [Modeller.YUMRUK if fposmod(t, 5) < 2 else Modeller.GOZ, t * 3, ""]
					_: x = [Modeller.CEK if k.no % 2 else Modeller.DUR, t + k.no, ""]
				if a.id in ["basin", "merak", "karsit"]: k.yon = s._yone(s._merkez - k.p) if s.sokak == null else 0.0
			s._halk(k, k.p, k.yon, 0, x, s._sivil(k.no))
	for b in biten: for k in b[2]: if not k.yol.is_empty(): s._halk(k, k.p, k.yon, 0, [Modeller.YURU, 0.0, ""], s._sivil(k.no))
