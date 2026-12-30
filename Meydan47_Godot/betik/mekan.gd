class_name Mekan
## Görev mekânları. Her görev adına uyan bir ya da birkaç mekânda geçer; aynı mekân art arda gelmez.
## Mekân; orta alanın zeminini, kuzeydeki yapıyı, kenar eşyalarını ve çevredeki yapı adalarını belirler.
## Orta alan (yarıçap 11) ve güneydeki park yeri boş bırakılır; ekipler ve araçlar her yerde aynı kurallarla yürür.

## taban rengi, zemin türü, çevre adaların türü ("" ilçenin kendi dokusu), görünen ad
const VERI := {
	"meydan": ["9a9184", Doga.TAS, "", "Kent meydanı"],
	"carsi": ["a8947c", Doga.PLAK, "bina", "Kapalı çarşı önü"],
	"stadyum": ["737577", Doga.ASFALT, "", "Stadyum önü"],
	"gar": ["aaa69d", Doga.PLAK, "bina", "Gar önü"],
	"rihtim": ["96999a", Doga.BETON, "", "Rıhtım"],
	"konteyner": ["8b8f90", Doga.BETON, "konteyner", "Konteyner sahası"],
	"sanayi": ["8f8a81", Doga.BETON, "depo", "Sanayi sitesi"],
	"park": ["6a7f42", Doga.CIM, "park", "Şehir parkı"],
	"kavsak": ["74767a", Doga.ASFALT, "", "Kavşak"],
	"benzinlik": ["74767a", Doga.ASFALT, "", "Akaryakıt istasyonu"],
	"mahalle": ["9a8d7c", Doga.KILIT, "bina", "Mahalle arası"],
	"koy": ["97907f", Doga.PARKE, "koy", "Köy meydanı"],
	"yayla": ["c3ced6", Doga.CIM, "", "Yayla"],
	"avm": ["72757a", Doga.ASFALT, "bina", "AVM otoparkı"],
	"sahne": ["64783f", Doga.CIM, "park", "Konser alanı"],
	"santiye": ["8a7a60", Doga.TOPRAK, "bina", "Şantiye"],
	"hurda": ["7c7058", Doga.TOPRAK, "depo", "Hurdalık"],
	"fabrika": ["8a867e", Doga.BETON, "depo", "Terk edilmiş fabrika"],
	"depo": ["888c8d", Doga.BETON, "konteyner", "Lojistik deposu"],
	"otopark": ["72757a", Doga.ASFALT, "bina", "Katlı otopark"],
	"ciftlik": ["6f7a45", Doga.CIM, "koy", "Çiftlik"],
	"dagev": ["b9c3ca", Doga.CIM, "koy", "Dağ evi"],
	"banka": ["a39c8f", Doga.PLAK, "bina", "Banka avlusu"]}

const GOREV := {101: ["sahne"], 0: ["carsi"], 1: ["kavsak"], 3: ["otopark"], 4: ["fabrika"], 6: ["stadyum", "rihtim"], 8: ["park", "mahalle"], 10: ["depo"], 11: ["stadyum"], 12: ["kavsak"], 13: ["santiye"], 14: ["stadyum"],
	17: ["stadyum"], 18: ["carsi", "avm"], 19: ["konteyner"], 20: ["meydan"], 21: ["park"], 22: ["avm", "carsi"], 23: ["gar"], 24: ["kavsak", "benzinlik"], 25: ["sahne"], 26: ["depo"], 28: ["rihtim"], 29: ["meydan"],
	30: ["konteyner"], 31: ["meydan"], 32: ["konteyner"], 33: ["carsi"], 34: ["rihtim"], 36: ["park"], 37: ["mahalle"], 38: ["gar", "kavsak"], 39: ["konteyner"], 7: ["sanayi"], 40: ["benzinlik", "kavsak"], 42: ["koy"], 43: ["yayla"], 44: ["banka"],
	45: ["dagev"], 46: ["hurda"], 48: ["carsi"], 49: ["rihtim"], 50: ["mahalle"], 52: ["sanayi"], 91: ["depo"], 92: ["sanayi"], 53: ["park"], 54: ["gar"], 57: ["konteyner"], 58: ["stadyum"], 59: ["stadyum"], 60: ["stadyum"], 61: ["sahne"], 62: ["konteyner"],
	63: ["koy"], 64: ["koy"], 65: ["gar"], 66: ["rihtim"], 67: ["koy"], 68: ["yayla"], 69: ["koy", "yayla"], 70: ["ciftlik"],
	78: ["koy"], 79: ["mahalle"], 80: ["sanayi"], 82: ["park"], 83: ["konteyner"], 84: ["koy"], 15: ["mahalle"], 16: ["konteyner"]}
const OP := ["stadyum", "konteyner", "park", "gar", "sanayi", "meydan", "konteyner", "koy", "stadyum", "sanayi"]

## Görevin mekânı. Satırda saklanır, sahaya geri dönünce aynı yer kurulur.
static func sec(s) -> String:
	if s.op >= 0: return OP[s.op % OP.size()]
	if s.sokak != null or s.savunma != null: return ""
	if s.satir.has("mekan"): return s.satir.mekan
	var l: Array = GOREV.get(s.satir.id, ["meydan"])
	var son: String = Oyun.k.get("mekan_son", "")
	var y := l.filter(func(x): return x != son)
	var m: String = (y if not y.is_empty() else l).pick_random()
	s.satir.mekan = m
	Oyun.k.mekan_son = m
	return m

static func ad(m: String) -> String: return VERI[m][3] if VERI.has(m) else ""
static func deniz(m: String) -> bool: return m == "rihtim"

## Çevredeki yapı adasının türü. Yakın halka mekâna uyar, uzak adalar ilçenin dokusunda kalır.
static func ada(m: String, p: Vector2) -> String:
	if not VERI.has(m) or absf(p.x) > 60 or absf(p.y) > 60: return ""
	return VERI[m][2]
static func bos_ada(m: String, p: Vector2) -> bool:
	if deniz(m) and p.y < -20: return true
	return VERI.has(m) and m != "meydan" and absf(p.x) < 20 and p.y > -30 and p.y < -24

# --- Zemin -------------------------------------------------------------------

