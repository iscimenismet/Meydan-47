class_name KonvoySinema
extends Sinema
## VIP konvoyunda pusunun fark edilişi. Oyuncu öncü aracın ön yolcu koltuğundadır: sürücüyle ve
## telsizle konuşulur, ileride bir şey görülür, konvoy sırayla fren yapar. Görüntü gerçek yolda, gerçek
## araçlarla oynar; bitince (ya da "Geç" ile) araçlar yerlerine oturur ve pusu başlar.

const ICERI := 4.0
const YUZ := 29.6            # yakın plan: yüz ve öne eğilme
const ILERI := 31.0          # baktığı yer
const YAVAS := 27.5          # viraj dönüldü, adamlar uzakta: ayak gazdan çekilir
const FREN := 34.0           # sert fren
const FREN_SN := 3.5
const GENIS := 38.6          # konvoyun tamamı
const SON := 44.8
const HIZ := 12.5
const HIZ_YAVAS := 5.0       # sert frenden önceki hız
const YOL := HIZ * YAVAS + (HIZ + HIZ_YAVAS) * .5 * (FREN - YAVAS) + HIZ_YAVAS * FREN_SN * .5      # film boyunca gidilen yol
const GOZ := Vector3(.42, 1.93, .12)

# [an, konuşan, söz]. Satırlar kaynak/ses/v3.py'de de durur: ses dosyasının adı sözden türer.
const AKIS := [
	[4.2, "surucu", "Bugün yollar biraz fazla sakin, fark ettin mi?"],
	[7.9, "koruma", "Evet, ben de fark ettim. Biraz garip."],
	[11.3, "telsiz", "Merkezden tüm birimlere, konvoy hareket halinde. Herhangi bir olumsuzluk var mı?"],
	[17.5, "koruma", "Şu an için herhangi bir olumsuzluk görünmüyor, devam ediyoruz."],
	[22.0, "arka", "Başkanımız araçta, her şey yolunda."],
	[25.1, "surucu", "Şu virajı geçtik mi yol biraz daha açılıyor."],
	[28.2, "koruma", "Bir dakika… Yavaşla."],
	[30.2, "surucu", "Ne oldu?"],
	[31.5, "koruma", "İleride bir şey var. Dur, dur!"],
	[34.0, "surucu", "Tamam, duruyorum!"],
	[35.6, "koruma", "Tüm birimler dikkat! İleride şüpheli bir durum var. Konvoy dursun!"],
	[40.4, "arka", "Anlaşıldı, duruyoruz!"],
	[42.5, "koruma", "Pusu! Pusu var!"]]
const AD := {"surucu": "Sürücü", "koruma": "Sen", "telsiz": "Merkez (telsiz)", "arka": "Arka araç"}

var _k                        # Konvoy
var _goruldu := false         # viraj dönüldü, pusu düzeni görünür
var _arac: Dictionary          # içinde oturulan araç: en öndeki binek (motosiklet ya da zırhlı değil)
var _son_yer: Array = []      # film bitince araçların duracağı yerler
var _kabin: Node3D
var _direksiyon: Node3D
var _surucu: Node3D
var _yolcu: Node3D
var _yolcu_bas: Node3D
var _telsiz: Node3D
var _cakar: Array = []
var _soz := 0
var _soz_bit := 0.0
var _konusan := ""
var _yaw := 0.0
var _egim := 0.0
var _elle := -9.0

func _planla(_kisa: bool) -> void:
	_k = s.konvoy
	planlar = [{"sn": SON, "k0": Vector3.ZERO, "k1": Vector3.ZERO, "b0": Vector3.ZERO, "b1": Vector3.ZERO, "fov": 60.0}]
	for i in _k._konvoy.size():
		_son_yer.append(Vector2(0, _k.SURUS[_k.surus_no][2] + i * _k.ARALIK[_k.aralik_no][1]))
	_arac = _k.makam
	for a in _k._konvoy:
		if a != _k.makam and a.tip in Konvoy.BINEK:
			_arac = a
			break
	_kur_kabin()
	_kur_supheli()

func _basla_plan() -> void:
	t = 0.0
	for x in _kutu.get_children():
		if x != _metin: x.visible = false
	_metin.text = "Konvoy, güzergâh üzerinde…"
	_araclar(0.0, 0.0)

# --- Kuruluş ------------------------------------------------------------------

# Kabin parçaları malzemeye göre tek ağda toplanır: yüzlerce küçük parça birkaç çizim çağrısıdır.
# [renk, pürüz, metal, kendi ışığı]
const MALZEME := {
	"deri": ["2a2d33", .55, 0.0, 0.0], "deri2": ["3d4148", .5, 0.0, 0.0], "plastik": ["202329", .75, 0.0, 0.0],
	"siyah": ["0d0f12", .6, 0.0, 0.0], "krom": ["c4c9cf", .2, .85, 0.0], "ahsap": ["5a3d28", .28, .1, 0.0],
	"tavan": ["4e5258", .95, 0.0, 0.0], "boya": ["141c2a", .18, .7, 0.0], "ayna": ["7f95a8", .06, .9, 0.0],
	"kumas": ["1a2030", .95, 0.0, 0.0], "ten": ["c99a78", .8, 0.0, 0.0], "gomlek": ["e8ebee", .8, 0.0, 0.0],
	"ekran": ["12283a", .15, 0.0, .9], "yol": ["3f6a86", .3, 0.0, .9], "rota": ["3fd0ff", .3, 0.0, 1.6],
	"isik": ["ffd9a0", .3, 0.0, .5], "sac": ["2a1c12", .9, 0.0, 0.0], "dudak": ["8d5a52", .7, 0.0, 0.0], "kirmizi": ["ff4a3d", .3, 0.0, 1.5]}

