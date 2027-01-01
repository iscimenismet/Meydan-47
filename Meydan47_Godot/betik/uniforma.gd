class_name Uniforma
## Birim üniformaları. Her birim kendi ağını alır: kıyafet, koruyucu, başlık ve taşıyabildiği eşyalar.
## Kişi farkı (topuz, gözlük, sakal, kısa kol) ağda takılı durur, görünürlüğünü INSTANCE_CUSTOM.z belirler.

const SIYAH := Color("11171f")
const KOYU := Color("1b2430")
const METAL := Color("8793a0")
const FOSFOR := Color("e9f3a0")
const GUMUS := Color("dfe6ee")

## gömlek, pantolon, başlık, eşya, parçalar, vurgu rengi, sırt yazısı, kamuflaj tonları
const BIRIM := {
	"police": ["33456b", "26324c", "kep", "", ["yelek", "kemer", "telsiz"], "24344f", "POLİS", []],
	"shield": ["2c4474", "212e47", "cevik", "kalkan", ["zirh", "kemer", "maske"], "27344a", "ÇEVİK", []],
	"rapid": ["2f66c4", "22314d", "cevik_acik", "kalkan", ["zirh", "kemer"], "46576d", "POLİS", []],
	"crisis": ["17837a", "1c2a36", "cevik", "kalkan", ["zirh", "kemer", "fosforkol"], "21343f", "KRİZ", []],
	"special": ["606b7b", "566070", "taktik", "tufek", ["plaka", "dizlik", "kilif", "kar", "kargo", "ozel"], "39424f", "PÖH", ["606b7b", "454f5d", "7b8692", "363f4b"]],
	"yunus": ["c9302c", "14181f", "motor", "", ["motor", "bot"], "f4f7fb", "YUNUS", []],
	"traffic": ["cfe0f2", "18253f", "kasket_beyaz", "isaret", ["fosfor", "kemer_beyaz", "bot"], "d6ec2f", "TRAFİK", []],
	"liaison": ["eef3f8", "31425a", "kulaklik", "megafon", ["yelek", "kravat"], "10a08f", "İLETİŞİM", []],
	"soldier": ["66793a", "5c6d35", "mig", "tufek", ["plaka", "dizlik", "canta", "kilif", "kargo"], "4c5a2c", "", ["66793a", "4a5a2b", "7f8a50", "3b4524"]],
	"komando": ["6d6a45", "5f5c3b", "mig", "tufek", ["plaka", "dizlik", "canta", "kilif", "kar_kum", "kargo"], "3f4527", "KOMANDO", ["7a744c", "46512f", "98895f", "333a24"]],
	"gas": ["2c3a34", "20282a", "gazmaske", "gazatar", ["zirh", "kemer", "tup"], "3d5a4a", "GAZ", []],
	"responder": ["39424e", "242c37", "cevik_acik", "gazatar", ["plaka", "dizlik", "kilif"], "4b5460", "MÜDAHALE", []],
	"medic": ["f2f5f8", "1c2c4c", "saglik", "canta", ["saglik", "stetoskop"], "d62f3c", "112", []],
	"warden": ["94703f", "2f2a26", "kep_kahve", "", ["ceket", "palaska", "kemer", "fosforkol"], "6d5230", "BEKÇİ", []],
	"rescue": ["ef6a24", "2a323c", "baret", "", ["kosum", "canta", "dizlik"], "20272f", "ARAMA", []],
	"gendarme": ["66753f", "5d6b39", "jbere", "", ["yelek", "kemer", "kargo", "telsiz", "dizlik", "ozel"], "3f4a2b", "JANDARMA", ["66753f", "46532c", "85895a", "37402a"]],
	"jasayis": ["66753f", "5d6b39", "jcevik", "kalkan", ["zirh", "kemer", "kargo"], "38432a", "JANDARMA", ["66753f", "46532c", "85895a", "37402a"]],
	"joh": ["837d58", "787350", "taktik_kum", "tufek", ["plaka", "dizlik", "canta", "kilif", "kar_kum", "kargo", "ozel"], "565336", "JÖH", ["837d58", "5c6140", "9c9068", "4a4a32"]],
	"joak": ["454c56", "3d444e", "taktik_siyah", "tufek", ["plaka", "dizlik", "kilif", "kar", "kargo", "ozel"], "333a43", "JÖAK", []],
	"eod": ["5f6b45", "56613f", "eod", "canta", ["bomba"], "46512f", "BOMBA", []],
	"koruma": ["171b22", "14171d", "kisa", "tabanca", ["koruma"], "0b0d11", "", []],
	"civil": ["6b4a33", "2f4a78", "kisa", "", ["sivil", "telsiz"], "f0f3f6", "POLİS", []],
	"chief": ["1a2a4c", "16213a", "sef", "", ["ceket", "kravat", "apolet", "madalya"], "ffd257", "", []],
	"fire": ["b8862f", "a87a2a", "itfaiye", "hortum", ["itfaiye", "bot", "tup_sari"], "f2ef6a", "İTFAİYE", []],
	"k9": ["35557c", "2b3440", "kep", "", ["yelek", "kemer", "bilek"], "4b5a34", "K-9", []]}

## Öncüsü balistik kalkan taşıyan birimler.
const BALISTIK := ["special", "joh", "joak", "soldier", "komando"]
const UZUN_SILAH := ["special", "soldier", "komando", "joh", "joak", "gendarme", "jasayis", "shield", "rapid", "responder"]     # tüfek taşıyan birimler

## Sırtta ve araçta kısa adın altına yazılan tam ad.
const TAM := {"special": "POLİS ÖZEL HAREKAT", "joh": "JANDARMA ÖZEL HAREKAT", "joak": "JANDARMA ÖZEL ASAYİŞ"}

## Teçhizat değiştirebilen birimler ve seçenekleri.
const DONANIMLI := ["shield", "rapid", "crisis", "jasayis", "gas", "responder"]

const HARF := {"P": "75744", "O": "75557", "L": "44447", "İ": "20222", "I": "22222", "S": "74717", "Ç": "74472", "E": "74647", "V": "55552", "K": "55655", "4": "55711", "7": "71222", "R": "75655", "Z": "71247", "Ö": "50757", "Y": "55222", "U": "55557", "N": "65555", "T": "72222",
	"A": "75755", "F": "74644", "G": "74557", "M": "57755", "Ü": "50557", "D": "65556", "H": "55755", "B": "65656", "J": "11157", "1": "26222", "2": "71747", "-": "00700", "9": "75717", "Ş": "74717"}

static var _b
static var _kamu: Array = []
static var _tohum := 0

static func _r(renk: Color) -> Color:
	if _kamu.is_empty(): return renk
	_tohum = (_tohum * 1103515245 + 12345) & 0x7fffffff
	return Color(_kamu[(_tohum >> 8) % _kamu.size()])

static func _yazi(t: String, y: float, z: float, en: float, yuk: float, renk: Color, parca := 0) -> void:
	var sut := t.length() * 4 - 1
	var px := minf(en / sut, yuk / 5.0 * .8)
	var py := yuk / 5.0
	var s := signf(z)
	var x0 := -sut * px * .5
	for i in t.length():
		var h: String = HARF.get(t[i], "00000")
		for j in 5:
			var bit := int(h[j])
			var k := 0
			while k < 3:
				if not (bit >> (2 - k)) & 1:
					k += 1
					continue
				var e := k
				while e < 3 and (bit >> (2 - e)) & 1: e += 1
				var xa := (x0 + (i * 4 + k) * px) * s
				var xb := (x0 + (i * 4 + e) * px) * s
				var ya := y + yuk * .5 - j * py
				_b.dort(Vector3(xa, ya, z), Vector3(xb, ya, z), Vector3(xb, ya - py, z), Vector3(xa, ya - py, z), renk, parca, 0, 0)
				k = e