static func zemin(b, m: String, bolge: int, park: bool) -> void:
	OpYeri.detay(b, m, bolge == 2, bolge)
	if m == "meydan" or not VERI.has(m): return Sehir.meydan(b, bolge, park)
	var v: Array = VERI[m]
	var a := Doga.renk(v[0], v[1])
	if bolge == 2 and m != "yayla": a = Color(a.lerp(Color("b9c4cc"), .45), v[1])
	var ko := Color(a.darkened(.22), v[1])
	var boya := Doga.renk("d8d7cd", Doga.BOYA)
	var yer := func(x: float, z: float, w: float, l: float, y: float, r: Color): Sehir.yer(b, x, z, w, l, y, r)
	yer.call(0, -2.2 if m != "rihtim" else 0.0, 51, 49.6 if m != "rihtim" else 45.0, .018, a)
	if m in OpYeri.VERI: OpYeri.zemin(b, m, bolge == 2)
	match m:
		"carsi":
			for i in 6: yer.call(-25 + i * 10, 0, .5, 45, .021, Color(ko, Doga.TAS))
			for j in 6: yer.call(0, -21 + j * 8.4, 51, .5, .022, Color(ko, Doga.TAS))
			yer.call(0, -2, 7, 41, .024, Doga.renk("8f7560", Doga.PARKE))
			for s in [-1, 1]:
				yer.call(s * 3.6, -2, .4, 41, .026, Doga.renk("cbbda0", Doga.TAS))
				yer.call(s * 17.6, -14.6, 15.6, 9.6, .0235, Doga.renk("9c7a62", Doga.KILIT))
		"stadyum":
			for s in [-1, 1]:
				for i in 9: yer.call(s * (8 + i * 2.1), -17, .12, 5.2, .024, boya)
				yer.call(s * 16.4, -14.4, 17, .12, .024, boya)
			for i in 6: yer.call(0, -21 + i * 1.4, 9 - i * 1.1, .5, .025, Doga.renk("b23a34" if i % 2 else "d8d7cd", Doga.BOYA))
			_halka(b, Vector2(0, 0), 8.4, 8.1, Color("d8d7cd"))
			yer.call(0, 0, 16.2, .16, .024, boya)
		"gar":
			for i in 6: yer.call(-25 + i * 10, 0, .5, 45, .021, Color(ko, Doga.TAS))
			for j in 5: yer.call(0, -22 + j * 10, 51, .5, .022, Color(ko, Doga.TAS))
			for s in [-1, 1]: yer.call(s * 15, 3, 9.4, 9.4, .0205, Doga.renk("8f8578", Doga.KILIT))
			for s in [-1, 1]:   # tramvay rayları
				yer.call(0, -13.5 + s * 1.9, 51, 2.6, .024, Doga.renk("6f6d69", Doga.ASFALT))
				for r in [-.75, .75]: yer.call(0, -13.5 + s * 1.9 + r, 51, .14, .03, Color("9aa3aa"))
			yer.call(0, -10.1, 51, .35, .028, Color("e0b83a"))
		"rihtim":
			yer.call(0, -18.4, 51, 4.6, .021, Doga.renk("8d8778", Doga.PARKE))
			yer.call(0, -12.6, 51, .4, .024, Doga.renk("c9c4b6", Doga.TAS))
			yer.call(0, -21.7, 260, 2.4, .05, Doga.renk("a9a69c", Doga.TAS))
			yer.call(0, -20.2, 260, .3, .055, Color("e0b83a"))
			for r in [-17.6, -15.4]: yer.call(0, r, 51, .16, .026, Color("7d858b"))
		"konteyner":
			for s in [-1, 1]:
				for i in 4: yer.call(s * (10.5 + i * 4.6), -14, .16, 12, .024, Doga.renk("e0b83a", Doga.BOYA))
				yer.call(s * 9, 0, .22, 44, .024, Doga.renk("e0b83a", Doga.BOYA))
			for i in 9: yer.call(-8 + i * 2, -9.2, 1.0, .5, .025, Doga.renk("e0b83a" if i % 2 else "2a2f34", Doga.BOYA))
		"sanayi":
			yer.call(0, 14.6, 51, 15.4, .0195, Doga.renk("74767a", Doga.ASFALT))
			for s in [-1, 1]: for i in 3: yer.call(s * (9.4 + i * 5.4), -20.5, 3.4, .3, .026, Doga.renk("e0b83a", Doga.BOYA))
		"park", "sahne":
			var t := Doga.renk("b5a68a", Doga.KILIT)
			yer.call(0, 0, 5.4, 45, .024, t)
			if m == "park":
				yer.call(0, 0, 51, 4.2, .0245, t)
				_daire(b, Vector2(0, 0), 8.6, t, .026)
				_halka(b, Vector2(0, 0), 8.6, 8.2, Color("8a7a5e"))
				for s in [-1, 1]: _serit(b, [Vector2(s * 5, -5), Vector2(s * 8.2, -8.2), Vector2(s * 11.4, -13.4), Vector2(s * 15.4, -18.0), Vector2(s * 18, -22.4)], 2.5, t, .0235)
			else:
				yer.call(0, -13, 26, 16, .0235, Doga.renk("8b7c56", Doga.CIM))
				for s in [-1, 1]: yer.call(s * 9.5, 8, 3.2, 28, .024, t)
			yer.call(0, 15.5, 51, 15, .0238, Doga.renk("7a7770", Doga.ASFALT))
		"kavsak":
			for x in [-3.1, 3.1]: for i in 11: if absf(-22 + i * 4.4) > 7: yer.call(x * .02, -22 + i * 4.4, .18, 2.4, .026, boya)
			for i in 12: if absf(-24 + i * 4.4) > 7: yer.call(-24 + i * 4.4, 0, 2.4, .18, .026, boya)
			for s in [-1, 1]:
				for i in 11: 
					yer.call(-5.5 + i * 1.1, s * 8.4, .6, 2.6, .027, boya)
					yer.call(s * 8.4, -5.5 + i * 1.1, 2.6, .6, .027, boya)
				yer.call(s * 3.0, s * 10.6, 5.6, .4, .027, boya)
				yer.call(s * 10.6, -s * 3.0, .4, 5.6, .027, boya)
			for sx in [-1, 1]:   # köşe adaları
				b.kutu(sx * 18.2, 0, -17.0, 13.9, .12, 10.9, Color("c2c2bc"))
				b.kutu(sx * 18.2, 0, -17.0, 13.6, .13, 10.6, Doga.renk("a19c92", Doga.KILIT))
				b.kutu(sx * 18.4, .03, -17.2, 11.4, .14, 8.4, Doga.renk("66753f", Doga.CIM))
		"benzinlik":
			for i in 3: yer.call(-16.4, -20 + i * 4.6, 13, .16, .025, Doga.renk("e0b83a", Doga.BOYA))
			yer.call(-16.4, -14.5, 15.5, 12.5, .0215, Doga.renk("9b9d9c", Doga.BETON))
			for s in [-1, 1]: for i in 5: yer.call(16.5 + s * 0, -21 + i * 2.8, 5.2, .13, .025, boya)
			for i in 10: yer.call(0, -21 + i * 4.6, .16, 2.4, .025, boya)
		"mahalle":
			yer.call(0, 0, 8.6, 45, .021, Doga.renk("7f7568", Doga.PARKE))   # orta yol, iki yanı oluk taşı
			for s in [-1, 1]: yer.call(s * 4.45, 0, .34, 45, .024, Doga.renk("b9b2a4", Doga.TAS))
			yer.call(0, 14.8, 51, 15, .0225, Doga.renk("74767a", Doga.ASFALT))
			for s in [-1, 1]: yer.call(s * 18.5, -15.5, 12.6, 11.5, .026, Doga.renk("6b7d44", Doga.CIM) if s < 0 else Doga.renk("9c5642", Doga.ASFALT))
			_halka(b, Vector2(18.5, -15.5), 2.2, 2.0, Color("e9e4d8"))
			yer.call(18.5, -15.5, .14, 11.2, .032, Color("e9e4d8"))
		"koy":
			yer.call(0, 0, 11, 44, .022, Doga.renk("8c8270", Doga.TAS))
			for s in [-1, 1]:
				yer.call(s * 19.5, 2, 12, 41, .021, Doga.renk("8d7d5f", Doga.TOPRAK))
				yer.call(s * 22.4, 3, 6.4, 30, .0225, Doga.renk("6f7a45", Doga.CIM))
		"avm":
			for z in [-19.4, -13.6]:
				for i in 19: if absf(-25 + i * 2.8) > 5: yer.call(-25 + i * 2.8, z, .12, 4.8, .025, boya)
			for s in [-1, 1]:
				yer.call(s * 15.2, -16.5, 20, .12, .0255, boya)
				for z in [3.5, -3.5]: yer.call(s * 17, z, 14, .12, .025, boya)
			for i in 7: yer.call(-3.9 + i * 1.3, -20.6, .7, 3.2, .026, boya)
	if m in ["stadyum", "gar", "carsi", "avm", "kavsak", "mahalle", "park"] and bolge != 2 and m != "kavsak":
		for s in [-1, 1]: for z in ([-5.3, 5.3] if m in ["stadyum", "avm", "carsi", "gar"] else [5.3]): Doga.ada(b, s * 17.4, z, 12.4, 2.1)