var _toplu := {}

func _ek(ag: Mesh, ad: String, yer: Transform3D) -> void:
	if not _toplu.has(ad):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_toplu[ad] = st
	_toplu[ad].append_from(ag, 0, yer)

func _bitir(dugum: Node3D) -> void:
	for ad in _toplu:
		var x: Array = MALZEME[ad]
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(x[0])
		mt.roughness = x[1]
		mt.metallic = x[2]
		if x[3] > 0:
			mt.emission_enabled = true
			mt.emission = Color(x[0])
			mt.emission_energy_multiplier = x[3]
		var m := MeshInstance3D.new()
		m.mesh = _toplu[ad].commit()
		m.material_override = mt
		dugum.add_child(m)
	_toplu = {}

func _don(a: Vector3) -> Basis: return Basis.from_euler(a)

func _blok(ad: String, boy: Vector3, yer: Vector3, don := Vector3.ZERO) -> void:
	var k := BoxMesh.new()
	k.size = boy
	_ek(k, ad, Transform3D(_don(don), yer))

## İki nokta arasında yuvarlak çubuk: kol, direk, boru.
func _cubuk(ad: String, a: Vector3, b: Vector3, r: float, r2 := -1.0) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if r2 < 0 else r2
	c.height = a.distance_to(b)
	c.radial_segments = 14
	c.rings = 1
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < .99 else Vector3.RIGHT).normalized()
	_ek(c, ad, Transform3D(Basis(x, y, x.cross(y)), (a + b) * .5))

func _top(ad: String, yer: Vector3, r: float, olcek := Vector3.ONE) -> void:
	var k := SphereMesh.new()
	k.radius = r
	k.height = r * 2
	k.radial_segments = 14
	k.rings = 7
	_ek(k, ad, Transform3D(Basis.from_scale(olcek), yer))

## Kenarları (x ekseni boyunca) yuvarlatılmış kutu: göğüs, koltuk, kolçak.
func _yumusak(ad: String, boy: Vector3, yer: Vector3, r: float, don := Vector3.ZERO) -> void:
	var t := Transform3D(_don(don), yer)
	var h := boy * .5
	_blok(ad, Vector3(boy.x, boy.y, boy.z - r * 2), yer, don)
	_blok(ad, Vector3(boy.x, boy.y - r * 2, boy.z), yer, don)
	for sy in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var y: float = sy * (h.y - r)
			var z: float = sz * (h.z - r)
			_cubuk(ad, t * Vector3(-h.x, y, z), t * Vector3(h.x, y, z), r)

func _halka(ad: String, yer: Vector3, ic: float, dis: float, don := Vector3(PI / 2, 0, 0)) -> void:
	var k := TorusMesh.new()
	k.inner_radius = ic
	k.outer_radius = dis
	k.rings = 40
	k.ring_segments = 12
	_ek(k, ad, Transform3D(_don(don), yer))

func _yazi(yer: Vector3, metin: String, boy: float, renk := Color("dfefff")) -> void:
	var l := Label3D.new()
	l.text = metin
	l.font_size = 64
	l.pixel_size = boy / 64.0
	l.modulate = renk
	l.shaded = false
	l.outline_size = 0
	l.position = yer
	_kabin.add_child(l)

## Öncü aracın içi. Yol -z yönündedir; sürücü solda, oyuncu sağda oturur.
func _kur_kabin() -> void:
	_kabin = Node3D.new()
	s.add_child(_kabin)
	_blok("siyah", Vector3(2.04, .08, 3.0), Vector3(0, .62, .5))
	_govde()
	_gogus()
	_kapilar_ve_koltuklar()
	_oyuncu_govdesi()
	_bitir(_kabin)
	_on_cam()
	_direksiyon_kur()
	_surucu = _oturan(-.45, "ten", Color("2a1c12"), true)
	_yolcu_bas = _oturan(.45, "ten", Color("17110d"))
	_yolcu = _yolcu_bas.get_parent()
	_yolcu.visible = false
	_telsiz_kur()
	for x in [[Vector3(0, 2.12, .05), Color(.93, .95, 1.0), 1.1, 2.4], [Vector3(.1, 1.75, -.35), Color(.75, .85, 1.0), .45, 1.3]]:
		var l := OmniLight3D.new()
		l.position = x[0]
		l.light_color = x[1]
		l.light_energy = x[2]
		l.omni_range = x[3]
		_kabin.add_child(l)
	# Çakar ışığı kaputtan vurup içeriye yansır.
	for x in [[-.6, Color(1.0, .12, .1)], [.6, Color(.15, .35, 1.0)]]:
		var c := OmniLight3D.new()
		c.position = Vector3(x[0], 1.75, -1.6)
		c.light_color = x[1]
		c.omni_range = 1.9
		_kabin.add_child(c)
		_cakar.append(c)