static func ag(tip: String, sade := false) -> ArrayMesh:
	var u: Array = BIRIM[tip]
	_b = Modeller.Bebek.new()
	_b.sade = sade
	var b = _b
	_kamu = u[7]
	_tohum = tip.hash() & 0xffff
	var g := Color(u[0])
	var pn := Color(u[1])
	var vr := Color(u[5])
	var par: Array = u[4]
	var bomba: bool = "bomba" in par
	var sis := 1.22 if bomba else 1.0
	var bot := SIYAH if not tip in ["joh"] else Color("5c4a30")
	var bant := func(c0: Vector3, h: float, r: Vector2, renk: Color, p: int, n := 8): b.boru(c0, c0 + Vector3(0, h, 0), r, r, renk, p, 0, 0, n)
	for s in [-1, 1]:
		var L: int = 1 if s < 0 else 2
		var D: int = 8 if s < 0 else 9
		var K: int = 3 if s < 0 else 4
		var E: int = 6 if s < 0 else 7
		# bacak: kamuflaj parçaları için iki bölüm
		b.boru(Vector3(s * .14, .33, 0), Vector3(s * .133, .52, 0), Vector2(.095, .105) * sis, Vector2(.112, .124) * sis, _r(pn), L)
		b.boru(Vector3(s * .133, .52, 0), Vector3(s * .125, .7, 0), Vector2(.112, .124) * sis, Vector2(.125, .14) * sis, _r(pn), L)
		b.boru(Vector3(s * .14, .08, 0), Vector3(s * .14, .37, 0), Vector2(.075, .085) * sis, Vector2(.095, .105) * sis, _r(pn), D)
		b.kutu(Vector3(s * .14, .07, -.045), Vector3(.165, .1, .31), bot, D)
		b.kutu(Vector3(s * .14, .06, -.17), Vector3(.17, .07, .1), bot.lightened(.13), D)
		b.kutu(Vector3(s * .14, .018, -.05), Vector3(.185, .036, .36), Color("3b434f"), D)
		for i in 3: b.kutu(Vector3(s * .14, .125 + i * .045, -.1 + i * .008), Vector3(.075, .014, .02), Color("6a7482"), D)
		b.boru(Vector3(s * .14, .06, .01), Vector3(s * .14, .34 if "bot" in par else .2, .01), Vector2(.095, .1), Vector2(.1, .11) if "bot" in par else Vector2(.09, .1), bot, D)
		b.boru(Vector3(s * .33, .85, 0), Vector3(s * .31, 1.0, 0), Vector2(.075, .08) * sis, Vector2(.09, .098) * sis, _r(g), K)
		b.boru(Vector3(s * .31, 1.0, 0), Vector3(s * .29, 1.16, 0), Vector2(.09, .098) * sis, Vector2(.1, .11) * sis, _r(g), K)
		b.boru(Vector3(s * .335, .65, 0), Vector3(s * .33, .89, 0), Vector2(.058, .062) * sis, Vector2(.075, .08) * sis, _r(g), E, 5 if tip in ["police", "traffic", "k9", "medic"] else 0)
		el(b, s, Color.WHITE if tip == "koruma" else GUMUS if tip == "traffic" else (Color("5b86b8") if tip == "medic" else Color("272e38")), 3 if tip == "koruma" else 0)
		if tip in ["police", "traffic", "k9", "medic"]: b.boru(Vector3(s * .331, .835, 0), Vector3(s * .328, .88, 0), Vector2(.084, .089), Vector2(.086, .091), g.darkened(.18), E)
		else: b.boru(Vector3(s * .335, .645, 0), Vector3(s * .335, .685, 0), Vector2(.066, .07), Vector2(.067, .071), g.darkened(.22), E)
		# omuz arması: sağ kolda bayrak, sol kolda birim arması
		if not tip in ["chief", "civil", "liaison", "medic", "koruma"]:
			if s > 0:
				b.kutu(Vector3(.407, 1.03, 0), Vector3(.012, .07, .1), Color("d8232c"), K)
				b.kutu(Vector3(.414, 1.03, .012), Vector3(.004, .034, .034), Color.WHITE, K)
				b.kutu(Vector3(.416, 1.03, .004), Vector3(.004, .024, .024), Color("d8232c"), K)
				b.kutu(Vector3(.414, 1.03, -.024), Vector3(.004, .018, .018), Color.WHITE, K)
			else:
				b.kutu(Vector3(-.407, 1.03, 0), Vector3(.012, .085, .08), Color("ffd257"), K)
				b.kutu(Vector3(-.413, 1.032, 0), Vector3(.006, .06, .055), Color("1d3f8a") if not tip in ["gendarme", "jasayis", "joh", "joak"] else Color("b3242e"), K)
	b.boru(Vector3(0, .64, 0), Vector3(0, .8, 0), Vector2(.23, .15) * sis, Vector2(.245, .158) * sis, _r(g), 0, 0, 0, 10)
	b.boru(Vector3(0, .8, 0), Vector3(0, .98, 0), Vector2(.245, .158) * sis, Vector2(.262, .165) * sis, _r(g), 0, 0, 0, 10)
	b.boru(Vector3(0, .98, 0), Vector3(0, 1.19, 0), Vector2(.262, .165) * sis, Vector2(.29, .15) * sis, _r(g), 0, 0, 0, 10)
	b.boru(Vector3(0, 1.19, 0), Vector3(0, 1.24, 0), Vector2(.29, .15) * sis, Vector2(.12, .1), _r(g), 0, 0, 0, 10)
	bas_yuz(b)
	# yaka
	if not bomba:
		b.boru(Vector3(0, 1.2, 0), Vector3(0, 1.27, 0), Vector2(.115, .1), Vector2(.1, .1), g.darkened(.2), 0, 0, 0, 8)
		for s in [-1, 1]: b.kutu(Vector3(s * .055, 1.215, -.115), Vector3(.075, .05, .03), g.lightened(.12), 0)
	if tip in ["police", "gendarme", "traffic", "k9", "warden"]:
		# apolet ve rütbe
		for s in [-1, 1]:
			b.kutu(Vector3(s * .225, 1.222, 0), Vector3(.13, .02, .085), Color("1b2a4a") if tip != "warden" else Color("4a3520"), 0)
			for i in 2: b.kutu(Vector3(s * (.2 + i * .045), 1.236, 0), Vector3(.02, .01, .05), Color("ffd257"), 0)
	for p in par: _parca(b, p, g, pn, vr, u, bant)
	if "ozel" in par: _ozel(b, tip, g, vr, u)
	_bas(b, u[2], g, vr)
	# kişi farkları: 40 topuz, 41 gözlük, 42 sakal
	var kapali: bool = u[2] in ["motor", "gazmaske", "eod", "taktik", "taktik_kum", "taktik_siyah", "cevik", "jcevik"]
	if not kapali:
		b.boru(Vector3(0, 1.4, .17), Vector3(0, 1.5, .17), Vector2(.06, .05), Vector2(.05, .04), Color("3a2418"), 5, 0, 40, 7)
		b.boru(Vector3(0, 1.36, .05), Vector3(0, 1.5, .05), Vector2(.165, .14), Vector2(.17, .15), Color("3a2418"), 5, 0, 40, 9)
		b.kutu(Vector3(0, 1.425, -.188), Vector3(.25, .055, .02), SIYAH, 5, 0, 41)
		for s in [-1, 1]: b.kutu(Vector3(s * .16, 1.43, -.09), Vector3(.012, .02, .19), SIYAH, 5, 0, 41)
		b.boru(Vector3(0, 1.265, -.012), Vector3(0, 1.36, -.022), Vector2(.112, .125), Vector2(.15, .165), Color("2c1d14"), 5, 0, 42, 9)
	_esyalar(b, tip, u, vr)
	return b.bitir()

