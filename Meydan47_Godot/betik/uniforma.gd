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
	"police": ["3a78dc", "16233d", "kep", "", ["yelek", "kemer", "telsiz"], "17243c", "POLİS", []],
	"shield": ["1e3158", "141d30", "cevik", "kalkan", ["zirh", "kemer", "maske"], "0f1722", "ÇEVİK", []],
	"rapid": ["2f66c4", "1a2740", "cevik_acik", "kalkan", ["zirh", "kemer"], "3b4a5e", "POLİS", []],
	"crisis": ["17837a", "1c2a36", "cevik", "kalkan", ["zirh", "kemer", "fosforkol"], "21343f", "KRİZ", []],
	"special": ["2d3640", "232a33", "taktik", "tufek", ["plaka", "dizlik", "canta", "kilif", "kar"], "171d25", "ÖZEL", []],
	"yunus": ["c9302c", "14181f", "motor", "", ["motor", "bot"], "f4f7fb", "YUNUS", []],
	"traffic": ["cfe0f2", "18253f", "kasket_beyaz", "isaret", ["fosfor", "kemer_beyaz", "bot"], "d6ec2f", "TRAFİK", []],
	"liaison": ["eef3f8", "31425a", "kulaklik", "megafon", ["yelek", "kravat"], "10a08f", "İLETİŞİM", []],
	"soldier": ["66793a", "5c6d35", "mig", "tufek", ["plaka", "dizlik", "canta", "kilif"], "4c5a2c", "", ["66793a", "4a5a2b", "7f8a50", "3b4524"]],
	"gas": ["2c3a34", "20282a", "gazmaske", "gazatar", ["zirh", "kemer", "tup"], "3d5a4a", "GAZ", []],
	"responder": ["39424e", "242c37", "cevik_acik", "gazatar", ["plaka", "dizlik", "kilif"], "e58a26", "MÜDAHALE", []],
	"medic": ["f2f5f8", "1c2c4c", "saglik", "canta", ["saglik", "stetoskop"], "d62f3c", "112", []],
	"warden": ["94703f", "2f2a26", "kep_kahve", "", ["ceket", "palaska", "kemer", "fosforkol"], "6d5230", "BEKÇİ", []],
	"rescue": ["ef6a24", "2a323c", "baret", "", ["kosum", "canta", "dizlik"], "20272f", "ARAMA", []],
	"gendarme": ["7ea9da", "22314f", "jkep", "", ["yelek", "pazubant", "serit", "kemer_beyaz", "telsiz"], "24406e", "JANDARMA", []],
	"jasayis": ["56663c", "4c5a36", "jcevik", "kalkan", ["zirh", "pazubant", "kemer"], "2f3b26", "JANDARMA", ["56663c", "414e2c", "6f7c4d", "35402a"]],
	"joh": ["8a7a52", "7d6f4b", "taktik_kum", "tufek", ["plaka", "dizlik", "canta", "kilif", "kar_kum"], "5c5236", "JÖH", ["8a7a52", "6a5d3c", "a59668", "57502f"]],
	"eod": ["5f6b45", "56613f", "eod", "canta", ["bomba"], "46512f", "BOMBA", []],
	"civil": ["6b4a33", "2f4a78", "kisa", "", ["sivil", "telsiz"], "f0f3f6", "POLİS", []],
	"chief": ["1a2a4c", "16213a", "sef", "", ["ceket", "kravat", "apolet", "madalya"], "ffd257", "", []],
	"fire": ["b8862f", "a87a2a", "itfaiye", "hortum", ["itfaiye", "bot", "tup_sari"], "f2ef6a", "İTFAİYE", []],
	"k9": ["35557c", "2b3440", "kep", "", ["yelek", "kemer", "bilek"], "4b5a34", "K-9", []]}

## Teçhizat değiştirebilen birimler ve seçenekleri.
const DONANIMLI := ["shield", "rapid", "crisis", "jasayis", "gas", "responder"]