## Direkler, tavan, kaput, silecekler ve aynalar.
func _govde() -> void:
	for sx in [-1.0, 1.0]:
		_cubuk("plastik", Vector3(sx * 1.02, 1.42, -1.08), Vector3(sx * .9, 2.34, -.6), .05, .038)      # A direği, eğik
		_cubuk("siyah", Vector3(sx * .975, 1.43, -1.04), Vector3(sx * .865, 2.3, -.585), .012)          # cam fitili
		_cubuk("plastik", Vector3(sx * 1.0, 1.45, .7), Vector3(sx * .92, 2.34, .66), .06)               # B direği
		_cubuk("plastik", Vector3(sx * .9, 2.34, -.6), Vector3(sx * .92, 2.34, 1.7), .045)              # tavan kirişi
		_cubuk("krom", Vector3(sx * .84, 2.28, -.1), Vector3(sx * .84, 2.28, .35), .012)                # tutamak
		_yumusak("boya", Vector3(.2, .13, .09), Vector3(sx * 1.19, 1.53, -.86), .04)                    # yan ayna
		_blok("ayna", Vector3(.16, .095, .006), Vector3(sx * 1.19, 1.535, -.812))
		_cubuk("boya", Vector3(sx * 1.04, 1.47, -.9), Vector3(sx * 1.13, 1.5, -.87), .018)
		_yumusak("tavan", Vector3(.56, .028, .2), Vector3(sx * .45, 2.3, -.42), .012, Vector3(-.12, 0, 0))     # güneşlik
		_cubuk("boya", Vector3(sx * .99, 1.33, -.95), Vector3(sx * .86, 1.2, -2.05), .055)              # çamurluk sırtı
	_cubuk("plastik", Vector3(-.9, 2.34, -.6), Vector3(.9, 2.34, -.6), .045)
	_blok("tavan", Vector3(1.84, .05, 2.3), Vector3(0, 2.375, .56))
	_blok("plastik", Vector3(.22, .04, .14), Vector3(0, 2.33, -.45))                                    # tavan lambası
	_blok("isik", Vector3(.09, .008, .06), Vector3(0, 2.308, -.45))
	_cubuk("plastik", Vector3(0, 2.34, -.6), Vector3(0, 2.2, -.66), .012)
	_yumusak("plastik", Vector3(.3, .105, .045), Vector3(0, 2.16, -.68), .02)                           # dikiz aynası
	_blok("ayna", Vector3(.27, .078, .006), Vector3(0, 2.16, -.655))
	_blok("siyah", Vector3(.26, .026, .002), Vector3(0, 2.137, -.651))                                  # aynada arkadaki yol
	_blok("plastik", Vector3(.11, .026, .002), Vector3(.03, 2.158, -.65))                               # arkadan gelen araç
	for x in [-.008, .068]: _top("isik", Vector3(x, 2.156, -.649), .007)
	_yumusak("boya", Vector3(1.66, .09, 1.15), Vector3(0, 1.21, -1.62), .04, Vector3(.07, 0, 0))        # kaput
	_cubuk("boya", Vector3(0, 1.26, -1.05), Vector3(0, 1.17, -2.15), .03)
	_blok("siyah", Vector3(1.95, .05, .14), Vector3(0, 1.335, -1.12))                                   # silecek yuvası
	for x in [[-.75, -.05], [.1, .78]]:
		_cubuk("siyah", Vector3(x[0], 1.37, -1.09), Vector3(x[1], 1.405, -1.075), .009)
		_cubuk("siyah", Vector3(x[0], 1.34, -1.12), Vector3((x[0] + x[1]) * .5, 1.395, -1.085), .007)
	_blok("boya", Vector3(1.9, .62, .3), Vector3(0, .98, -1.05))

## Ön cam: üstte güneş bandı, camda iki soluk yansıma. Camsız kabin açık araba gibi duruyordu.
func _on_cam() -> void:
	for x in [[Vector2(1.8, .13), Vector3(0, 2.255, -.655), 0.0, Color(.03, .07, .12, .55)],
			[Vector2(.07, 1.05), Vector3(.36, 1.82, -.86), -.62, Color(.85, .92, 1.0, .045)],
			[Vector2(.025, 1.05), Vector3(.5, 1.82, -.86), -.62, Color(.85, .92, 1.0, .06)]]:
		var mt := StandardMaterial3D.new()
		mt.albedo_color = x[3]
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		var q := QuadMesh.new()
		q.size = x[0]
		q.material = mt
		var m := MeshInstance3D.new()
		m.mesh = q
		m.position = x[1]
		m.rotation = Vector3(-.55, 0, x[2])
		_kabin.add_child(m)