static func _parca(b, p: String, g: Color, pn: Color, vr: Color, u: Array, bant: Callable) -> void:
	match p:
		"yelek":
			b.boru(Vector3(0, .8, 0), Vector3(0, 1.17, 0), Vector2(.285, .195), Vector2(.265, .175), vr, 0, 0, 0, 10)
			b.boru(Vector3(0, .785, 0), Vector3(0, .815, 0), Vector2(.29, .2), Vector2(.29, .2), vr.darkened(.3), 0, 0, 0, 10)
			for s in [-1, 1]:
				b.kutu(Vector3(s * .16, 1.2, 0), Vector3(.075, .04, .3), vr, 0)
				b.kutu(Vector3(s * .16, 1.2, -.1), Vector3(.085, .05, .03), SIYAH, 0)
				b.kutu(Vector3(s * .283, .9, 0), Vector3(.02, .12, .16), vr.darkened(.25), 0)
			# hücum yeleği şeritleri, şarjör gözleri, kapaklar
			for y in [.95, .985]: b.kutu(Vector3(0, y - .02, -.193), Vector3(.4, .012, .01), vr.lightened(.18), 0)
			for x in [-.14, -.02, .1]:
				b.kutu(Vector3(x, .86, -.212), Vector3(.1, .12, .055), vr.lightened(.1), 0)
				b.kutu(Vector3(x, .905, -.216), Vector3(.106, .04, .06), vr.lightened(.2), 0)
				b.kutu(Vector3(x, .885, -.248), Vector3(.02, .02, .006), METAL, 0)
			# yaka kamerası, isimlik, rozet
			b.kutu(Vector3(-.02, 1.1, -.19), Vector3(.05, .065, .03), SIYAH, 0)
			b.kutu(Vector3(-.02, 1.115, -.207), Vector3(.022, .022, .008), Color("5aa9d6"), 0, 6)
			b.kutu(Vector3(-.005, 1.085, -.207), Vector3(.01, .01, .006), Color("ff4038"), 0, 9)
			b.kutu(Vector3(.12, 1.045, -.188), Vector3(.13, .035, .02), GUMUS, 0)
			b.kutu(Vector3(.12, 1.1, -.186), Vector3(.05, .055, .02), Color("ffd257"), 0, 6)
			b.boru(Vector3(0, .985, 0), Vector3(0, 1.02, 0), Vector2(.284, .194), Vector2(.282, .192), GUMUS, 0, 0, 0, 10)
			_yazi(u[6], 1.095, .2, .42, .1, Color.WHITE)
		"zirh":
			# kaburga plakaları, omuzluk, dirseklik, uyluk ve kaval koruması
			b.boru(Vector3(0, .76, 0), Vector3(0, .97, 0), Vector2(.295, .205), Vector2(.305, .215), vr, 0, 0, 0, 10)
			b.boru(Vector3(0, .98, 0), Vector3(0, 1.19, 0), Vector2(.32, .225), Vector2(.29, .19), vr.lightened(.07), 0, 0, 0, 10)
			for x in [-1, 1]: b.kutu(Vector3(x * .1, .88, -.21), Vector3(.17, .13, .04), vr.lightened(.12), 0)
			b.kutu(Vector3(0, 1.08, -.225), Vector3(.36, .13, .04), vr.lightened(.16), 0)
			b.kutu(Vector3(0, .7, -.17), Vector3(.2, .17, .05), vr, 0)
			b.boru(Vector3(0, .965, 0), Vector3(0, .985, 0), Vector2(.322, .228), Vector2(.322, .228), SIYAH, 0, 0, 0, 10)
			b.boru(Vector3(0, .83, 0), Vector3(0, .85, 0), Vector2(.302, .212), Vector2(.302, .212), vr.darkened(.3), 0, 0, 0, 10)
			# göğüste iki gaz el bombası, belde plastik kelepçe, yanda gaz maskesi çantası
			for x in [.07, .13]:
				b.boru(Vector3(x, .86, -.25), Vector3(x, .95, -.25), Vector2(.025, .025), Vector2(.025, .025), Color("7f8c98"), 0, 6, 0, 6)
				b.boru(Vector3(x, .95, -.25), Vector3(x, .97, -.25), Vector2(.018, .018), Vector2(.012, .012), Color("e2b23a"), 0, 0, 0, 6)
			b.kutu(Vector3(-.1, .9, -.245), Vector3(.1, .1, .035), vr.lightened(.22), 0)
			for i in 3: b.boru(Vector3(-.16 + i * .022, .55, .185), Vector3(-.16 + i * .022, .72, .185), Vector2(.007, .007), Vector2(.007, .007), Color("e8edf2"), 0, 0, 0, 4)
			b.kutu(Vector3(-.31, .68, .06), Vector3(.1, .18, .17), vr.lightened(.1), 0)
			b.kutu(Vector3(-.31, .765, .06), Vector3(.11, .03, .18), vr.lightened(.22), 0)
			_yazi(u[6], 1.09, .235, .46, .11, Color.WHITE)
			_yazi(u[6].substr(0, 5) if u[6].length() < 7 else "JAND", 1.08, -.25, .3, .075, Color.WHITE)
			for s in [-1, 1]:
				var K: int = 3 if s < 0 else 4
				var E: int = 6 if s < 0 else 7
				var L: int = 1 if s < 0 else 2
				var D: int = 8 if s < 0 else 9
				b.boru(Vector3(s * .325, 1.04, 0), Vector3(s * .3, 1.21, 0), Vector2(.135, .14), Vector2(.09, .1), vr.lightened(.1), K, 0, 0, 8)
				b.kutu(Vector3(s * .4, .97, 0), Vector3(.03, .12, .15), vr, K)
				b.boru(Vector3(s * .335, .68, 0), Vector3(s * .335, .83, 0), Vector2(.078, .083), Vector2(.09, .095), vr.lightened(.06), E, 0, 0, 7)
				b.kutu(Vector3(s * .33, .87, .085), Vector3(.1, .1, .05), vr.lightened(.18), E)
				b.kutu(Vector3(s * .14, .54, -.12), Vector3(.17, .2, .06), vr.lightened(.05), L)
				b.kutu(Vector3(s * .14, .37, -.12), Vector3(.17, .13, .08), vr.lightened(.2), D)
				b.kutu(Vector3(s * .14, .22, -.1), Vector3(.15, .2, .06), vr.lightened(.08), D)
				b.kutu(Vector3(s * .14, .23, -.133), Vector3(.05, .17, .01), vr.lightened(.25), D)
				b.kutu(Vector3(s * .14, .38, -.163), Vector3(.1, .06, .01), vr.lightened(.32), D)
				for y in [.17, .3]: b.boru(Vector3(s * .14, y, 0), Vector3(s * .14, y + .02, 0), Vector2(.1, .11), Vector2(.1, .11), SIYAH, D, 0, 0, 8)
				b.kutu(Vector3(s * .335, .63, -.0), Vector3(.12, .05, .13), vr.lightened(.12), E)
		"plaka":
			b.kutu(Vector3(0, 1.0, -.19), Vector3(.4, .34, .08), vr, 0)
			b.kutu(Vector3(0, 1.0, .19), Vector3(.4, .36, .08), vr, 0)
			b.boru(Vector3(0, .8, 0), Vector3(0, .95, 0), Vector2(.28, .19), Vector2(.28, .19), vr.darkened(.15), 0, 0, 0, 10)
			for s in [-1, 1]: b.kutu(Vector3(s * .15, 1.2, 0), Vector3(.08, .045, .34), vr, 0)
			for x in [-.13, 0, .13]:
				b.kutu(Vector3(x, .92, -.25), Vector3(.105, .15, .06), vr.lightened(.1), 0)
				b.kutu(Vector3(x, 1.0, -.252), Vector3(.105, .035, .068), vr.darkened(.2), 0)
			b.kutu(Vector3(-.12, 1.1, -.24), Vector3(.09, .08, .04), SIYAH, 0)
			b.kutu(Vector3(.12, 1.1, -.235), Vector3(.13, .05, .02), Color(u[5]).lightened(.5), 0)
			b.kutu(Vector3(.12, 1.21, -.12), Vector3(.05, .14, .05), SIYAH, 0)
			for y in [1.03, 1.06]: b.kutu(Vector3(0, y, -.232), Vector3(.38, .012, .01), vr.lightened(.2), 0)
			b.kutu(Vector3(-.17, 1.06, -.24), Vector3(.03, .13, .03), Color("c9552c"), 0)
			b.boru(Vector3(.21, .87, -.2), Vector3(.21, .96, -.2), Vector2(.03, .03), Vector2(.03, .03), Color("7f8c98"), 0, 6, 0, 6)
			for s in [-1, 1]: b.kutu(Vector3(s * .275, .95, 0), Vector3(.03, .16, .18), vr.darkened(.2), 0)
			if u[6] != "": _yazi(u[6], 1.1 if not "ozel" in u[4] else 1.09, .236 if not "canta" in u[4] else .353, .36 if "ozel" in u[4] else .3, .125 if "ozel" in u[4] else .085, Color.WHITE)
		"dizlik":
			for s in [-1, 1]:
				b.kutu(Vector3(s * .14, .37, -.1), Vector3(.16, .15, .08), vr.darkened(.1), 8 if s < 0 else 9)
				b.boru(Vector3(s * .33, .84, .01), Vector3(s * .33, .93, .01), Vector2(.088, .095), Vector2(.088, .095), vr.darkened(.1), 6 if s < 0 else 7, 0, 0, 7)
		"canta":
			b.kutu(Vector3(0, 1.0, .27), Vector3(.32, .36, .15), vr.darkened(.12), 0)
			b.kutu(Vector3(0, .9, .36), Vector3(.24, .16, .05), vr.lightened(.05), 0)
			b.kutu(Vector3(-.13, 1.28, .27), Vector3(.015, .4, .015), SIYAH, 0)
		"kilif":
			b.kutu(Vector3(.255, .54, -.0), Vector3(.05, .19, .11), SIYAH, 2)
			b.kutu(Vector3(.255, .64, -.0), Vector3(.045, .08, .06), METAL.darkened(.5), 2)
			b.boru(Vector3(.13, .55, 0), Vector3(.13, .58, 0), Vector2(.128, .142), Vector2(.13, .144), SIYAH, 2)
			b.boru(Vector3(0, .665, 0), Vector3(0, .74, 0), Vector2(.255, .175), Vector2(.255, .175), SIYAH, 0, 0, 0, 10)
		"kemer", "kemer_beyaz":
			var r := SIYAH if p == "kemer" else Color("eef2f6")
			b.boru(Vector3(0, .665, 0), Vector3(0, .74, 0), Vector2(.255, .175), Vector2(.255, .175), r, 0, 0, 0, 10)
			b.kutu(Vector3(0, .7, -.18), Vector3(.07, .06, .02), Color("d8b14a"), 0)
			var kl := Color("2b323d") if p == "kemer" else Color("dfe5eb")
			b.kutu(Vector3(.262, .62, 0), Vector3(.06, .19, .11), kl, 0)
			b.kutu(Vector3(.262, .725, .025), Vector3(.045, .06, .05), Color("39424e"), 0, 6)       # tabanca kabzası
			b.kutu(Vector3(-.235, .68, -.08), Vector3(.05, .1, .08), kl.lightened(.08), 0)            # şarjörlük
			b.boru(Vector3(-.12, .665, .18), Vector3(-.12, .73, .18), Vector2(.04, .02), Vector2(.04, .02), METAL, 0, 6, 0, 8)   # kelepçe
			b.boru(Vector3(-.262, .46, .05), Vector3(-.262, .74, .05), Vector2(.018, .018), Vector2(.02, .02), SIYAH, 0, 0, 0, 6)   # cop
			b.kutu(Vector3(.1, .69, .175), Vector3(.1, .07, .04), kl, 0)
		"telsiz":
			b.kutu(Vector3(-.17, 1.13, -.19), Vector3(.06, .12, .05), SIYAH, 0)
			b.kutu(Vector3(-.155, 1.23, -.19), Vector3(.012, .1, .012), SIYAH, 0)
			b.kutu(Vector3(-.17, 1.15, -.218), Vector3(.035, .025, .008), Color("7fd1ff"), 0, 6)
			for i in 4: b.kutu(Vector3(-.2 - i * .012, 1.07 - i * .03, -.185 + i * .008), Vector3(.012, .034, .012), SIYAH, 0)
		"kordon":
			# jandarma omuz kordonu
			for i in 7:
				var a := i / 6.0
				b.kutu(Vector3(lerpf(.27, .07, a), 1.2 - sin(a * PI * .8) * .16, -.15 - sin(a * PI) * .06), Vector3(.045, .022, .02), Color("f4f7fb"), 0)
			b.kutu(Vector3(.07, 1.07, -.2), Vector3(.02, .07, .02), Color("ffd257"), 0)
		"kargo":
			for s in [-1, 1]:
				b.kutu(Vector3(s * .245, .5, 0), Vector3(.045, .14, .15), _r(pn).darkened(.06), 1 if s < 0 else 2)
				b.kutu(Vector3(s * .25, .565, 0), Vector3(.05, .03, .16), _r(pn).lightened(.08), 1 if s < 0 else 2)
		"maske": b.boru(Vector3(0, 1.26, -.01), Vector3(0, 1.4, -.012), Vector2(.12, .13), Vector2(.17, .18), Color("10161f"), 5, 0, 0, 10)
		"kar", "kar_kum":
			# kar maskesi: yalnız göz çizgisi açık
			var r := Color("12161c") if p == "kar" else Color("4b4a33")
			b.boru(Vector3(0, 1.24, -.0), Vector3(0, 1.4, -.012), Vector2(.11, .115), Vector2(.171, .181), r, 5, 0, 0, 10)
			b.boru(Vector3(0, 1.445, -.008), Vector3(0, 1.52, 0), Vector2(.168, .178), Vector2(.162, .172), r, 5, 0, 0, 10)
			b.boru(Vector3(0, 1.38, .03), Vector3(0, 1.46, .03), Vector2(.172, .16), Vector2(.17, .16), r, 5, 0, 0, 10)
		"motor":
			b.boru(Vector3(0, .66, 0), Vector3(0, .8, 0), Vector2(.245, .165), Vector2(.255, .17), SIYAH, 0, 0, 0, 10)
			b.kutu(Vector3(0, 1.0, 0), Vector3(.545, .07, .36), vr, 0)
			b.kutu(Vector3(0, .955, 0), Vector3(.54, .02, .355), SIYAH, 0)
			b.kutu(Vector3(0, 1.02, -.17), Vector3(.02, .4, .03), METAL, 0)
			b.boru(Vector3(0, .95, .16), Vector3(0, 1.22, .14), Vector2(.13, .06), Vector2(.09, .05), SIYAH, 0, 0, 0, 8)
			_yazi(u[6], 1.0, .186, .4, .06, SIYAH)
			for s in [-1, 1]:
				b.boru(Vector3(s * .32, 1.06, 0), Vector3(s * .3, 1.19, 0), Vector2(.118, .125), Vector2(.09, .1), SIYAH, 3 if s < 0 else 4, 0, 0, 8)
				b.kutu(Vector3(s * .39, .98, 0), Vector3(.02, .16, .06), vr, 3 if s < 0 else 4)
				b.boru(Vector3(s * .335, .64, 0), Vector3(s * .335, .76, 0), Vector2(.072, .078), Vector2(.08, .085), SIYAH, 6 if s < 0 else 7, 0, 0, 8)
				b.kutu(Vector3(s * .14, .37, -.1), Vector3(.15, .16, .07), vr, 8 if s < 0 else 9)
				b.kutu(Vector3(s * .235, .52, 0), Vector3(.02, .3, .05), Color("c9302c"), 1 if s < 0 else 2)
		"bot": pass
		"fosfor":
			b.boru(Vector3(0, .76, 0), Vector3(0, 1.17, 0), Vector2(.28, .19), Vector2(.275, .178), vr, 0, 0, 0, 10)
			for s in [-1, 1]:
				b.kutu(Vector3(s * .16, 1.2, 0), Vector3(.1, .04, .3), vr, 0)
				b.kutu(Vector3(s * .15, 1.0, -.186), Vector3(.05, .36, .02), GUMUS, 0)
				b.kutu(Vector3(s * .2, 1.0, .184), Vector3(.04, .36, .02), GUMUS, 0)
				bant.call(Vector3(s * .335, .74, 0), .05, Vector2(.075, .08), vr, 6 if s < 0 else 7)
			for y in [.82, .93]: bant.call(Vector3(0, y, 0), .045, Vector2(.288, .197), GUMUS, 0, 10)
			_yazi(u[6], 1.07, .196, .36, .1, Color("1b2c55"))
		"fosforkol": for s in [-1, 1]: bant.call(Vector3(s * .325, .93, 0), .05, Vector2(.095, .1), FOSFOR, 3 if s < 0 else 4)
		"pazubant":
			for s in [-1, 1]: bant.call(Vector3(s * .318, .95, 0), .1, Vector2(.1, .106), Color("c62630"), 3 if s < 0 else 4)
			b.kutu(Vector3(-.42, 1.0, 0), Vector3(.012, .07, .05), Color.WHITE, 3)
		"serit": for s in [-1, 1]:
			b.kutu(Vector3(s * .245, .53, 0), Vector3(.02, .32, .045), Color("c62630"), 1 if s < 0 else 2)
			b.kutu(Vector3(s * .232, .25, 0), Vector3(.02, .22, .04), Color("c62630"), 8 if s < 0 else 9)
		"kravat":
			b.kutu(Vector3(0, 1.17, -.17), Vector3(.05, .04, .03), Color("16213a"), 0)
			b.kutu(Vector3(0, 1.03, -.2), Vector3(.05, .24, .012), Color("16213a"), 0)
		"koruma":
			# siyah kravat, güneş gözlüğü, kulaktan yakaya inen kablo, kemerde toka
			# ceket eteği, beyaz gömlek ve yaka, ince siyah kravat
			b.boru(Vector3(0, .56, 0), Vector3(0, .82, 0), Vector2(.265, .185), Vector2(.262, .175), g, 0, 0, 0, 10)
			var ak := Color("f4f6f9")
			b.kutu(Vector3(0, 1.12, -.166), Vector3(.13, .17, .02), ak, 0)
			b.kutu(Vector3(0, 1.0, -.169), Vector3(.07, .1, .016), ak, 0)
			for s in [-1, 1]:
				b.kutu(Vector3(s * .09, 1.09, -.172), Vector3(.045, .22, .022), g.lightened(.1), 0)
				b.kutu(Vector3(s * .045, 1.212, -.165), Vector3(.06, .03, .025), ak, 0)
			b.kutu(Vector3(0, 1.175, -.183), Vector3(.045, .035, .02), SIYAH, 0)
			b.kutu(Vector3(0, 1.05, -.183), Vector3(.038, .23, .012), SIYAH, 0)
			for s in [-1, 1]:
				b.kutu(Vector3(s * .068, 1.432, -.192), Vector3(.1, .052, .022), Color("05070a"), 5)
				b.kutu(Vector3(s * .165, 1.43, -.09), Vector3(.014, .018, .19), Color("05070a"), 5)
			b.kutu(Vector3(0, 1.45, -.192), Vector3(.05, .012, .016), Color("05070a"), 5)
			b.kutu(Vector3(.178, 1.4, -.01), Vector3(.03, .05, .05), SIYAH, 5)
			b.kutu(Vector3(.17, 1.3, .02), Vector3(.012, .17, .012), Color("c9ced6"), 5)
			b.kutu(Vector3(0, .64, -.19), Vector3(.07, .045, .012), GUMUS, 0)
		"ceket":
			b.boru(Vector3(0, .56, 0), Vector3(0, .82, 0), Vector2(.265, .185), Vector2(.262, .175), g, 0, 0, 0, 10)
			b.kutu(Vector3(0, 1.1, -.16), Vector3(.13, .2, .02), Color("eef3f8"), 0)
			for s in [-1, 1]:
				b.kutu(Vector3(s * .075, 1.09, -.172), Vector3(.05, .22, .025), g.darkened(.25), 0)
				b.kutu(Vector3(s * .13, .82, -.178), Vector3(.12, .09, .02), g.darkened(.15), 0)
				b.kutu(Vector3(s * .13, 1.02, -.172), Vector3(.1, .08, .02), g.darkened(.15), 0)
			for i in 3: b.kutu(Vector3(.0, .76 + i * .09, -.182), Vector3(.02, .02, .01), Color("ffd257"), 0)
			if u[6] != "": _yazi(u[6], 1.05, .182, .4, .1, FOSFOR)
		"palaska":
			for i in 7: b.kutu(Vector3(-.2 + i * .065, .8 + i * .055, -.183), Vector3(.075, .062, .016), Color("eadfc6"), 0)
			for i in 7: b.kutu(Vector3(-.2 + i * .065, .8 + i * .035, .18), Vector3(.075, .05, .014), Color("eadfc6"), 0)
		"apolet":
			for s in [-1, 1]:
				b.kutu(Vector3(s * .23, 1.215, 0), Vector3(.13, .03, .13), Color("ffd257"), 0)
				b.kutu(Vector3(s * .23, 1.235, 0), Vector3(.05, .015, .05), Color("16213a"), 0)
				bant.call(Vector3(s * .335, .69, 0), .035, Vector2(.069, .074), Color("ffd257"), 6 if s < 0 else 7)
		"madalya": for i in 6: b.kutu(Vector3(.15 + (i % 3) * .035, 1.09 - (i / 3) * .035, -.18), Vector3(.03, .025, .02), Color(["e23a38", "ffd257", "37c79f", "2f8bff", "f4f7fb", "ff7a2b"][i]), 0)
		"saglik":
			b.boru(Vector3(0, .74, 0), Vector3(0, 1.17, 0), Vector2(.28, .19), Vector2(.27, .176), vr, 0, 0, 0, 10)
			for s in [-1, 1]: b.kutu(Vector3(s * .16, 1.2, 0), Vector3(.09, .04, .3), vr, 0)
			for y in [.8, .9]: bant.call(Vector3(0, y, 0), .035, Vector2(.288, .197), FOSFOR if y < .85 else GUMUS, 0, 10)
			for z in [-.195]:
				b.kutu(Vector3(.12, 1.06, z), Vector3(.035, .12, .015), Color.WHITE, 0)
				b.kutu(Vector3(.12, 1.06, z), Vector3(.12, .035, .015), Color.WHITE, 0)
			_yazi(u[6], 1.06, .196, .34, .14, Color.WHITE)
			for s in [-1, 1]: bant.call(Vector3(s * .14, .22, 0), .04, Vector2(.092, .1), GUMUS, 8 if s < 0 else 9)
		"stetoskop":
			for s in [-1, 1]: b.kutu(Vector3(s * .07, 1.12, -.19), Vector3(.018, .2, .018), SIYAH, 0)
			b.kutu(Vector3(-.07, 1.01, -.2), Vector3(.045, .045, .02), METAL, 0)
		"kosum":
			for s in [-1, 1]:
				b.kutu(Vector3(s * .12, .98, 0), Vector3(.05, .45, .345), vr, 0)
				bant.call(Vector3(s * .13, .56, 0), .05, Vector2(.125, .14), vr, 1 if s < 0 else 2)
				bant.call(Vector3(s * .325, .93, 0), .05, Vector2(.095, .1), GUMUS, 3 if s < 0 else 4)
			bant.call(Vector3(0, .68, 0), .07, Vector2(.26, .18), vr, 0, 10)
			b.kutu(Vector3(0, .95, -.185), Vector3(.08, .08, .03), METAL, 0)
			b.boru(Vector3(.27, .5, 0), Vector3(.27, .68, 0), Vector2(.05, .09), Vector2(.05, .09), Color("f2c53d"), 0, 0, 0, 8)
			_yazi(u[6], 1.1, .352, .3, .08, Color.WHITE)
		"bomba":
			# kalın bomba elbisesi: şişkin gövde, yüksek yaka, kasık ve kol plakaları
			b.boru(Vector3(0, .6, 0), Vector3(0, .9, 0), Vector2(.32, .24), Vector2(.36, .27), vr, 0, 0, 0, 10)
			b.boru(Vector3(0, .9, 0), Vector3(0, 1.2, 0), Vector2(.36, .27), Vector2(.33, .22), g, 0, 0, 0, 10)
			b.boru(Vector3(0, 1.17, 0), Vector3(0, 1.4, 0), Vector2(.23, .2), Vector2(.27, .25), vr, 0, 0, 0, 10)
			b.kutu(Vector3(0, .97, -.27), Vector3(.4, .34, .05), vr.lightened(.1), 0)
			b.kutu(Vector3(0, .6, -.2), Vector3(.26, .26, .08), vr.lightened(.06), 0)
			_yazi(u[6], 1.02, .275, .42, .11, Color("ffcf4a"))
			for s in [-1, 1]:
				b.boru(Vector3(s * .37, .92, 0), Vector3(s * .33, 1.2, 0), Vector2(.14, .15), Vector2(.13, .15), vr, 3 if s < 0 else 4, 0, 0, 8)
				b.kutu(Vector3(s * .15, .5, -.15), Vector3(.2, .26, .07), vr.lightened(.08), 1 if s < 0 else 2)
				b.kutu(Vector3(s * .15, .24, -.11), Vector3(.19, .28, .08), vr.lightened(.08), 8 if s < 0 else 9)
		"sivil":
			b.kutu(Vector3(0, 1.02, -.158), Vector3(.17, .38, .02), Color("e8ecf0"), 0)
			for s in [-1, 1]: b.kutu(Vector3(s * .11, 1.03, -.166), Vector3(.05, .4, .03), g.darkened(.25), 0)
			b.boru(Vector3(0, .62, 0), Vector3(0, .72, 0), Vector2(.25, .17), Vector2(.25, .17), g.darkened(.15), 0, 0, 0, 10)
			b.kutu(Vector3(0, 1.0, .155), Vector3(.36, .22, .03), Color("e4552c"), 0)
			_yazi(u[6], 1.0, .173, .32, .1, Color.WHITE)
			bant.call(Vector3(-.318, .95, 0), .09, Vector2(.1, .106), Color("e4552c"), 3)
			b.kutu(Vector3(.05, .78, -.17), Vector3(.05, .07, .02), Color("ffd257"), 0)
		"itfaiye":
			b.boru(Vector3(0, .54, 0), Vector3(0, .82, 0), Vector2(.28, .195), Vector2(.275, .185), g, 0, 0, 0, 10)
			for y in [.6, .84, 1.04]:
				bant.call(Vector3(0, y, 0), .055, Vector2(.29, .2), vr, 0, 10)
				bant.call(Vector3(0, y + .017, 0), .02, Vector2(.293, .203), GUMUS, 0, 10)
			for s in [-1, 1]:
				bant.call(Vector3(s * .335, .74, 0), .05, Vector2(.08, .085), vr, 6 if s < 0 else 7)
				bant.call(Vector3(s * .325, .93, 0), .05, Vector2(.096, .102), vr, 3 if s < 0 else 4)
				bant.call(Vector3(s * .14, .26, 0), .055, Vector2(.095, .103), vr, 8 if s < 0 else 9)
		"tup", "tup_sari":
			for s in ([0] if p == "tup_sari" else [-.09, .09]):
				b.boru(Vector3(s, .82, .27), Vector3(s, 1.16, .27), Vector2(.085, .085), Vector2(.085, .085), Color("e6c02f") if p == "tup_sari" else Color("4f6f5c"), 0, 0, 0, 8)
				b.boru(Vector3(s, 1.16, .27), Vector3(s, 1.23, .27), Vector2(.085, .085), Vector2(.03, .03), METAL, 0, 0, 0, 8)
			b.kutu(Vector3(0, .98, .2), Vector3(.28, .34, .05), SIYAH, 0)
			for s in [-1, 1]: b.kutu(Vector3(s * .16, 1.02, -.02), Vector3(.05, .4, .37), SIYAH, 0)
		"bilek": b.boru(Vector3(-.335, .62, 0), Vector3(-.335, .85, 0), Vector2(.105, .11), Vector2(.11, .115), Color("a07a45"), 6, 0, 0, 8)

