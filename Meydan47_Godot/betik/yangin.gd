class_name Yangin
extends RefCounted
## Yangın olayı. Yanabilen her yer bir noktadır: alev büyür, rüzgârla komşuya geçer, su görünce söner.
## Ekip kendiliğinden işe girişmez: kimin nereye su sıkacağına, kimin kurtarılacağına ve havadan suyun
## nereye düşeceğine oyuncu karar verir.

const HELI := 42
const UCAK := 43
const UCAKLAR := [43, 47]        # büyük ve küçük yangın uçağı
const KUCUK_UCAK_BEKLE := 22.0    # küçük uçak daha çabuk döner
const TANKER := 44                   # su tankeri: topu yoktur, yakınındaki araçları besler
const POMPA := [25, 26, 44, 45, 1]   # su taşıyan araçlar
const DEPO_KAT := {44: 3.5, 45: .75}  # deponun arazöze göre büyüklüğü
const MENZIL := 10.5                # hortumun ulaştığı uzaklık
const TOP_MENZIL := 19.0            # araç üstü su topu
const KOVA := 6.0                   # helikopter kovasının ıslattığı yarıçap
const HAT := Vector2(36, 10)        # uçağın su şeridi
const UCAK_HIZ := 26.0                 # atış geçişindeki hız
const UCAK_UZAK := 330.0               # bu kadar uzakta belirir ve kaybolur: ekranın çok dışında
const UCAK_BEKLE := 34.0
const KARISIM_SN := 110.0             # uçağın geciktirici karışımı bu kadar süre alevi tutar
const KARISIM := Color(.84, .2, .16)  # gerçek geciktirici gibi kırmızı: nereye atıldığı havadan görünür
const DOLUM := 11.0                 # araç deposunun dolma süresi
const ORMAN_X := 54
const ORMAN_Z0 := -86
const NX := 19                       # yanabilen noktaların sütun ve satır sayısı (6 m ara)
const NZ := 15
const MERDIVENLI := 26
const MERDIVEN_MENZIL := 29.0        # yükselen sepet öteki araçların yetişemediği yere sıkar
const YOL_BOSLUK := 5.0              # yol ortasından bu kadarı araçlarındır
const YANMA_R := 3.6                # alev bundan yakınsa araç hasar alır
const TUTUSMA := 75.0                # bu hasardan sonra araç alevden çıksa da yanmayı sürdürür
const ITFAIYE_YOL := [45, 25, 44]     # zirve görevinde yola çağrılabilen araçlar
const ETEK := -24.0                  # zirve görevinde bundan güneyi karadan ulaşılır
const OLCEK := 1.35                 # orman yangınının büyüklüğü: başlangıç alanı
const IRI := 1.35                   # alev ve dumanın görünen boyu
const EL_SN := 10.0                  # oyuncu helikoptere emir verince otomatik uçuş bu kadar susar
const KACIN := 4.6                  # itfaiyeci yanan noktaya bundan fazla yaklaşmaz
const KOVA_DOK := 2.2               # kovanın boşalma süresi
const ARAZI := {"yamac": "Yamaç", "vadi": "Vadi", "dag": "Dağ", "kanyon": "Kanyon", "sirt": "Sırt", "tepeler": "İki tepe", "zirve": "Zirve"}

var s: Saha
var orman := false
var hava_gorevi := false             # zirve görevi: yalnız helikopter ve uçak
var fabrika := false
var arazi := ""                      # orman arazisi: "yamac", "vadi", "dag"
var h := []                         # yanabilen noktalar
var tanklar := []
var evler := []                     # {p, ad, no, yandi}
var ruzgar := Vector2(0, 1)
var sert := 0.0                     # rüzgâr gücü 0-1
var hat = null                      # uçağın su bırakacağı şerit: {c, d}
var gol := Vector2(-78, -70)        # helikopterin su aldığı yer
var patlayan := 0
var _donus := 1e9
var _sn := 0.0
var _agac: Array = []               # ağaç türlerinin çoklu ağları; her nokta kendi ağaçlarını [tür, sıra] tutar
var _leke_gurultu: FastNoiseLite = null
var _yer: ImageTexture
var _yer_g: Image
var _yer_kirli := false
var _boya := {}
var yol_agi: AStar2D = null          # ormandaki toprak yollar; araçlar yalnız bunların üstünde gider
var _ocak := 0.0                     # sıradaki sıçrama ocağının zamanı
var _ocak_kalan := 0

func _init(sh: Saha) -> void:
	s = sh
	orman = s.q.get("orman", false)
	fabrika = s.q.get("fabrika", false)
	if orman: arazi = s.q.get("arazi", "yamac")
	hava_gorevi = s.q.get("hava", false)

# --- Arazi -------------------------------------------------------------------

## Zeminin yüksekliği. Yalnız çizim ve alevin tırmanışı bunu kullanır; yürüyüş düzlemde kalır.
## Güneydeki yol ve köy her arazide düzdür, gölet de düzlükte durur.
func yer_y(p: Vector2) -> float:
	if not orman: return 0.0
	var kuzey := clampf((-p.y - 3.0) / 14.0, 0.0, 1.0)
	if kuzey <= 0: return 0.0
	var h_ := 0.0
	match arazi:
		"yamac": h_ = clampf((-p.y - 5.0) / 86.0, 0.0, 1.5) * 16.0
		"vadi":
			h_ = smoothstep(7.0, 44.0, absf(p.x - dere_x(p.y))) * 17.0 * kuzey
		"kanyon":      # dar boğaz, dik duvarlar
			h_ = smoothstep(10.0, 30.0, absf(p.x - dere_x(p.y))) * 22.0 * kuzey
		"sirt":        # doğu-batı uzanan sırt: alev arkasından aşıp iner
			h_ = 17.0 * exp(-pow((p.y + 52.0) / 15.0, 2)) * kuzey
		"zirve":       # tek büyük doruk
			h_ = 26.0 * exp(-((p - Vector2(0, -50)) / Vector2(38, 32)).length_squared()) * kuzey
		"tepeler":     # iki yanda birer doruk, arada boyun
			var a: Vector2 = (p - Vector2(-37, -54)) / Vector2(21, 26)
			var b: Vector2 = (p - Vector2(37, -62)) / Vector2(21, 26)
			h_ = (19.0 * exp(-a.length_squared()) + 17.0 * exp(-b.length_squared())) * kuzey
		"dag":
			var a: Vector2 = (p - Vector2(-6, -62)) / Vector2(34, 32)
			var b: Vector2 = (p - Vector2(46, -84)) / Vector2(28, 30)
			h_ = (17.0 * exp(-a.length_squared()) + 10.0 * exp(-b.length_squared())) * kuzey
	h_ += sin(p.x * .19) * cos(p.y * .15) * .7 * kuzey
	if dereli(): h_ *= smoothstep(3.6, 7.0, absf(p.x - dere_x(p.y)))      # dere yatağı düz: su toprağın altında kalmaz
	return maxf(0.0, h_) * smoothstep(13.0, 30.0, p.distance_to(gol))

## Dibinden dere akan arazi.
func dereli() -> bool: return arazi == "vadi" or arazi == "kanyon"

## Vadinin dibinden kıvrılarak akan dere.
func dere_x(z: float) -> float: return sin(z * .07) * 5.0

# --- Toprak yollar -------------------------------------------------------------


## Orman yolunun x'i: araziye uyarak kıvrılır. Vadide derenin kıyısını izler.
func yol_x(z: float) -> float:
	if dereli(): return dere_x(z) + 7.0 + sin(z * .19 + 2.1) * 1.6
	return sin(z * .085) * 12.0 + sin(z * .23) * 2.4

## Güneydeki ana yol ve ormana giren tek toprak yol; iki cepheli yangında bir de çatal.
var _yollar := []
func yollar() -> Array:
	if not _yollar.is_empty(): return _yollar
	var ana := []
	var xs := [-54.0, -46.0, -38.0, -30.0, -23.0, -15.0, -8.0, 0.0, 8.0, 15.0, 23.0, 30.0, 38.0, 46.0, 54.0, yol_x(4)]
	xs.sort()
	for x in xs: ana.append(Vector2(x, 4))
	_yollar.append(ana)
	var iz := []
	for i in (11 if hava_gorevi else 37):
		var z := 4.0 - i * 2.5
		iz.append(Vector2(yol_x(z), z))
	_yollar.append(iz)
	if s.q.get("cephe", 1) == 2:
		var bas: Vector2 = iz[15]
		var catal := []
		for i in 15:
			var t := i / 14.0
			catal.append(bas.lerp(Vector2(-40, -68), t) + Vector2(0, sin(t * PI * 2) * 3.5))
		_yollar.append(catal)
	if s.q.get("cephe", 1) == 3:
		for hed in [Vector2(-40, -62), Vector2(40, -66)]:
			var bas: Vector2 = iz[12 if hed.x < 0 else 19]
			var catal := []
			for i in 15:
				var t := i / 14.0
				catal.append(bas.lerp(hed, t) + Vector2(0, sin(t * PI * 2) * 3.0))
			_yollar.append(catal)
	return _yollar

## p'nin yola en yakın noktası.
func yol_yakin(p: Vector2) -> Vector2:
	var en := 1e9
	var y := p
	for l in yollar():
		for i in l.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1])
			if q.distance_to(p) < en:
				en = q.distance_to(p)
				y = q
	return y

## p yola ne kadar yakın; ağaç ve maki yolun üstüne dikilmez.
func yol_uzak(p: Vector2) -> float: return yol_yakin(p).distance_to(p)

func _yol_agi_kur() -> void:
	yol_agi = AStar2D.new()
	var no := {}
	for l in yollar():
		var once := -1
		for p in l:
			var k := Vector2i((p * 10).round())
			if not no.has(k):
				no[k] = no.size()
				yol_agi.add_point(no[k], p)
			if once >= 0 and once != no[k]: yol_agi.connect_points(once, no[k])
			once = no[k]

const BANKET := 2.7              # aracın yol ortasından kenara yanaşma payı: yanından öteki geçer

func _yer_araclari(a: Dictionary) -> Array: return s.araclar.filter(func(o): return not o.hava and not is_same(o, a))

## Park yeri başka aracın üstüne gelmiyor mu (duracağı yere göre).
func _durak_bos(a: Dictionary, p: Vector2) -> bool:
	var L: float = s._olcu(a.tip).y
	return _yer_araclari(a).all(func(o): return o.hp.distance_to(p) > (L + s._olcu(o.tip).y) * .5 + 1.2)

## Aracın boyu kadar yolda (iki nokta geriden iki nokta ileriye) yolun ne kadar kıvrıldığı.
func _viraj(id: int) -> float:
	var kom := yol_agi.get_point_connections(id)
	if kom.size() != 2: return 0.0
	var q := yol_agi.get_point_position(id)
	var uc := []
	for k in kom:
		var once := id
		var n: int = k
		for i in 1:
			for x in yol_agi.get_point_connections(n):
				if x != once:
					once = n
					n = x
					break
		uc.append(yol_agi.get_point_position(n))
	return absf((q - uc[0]).angle_to(uc[1] - q))

## Yol noktasının kenarındaki boş durak; hedefe bakan kenar önce denenir. Boş yoksa null.
func _kenar(a: Dictionary, id: int, hed: Vector2):
	var q := yol_agi.get_point_position(id)
	var kom := yol_agi.get_point_connections(id)
	if kom.is_empty() or _viraj(id) > .5: return null      # virajda uzun gövde düz duramaz, ağaca taşar
	var yan := (yol_agi.get_point_position(kom[0]) - q).normalized().orthogonal()
	if yan.dot(hed - q) < 0: yan = -yan
	for m in [BANKET, -BANKET]:
		var p: Vector2 = q + yan * m
		if dereli() and p.y < -2 and absf(p.x - dere_x(p.y)) < 4.4: continue      # dereye inmez
		if _durak_bos(a, p): return p
	return null

## p'ye en yakın, alevden uzak yol kenarı: ambulans burada bekler.
func yol_duragi(p: Vector2) -> Vector2:
	if yol_agi == null: _yol_agi_kur()
	var l := Array(yol_agi.get_point_ids()).map(func(i): return yol_agi.get_point_position(i))
	l.sort_custom(func(x, z): return x.distance_squared_to(p) < z.distance_squared_to(p))
	var alev := yanan()
	for q in l:
		if alev.all(func(c): return c.yer.distance_to(q) > 8.0): return q
	return l[0]

## Yol ağından 'bas'tan 'son'a giden güzergâh.
func yoldan(bas: Vector2, son: Vector2) -> Array:
	if yol_agi == null: _yol_agi_kur()
	var yol := Array(yol_agi.get_point_path(yol_agi.get_closest_point(bas), yol_agi.get_closest_point(son)))
	# Geride kalan ilk noktaya dönüp gelmez.
	if yol.size() > 1 and bas.distance_to(yol[1]) < yol[0].distance_to(yol[1]): yol.remove_at(0)
	if yol.is_empty() or yol[-1].distance_to(son) > .1: yol.append(son)
	return yol

## Aracı yoldan p'ye en yakın boş yol kenarına yollar.
func yola_sur(a: Dictionary, p: Vector2) -> void:
	var l := Array(yol_agi.get_point_ids())
	l.sort_custom(func(x, z): return yol_agi.get_point_position(x).distance_squared_to(p) < yol_agi.get_point_position(z).distance_squared_to(p))
	var durak = null
	var id: int = l[0]
	for x in l:
		durak = _kenar(a, x, p)
		if durak != null:
			id = x
			break
	var yol := Array(yol_agi.get_point_path(yol_agi.get_closest_point(a.p), id))
	if yol.is_empty(): return
	# Geride kalan ilk noktaya dönüp gelmez.
	if yol.size() > 1 and a.p.distance_to(yol[1]) < yol[0].distance_to(yol[1]): yol.remove_at(0)
	var yon: Vector2 = yol[-1] - (yol[-2] if yol.size() > 1 else a.p)
	if durak != null:
		# Park yönü yolun yönüdür: çapraz duran gövde ağaçlara taşar.
		var kom := yol_agi.get_point_connections(id)
		var teget := (yol_agi.get_point_position(kom[0]) - yol_agi.get_point_position(id)).normalized()
		if teget.dot(yon) < 0: teget = -teget
		yon = teget
		# Zaten yanındaysa kıpırdamaz; yan yan kaymak için dönüp durmaz.
		if a.p.distance_to(durak) < 3.5 and a.yol.is_empty(): return
		# Son metreler yola paralel: kenara önceden yanaşıp düz girer.
		var geri: Vector2 = durak - yon * 6.0
		while yol.size() > 1 and yol[-2].distance_to(durak) < 6.5: yol.remove_at(yol.size() - 2)
		yol[-1] = durak
		if (durak - a.p).dot(yon) > 6.0 or a.p.distance_to(durak) > 10: yol.insert(yol.size() - 1, geri)
	a.destek = false
	a.yol = s._yumusat(a.p, yol, 3.0)      # köşeleri yay çizerek döner
	a.hp = yol[-1]
	a.ha = s._yone(yon)
	s.manevra(a)

## Merdivenli: uzun menzil, üstten güçlü su. Oyuncunun seçtiği aleve, yoksa en yüksekteki ya da en yakındakine
## sıkar. Yetişecek alev yoksa alevin yanındaki evi ya da ağacı ıslatıp yayılmayı keser.
func _merdiven_sik(a: Dictionary, dt: float, kat: float) -> void:
	var c = a.get("nisan")
	if c != null and (c.guc <= 0 or c.yer.distance_to(a.p) > MERDIVEN_MENZIL):
		a.erase("nisan")
		c = null
	if c == null:
		var en := 1e9
		for x in h:
			if x.guc <= 0 or x.get("zirve", false): continue
			var d: float = x.yer.distance_to(a.p)
			if d > MERDIVEN_MENZIL: continue
			d -= x.y * 3.0 + (10.0 if x.tip == "ev" else 0.0)
			if d < en:
				en = d
				c = x
	if c != null:
		if _harca(a, dt * .9): c.su += .07 * s.plan.get("guc", 1.0) * kat * (1.0 if c.yer.distance_to(a.p) < TOP_MENZIL else .75)
		else: return
	else:
		var yk := yanan()
		var en := 1e9
		for x in h:
			if x.guc > 0 or x.yandi or x.islak >= .8 or not x.tip in ["agac", "ev"]: continue
			if x.yer.distance_to(a.p) > MERDIVEN_MENZIL or not yk.any(func(o): return o.yer.distance_to(x.yer) < 16): continue
			var d: float = x.yer.distance_to(a.p) - (40.0 if x.tip == "ev" else 0.0)
			if d < en:
				en = d
				c = x
		if c == null or depo(a) < 30 or not _harca(a, dt * .5): return      # ıslatırken depoda alev için su kalır
		c.islak = minf(1.0, c.islak + dt * .3)
	a.su_hedef = _v(c.yer, c.y + .3)
	a.su_sn = .3

## Seçili merdivenliyle aleve dokunulursa araç yer değiştirmez, merdiven o yana döner.
func nisan_al(a: Dictionary, p: Vector2, nok: Callable) -> bool:
	if a.tip != MERDIVENLI or not a.indi or a.has("kur"): return false
	var c = null
	var en := 34.0
	for x in h:
		if x.guc <= 0 or x.get("zirve", false) or x.yer.distance_to(a.p) > MERDIVEN_MENZIL: continue
		var d: float = nok.call(x.yer, x.y + .6).distance_to(p)
		if d < en:
			en = d
			c = x
	if c == null: return false
	emirli = true
	a.nisan = c
	s.soyle("Merdiven o aleve çevrildi.")
	return true