## Ön göğüs: döşeme, ahşap şerit, gösterge, ekran, havalandırma, klima ve orta konsol.
func _gogus() -> void:
	_yumusak("deri", Vector3(1.98, .13, .46), Vector3(0, 1.37, -.84), .06, Vector3(.06, 0, 0))          # üst döşeme
	_yumusak("plastik", Vector3(1.96, .46, .2), Vector3(0, 1.08, -.76), .05)
	_blok("ahsap", Vector3(1.9, .055, .012), Vector3(0, 1.245, -.652))
	_blok("krom", Vector3(1.9, .008, .014), Vector3(0, 1.213, -.652))
	for x in [-.86, -.04, .2, .86]:      # havalandırma ızgaraları
		_blok("siyah", Vector3(.18, .075, .02), Vector3(x, 1.318, -.625))
		for i in 3: _blok("plastik", Vector3(.165, .006, .008), Vector3(x, 1.298 + i * .02, -.612))
		_blok("krom", Vector3(.19, .007, .012), Vector3(x, 1.359, -.618))
		_blok("krom", Vector3(.02, .03, .01), Vector3(x, 1.318, -.605))
	# gösterge paneli: siperlik, iki kadran, ibreler
	_yumusak("deri", Vector3(.5, .045, .16), Vector3(-.45, 1.49, -.76), .02, Vector3(.12, 0, 0))       # kadranların önünü kapatmaz
	_blok("siyah", Vector3(.46, .13, .02), Vector3(-.45, 1.39, -.64))
	for x in [[-.565, -.9], [-.335, .5]]:
		_halka("krom", Vector3(x[0], 1.39, -.624), .05, .058)
		for i in 9:
			var a := PI * 1.25 - i * PI * 1.5 / 8.0
			_blok("gomlek", Vector3(.004, .011, .002), Vector3(x[0] + cos(a) * .04, 1.39 + sin(a) * .04, -.625), Vector3(0, 0, a - PI / 2))
		_cubuk("kirmizi", Vector3(x[0], 1.39, -.619), Vector3(x[0] + sin(x[1]) * .042, 1.39 + cos(x[1]) * .042, -.619), .003)
	_blok("ekran", Vector3(.07, .045, .004), Vector3(-.45, 1.365, -.624))
	_yazi(Vector3(-.45, 1.366, -.619), "86", .026)
	# orta ekran: harita ve güzergâh
	_yumusak("siyah", Vector3(.42, .25, .035), Vector3(.02, 1.14, -.62), .015, Vector3(-.12, 0, 0))
	_blok("ekran", Vector3(.385, .215, .004), Vector3(.02, 1.142, -.598), Vector3(-.12, 0, 0))
	for x in [[-.12, 1.15, .006, .2], [.11, 1.14, .006, .2], [.02, 1.19, .37, .005], [.02, 1.09, .37, .005]]:
		_blok("yol", Vector3(x[2], x[3], .002), Vector3(x[0], x[1], -.594 - (x[1] - 1.142) * .12), Vector3(-.12, 0, 0))
	_cubuk("rota", Vector3(.0, 1.055, -.583), Vector3(.0, 1.14, -.594), .006)
	_cubuk("rota", Vector3(.0, 1.14, -.594), Vector3(.11, 1.2, -.6), .006)
	_top("rota", Vector3(.0, 1.055, -.583), .012)
	_yazi(Vector3(-.075, 1.225, -.598), "BAŞKONUT  4,2 km", .024)
	# klima düğmeleri
	for x in [-.13, .17]:
		_cubuk("krom", Vector3(x, .975, -.66), Vector3(x, .975, -.632), .028)
		_cubuk("siyah", Vector3(x, .975, -.632), Vector3(x, .975, -.627), .021)
	_blok("siyah", Vector3(.2, .05, .01), Vector3(.02, .975, -.652))
	_yazi(Vector3(.02, .976, -.644), "21.0°", .028, Color("9fd8ff"))
	_blok("plastik", Vector3(.6, .006, .008), Vector3(.52, 1.1, -.652))                                 # torpido çizgisi
	_blok("krom", Vector3(.1, .018, .012), Vector3(.52, 1.135, -.65))
	# telsiz cihazı: göğsün üstünde
	_yumusak("siyah", Vector3(.2, .07, .13), Vector3(.02, 1.47, -.79), .015)
	_blok("ekran", Vector3(.09, .032, .004), Vector3(-.012, 1.475, -.722))
	_yazi(Vector3(-.012, 1.475, -.718), "KANAL 4", .017, Color("7dffb0"))
	_top("kirmizi", Vector3(.07, 1.49, -.723), .007)
	_cubuk("krom", Vector3(.05, 1.45, -.723), Vector3(.05, 1.45, -.71), .013)
	for i in 14: _top("siyah", Vector3(.1 + sin(i * 1.4) * .022, 1.43 - i * .016, -.71 + i * .004), .011)      # kıvrımlı kablo
	# orta konsol: vites, bardaklık, kolçak
	_yumusak("plastik", Vector3(.26, .3, .7), Vector3(0, .76, -.25), .05)
	_blok("ahsap", Vector3(.2, .008, .4), Vector3(0, .914, -.34))
	_cubuk("krom", Vector3(0, .91, -.38), Vector3(.0, 1.05, -.34), .014)
	_top("deri2", Vector3(0, 1.075, -.335), .038, Vector3(.9, 1.2, .9))
	_halka("siyah", Vector3(0, .918, -.34), .025, .055, Vector3.ZERO)
	for x in [-.055, .055]: _halka("krom", Vector3(x, .92, -.17), .037, .047, Vector3.ZERO)
	_yumusak("deri", Vector3(.24, .09, .42), Vector3(0, .99, .25), .04)