static func _bas(b, k: String, g: Color, vr: Color) -> void:
	var h := func(y0: float, y1: float, r0: Vector2, r1: Vector2, renk: Color, z := .01): b.boru(Vector3(0, y0, z), Vector3(0, y1, z), r0, r1, renk, 5, 0, 0, 10)
	match k:
		"kep", "kep_kahve":
			var r := Color("22386a") if k == "kep" else Color("6d5230")
			h.call(1.5, 1.6, Vector2(.175, .185), Vector2(.17, .18), r)
			h.call(1.6, 1.66, Vector2(.17, .18), Vector2(.08, .09), r)
			b.kutu(Vector3(0, 1.505, -.225), Vector3(.24, .022, .17), r.darkened(.3), 5)
			b.kutu(Vector3(0, 1.57, -.183), Vector3(.08, .07, .02), Color("ffd257"), 5, 6)
			b.kutu(Vector3(0, 1.57, -.196), Vector3(.035, .035, .01), Color("d8232c"), 5)
			h.call(1.5, 1.522, Vector2(.179, .189), Vector2(.179, .189), r.lightened(.25))
			b.kutu(Vector3(0, 1.655, .01), Vector3(.04, .02, .04), r.lightened(.2), 5)
		"kasket_beyaz", "sef", "jkep":
			var r: Color = {"kasket_beyaz": Color("f4f7fb"), "sef": Color("1a2a4c"), "jkep": Color("2a4b86")}[k]
			h.call(1.49, 1.56, Vector2(.176, .186), Vector2(.18, .19), Color("c62630") if k == "jkep" else SIYAH)
			h.call(1.56, 1.63, Vector2(.18, .19), Vector2(.235, .245), r)
			h.call(1.63, 1.66, Vector2(.235, .245), Vector2(.2, .21), r.lightened(.08))
			b.kutu(Vector3(0, 1.505, -.22), Vector3(.27, .025, .14), SIYAH, 5)
			b.kutu(Vector3(0, 1.6, -.225), Vector3(.09, .09, .03), Color("ffd257"), 5)
			if k == "sef": b.kutu(Vector3(0, 1.527, -.2), Vector3(.3, .02, .03), Color("ffd257"), 5)
		"cevik", "cevik_acik", "jcevik":
			var r := g.darkened(.1) if k == "cevik" else (Color("eef2f6") if k == "cevik_acik" else Color("56663f"))
			h.call(1.36, 1.55, Vector2(.205, .215), Vector2(.208, .218), r, .02)
			h.call(1.55, 1.66, Vector2(.208, .218), Vector2(.14, .15), r.lightened(.06), .02)
			h.call(1.66, 1.7, Vector2(.14, .15), Vector2(.04, .05), r.lightened(.1), .02)
			b.boru(Vector3(0, 1.26, .1), Vector3(0, 1.38, .06), Vector2(.17, .12), Vector2(.19, .17), r.darkened(.3), 5, 0, 0, 9)
			b.kutu(Vector3(0, 1.62, .0), Vector3(.05, .13, .36), Color.WHITE if k != "cevik_acik" else Color("2f66c4"), 5)
			if k == "cevik_acik":
				b.kutu(Vector3(0, 1.6, -.23), Vector3(.34, .03, .16), Color("8fd0ee"), 5)
				b.kutu(Vector3(0, 1.57, -.19), Vector3(.36, .05, .04), SIYAH, 5)
				b.kutu(Vector3(0, 1.29, -.15), Vector3(.16, .06, .05), SIYAH, 5)
			else:
				# saydam vizör: yüz arkasında görünür
				b.kutu(Vector3(0, 1.545, -.17), Vector3(.39, .05, .12), Color("2a323e"), 5)
				b.kutu(Vector3(0, 1.3, -.165), Vector3(.22, .035, .09), Color("2a323e"), 5)
				for s in [-1, 1]: b.kutu(Vector3(s * .205, 1.53, -.06), Vector3(.03, .06, .06), METAL, 5, 6)
				b.cam = true
				for i in 6:
					var a0 := lerpf(-1.25, 1.25, i / 6.0)
					var a1 := lerpf(-1.25, 1.25, (i + 1) / 6.0)
					b.dort(Vector3(sin(a0) * .215, 1.53, -cos(a0) * .225 - .02), Vector3(sin(a1) * .215, 1.53, -cos(a1) * .225 - .02), Vector3(sin(a1) * .19, 1.3, -cos(a1) * .23 - .02), Vector3(sin(a0) * .19, 1.3, -cos(a0) * .23 - .02), Color("a8d8ee"), 5, 0, 0)
				b.cam = false
			# kask arkası numara ve ense koruması
			b.kutu(Vector3(0, 1.5, .232), Vector3(.17, .09, .012), Color.WHITE, 5)
			_yazi("47", 1.5, .242, .13, .07, Color("16305c") if k != "jcevik" else Color("b3242e"), 5)
			for s in [-1, 1]: b.kutu(Vector3(s * .208, 1.45, .02), Vector3(.012, .07, .13), Color("ffd257") if k == "cevik" else (Color("2f66c4") if k == "cevik_acik" else Color("b3242e")), 5)
		"jbere":
			# jandarma mavisi bere: yana yatık, altın arma
			var r := Color("2c5fa8")
			h.call(1.5, 1.545, Vector2(.177, .188), Vector2(.178, .189), Color("14233d"))
			b.boru(Vector3(0, 1.54, .01), Vector3(.02, 1.6, .012), Vector2(.18, .19), Vector2(.2, .205), r, 5, 0, 0, 10)
			b.boru(Vector3(.02, 1.6, .012), Vector3(.045, 1.645, .015), Vector2(.2, .205), Vector2(.12, .13), r.lightened(.08), 5, 0, 0, 10)
			b.kutu(Vector3(.17, 1.565, -.02), Vector3(.075, .07, .2), r.darkened(.08), 5)
			b.kutu(Vector3(-.07, 1.58, -.188), Vector3(.06, .065, .02), Color("ffd257"), 5, 6)
			b.kutu(Vector3(-.07, 1.58, -.2), Vector3(.026, .03, .008), Color("d8232c"), 5)
			b.boru(Vector3(0, 1.4, .04), Vector3(0, 1.505, .02), Vector2(.169, .16), Vector2(.174, .18), Color("2c211b"), 5, 0, 0, 9)
		"taktik", "taktik_kum", "taktik_siyah", "mig":
			var r: Color = {"taktik": Color("3b4552"), "taktik_kum": Color("77714c"), "taktik_siyah": Color("262b32"), "mig": Color("5c6d35")}[k]
			h.call(1.47, 1.57, Vector2(.195, .21), Vector2(.19, .205), r)
			h.call(1.57, 1.67, Vector2(.19, .205), Vector2(.09, .1), r.lightened(.06))
			b.kutu(Vector3(0, 1.49, -.21), Vector3(.24, .03, .06), r.darkened(.2), 5)
			for s in [-1, 1]:
				b.kutu(Vector3(s * .19, 1.42, .01), Vector3(.05, .12, .1), SIYAH if k != "mig" else r.darkened(.25), 5)
				if k != "mig": b.kutu(Vector3(s * .198, 1.53, 0), Vector3(.02, .03, .18), SIYAH, 5)
			if k == "mig":
				for i in 5: b.kutu(Vector3(sin(i * 1.26) * .15, 1.59, cos(i * 1.26) * .15), Vector3(.07, .05, .07), Color(["4a5a2b", "7f8a50", "3b4524"][i % 3]), 5)
				b.kutu(Vector3(0, 1.3, -.1), Vector3(.2, .03, .14), SIYAH, 5)
			else:
				b.kutu(Vector3(0, 1.6, -.2), Vector3(.07, .08, .05), SIYAH, 5)
				if k == "taktik_siyah":
					# yuvarlak kask, alnında koruyucu gözlük ve lastiği
					b.kutu(Vector3(0, 1.545, -.205), Vector3(.3, .085, .05), Color("0c0f13"), 5)
					b.kutu(Vector3(0, 1.547, -.232), Vector3(.25, .055, .012), Color("5f7f8f"), 5, 6)
					h.call(1.535, 1.56, Vector2(.196, .211), Vector2(.195, .21), Color("30363e"))
				else: for s in [-1, 1]: b.kutu(Vector3(s * .035, 1.63, -.27), Vector3(.05, .05, .13), SIYAH, 5)
				# kaskın yanlarında birim renginde peç, arkada kan grubu şeridi
				for s in [-1, 1]: b.kutu(Vector3(s * .186, 1.575, .02), Vector3(.012, .04, .07), {"taktik": Color("2f6fd0"), "taktik_kum": Color("5c6140"), "taktik_siyah": Color("c62630")}[k], 5)
				b.kutu(Vector3(0, 1.51, .212), Vector3(.1, .035, .01), Color("cfd6dd"), 5)
				b.kutu(Vector3(0, 1.62, .17), Vector3(.12, .07, .06), SIYAH, 5)
				b.kutu(Vector3(-.13, 1.36, -.14), Vector3(.02, .02, .12), SIYAH, 5)
		"motor":
			h.call(1.29, 1.42, Vector2(.18, .19), Vector2(.21, .225), Color("f4f7fb"))
			h.call(1.42, 1.56, Vector2(.21, .225), Vector2(.2, .21), Color("f4f7fb"))
			h.call(1.56, 1.67, Vector2(.2, .21), Vector2(.09, .1), g)
			b.boru(Vector3(0, 1.39, -.03), Vector3(0, 1.5, -.03), Vector2(.185, .205), Vector2(.18, .195), Color("16283c"), 5, 0, 0, 10)
			b.kutu(Vector3(0, 1.33, -.2), Vector3(.17, .05, .04), SIYAH, 5)
			b.kutu(Vector3(0, 1.6, .02), Vector3(.07, .1, .38), Color.WHITE, 5)
		"gazmaske":
			h.call(1.34, 1.55, Vector2(.19, .2), Vector2(.195, .205), g.darkened(.1), .02)
			h.call(1.55, 1.67, Vector2(.195, .205), Vector2(.08, .09), g.darkened(.05), .02)
			b.boru(Vector3(0, 1.28, -.04), Vector3(0, 1.49, -.04), Vector2(.14, .16), Vector2(.165, .17), SIYAH, 5, 0, 0, 10)
			for s in [-1, 1]:
				b.kutu(Vector3(s * .07, 1.43, -.215), Vector3(.095, .075, .02), Color("e9b44c"), 5)
				b.boru(Vector3(s * .11, 1.27, -.17), Vector3(s * .11, 1.34, -.17), Vector2(.055, .055), Vector2(.055, .055), Color("5d7f6c"), 5, 0, 0, 7)
			b.kutu(Vector3(0, 1.32, -.22), Vector3(.08, .08, .06), Color("2c3a34"), 5)
		"eod":
			h.call(1.3, 1.52, Vector2(.24, .26), Vector2(.25, .27), vr.lightened(.05))
			h.call(1.52, 1.7, Vector2(.25, .27), Vector2(.13, .14), vr.lightened(.12))
			b.boru(Vector3(0, 1.33, -.045), Vector3(0, 1.54, -.045), Vector2(.2, .235), Vector2(.2, .235), Color("86c3dd"), 5, 0, 0, 10)
			for s in [-1, 1]:
				b.kutu(Vector3(s * .25, 1.5, -.02), Vector3(.05, .09, .12), SIYAH, 5)
				b.kutu(Vector3(s * .25, 1.5, -.085), Vector3(.035, .06, .015), Color("fff3c4"), 5)
		"itfaiye":
			b.boru(Vector3(0, 1.48, .03), Vector3(0, 1.51, .03), Vector2(.25, .3), Vector2(.22, .25), Color("e0b61e"), 5, 0, 0, 10)
			h.call(1.5, 1.67, Vector2(.19, .2), Vector2(.1, .12), Color("ffd42e"))
			b.kutu(Vector3(0, 1.6, .02), Vector3(.04, .16, .34), Color("e0b61e"), 5)
			b.kutu(Vector3(0, 1.58, -.18), Vector3(.1, .12, .03), Color("d8232c"), 5)
			b.kutu(Vector3(0, 1.36, .15), Vector3(.3, .2, .05), Color("8a6a24"), 5)
			b.kutu(Vector3(.17, 1.56, -.12), Vector3(.05, .05, .12), SIYAH, 5)
		"baret":
			h.call(1.5, 1.65, Vector2(.195, .205), Vector2(.12, .13), Color("f4f7fb"))
			b.boru(Vector3(0, 1.49, 0), Vector3(0, 1.51, 0), Vector2(.215, .235), Vector2(.21, .23), Color("ff7a2b"), 5, 0, 0, 10)
			b.kutu(Vector3(0, 1.57, -.19), Vector3(.09, .07, .05), Color("fff3c4"), 5)
			for s in [-1, 1]: b.kutu(Vector3(s * .165, 1.36, -.03), Vector3(.015, .24, .03), SIYAH, 5)
		"kulaklik", "kisa", "saglik":
			var r: Color = {"kulaklik": Color("4a2f22"), "kisa": Color("2c211b"), "saglik": Color("33241d")}[k]
			b.boru(Vector3(0, 1.46, .035), Vector3(0, 1.62, .02), Vector2(.175, .17), Vector2(.12, .13), r, 5, 0, 0, 9)
			b.kutu(Vector3(0, 1.58, -.1), Vector3(.24, .06, .14), r, 5)
			if k == "kulaklik":
				b.kutu(Vector3(0, 1.655, .0), Vector3(.36, .025, .05), SIYAH, 5)
				for s in [-1, 1]:
					b.kutu(Vector3(s * .185, 1.53, 0), Vector3(.025, .25, .04), SIYAH, 5)
					b.kutu(Vector3(s * .19, 1.42, 0), Vector3(.05, .1, .09), vr, 5)
				b.kutu(Vector3(.13, 1.35, -.14), Vector3(.02, .02, .14), SIYAH, 5)