static func _halka(b, o: Vector2, r1: float, r0: float, r: Color, y := .031) -> void:
	var m := Vector3(o.x, y, o.y)
	for i in 36:
		var u := Vector3(cos(i * TAU / 36), 0, sin(i * TAU / 36))
		var w := Vector3(cos((i + 1) * TAU / 36), 0, sin((i + 1) * TAU / 36))
		b.yuz(m + u * r1, m + w * r1, m + w * r0, m + u * r0, r)
## Kenarı düzensiz leke: çamur, kuru ot, dökülmüş toprak.
static func _leke(b, o: Vector2, rx: float, rz: float, c: Color, y: float, rs: RandomNumberGenerator) -> void:
	var p := []
	var f := rs.randf() * TAU
	for i in 18:
		var a := TAU * i / 18
		var k := 1.0 + .16 * sin(a * 3 + f) + .1 * sin(a * 5 + f * 2.0) + rs.randf_range(-.06, .06)
		p.append(Vector3(o.x + cos(a) * rx * k, y, o.y + sin(a) * rz * k))
	for i in 18: b.yuz(Vector3(o.x, y, o.y), p[i], p[(i + 1) % 18], p[(i + 1) % 18], c)
## Nokta dizisini izleyen şerit: patika, lastik izi.
static func _serit(b, l: Array, w: float, c: Color, y: float) -> void:
	var on := []
	for i in l.size():
		var d: Vector2 = (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized().orthogonal() * w * .5
		on.append([Vector3(l[i].x + d.x, y, l[i].y + d.y), Vector3(l[i].x - d.x, y, l[i].y - d.y)])
	for i in on.size() - 1:
		if (on[i + 1][0] - on[i][1]).cross(on[i][0] - on[i][1]).y > 0: b.yuz(on[i][1], on[i][0], on[i + 1][0], on[i + 1][1], c)
		else: b.yuz(on[i][0], on[i][1], on[i + 1][1], on[i + 1][0], c)
static func _daire(b, o: Vector2, r: float, c: Color, y: float) -> void:
	var m := Vector3(o.x, y, o.y)
	for i in 28:
		var u := Vector3(cos(i * TAU / 28), 0, sin(i * TAU / 28))
		var w := Vector3(cos((i + 1) * TAU / 28), 0, sin((i + 1) * TAU / 28))
		b.yuz(m + u * r, m + w * r, m, m, c)

# --- Yapılar -----------------------------------------------------------------

## ekle(ağ, yer, açı, ölçek): sahanın toplu çizim listesi. kuzey: önlem görevinde kapı yapısı sahadan gelir.
static func kur(s, m: String, ekle: Callable, kuzey: bool, gece: bool, kar: bool) -> void:
	# Operasyonda kalabalık iki kuşaktan yürür; eşya o kuşaklara konmaz. Dağda şehir eşyası olmaz.
	var bant := func(g: Mesh, p: Vector2, a: float, o: Vector3): if absf(p.y) > 4.5 and (p.y > -13.5 or p.y < -22.5): ekle.call(g, p, a, o)
	if not s._alp or m in ["koy", "yayla", "ciftlik", "dagev"]: Esya.donat(m if VERI.has(m) else "meydan", ekle if s.op < 0 else bant, gece, kar)
	if m == "meydan" or not VERI.has(m): return
	var b := Modeller.Kurucu.new()
	b.izle = true
	s.ayak_izi = b.iz
	var yazi := func(t: String, p: Vector3, boy: float, r := Color.WHITE):
		var l := Modeller._yazi(t, r, boy)
		l.position = p
		s.add_child(l)
	var bir := Vector3.ONE
	var agac := func(i: int, p: Vector2, o := 1.0): ekle.call(Modeller.agac(true) if kar else Doga.agac(i), p, i * 1.7, bir * o)
	if m in OpYeri.VERI: OpYeri.kur(s, m, b, ekle, yazi, gece, kar)
	if s.tur == "armed" and m in Liman.MEKANLAR: Liman.kur(b, ekle, yazi, m, gece, kar, int(s.satir.id) if s.satir != null else 0)
	match m:
		"carsi":
			for sx in [-1, 1]:
				for i in 4: ekle.call(Sehir.tezgah(i + (1 if sx > 0 else 0)), Vector2(sx * (12.6 + i * 3.1), -12.2), 0, bir * 1.15)
				for i in 4: ekle.call(Sehir.tezgah(i + 2), Vector2(sx * (12.6 + i * 3.1), -17.4), PI, bir * 1.15)
			if kuzey:
				_cephe(b, "b99468", 5.6, gece, func(x, _i): _kemer(b, x, -23.3, 2.3, 3.2, Color("4a3426"), Color("e2cfa6")))
				for x in [-22, -17, -12, -7.5, 7.5, 12, 17, 22]: b.koni(x, 5.7, -27.5, 2.2, 1.7, Color("6f7f86"), 10)
				_tak(b, "a37d54", 6.6)
				yazi.call("KAPALI ÇARŞI", Vector3(0, 7.5, -23.2), .02, Color("ffe7b0"))
			for z in [-19.5, -9.5]:   # renkli flamalar
				for i in 24: b.yuz(Vector3(-11.6 + i, 5.0 - sin(i / 23.0 * PI) * .9, z), Vector3(-11.1 + i, 5.0 - sin((i + .5) / 23.0 * PI) * .9, z), Vector3(-11.35 + i, 4.45 - sin(i / 23.0 * PI) * .9, z), Vector3(-11.35 + i, 4.45 - sin(i / 23.0 * PI) * .9, z), Color(["d8342f", "f0c23a", "2f7fe0", "3a9c5a"][i % 4]))
				for sx in [-1, 1]: b.kutu(sx * 11.8, 0, z, .12, 5.1, .12, Color("5a4a3c"))
		"stadyum":
			if kuzey:
				for sx in [-1, 1]:
					b.kutu(sx * 16.3, 0, -27.5, 19, 5.4, 6.5, Color("dfe5ea"))
					for i in 9: b.kutu(sx * (7.6 + i * 2.2), .2, -24.1, .35, 6.4, .5, Color("b23a34"))
					for i in 4: b.kutu(sx * 16.3, 5.4 + i * .9, -28.6 - i * .9, 19, .9, 5.0, Color("b23a34") if i % 2 else Color("e9edf0"))
					b.kutu(sx * 16.3, 11.2, -28.6, 20, .35, 8.6, Color("7c8a96"))
					for i in 5: b.kutu(sx * (7.6 + i * 4.3), 8.8, -31.5, .3, 2.6, .3, Color("7c8a96"))
					b.kutu(sx * 26.6, 0, -25, .6, 17, .6, Color("7d8c9b"))
					b.k = 2
					for i in 8: b.kutu(sx * 26.6 - 1.4 + (i % 4) * .92, 16.4 + (i / 4) * .9, -24.6, .7, .6, .12, Color("fff6cf"))
					b.k = 0
				_tak(b, "2a5fa8", 6.8)
				yazi.call("KENT STADI", Vector3(0, 7.7, -23.2), .022)
			for sx in [-1, 1]:
				b.kutu(sx * 12.5, 0, -20.6, 3.4, 2.5, 1.9, Color("2a5fa8"))   # gişe
				b.k = 1
				for i in 2: b.kutu(sx * 12.5 - .75 + i * 1.5, 1.0, -19.62, 1.1, .9, .06, Sehir.CAM)
				b.k = 0
				b.kutu(sx * 12.5, 2.5, -20.4, 4.0, .16, 2.8, Color("e9edf0"))
				for i in 4:
					b.kutu(sx * (9.6 + i * 4.8), 0, -10.4, .1, 5.6, .1, Color("c9d0d6"))
					b.kutu(sx * (9.6 + i * 4.8) + .55, 4.0, -10.4, 1.0, 1.5, .03, Color("b23a34") if i % 2 else Color("e8d24a"))
		"gar":
			if kuzey:
				_cephe(b, "c9b48c", 6.4, gece, func(x, _i): _kemer(b, x, -23.3, 2.0, 4.0, Sehir.CAM, Color("efe3c4")))
				_tak(b, "bda578", 8.6)
				b.kutu(0, 10.6, -26.5, 4.6, 3.6, 4.6, Color("c9b48c"))
				b.koni(0, 14.2, -26.5, 3.6, 2.6, Color("56646e"), 4)
				b.k = 2
				b.kutu(0, 11.3, -24.15, 2.2, 2.2, .08, Color("fff2cc"))
				b.k = 0
				b.kutu(0, 12.3, -24.06, .12, .95, .06, Color("22262b"))
				b.kutu(.35, 12.3, -24.06, .7, .12, .06, Color("22262b"))
				yazi.call("GAR", Vector3(0, 9.4, -23.1), .03, Color("fff0c9"))
			_tramvay(b, Vector2(-17.5, -15.4), Color("c23a3a"))
			_tramvay(b, Vector2(17.0, -11.6), Color("2f6fb0"))
			for sx in [-1, 1]:
				for i in 3: b.kutu(sx * (9 + i * 7.4), 0, -17.6, .16, 5.4, .16, Color("56646e"))
				b.kutu(sx * 16.4, 5.3, -13.5, 17, .04, .04, Color("2a2f34"))
				ekle.call(Sehir.durak(), Vector2(sx * 13.5, -8.6), 0, bir)
		"rihtim":
			b.kutu(0, -.6, -23.1, 260, .66, .5, Color("7d7a73"))
			for i in 17: 
				b.kutu(-40 + i * 5, .05, -22.2, .5, .55, .5, Color("2c3137"), .8)
				b.kutu(-40 + i * 5, .55, -22.2, .7, .16, .7, Color("2c3137"))
			_gemi(b, Vector2(-15, -30.5), 34, Color("28465f"), Color("a8382f"))
			_tekne(b, Vector2(13, -26.4), Color("e8e4d8"), Color("2f7fb0"))
			_tekne(b, Vector2(21, -26.2), Color("d9b34a"), Color("a8382f"))
			_tekne(b, Vector2(31, -27.4), Color("d9e2e6"), Color("3f7a56"))
			ekle.call(Sehir.vinc(), Vector2(17.5, -13.6), PI, bir * .9)
			for i in 3: ekle.call(Modeller.konteyner(i), Vector2(-19.5, -8.6 - i * 2.9), 0, bir)
			for i in 6: b.kutu(9.4 + (i % 3) * 1.1, .02 + (i / 3) * .7, -11.4 - (i % 2) * .3, .95, .68, .95, Color("9a7348") if i % 2 else Color("7f5f3c"))
			# fener
			b.kutu(52, 0, -40, 8, 1.2, 8, Color("8d8a82"))
			for i in 5: b.kutu(52, 1.2 + i * 2.2, -40, 3.0 - i * .25, 2.2, 3.0 - i * .25, Color("d8342f") if i % 2 else Color("f2efe6"), .92)
			b.k = 2
			b.kutu(52, 12.2, -40, 1.3, 1.3, 1.3, Color("fff2b0"))
			b.k = 0
			_su(s, Vector2(0, -98), Vector2(300, 150), gece)
		"konteyner":
			for sx in [-1, 1]:
				for i in 3:
					for y in 1 + (i + (1 if sx > 0 else 0)) % 3: _kont(b, Vector3(sx * (12.6 + i * 5.7), y * 2.24, -12.4), i + y + (2 if sx > 0 else 0))
					for y in 1 + (i * 2 + 1) % 3: _kont(b, Vector3(sx * (12.6 + i * 5.7), y * 2.24, -18.6), i * 2 + y)
			if kuzey:
				for sx in [-1, 1]:
					for i in 3: for y in 2 + (i + int(sx > 0)) % 3: _kont(b, Vector3(sx * (10.2 + i * 6.0), y * 2.24, -26.8), i * 3 + y)
				var sr := Color("d9a02e")   # köprülü vinç
				for x in [-7.4, 7.4]: for z in [-30.5, -23.5]: b.kutu(x, 0, z, .7, 13, .7, sr)
				for z in [-30.5, -23.5]: b.kutu(0, 13, z, 40, 1.0, .8, sr)
				b.kutu(4, 12.2, -27, 2.4, 1.6, 8, Color("56646e"))
				for x in [2.8, 5.2]: b.kutu(x, 7.4, -27, .06, 4.8, .06, Color("22262b"))
				_kont(b, Vector3(4, 5.2, -27), 1)
				yazi.call("LİMAN SAHASI", Vector3(0, 13.5, -23.0), .022, Color("2a2f34"))
		"sanayi":
			if kuzey:
				for sx in [-1, 1]:
					var r := Color("7f939e") if sx < 0 else Color("a1674c")
					b.kutu(sx * 16.3, 0, -27.5, 19, 6.2, 7, r)
					for i in 38: b.kutu(sx * 16.3 - 9.3 + i * .5, .2, -23.96, .1, 5.8, .08, r.darkened(.14))
					for i in 3:
						b.kutu(sx * (9.4 + i * 5.4), .9, -23.9, 3.4, 3.3, .2, Color("4a5a66"))
						for j in 7: b.kutu(sx * (9.4 + i * 5.4), 1.1 + j * .44, -23.78, 3.3, .06, .1, Color("667984"))
						b.kutu(sx * (9.4 + i * 5.4), 0, -23.2, 3.8, .9, 1.3, Color("9a978f"))
						for q in 2: b.kutu(sx * (9.4 + i * 5.4) - 1.6 + q * 3.2, .3, -22.5, .3, .5, .16, Color("1b1f24"))
					for i in 4: b.yuz(Vector3(sx * 16.3 - 9.5 + i * 4.75, 6.2, -31), Vector3(sx * 16.3 - 9.5 + i * 4.75, 8.0, -31), Vector3(sx * 16.3 - 9.5 + i * 4.75, 8.0, -24), Vector3(sx * 16.3 - 9.5 + i * 4.75, 6.2, -24), Sehir.CAM2)
					for i in 4: b.yuz(Vector3(sx * 16.3 - 9.5 + i * 4.75, 8.0, -31), Vector3(sx * 16.3 - 4.75 + i * 4.75, 6.2, -31), Vector3(sx * 16.3 - 4.75 + i * 4.75, 6.2, -24), Vector3(sx * 16.3 - 9.5 + i * 4.75, 8.0, -24), Color("56646e"))
					b.kutu(sx * 23, 6.2, -29, 1.4, 9, 1.4, Color("9c5a44"), .8)
				yazi.call("NAKLİYAT", Vector3(-16.3, 5.2, -23.7), .016)
				yazi.call("ANTREPO 3", Vector3(16.3, 5.2, -23.7), .016)
			for sx in [-1, 1]:
				for i in 5: _palet(b, Vector2(sx * (11.5 + i * 2.6), -17.8 + (i % 2) * 1.5), 1 + i % 3, i)
				for i in 6: b.kutu(sx * (22.6 + (i % 2) * .8), .0, -8.8 - (i / 2) * .85, .62, .95, .62, Color("2f6fb0") if i % 3 else Color("a8382f"))
			ekle.call(Doga.trafikte(13), Vector2(12.5, -12.2), PI / 2, bir)
			ekle.call(Doga.trafikte(14), Vector2(-14.5, -11.6), -PI / 2, bir)
		"park":
			for sx in [-1, 1]:
				for i in 5: agac.call(i + 2, Vector2(sx * (11.6 + i * 3.2), -20.4 + (i % 2) * 2.4), 1.2 + .1 * (i % 3))
				for i in 4: agac.call(i + 5, Vector2(sx * (23.4 - (i % 2) * 1.6), -14 + i * 3.7), 1.15)
				for i in 2: ekle.call(Sehir.bank(), Vector2(sx * 10.2, -5.4 + i * 9.4), PI / 2 * sx, bir)
			_daire(b, Vector2(-16.2, -11.0), 5.2, Color("8d8a82"), .05)   # gölet
			_daire(b, Vector2(-16.2, -11.0), 4.7, Color("3f7f93"), .07)
			for i in 9: b.koni(-16.2 + cos(i * .7) * 4.9, 0, -11 + sin(i * .7) * 4.9, .5, .45, Color("9a978f"), 5)
			_oyun(b, Vector2(16.6, -11.4))
			if kuzey:
				for sx in [-1, 1]:
					for i in 13: b.kutu(sx * (7.2 + i * 1.5), 0, -23.6, .1, 1.5, .1, Color("2c3a34"))
					b.kutu(sx * 16.2, 1.3, -23.6, 18.4, .1, .08, Color("2c3a34"))
					for i in 7: agac.call(i, Vector2(sx * (7.8 + i * 2.8), -26.5 - (i % 2) * 2.6), 1.5)
				_tak(b, "5f6f4c", 5.2)
				yazi.call("MİLLET PARKI", Vector3(0, 6.1, -23.2), .018)
		"sahne":
			if kuzey:
				b.kutu(0, 0, -27.5, 21, 1.5, 7.5, Color("22262d"))
				for x in [-10, 10]: for z in [-31, -24.4]: b.kutu(x, 0, z, .5, 9.5, .5, Color("8d98a3"))
				for z in [-31, -24.4]: b.kutu(0, 9.3, z, 21, .55, .5, Color("8d98a3"))
				b.kutu(0, 9.8, -27.6, 22, .25, 8, Color("2a2f38"))
				b.k = 2
				b.kutu(0, 2.6, -30.8, 14, 5.6, .15, Color("3a5fd0"))
				for i in 9: b.kutu(-8 + i * 2, 8.8, -24.3, .5, .5, .4, Color(["ff5a4a", "ffd257", "58c8ff"][i % 3]))
				b.k = 0
				for sx in [-1, 1]: for i in 4: b.kutu(sx * 8.4, 1.5 + i * 1.15, -25.2, 1.9, 1.1, 1.2, Color("15181d"))
				yazi.call("MİLLET BULUŞMASI" if s.konvoy != null else "KENT FESTİVALİ", Vector3(0, 6.2, -30.6), .026)
			for i in 9: b.kutu(-10 + i * 2.5, 0, -21.2, 2.3, 1.1, .1, Color("a9b3bb"))
			for sx in [-1, 1]:
				for i in 3:
					b.kutu(sx * (13 + i * 4.2), 0, -15.5, 2.8, 2.3, 2.4, Color(["c2453c", "e0a83a", "3f8a7a"][i]))
					b.kutu(sx * (13 + i * 4.2), 2.3, -15.0, 3.2, .14, 3.4, Color("f2ead8"))
					b.kutu(sx * (13 + i * 4.2), 1.0, -14.26, 2.2, .9, .06, Color("2b2420"))
				for i in 4: agac.call(i, Vector2(sx * (13 + i * 3.6), -8.4), 1.0)
		"kavsak":
			for sx in [-1, 1]:
				ekle.call(Doga.isik_direk(), Vector2(sx * 11.4, -11.0), 0.0 if sx < 0 else PI, bir)
				for i in 3: agac.call(i, Vector2(sx * (14.5 + i * 3.8), -17 + (i % 2) * 2.0), 1.1)
			if kuzey:   # üst geçit
				b.kutu(0, 5.4, -27.5, 64, .9, 7.4, Color("9a9b98"))
				for z in [-31.0, -24.0]:
					b.kutu(0, 6.3, z, 64, .8, .3, Color("b9bab6"))
					for i in 16: b.kutu(-30 + i * 4, 7.1, z, .1, .5, .1, Color("7d858b"))
				for x in [-24, -9.5, 9.5, 24]:
					b.kutu(x, 0, -27.5, 1.5, 5.4, 4.4, Color("8a8b88"))
					b.kutu(x, 4.4, -27.5, 2.2, 1.0, 6.4, Color("8a8b88"))
				for i in 5: _araba(b, Vector3(-26 + i * 12.5, 6.3, -29.0 if i % 2 else -26.2), Color(["b8c2ca", "a8382f", "2f4a6a", "e2dfd6", "4a5a4c"][i]))
				for p in [[-4.6, "← SAHİL"], [4.6, "MERKEZ →"]]:
					b.kutu(p[0], 6.0, -23.6, 6.2, 1.7, .16, Color("1f7a4a"))
					yazi.call(p[1], Vector3(p[0], 6.85, -23.45), .013)
		"benzinlik":
			var kz := Color("d8342f")
			b.kutu(-16.4, 4.6, -14.6, 14.5, .9, 9.6, Color("dfe3e5"))
			for i in 5: b.kutu(-22.2 + i * 2.9, 5.49, -14.6, .07, .03, 9.4, Color("a9b0b4"))
			b.kutu(-19.2, 5.5, -16.0, 1.6, .5, 1.2, Color("9aa2a7"))
			b.kutu(-16.4, 4.75, -9.75, 14.6, .5, .12, kz)
			b.kutu(-9.1, 4.75, -14.6, .12, .5, 9.6, kz)
			b.k = 2
			for i in 6: b.kutu(-20.6 + (i % 3) * 4.2, 4.56, -16.6 + (i / 3) * 4, 1.2, .05, .5, Color("fff6dc"))
			b.k = 0
			for i in 2:
				var x := -19.4 + i * 6.0
				b.kutu(x, 0, -14.6, 1.3, .2, 7.0, Color("b9b7b0"))
				for z in [-17.4, -11.8]: b.kutu(x, 0, z, .4, 4.6, .4, Color("dfe3e6"))
				for z in [-15.9, -13.3]:
					b.kutu(x, .2, z, .7, 1.7, 1.0, Color("eef1f3"))
					b.kutu(x, 1.9, z, .74, .3, 1.04, kz)
					for q in [-1, 1]: b.kutu(x + q * .37, 1.1, z, .03, .5, .7, Color("22303c"))
			b.kutu(-8.8, 0, -21.6, .5, 7.5, .5, Color("dfe3e6"))
			b.kutu(-8.8, 5.2, -21.6, 3.0, 3.4, .4, kz)
			yazi.call("PETROL\n47", Vector3(-8.8, 6.9, -21.36), .013)
			b.kutu(-18.6, 0, -22.0, 9, 3.2, 2.6, Color("eef1f3"))
			b.k = 1
			b.kutu(-18.6, .4, -20.68, 7.6, 2.1, .06, Sehir.CAM)
			b.k = 0
			b.kutu(-18.6, 2.6, -20.6, 9, .5, .2, kz)
			yazi.call("MARKET", Vector3(-18.6, 2.86, -20.46), .008)
			for i in 4: ekle.call(Doga.trafikte(i * 2 + 1), Vector2(16.5, -19.6 + i * 2.8), PI / 2, bir)
			ekle.call(Doga.trafikte(4), Vector2(-16.4, -14.6), 0, bir)
			for i in 5: agac.call(i, Vector2(21.5 + (i % 2) * 1.8, -20 + i * 3.4), 1.1)
			if kuzey: for sx in [-1, 1]: for i in 2: ekle.call(Sehir.bina(i * 3 + 2 + int(sx > 0), gece, kar), Vector2(sx * (11 + i * 9.6), -27.4), 0, bir)
		"mahalle":
			if kuzey: for sx in [-1, 1]:
				for i in 2:
					ekle.call(Sehir.bina(i * 5 + 3 + int(sx > 0) * 3, gece, kar), Vector2(sx * (11 + i * 9.4), -27.2), 0, bir)
					s.halk.bina(i * 5 + 3 + int(sx > 0) * 3, Vector2(sx * (11 + i * 9.4), -27.2), 0.0, false)
			_oyun(b, Vector2(-18.4, -15.4))
			for z in [-20.6, -10.4]:   # basket potaları
				b.kutu(18.5, 0, z, .16, 3.2, .16, Color("56646e"))
				b.kutu(18.5, 2.7, z + (.3 if z < -15 else -.3), 1.5, 1.0, .08, Color("eef1f3"))
				b.kutu(18.5, 2.75, z + (.6 if z < -15 else -.6), .5, .06, .5, Color("e0672a"))
			for sx in [-1, 1]:
				for i in 9: b.kutu(sx * 12.0, 0, -20.8 + i * 1.35, .06, 1.2, .06, Color("3f6a4a"))
				b.kutu(sx * 12.0, 1.1, -15.4, .06, .08, 10.9, Color("3f6a4a"))
				for i in 3: agac.call(i + 1, Vector2(sx * 24.2, -19 + i * 5.2), 1.05)
				ekle.call(Doga.trafikte(3 + int(sx > 0) * 4), Vector2(sx * 17.5, -7.4), PI / 2, bir)
			for i in 5: b.kutu(9.6, 0, -21 + i * .85, .7, 1.05, .62, Color(["3f7a56", "56646e", "2f6fb0"][i % 3]))
		"koy":
			if kuzey: 
				_cami(b, Vector2(15.5, -27.5), kar)
				for i in 2: ekle.call(Sehir.koyevi(i + 1, gece), Vector2(-12 - i * 9.2, -27), 0, bir)
			b.kutu(-16.5, 0, -11.5, 3.0, .9, 3.0, Color("8d8a82"))   # köy çeşmesi
			b.kutu(-16.5, .9, -11.5, 2.5, .05, 2.5, Color("4f8a9a"))
			b.kutu(-16.5, 0, -13.2, 3.2, 2.5, .5, Color("a5a198"))
			b.kutu(-16.5, 2.5, -13.2, 3.7, .3, .8, Color("7d7a73"))
			for i in 7: ekle.call(Sehir.cit(), Vector2(24.6, -19 + i * 3.0), PI / 2, bir)
			for i in 4: agac.call(i, Vector2(-23.6, -19 + i * 4), 1.1)
			for i in 3:
				b.kutu(18 + i * 1.7, 0, -12.6, 1.5, 1.1, 1.3, Color("c9a552"))
				if i < 2: b.kutu(18.8 + i * 1.7, 1.1, -12.6, 1.5, 1.1, 1.3, Color("bd9846"))
			OpYeri.traktor(b, Vector3(13.0, 0, -13.6), Color("3f7a3a"))
			ekle.call(Sehir.bank(), Vector2(-10.6, -9.0), 0, bir)
			ekle.call(Sehir.bank(), Vector2(10.6, -9.0), 0, bir)
		"yayla":
			for a in [[-15.5, -13, .5], [15, -16, -.5], [2, -25, .1]]: ekle.call(Sehir.koyevi(absi(int(a[0])), gece), Vector2(a[0], a[1]), a[2], bir)
			for i in 8: ekle.call(Sehir.cit(), Vector2(-12 + i * 3.4, -19.4), 0, bir)
			for i in 4: ekle.call(Sehir.cit(), Vector2(13.6, -8 + i * 3.0), PI / 2, bir)
			for i in 9: b.kutu(-10.8 - (i % 3) * .9, (.0 if i < 6 else .42), -6.4 - (i / 3) * .1, .4, .42, 3.0, Color("7a5638").lightened(.05 * (i % 3)))
			for a in [[11.5, -6.2], [16.5, -5], [18.5, -9.5]]:
				b.koni(a[0], 0, a[1], 1.3, 2.0, Color("c9a552"), 9, Color("eef3f6"))
		"avm":
			if kuzey:
				b.kutu(0, 0, -28, 46, 8.5, 7.0, Color("c9ced2"))
				b.k = 1
				b.kutu(0, .2, -24.4, 15, 7.4, .25, Color("5f8fa8"))
				for sx in [-1, 1]: for i in 4: b.kutu(sx * (10.4 + i * 3.8), .6, -24.45, 3.2, 2.9, .12, Sehir.CAM)
				b.k = 0
				for i in 9: b.kutu(-7 + i * 1.75, .2, -24.2, .12, 7.4, .12, Color("eef1f3"))
				for y in [2.6, 5.1]: b.kutu(0, y, -24.2, 15, .12, .12, Color("eef1f3"))
				b.kutu(0, 3.0, -22.9, 9, .25, 2.8, Color("a8382f"))
				for sx in [-1, 1]:
					for i in 4: b.kutu(sx * (10.4 + i * 3.8), 4.4, -24.42, 3.3, 2.6, .1, Color(["d8342f", "2f7fe0", "e0a92f", "3f8a7a"][(i + int(sx > 0)) % 4]))
					b.kutu(sx * 4.1, 0, -21.7, .3, 3.0, .3, Color("eef1f3"))
				yazi.call("MERKEZ 47 AVM", Vector3(0, 9.4, -24.4), .032, Color("e23b34") if not gece else Color("ff6a5a"))
			for i in 7: for sx in [-1, 1]: if (i * 3 + int(sx > 0)) % 4: ekle.call(Doga.trafikte(i * 2 + int(sx > 0)), Vector2(sx * (7.2 + i * 2.8), -19.2 if i % 2 else -13.8), PI if i % 3 else 0.0, bir * .97)
			for sx in [-1, 1]: for z in [-16.5]:
				b.kutu(sx * 15.2, 0, z, .2, 7, .2, Color("7d858b"))
				b.kutu(sx * 15.2, 6.9, z, 2.8, .15, .4, Color("7d858b"))
	var n := MeshInstance3D.new()
	n.mesh = b.bitir()
	s.add_child(n)

# --- Parçalar ----------------------------------------------------------------

## Yolun iki yanındaki simetrik cephe; açıklıklar f(x, sıra) ile çizilir.
static func _cephe(b, r: String, h: float, gece: bool, f: Callable) -> void:
	var c := Color(r)
	for sx in [-1, 1]:
		b.kutu(sx * 16.3, 0, -27.5, 19, h, 8, c)
		b.kutu(sx * 16.3, h, -27.5, 19.6, .35, 8.6, c.lightened(.2))
		b.kutu(sx * 16.3, 0, -23.4, 19.2, .7, .25, c.darkened(.25))
		for i in 5: f.call(sx * (8.8 + i * 3.7), i)
		for i in 6: b.kutu(sx * (6.95 + i * 3.7), 0, -23.35, .5, h, .3, c.lightened(.1))
		b.k = 2 if gece else 1
		for i in 5: b.kutu(sx * (8.8 + i * 3.7), h - 1.25, -23.42, 1.1, .8, .1, Sehir.ISIK if gece else Sehir.CAM)
		b.k = 0

## Yolu aşan kapı takı: araçlar altından geçer.
static func _tak(b, r: String, h: float) -> void:
	var c := Color(r)
	for sx in [-1, 1]:
		b.kutu(sx * 7.0, 0, -25, 1.5, h, 3.2, c)
		b.kutu(sx * 7.0, 0, -25, 1.8, .6, 3.5, c.darkened(.25))
	b.kutu(0, h, -25, 15.6, 1.8, 3.4, c)
	b.kutu(0, h + 1.8, -25, 16.2, .3, 3.8, c.lightened(.25))

static func _kemer(b, x: float, z: float, w: float, h: float, ic: Color, cer: Color) -> void:
	b.kutu(x, 0, z - .05, w + .4, h, .2, cer)
	b.kutu(x, 0, z + .04, w, h - .2, .12, ic)
	for i in 8:
		var a := PI * i / 8
		var c := PI * (i + 1) / 8
		var m := Vector3(x, h - .2, z + .1)
		b.yuz(m + Vector3(-cos(a) * w / 2, sin(a) * w / 2, 0), m + Vector3(-cos(c) * w / 2, sin(c) * w / 2, 0), m, m, ic)
		b.yuz(m + Vector3(-cos(a) * (w / 2 + .2), sin(a) * (w / 2 + .2), -.02), m + Vector3(-cos(c) * (w / 2 + .2), sin(c) * (w / 2 + .2), -.02), m + Vector3(-cos(c) * w / 2, sin(c) * w / 2, -.02), m + Vector3(-cos(a) * w / 2, sin(a) * w / 2, -.02), cer)

static func _kont(b, p: Vector3, i: int) -> void:
	var r := Color(["8f4a42", "48698a", "b08a4a", "4d7a6c", "7a7f86"][posmod(i, 5)])
	b.kutu(p.x, p.y, p.z, 5.4, 2.2, 2.4, r)
	for j in 9: b.kutu(p.x - 2.4 + j * .6, p.y + .1, p.z, .12, 2.0, 2.5, r.darkened(.18))

static func _araba(b, p: Vector3, r: Color) -> void: Kaporta.kopya(b, Doga.trafikte(int(absf(p.x * 3.0 + p.z)) % 13), p, r, Basis(Vector3.UP, PI / 2))
static func _tramvay(b, p: Vector2, r: Color) -> void:
	b.kutu(p.x, .35, p.y, 13.5, 1.0, 2.3, r)
	b.kutu(p.x, 1.35, p.y, 13.5, 1.3, 2.3, Color("eef1f3"))
	b.k = 1
	for i in 6: for z in [-1, 1]: b.kutu(p.x - 5.4 + i * 2.15, 1.5, p.y + z * 1.16, 1.7, .95, .05, Color("37505f"))
	b.k = 0
	b.kutu(p.x, 2.65, p.y, 13.0, .3, 2.0, Color("7d858b"))
	b.kutu(p.x, .3, p.y, .5, 2.3, 2.36, Color("3a4148"))
	b.kutu(p.x + 2, 2.9, p.y, .1, 2.3, .1, Color("2a2f34"))
	for x in [-4.6, 4.6]: b.kutu(p.x + x, 0, p.y, 2.0, .4, 1.9, Color("22262b"))

static func _gemi(b, p: Vector2, L: float, r: Color, alt: Color) -> void:
	for x in [[0, 7.6], [1, 6.9]]:
		var y0: float = -.6 + x[0] * 1.2
		var h := 1.2 if x[0] == 0 else 3.4
		b.kutu(p.x, y0, p.y, L - 7, h, 7.4, alt if x[0] == 0 else r)
		for s in [-1, 1]:
			var u := Vector3(p.x + s * (L / 2 + (1.5 if x[0] else .4)), y0 + h + (.6 if x[0] else 0.0), p.y)
			var d := Vector3(p.x + s * (L / 2 - .6 + x[0]), y0, p.y)
			var kx: float = p.x + s * (L - 7) / 2
			for z in [-1, 1]:
				var q := [Vector3(kx, y0, p.y + z * 3.7), d, u, Vector3(kx, y0 + h, p.y + z * 3.7)]
				if s * z < 0: q.reverse()
				b.yuz(q[3], q[2], q[1], q[0], alt if x[0] == 0 else r)
			var g := [Vector3(kx, y0 + h, p.y - 3.7), u, Vector3(kx, y0 + h, p.y + 3.7)]
			if s < 0: g.reverse()
			b.yuz(g[0], g[1], g[2], g[2], Color("8a8f86"))
	b.kutu(p.x, 4.0, p.y, L - 7, .12, 7.5, Color("d9dcd6"))
	b.kutu(p.x + L * .3, 4.1, p.y, 6, 4.8, 6.2, Color("eef0ec"))
	b.k = 1
	for y in [5.0, 6.8]: b.kutu(p.x + L * .3, y, p.y + 3.12, 5.2, .7, .06, Color("37505f"))
	b.kutu(p.x + L * .3 - 3.02, 7.0, p.y, .06, 1.0, 5.4, Color("37505f"))
	b.k = 0
	b.kutu(p.x + L * .3 + 1.4, 8.9, p.y, 1.8, 2.6, 1.8, Color("d8342f"), .9)
	for i in 4: for y in 1 + i % 2: _kont(b, Vector3(p.x - L * .33 + i * 5.7, 4.1 + y * 2.24, p.y + (1.2 if i % 2 else -1.0)), i + y)

static func _tekne(b, p: Vector2, r: Color, serit: Color) -> void:
	b.kutu(p.x, -.3, p.y, 5.0, 1.0, 2.1, r, 1.08)
	b.kutu(p.x, .45, p.y, 5.3, .22, 2.3, serit)
	b.koni(p.x - 3.2, -.2, p.y, 1.0, .9, r, 6)
	b.kutu(p.x + .8, .7, p.y, 1.8, 1.3, 1.5, Color("eef1f3"))
	b.kutu(p.x + .8, 2.0, p.y, 2.1, .12, 1.8, serit)
	b.kutu(p.x - .9, .6, p.y, .1, 3.0, .1, Color("7a5638"))

static func _palet(b, p: Vector2, n: int, i: int) -> void:
	b.kutu(p.x, 0, p.y, 1.5, .16, 1.3, Color("9a7348"))
	for y in n: for x in 2: b.kutu(p.x - .36 + x * .72, .16 + y * .62, p.y, .68, .6, 1.15, Color(["b08a5a", "a57c4c", "c9b48c", "6f8a9a"][(i + x + y) % 4]))

static func _oyun(b, p: Vector2) -> void:
	_daire(b, p, 4.4, Color("d2b06a"), .034)
	for s in [-1, 1]:   # salıncak
		b.kutu(p.x - 1.6 + s * 1.3, 0, p.y - 1.4, .1, 2.3, .1, Color("d8342f"))
		b.kutu(p.x - 1.6 + s * .55, .5, p.y - 1.4, .5, .06, .3, Color("2f7fe0"))
		for q in [-.2, .2]: b.kutu(p.x - 1.6 + s * .55 + q, .55, p.y - 1.4, .03, 1.7, .03, Color("56646e"))
	b.kutu(p.x - 1.6, 2.25, p.y - 1.4, 2.8, .12, .12, Color("d8342f"))
	b.kutu(p.x + 1.7, 0, p.y - .8, 1.2, 1.5, 1.2, Color("f0c23a"))   # kaydırak
	b.kutu(p.x + 1.7, 2.4, p.y - .8, 1.5, .1, 1.5, Color("2f7fe0"))
	for x in [-.55, .55]: b.kutu(p.x + 1.7 + x, 1.5, p.y - .8, .08, .9, .08, Color("d8342f"))
	b.yuz(Vector3(p.x + 1.3, 1.5, p.y - .2), Vector3(p.x + 2.1, 1.5, p.y - .2), Vector3(p.x + 2.1, .1, p.y + 2.2), Vector3(p.x + 1.3, .1, p.y + 2.2), Color("3a9c5a"))

static func _cami(b, p: Vector2, kar: bool) -> void:
	var t := Color("d5cdbb")
	var ku := Color("dfe6ea") if kar else Color("66767e")
	b.kutu(p.x, 0, p.y, 9.5, 5.0, 7.5, t)
	b.kutu(p.x, 5.0, p.y, 10, .35, 8, t.lightened(.2))
	b.kutu(p.x, 5.3, p.y, 6.2, 1.0, 6.2, t)
	for k in 5:
		var a := k * PI / 10
		var c := (k + 1) * PI / 10
		for i in 16:
			var f := func(o: float, y: float) -> Vector3: return Vector3(p.x + cos(o) * cos(y) * 3.1, 6.3 + sin(y) * 2.9, p.y + sin(o) * cos(y) * 3.1)
			b.yuz(f.call(i * TAU / 16, a), f.call((i + 1) * TAU / 16, a), f.call((i + 1) * TAU / 16, c), f.call(i * TAU / 16, c), ku)
	b.kutu(p.x, 9.1, p.y, .1, .9, .1, Color("d9a83a"))
	for i in 3: _kemer(b, p.x - 3 + i * 3, p.y + 3.8, 1.5, 2.6, Color("37505f") if i != 1 else Color("5a3a26"), t.lightened(.25))
	b.kutu(p.x - 6.2, 0, p.y + 2.6, 1.7, 5.4, 1.7, t)
	b.kutu(p.x - 6.2, 5.4, p.y + 2.6, 1.1, 8.0, 1.1, t.lightened(.1))
	b.kutu(p.x - 6.2, 11.4, p.y + 2.6, 1.9, .5, 1.9, t)
	b.koni(p.x - 6.2, 13.4, p.y + 2.6, .85, 2.8, ku, 8)

## Hareketli deniz yüzeyi.
static func _su(s, p: Vector2, o: Vector2, gece: bool, y := .06, dik := false) -> void:
	var m := PlaneMesh.new()
	m.size = o
	var sh := Shader.new()
	sh.code = """shader_type spatial;
uniform sampler2D doku : repeat_enable, filter_linear_mipmap;
uniform vec3 renk;
uniform bool dik = false;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
 float a = texture(doku, wp.xz * .035 + TIME * vec2(.006, .004)).a, b = texture(doku, wp.xz * .06 - TIME * vec2(.005, .008)).a;
 float d = a + b - 1.0;
 float kiyi = dik ? 1.0 - smoothstep(24.8, 28.5, wp.x + d * 2.0) : smoothstep(-27.5, -23.3, wp.z + d * 2.0);
 ALBEDO = renk * (1.0 + d * .4) + renk * smoothstep(.0, .5, d) * .45 + vec3(.32) * kiyi * smoothstep(.0, .16, d);
 ROUGHNESS = .14; SPECULAR = .6;
 float c = texture(doku, wp.xz * .21 + TIME * vec2(.02, -.013)).a - .5;
 NORMAL = normalize((VIEW_MATRIX * vec4((a - .5) * .16 + c * .1, 1.0, (b - .5) * .16 - c * .08, 0.0)).xyz);
}"""
	var mt := ShaderMaterial.new()
	mt.shader = sh
	mt.set_shader_parameter("doku", Doga.doku())
	mt.set_shader_parameter("dik", dik)
	mt.set_shader_parameter("renk", Vector3(.02, .055, .1) if gece else Vector3(.05, .17, .22))
	m.material = mt
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = Vector3(p.x, y, p.y)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(n)