## Kapı döşemeleri ve koltuklar.
func _kapilar_ve_koltuklar() -> void:
	for sx in [-1.0, 1.0]:
		_blok("boya", Vector3(.06, .84, 2.6), Vector3(sx * 1.06, 1.04, .3))
		_blok("plastik", Vector3(.05, .8, 2.56), Vector3(sx * 1.015, 1.03, .3))
		_yumusak("deri", Vector3(.08, .09, 2.4), Vector3(sx * .985, 1.41, .25), .035)                   # pencere pervazı
		_blok("ahsap", Vector3(.012, .05, 1.3), Vector3(sx * .982, 1.28, -.05))
		_yumusak("deri2", Vector3(.1, .07, .62), Vector3(sx * .95, 1.12, .05), .03)                     # kolçak
		_cubuk("krom", Vector3(sx * .97, 1.215, -.28), Vector3(sx * .97, 1.215, -.14), .016)            # kapı kolu
		for r in [.1, .07, .04]: _halka("siyah", Vector3(sx * .985, .93, -.38), r - .012, r, Vector3(0, 0, PI / 2))
		# koltuk: yastık, yan destekler, dikişler, başlık
		var x: float = sx * .45
		_yumusak("deri", Vector3(.58, .17, .56), Vector3(x, .73, .2), .07)
		_yumusak("deri", Vector3(.5, .74, .15), Vector3(x, 1.18, .55), .07, Vector3(.12, 0, 0))
		for y in [-1.0, 1.0]:
			_cubuk("deri2", Vector3(x + y * .27, .82, -.04), Vector3(x + y * .27, .82, .45), .05)
			_cubuk("deri2", Vector3(x + y * .27, .86, .46), Vector3(x + y * .25, 1.5, .56), .055)
			_cubuk("krom", Vector3(x + y * .07, 1.54, .59), Vector3(x + y * .07, 1.66, .6), .009)
		for y in [-.1, .1]: _cubuk("siyah", Vector3(x + y, .86, .47), Vector3(x + y, 1.5, .545), .004)
		_yumusak("deri", Vector3(.3, .2, .12), Vector3(x, 1.72, .6), .055)

## Oyuncunun kendisi: aşağı bakınca bacakları ve eli görünür.
func _oyuncu_govdesi() -> void:
	for x in [.33, .57]:
		_cubuk("kumas", Vector3(x, .9, .24), Vector3(x + (x - .45) * .2, .97, -.26), .095, .072)
		_cubuk("kumas", Vector3(x + (x - .45) * .2, .97, -.26), Vector3(x + (x - .45) * .3, .68, -.44), .07, .055)
		_top("kumas", Vector3(x + (x - .45) * .2, .97, -.26), .074)
	_cubuk("kumas", Vector3(.74, 1.2, .24), Vector3(.62, 1.03, .0), .06, .045)
	_cubuk("gomlek", Vector3(.62, 1.03, .0), Vector3(.6, 1.015, -.04), .043)
	_top("ten", Vector3(.585, 1.03, -.09), .048, Vector3(.85, .6, 1.2))
	for i in 4: _cubuk("ten", Vector3(.552 + i * .022, 1.035, -.12), Vector3(.548 + i * .022, 1.02, -.175), .01)
	_cubuk("siyah", Vector3(.28, 1.6, .3), Vector3(.72, .95, .12), .018)                                # emniyet kemeri

## Direksiyon kendi düğümünde döner; sürücünün elleri onunla birlikte gider.
func _direksiyon_kur() -> void:
	_direksiyon = Node3D.new()
	_direksiyon.position = Vector3(-.45, 1.3, -.44)
	_direksiyon.rotation.x = -.42
	_halka("deri", Vector3.ZERO, .175, .217)
	_halka("siyah", Vector3(0, 0, .012), .19, .2)
	for a in [PI, 0.0, -PI / 2]: _cubuk("plastik", Vector3.ZERO, Vector3(cos(a), sin(a), 0) * .185, .024, .016)
	_top("plastik", Vector3.ZERO, .07, Vector3(1.0, .85, .5))
	_halka("krom", Vector3(0, 0, .036), .022, .03)
	for x in [-.09, .09]: _blok("krom", Vector3(.03, .012, .01), Vector3(x, .0, .022))
	for sx in [-1.0, 1.0]:      # eller: saat onu biraz geçe
		var el := Vector3(sx * .17, .1, .02)
		_top("ten", el, .042, Vector3(.95, 1.15, .9))
		for i in 4: _cubuk("ten", el + Vector3(-sx * .005, .035 - i * .022, .025), el + Vector3(sx * .04, .045 - i * .022, -.005), .01)
		_cubuk("gomlek", el + Vector3(0, -.03, .03), el + Vector3(sx * .01, -.06, .06), .036)
		_cubuk("kumas", el + Vector3(sx * .01, -.06, .06), el + Vector3(sx * .08, -.2, .3), .044, .058)
	_bitir(_direksiyon)
	_cubuk("siyah", Vector3(-.45, 1.29, -.47), Vector3(-.45, 1.16, -.72), .05)
	for sx in [-1.0, 1.0]: _cubuk("plastik", Vector3(-.45, 1.27, -.5), Vector3(-.45 + sx * .22, 1.3, -.49), .014)
	_bitir(_kabin)
	_kabin.add_child(_direksiyon)