## Muharebe donanımı: isimlik, bayrak ve birim armaları, turnike, dirseklik, hortumlu mataralık, tam ad.
static func _ozel(b, tip: String, g: Color, vr: Color, u: Array) -> void:
	var z := -.262 if "plaka" in u[4] else -.215
	# göğüste bayrak ve isimlik
	b.kutu(Vector3(.12, 1.135, z + .012), Vector3(.1, .06, .012), Color("d8232c"), 0)
	b.kutu(Vector3(.112, 1.135, z + .004), Vector3(.03, .03, .006), Color.WHITE, 0)
	b.kutu(Vector3(.106, 1.135, z), Vector3(.02, .02, .006), Color("d8232c"), 0)
	b.kutu(Vector3(.142, 1.135, z + .004), Vector3(.014, .014, .006), Color.WHITE, 0)
	b.kutu(Vector3(-.12, 1.155, z + .014), Vector3(.13, .028, .01), vr.lightened(.3), 0)
	# yaka altında kulaklık kablosu ve bas-konuş düğmesi
	for i in 4: b.kutu(Vector3(-.2 + i * .012, 1.2 - i * .03, -.17 - i * .015), Vector3(.012, .036, .012), SIYAH, 0)
	b.boru(Vector3(-.155, 1.085, z + .005), Vector3(-.155, 1.085, z - .012), Vector2(.02, .02), Vector2(.018, .018), SIYAH, 0, 0, 0, 6)
	# yanda ilk yardım çantası, arkada boş şarjör torbası
	b.kutu(Vector3(-.29, .74, .03), Vector3(.08, .13, .14), vr.lightened(.1), 0)
	b.kutu(Vector3(-.333, .75, .03), Vector3(.006, .06, .02), Color("d8232c"), 0)
	b.kutu(Vector3(-.333, .75, .03), Vector3(.006, .02, .06), Color("d8232c"), 0)
	b.kutu(Vector3(.12, .7, .19), Vector3(.15, .15, .07), vr.darkened(.12), 0)
	for s in [-1, 1]:
		var K: int = 3 if s < 0 else 4
		var E: int = 6 if s < 0 else 7
		# kol cebi, dirseklik, eldiven kabartması, pantolon paçası
		b.kutu(Vector3(s * .385, 1.045, -.01), Vector3(.03, .12, .12), g.darkened(.15), K)
		b.kutu(Vector3(s * .335, .86, .075), Vector3(.1, .11, .035), vr.darkened(.1), E)
		b.boru(Vector3(s * .333, .7, 0), Vector3(s * .333, .725, 0), Vector2(.071, .075), Vector2(.071, .075), vr, E, 0, 0, 7)
		b.boru(Vector3(s * .14, .2, 0), Vector3(s * .14, .25, 0), Vector2(.092, .102), Vector2(.094, .104), g.darkened(.2), 8 if s < 0 else 9, 0, 0, 8)
	if TAM.has(tip): _yazi(TAM[tip], .985, .238 if not "canta" in u[4] else .355, .38 if not "canta" in u[4] else .3, .05, Color("dfe6ee"))