## Alevin içinde kalan araç yavaş yavaş yanar; %75’ten sonra kendi kendine yanmayı sürdürür, %100’de patlar.
## Oyuncunun elle sürmediği araç alevden kendisi çekilir.
func _arac_yanma(dt: float) -> void:
	if Oyun.hile("zirh"): return
	for a in s.araclar.duplicate():
		if a.hava: continue
		var guc := 0.0
		for c in h:
			if c.guc > .25 and c.y < 3 and c.yer.distance_to(a.p) < YANMA_R: guc = maxf(guc, c.guc)
		var once: float = a.get("hasar", 0.0)
		# Yanmaya başlayan araç ağır ağır tükenir: helikoptere yetişecek süre kalır.
		if once >= TUTUSMA: a.hasar = once + dt * 2.2
		elif guc > 0: a.hasar = once + dt * 3.5 * (.5 + guc)
		else: continue
		var ad: String = Oyun.veri.arac[a.tip]
		if once == 0: s.soyle("%s alevin içinde, hasar alıyor. Geri çek!" % ad, 4)
		if once < TUTUSMA and a.hasar >= TUTUSMA:
			s.soyle("%s yanıyor! Üstüne havadan su dök, yoksa patlayacak." % ad, 5)
			Ses.siren("itfaiye")
		if a.hasar >= 100:
			_arac_patla(a)
			continue
		if orman and guc > 0 and a.yol.is_empty() and not a.get("elle", false) and a.get("kac", 0.0) < _sn: _kac(a)

## En yakın alevsiz yol noktasına çekilir.
func _kac(a: Dictionary) -> void:
	a.kac = _sn + 3.0
	var yk := yanan()
	var en := 1e9
	var hed = null
	for i in yol_agi.get_point_ids():
		var q := yol_agi.get_point_position(i)
		var d: float = q.distance_to(a.p)
		if d < 7 or d >= en or yk.any(func(c): return c.yer.distance_to(q) < KACIN + 3.0): continue
		en = d
		hed = q
	if hed != null: yola_sur(a, hed)

## Araç patlar: sahadan kalkar, görevden ve (serbest oyun değilse) filodan düşer.
func _arac_patla(a: Dictionary) -> void:
	var p := Vector3(a.p.x, yer_y(a.p) + 1.5, a.p.y)
	for i in 60: s.efekt.at("alev", p + s.efekt.rast(1.4), s.efekt.rast(8.0) + Vector3(0, 6, 0), randf_range(.5, 1.3), 1.5, 3.8, Color.WHITE, 2, 1, 1.4, .5)
	for i in 30: s.efekt.at("duman", p + s.efekt.rast(1.5), s.efekt.rast(3.5) + Vector3(0, 6, 0), randf_range(2.5, 5), 2.0, 7.0, Color(.12, .11, .11, .75), 0, .6, .7, 1.2)
	s.efekt.at("parlama", p, Vector3.ZERO, .5, 22, 28, Color(1, .6, .25, .6), 4)
	Ses.gurultu("tis", 1.2, .5, .3, .08)
	s.efekt.leke(a.p, Vector2(4.5, 8.0), a.get("ha", 0.0), 9999, Color(.08, .07, .06, .75))
	if a.has("kur"): a.kur.k.erase("merdiven")
	if a.dugum != null:
		s._cakarli = s._cakarli.filter(func(x): return not is_same(x[0], a))
		a.dugum.queue_free()
		a.dugum = null
	a.yol = []
	s.araclar.erase(a)
	if is_same(s.araba_secili, a): s.araba_secili = null
	var r: Dictionary = s.satir
	var dusen := false
	if not a.get("belediye", false) and a.tip in r.birim:
		r.birim.erase(a.tip)
		if a.tip in r.get("odunc", []): r.odunc.erase(a.tip)      # il merkezinin aracı senin filon değil
		elif not r.get("serbest", false):
			Oyun.k.filo[a.tip] = maxi(0, Oyun.k.filo[a.tip] - 1)
			Oyun.kaydet()
			dusen = true
	var odeme := 0
	if dusen and Oyun.sv("sigorta") > 0 and not Oyun.acik:
		odeme = roundi(Oyun.arac_fiyati(a.tip) * [.5, .9][Oyun.sv("sigorta") - 1])
		Oyun.k.para += odeme
		Oyun.kaydet()
		Oyun.cuzdan_degisti.emit()
	s.soyle("%s patladı%s%s" % [Oyun.veri.arac[a.tip], " ve filondan düştü." if dusen else ".", " Sigorta %s ödedi." % Oyun.lira(odeme) if odeme > 0 else ""], 6)
	Ses.hata()

var el_sn := 0.0                    # kalan el ile kullanım süresi
# Oyuncu ilk yangın emrini verene dek helikopter ve merdivenli kendi başına su sıkmaz: emirsiz yangın kazanılmaz.
var emirli := false
func heli_oto() -> bool: return Oyun.k.get("heli_oto", true)

## Hazır helikopter emir beklemeden kendi gider: önce yanan araç, sonra evlere yakın küme, en son kor.
func _heli_oto_adim(a: Dictionary) -> void:
	if a.has("sira_hed"):
		var p: Vector2 = a.sira_hed
		a.erase("sira_hed")
		return _heli_yolla(a, p)
	if not emirli or not heli_oto() or el_sn > 0 or s.asama == "son": return
	var hed = _heli_hedefi()
	if hed == null: return
	_heli_yolla(a, hed)
	a.oto = true
	s.soyle("Helikopter müdahaleye gidiyor. Yeri sen seçmek istersen Helikopter’e bas.")

func _heli_hedefi():
	var yk := yanan()
	var alinmis := heliler().filter(func(a): return a.get("hal", "") in ["git", "dok"]).map(func(a): return a.hed)
	# Araca yalnız kendi kendine yanmaya başladıysa (su kurtarır) gider; hasarlı ama sönük araca su dökmenin yararı yoktur.
	for a in s.araclar:
		if not a.hava and a.get("hasar", 0.0) >= TUTUSMA and not alinmis.any(func(q): return q.distance_to(a.p) < KOVA): return a.p
	var en := -1e9
	var hed = null
	for c in yk:
		if alinmis.any(func(q): return q.distance_to(c.yer) < KOVA * 1.5): continue
		var puan := 0.0
		for o in yk: if o.yer.distance_to(c.yer) < KOVA: puan += o.guc
		if c.get("zirve", false): puan += 6.0
		if c.tip == "ev": puan += 8.0
		for e in evler: if e.p.distance_to(c.yer) < 22: puan += 3.0
		if puan > en:
			en = puan
			hed = c.yer + (ruzgar * 2.0 if orman else Vector2.ZERO)
	# Alev kalmadıysa koru soğutur.
	if hed == null:
		for c in korlar():
			if not alinmis.any(func(q): return q.distance_to(c.yer) < KOVA): return c.yer
	return hed

## Yolda araçlar sıraya girer: önce giden gider, ötekiler arkasında tampon mesafesiyle izler.
## Karşıdan gelen geçer; sırada SABIR saniyeden uzun kalan da geçer, böylece kimse kilitlenmez.
const SABIR := 8.0

## a'nın birkaç metre ilerisi o'nun gövdesine denk geliyor mu.
func _onunde(a: Dictionary, o: Dictionary) -> bool:
	var y: Vector2 = (a.yol[0] - a.p).normalized()
	var yo: Vector2 = (o.yol[0] - o.p).normalized()
	var La: float = s._olcu(a.tip).y
	var yari: float = s._olcu(o.tip).y * .5 - 1.0
	var d := 1.0
	while d <= La * .5 + 5.0:
		var p: Vector2 = a.p + y * d
		if Geometry2D.get_closest_point_to_segment(p, o.p - yo * yari, o.p + yo * yari).distance_to(p) < 3.0: return true
		d += 1.0
	return false

func arac_hizi(a: Dictionary, dt: float) -> float:
	var v := 14.0
	if a.yol.is_empty() or a.get("gec", 0.0) > _sn: return v
	var y: Vector2 = (a.yol[0] - a.p).normalized()
	var sira := s.araclar.find(a)
	for o in _yer_araclari(a):
		# Orman yolunda karşıdan gelen geçer; köy meydanında herkes sıraya girer.
		if o.yol.is_empty() or a.p.y < -2 and (o.yol[0] - o.p).normalized().dot(y) < -.5: continue
		var f: Vector2 = o.p - a.p
		var boy: float = (s._olcu(a.tip).y + s._olcu(o.tip).y) * .5
		if f.length() > boy + 6 or not _onunde(a, o): continue
		# İkisi de birbirinin önündeyse (yan yana kalkış, kavşak) listede önce gelen geçer.
		if s.araclar.find(o) > sira and _onunde(o, a): continue
		v = minf(v, maxf(0.0, o.hz + (f.length() - boy - 2.5) * 2.0))
	a.bekle = a.get("bekle", 0.0) + dt if v < 1.0 else 0.0
	if a.bekle > SABIR:
		a.bekle = 0.0
		a.gec = _sn + 3.0
	return v

## Alevi su topuyla dışarıdan vuracak yol noktası: menzil içinde, alevin dibinde değil, başka aracın üstünde değil.
func _atis_yeri(a: Dictionary, hed: Vector2) -> Vector2:
	var yk := yanan()
	var b: Vector2 = a.p
	var en := 1e9
	for i in yol_agi.get_point_ids():
		var q := yol_agi.get_point_position(i)
		var d := q.distance_to(hed)
		var pu := absf(d - 11.0) + maxf(0, d - TOP_MENZIL + 2) * 3 + q.distance_to(a.p) * .06
		if yk.any(func(c): return c.yer.distance_to(q) < KACIN + 1.5): pu += 40
		for o in pompalar(): if not is_same(o, a) and o.hp.distance_to(q) < 9: pu += 30
		if pu < en:
			en = pu
			b = q
	return b

## Ekibi bir aleve verilen araç, topu yetişsin diye kendisi yola girer. Oyuncu aracı elle sürdüyse karışmaz.
func _arac_surus(a: Dictionary) -> void:
	if a.get("elle", false) or not a.yol.is_empty() or a.get("bak", 0.0) > _sn: return
	a.bak = _sn + 1.0
	for e in s.ekipler:
		if e.tip != "fire" or not is_same(e.kaynak, a) or _is(e).is != "sondur": continue
		var c: Vector2 = e.yg.h.yer
		var d: float = a.p.distance_to(c)
		if d <= TOP_MENZIL - 2 and a.p.y < 0: return
		var q := _atis_yeri(a, c)
		# Dar yolda ileri geri dönüp durmasın: yalnız belirgin yaklaşacaksa yer değiştirir.
		if q.distance_to(a.p) > 4 and (a.p.y >= 0 or q.distance_to(c) < d - 6): yola_sur(a, q)
		return

func _v(p: Vector2, y := 0.0) -> Vector3: return Vector3(p.x, y + yer_y(p), p.y)

func _toprak(p: Vector2) -> Color:
	var y := yer_y(p)
	var n := fposmod(sin(p.x * 12.9 + p.y * 78.2) * 43758.5, 1.0)
	# Yükseldikçe açılır: dipte koyu yeşil, sırtta kuru ot, dağın tepesinde çıplak kaya.
	var c := Color("4d5a30").lerp(Color("8a7c48"), clampf(y / 12.0, 0, 1))
	if arazi == "dag": c = c.lerp(Color("a49c90"), smoothstep(10.0, 15.0, y))
	# İki metrede bir eşyükselti bandı: kuşbakışında da eğim okunur.
	if y > 1.0 and int(y / 2.5) % 2 == 1: c = c.darkened(.1)
	# Açık toprak, kuru ot ve yosun lekeleri.
	if _leke_gurultu == null:
		_leke_gurultu = FastNoiseLite.new()
		_leke_gurultu.seed = 47
		_leke_gurultu.frequency = .045
		_leke_gurultu.fractal_octaves = 3
	var g := _leke_gurultu.get_noise_2d(p.x, p.y)
	if g > .12: c = c.lerp(Color("7d6040"), clampf((g - .12) * 3.2, 0, .9))
	elif g < -.18: c = c.lerp(Color("39501f"), clampf((-.18 - g) * 3.0, 0, .8))
	return c.lightened(n * .07) if n > .5 else c.darkened(n * .09)