func _telsiz_kur() -> void:
	_telsiz = Node3D.new()
	_yumusak("siyah", Vector3(.065, .14, .04), Vector3(0, -.04, 0), .014)
	_cubuk("siyah", Vector3(.018, .03, 0), Vector3(.018, .12, 0), .008)
	_top("kirmizi", Vector3(-.018, .032, .018), .006)
	_blok("ekran", Vector3(.045, .03, .004), Vector3(0, -.015, .022))
	_top("ten", Vector3(.012, -.085, .012), .043, Vector3(1.0, 1.1, .9))
	for i in 4: _cubuk("ten", Vector3(.035, -.045 - i * .022, .012), Vector3(-.035, -.05 - i * .022, .028), .01)
	_cubuk("gomlek", Vector3(.02, -.12, .02), Vector3(.035, -.15, .035), .036)
	_cubuk("kumas", Vector3(.035, -.15, .035), Vector3(.2, -.34, .2), .044, .06)
	_bitir(_telsiz)
	_telsiz.position = Vector3(.3, 1.76, -.24)
	_telsiz.visible = false
	_kabin.add_child(_telsiz)

## Oturan adam: gövde, omuzlar ve ayrı dönen baş. Elleri direksiyon ya da telsiz düğümündedir.
## Dönen düğüm baştır; gövde kabinle birlikte durur.
func _oturan(x: float, ten: String, sac: Color, surer := false) -> Node3D:
	var kok := Node3D.new()
	_kabin.add_child(kok)
	# Bacaklar: yana bakınca gövde havada kalmasın.
	for sx in [-1.0, 1.0]:
		_cubuk("kumas", Vector3(x + sx * .12, .86, .3), Vector3(x + sx * .16, .96, -.16), .095, .072)
		_cubuk("kumas", Vector3(x + sx * .16, .96, -.16), Vector3(x + sx * .17, .66, -.42), .07, .055)
	_cubuk("kumas", Vector3(x, .82, .34), Vector3(x, 1.3, .38), .17, .2)
	_cubuk("kumas", Vector3(x, 1.3, .38), Vector3(x, 1.56, .37), .2, .13)
	for sx in [-1.0, 1.0]:
		_top("kumas", Vector3(x + sx * .2, 1.47, .37), .085)
		# Sürücünün dirseği direksiyondaki ön kolun ucuna bağlanır; ötekinin kolu kucağında.
		var dirsek := Vector3(x + sx * .27, 1.2 if surer else 1.17, .08 if surer else .16)
		_cubuk("kumas", Vector3(x + sx * .22, 1.46, .36), dirsek, .072, .058)    # üst kol
		if surer:
			_top("kumas", dirsek, .06)
			_cubuk("kumas", dirsek, Vector3(x + sx * .25, 1.33, -.11), .058, .05)
	_blok("gomlek", Vector3(.085, .2, .02), Vector3(x, 1.47, .2), Vector3(.15, 0, 0))
	_cubuk("siyah", Vector3(x, 1.53, .19), Vector3(x, 1.37, .175), .016, .022)                            # kravat
	_bitir(kok)
	var bas := Node3D.new()
	bas.position = Vector3(x, 1.72, .34)
	kok.add_child(bas)
	_cubuk(ten, Vector3(0, -.17, .02), Vector3(0, -.06, .0), .058)
	_top(ten, Vector3.ZERO, .112, Vector3(.92, 1.16, 1.0))
	_top("sac", Vector3(0, .045, .016), .116, Vector3(.96, .95, 1.02))
	_cubuk(ten, Vector3(0, .012, -.108), Vector3(0, -.035, -.128), .012, .018)                           # burun
	for sx in [-1.0, 1.0]:
		_top(ten, Vector3(sx * .104, -.005, .01), .025, Vector3(.45, 1.0, .8))
		_yumusak("siyah", Vector3(.062, .03, .012), Vector3(sx * .042, .012, -.108), .006)               # gözlük camı
		_cubuk("siyah", Vector3(sx * .072, .018, -.108), Vector3(sx * .107, .02, .0), .004)
	_cubuk("siyah", Vector3(-.014, .018, -.114), Vector3(.014, .018, -.114), .004)
	_blok("dudak", Vector3(.045, .008, .006), Vector3(0, -.068, -.102))
	_top("siyah", Vector3(.108, -.008, -.004), .014)                                                     # kulaklık
	_cubuk("siyah", Vector3(.11, -.02, .0), Vector3(.085, -.15, .03), .003)
	var mt := StandardMaterial3D.new()
	mt.albedo_color = sac
	mt.roughness = .9
	_bitir(bas)
	for m in bas.get_children():
		if m.material_override.albedo_color == Color(MALZEME.sac[0]): m.material_override = mt
	return bas