## Eldeki eşyalar. Kol aşağı bakarken modellenir, ön kolla birlikte döner.
static func _esyalar(b, tip: String, u: Array, vr: Color) -> void:
	b.boru(Vector3(.335, .08, 0), Vector3(.335, .62, 0), Vector2(.026, .026), Vector2(.03, .03), Color("20262f"), 7, 6, 1, 6)
	b.boru(Vector3(.335, .5, .02), Vector3(.335, .52, .12), Vector2(.02, .02), Vector2(.02, .02), Color("20262f"), 7, 0, 1, 5)
	b.boru(Vector3(.335, .5, 0), Vector3(.335, .53, 0), Vector2(.036, .036), Vector2(.036, .036), Color("5b6675"), 7, 0, 1, 6)
	silahlar(b, Color("857d56") if tip == "joh" else Color("343c47"), tip in DONANIMLI, tip)
	# sprey
	# büyük boy sprey: gövde, etiket kuşağı, omuz, tetikli başlık, meme
	b.boru(Vector3(.335, .37, 0), Vector3(.335, .6, 0), Vector2(.052, .052), Vector2(.052, .052), Color("c4331f"), 7, 6, 9, 9)
	b.boru(Vector3(.335, .44, 0), Vector3(.335, .51, 0), Vector2(.054, .054), Vector2(.054, .054), Color("f4f7fb"), 7, 0, 9, 9)
	b.boru(Vector3(.335, .33, 0), Vector3(.335, .37, 0), Vector2(.026, .026), Vector2(.052, .052), Color("8fa3b5"), 7, 6, 9, 9)
	b.kutu(Vector3(.335, .315, .012), Vector3(.05, .05, .075), Color("11161d"), 7, 0, 9)
	b.kutu(Vector3(.335, .345, .062), Vector3(.022, .1, .016), Color("e8b52a"), 7, 0, 9)
	b.boru(Vector3(.335, .275, .0), Vector3(.335, .295, .0), Vector2(.014, .014), Vector2(.018, .018), Color("11161d"), 7, 0, 9, 6)
	# ses bombası: delikli gövde, maşa, pim halkası
	b.boru(Vector3(.335, .43, 0), Vector3(.335, .53, 0), Vector2(.034, .034), Vector2(.034, .034), Color("5f6b78"), 7, 6, 7, 8)
	b.boru(Vector3(.335, .465, 0), Vector3(.335, .485, 0), Vector2(.036, .036), Vector2(.036, .036), Color("ffd257"), 7, 0, 7, 8)
	b.kutu(Vector3(.335, .49, .038), Vector3(.018, .1, .01), Color("c9d4de"), 7, 6, 7)
	if tip in DONANIMLI:
		_kalkan(b, tip in ["jasayis"])
	elif tip in BALISTIK: _balistik(b, tip)
	if u[3] == "megafon" or tip == "chief":
		b.boru(Vector3(.335, .42, 0), Vector3(.335, .62, 0), Vector2(.13, .13), Vector2(.05, .05), Color("f4f7fb"), 7, 0, 4)
		b.boru(Vector3(.335, .4, 0), Vector3(.335, .43, 0), Vector2(.14, .14), Vector2(.13, .13), Color("d8232c"), 7, 0, 4)
	if u[3] == "hortum":
		b.boru(Vector3(.335, .3, 0), Vector3(.335, .64, 0), Vector2(.035, .035), Vector2(.05, .05), Color("c9d4de"), 7, 0, 5, 6)
		b.boru(Vector3(.335, .62, .02), Vector3(.3, .66, .5), Vector2(.05, .05), Vector2(.05, .05), Color("d9a520"), 7, 0, 5, 6)
	if u[3] == "canta":
		var r := Color("e8324a") if tip == "medic" else Color("e9b22c")
		b.kutu(Vector3(.36, .42, 0), Vector3(.16, .26, .36), r, 7, 0, 6)
		b.kutu(Vector3(.36, .56, 0), Vector3(.05, .04, .16), SIYAH, 7, 0, 6)
		b.kutu(Vector3(.445, .42, 0), Vector3(.01, .05, .16), Color.WHITE if tip == "medic" else SIYAH, 7, 0, 6)
		b.kutu(Vector3(.445, .42, 0), Vector3(.01, .16, .05), Color.WHITE if tip == "medic" else SIYAH, 7, 0, 6)
	if u[3] == "isaret": b.boru(Vector3(.335, .3, 0), Vector3(.335, .56, 0), Vector2(.05, .05), Vector2(.03, .03), Color("ff8a2b"), 7, 0, 8, 6)

## Eldivenli ya da çıplak el: avuç, dört parmak ve başparmak.
static func el(b, s: int, renk: Color, tur: int) -> void:
	var E: int = 6 if s < 0 else 7
	b.kutu(Vector3(s * .335, .595, 0), Vector3(.075, .1, .1), renk, E, tur)
	b.kutu(Vector3(s * .325, .53, -.0), Vector3(.05, .06, .095), renk.darkened(.1), E, tur)
	b.kutu(Vector3(s * .3, .575, -.05), Vector3(.035, .07, .035), renk.darkened(.05), E, tur)

## Baş ve yüz: kaş, göz akı, göz bebeği, burun, ağız, kulak.
static func bas_yuz(b) -> void:
	var ak := Color.WHITE
	b.boru(Vector3(0, 1.2, 0), Vector3(0, 1.31, 0), Vector2(.075, .075), Vector2(.075, .075), Color(.93, .9, .9), 5, 3)
	b.boru(Vector3(0, 1.27, 0), Vector3(0, 1.4, -.01), Vector2(.11, .12), Vector2(.165, .175), ak, 5, 3, 0, 10)
	b.boru(Vector3(0, 1.4, -.01), Vector3(0, 1.52, 0), Vector2(.165, .175), Vector2(.155, .165), ak, 5, 3, 0, 10)
	b.boru(Vector3(0, 1.52, 0), Vector3(0, 1.6, .01), Vector2(.155, .165), Vector2(.08, .09), ak, 5, 3, 0, 10)
	for s in [-1, 1]:
		b.kutu(Vector3(s * .062, 1.428, -.176), Vector3(.056, .042, .012), Color("f7fafc"), 5)
		b.kutu(Vector3(s * .058, 1.427, -.183), Vector3(.026, .036, .008), Color("1c2430"), 5)
		b.kutu(Vector3(s * .064, 1.467, -.176), Vector3(.066, .014, .016), Color("33241d"), 5)
		b.kutu(Vector3(s * .165, 1.41, 0), Vector3(.03, .07, .05), ak, 5, 3)
	b.kutu(Vector3(0, 1.39, -.188), Vector3(.034, .055, .032), Color(.95, .92, .92), 5, 3)
	b.kutu(Vector3(0, 1.333, -.148), Vector3(.06, .012, .016), Color("8a4a42"), 5)