## Toprak yol: kenarı düzensiz, ortasında ot kalmış, iki tekerlek izi olan şerit.
func _yol_serit(b) -> void:
	var yl := yollar()
	for no in range(1, yl.size()):
		var l: Array = yl[no]
		var kesit := []
		for i in l.size():
			var yan: Vector2 = -(l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized().orthogonal()      # yüz yukarı baksın
			kesit.append([l[i], yan, 1.55 + sin(i * 1.7 + no) * .22 + sin(i * .53) * .2])
		for i in l.size() - 1:
			var k0: Array = kesit[i]
			var k1: Array = kesit[i + 1]
			var ton := fposmod(sin(i * 12.9 + no * 7.1) * 43758.5, 1.0)
			# [sol kenar, sağ kenar (yarım genişliğin katı), yükseklik, renk]
			for q in [[-1.35, -1.0, .24, Color("71653d")], [1.0, 1.35, .24, Color("71653d")], [-1.0, 1.0, .29, Color("8c7450")],
				[-.66, -.3, .32, Color("7f6946")], [.3, .66, .32, Color("7f6946")], [-.1, .1, .325, Color("857249")]]:
				var y: float = q[2] + no * .006      # kavşakta yüzler üst üste titremesin
				var c: Color = q[3].lightened(ton * .09)
				b.yuz(_v(k0[0] + k0[1] * q[0] * k0[2], y), _v(k1[0] + k1[1] * q[0] * k1[2], y), _v(k1[0] + k1[1] * q[1] * k1[2], y), _v(k0[0] + k0[1] * q[1] * k0[2], y), c)

## Yükseltili zemin: 2 metrelik kareler, yüz başına düz gölge.
func _arazi_agi(b) -> void:
	for x in range(-114, 114, 2):
		for z in range(-135, -3, 2):
			var k := [Vector2(x, z), Vector2(x + 2, z), Vector2(x + 2, z + 2), Vector2(x, z + 2)]
			var c := Color(_toprak(k[0] + Vector2.ONE), Doga.CIM)
			b.yuz(_v(k[0]), _v(k[1]), _v(k[2]), _v(k[3]), c)
	_yol_serit(b)
	# Yol kenarında tek tük çakıl.
	var rs := RandomNumberGenerator.new()
	rs.seed = 11
	var yl := yollar()
	for no in range(1, yl.size()):
		for i in yl[no].size() - 1:
			for j in 4:
				var yon: Vector2 = (yl[no][i + 1] - yl[no][i]).normalized().orthogonal()
				var p: Vector2 = yl[no][i].lerp(yl[no][i + 1], rs.randf()) + yon * rs.randf_range(1.6, 2.6) * (1 if rs.randf() < .5 else -1)
				var r := rs.randf_range(.07, .2)
				b.koni(p.x, yer_y(p) + .2, p.y, r, r * .9, Color("9a917f").darkened(rs.randf() * .3), 5)

## Akarsuyun orta çizgisi. Dereli arazide vadinin dibinden akar; ötekilerde ormanın batısından geçer.
func _akarsu_yolu() -> Array:
	var l := []
	if dereli():
		for i in 67: l.append(Vector2(dere_x(-2.0 - i * 2.0), -2.0 - i * 2.0))
	else:
		for i in 82:
			var z := 30.0 - i * 2.0
			l.append(Vector2(nehir_x(z), z))
	return l

func nehir_x(z: float) -> float: return -68.0 + sin(z * .055) * 5.0 + sin(z * .15) * 1.8

func _su_boyasi(durgun: bool) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = AKAN_SU
	var mt := ShaderMaterial.new()
	mt.shader = sh
	mt.set_shader_parameter("doku", Doga.doku())
	mt.set_shader_parameter("gol", durgun)
	mt.set_shader_parameter("renk", Vector3(.02, .07, .12) if s.q.get("night", false) else Vector3(.05, .24, .33))
	return mt

## Helikopterin su aldığı gölet: çakıllı kıyı, ortası derin su, nilüferler.
func _golet(ic: Node3D) -> void:
	var kiyi := Modeller.Kurucu.new()
	var su := SurfaceTool.new()
	su.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := func(i: int) -> Vector2:
		var a := TAU * (i % 48) / 48.0
		return Vector2(cos(a) * 17.0, sin(a) * 14.0) * (1.0 + sin(a * 3.0) * .06 + sin(a * 7.0) * .03)
	for i in 48:
		var p: Vector2 = r.call(i)
		var q: Vector2 = r.call(i + 1)
		for k in [[1.13, 1.0, .08, Color("8a8067")], [1.06, .98, .1, Color("6f6650")]]:
			kiyi.yuz(_v(gol + p * k[1], k[2]), _v(gol + p * k[0], k[2]), _v(gol + q * k[0], k[2]), _v(gol + q * k[1], k[2]), k[3])
		for v in [[gol, 0.0], [gol + p, 1.0], [gol + q, 1.0]]:
			su.set_uv(Vector2(v[1], 0))
			su.set_normal(Vector3.UP)
			su.add_vertex(_v(v[0], .16))
	var rs := RandomNumberGenerator.new()
	rs.seed = 29
	for i in 26:
		var p: Vector2 = gol + r.call(rs.randi_range(0, 47)) * rs.randf_range(.66, .86)
		kiyi.koni(p.x, .17, p.y, rs.randf_range(.3, .6), .03, Color("4d7a34"), 8, Color("66963f"))
		if i % 4 == 0: kiyi.koni(p.x, .2, p.y, .14, .14, Color("f0e6ea"), 6)
	var km := MeshInstance3D.new()
	km.mesh = kiyi.bitir()
	ic.add_child(km)
	var mesh := su.commit()
	mesh.surface_set_material(0, _su_boyasi(true))
	var sm := MeshInstance3D.new()
	sm.mesh = mesh
	sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ic.add_child(sm)

## Çakıllı kıyı, akan su, sığlıktaki taşlar, sazlar; ana yol geçiyorsa tahta köprü.
func _akarsu(ic: Node3D) -> void:
	var yol := _akarsu_yolu()
	var yari := 2.0 if dereli() else 3.4
	var kiyi := Modeller.Kurucu.new()
	var su := SurfaceTool.new()
	su.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rs := RandomNumberGenerator.new()
	rs.seed = 83
	var boyu := 0.0
	for i in yol.size() - 1:
		var a: Vector2 = yol[i]
		var b: Vector2 = yol[i + 1]
		var ya: Vector2 = (yol[mini(i + 1, yol.size() - 1)] - yol[maxi(i - 1, 0)]).normalized().orthogonal()
		var yb: Vector2 = (yol[mini(i + 2, yol.size() - 1)] - yol[i]).normalized().orthogonal()
		if ya.x < 0: ya = -ya
		if yb.x < 0: yb = -yb
		for q in [[yari + 1.5, .1, Color("8a8067")], [yari + .7, .13, Color("6f6650")]]:
			kiyi.yuz(_v(a - ya * q[0], q[1]), _v(b - yb * q[0], q[1]), _v(b + yb * q[0], q[1]), _v(a + ya * q[0], q[1]), q[2])
		var uzun := a.distance_to(b)
		var k := [[a - ya * yari, Vector2(0, boyu)], [b - yb * yari, Vector2(0, boyu + uzun)], [b + yb * yari, Vector2(1, boyu + uzun)], [a + ya * yari, Vector2(1, boyu)]]
		for j in [0, 1, 2, 0, 2, 3]:
			su.set_uv(k[j][1])
			su.set_normal(Vector3.UP)
			su.add_vertex(_v(k[j][0], .18))
		boyu += uzun
		# Kıyıda taş ve saz, suyun içinde tek tük kaya.
		for j in 4:
			var yan := 1.0 if j % 2 else -1.0
			var p: Vector2 = a.lerp(b, rs.randf()) + ya * yan * (yari + rs.randf_range(.1, 1.3))
			if absf(p.y - 4) < 5: continue
			if rs.randf() < .5:
				var r := rs.randf_range(.18, .55)
				kiyi.koni(p.x, yer_y(p) + .05, p.y, r, r * .8, Color("8f8d86").darkened(rs.randf() * .35), 6, Color("b4b2a8"))
			else:
				for t in 4:
					var u := p + Vector2(rs.randf_range(-.35, .35), rs.randf_range(-.35, .35))
					kiyi.koni(u.x, yer_y(u), u.y, .07, rs.randf_range(.7, 1.3), Color("7d8b3c").lightened(rs.randf() * .15), 4)
		if i % 5 == 2 and absf(a.y - 4) > 6:
			var p := a + ya * rs.randf_range(-yari * .6, yari * .6)
			kiyi.koni(p.x, yer_y(p) + .1, p.y, rs.randf_range(.35, .6), rs.randf_range(.3, .55), Color("7c7a73"), 6, Color("a9a79d"))
	if not dereli():
		var x := nehir_x(4)
		for i in 9: kiyi.kutu(x - 4.8 + i * 1.2, .2, 4, 1.15, .14, 6.6, Color("8a6a45").darkened((i % 3) * .08))
		for z in [.9, 7.1]:
			kiyi.kutu(x, 1.0, z, 10.8, .12, .14, Color("5e432b"))
			for i in 7: kiyi.kutu(x - 5.1 + i * 1.7, .34, z, .16, .72, .16, Color("6d4f33"))
	var km := MeshInstance3D.new()
	km.mesh = kiyi.bitir()
	ic.add_child(km)
	var sh := Shader.new()
	sh.code = AKAN_SU
	var mesh := su.commit()
	mesh.surface_set_material(0, _su_boyasi(false))
	var sm := MeshInstance3D.new()
	sm.mesh = mesh
	sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ic.add_child(sm)

const AKAN_SU := """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D doku : repeat_enable, filter_linear_mipmap;
uniform vec3 renk;
uniform vec3 gok = vec3(.45, .62, .8);
uniform bool gol = false;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
 float t = TIME, kenar = gol ? UV.x : abs(UV.x - .5) * 2.0;
 vec2 u = gol ? wp.xz * .05 : vec2(UV.x * .55, UV.y * .075);
 vec2 akis = gol ? vec2(t * .012, t * .008) : vec2(sin(UV.y * .17) * .03, -t * .085);
 float a = texture(doku, u + akis).a, b = texture(doku, u * 2.3 + vec2(.31, .17) + akis * 1.9).a;
 float d = a + b - 1.0;
 // Derinlik: orta koyu mavi, kıyıya doğru açılan yeşil; sığlıkta dipteki çakıl seçilir.
 vec3 c = mix(renk * .55, renk * 1.5 + vec3(.01, .085, .04), smoothstep(.15, .95, kenar + (a - .5) * .5));
 float cakil = texture(doku, (gol ? wp.xz * .23 : vec2(UV.x * 1.9, UV.y * .3)) + vec2(d * .05)).r;
 c = mix(c, vec3(.2, .17, .11) * (.55 + cakil), smoothstep(.6, .98, kenar) * .55);
 // Akıntı çizgileri.
 float ak = texture(doku, gol ? u * 1.7 - akis : vec2(UV.x * 1.5, UV.y * .022 - t * .06)).a;
 c += vec3(.05, .11, .13) * smoothstep(.56, .74, ak) * (1.0 - kenar * .8);
 vec3 n = normalize((VIEW_MATRIX * vec4((a - .5) * .5 + (b - .5) * .25, 1.0, (b - .5) * .5 - (a - .5) * .2, 0.0)).xyz);
 // Gökyüzü yansıması ve güneş pırıltısı.
 c = mix(c, gok * (length(renk) * 2.2), pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.0) * .55 + smoothstep(.1, .45, d) * .22);
 c += vec3(.55) * smoothstep(.34, .5, d) * smoothstep(.62, .75, texture(doku, u * 5.0 - akis * 3.0).a) * length(renk) * 3.0;
 // Kıyı köpüğü kıpırdar.
 float kopuk = smoothstep(gol ? .93 : .88, 1.04, kenar + d * (gol ? .25 : .5) + sin(t * 1.6 + (gol ? wp.x + wp.z : UV.y) * .9) * .035);
 c = mix(c, vec3(.74, .83, .84) * clamp(length(renk) * 4.0, .25, 1.0), kopuk * .85);
 ALBEDO = c; ROUGHNESS = .07; SPECULAR = .7; NORMAL = n;
}"""

# --- Kurulum -----------------------------------------------------------------

func _nokta(yer: Vector2, y: float, yakit: float, tip: String, p = null) -> Dictionary:
	var c := {"p": p if p != null else yer, "yer": yer, "y": y, "yakit": yakit, "guc": 0.0, "islak": 0.0, "yandi": false, "tip": tip, "kom": [], "no": h.size(),
		"il": 0.0, "tamam": true, "oda": -1, "cikis": false, "alev": true, "dugum": null, "var": false, "su": 0.0}
	h.append(c)
	return c

func kur() -> void:
	sert = s.q.get("ruzgar", .85 if orman else .35)
	ruzgar = Vector2(0, 1).rotated(randf_range(-.5, .5)) if orman else Vector2.from_angle(randf() * TAU)
	_donus = randf_range(50, 75) * (.6 if s.q.get("degisken", false) else 1.0) if orman or fabrika else 1e9
	s._merkez = s.noktalar[0].p
	if orman:
		_yol_agi_kur()
		_orman_kur()
		_zirve_kur()
		_ocak_kalan = s.q.get("sicrama", 0)
		_ocak = randf_range(22, 34)
	elif fabrika: _fabrika_kur()
	else: for n in s.noktalar: _bina_kur(n)
	_komsula()
	_baslat()
	if s.q.has("limit"): s.limit = float(s.q.limit)

func _komsula() -> void:
	for a in h:
		for b in h:
			if a.no == b.no: continue
			var d := Vector3(a.yer.x - b.yer.x, a.y - b.y, a.yer.y - b.yer.y).length()
			var m: float = 17.5 if b.tip == "ev" and a.tip == "agac" else 8.8 if a.tip == "agac" and b.tip == "agac" else 5.9 if a.tip == "fabrika" else 5.0 if a.tip == "arac" else 2.7
			if (a.tip == "ev" or a.tip != b.tip) and b.tip != "ev": continue
			if d < m: a.kom.append([b.no, (b.yer - a.yer).normalized(), 1.0 if d < m * .75 else .6])

func _baslat() -> void:
	if orman:
		var n := roundi(s.q.count * OLCEK)        # ormanda yangın listedekinden geniş alanda başlar
		var l := h.filter(func(c): return c.tip == "agac")
		var odak: Array = [Vector2(randf_range(-13, 13), -76 if arazi == "sirt" else -52 if hava_gorevi else -66)]
		match int(s.q.get("cephe", 1)):
			2: odak = [Vector2(-39, -62), Vector2(36, -70)]
			3: odak = [Vector2(-42, -60), Vector2(randf_range(-8, 8), -76), Vector2(42, -62)]
		for i in odak.size():
			l.sort_custom(func(a, b): return a.yer.distance_to(odak[i]) < b.yer.distance_to(odak[i]))
			for j in ceili(float(n) / odak.size()): tutustur(l[j], randf_range(.55, .95))
	else:
		for i in s.noktalar.size():
			var n: Dictionary = s.noktalar[i]
			var l := h.filter(func(c): return c.bolge == i)
			var o: Dictionary = l.pick_random()
			l.sort_custom(func(a, b): return a.yer.distance_to(o.yer) + absf(a.y - o.y) < b.yer.distance_to(o.yer) + absf(b.y - o.y))
			for j in mini(n.n, l.size()): tutustur(l[j], randf_range(.55, .95))

func _bina_kur(n: Dictionary) -> void:
	var no: int = s.noktalar.find(n)
	if s.q.get("arac", false):
		for i in n.n:
			s._arac_dekor(93 + i, n.p + Vector2(-2.4 + i * 4.8, -2.6), .3 + i * .5)
			for z in [-3.6, -1.6]: _nokta(n.p + Vector2(-2.4 + i * 4.8, z), .5, 400, "arac", n.p + Vector2(-2.4 + i * 4.8, z)).bolge = no
		return
	var ad: String = s.q.name + (n.ad if s.noktalar.size() > 1 else "")
	var tur := 3 if ad.containsn("otel") else 2 if ad.containsn("antrepo") or ad.containsn("depo") else 1 if ad.containsn("apartman") else 0
	var ev := s._dekor(Sehir.yanan(tur), n.p + Vector2(0, -8.2), 0)
	if tur in [0, 3]:
		var ya := Modeller._yazi("OTEL" if tur == 3 else "MOBİLYA", Color("f4ead2"), .0056)
		ya.position = Vector3(0, 2.23, 2.56)
		ev.add_child(ya)
	# Pencerelerle aynı hiza: x 1,75 m, y 1,9 m.
	for k in [2, 3, 2, 4][tur]:
		for x in 5: _nokta(n.p + Vector2((x - 2) * 1.75, -5.3), .7 + k * 1.9, 400, "bina", n.p + Vector2((x - 2) * 1.75, -3.3)).bolge = no
	_kisiler(n.p, -2.4)
	# Bir kısmı üst kat penceresindedir: ekip merdivenden çıkar, merdivenli araç doğrudan alır.
	var i := 0
	for k in s.isaretler:
		if not k.has("insan") or k.has("kat") or k.p.distance_to(n.p) > 9: continue
		k.kat = 4.5 if i % 2 == 1 and tur in [1, 3] else 2.6      # pencere sıraları
		k.pen = Vector2(k.p.x, n.p.y - 5.0)
		_balkon(k.pen, k.kat - 1.0)
		i += 1

func _kisiler(p: Vector2, z: float) -> void:
	for i in s.q.get("insan", 0):
		var k := s._isaret(p + Vector2((i - (s.q.insan - 1) / 2.0) * 1.7, z))
		k.insan = true
		k.kisi = 1
		k.nefes = 62.0 + i * 9.0 + (18.0 if fabrika else 0.0)
		s.isaretler.append(k)

## Pencerede bekleyenin bastığı küçük balkon: döşeme ve korkuluk.
func _balkon(p: Vector2, y: float) -> void:
	var b := Modeller.Kurucu.new()
	var tas := Color("c9c0ae")
	var demir := Color("2b3036")
	b.kutu(0, y - .14, -.1, 1.35, .14, 1.0, tas)
	b.kutu(0, y + .72, .36, 1.35, .06, .06, demir)
	for x in 6: b.kutu(-.64 + x * .256, y, .36, .04, .72, .04, demir)
	for x in [-.66, .66]:
		b.kutu(x, y + .72, -.08, .06, .06, .92, demir)
		for z in [-.45, -.04]: b.kutu(x, y, z, .04, .72, .04, demir)
	s._dekor(b.bitir(), p, 0)

const FAB := Vector2(26, 13)
func _fabrika_kur() -> void:
	var o := Vector2(-3, -15.5)
	s._merkez = Vector2(0, -8)
	s._dekor(_fabrika_agi(), o, 0)
	s.engel.kutu("Fabrika", o, FAB)
	var ya := Modeller._yazi(s.q.get("tabela", "DOKUMA FABRİKASI"), Color("f4ead2"), .013)
	ya.position = Vector3(o.x, 4.42, o.y + FAB.y / 2 + .24)
	s.add_child(ya)
	for x in 7:
		for z in 3: _nokta(o + Vector2((x - 3) * 3.9, (z - 1) * 4.0), 6.4, 400, "fabrika", Vector2(o.x + (x - 3) * 3.9, o.y + 8.4)).bolge = 0
		_nokta(o + Vector2((x - 3) * 3.9, 6.9), 1.6, 400, "fabrika", Vector2(o.x + (x - 3) * 3.9, o.y + 8.4)).bolge = 0
	for i in s.q.get("tank", 3):
		var p := Vector2(16.5 + (i / 3) * 5.4, -21.0 + (i % 3) * 5.4)
		s._dekor(_tank_agi(), p, 0)
		s.engel.kutu("Tank%d" % i, p, Vector2(4.4, 2.6))
		tanklar.append({"p": p, "yer": p, "y": 1.7, "isi": 12.0, "pat": false, "tamam": false, "no": i, "su": 0.0})
	_kisiler(Vector2(-3, 0), -6.6)

static func _fabrika_agi() -> ArrayMesh:
	return Sehir._al("yangin_fabrika", func(b):
		var W := FAB.x
		var D := FAB.y
		var tu := Color("9a5b45")
		var be := Color("b9b2a4")
		b.kutu(0, 0, 0, W, 5.4, D, tu)
		b.kutu(0, 0, 0, W + .2, .7, D + .2, be.darkened(.3))
		b.kutu(0, 4.7, 0, W + .16, .3, D + .16, be)
		for i in 8: b.kutu(-W / 2 + .3 + i * (W - .6) / 7, .7, D / 2 + .06, .5, 4.0, .16, tu.darkened(.14))
		for i in 7:
			var x := (i - 3) * 3.63
			if i in [1, 5]:
				b.kutu(x, .1, D / 2 + .08, 2.6, 3.0, .12, Color("5d6a70"))
				for q in 9: b.kutu(x, .3 + q * .3, D / 2 + .15, 2.5, .05, .03, Color("414c52"))
			else:
				b.kutu(x, 1.5, D / 2 + .06, 2.5, 2.5, .1, be)
				b.kutu(x, 1.6, D / 2 + .1, 2.3, 2.3, .08, Color("17191a"))
				for q in 3: b.kutu(x - .75 + q * .75, 1.6, D / 2 + .16, .06, 2.3, .04, Color("6b6f70"))
				b.kutu(x, 2.7, D / 2 + .16, 2.3, .06, .04, Color("6b6f70"))
		# testere dişi çatı: dik yüzü camlı
		for i in 5:
			var z0 := -D / 2 + i * D / 5
			var z1 := z0 + D / 5
			for a in [[z0, z1]]:
				b.yuz(Vector3(-W / 2, 5.4, a[0]), Vector3(W / 2, 5.4, a[0]), Vector3(W / 2, 7.0, a[1] - .1), Vector3(-W / 2, 7.0, a[1] - .1), Color("7b8286") if i % 2 else Color("6f767b"))
				b.yuz(Vector3(W / 2, 7.0, a[1] - .1), Vector3(W / 2, 5.4, a[1]), Vector3(-W / 2, 5.4, a[1]), Vector3(-W / 2, 7.0, a[1] - .1), Color("3b4a55"))
				for s_ in [-1, 1]:
					var x: float = s_ * W / 2
					b.yuz(Vector3(x, 5.4, a[0]), Vector3(x, 5.4, a[1]), Vector3(x, 7.0, a[1] - .1), Vector3(x, 7.0, a[1] - .1), tu.darkened(.1))
					b.yuz(Vector3(x, 7.0, a[1] - .1), Vector3(x, 7.0, a[1] - .1), Vector3(x, 5.4, a[1]), Vector3(x, 5.4, a[0]), tu.darkened(.1))
		for z in [-3.4, .4]:
			var x := -W / 2 - 1.1
			b.kutu(x, 0, z, 1.7, 13.5, 1.7, tu.darkened(.12), .68)
			b.kutu(x, 13.0, z, 1.4, .5, 1.4, Color("e4dfd2"))
			b.kutu(x, 10.6, z, 1.42, .7, 1.42, Color("c8423a"))
		b.kutu(8.5, 5.6, 2, 2.4, 1.5, 2.0, Color("9aa3a8"))
		b.kutu(3.0, 5.6, -1.5, 1.6, 1.3, 1.6, Color("8a9398"))
	)

static func _tank_agi() -> ArrayMesh:
	return Sehir._al("yangin_tank", func(b):
		for z in [-1.3, 1.3]: b.kutu(z, 0, 0, .5, .9, 1.9, Color("8d877c"))
		var n := 14
		for i in n:
			var a := TAU * i / n
			var c := TAU * (i + 1) / n
			var r := 1.05
			var p := Vector3(0, 1.75 + sin(a) * r, cos(a) * r)
			var q := Vector3(0, 1.75 + sin(c) * r, cos(c) * r)
			var u := Vector3(1.75, 0, 0)
			var k := Color("eceff0")
			b.yuz(p - u, q - u, q + u, p + u, k)
			var o := Vector3(0, 1.75, 0)
			for x in [-.75, .75]:
				var kp := (p - o) * 1.03 + o + Vector3(x, 0, 0)
				var kq := (q - o) * 1.03 + o + Vector3(x, 0, 0)
				var ke := Vector3(.13, 0, 0)
				b.yuz(kp - ke, kq - ke, kq + ke, kp + ke, Color("d8342f"))
			for t in [-1, 1]:
				var ic := Vector3(t * .4, 0, 0)
				var p2: Vector3 = o + (p - o) * .55 + u * t + ic
				var q2: Vector3 = o + (q - o) * .55 + u * t + ic
				if t > 0:
					b.yuz(p + u, q + u, q2, p2, k.darkened(.05))
					b.yuz(p2, q2, o + u + ic * 1.3, o + u + ic * 1.3, k.darkened(.08))
				else:
					b.yuz(q - u, p - u, p2, q2, k.darkened(.05))
					b.yuz(q2, p2, o - u + ic * 1.3, o - u + ic * 1.3, k.darkened(.08))
		b.kutu(0, 2.75, 0, .5, .35, .5, Color("7d8890"))
		b.kutu(0, .55, 1.6, 4.4, .1, .1, Color("e3b22f"))
		for x in [-2.1, 0, 2.1]: b.kutu(x, 0, 1.6, .1, .95, .1, Color("e3b22f"))
	)

# --- Orman -------------------------------------------------------------------

const EV_YER := [[-21, 13, .25], [22, 14, -.3], [-35, 18, .6], [35, 20, -.5]]

## Yaz ormanı: toprak yol, servis yolu, köy meydanı.
func zemin(b) -> void:
	gol = Vector2(84, -30)
	_arazi_agi(b)
	b.kutu(0, -.2, 76, 320, .2, 158, Doga.renk("59633a", Doga.CIM))      # güney düzlük
	for x in [-137, 137]: b.kutu(x, -.2, -69, 46, .2, 132, Doga.renk("59633a", Doga.CIM))
	b.kutu(0, 0, 4, 230, .03, 6.5, Color("a48c66"))
	for z in [2.6, 5.4]: b.kutu(0, .031, z, 230, .008, .7, Color("937b57"))
	b.kutu(0, 0, 38, 11, .035, 74, Color("a08a68"))
	b.kutu(0, 0, 15, 24, .036, 18, Color("a8926d"))
	# Köyün güneyinde sürülmüş toprak ve ekin tarlaları.
	for q in [[-34.0, 36.0, "6e5136", "5c432d"], [34.0, 36.0, "c2a34a", "ab8e3c"], [-30.0, 58.0, "8f9a45", "7c873a"], [30.0, 58.0, "6e5136", "5c432d"]]:
		b.kutu(q[0], 0, q[1], 30, .03, 18, Color(q[2]))
		for i in 12: b.kutu(q[0], .031, q[1] - 8.2 + i * 1.5, 30, .012, .5, Color(q[3]))

func manzara(ekle: Callable, rs: RandomNumberGenerator, gece: bool) -> void:
	gol = Vector2(84, -30)
	_akarsu(s)
	# Yüksekte duran ağaç, kaya ve maki arazinin üstüne oturur.
	var dik := {}
	var koy := func(m: Mesh, p: Vector2, aci: float, o: float):
		if not dik.has(m): dik[m] = []
		dik[m].append(Transform3D(Basis(Vector3.UP, aci).scaled(Vector3.ONE * o), _v(p, -.12)))
	var suda := func(p: Vector2, pay: float) -> bool:
		if dereli(): return p.y < 0 and absf(p.x - dere_x(p.y)) < 2.4 + pay
		return p.y < 33 and absf(p.x - nehir_x(p.y)) < 3.8 + pay
	for i in 900:
		var p := Vector2(rs.randf_range(-118, 118), rs.randf_range(-138, 70))
		if absf(p.x) < ORMAN_X + 5 and p.y > ORMAN_Z0 - 5 and p.y < 9 or absf(p.y - 4) < 6 or absf(p.x) < 9 and p.y > 0 or absf(p.x) < 50 and p.y > 0 and p.y < 68 or ((p - gol) / Vector2(20, 17)).length() < 1 or suda.call(p, 2.5): continue
		if i % 17 == 1 or yer_y(p) > 13.0 and i % 3 == 0: koy.call(Sehir.kaya(), p, rs.randf() * TAU, rs.randf_range(.6, 1.9))
		elif i % 5 == 1: koy.call(Doga.agac(i, true), p, rs.randf() * TAU, rs.randf_range(.9, 1.4))
		elif i % 7 == 3: koy.call(servi(), p, rs.randf() * TAU, rs.randf_range(.9, 1.5))
		elif i % 7 == 5: koy.call(mese(), p, rs.randf() * TAU, rs.randf_range(.9, 1.5))
		else: koy.call(cam(), p, rs.randf() * TAU, rs.randf_range(.85, 1.6))
	# Orman tabanı: maki, kaya, devrik kütük, kesik gövde, ot tutamı, çiçek. Yanabilen alanın içinde de vardır, yolu kesmez.
	for i in 700:
		var p := Vector2(rs.randf_range(-60, 60), rs.randf_range(ORMAN_Z0 - 6, -3))
		if yol_uzak(p) < YOL_BOSLUK + 1.0 or suda.call(p, 1.2): continue      # kenara yanaşan araca yer kalır
		if i % 9 == 0: koy.call(Sehir.kaya(), p, rs.randf() * TAU, rs.randf_range(.25, .75) * (1.8 if arazi == "dag" else 1.0))
		elif i % 11 == 3: koy.call(kutuk(), p, rs.randf() * TAU, rs.randf_range(.8, 1.2))
		elif i % 23 == 5: koy.call(govde(), p, rs.randf() * TAU, rs.randf_range(.8, 1.3))
		else: koy.call(maki(), p, rs.randf() * TAU, rs.randf_range(.5, 1.3))
	for i in 2600:
		var p := Vector2(rs.randf_range(-66, 66), rs.randf_range(ORMAN_Z0 - 10, 30))
		if absf(p.y - 4) < 4.5 or absf(p.x) < 14 and p.y > 0 or p.y < 1 and yol_uzak(p) < 2.6 or suda.call(p, .5): continue
		if i % 13 == 0: koy.call(cicek(i % 3), p, rs.randf() * TAU, rs.randf_range(.8, 1.3))
		else: koy.call(ot(), p, rs.randf() * TAU, rs.randf_range(.6, 1.5))
	# Göletin kıyısında saz.
	for i in 150:
		var aci := i * TAU / 150.0
		var p := gol + Vector2(cos(aci) * 17.6, sin(aci) * 14.6) + Vector2(rs.randf_range(-.7, .7), rs.randf_range(-.7, .7))
		koy.call(saz(), p, rs.randf() * TAU, rs.randf_range(.8, 1.4))
	var sade := [ot(), saz(), cicek(0), cicek(1), cicek(2), maki(), govde(), kutuk()]      # küçük şeyler gölge düşürmez
	for m in dik:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = dik[m].size()
		for i in dik[m].size(): mm.set_instance_transform(i, dik[m][i])
		var d := MultiMeshInstance3D.new()
		d.multimesh = mm
		if m in sade: d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.add_child(d)
	if arazi != "yamac":
		for i in 11: ekle.call(Modeller.dag(), Vector2(-130 + i * 26, -146 - (i % 3) * 9), i * 1.3, Vector3.ONE * (10.0 + (i % 4) * 2.8))
	var n: int = s.q.get("ev", 3)
	for i in n: ekle.call(Sehir.koyevi(i + 1, gece), Vector2(EV_YER[i][0], EV_YER[i][1]), EV_YER[i][2], Vector3.ONE)
	for i in 5: ekle.call(Sehir.cit(), Vector2(-12.6, 9 + i * 3), PI / 2, Vector3.ONE)
	for i in 8: ekle.call(Sehir.cit(), Vector2(-46 + i * 3.4, 25.5), 0.0, Vector3.ONE)

static func ot() -> ArrayMesh:
	return Sehir._al("orman_ot", func(b):
		for q in [[0, 0, .42], [.16, .1, .3], [-.14, .08, .26], [.03, -.16, .34]]:
			b.koni(q[0], 0, q[1], .07, q[2], Color("66803a"), 4, Color("97a552"))
	)

static func cicek(n: int) -> ArrayMesh:
	return Sehir._al("orman_cicek%d" % n, func(b):
		var c := Color(["e8e2c8", "e2b93b", "b9577e"][n])
		for q in [[0, 0], [.22, .12], [-.18, .16], [.08, -.2]]:
			b.koni(q[0], 0, q[1], .025, .22, Color("5d7433"), 4)
			b.koni(q[0], .2, q[1], .075, .08, c, 6)
	)

static func saz() -> ArrayMesh:
	return Sehir._al("saz", func(b):
		for i in 5:
			var x := cos(i * 2.4) * .2
			var z := sin(i * 2.4) * .2
			b.koni(x, 0, z, .06, .9 + (i % 3) * .3, Color("7d8b3c"), 4, Color("a5a052"))
	)

## Kesilmiş ağaç gövdesi.
static func govde() -> ArrayMesh:
	return Sehir._al("govde", func(b):
		b.koni(0, 0, 0, .46, .25, Color("5e432d"), 8)
		b.kutu(0, 0, 0, .5, .48, .5, Color("6d4a33"))
		b.kutu(0, .48, 0, .44, .04, .44, Color("c39a68"))
	)

## Servi: dar, uzun, koyu.
static func servi() -> ArrayMesh:
	return Sehir._al("servi", func(b):
		b.kutu(0, 0, 0, .2, .9, .2, Color("5f4030"), .7)
		for i in 4:
			var c := Color(["29432a", "2e4b2e", "355433", "3d5f39"][i])
			b.koni(0, .6 + i * .75, 0, [.72, .66, .52, .34][i], 1.5, c, 7, c.lightened(.08))
	)

## Meşe: kalın gövde, yayvan yuvarlak taç.
static func mese() -> ArrayMesh:
	return Sehir._al("mese", func(b):
		b.kutu(0, 0, 0, .42, 1.5, .42, Color("6b4a35"), .75)
		for q in [[0, 1.2, 0, 1.2, "56712f"], [.55, 1.55, .2, .75, "648136"], [-.55, 1.6, -.15, .8, "4c662a"], [.05, 2.05, -.3, .85, "6c8a3a"], [-.1, 2.3, .25, .65, "789542"]]:
			var c := Color(q[4])
			b.koni(q[0], q[1] + .35, q[2], q[3], q[3] * .85, c, 7, c.lightened(.1))
			b.koni(q[0], q[1] + .36, q[2], q[3], -q[3] * .45, c.darkened(.15), 7)
	)

## Kurumuş ağaç: çıplak gövde ve dallar.
static func kuru() -> ArrayMesh:
	return Sehir._al("kuru_agac", func(b):
		var c := Color("8a7660")
		b.kutu(0, 0, 0, .26, 2.6, .26, c, .5)
		for q in [[.3, 1.5, 0, .7], [-.32, 1.9, .1, .62], [.1, 2.3, -.28, .5]]:
			b.kutu(q[0] * .5, q[1], q[2] * .5, absf(q[0]) + .1, .09, absf(q[2]) + .1, c.darkened(.1))
			b.kutu(q[0], q[1], q[2], .1, q[3], .1, c)
	)

static func maki() -> ArrayMesh:
	return Sehir._al("maki", func(b):
		for q in [[0, 0, .62, .55, "44602c"], [.45, .2, .45, .42, "557236"], [-.4, -.15, .4, .38, "3a5427"]]:
			var c := Color(q[4])
			b.koni(q[0], 0, q[1], q[2], q[3], c, 6, c.lightened(.12))
	)

static func kutuk() -> ArrayMesh:
	return Sehir._al("kutuk", func(b):
		b.kutu(0, 0, 0, 1.9, .28, .3, Color("6d4a33"), .8)
		b.kutu(.3, .18, .1, .12, .3, .12, Color("5a3d2a"), .6)
		for x in [-.96, .96]: b.kutu(x, .02, 0, .04, .22, .24, Color("b88a5c"))
	)

## Kızılçam: seyrek gövde, üst üste üç taç.
static func cam() -> ArrayMesh:
	return Sehir._al("kizilcam", func(b):
		b.kutu(0, 0, 0, .3, 2.0, .3, Color("7a4f38"), .7)
		for i in 4:
			var r: float = [1.35, 1.12, .84, .5][i]
			var y: float = [1.0, 1.75, 2.5, 3.2][i]
			var c := Color(["3f5a2c", "48662f", "527234", "5c7d3a"][i])
			b.koni(0, y, 0, r, 1.35, c, 8, c.lightened(.1))
	)

func _orman_kur() -> void:
	s._merkez = Vector2(0, -12)
	var rs := RandomNumberGenerator.new()
	rs.seed = 47 + int(s.q.count)
	var turler := [cam(), mese(), servi(), kuru()]
	var yer := [[], [], [], []]
	var tur_rs := RandomNumberGenerator.new()      # tür seçimi yerleşimi değiştirmesin
	tur_rs.seed = 5 + int(s.q.count)
	for x in range(-ORMAN_X, ORMAN_X + 1, 6):
		for z in range(ORMAN_Z0, -1, 6):
			var p := Vector2(x + rs.randf_range(-1, 1), z + rs.randf_range(-1, 1))
			var c := _nokta(p, .5, rs.randf_range(34, 52), "agac")
			c.bolge = 0
			c.ag = []
			for i in 3:
				var o := rs.randf_range(.85, 1.35)
				var yon := rs.randf() * TAU
				var boy := o * rs.randf_range(.9, 1.2)
				var q := p + Vector2(cos(i * 2.1 + x), sin(i * 2.1 + x)) * rs.randf_range(1.2, 2.5)
				# Derenin yatağı açık kalır; dağın tepesindeki ağaç bodurdur.
				if dereli() and absf(q.x - dere_x(q.y)) < 4.2: q.x = dere_x(q.y) + (4.2 if q.x > dere_x(q.y) else -4.2)
				# Yolun üstü açık kalır: ağaç kenara kayar.
				# Bir yoldan itilen ağaç öteki yol parçasına düşebilir: birkaç kez dener, olmazsa dikmez.
				# Boşluk, kenara yanaşan aracın dış yüzü ile ağacın taç yarıçapı kadardır.
				var bos := YOL_BOSLUK + 1.35 * o
				for dene in 5:
					var yk := yol_yakin(q)
					if q.distance_to(yk) >= bos: break
					q = yk + ((q - yk).normalized() if q != yk else Vector2.RIGHT) * (bos + .1)
				if yol_uzak(q) < bos or dereli() and absf(q.x - dere_x(q.y)) < 3.8: continue      # dereye dikilmez
				var t := tur_rs.randf()
				var tur := 0 if t < .62 else 1 if t < .79 else 2 if t < .94 else 3
				if arazi == "dag" and yer_y(q) > 12.0:
					tur = 0
					o *= .55
					boy *= .5
				c.ag.append([tur, yer[tur].size()])
				yer[tur].append(Transform3D(Basis(Vector3.UP, yon).scaled(Vector3(o, boy, o)), _v(q, -.1)))
	_agac = []
	for t in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = turler[t]
		mm.instance_count = yer[t].size()
		for i in yer[t].size():
			mm.set_instance_transform(i, yer[t][i])
			mm.set_instance_color(i, Color.WHITE)
		var d := MultiMeshInstance3D.new()
		d.multimesh = mm
		s.add_child(d)
		_agac.append(mm)
	# Yanan yerin izi: küçük bir doku, noktalar arasında yumuşak geçer.
	_yer_g = Image.create(NX, NZ, false, Image.FORMAT_RGBA8)
	_yer_g.fill(Color(.07, .06, .055, 0))
	_yer = ImageTexture.create_from_image(_yer_g)
	# Yanık izi araziyi izler: aynı doku, yükseltili bir örtüye serilir.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boy := Vector2(NX, NZ) * 6
	var bas := Vector2(-boy.x / 2, ORMAN_Z0 - 3)
	for x in 45:
		for z in 36:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var uv := Vector2((x + q[0]) / 45.0, (z + q[1]) / 36.0)
				st.set_uv(uv)
				st.set_normal(Vector3.UP)
				st.add_vertex(_v(bas + uv * boy, .09))
	var pm := st.commit()
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = _yer
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.roughness = 1.0
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	pm.surface_set_material(0, mt)
	var y := MeshInstance3D.new()
	y.mesh = pm
	y.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(y)
	_golet(s)
	for i in s.q.get("ev", 3):
		var p := Vector2(EV_YER[i][0], EV_YER[i][1])
		var c := _nokta(p, 3.2, 38, "ev", p + Vector2(0, -5))
		c.bolge = 0
		s.engel.kutu("Ev%d" % i, p, Vector2(6.8, 4.6), EV_YER[i][2])
		var k := s._isaret(p + Vector2(-signf(p.x) * 5.0, 1.5))
		k.insan = true
		k.kisi = 2 + i % 3
		k.ev = c
		k.nefes = 99.0
		s.isaretler.append(k)
		evler.append({"p": p, "c": c, "no": i + 1})

# --- Alev --------------------------------------------------------------------

func yanan() -> Array: return h.filter(func(c): return c.guc > 0)
## Karadan ulaşılabilen alevler: zirvedekiler yalnız helikopter ve uçağın işi.
func yerden() -> Array: return h.filter(func(c): return c.guc > 0 and not c.get("zirve", false))
func zirvede() -> Array: return h.filter(func(c): return c.guc > 0 and c.get("zirve", false))

## Zirve görevinde doruk sarptır: kara ekibi ve araç çıkamaz. Yola yakın etek karadan söndürülebilir.
func _zirve_kur() -> void:
	if not hava_gorevi: return
	for c in h: if c.tip == "agac" and c.yer.y < ETEK: c.zirve = true

## Zirve görevinde alev eteğe inip yola yaklaştı mı; itfaiye ancak o zaman gelir.
func yol_tehdidi() -> bool: return hava_gorevi and not yerden().is_empty()

var _yol_uyari := false
var _oto_sondur := 0.0
func _itfaiye_araci() -> int: return s.araclar.filter(func(a): return a.tip in ITFAIYE_YOL).size()

func itfaiye_cagir() -> void:
	emirli = true
	if _itfaiye_araci() >= 2: return s.soyle("İki itfaiye aracı zaten sahada.")
	for t in ITFAIYE_YOL:
		if Oyun.bos(t) > 0 or s.satir.get("serbest", false) and s.satir.birim.count(t) < 2:
			s.destek_cagir(t)
			Ses.siren("itfaiye")
			return
	s.soyle("Boşta itfaiye aracı yok: alevin önünü havadan kes.", 4)
func tutustur(c: Dictionary, g: float) -> void:
	if c.yandi: return
	c.guc = maxf(c.guc, g)
	c.erase("kor")      # yeniden tutuşanın eski koru sayılmaz
	c.tamam = false
	c.il = 0.0
	if not c.var:
		c.var = true
		s.isaretler.append(c)
	_iz(c, .45)

func _sondur(c: Dictionary) -> void:
	c.guc = 0.0
	c.tamam = true
	c.il = 1.0
	c.islak = 1.0

## Yanan ağaç kararır, altındaki yer is tutar.
func _iz(c: Dictionary, o: float) -> void:
	if c.tip != "agac" or _agac.is_empty(): return
	for q in c.ag: _agac[q[0]].set_instance_color(q[1], Color.WHITE.lerp(Color(.16, .13, .12), o))
	_yer_g.set_pixel(int(c.no / NZ), c.no % NZ, Color(.07, .06, .055, o * .92))
	_yer_kirli = true

## Dairenin içine su düşer. Döner: söndürdüğü alev sayısı.
func sula(ic: Callable, guc: float) -> int:
	var n := 0
	for c in h:
		if not ic.call(c.yer): continue
		c.islak = 1.0
		if c.guc <= 0:
			if c.has("kor"): _sogut_kor(c)
			continue
		c.guc -= guc
		if c.guc <= .05:
			_sondur(c)
			n += 1
			# Tepeden dökülen su koru tam söndürmez: karadan soğutulmazsa yeniden alevlenir.
			if orman and c.tip == "agac" and not c.yandi and not c.get("zirve", false):
				c.kor = randf_range(22, 34)
				c.islak = .7
				c.tamam = false      # kor soğumadan yangın bitmiş sayılmaz
	for t in tanklar: if not t.pat and ic.call(t.p): t.isi = maxf(8, t.isi - 62)
	# Havadan su, yanmaya başlayan aracı da söndürür.
	for a in s.araclar:
		if not a.hava and a.get("hasar", 0.0) > 55 and ic.call(a.p):
			a.hasar = 55.0
			s.soyle("%s söndürüldü, hasarlı ama çalışıyor." % Oyun.veri.arac[a.tip], 4)
	return n

## Uçağın geciktirici karışımı: alevi söndürür, düştüğü yer de uzun süre tutuşmaz.
func karisim_at(ic: Callable) -> int:
	var n := 0
	for c in h:
		if not ic.call(c.yer): continue
		c.islak = 1.0
		c.ilac = KARISIM_SN
		_boya_kizil(c)
		if c.guc <= 0:
			if c.has("kor"): _sogut_kor(c)
			continue
		c.guc -= .85
		if c.guc <= .05:
			_sondur(c)
			n += 1
	for t in tanklar: if not t.pat and ic.call(t.p): t.isi = maxf(8, t.isi - 62)
	# Havadan su, yanmaya başlayan aracı da söndürür.
	for a in s.araclar:
		if not a.hava and a.get("hasar", 0.0) > 55 and ic.call(a.p):
			a.hasar = 55.0
			s.soyle("%s söndürüldü, hasarlı ama çalışıyor." % Oyun.veri.arac[a.tip], 4)
	# Yere serilen kırmızı şerit (düz zemin; yamaçta ağaçların ve toprağın boyası gösterir).
	if hat != null:
		for i in 7:
			var p: Vector2 = hat.c + hat.d * HAT.x * (i / 6.0 - .5) * .92
			if absf(yer_y(p)) < .05: s.efekt.leke(p + hat.d.orthogonal() * randf_range(-1.0, 1.0), Vector2(randf_range(6, 8), randf_range(7, 9.5)), atan2(-hat.d.y, hat.d.x), KARISIM_SN, Color(KARISIM, .5))
	return n

func _boya_kizil(c: Dictionary) -> void:
	if c.tip != "agac" or _agac.is_empty() or c.yandi: return
	for q in c.ag: _agac[q[0]].set_instance_color(q[1], Color.WHITE.lerp(KARISIM, .7))
	_yer_g.set_pixel(int(c.no / NZ), c.no % NZ, Color(.62, .13, .09, .82))
	_yer_kirli = true

func adim(dt: float, polis: Array) -> void:
	_sn += dt
	if _sn > _donus:
		_donus = _sn + randf_range(55, 85) * (.5 if s.q.get("degisken", false) else 1.0)
		ruzgar = ruzgar.rotated((1 if randf() < .5 else -1) * randf_range(.6, 1.1))
		if orman and ruzgar.y < .1: ruzgar = Vector2(signf(ruzgar.x) * .75, .66).normalized()
		s.soyle("Rüzgâr döndü. Alev artık başka yöne ilerliyor, ekiplerin yerini gözden geçir.", 4)
		Ses.telsiz()
	if _ocak_kalan > 0 and _sn > _ocak: _yeni_ocak()
	_arac_yanma(dt)
	el_sn = maxf(0.0, el_sn - dt)
	# Zirve görevinde çağrılan itfaiye emir beklemeden etekteki aleve yönelir; oyuncunun çektiği ekibe dokunulmaz.
	if hava_gorevi and _sn > _oto_sondur and yol_tehdidi():
		_oto_sondur = _sn + 4.0
		var alev := yerden()
		for e in s.ekipler:
			if e.tip != "fire" or e.get("elle", false) or _is(e).is != "" or s.saglam(e).is_empty(): continue
			alev.sort_custom(func(a, b): return a.yer.distance_to(e.p) < b.yer.distance_to(e.p))
			_ver(e, "sondur", alev[0])
	if not _yol_uyari and yol_tehdidi():
		_yol_uyari = true
		s.soyle("Alev eteğe indi, yola yaklaşıyor! İtfaiye çağırabilirsin.", 5)
		Ses.siren("itfaiye")
	for c in h: c.su = 0.0
	for t in tanklar: t.su = 0.0
	var kat: float = (1 + Oyun.amir_gucu(s.satir.amir, s.satir)) * s.beceri() * (1.2 if orman else 1.0)      # ağır araçlar yola geç varır, su daha etkili
	if tahliye_bekliyor and not kolluk().is_empty():
		tahliye_bekliyor = false
		kurtar()
	for a in s.araclar: _pompa_adim(a, dt, kat)
	for e in s.ekipler: if e.tip == "fire": _ekip_adim(e, dt, kat)
	_yay(dt, polis)
	_kisi_adim(dt)
	_tank_adim(dt)
	_yanik_adim(dt)
	_bitti()

func _yay(dt: float, polis: Array) -> void:
	var hiz: float = s.q.get("hiz", 1.0) * Oyun.veri.zorluk[Oyun.k.zorluk][2]
	# Çevreyi tutan polis şehirde alevin beslenmesini yavaşlatır: kapılar kapalı, yol açık kalır.
	if not orman and polis.filter(func(x): return x[1].tip != "fire" and x[0].p.distance_to(s._merkez) < 13).size() >= 2: hiz *= .6
	var k: float = (.021 if orman else .02 if fabrika else .019) * hiz * s.plan.get("yayil", 1.0)
	for c in h:
		if c.get("ilac", 0.0) > 0:
			c.ilac -= dt
			c.islak = 1.0
		elif c.islak > 0: c.islak = maxf(0, c.islak - dt / 70.0)
		if c.get("kor", 0.0) > 0 and c.guc <= 0: _kor_adim(c, dt)
		if c.guc <= 0: continue
		c.guc = clampf(c.guc + (dt * (.045 if orman else .03) * hiz if c.su <= 0 else -c.su * dt), 0, 1)
		if c.su > 0: for x in c.kom: h[x[0]].islak = minf(1, h[x[0]].islak + dt * .16)
		if c.guc <= 0:
			_sondur(c)
			continue
		c.il = 1 - c.guc
		c.yakit -= dt * c.guc
		_iz(c, clampf(.45 + (1 - c.yakit / 34.0) * .55, .45, 1.0))
		if c.yakit <= 0:
			_sondur(c)
			c.yandi = true
			_iz(c, 1.0)
			if c.tip == "ev": s.soyle("Bir ev tamamen yandı.", 4)
			continue
		if c.guc < .45 or c.su > 0: continue
		if orman and c.guc > .8 and randf() < .0035 * sert * hiz * dt: _kivilcim(c)
		for x in c.kom:
			var o: Dictionary = h[x[0]]
			if o.guc > 0 or o.yandi or o.islak > .55: continue
			var r := maxf(.12, 1 + 2.3 * sert * ruzgar.dot(x[1]))
			if o.get("zirve", false): r *= .5       # sarp kayalıkta alev daha ağır ilerler
			elif o.tip == "ev": r *= .55
			elif orman: r *= clampf(1 + (yer_y(o.yer) - yer_y(c.yer)) * .3, .7, 1.8)      # yokuş yukarı hızlı, aşağı yavaş
			elif not orman and o.y > c.y + .5: r *= 1.7        # alev yukarı tırmanır
			if randf() < k * r * c.guc * x[2] * (1 - o.islak) * dt:
				tutustur(o, .16)
				if o.tip == "ev": s.soyle("Köyde bir ev tutuştu!", 4)

## Kor: yakınında duran araç topu ya da itfaiyeci varsa soğur, yoksa süre sonunda yeniden tutuşabilir.
func _kor_adim(c: Dictionary, dt: float) -> void:
	c.kor -= dt
	if c.get("ilac", 0.0) > 0 or pompalar().any(func(a): return a.p.distance_to(c.yer) < TOP_MENZIL) or s.ekipler.any(func(e): return e.tip == "fire" and e.p.distance_to(c.yer) < 11):
		return _sogut_kor(c)
	if c.kor > 0: return
	if randf() >= .2 + .25 * sert: return _sogut_kor(c)      # kendiliğinden söndü
	c.islak = 0.0
	tutustur(c, .2)
	s.soyle("Havadan söndürülen yer yeniden alevlendi. Karadan soğutma gerek.", 4)

func _sogut_kor(c: Dictionary) -> void:
	c.erase("kor")
	c.tamam = true

func korlar() -> Array: return h.filter(func(c): return c.has("kor") and c.guc <= 0)

## Rüzgâr koru öne taşır: hattın gerisinde yeni ocak açılır.
func _kivilcim(c: Dictionary) -> void:
	var p: Vector2 = c.yer + ruzgar.rotated(randf_range(-.35, .35)) * randf_range(13, 21)
	for o in h: if o.tip == "agac" and o.guc <= 0 and not o.yandi and o.islak < .4 and o.yer.distance_to(p) < 4: return tutustur(o, .16)

## Kor uzağa sıçrar: eldeki cepheden ayrı bir yerde ikinci bir ocak açılır.
func _yeni_ocak() -> void:
	_ocak_kalan -= 1
	_ocak = _sn + randf_range(32, 46)
	var yk := yanan()
	var l := h.filter(func(c): return c.tip == "agac" and not c.yandi and c.islak < .4 and c.yer.y < -16 and yk.all(func(o): return o.yer.distance_to(c.yer) > 17))
	if l.is_empty(): return
	var bas: Dictionary = l.pick_random()
	l.sort_custom(func(a, b): return a.yer.distance_squared_to(bas.yer) < b.yer.distance_squared_to(bas.yer))
	for c in l.slice(0, 3): tutustur(c, .5)
	s.soyle("Kor sıçradı, ormanda yeni bir yangın başladı! Ekipleri böl.", 5)
	Ses.siren("itfaiye")

# --- Araçlar -----------------------------------------------------------------

func depo(a: Dictionary) -> float: return a.get("tank", 100.0)
func pompalar() -> Array: return s.araclar.filter(func(a): return a.tip in POMPA and a.indi)
func _harca(a: Dictionary, n: float) -> bool:
	if Oyun.hile("gaz"): return true
	if a.has("dol"): return false
	var once := depo(a)
	a.tank = maxf(0, once - n * s.plan.get("su", 1.0) / DEPO_KAT.get(a.tip, 1.0))
	if once > 25 and a.tank <= 25: s.soyle("%s: su azaldı. Su iste’ye bas." % Oyun.veri.arac[a.tip], 4)
	if once > 0 and a.tank <= 0: Ses.hata()
	return once > 0

func _yakin(p: Vector2, menzil: float):
	var b = null
	var en := menzil
	for c in h:
		if c.guc <= 0 or c.get("zirve", false): continue
		var d: float = c.yer.distance_to(p)
		if d < en:
			en = d
			b = c
	return b

func _pompa_adim(a: Dictionary, dt: float, kat: float) -> void:
	if not a.tip in POMPA or not a.indi: return
	if a.has("dol"):
		a.dol -= dt
		if a.dol <= 0:
			a.erase("dol")
			a.tank = 100.0
			s.soyle("%s suyunu doldurdu." % Oyun.veri.arac[a.tip])
		return
	if orman and a.tip != 1: _arac_surus(a)
	if not a.yol.is_empty(): return
	if a.tip == TANKER:
		for o in pompalar():
			if o.tip != TANKER and not o.has("dol") and depo(o) < 99 and o.p.distance_to(a.p) < 18 and _harca(a, dt * 2.0): o.tank = minf(100, depo(o) + dt * 2.0)
		return
	# Araç üstü topu ekip çalıştırır: ekibi boş bekleyen araç su sıkmaz. Ormana elle sürülen araç sıkar.
	# Merdivenlinin sepetinde kendi operatörü vardır: emir beklemez.
	if a.tip != 1 and a.tip != MERDIVENLI and not (orman and a.get("elle", false) and a.p.y < 0) and not s.ekipler.any(func(e): return e.tip == "fire" and is_same(e.kaynak, a) and _is(e).is != ""): return
	if a.tip == MERDIVENLI:
		if a.has("kur") or not emirli: return      # merdiven kurtarmadayken ya da emirsizken su sıkmaz
		return _merdiven_sik(a, dt, kat)
	var c = _yakin(a.p, TOP_MENZIL)
	if c == null or not _harca(a, dt * .9): return
	# Yakından sıkılan su daha etkilidir; menzil sonunda dağılır.
	c.su += (.06 if a.tip == 1 else .03) * s.plan.get("guc", 1.0) * kat * clampf(1.35 - c.yer.distance_to(a.p) / TOP_MENZIL * .6, .75, 1.25)
	a.su_hedef = _v(c.yer, c.y + .3)
	a.su_sn = .3

func su_iste() -> void:
	var l := pompalar().filter(func(a): return not a.has("dol") and depo(a) < 95)
	if l.is_empty(): return s.soyle("Araçların suyu dolu.")
	# Hepsi birden susmasın: önce en boş yarısı dolar.
	l.sort_custom(func(a, b): return depo(a) < depo(b))
	for a in l.slice(0, ceili(pompalar().size() / 2.0)): a.dol = DOLUM
	Ses.telsiz()
	s.soyle("Araç dolarken ona bağlı ekip su sıkamaz. %d saniye sürer." % int(DOLUM), 4)

## Hava araçları kendi uçuşunu yapar. Her adımda çağrılır.
func hava_adim(a: Dictionary, dt: float) -> void:
	if a.tip in UCAKLAR: return _ucak_adim(a, dt)
	a.destek = false
	if not a.has("hal"):
		a.hal = "gel"
		a.bek = 0.0
	if a.hal != "dok": s._surus(a, 29.0, dt)
	# Yolda yüksek uçar, gölette kovayı suya daldırır.
	a.yuk = move_toward(a.yuk, 7.3 if a.hal == "dol" else 12.0 if a.hal == "dok" else 13.5, dt * (4.0 if a.hal in ["dol", "don"] else 5.0))
	match a.hal:
		"gel": if a.yol.is_empty():
			a.indi = true
			a.hal = "hazir"
			if hava_gorevi: s.baslat()      # zirvede alev emir beklemez
			s.soyle("Yangın helikopteri hazır. Helikopter’e bas, suyun düşeceği yere dokun.", 5)
			_heli_oto_adim(a)
		"git": if a.yol.is_empty():
			a.hal = "dok"
			a.bek = KOVA_DOK
			a.vurdu = false
			Ses.gurultu("su", KOVA_DOK, .5, .4)
		"dok":
			a.bek -= dt
			# Boşaltırken ileri süzülür: su perdesi hedefin üstünden geçer.
			a.p += a.dus_yon * 2.6 * dt
			if not a.vurdu and a.bek <= KOVA_DOK - .9:
				a.vurdu = true
				var p: Vector2 = a.hed
				var n := sula(func(q): return q.distance_to(p) < KOVA, .8)
				s.soyle("Kova boşaldı, %d alev söndü." % n if n > 0 else "Su boşa gitti. Alevin üstüne dokun.")
			if a.bek <= 0:
				a.hal = "don"
				a.yol = [gol]
		"don": if a.yol.is_empty():
			a.hal = "dol"
			a.bek = 3.5
		"dol":
			a.bek -= dt
			if a.bek <= 0:
				a.hal = "hazir"
				a.yol = [a.hed + (gol - a.hed).normalized() * 16.0]
				_heli_oto_adim(a)
		"hazir": _heli_oto_adim(a)

func heliler() -> Array: return s.araclar.filter(func(a): return a.tip == HELI)
func ucaklar() -> Array: return s.araclar.filter(func(a): return a.tip in UCAKLAR)
## Kaç saniye sonra hazır; 0 hazır, -1 yok.
func bekleme(l: Array) -> int:
	var en := -1
	for a in l:
		var n := 9
		if a.has("hal"):
			match a.hal:
				"hazir": n = 0
				"git": n = 14
				"dok": n = 12
				"don": n = ceili(a.p.distance_to(gol) / 22.0 + 3.5)
				"dol": n = maxi(1, ceili(a.bek))
				"ucus": n = int(UCAK_BEKLE) + 5
				"gel": n = maxi(1, ceili(a.bek)) if a.tip in UCAKLAR else 5
		if en < 0 or n < en: en = n
	return en

## Oyuncunun emri: boştaki helikopter hemen gider, kendi kendine yola çıkmış olan yön değiştirir,
## su alan ise kovası dolunca oraya gider.
func heli_at(p: Vector2) -> void:
	emirli = true
	el_sn = EL_SN
	var l := heliler().filter(func(a): return a.get("hal", "") == "hazir" or a.get("hal", "") == "git" and a.get("oto", false))
	l.sort_custom(func(a, b): return int(a.hal == "git") * 1000 + a.p.distance_to(p) < int(b.hal == "git") * 1000 + b.p.distance_to(p))
	if not l.is_empty():
		_heli_yolla(l[0], p)
		return
	for a in heliler():
		if a.get("hal", "") in ["gel", "don", "dol", "dok"] and not a.has("sira_hed"):
			a.sira_hed = p
			s.soyle("Helikopter kovasını doldurunca oraya gidecek.")
			s.baslat()
			return
	# Hepsi emir almışsa son söz geçerli: yoldaki döner, sıradaki emir değişir.
	var yolda := heliler().filter(func(a): return a.get("hal", "") == "git")
	if not yolda.is_empty():
		yolda.sort_custom(func(a, b): return a.p.distance_to(p) < b.p.distance_to(p))
		_heli_yolla(yolda[0], p)
		return
	for a in heliler():
		if a.has("sira_hed"):
			a.sira_hed = p
			s.soyle("Helikopterin gideceği yer değişti.")
			return

func _heli_yolla(a: Dictionary, p: Vector2) -> void:
	a.oto = false
	a.hed = p
	var yon: Vector2 = (p - a.p).normalized()
	a.dus_yon = yon
	a.yol = [p - yon * 2.9]
	a.hal = "git"
	s.baslat()
	Ses.telsiz()

func ucak_at(p: Vector2) -> void:
	var l := ucaklar().filter(func(a): return a.get("hal", "") == "hazir")
	l.sort_custom(func(a, b): return a.tip < b.tip)      # ikisi de hazırsa önce büyüğü
	emirli = true
	if l.is_empty(): return s.soyle("Uçak karışım alıyor, %d saniye." % maxi(1, bekleme(ucaklar())))
	# Şerit alevin cephesi boyunca uzanır: rüzgâra dik.
	var d := ruzgar.orthogonal() if orman else Vector2.RIGHT
	if d.x < 0: d = -d
	# Geçiş ekranda soldan sağa okunsun: kameranın üstüne doğru ya da ondan uzağa uçmaz.
	d = Vector2(maxf(d.x, .2), clampf(d.y, -.35, .35)).normalized()
	hat = {"c": p, "d": d}
	l[0].hal = "ucus"
	l[0].u = -UCAK_UZAK
	l[0].p = p - d * UCAK_UZAK
	l[0].taban = ucak_irtifa(p, d)
	l[0].yuk = maxf(l[0].taban, yer_y(l[0].p) + 9.0)
	if l[0].has("g"):
		l[0].g.son = l[0].p
		l[0].g.yon = s._yone(d)
	l[0].dugum.visible = true
	s.baslat()
	Ses.telsiz()
	s.soyle("Uçak geliyor. Şeridin altındaki ekibi hemen çek!" if _altinda() else "Uçak atışa geliyor.", 4)

func _serit(q: Vector2) -> bool:
	if hat == null: return false
	var f: Vector2 = q - hat.c
	return absf(f.dot(hat.d)) < HAT.x / 2 and absf(f.cross(hat.d)) < HAT.y / 2
func _altinda() -> bool: return s.herkes().any(func(x): return _serit(x[0].p))

## Geçiş boyunca tek irtifa: atış bölgesindeki en yüksek zeminin 11 metre üstü. Alçalıp yükselmez.
func ucak_irtifa(c: Vector2, d: Vector2) -> float:
	var en := 0.0
	for i in range(-6, 7): en = maxf(en, yer_y(c + d * i * 5.0))
	return maxf(14.0, en + 11.0)

func _ucak_adim(a: Dictionary, dt: float) -> void:
	a.destek = false
	a.yol = []
	if not a.has("hal"):
		a.hal = "gel"
		a.bek = 9.0
		a.p = Vector2(0, -900)
		a.yuk = 17.0
	match a.hal:
		"gel", "dol":
			a.bek -= dt
			if a.dugum != null: a.dugum.visible = false
			if a.bek <= 0:
				if a.hal == "gel": s.soyle("Yangın uçağı hazır. Uçak’a bas, karışımı alevin önüne bırak.", 5)
				a.hal = "hazir"
				a.indi = true
		"ucus":
			var once: float = a.u
			# Uzakta hızlı gelir, atışa yaklaşırken ağırlaşır: bekleme uzamaz, geçiş seçilir.
			a.u += UCAK_HIZ * lerpf(1.0, 2.6, smoothstep(90.0, 200.0, absf(a.u))) * dt
			a.p = hat.c + hat.d * a.u
			# Yol üstünde yamaç varsa yumuşakça yükselir, içine girmez.
			a.yuk = move_toward(a.yuk, maxf(a.taban, yer_y(a.p + hat.d * 25.0) + 9.0), 22.0 * dt)
			if a.has("g"): a.g.yon = s._yone(hat.d)      # görüntü henüz kurulmamış olabilir
			if once < 14 and a.u >= 14:      # su yere indiğinde söndürür
				var n := karisim_at(_serit)
				var vur := {}
				for x in s.herkes():
					if _serit(x[0].p) and vur.get(x[1].no, 0) < 1:
						vur[x[1].no] = 1
						s._vur(x[0], x[1], 999)
				s.soyle("Tonlarca karışım ekibin üstüne düştü! Atıştan önce ekibi çek." if not vur.is_empty() else "Uçak karışımı bıraktı, %d alev söndü. Kırmızı şeridi alev geçemez." % n if n > 0 else "Kırmızı şerit hazır: alev burayı bir süre geçemez.", 4)
				Ses.gurultu("su", 1.4, .4, .6)
			if a.u > UCAK_UZAK:
				a.hal = "dol"
				a.bek = UCAK_BEKLE if a.tip == UCAK else KUCUK_UCAK_BEKLE
				hat = null
				a.p = Vector2(0, -900)

# --- Ekipler -----------------------------------------------------------------

## p'ye en yakın, zemin hizasında yanan nokta (menzil içinde).
func _alev_onu(p: Vector2, menzil: float):
	var b = null
	var en := menzil
	for c in h:
		if c.guc <= .1 or c.y >= 3: continue
		var d: float = c.yer.distance_to(p)
		if d < en:
			en = d
			b = c
	return b

## İtfaiyeci alevin içinden yürümez: önündeki alevde durur, sıkar, söndükçe ilerler. Saha yürütmeden önce sorar.
## Kurtarmaya giden ekip bunun dışındadır, yoksa mahsur kalana ulaşamaz.
func tut(u: Dictionary, e: Dictionary) -> bool:
	u.tutuk = null
	if e.tip != "fire" or _is(e).is == "kurtar" or u.has("tasir"): return false
	if u.yol.is_empty():
		# Dibinde alev parlayan bekleyen görevli geri çekilir.
		var y = _alev_onu(u.p, KACIN - 1.4)
		if y != null and u.get("cekil", 0.0) < s._zaman:
			u.cekil = s._zaman + 1.5
			var g: Vector2 = u.p + (u.p - y.yer).normalized() * 2.6
			if not s.engel.icinde(g): u.yol = [g]
		return false
	var on: Vector2 = u.p + (u.yol[0] - u.p).limit_length(1.0)
	var c = _alev_onu(on, KACIN)
	if c == null or c.yer.distance_to(on) >= c.yer.distance_to(u.p) - .01: return false
	u.tutuk = c
	u.yon = s._yone(c.yer - u.p)
	u.hareket = false
	return true


func _kaynak(e: Dictionary):
	var k = e.kaynak
	if k != null and k.tip in POMPA and s.araclar.has(k): return k
	var l := pompalar()
	if l.is_empty(): return null
	l.sort_custom(func(a, b): return a.p.distance_to(e.p) < b.p.distance_to(e.p))
	return l[0]

func _is(e: Dictionary) -> Dictionary:
	if not e.has("yg"): e.yg = {"is": "", "h": null}
	return e.yg

## Fabrika çatısına basınçlı su daha uzaktan yetişir; yoksa arka orta sıraya hiçbir yerden ulaşılamaz.
func _menzil(c: Dictionary) -> float: return MENZIL + (5.5 if fabrika and c.y > 3 else 0.0)

## Hedefe hortum boyu yaklaşır; alevin ve binanın içinde durmaz.
func _yanas(e: Dictionary, p: Vector2, r := 7.0) -> void:
	var en := 1e9
	var y: Vector2 = e.p
	var yk := yanan()
	for i in 12:
		var q := p + Vector2.from_angle(i * TAU / 12) * r
		if s.engel.icinde(q) or not orman and s.yola_cek(q).distance_to(q) > .6: continue
		var d: float = q.distance_to(e.p)
		for c in yk:
			if c.y >= 3: continue
			d += maxf(0, 6.0 - c.yer.distance_to(q)) * 9
			# Yolu alevin içinden geçen yer yerine dışarıdan ulaşılan yer seçilir.
			if Geometry2D.get_closest_point_to_segment(c.yer, e.p, q).distance_to(c.yer) < 3.5: d += 2.5
		for t in tanklar: if t.isi > 70 and not t.pat and t.p.distance_to(q) < 6: d += 14
		for o in s.ekipler: if not is_same(o, e) and o.p.distance_to(q) < 2.6: d += 8
		if d < en:
			en = d
			y = q
	s._diz(e, y)

func _ekip_adim(e: Dictionary, dt: float, kat: float) -> void:
	var g := s.saglam(e).filter(func(u): return not u.has("tasir"))      # yaralı taşıyan hortum tutmaz
	for u in e.u: u.alev = null
	if g.is_empty(): return
	var w := _is(e)
	var k = _kaynak(e)
	var hed = null
	match w.is:
		"kurtar": return      # kişiyi _kisi_adim işler
		"sogut":
			if w.h.pat or w.h.isi <= 14:
				w.is = ""
				if not w.h.pat: s.soyle("Tank soğudu. %s ekibi yeni emir bekliyor." % s.harf(e))
			else: hed = w.h
		"sondur":
			if w.h.guc <= 0:
				# Kendi cephesinde kalan aleve geçer; uzaktakine gitmek oyuncunun kararıdır.
				var c = _yakin(w.h.yer, 10.0)
				if c == null:
					w.is = ""
					if not yanan().is_empty(): s.soyle("%s ekibi cephesini söndürdü, yeni hedef bekliyor." % s.harf(e), 4)
				else:
					w.h = c
					w.dene = 0
					if c.yer.distance_to(e.p) > _menzil(c): _yanas(e, c.yer)
			if w.is != "": hed = w.h
	# Emir almayan ekip su sıkmaz: görevi olan ya da oyuncunun elle yürüttüğü ekip çalışır.
	if w.is == "" and not e.get("elle", false): return
	emirli = true
	# Alevin önünde duran, yoluna devam edebilmek için onu söndürür.
	for u in g:
		var on = u.get("tutuk")
		if on == null or on.guc <= 0: continue
		if k == null or not _harca(k, dt * .3): break
		u.alev = on
		on.su += .024 * kat
	if g.any(func(u): return not u.yol.is_empty() and u.get("tutuk") == null): return
	if hed == null: hed = _yakin(g[0].p, MENZIL)
	if hed == null: return
	if g.all(func(u): return u.p.distance_to(hed.yer) > _menzil(hed) + 1):
		var c = _yakin(g[0].p, MENZIL)
		if w.is != "" and w.get("dene", 0) < 3:
			w.dene = w.get("dene", 0) + 1
			return _yanas(e, hed.yer)
		if c == null:
			# Ulaşamadığı alevin karşısında "söndürüyor" diye donup kalmaz, yeni emir bekler.
			if w.is == "sondur":
				w.is = ""
				s.soyle("%s ekibi o aleve yetişemiyor, yeni hedef bekliyor." % s.harf(e), 4)
			return
		hed = c
	for u in g:
		if u.alev != null or u.p.distance_to(hed.yer) > _menzil(hed) + 1: continue
		if k == null or not _harca(k, dt * .3): break
		u.alev = hed
		hed.su += .024 * kat

## Seçili itfaiye ekipleri; seçim yoksa hepsi.
func _ekipler(yangin := true) -> Array:
	var l := s.secililer()
	if l.is_empty(): l = s.ekipler
	return l.filter(func(e): return (e.tip == "fire") == yangin and not e.tip in ["medic", "eod"] and not s.saglam(e).is_empty())

func _ver(e: Dictionary, is_: String, x: Dictionary) -> void:
	emirli = true
	var w := _is(e)
	w.is = is_
	w.h = x
	w.dene = 0
	if orman and e.kaynak != null: e.kaynak.erase("elle")
	e.mod = ""
	e.nokta = -1
	e.cevre = false
	if is_ == "kurtar": s._diz(e, x.p)
	elif x.yer.distance_to(e.p) > _menzil(x) - 1.5 or is_ == "sondur" and x.yer.distance_to(e.p) < 4: _yanas(e, x.yer)
	s.baslat()

func sondur() -> void:
	var y := yerden()
	var l := _ekipler()
	if l.is_empty(): return s.soyle("İtfaiye ekibi yolda." if s.ekipler.all(func(e): return e.tip != "fire") else "Önce bir itfaiye ekibi seç.")
	if y.is_empty():
		if not zirvede().is_empty(): s.soyle("Kalan alevler zirvede: oraya yalnız helikopter ve uçak yetişir.", 4)
		return
	# Ekipler ayrı alevlere dağılır.
	var al := []
	for e in l:
		var b = null
		var en := 1e9
		for c in y:
			var d: float = c.yer.distance_to(e.p) - (12.0 if c.tip == "ev" else 0.0)
			for o in al: d += maxf(0, 9 - o.yer.distance_to(c.yer)) * 2.0
			if d < en:
				en = d
				b = c
		al.append(b)
		_ver(e, "sondur", b)
	s.soyle("%s ekibi aleve gidiyor." % s.harf(l[0]) if l.size() == 1 else "%d ekip aleve dağılıyor." % l.size())

func kisiler() -> Array: return s.isaretler.filter(func(k): return k.has("insan") and not k.tamam)
func kurtar(kim = null) -> void:
	var l := kisiler() if kim == null else [kim]
	l = l.filter(func(k): return not k.has("merdiven"))
	if l.is_empty(): return
	emirli = true
	l.sort_custom(func(a, b): return a.nefes < b.nefes)
	# Merdivenli araç varsa en acil penceredekini o alır, ekipler kalanlara gider.
	for k in l.duplicate():
		var m = s.kurtarma.merdivenli(k)
		if m == null: continue
		s.kurtarma.merdivenle(m, k)
		l.erase(k)
	if l.is_empty(): return
	# Köy tahliyesi kolluğun işidir: itfaiye yangını bırakmaz. Mahsur kalanı ise itfaiye kurtarır.
	var e_ := kolluk() if orman else _ekipler()
	if orman and e_.is_empty(): return _jandarma_iste()
	if e_.is_empty(): return s.soyle("Gönderecek ekip yok.")
	if s.secililer().is_empty() and not orman:
		# Seçim yoksa tek ekip gider, ötekiler söndürmeyi bırakmaz.
		e_.sort_custom(func(a, b): return a.p.distance_to(l[0].p) + (30 if _is(a).is == "kurtar" else 0) < b.p.distance_to(l[0].p) + (30 if _is(b).is == "kurtar" else 0))
		e_ = e_.slice(0, 1)
	var bos := l.duplicate()
	for e in e_:
		if bos.is_empty(): break
		if orman: bos.sort_custom(func(a, b): return a.p.distance_to(e.p) < b.p.distance_to(e.p))
		_ver(e, "kurtar", bos.pop_front())
	s.soyle("%s ekibi %s gidiyor." % [s.harf(e_[0]), "tahliyeye" if orman else "mahsur kalanlara"])

## Tahliye yapabilecek ekipler: seçim varsa içlerindekiler, yoksa sahadaki bütün polis ve jandarma.
func kolluk() -> Array:
	var uygun := func(e): return not e.tip in ["fire", "rescue", "medic", "eod"] and not s.saglam(e).is_empty()
	var l := s.secililer().filter(uygun)
	return l if not l.is_empty() else s.ekipler.filter(uygun)

var tahliye_bekliyor := false      # jandarma yolda; gelince kendiliğinden tahliyeye başlar

func _jandarma_iste() -> void:
	if tahliye_bekliyor: return s.soyle("Jandarma yolda, gelince evleri boşaltacak.")
	tahliye_bekliyor = true
	# Polis ya da jandarma zaten yoldaysa yenisi çağrılmaz.
	if s.araclar.any(func(a): return not a.hava and not a.indi and Oyun.veri.ekip[a.tip] in ["police", "yunus", "gendarme", "riot"]): return s.soyle("Kolluk yolda, gelince evleri boşaltacak.", 4)
	# Kendi devriye aracın boştaysa o gider; yoksa il jandarması gönderir.
	if Oyun.bos(32) > 0 and s.satir != null: s.satir.birim.append(32)
	s._arac_gonder(32, s.araclar.size(), false)
	Ses.siren("itfaiye")
	s.soyle("Tahliye için jandarma çağrıldı. İtfaiye yangında kalıyor.", 4)

func sogut(t = null) -> void:
	var l := tanklar.filter(func(x): return not x.pat)
	if t == null:
		if l.is_empty(): return
		l.sort_custom(func(a, b): return a.isi > b.isi)
		t = l[0]
	var e_ := _ekipler()
	if e_.is_empty(): return s.soyle("Önce bir itfaiye ekibi seç.")
	if s.secililer().is_empty():
		e_.sort_custom(func(a, b): return a.p.distance_to(t.p) + (40 if _is(a).is == "sogut" else 0) < b.p.distance_to(t.p) + (40 if _is(b).is == "sogut" else 0))
		e_ = e_.slice(0, 1)
	for e in e_: _ver(e, "sogut", t)
	s.soyle("%s ekibi tankı soğutuyor." % s.harf(e_[0]))

func _kisi_adim(dt: float) -> void:
	for k in s.isaretler:
		if not k.has("insan") or k.tamam: continue
		var gorevli := 0
		for e in s.ekipler:
			if not e.has("yg") or e.yg.is != "kurtar" or not is_same(e.yg.h, k): continue
			var g := s.saglam(e)
			gorevli += g.filter(func(u): return u.p.distance_to(k.p) < 4.5).size()
			if gorevli == 0 and not g.is_empty() and g.all(func(u): return u.yol.is_empty()) and g[0].p.distance_to(k.p) > 4.5: s._diz(e, k.p)
		var ates: float = k.ev.guc if k.has("ev") else h.filter(func(c): return c.guc > .6 and c.y < 3 and c.yer.distance_to(k.p) < 4).size()
		if k.has("ev"):
			if ates > .5:
				k.nefes -= dt * 5
			if k.nefes <= 0: _kayip(k)
		else:
			var once: float = k.nefes
			k.nefes -= dt * (1.0 + .4 * minf(2, ates)) * (.4 if k.has("merdiven") else 1.0)
			if once > 20 and k.nefes <= 20: s.soyle("Mahsur kişinin nefesi azaldı. Kurtar’a bas.", 4)
			if k.nefes <= 0: _kayip(k)
		if k.tamam or gorevli == 0 or k.has("merdiven"): continue
		k.il += dt * .05 * gorevli / (1 + .5 * minf(2, ates))
		if k.il < 1: continue
		k.tamam = true
		for i in k.kisi: s.sahne.append({"p": k.p + Vector2(i * .9, 0), "yon": 0.0, "no": randi() % 1000, "ey": Modeller.YURU, "yol": [k.p + Vector2(i, 4), Vector2(3.5 + i, 26 if orman else 12)], "hiz": 3.0, "sn": 14.0 if orman else 6.0})
		s.soyle("Ev boşaltıldı, %d kişi güvende." % k.kisi if orman else "Bir kişi kurtarıldı.")
		Ses.telsiz()
		var kal := kisiler()
		for e in s.ekipler:
			if not e.has("yg") or e.yg.is != "kurtar" or not is_same(e.yg.h, k): continue
			# Aynı ekip sıradakine geçer; kimse kalmadıysa itfaiye alevin başına döner.
			var bos := kal.filter(func(x): return not s.ekipler.any(func(o): return o.has("yg") and o.yg.is == "kurtar" and is_same(o.yg.h, x)))
			if not bos.is_empty():
				bos.sort_custom(func(a, b): return a.p.distance_to(e.p) < b.p.distance_to(e.p))
				_ver(e, "kurtar", bos[0])
			else:
				e.yg.is = ""
				var c = _yakin(e.p, 14.0)
				if e.tip == "fire" and c != null: _ver(e, "sondur", c)

func _kayip(k: Dictionary) -> void:
	k.tamam = true
	k.oldu = true
	s.yarali += k.kisi
	s.sivil_yarali += k.kisi
	s.soyle("Mahsur kalan %d kişiye geç kalındı." % k.kisi, 5)
	Ses.hata()
	for e in s.ekipler: if e.has("yg") and e.yg.is == "kurtar" and is_same(e.yg.h, k): e.yg.is = ""

func _tank_adim(dt: float) -> void:
	for t in tanklar:
		if t.pat: continue
		var isi := 0.0
		for c in h: if c.guc > 0: isi += c.guc * clampf(1 - (c.yer.distance_to(t.p) - 5) / 9.0, 0, 1)
		var once: float = t.isi
		t.isi = clampf(t.isi + dt * (minf(2.6, isi * .62) - .25 - t.su * 50.0), 8, 100)
		if once < 60 and t.isi >= 60: s.soyle("Tank ısınıyor. Soğut’a bas, yoksa patlar.", 4)
		if once < 85 and t.isi >= 85:
			s.soyle("Tank patlamak üzere!", 4)
			Ses.siren("itfaiye")
		if t.isi >= 100: _patlat(t)

func _patlat(t: Dictionary) -> void:
	t.pat = true
	patlayan += 1
	var p := Vector3(t.p.x, 1.5, t.p.y)
	for i in 70: s.efekt.at("alev", p + s.efekt.rast(1.2), s.efekt.rast(9.0) + Vector3(0, 6, 0), randf_range(.5, 1.3), 1.6, 4.2, Color.WHITE, 2, 1, 1.4, .5)
	for i in 34: s.efekt.at("duman", p + s.efekt.rast(1.5), s.efekt.rast(4.0) + Vector3(0, 6, 0), randf_range(2.5, 5), 2.0, 7.0, Color(.12, .11, .11, .75), 0, .6, .7, 1.2)
	s.efekt.at("parlama", p, Vector3.ZERO, .5, 26, 32, Color(1, .6, .25, .6), 4)
	s.efekt.leke(t.p, Vector2(9, 9), randf() * TAU, 9999, Color(.05, .05, .06, .75))
	Ses.gurultu("silah", 1.2, .12, .9)
	for c in h: if c.yer.distance_to(t.p) < 11: tutustur(c, .75)
	for o in tanklar: if not o.pat: o.isi = maxf(o.isi, o.isi + 22 if o.p.distance_to(t.p) < 9 else o.isi)
	for x in s.herkes(): if x[0].p.distance_to(t.p) < 8.5: s._vur(x[0], x[1], 999)
	s.soyle("Tank patladı!", 5)

## Alevin dibinde kalan görevli yanar.
func _yanik_adim(dt: float) -> void:
	var y := h.filter(func(c): return c.guc > .6 and c.y < 3 and c.su <= 0)
	for x in s.herkes():
		var u: Dictionary = x[0]
		var yakin := y.any(func(c): return c.yer.distance_squared_to(u.p) < 6.8)
		u.yan = maxf(0, u.get("yan", 0.0) + (dt if yakin else -dt))
		if u.yan < 4.5: continue
		u.yan = 0.0
		s._vur(u, x[1], 34)
		if x[1].get("yan_uyari", -99.0) < s._zaman - 8:
			x[1].yan_uyari = s._zaman
			s.soyle("%s ekibi alevin içinde kaldı. Geri çek!" % s.harf(x[1]), 4)

func oran() -> float: return h.filter(func(c): return c.tip == "agac" and (c.yandi or c.guc > .3)).size() / maxf(1, h.filter(func(c): return c.tip == "agac").size())

func _bitti() -> void:
	if s.asama == "son": return
	if orman:
		var y := evler.filter(func(e): return e.c.yandi).size()
		if y > evler.size() / 2: return _kaybet("%d ev yandı, köy kaybedildi." % y)
		if oran() > .62: return _kaybet("Ormanın yarısından çoğu yandı.")
	elif fabrika:
		if patlayan >= 2: return _kaybet("İki tank patladı, tesis kaybedildi.")
		if h.filter(func(c): return c.guc > .8).size() > h.size() * .72: return _kaybet("Alev bütün fabrikayı sardı, çatı çöktü.")
	elif not s.q.get("arac", false):
		for i in s.noktalar.size():
			var l := h.filter(func(c): return c.bolge == i)
			if l.filter(func(c): return c.guc > .85).size() >= l.size() * .9: return _kaybet("Alev bütün binayı sardı.")
	if not yanan().is_empty(): return
	if _ocak_kalan > 0:
		_ocak = minf(_ocak, _sn + 4)
		return
	if not emirli: return _kaybet("Alev yakacağını yakıp söndü: ekiplere hiç emir verilmedi.")
	for x in s.herkes(): x[0].alev = null
	for k in s.isaretler:
		if k.has("insan") and not k.tamam:
			k.tamam = true
	for n in s.noktalar: n.tamam = true
	s.asama_no = s.noktalar.size() - 1

func _kaybet(t: String) -> void:
	s.neden = t
	s._sonuc(false)

# --- Oyuncu ------------------------------------------------------------------

## Alt paneldeki düğmeler: [yazı, simge, iş, tür, öncelik, alt yazı]
func dugmeler(mod: String, mod_ac: Callable) -> Array:
	var l := []
	var se := _ekipler()
	var y := yanan().size()
	var is_: Array = se.map(func(e): return _is(e).is)
	if hava_gorevi:
		var cagir := yol_tehdidi() and _itfaiye_araci() < 2
		l.append(["İtfaiye", "su", itfaiye_cagir if cagir else func(): s.soyle("İtfaiye sahada." if _itfaiye_araci() > 0 else "Alev yola inmeden itfaiye gelmez."), "tehlike" if cagir else "gri", 0, "Alev yola indi" if cagir else "Sahada" if _itfaiye_araci() > 0 else "Yol güvende"])
	l.append(["Söndür", "su", sondur, "gri" if hava_gorevi and _ekipler().is_empty() else "yesil" if "sondur" in is_ else "", 0, "%d alev" % y])
	var k := kisiler()
	# Düğmeler yer değiştirmesin: işi biten yer gri kalır.
	if k.is_empty() and s.q.has("insan") or k.is_empty() and orman and not hava_gorevi: l.append(["Tahliye" if orman else "Kurtar", "kurtar", func(): s.soyle("İçeride kimse kalmadı."), "gri", 1, "Kimse yok"])
	if not k.is_empty():
		var az: bool = k.any(func(x): return x.nefes < 25)
		l.append(["Tahliye" if orman else "Kurtar", "kurtar", kurtar, "tehlike" if az else "yesil" if s.ekipler.any(func(e): return _is(e).is == "kurtar") else "", 1, "%d kişi" % k.reduce(func(t, x): return t + x.kisi, 0)])
	var ta := tanklar.filter(func(t): return not t.pat)
	if not ta.is_empty():
		var en: float = ta.reduce(func(m, t): return maxf(m, t.isi), 0.0)
		l.append(["Soğut", "tank", sogut, "tehlike" if en > 60 else "yesil" if "sogut" in is_ else "", 1, "Tank %%%d" % en])
	if not orman and k.any(func(x): return x.has("kat")) and not s.araclar.any(func(a): return a.tip == 26) and Oyun.bos(26) > 0:
		l.append(["Merdivenli", "kurtar", func():
			s.destek_cagir(26)
			Ses.siren("itfaiye"), "", 2, "Merkezden iste"])
	var buyuk: bool = orman or fabrika or Oyun.buyuk(s.q)
	for x in [["heli", "Helikopter", heliler(), HELI], ["ucak", "Uçak", ucaklar(), UCAK]]:
		var b := bekleme(x[2])
		if x[0] == "ucak" and Oyun.bos(UCAK) == 0 and Oyun.bos(47) > 0: x[3] = 47      # merkezde yalnız küçüğü varsa o gelir
		if b < 0:
			if buyuk and Oyun.bos(x[3]) > 0: l.append([x[1], x[0], func():
				s.destek_cagir(x[3])
				Ses.siren("itfaiye"), "", 2, ("Küçük · iste" if x[3] == 47 else "Büyük · iste") if x[0] == "ucak" else "Merkezden iste"])
			continue
		var ad := ""      # hangi uçağın geleceği düğmede yazar
		if x[0] == "ucak":
			var hazir_ := ucaklar().filter(func(a): return a.get("hal", "") == "hazir")
			ad = "Büyük" if (hazir_ if not hazir_.is_empty() else ucaklar()).any(func(a): return a.tip == UCAK) else "Küçük"
		l.append([x[1], x[0], mod_ac.bind(x[0]), "yesil" if mod == x[0] else "gri" if b > 0 and x[0] != "heli" else "turuncu", 1, "Yere dokun" if mod == x[0] else ("Devral" if heli_oto() else "%d sn" % b) if b > 0 and x[0] == "heli" else "%d sn" % b if b > 0 else "Su dolu" if x[0] == "heli" else "%s · dolu" % ad])
	var p := pompalar()
	if not p.is_empty() and not Oyun.hile("gaz"):
		var dol := p.filter(func(a): return a.has("dol"))
		var az: float = p.reduce(func(m, a): return minf(m, 100.0 if a.has("dol") else depo(a)), 100.0)
		l.append(["Su iste", "depo", su_iste, "tehlike" if az <= 25 else "gri" if not dol.is_empty() and az > 60 else "", 2, "Doluyor %d" % ceili(dol[0].dol) if not dol.is_empty() and az > 25 else "Depo %%%d" % az])
	return l

func imza() -> String:
	var p := pompalar()
	return str(yanan().size(), kisiler().size(), kisiler().any(func(x): return x.nefes < 25), tanklar.map(func(t): return int(t.isi / 4)), bekleme(heliler()), bekleme(ucaklar()),
		p.map(func(a): return [int(depo(a) / 5), ceili(a.get("dol", 0))]), s.ekipler.map(func(e): return _is(e).is))

## Yangındaki bir şeye dokunuldu mu? Seçili ekip, seçim yoksa en yakın ekip oraya gider.
func dokun(p: Vector2, nok: Callable) -> bool:
	var en := 34.0
	var x = null
	var ne := ""
	for k in kisiler():
		var d: float = nok.call(k.pen if k.has("kat") else k.p, k.get("kat", 1.6)).distance_to(p)
		if d < en: en = d; x = k; ne = "kurtar"
	for t in tanklar:
		var d: float = nok.call(t.p, 1.8).distance_to(p)
		if not t.pat and d < en: en = d; x = t; ne = "sogut"
	for c in h:
		if c.guc <= 0: continue
		var d: float = nok.call(c.yer, c.y + .6).distance_to(p)
		if d < en: en = d; x = c; ne = "sondur"
	if x == null: return false
	if ne == "sondur" and x.get("zirve", false):
		# Zirveye dokununca hazır helikopter gider.
		if not heliler().is_empty(): heli_at(x.yer)
		else: s.soyle("Zirveye kara ekibi çıkamaz. Helikopter ya da uçak gönder.", 4)
		return true
	if ne == "kurtar": kurtar(x)
	elif ne == "sogut": sogut(x)
	else:
		var l := _ekipler()
		if l.is_empty(): return false
		if s.secililer().is_empty():
			l.sort_custom(func(a, b): return a.p.distance_to(x.yer) + (0 if _is(a).is == "" else 14) < b.p.distance_to(x.yer) + (0 if _is(b).is == "" else 14))
			l = l.slice(0, 1)
		for e in l: _ver(e, "sondur", x)
		s.soyle("%s ekibi bu aleve gidiyor." % s.harf(l[0]))
	return true

func durum() -> String:
	if hava_gorevi: return "Orman %%%d · %d alev · %s" % [roundi(oran() * 100), yanan().size(), "yol tehlikede" if yol_tehdidi() else "yalnız hava"]
	if orman: return "Orman %%%d · %d alev · %d ev" % [roundi(oran() * 100), yanan().size(), evler.filter(func(e): return not e.c.yandi).size()]
	return "%d alev%s" % [yanan().size(), " · %d kişi mahsur" % kisiler().size() if not kisiler().is_empty() else ""]

## [yazı, parlayan düğmenin simgesi]
func adim_yazisi() -> Array:
	var se := s.ekipler.filter(func(e): return e.tip == "fire" and not s.saglam(e).is_empty())
	if se.is_empty(): return ["İtfaiye yolda.", ""]
	var ta := tanklar.filter(func(t): return not t.pat and t.isi > 60)
	if not ta.is_empty() and not se.any(func(e): return _is(e).is == "sogut"): return ["Tank ısınıyor. Soğut’a bas, yoksa patlar.", "tank"]
	if yanan().is_empty() and not korlar().is_empty(): return ["Alev bitti ama kor duruyor. Ekibi ya da aracı yaklaştır, ya da üstüne bir kova daha dök.", "su"]
	if not zirvede().is_empty():
		if not heli_oto() and bekleme(heliler()) == 0: return ["Zirvede yangın var: yalnız hava aracı yetişir. Helikopter’e bas, zirveye dokun.", "heli"]
		if bekleme(ucaklar()) == 0: return ["Zirvede yangın var. Uçak’la karışım bırak.", "ucak"]
	if not emirli: return ["Önce emir ver: aleve dokun ya da Söndür’e bas. Helikopter ve merdivenli ondan sonra kendi de çalışır." if not hava_gorevi else "Helikopter’e bas, aleve dokun. İlk emirden sonra helikopter kendi de gider.", "heli" if hava_gorevi else "su"]
	var k := kisiler()
	if not k.is_empty() and not s.ekipler.any(func(e): return e.has("yg") and e.yg.is == "kurtar"):
		if orman and not tahliye_bekliyor: return ["Tahliye’ye bas, polis ya da jandarma evleri boşaltsın.", "kurtar"]
		if not orman and (se.size() > 1 or k.any(func(x): return x.nefes < 40)): return ["İçeride mahsur kalan var. Kurtar’a bas.", "kurtar"]
	if not Oyun.hile("gaz") and pompalar().any(func(a): return depo(a) <= 25 and not a.has("dol")): return ["Araçların suyu bitiyor. Su iste’ye bas.", "depo"]
	if se.any(func(e): return _is(e).is == ""): return ["Alevin üstüne dokun ya da Söndür’e bas. Ekip kendi cephesinden uzağa gitmez.", "su"]
	if not heli_oto() and bekleme(heliler()) == 0: return ["Helikopter hazır. Bas, sonra suyun düşeceği yere dokun.", "heli"]
	if bekleme(ucaklar()) == 0: return ["Uçak hazır. Alevin önüne karışım bırak, altında ekip kalmasın.", "ucak"]
	return []

func kayip_ipucu() -> String:
	if hava_gorevi: return "Uçağın kırmızı şeridini alevin önüne çek, helikopter kovasını hiç boş bekletme."
	if patlayan > 0: return "Isınan tankı erken soğut. Bir ekibi baştan tanklara ver, helikopter kovası da tankı soğutur."
	if orman: return "Alevin arkasından değil önünden kes. Rüzgâr okuna bak, suyu alevin gideceği yere bıraktır, Helikopter ve Uçak’ı hiç boş bekletme."
	return "Ekipleri ayrı alevlere dağıt, su bitmeden Su iste’ye bas. Polis çevreyi tutarsa alev yavaşlar."

# --- Görüntü -----------------------------------------------------------------

func ciz(dt: float) -> void:
	if _yer_kirli and _yer != null:
		_yer_kirli = false
		_yer.update(_yer_g)
	var y := yanan()
	# Çok alev varken her birine düşen parçacık azalır; telefonda takılmaz.
	var pay := minf(1.0, 20.0 / maxf(1, y.size()))
	var ruz := Vector3(ruzgar.x, 0, ruzgar.y) * sert
	for c in y:
		var v := _v(c.yer, c.y)
		if orman:
			# Alev gövdeden başlar, güçlendikçe tepeye sıçrar; dibinde kor parıltısı kalır.
			s.efekt.alev(v + s.efekt.rast(1.4) * Vector3(1, 0, 1) + Vector3(0, .2, 0), (.8 + .9 * c.guc) * IRI, dt * pay, .8, false)
			if c.guc > .5: s.efekt.alev(v + s.efekt.rast(.6) * Vector3(1, 0, 1) + Vector3(0, 1.6 + c.guc, 0), (.9 + 1.3 * c.guc) * IRI, dt * pay * .7, .5, false)
			for i in s.efekt.adet(.8 * pay, dt): s.efekt.at("parlama", _v(c.yer, c.y + .5), Vector3.ZERO, 1.1, 6.0 * IRI, 6.8 * IRI, Color(1, .36, .06, .11 * c.guc), 4)
			for i in s.efekt.adet(2.4 * pay * c.guc * sert, dt): s.efekt.at("alev", v + Vector3(0, 2.5, 0) + s.efekt.rast(1.0), ruz * randf_range(5, 10) + Vector3(randf_range(-1, 1), randf_range(1.5, 4), randf_range(-1, 1)), randf_range(1.0, 2.2), .12, .05, Color(1, .62, .18, 1), 3, -1.2, .3, 1.2, .03)
			for i in s.efekt.adet(3.2 * pay * c.guc, dt): s.efekt.at("duman", v + Vector3(randf_range(-1, 1), 3.4, randf_range(-1, 1)), ruz * 3.5 + Vector3(0, 3.0, 0), randf_range(2.6, 4.2), 1.8 * IRI, 5.6 * IRI, Color(.2, .185, .18, .42), 0, .2, .3, 1.0)
		else: s.efekt.alev(v, (.55 + .75 * c.guc) * (1.7 if fabrika else 1.2), dt * pay, .55)
		if c.su > 0: s.efekt.buhar(v + Vector3(0, .3, 0), 9, dt)
	if orman and not y.is_empty():
		# Cephenin tamamından yükselip rüzgârla yatan duman sütunu.
		for i in s.efekt.adet(minf(9.0, 1.5 + y.size() * .15), dt):
			var c: Dictionary = y.pick_random()
			s.efekt.at("duman", _v(c.yer, c.y + randf_range(5, 8)), ruz * randf_range(3, 6) + Vector3(0, randf_range(3, 4.5), 0), randf_range(5, 8), 3.0 * IRI, randf_range(9, 13) * IRI, Color(.3, .28, .27, .3), 0, .1, .15, 1.3)
	for c in h:
		if c.get("kor", 0.0) > 0 and c.guc <= 0: s.efekt.buhar(_v(c.yer, c.y + .6), .5, dt, Color(.5, .48, .46, .4))
	for t in tanklar:
		if t.pat: s.efekt.alev(Vector3(t.p.x, .6, t.p.y), 1.1, dt * .6, .8)
		elif t.isi > 55: s.efekt.buhar(Vector3(t.p.x, 2.8, t.p.y), (t.isi - 50) * .25, dt, Color(.85, .85, .85, .35))
	for a in s.araclar:
		var hs: float = a.get("hasar", 0.0)
		if hs >= TUTUSMA or hs > 0 and not a.hava and h.any(func(c): return c.guc > .25 and c.y < 3 and c.yer.distance_to(a.p) < YANMA_R):
			s.efekt.alev(_v(a.p, 2.4), .5 + hs / 100.0, dt, .8)
		if a.tip == HELI: _kova_ciz(a, dt)
		elif a.tip in UCAKLAR and a.get("hal", "") == "ucus":
			if a.dugum != null:
				a.dugum.scale = Vector3.ONE * 1.25
			if absf(a.u) < HAT.x / 2 + 2 and dt > 0: _perde(a, dt)

## Kova: uzun halatın ucunda sallanır, gölette dolar, boşalırken devrilip suyu sütun hâlinde döker.
func _kova_ciz(a: Dictionary, dt: float) -> void:
	if a.dugum == null or not a.has("hal"): return
	var kv: Node3D = a.dugum.get_node_or_null("Govde/Ic/Kova")
	var dok: bool = a.hal == "dok"
	if kv != null:
		var yat := .0
		if a.hal in ["git", "don"] and not a.yol.is_empty(): yat = -.22      # hızlanınca geride kalır
		kv.rotation.x = lerpf(kv.rotation.x, yat + sin(s._zaman * 2.2) * .05, minf(1, dt * 3))
		kv.rotation.z = sin(s._zaman * 1.7) * .04
		var govde: Node3D = kv.get_node("Torba")
		govde.rotation.x = lerpf(govde.rotation.x, -.5 if dok else 0.0, minf(1, dt * 4))
	if dt <= 0: return
	var ef := s.efekt
	if a.hal == "dol":
		# Suya dalan kovanın çevresinde halka halka sıçrama.
		for i in ef.adet(70, dt):
			var y := Vector2.from_angle(randf() * TAU)
			ef.at("su", ef.v3(a.p + y * randf_range(.8, 1.8), .2), ef.v3(y * randf_range(1, 3.5), randf_range(1.5, 4)), .6, .16, .4, Color(.85, .95, 1, .7), 3, -10, 0, 0, .03)
		for i in ef.adet(14, dt): ef.at("kopuk", ef.v3(a.p + Vector2.from_angle(randf() * TAU) * 1.5, .3), Vector3(randf_range(-1, 1), .6, randf_range(-1, 1)), 1.2, .8, 2.6, Color(.93, .97, 1, .35), 0, 0, 1, .4)
		return
	if not dok or a.bek < .25: return
	var agiz := _v(a.p, a.yuk - 6.4)
	var ileri := ef.v3(a.dus_yon)
	var yuk: float = maxf(2.0, a.yuk - 6.4)
	var sure := sqrt(2.0 * yuk / 9.0)
	# Sık su sütunu
	for i in ef.adet(640, dt):
		ef.at("su", agiz + ef.rast(.45), ileri * randf_range(1.0, 4.5) + Vector3(randf_range(-1.4, 1.4), randf_range(-5, -2), randf_range(-1.4, 1.4)), sure * randf_range(.7, 1.0), .35, randf_range(.8, 1.5), Color(.92, .97, 1, .9), 3, -8, 0, 0, .09)
	# Açılarak dağılan beyaz perde
	for i in ef.adet(170, dt):
		ef.at("kopuk", agiz + ef.rast(.5) - Vector3(0, randf() * 2.0, 0), ileri * randf_range(.5, 3.5) + Vector3(randf_range(-1.5, 1.5), randf_range(-6, -2.5), randf_range(-1.5, 1.5)), randf_range(1.6, 2.8), .8, randf_range(3.4, 5.6), Color(.95, .98, 1, .6), 0, -1.6, .9, .5)
	# Yere çarpınca yayılan su ve buhar
	for i in ef.adet(70, dt):
		var y := Vector2.from_angle(randf() * TAU)
		var q: Vector2 = a.p + y * randf_range(.3, 2.5)
		ef.at("kopuk", _v(q, .5), ef.v3(y * randf_range(2, 6), randf_range(.4, 2.6)), randf_range(1.4, 2.4), 1.0, randf_range(2.8, 4.6), Color(.94, .97, 1, .42), 0, -.6, 1.6, .7, 0, sure * .8)

## Uçağın karnından boşalan su: çekirdekte ağır su, çevresinde yayılıp asılı kalan beyaz perde.
func _perde(a: Dictionary, dt: float) -> void:
	var ef := s.efekt
	var d: Vector2 = hat.d
	var yan := d.orthogonal()
	var ust: float = a.yuk - .2
	var dusus: float = maxf(1.0, (ust - yer_y(a.p)) / 11.0)      # yüksekten atışta su daha hızlı iner
	for i in ef.adet(380, dt):
		var q: Vector2 = a.p + yan * randf_range(-1.2, 1.2) - d * (1.0 + randf() * UCAK_HIZ * dt)
		ef.at("su", Vector3(q.x, ust, q.y), ef.v3(d * randf_range(5, 13) + yan * randf_range(-2.4, 2.4), randf_range(-11, -4) * dusus), randf_range(.8, 1.2), .6, randf_range(1.3, 2.4), Color(.82, .2, .17, .9), 3, -8, .3, .2, .12)
	# Aşağı doğru kabaran, ardında asılı kalan perde
	for i in ef.adet(170, dt):
		var q: Vector2 = a.p + yan * randf_range(-1.6, 1.6) - d * (1.5 + randf() * UCAK_HIZ * dt)
		var in_ := randf()
		ef.at("kopuk", Vector3(q.x, ust - randf() * 1.5, q.y), ef.v3(d * randf_range(2, 11) + yan * randf_range(-3.0, 3.0), (-3.0 - in_ * 11.0) * dusus), randf_range(1.5, 2.5), .9, 2.6 + in_ * 3.4, Color(.9, randf_range(.3, .42), .3, randf_range(.26, .46)), 0, -1.6, 1.0, .5)
	for i in ef.adet(70, dt):
		var y := Vector2.from_angle(randf() * TAU)
		var q: Vector2 = a.p - d * randf_range(0, 5) + yan * randf_range(-4, 4)
		ef.at("kopuk", _v(q, .5), ef.v3(d * randf_range(2, 6) + y * 2.5, randf_range(.5, 2.6)), randf_range(1.6, 2.4), 1.0, randf_range(2.8, 4.6), Color(.88, .42, .36, .3), 0, -.3, 1.3, .8, 0, .9)

func ciz_ust(u, t: float) -> void:
	for ta in tanklar:
		if not ta.pat: u.etiket(u.nok(ta.p, 3.4), "Tank %%%d" % ta.isi, Color("b42839") if ta.isi > 60 and (ta.isi < 85 or sin(t * 12) > -.3) else Color("c2410c") if ta.isi > 35 else Color("3b5168"), 13)
	for a in s.araclar:
		var hs: float = a.get("hasar", 0.0)
		if hs > 0: u.etiket(u.nok(a.p, 5.4), "YANIYOR %%%d" % hs if hs >= TUTUSMA else "Hasar %%%d" % hs, Color("b42839") if hs >= 45 else Color("c2410c"), 13)
	var z := [] if hava_gorevi else zirvede()
	if not z.is_empty():
		var c: Dictionary = z[0]
		u.etiket(u.nok(c.yer, c.y + 4.5), "Zirve: yalnız hava", Color("7a2fb8"), 13)
	var secili = s.araba_secili
	if secili != null and secili.tip == MERDIVENLI and secili.indi: u._halka(secili.p, MERDIVEN_MENZIL, Color("ffd257"), .2)
	for k in kisiler():
		var y := "%d kişi" % k.kisi if k.has("ev") else "%d sn" % ceili(k.nefes)
		u.etiket(u.nok(k.pen if k.has("kat") else k.p, k.get("kat", 1.0) + 1.6), y if k.il <= 0 else "%%%d" % int(minf(1, k.il) * 100), Color("b42839") if k.nefes < 25 else Color("057b82"), 13)
		u._halka(k.p, 1.1 + .15 * sin(t * 4), Color("1fd6c4"))
	for e in evler:
		if e.c.guc > 0: u.etiket(u.nok(e.p, 5.4), "Ev yanıyor", Color("b42839"), 14)
	for c in h: if c.guc > 0 and c.su > 0: u.etiket(u.nok(c.yer, c.y + 2.1), "%%%d" % int(c.guc * 100), Color("c2410c"), 12)
	for a in s.araclar:
		if a.tip in POMPA and a.indi and not Oyun.hile("gaz"):
			var r: Rect2 = u.etiket(u.nok(a.p, 3.6), "Su doluyor" if a.has("dol") else "Su %%%d" % depo(a), Color("1d5fa8") if depo(a) > 25 or a.has("dol") else Color("b42839"), 12)
			u.draw_rect(Rect2(r.position + Vector2(2, r.size.y + 2), Vector2((r.size.x - 4) * (1 - a.dol / DOLUM if a.has("dol") else depo(a) / 100.0), 4)), Color("6fc3ff"))
		elif a.tip == HELI and a.get("hal", "") == "git": u._halka(a.hed, KOVA, Color("6fc3ff"), .15)
	if hat != null:
		var f: Vector2 = hat.d * HAT.x / 2
		var g: Vector2 = hat.d.orthogonal() * HAT.y / 2
		var l := [hat.c - f - g, hat.c + f - g, hat.c + f + g, hat.c - f + g].map(func(p): return u.nok(p, .1))
		if ucaklar().any(func(a): return a.get("u", 0.0) < 0):
			u.draw_colored_polygon(PackedVector2Array(l), Color(1, .3, .2, .18 + .08 * sin(t * 9)))
			for i in 4: u.draw_dashed_line(l[i], l[(i + 1) % 4], Color("ffb3a7"), 3, 10)

## Rüzgâr oku: alevin gittiği yön, ekrandaki gerçek yönüyle.
func ruzgar_ciz(u, yer: Vector2) -> void:
	var o: Vector2 = u.nok(s._merkez)
	var v: Vector2 = (u.nok(s._merkez + ruzgar * 4) - o).normalized()
	if o.x < -900: v = ruzgar
	u.draw_circle(yer, 21, Color("0b2140"))
	u.draw_circle(yer, 19, Color("1d4066"))
	u.draw_colored_polygon(PackedVector2Array([yer + v * 15, yer + v.orthogonal() * 7 - v * 3, yer - v * 0.5, yer - v.orthogonal() * 7 - v * 3]), Color("ffd257"))
	u.draw_line(yer - v * 1, yer - v * 13, Color("ffd257"), 3.5)
	var t := "Rüzgâr" + (" sert" if sert > .7 else "")
	u.draw_string_outline(Arayuz.baslik_font, yer + Vector2(28, 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 6, Color("0b2140"))
	u.draw_string(Arayuz.baslik_font, yer + Vector2(28, 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("ffe7a3"))