## Pusu düzeni yerinde kurulu bekler; viraj dönülene kadar gösterilmez.
func _kur_supheli() -> void:
	_k.supheli = []

func _pusuyu_goster() -> void:
	_goruldu = true
	for x in _k._saldiran:
		x.dugum.visible = true
		x.dugum.position = Vector3(x.hedef.x, 0, x.hedef.y)
		x.dugum.rotation.y = PI / 2 if x.enine else PI + x.aci
		for d in x.adamlar:
			_k.supheli.append({"no": d.no, "a": d.p, "b": d.p, "p": d.p, "yon": PI, "faz": d.no * .7})
	_k.kesen.dugum.visible = true
	_k.kesen.dugum.position = Vector3(.5, 0, Konvoy.KESEN_Z)
	_k.kesen.dugum.rotation.y = Konvoy.KESEN_HA

# --- Oynatma ------------------------------------------------------------------

## Öncü aracın gideceği kalan yol: sabit hız, uzaktan yavaşlama, sonda fren. Uyarılar adamlar
## daha uzaktayken söylenir; araç önlerine gelip dayanmaz.
func _kalan(an: float) -> float:
	var fren_yolu := HIZ_YAVAS * FREN_SN * .5
	var yavas_yolu := (HIZ + HIZ_YAVAS) * .5 * (FREN - YAVAS)
	if an < YAVAS: return fren_yolu + yavas_yolu + HIZ * (YAVAS - an)
	if an < FREN:
		var u := an - YAVAS
		return fren_yolu + yavas_yolu - (HIZ * u - (HIZ - HIZ_YAVAS) * u * u / (2.0 * (FREN - YAVAS)))
	var f := minf(an - FREN, FREN_SN)
	return fren_yolu - (HIZ_YAVAS * f - HIZ_YAVAS * f * f / (2.0 * FREN_SN))

func _araclar(an: float, dt: float) -> void:
	for i in _k._konvoy.size():
		var a: Dictionary = _k._konvoy[i]
		a.p = _son_yer[i] + Vector2(0, _kalan(an))
		a.p.x = Yol.kay(_k, a.p.y)
		a.hp = a.p
		a.onc = a.p
		a.ha = Yol.yonu(_k, a.p.y)
		a.dugum.position = Vector3(a.p.x, 0, a.p.y)
		# Frende burun çöker, sonra geri gelir; arkadakiler sırayla.
		var f: float = an - (FREN + i * .45)
		a.dugum.rotation = Vector3(-.035 * sin(clampf(f / FREN_SN, 0.0, 1.0) * PI) if f < FREN_SN else .012 * sin((f - FREN_SN) * 11.0) * exp(-(f - FREN_SN) * 4.0), a.ha, 0)
		if dt > 0 and f > .2 and f < 1.6 and s.efekt.adet(14, dt) > 0: s.efekt.toz(s.efekt.v3(a.p + Vector2(randf_range(-1.0, 1.0), 2.4), .15), Vector3(0, .6, 1.2), 1, Color(.75, .74, .72, .5), 1.4)

func _soyle(kim: String, soz: String) -> void:
	_konusan = kim
	_metin.text = "%s: %s" % [AD[kim], soz]
	_harf = 0.0
	if kim in ["telsiz", "arka"] or soz.begins_with("Tüm birimler"): Ses.telsiz()
	_soz_bit = t + maxf(1.6, Ses.konus(kim, soz) + .3)