## İki elle tutulan silahlar. Kendi uzayında modellenir: kabza merkezde, namlu -z yönünde.
static func silahlar(b, kum: Color, donanim: bool, tip := "") -> void:
	var kt := func(x: float, y: float, z: float, w: float, h: float, l: float, r: Color, g: int, t := 0): b.kutu(Vector3(x, y, z), Vector3(w, h, l), r, 10, t, g)
	var kr := Color("262d37")
	if tip in UZUN_SILAH: _tufek(b, kum, tip)
	elif tip == "": _kalas(b)
	# 12 tabanca: çentikli sürgü, eğik kabza, tetik köprüsü, nişangâh, namlu altı fener
	_kesit(b, [[.03, .028], [.03, .064], [-.16, .064], [-.168, .056], [-.168, .028]], .032, Color("3f4853"), 12, 6)
	for i in 5: kt.call(0, .048, .018 - i * .009, .0335, .028, .003, SIYAH, 12)
	_kesit(b, [[.03, .028], [-.155, .028], [-.155, .012], [-.05, .008], [-.02, -.004], [.014, -.1], [.052, -.092], [.03, -.01]], .029, kr, 12)
	for y in [-.03, -.05, -.07]: kt.call(0, y, .018 - y * .22, .031, .006, .03, SIYAH, 12)
	kt.call(0, -.018, -.05, .008, .005, .05, kr, 12)
	kt.call(0, -.004, -.073, .008, .03, .006, kr, 12)
	kt.call(0, .0, -.12, .026, .022, .06, Color("1a1f26"), 12)
	kt.call(0, .0, -.151, .016, .014, .004, Color("dfeef5"), 12, 6)
	kt.call(.0165, .05, -.075, .002, .016, .04, Color("99a3ad"), 12, 6)
	b.namlu(0, .047, -.176, -.16, .009, SIYAH, 10, 12, 6)
	kt.call(0, .069, -.155, .005, .01, .008, Color("e8edf2"), 12)
	for s in [-1, 1]: kt.call(s * .008, .069, .02, .006, .01, .008, kr, 12)
	if not donanim: return
	var tr := Color("ff7d1f")
	# 10 plastik mermi tüfeği: pompalı gövde, turuncu dipçik ve kundak, yan fişeklik
	_kesit(b, [[.055, .0], [.055, .055], [.03, .08], [-.16, .08], [-.16, -.004], [-.02, -.008]], .042, Color("313a46"), 10, 6)
	b.namlu(0, .058, -.55, -.15, .019, Color("4a5563"), 10, 10, 9)
	b.namlu(0, .058, -.57, -.535, .026, tr, 10, 10, 9)
	b.namlu(0, .012, -.48, -.15, .017, Color("3a434f"), 10, 10, 8)
	b.namlu(0, .012, -.495, -.475, .021, kr, 10, 10, 8)
	kt.call(0, .036, -.44, .02, .07, .018, kr, 10)
	b.namlu(0, .012, -.345, -.19, .034, tr, 10, 10, 8, 0)
	for i in 6: b.namlu(0, .012, -.335 + i * .024, -.327 + i * .024, .0365, tr.darkened(.3), 10, 10, 8, 0)
	_kesit(b, [[.012, .0], [-.03, .0], [-.008, -.105], [.044, -.1], [.036, -.03]], .034, kr, 10)
	_kesit(b, [[.055, .058], [.21, .05], [.21, -.075], [.18, -.075], [.1, .0], [.055, .012]], .036, tr, 10)
	kt.call(0, -.012, .222, .04, .13, .022, kr, 10)
	kt.call(0, -.022, -.06, .008, .005, .06, kr, 10)
	kt.call(0, -.012, -.09, .008, .025, .006, kr, 10)
	kt.call(.022, .045, -.07, .003, .024, .07, Color("c9a24a"), 10, 6)
	for i in 5:
		kt.call(-.03, .042, -.115 + i * .032, .018, .05, .022, Color("4f86d8"), 10)
		kt.call(-.03, .012, -.115 + i * .032, .019, .012, .023, Color("d8b45a"), 10, 6)
	kt.call(0, .086, -.06, .02, .012, .17, kr, 10)
	kt.call(0, .1, -.05, .026, .03, .035, kr, 10)
	kt.call(0, .101, -.069, .018, .02, .003, Color("d8605a"), 10, 6)
	# 11 gaz fırlatıcı: yivli kalın namlu, altı gözlü oluklu tambur, iskelet dipçik, ön kabza, nişangâh
	b.namlu(0, .055, -.42, -.2, .036, Color("55645b"), 10, 11, 10)
	for z in [-.4, -.34, -.28]: b.namlu(0, .055, z, z + .014, .042, kr, 10, 11, 10)
	b.namlu(0, .055, -.436, -.42, .043, Color("8fd14f"), 10, 11, 10)
	b.namlu(0, .055, -.439, -.436, .031, SIYAH, 10, 11, 10)
	b.namlu(0, .03, -.2, -.05, .078, Color("4c5a52"), 10, 11, 12)
	for i in 6:
		var u := Vector2.from_angle(TAU * (i + .5) / 6)
		b.namlu(u.x * .058, .03 + u.y * .058, -.206, -.045, .027, Color("66776d"), 10, 11, 7)
		b.namlu(u.x * .058, .03 + u.y * .058, -.045, -.041, .019, Color("c9a24a"), 10, 11, 6)
	b.namlu(0, .03, -.212, -.2, .066, kr, 10, 11, 12)
	b.namlu(0, .03, -.05, -.035, .07, kr, 10, 11, 12)
	kt.call(0, .118, -.12, .022, .014, .27, kr, 11)
	for i in 8: kt.call(0, .127, -.235 + i * .032, .024, .006, .014, kr.lightened(.08), 11)
	kt.call(0, .15, -.05, .03, .04, .05, kr, 11)
	kt.call(0, .152, -.077, .022, .028, .003, Color("d8605a"), 11, 6)
	_kesit(b, [[.02, .02], [-.034, .02], [-.012, -.105], [.044, -.1], [.036, -.02]], .036, kr, 11)
	_kesit(b, [[-.225, .01], [-.265, .01], [-.27, -.085], [-.235, -.085]], .03, kr, 11)
	b.namlu(0, .045, -.036, .16, .014, kr, 10, 11, 8)
	_kesit(b, [[.09, .062], [.21, .068], [.21, -.07], [.185, -.07], [.13, .02], [.09, .025]], .034, Color("313a46"), 11)
	kt.call(0, .0, .22, .04, .14, .02, kr, 11)

## Yandan görünüşü (z, y) verilen parçayı w kalınlığında çıkarır.
static func _kesit(b, l: Array, w: float, renk: Color, g: int, t := 0, x := 0.0) -> void:
	var p := PackedVector2Array(l.map(func(q): return Vector2(q[0], q[1])))
	if Geometry2D.is_polygon_clockwise(p): p.reverse()
	var u := Geometry2D.triangulate_polygon(p)
	for s in [-1, 1]:
		for i in range(0, u.size(), 3):
			var q := [0, 1, 2].map(func(m): return Vector3(x + s * w * .5, p[u[i + m]].y, p[u[i + m]].x))
			if ((q[2] - q[0]).cross(q[1] - q[0])).x * s < 0: q.reverse()
			b.dort(q[0], q[1], q[2], q[2], renk, 10, t, g)
	var o := Vector2.ZERO
	for q in p: o += q / p.size()
	for i in p.size():
		var a := p[i]
		var c := p[(i + 1) % p.size()]
		var h := w * .5
		var q := [Vector3(x - h, a.y, a.x), Vector3(x + h, a.y, a.x), Vector3(x + h, c.y, c.x), Vector3(x - h, c.y, c.x)]
		var dis := (c - a).orthogonal()
		if Geometry2D.is_point_in_polygon((a + c) * .5 + dis.normalized() * .001, p): dis = -dis
		var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0])
		if n.z * dis.x + n.y * dis.y < 0: q.reverse()
		b.dort(q[0], q[1], q[2], q[3], renk.lightened(.06), 10, t, g)

## 2 piyade tüfeği (yerli 5,56 düzeni): iki parça gövde, boydan ray, yarıklı el kundağı, kavisli şarjör, ayarlı dipçik.
## Birime göre donanımı değişir: PÖH susturuculu, JÖH dürbünlü, JÖAK kısa, destek birliği uzun namlulu.
static func _tufek(b, kum: Color, tip: String) -> void:
	var kt := func(x: float, y: float, z: float, w: float, h: float, l: float, r: Color, t := 0): b.kutu(Vector3(x, y, z), Vector3(w, h, l), r, 10, t, 2)
	var kr := Color("262d37")
	var ince: bool = tip in BALISTIK      # öbür birimler tüfeği seyrek taşır, ağı hafif kalır
	var uz: float = {"soldier": .07, "komando": .07, "joak": -.05}.get(tip, 0.0)      # kundak ve namlu farkı
	# gövde
	_kesit(b, [[.052, .008], [.052, .052], [-.15, .052], [-.15, -.012], [-.055, -.016], [-.02, .0]], .034, kum, 2, 6)
	_kesit(b, [[.062, .052], [.062, .088], [.045, .098], [-.152, .098], [-.152, .052]], .036, kum.lightened(.05), 2, 6)
	kt.call(.0185, .073, -.075, .003, .02, .055, SIYAH)
	kt.call(.0185, .062, -.075, .005, .006, .06, kum.darkened(.25))
	kt.call(-.019, .03, -.055, .005, .02, .014, kr)
	for s in [-1, 1]:
		kt.call(s * .019, .024, .012, .005, .01, .022, kr)
		kt.call(s * .018, .03, -.14, .004, .012, .012, kum.darkened(.3))
	kt.call(0, .092, .066, .046, .01, .016, kr)
	# el kundağı: sekizgen, yanlarda ve altta yarıklar
	var on := -.37 - uz
	b.namlu(0, .068, on, -.152, .031, kum.lightened(.09), 10, 2, 8, 0)
	if ince: for i in roundi((-.17 - on) / .05):
		var z := -.182 - i * .05
		for s in [-1, 1]: kt.call(s * .03, .068, z, .004, .011, .03, SIYAH)
		kt.call(0, .038, z, .011, .004, .03, SIYAH)
	# boydan ray ve dişleri
	kt.call(0, .101, (on + .05) * .5, .02, .008, .05 - on, kr, 6)
	if ince: for i in roundi((.04 - on) / .02): kt.call(0, .1075, .036 - i * .02, .022, .006, .011, kr.lightened(.1), 6)
	# namlu, gaz bloğu, alev gizleyen ya da susturucu
	b.namlu(0, .068, on - .09, on, .0105, Color("4a5563"), 10, 2, 8)
	if tip in ["special", "joak"]:
		b.namlu(0, .068, on - .2, on - .04, .022, kr, 10, 2, 10)
		for i in 3: b.namlu(0, .068, on - .19 + i * .05, on - .183 + i * .05, .0235, kr.lightened(.12), 10, 2, 10)
	else:
		b.namlu(0, .068, on - .145, on - .09, .016, kr, 10, 2, 8)
		for i in 3: b.namlu(0, .068, on - .138 + i * .017, on - .132 + i * .017, .0175, Color("566272"), 10, 2, 8)
	# şarjör: öne kavisli, kaburgalı
	_kesit(b, [[-.052, -.01], [-.12, -.01], [-.13, -.075], [-.152, -.142], [-.098, -.16], [-.07, -.085]], .025, kum.darkened(.3) if tip != "joh" else Color("6d6748"), 2)
	if ince: for i in 3: kt.call(0, -.05 - i * .032, -.094 - i * .011, .028, .006, .05, kr)
	_kesit(b, [[-.094, -.158], [-.156, -.138], [-.16, -.15], [-.097, -.17]], .03, kr, 2)
	# kabza ve tetik köprüsü
	_kesit(b, [[.03, .008], [-.016, .008], [.004, -.092], [.052, -.086], [.042, -.03]], .03, kr, 2)
	if ince: for i in 3: kt.call(0, -.03 - i * .02, .021 + i * .005, .032, .005, .03, SIYAH)
	kt.call(0, -.026, -.034, .008, .005, .045, kr)
	kt.call(0, -.008, -.028, .006, .024, .006, METAL, 6)
	# dipçik: tüp üstünde ayarlı, altı boşaltılmış
	b.namlu(0, .068, .06, .2, .0145, kr, 10, 2, 8)
	_kesit(b, [[.105, .092], [.225, .092], [.235, .08], [.235, -.052], [.205, -.052], [.17, .02], [.105, .04]], .034, kum, 2)
	_kesit(b, [[.235, .092], [.25, .085], [.25, -.055], [.235, -.06]], .036, kr, 2)
	kt.call(0, .03, .18, .036, .012, .03, SIYAH)
	# nişangâh
	match tip:
		"joh", "soldier", "komando":
			b.namlu(0, .142, -.13, .03, .0145, kr, 10, 2, 9)
			b.namlu(0, .142, -.18, -.125, .022, kr, 10, 2, 10)
			b.namlu(0, .142, -.183, -.179, .018, Color("5f9fc4"), 10, 2, 10)
			b.namlu(0, .142, .02, .055, .019, kr, 10, 2, 10)
			kt.call(0, .162, -.05, .016, .018, .02, kr)
			kt.call(.02, .142, -.05, .018, .016, .02, kr)
			for z in [-.095, -.01]: kt.call(0, .12, z, .026, .026, .016, kr)
		_:
			kt.call(0, .118, -.08, .034, .014, .07, kr)
			for s in [-1, 1]: kt.call(s * .017, .143, -.09, .004, .04, .045, kr)
			kt.call(0, .164, -.09, .038, .005, .05, kr)
			kt.call(0, .143, -.108, .03, .034, .002, Color("c9564f"), 6)
			b.namlu(0, .14, -.035, .035, .019, kr, 10, 2, 10)
			b.namlu(0, .14, .034, .037, .015, Color("5f9fc4"), 10, 2, 10)
			kt.call(0, .116, 0, .02, .02, .03, kr)
	if not ince: return
	# ön kabza, fener, lazer
	_kesit(b, [[-.255, .04], [-.29, .04], [-.3, -.03], [-.272, -.03]], .024, kr, 2)
	b.namlu(.04, .075, on + .01, on + .08, .013, kr, 10, 2, 8)
	b.namlu(.04, .075, on + .006, on + .011, .011, Color("e6f2f8"), 10, 2, 8)
	kt.call(0, .124, on + .07, .034, .024, .06, kum.darkened(.2))
	kt.call(.008, .126, on + .039, .008, .008, .003, Color("7dff8a"), 6)