const HARF := {"P": "75744", "O": "75557", "L": "44447", "İ": "20222", "I": "22222", "S": "74717", "Ç": "74472", "E": "74647", "V": "55552", "K": "55655", "R": "75655", "Z": "71247", "Ö": "50757", "Y": "55222", "U": "55557", "N": "57755", "T": "72222",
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

static func ag(tip: String) -> ArrayMesh:
	var u: Array = BIRIM[tip]
	_b = Modeller.Bebek.new()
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
		b.kutu(Vector3(s * .14, .055, -.05), Vector3(.17, .11, .34), bot, D)
		b.boru(Vector3(s * .14, .06, .01), Vector3(s * .14, .34 if "bot" in par else .2, .01), Vector2(.095, .1), Vector2(.1, .11) if "bot" in par else Vector2(.09, .1), bot, D)
		b.boru(Vector3(s * .33, .85, 0), Vector3(s * .31, 1.0, 0), Vector2(.075, .08) * sis, Vector2(.09, .098) * sis, _r(g), K)
		b.boru(Vector3(s * .31, 1.0, 0), Vector3(s * .29, 1.16, 0), Vector2(.09, .098) * sis, Vector2(.1, .11) * sis, _r(g), K)
		b.boru(Vector3(s * .335, .65, 0), Vector3(s * .33, .89, 0), Vector2(.058, .062) * sis, Vector2(.075, .08) * sis, _r(g), E, 5 if tip in ["police", "gendarme", "traffic", "k9", "medic"] else 0)
		b.boru(Vector3(s * .335, .55, 0), Vector3(s * .335, .67, 0), Vector2(.055, .065), Vector2(.06, .065), GUMUS if tip == "traffic" else (Color("5b86b8") if tip == "medic" else SIYAH), E)
	b.boru(Vector3(0, .64, 0), Vector3(0, .8, 0), Vector2(.23, .15) * sis, Vector2(.245, .158) * sis, _r(g), 0, 0, 0, 10)
	b.boru(Vector3(0, .8, 0), Vector3(0, .98, 0), Vector2(.245, .158) * sis, Vector2(.262, .165) * sis, _r(g), 0, 0, 0, 10)
	b.boru(Vector3(0, .98, 0), Vector3(0, 1.19, 0), Vector2(.262, .165) * sis, Vector2(.29, .15) * sis, _r(g), 0, 0, 0, 10)
	b.boru(Vector3(0, 1.19, 0), Vector3(0, 1.24, 0), Vector2(.29, .15) * sis, Vector2(.12, .1), _r(g), 0, 0, 0, 10)
	# baş
	var ak := Color.WHITE
	b.boru(Vector3(0, 1.2, 0), Vector3(0, 1.31, 0), Vector2(.075, .075), Vector2(.075, .075), ak, 5, 3)
	b.boru(Vector3(0, 1.27, 0), Vector3(0, 1.4, -.01), Vector2(.11, .12), Vector2(.165, .175), ak, 5, 3, 0, 10)
	b.boru(Vector3(0, 1.4, -.01), Vector3(0, 1.52, 0), Vector2(.165, .175), Vector2(.155, .165), ak, 5, 3, 0, 10)
	b.boru(Vector3(0, 1.52, 0), Vector3(0, 1.6, .01), Vector2(.155, .165), Vector2(.08, .09), ak, 5, 3, 0, 10)
	for s in [-1, 1]:
		b.kutu(Vector3(s * .06, 1.42, -.18), Vector3(.032, .045, .012), Color("1c2430"), 5)
		b.kutu(Vector3(s * .165, 1.41, 0), Vector3(.03, .07, .05), ak, 5, 3)
	b.kutu(Vector3(0, 1.385, -.185), Vector3(.035, .05, .03), ak, 5, 3)
	# yaka
	if not bomba: b.boru(Vector3(0, 1.2, 0), Vector3(0, 1.27, 0), Vector2(.115, .1), Vector2(.1, .1), g.darkened(.2), 0, 0, 0, 8)
	for p in par: _parca(b, p, g, pn, vr, u, bant)
	_bas(b, u[2], g, vr)
	# kişi farkları: 40 topuz, 41 gözlük, 42 sakal
	var kapali: bool = u[2] in ["motor", "gazmaske", "eod", "taktik", "taktik_kum", "cevik", "jcevik"]
	if not kapali:
		b.boru(Vector3(0, 1.4, .17), Vector3(0, 1.5, .17), Vector2(.06, .05), Vector2(.05, .04), Color("3a2418"), 5, 0, 40, 7)
		b.boru(Vector3(0, 1.36, .05), Vector3(0, 1.5, .05), Vector2(.165, .14), Vector2(.17, .15), Color("3a2418"), 5, 0, 40, 9)
		b.kutu(Vector3(0, 1.425, -.188), Vector3(.25, .055, .02), SIYAH, 5, 0, 41)
		for s in [-1, 1]: b.kutu(Vector3(s * .16, 1.43, -.09), Vector3(.012, .02, .19), SIYAH, 5, 0, 41)
		b.boru(Vector3(0, 1.265, -.012), Vector3(0, 1.36, -.022), Vector2(.112, .125), Vector2(.15, .165), Color("2c1d14"), 5, 0, 42, 9)
	_esyalar(b, tip, u, vr)
	return b.st.commit()

static func _parca(b, p: String, g: Color, pn: Color, vr: Color, u: Array, bant: Callable) -> void:
	match p:
		"yelek":
			b.boru(Vector3(0, .8, 0), Vector3(0, 1.17, 0), Vector2(.285, .195), Vector2(.265, .175), vr, 0, 0, 0, 10)
			for s in [-1, 1]: b.kutu(Vector3(s * .16, 1.2, 0), Vector3(.075, .04, .3), vr, 0)
			for x in [-.13, 0, .13]: b.kutu(Vector3(x, .87, -.205), Vector3(.1, .11, .05), vr.lightened(.12), 0)
			b.kutu(Vector3(.1, 1.08, -.19), Vector3(.13, .06, .02), GUMUS, 0)
			b.kutu(Vector3(0, .99, 0), Vector3(.578, .035, .37), GUMUS, 0)
			_yazi(u[6], 1.085, .196, .42, .1, Color.WHITE)
		"zirh":
			# kaburga plakaları, omuzluk, dirseklik, uyluk ve kaval koruması
			b.boru(Vector3(0, .76, 0), Vector3(0, .97, 0), Vector2(.295, .205), Vector2(.305, .215), vr, 0, 0, 0, 10)
			b.boru(Vector3(0, .98, 0), Vector3(0, 1.19, 0), Vector2(.32, .225), Vector2(.29, .19), vr.lightened(.07), 0, 0, 0, 10)
			for x in [-1, 1]: b.kutu(Vector3(x * .1, .88, -.21), Vector3(.17, .13, .04), vr.lightened(.12), 0)
			b.kutu(Vector3(0, 1.08, -.225), Vector3(.36, .13, .04), vr.lightened(.16), 0)
			b.kutu(Vector3(0, .7, -.17), Vector3(.2, .17, .05), vr, 0)
			_yazi(u[6], 1.09, .235, .46, .11, Color.WHITE)
			_yazi(u[6].substr(0, 5) if u[6].length() < 7 else "J", 1.08, -.25, .3, .075, Color.WHITE)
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
			if u[6] != "": _yazi(u[6], 1.1, .236 if not "canta" in u[4] else .345, .36, .085, Color.WHITE)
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
			b.kutu(Vector3(.255, .63, 0), Vector3(.07, .2, .12), SIYAH if p == "kemer" else Color("dfe5eb"), 0)
			b.kutu(Vector3(-.24, .67, -.06), Vector3(.06, .1, .09), SIYAH, 0)
			b.kutu(Vector3(-.12, .67, .17), Vector3(.1, .09, .05), SIYAH, 0)
		"telsiz":
			b.kutu(Vector3(-.17, 1.13, -.19), Vector3(.06, .12, .05), SIYAH, 0)
			b.kutu(Vector3(-.155, 1.23, -.19), Vector3(.012, .1, .012), SIYAH, 0)
		"maske": b.boru(Vector3(0, 1.26, -.01), Vector3(0, 1.4, -.012), Vector2(.12, .13), Vector2(.17, .18), Color("10161f"), 5, 0, 0, 10)
		"kar", "kar_kum":
			# kar maskesi: yalnız göz çizgisi açık
			var r := Color("141a21") if p == "kar" else Color("6a5d3e")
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
			var r := Color("14264a") if k == "kep" else Color("6d5230")
			h.call(1.5, 1.6, Vector2(.175, .185), Vector2(.17, .18), r)
			h.call(1.6, 1.66, Vector2(.17, .18), Vector2(.08, .09), r)
			b.kutu(Vector3(0, 1.505, -.225), Vector3(.24, .022, .17), r.darkened(.3), 5)
			b.kutu(Vector3(0, 1.57, -.18), Vector3(.08, .07, .02), Color("ffd257"), 5)
		"kasket_beyaz", "sef", "jkep":
			var r: Color = {"kasket_beyaz": Color("f4f7fb"), "sef": Color("1a2a4c"), "jkep": Color("2a4b86")}[k]
			h.call(1.49, 1.56, Vector2(.176, .186), Vector2(.18, .19), Color("c62630") if k == "jkep" else SIYAH)
			h.call(1.56, 1.63, Vector2(.18, .19), Vector2(.235, .245), r)
			h.call(1.63, 1.66, Vector2(.235, .245), Vector2(.2, .21), r.lightened(.08))
			b.kutu(Vector3(0, 1.505, -.22), Vector3(.27, .025, .14), SIYAH, 5)
			b.kutu(Vector3(0, 1.6, -.225), Vector3(.09, .09, .03), Color("ffd257"), 5)
			if k == "sef": b.kutu(Vector3(0, 1.527, -.2), Vector3(.3, .02, .03), Color("ffd257"), 5)
		"cevik", "cevik_acik", "jcevik":
			var r := g.darkened(.1) if k == "cevik" else (Color("eef2f6") if k == "cevik_acik" else Color("4a5836"))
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
				b.boru(Vector3(0, 1.31, -.035), Vector3(0, 1.52, -.035), Vector2(.17, .2), Vector2(.19, .2), Color("9fd8f2"), 5, 0, 0, 10)
				b.kutu(Vector3(0, 1.41, -.238), Vector3(.24, .05, .01), Color("27445c"), 5)
				b.kutu(Vector3(0, 1.525, -.17), Vector3(.37, .045, .11), SIYAH, 5)
				b.kutu(Vector3(0, 1.3, -.17), Vector3(.24, .035, .1), SIYAH, 5)
		"taktik", "taktik_kum", "mig":
			var r: Color = {"taktik": Color("2a323b"), "taktik_kum": Color("8a7a52"), "mig": Color("5c6d35")}[k]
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
				for s in [-1, 1]: b.kutu(Vector3(s * .035, 1.63, -.27), Vector3(.05, .05, .13), SIYAH, 5)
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

## Eldeki eşyalar. Kol aşağı bakarken modellenir, ön kolla birlikte döner.
static func _esyalar(b, tip: String, u: Array, vr: Color) -> void:
	b.boru(Vector3(.335, .08, 0), Vector3(.335, .62, 0), Vector2(.026, .026), Vector2(.03, .03), Color("0b0f15"), 7, 0, 1, 6)
	b.boru(Vector3(.335, .5, .02), Vector3(.335, .52, .12), Vector2(.02, .02), Vector2(.02, .02), Color("0b0f15"), 7, 0, 1, 5)
	# tüfek
	var kum := Color("6e6140") if tip == "joh" else Color("12181f")
	b.kutu(Vector3(.32, .45, -.02), Vector3(.06, .42, .09), kum, 7, 0, 2)
	b.kutu(Vector3(.32, .2, -.02), Vector3(.05, .2, .06), kum.lightened(.08), 7, 0, 2)
	b.kutu(Vector3(.32, .06, -.02), Vector3(.026, .22, .026), Color("2c3947"), 7, 0, 2)
	b.kutu(Vector3(.32, .5, .08), Vector3(.05, .08, .16), Color("0b0f15"), 7, 0, 2)
	b.kutu(Vector3(.32, .4, -.09), Vector3(.04, .16, .05), Color("35424f"), 7, 0, 2)
	b.kutu(Vector3(.32, .7, -.02), Vector3(.05, .16, .1), kum, 7, 0, 2)
	# sprey
	b.boru(Vector3(.335, .42, 0), Vector3(.335, .6, 0), Vector2(.05, .05), Vector2(.05, .05), Color("c4331f"), 7, 0, 9, 7)
	b.boru(Vector3(.335, .37, 0), Vector3(.335, .42, 0), Vector2(.022, .022), Vector2(.05, .05), Color("11161d"), 7, 0, 9, 7)
	if tip in DONANIMLI:
		var c := Color("35557a") if tip != "jasayis" else Color("43563a")
		var kalkan := func(x: float, y: float, p: int, grup: int, dik: bool):
			# dik: sırta asılı kalkan. Elde tutulan kalkan kolun ucunda yatay modellenir.
			var k := func(dx: float, dy: float, dz: float, w: float, h: float, l: float, r: Color):
				if dik: b.kutu(Vector3(x + dx, y - dz, .33 - dy), Vector3(w, l, h), r, p, 0, grup)
				else: b.kutu(Vector3(x + dx, y + dy, dz), Vector3(w, h, l), r, p, 0, grup)
			k.call(0, 0, 0, .7, .035, 1.08, c)
			for s in [-1, 1]:
				k.call(s * .34, .01, 0, .045, .06, 1.1, SIYAH)
				k.call(0, .01, s * .53, .72, .06, .045, SIYAH)
			k.call(0, -.022, -.26, .54, .02, .3, Color("a9dcf4"))
			k.call(0, -.024, .17, .58, .02, .17, Color("f1f5f9"))
			k.call(0, -.03, .17, .44, .02, .07, Color("16305c") if tip != "jasayis" else Color("b3242e"))
		kalkan.call(-.2, .56, 6, 3, false)
		kalkan.call(0, .92, 0, 14, true)
		# plastik mermi tüfeği: turuncu namlu ve dipçik işaretleri
		b.kutu(Vector3(.32, .42, -.02), Vector3(.065, .5, .085), Color("1a2029"), 7, 0, 10)
		b.boru(Vector3(.32, .0, -.03), Vector3(.32, .2, -.03), Vector2(.034, .034), Vector2(.034, .034), Color("ff7d1f"), 7, 0, 10, 7)
		b.boru(Vector3(.32, .02, .02), Vector3(.32, .3, .02), Vector2(.026, .026), Vector2(.026, .026), Color("2c3947"), 7, 0, 10, 6)
		b.kutu(Vector3(.32, .26, .03), Vector3(.07, .13, .07), Color("ff7d1f"), 7, 0, 10)
		b.kutu(Vector3(.32, .72, .0), Vector3(.055, .14, .13), Color("ff7d1f"), 7, 0, 10)
		b.kutu(Vector3(.32, .52, .09), Vector3(.05, .07, .13), SIYAH, 7, 0, 10)
		# gaz atar: kısa kalın namlu, altı gözlü tambur
		b.boru(Vector3(.32, .06, -.02), Vector3(.32, .3, -.02), Vector2(.058, .058), Vector2(.058, .058), Color("3f4b44"), 7, 0, 11, 8)
		b.boru(Vector3(.32, .3, -.0), Vector3(.32, .47, -.0), Vector2(.105, .105), Vector2(.105, .105), Color("55655b"), 7, 0, 11, 6)
		b.kutu(Vector3(.32, .58, -.01), Vector3(.06, .24, .08), Color("1a2029"), 7, 0, 11)
		b.kutu(Vector3(.32, .73, .0), Vector3(.05, .12, .13), Color("1a2029"), 7, 0, 11)
		b.kutu(Vector3(.32, .55, .09), Vector3(.05, .07, .13), SIYAH, 7, 0, 11)
		b.boru(Vector3(.32, .05, -.02), Vector3(.32, .08, -.02), Vector2(.066, .066), Vector2(.066, .066), Color("8fd14f"), 7, 0, 11, 8)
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

## Kişi numarasından görünüş farkı: ten ve topuz, gözlük, sakal, kısa kol bitleri.
static func fark(no: int) -> Vector2i:
	var h := (no * 2654435761) & 0xffffffff
	var topuz := 1 if (h >> 5) % 10 < 3 else 0
	var v := topuz | (2 if (h >> 9) % 10 < 3 else 0) | (4 if not topuz and (h >> 13) % 10 < 4 else 0) | (8 if (h >> 17) % 10 < 5 else 0)
	return Vector2i(v, (h >> 21) % 4)