func ilerle(dt: float) -> void:
	if _bitti: return
	t += dt
	toplam += dt
	if t >= SON: return bitir()
	_araclar(t, dt)
	var on: Dictionary = _arac
	var u := Vector3(on.p.x, 0, on.p.y)
	if _soz < AKIS.size() and t >= AKIS[_soz][0]:
		_soyle(AKIS[_soz][1], AKIS[_soz][2])
		_soz += 1
	Ses.motor("o:motor_binek" if t < FREN + 1.5 else "k:motor", .14 if t < _soz_bit else .28)
	if t < ICERI and _k._konvoy.any(func(a): return not Modeller.ARAC.has(a.tip)): Ses.motor("o:motor_motosiklet", .2)
	if t >= FREN - .3 and t - dt < FREN - .3: Ses.vur("sert_fren", .9)
	if t >= YUZ and t - dt < YUZ: Ses.ton(72, 96, 5.0, .3)      # gerilim
	for i in _cakar.size(): _cakar[i].light_energy = .8 if int(t * 6.0) % 2 == i else .05

	# Kabin öncü aracın yerinde durur; içerideyken aracın dış gövdesi gizlenir.
	var icerde := t >= ICERI and t < GENIS
	_kabin.visible = icerde
	on.dugum.visible = not icerde
	_kabin.position = u
	var d_ := Basis(Vector3.UP, on.ha)      # virajda kabin ve bakış araçla döner
	_kabin.rotation.y = on.ha
	if not _goruldu and on.p.y < Yol.VIRAJ_BAS + 30.0: _pusuyu_goster()
	_kabin.rotation.x = on.dugum.rotation.x * .5
	var sars := sin(t * 23.0) * .008 + sin(t * 37.0) * .005 if t < FREN else 0.0
	var fren := sin(clampf((t - FREN) / 1.4, 0.0, 1.0) * PI)
	var viraj := sin(t * .9) * .25 + sin(t * 2.3) * .06
	_direksiyon.rotation.z = viraj if t < FREN else 0.0
	_surucu.rotation = Vector3(-.16 * fren, (-.6 if _konusan == "surucu" and t < _soz_bit else sin(t * .37) * .12), 0)
	_yolcu_bas.rotation.x = -.12 * smoothstep(YUZ, ILERI, t)
	_yolcu.visible = t >= YUZ and t < ILERI
	_yolcu.position.z = -.2 * smoothstep(YUZ, ILERI, t)
	_telsiz.visible = icerde and _konusan == "koruma" and t < _soz_bit and (absf(t - 19.0) < 3.0 or t > 35.6) and not _yolcu.visible

	kam.near = .08
	kam.h_offset = 0
	kam.v_offset = 0
	var dikey_ := get_viewport_rect().size.y > get_viewport_rect().size.x
	if t < ICERI:
		kam.near = .4
		kam.fov = 46.0 * (1.2 if dikey_ else 1.0)
		var k := t / ICERI
		kam.look_at_from_position(u + d_ * Vector3(6.5 - k * 2.0, 2.4, -11.0 + k * 3.0), u + d_ * Vector3(0, 1.3, 1.0))
	elif t < YUZ or (t >= ILERI and t < GENIS):
		# Oyuncu kendi bakmıyorsa konuşana doğru döner; tehlikeyi görünce ön cama kilitlenir.
		if t - _elle > 2.5:
			var h := .55 if _konusan == "surucu" and t < _soz_bit and t < 28.0 else 0.0
			_yaw = lerp_angle(_yaw, h, minf(1.0, dt * 2.5))
			_egim = lerpf(_egim, (-.2 if t < 28.0 else -.1) if dikey_ else (-.31 if t < 28.0 else -.14), minf(1.0, dt * 2.0))
		var egil := smoothstep(28.2, 29.4, t) * (1.0 - smoothstep(FREN, FREN + 1.0, t))
		var goz: Vector3 = GOZ + Vector3(0, sars + .08 - fren * .06, .14 - egil * .22 - fren * .24)
		var genis := 96.0 if dikey_ else 74.0
		kam.fov = lerpf(genis, genis * .52, smoothstep(31.0, 32.2, t) * (1.0 - smoothstep(FREN, FREN + .5, t)))
		# Dik ekranda görüş dar: gözler konsola yakın ve sürücüye dönük, ikisi de kadrajda kalsın.
		var donus := _yaw
		if dikey_:
			goz.x -= .1
			donus += .22 * (1.0 - egil)
		kam.global_transform = Transform3D(d_ * Basis.from_euler(Vector3(_egim, donus, 0)), u + d_ * goz)
	elif t < ILERI:
		# Yakın plan: ön camın dışından yüzü; öne eğilip bakıyor.
		kam.fov = 46.0 if dikey_ else 32.0
		var yuz: Vector3 = u + d_ * Vector3(.45, 1.71, .3 + _yolcu.position.z)
		kam.look_at_from_position(u + d_ * Vector3(.22, 1.8, -.86 + .12 * smoothstep(YUZ, ILERI, t)), yuz)
	else:
		kam.near = .5
		var orta: Vector2 = (_k._konvoy[0].p + _k._konvoy[-1].p) * .5
		var m := Vector3(orta.x, 0, orta.y)
		var k := smoothstep(GENIS, SON, t)
		kam.fov = 52.0 if dikey_ else 40.0
		kam.look_at_from_position(m + Vector3(14.0, 20.0 + k * 4.0, -24.0 - k * 4.0), m + Vector3(0, 0, -4.0))

	_kara.color.a = clampf(maxf(1.0 - t / .4, maxf(maxf(1.0 - absf(t - ICERI) / .25, 1.0 - absf(t - GENIS) / .25), 1.0 - (SON - t) / .5)), 0.0, 1.0)
	_harf += dt * 52
	_metin.visible_characters = int(_harf)
	_kutu.modulate.a = 1.0 if t < ICERI or t < _soz_bit else 0.0

func bitir() -> void:
	if _bitti: return
	_bitti = true
	Ses.sus()
	_araclar(SON, 0.0)
	if not _goruldu: _pusuyu_goster()
	for i in _k._konvoy.size():
		var a: Dictionary = _k._konvoy[i]
		a.dugum.rotation = Vector3.ZERO
		a.dugum.visible = true
	_kabin.queue_free()
	_k.film_bitti()
	s.konvoy_tasi()
	bitti.emit()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		accept_event()
		_elle = t
		_yaw = clampf(_yaw + e.relative.x * .006, -1.3, 1.3)
		_egim = clampf(_egim + e.relative.y * .004, -.6, .5)