## 2 şüphelinin tüfeği: ahşap kundaklı, kavisli şarjörlü eski piyade tüfeği.
static func _kalas(b) -> void:
	var kt := func(x: float, y: float, z: float, w: float, h: float, l: float, r: Color, t := 0): b.kutu(Vector3(x, y, z), Vector3(w, h, l), r, 10, t, 2)
	var cl := Color("2b3038")
	var ah := Color("8a5228")
	_kesit(b, [[.075, .012], [.075, .06], [.06, .078], [-.13, .082], [-.15, .07], [-.15, .01]], .034, cl, 2, 6)
	for i in 4: kt.call(0, .08, .04 - i * .04, .03, .006, .008, cl.lightened(.12), 6)
	kt.call(.018, .058, -.04, .003, .014, .09, SIYAH)
	kt.call(.026, .058, -.06, .02, .008, .012, METAL, 6)
	_kesit(b, [[-.15, .008], [-.15, .052], [-.3, .05], [-.3, .02], [-.24, .004]], .042, ah, 2)
	b.namlu(0, .078, -.3, -.155, .017, ah.lightened(.08), 10, 2, 8, 0)
	for i in 3: kt.call(0, .078, -.19 - i * .035, .036, .006, .014, SIYAH)
	b.namlu(0, .045, -.49, -.3, .0105, Color("4a5563"), 10, 2, 8)
	b.namlu(0, .076, -.36, -.3, .009, cl, 10, 2, 7)
	kt.call(0, .06, -.36, .02, .045, .022, cl, 6)
	_kesit(b, [[-.435, .04], [-.46, .04], [-.456, .11], [-.442, .11]], .012, cl, 2)
	b.namlu(0, .045, -.525, -.485, .015, cl, 10, 2, 7)
	kt.call(0, .094, -.135, .02, .02, .05, cl)
	_kesit(b, [[-.045, .01], [-.11, .01], [-.128, -.05], [-.165, -.115], [-.2, -.15], [-.16, -.178], [-.112, -.135], [-.072, -.06]], .026, Color("33383f"), 2, 6)
	for q in [[-.1, -.045], [-.122, -.085], [-.152, -.125]]: kt.call(0, q[1], q[0], .029, .007, .04, SIYAH)
	_kesit(b, [[.03, .012], [-.01, .012], [.014, -.085], [.056, -.078], [.044, -.03]], .03, ah.darkened(.25), 2)
	kt.call(0, -.018, -.034, .008, .005, .05, cl)
	kt.call(0, -.002, -.03, .006, .022, .006, METAL, 6)
	_kesit(b, [[.075, .055], [.25, .04], [.262, -.075], [.225, -.075], [.12, .005], [.075, .015]], .034, ah, 2)
	kt.call(0, -.02, .262, .037, .11, .01, cl)

## Çevik kalkanı: beş dilimli kavisli saydam levha, çerçeve, yazı bandı, kol kayışı.
## Elde tutulurken kolun ucunda yatay modellenir (dış yüz -y); silah kullanılırken sırta asılır.
static func _kalkan(b, jandarma: bool) -> void:
	var yazi := "JANDARMA" if jandarma else "POLİS"
	var bant := Color("2f4a2c") if jandarma else Color("1d3f8a")
	for sirt in [false, true]:
		var p := 0 if sirt else 6
		var gr := 60 if sirt else 3
		var o := Vector3(0, .9, .36) if sirt else Vector3(-.2, .545, 0)
		# u enine, v boyuna (üst +), d dışa
		var n := func(u: float, v: float, d: float) -> Vector3:
			var kv := d - u * u * .55
			return o + (Vector3(-u, v, kv) if sirt else Vector3(u, -kv, -v))
		var lev := func(u0: float, u1: float, v0: float, v1: float, d: float, r: Color, t := 0):
			var bol := 5 if u1 - u0 > .2 else 1
			for i in bol:
				var a := lerpf(u0, u1, float(i) / bol)
				var c := lerpf(u0, u1, float(i + 1) / bol)
				var q := [n.call(a, v0, d), n.call(c, v0, d), n.call(c, v1, d), n.call(a, v1, d)]
				b.dort(q[0], q[1], q[2], q[3], r, p, t, gr)
				if not b.cam: b.dort(q[3], q[2], q[1], q[0], r.darkened(.25), p, t, gr)
		b.cam = true
		lev.call(-.34, .34, -.53, .53, .0, Color("b4dcf0"))
		b.cam = false
		for w in [[-.35, .35, .5, .545], [-.35, .35, -.545, -.5], [-.355, -.32, -.54, .54], [.32, .355, -.54, .54]]:
			lev.call(w[0], w[1], w[2], w[3], .012, Color("2a323e"))
			lev.call(w[0], w[1], w[2], w[3], -.012, Color("2a323e"))
		lev.call(-.32, .32, -.2, .04, .01, bant)
		lev.call(-.32, .32, .04, .062, .012, Color.WHITE)
		lev.call(-.32, .32, -.222, -.2, .012, Color.WHITE)
		for c in [[-.27, .4], [.27, .4], [-.27, -.42], [.27, -.42]]: lev.call(c[0] - .02, c[0] + .02, c[1] - .02, c[1] + .02, .02, METAL, 6)
		var sut := yazi.length() * 4 - 1
		var px := minf(.52 / sut, .03)
		for i in yazi.length():
			var h: String = HARF[yazi[i]]
			for m in 3:
				# her sütunda üst üste gelen noktalar tek parça
				var j := 0
				while j < 5:
					if not (int(h[j]) >> (2 - m)) & 1:
						j += 1
						continue
					var j2 := j
					while j2 < 5 and (int(h[j2]) >> (2 - m)) & 1: j2 += 1
					var x := (sut * .5 - i * 4 - m) * px
					var ya := -.012 - j * .026
					var yb := -.012 - j2 * .026
					b.dort(n.call(x, ya, .02), n.call(x - px, ya, .02), n.call(x - px, yb, .02), n.call(x, yb, .02), Color.WHITE, p, 0, gr)
					j = j2
		if not sirt:
			for z in [-.1, .12]: b.kutu(Vector3(-.3, .59, z), Vector3(.17, .05, .05), Color("2a323e"), 6, 0, 3)

## Balistik kalkan: siyah ya da kum rengi kalın levha, üstte cam yarık, birim adı. Yalnız timin öncüsünde görünür.
static func _balistik(b, tip: String) -> void:
	var r: Color = {"joh": Color("5d5a3c"), "soldier": Color("4d5a31"), "komando": Color("4f5230")}.get(tip, Color("1c222b"))
	var n := func(u: float, v: float, d: float) -> Vector3: return Vector3(-.2 + u, .545 - (d - u * u * .5), -v)
	var lev := func(u0: float, u1: float, v0: float, v1: float, d: float, c: Color):
		var bol := 5 if u1 - u0 > .2 else 1
		for i in bol:
			var a := lerpf(u0, u1, float(i) / bol)
			var e := lerpf(u0, u1, float(i + 1) / bol)
			var q := [n.call(a, v0, d), n.call(e, v0, d), n.call(e, v1, d), n.call(a, v1, d)]
			b.dort(q[0], q[1], q[2], q[3], c, 6, 0, 3)
			if not b.cam: b.dort(q[3], q[2], q[1], q[0], c.darkened(.3), 6, 0, 3)
	lev.call(-.33, .33, -.62, .24, .0, r)
	lev.call(-.33, -.2, .24, .4, .0, r)
	lev.call(.2, .33, .24, .4, .0, r)
	lev.call(-.33, .33, .4, .54, .0, r)
	b.cam = true
	lev.call(-.2, .2, .24, .4, .0, Color("9cc4d6"))
	b.cam = false
	# sağ elde tabanca: kalkanın yanından ileri uzanır
	b.kutu(Vector3(.335, .47, -.03), Vector3(.036, .21, .045), Color("3a434f"), 7, 6, 3)
	b.kutu(Vector3(.335, .5, .0), Vector3(.032, .14, .03), Color("20262f"), 7, 0, 3)
	b.kutu(Vector3(.335, .55, .045), Vector3(.034, .05, .1), Color("20262f"), 7, 0, 3)
	for w in [[-.35, .35, .52, .56], [-.35, .35, -.64, -.6], [-.36, -.32, -.62, .55], [.32, .36, -.62, .55]]: lev.call(w[0], w[1], w[2], w[3], .014, r.darkened(.35))
	var ad: String = {"special": "PÖH", "joh": "JÖH", "joak": "JÖAK"}.get(tip, "JANDARMA")
	var sut := ad.length() * 4 - 1
	var px := minf(.44 / sut, .034)
	for i in ad.length():
		var h: String = HARF[ad[i]]
		for m in 3: for j in 5:
			if not (int(h[j]) >> (2 - m)) & 1: continue
			var x := (sut * .5 - i * 4 - m) * px
			b.dort(n.call(x, .1 - j * px * 1.15, .016), n.call(x - px, .1 - j * px * 1.15, .016), n.call(x - px, .1 - (j + 1) * px * 1.15, .016), n.call(x, .1 - (j + 1) * px * 1.15, .016), Color("e9eef2"), 6, 0, 3)

## Kişi numarasından görünüş farkı: ten ve topuz, gözlük, sakal, kısa kol bitleri.
static func fark(no: int) -> Vector2i:
	var h := (no * 2654435761) & 0xffffffff
	var topuz := 1 if (h >> 5) % 10 < 3 else 0
	var v := topuz | (2 if (h >> 9) % 10 < 3 else 0) | (4 if not topuz and (h >> 13) % 10 < 4 else 0) | (8 if (h >> 17) % 10 < 5 else 0)
	return Vector2i(v, (h >> 21) % 4)
