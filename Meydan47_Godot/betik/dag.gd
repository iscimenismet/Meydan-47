class_name Dag
extends Harekat
## Dağ operasyonu: gönderilen askeri helikopterler (her biri 6 komando) timi iniş alanına bırakır, tim tek parça yürür,
## kamptaki silahlıları etkisiz bırakır, iki mağarayı arar ve helikopterle tahliye edilir.
## Oyuncu timi bütün olarak yönetir. Helikopter yalnız çağrılınca gelir, kapı nişancısıyla ateş eder, süresi dolunca gider.
## Ateş hattı, siper, mermi ve bomba kuralları Harekat ile Konvoy'dan gelir.

const HELI := 14
const HELI_EN_COK := 3
const INIS := [Vector2(-11, DagHarita.LZ_Z), Vector2(11, DagHarita.LZ_Z), Vector2(0, DagHarita.LZ_Z + 22)]
const ALMA_YER := [Vector2(-9, -112), Vector2(9, -112), Vector2(0, -92)]
const CAGRI_SN := 20.0              # çağrılan helikopterin havada kaldığı süre
const NOBET_MENZIL := 52.0          # komandolardan bu kadar uzaktaki silahlıya havadan ateş edilmez
const MAGARA_IC := Vector2(0, -4.0) # mağara ağzından odanın ortası
const CATISMA := 30.0              # bu kadar yakında görülen silahlıda tim durup çatışır
const EB_MENZIL := 22.0
# Kamptaki silahlılar: [yer, tür]. Mevzide, kulede, çadır arasında ve komuta binasının önünde.
const KAMPTA := [[Vector2(-30, -146.3), "mg"], [Vector2(-9, -141.3), ""], [Vector2(13, -143.3), "mg"], [Vector2(33, -149.3), ""], [Vector2(-44.6, -176), ""], [Vector2(46.6, -180), ""],
	[Vector2(-47, -150), "nisanci"], [Vector2(49, -154), "nisanci"], [Vector2(-22, -172), ""], [Vector2(24, -177), ""], [Vector2(4, -176), "hucum"], [Vector2(-6, -196), "hucum"],
	[Vector2(3, -204), "elebasi"], [Vector2(-38, -200), ""], [Vector2(34, -202), ""]]
const YOLDA := [[Vector2(-10, -3), ""], [Vector2(-5, 3), ""], [Vector2(8, -34), ""]]      # terk edilmiş evdeki gözcüler

var dag_harita: DagHarita
var duman: Array = []
var heliler: Array = []                    # {a, hal, t, sira, indirilen, pilot}
var magaralar: Array = []                  # {p, bakildi, cikti}
var otomatik := false               # tim kendi ilerler: bir kez basmak yeter
var _oto_bek := 0.0
var _sokul := 0                     # aynı yerde kaldıkça tim düşmana daha çok yaklaşır
var _son_canli := -1
var _catisiyor := false
var _temiz_sn := 0.0
var _sikisma := 0.0                 # ateş hattında kimse düşmeden geçen süre
var _atil_sn := 0.0                 # bu sürede temas olsa da yürünür
var tahliye := false
var temas := false
var _temas_bildi := false
var _kalkis_sn := 0.0
var _binen := 0
var _yuru_bek := 0.0
var _ag: AStarGrid2D = null
const KARE := 1.5

func _init(saha, _o := {}) -> void:
	super(saha, {})
	yer = "dag"
	bombali = true
	dag_harita = DagHarita.new(self)

func yer_y(p: Vector2) -> float: return DagHarita.yer(p)

# --- Kuruluş ------------------------------------------------------------------

func kur() -> void:
	s.limit = 600.0
	s.hedef = 420.0
	eb_hak = 4
	# Kampa araç yolu yoktur: filodan gönderilen kara araçları geri döner.
	var hazir: Array = []
	for a in s.araclar.duplicate():
		if a.hava and a.tip == HELI and hazir.size() < HELI_EN_COK: hazir.append(a)
		else: a.dugum.queue_free()
		s.araclar.erase(a)
	for i in (hazir.size() if not hazir.is_empty() else 2):      # kaç helikopter gönderildiyse o kadar
		var a: Dictionary = hazir[i] if i < hazir.size() else _arac(HELI, Vector2.ZERO, 0.0)
		a.hava = true
		a.indi = true
		a.destek = false
		a.yol = []
		a.p = INIS[i] + Vector2(0, 75.0 + i * 26.0)
		a.hp = a.p
		a.onc = a.p
		a.ha = 0.0
		a.yuk = 16.0 + i * 2.0
		a.pusu_arac = true
		s.araclar.append(a)
		heliler.append({"a": a, "hal": "gel", "t": 0.0, "sira": i, "indirilen": 0, "cik_bek": 0.0, "hedef": INIS[i]})
	for x in KAMPTA + YOLDA:
		var d := _dusman(x[0])
		d.hat = 0
		d.tip = "" if x[1] == "elebasi" else x[1]
		if x[1] == "mg": d.can = 200.0
		if x[1] == "elebasi":
			d.can = 200.0
			d.elebasi = true
		if x in YOLDA: d.gozcu = true
		dusman.append(d)
	for p in DagHarita.MAGARA: magaralar.append({"p": p + Vector2(0, 1.5), "bakildi": false, "cikti": false})
	heli_hak = 3
	destek_kalan = 0
	s.toplam = KAMPTA.size() + YOLDA.size() + DagHarita.MAGARA.size()

## Kuruluş bittikten sonra engellerin arkası siper noktası olur.
func _noktalar_kur() -> void:
	for k in engeller:
		if k[3] > 1.75: continue
		_noktalar[0].append(k[0] + Vector2(0, -1.0))

func zemin(b) -> void: dag_harita.zemin(b)
func manzara(_ekle: Callable, gece: bool) -> void:
	dag_harita.manzara(gece)
	_noktalar = [[]]
	_noktalar_kur()

## Komandoların çelik yeleği vardır.
func _koruma_vur(u: Dictionary, g: float) -> void: super(u, g * .55)

# --- Helikopterler ------------------------------------------------------------

func arac_adimi(a: Dictionary, dt: float) -> void:
	for h in heliler:
		if is_same(h.a, a): return _ucus(h, dt)

func _git(a: Dictionary, q: Vector2, hiz: float, dt: float) -> float:
	var f: Vector2 = q - a.p
	a.p += f.limit_length(hiz * dt * clampf(f.length() / 14.0, .22, 1.0))
	if f.length() > 1.0: a.ha = lerp_angle(a.ha, atan2(-f.x, -f.y), minf(1, dt * 2.0))
	return f.length()

## Helikopterin hâlleri: gel → in → yerde → kalk → git (görünmez) ⇄ destek; tahliyede al → in → bekle → kalk.
func _ucus(h: Dictionary, dt: float) -> void:
	var a: Dictionary = h.a
	h.t += dt
	match h.hal:
		"gel":
			a.yuk = move_toward(a.yuk, 9.0, 1.6 * dt)
			if _git(a, h.hedef, 17.0, dt) < .5: _hal(h, "in")
		"in":
			a.yuk = move_toward(a.yuk, 0.0, 2.6 * dt)
			a.ha = lerp_angle(a.ha, 0.0, minf(1, dt))
			_pervane_tozu(a, dt)
			if a.yuk <= .02: _hal(h, "bekle" if tahliye else "yerde")
		"yerde":
			_pervane_tozu(a, dt)
			h.cik_bek -= dt
			if h.indirilen < 6 and h.t > .8 and h.cik_bek <= 0:
				h.cik_bek = .55
				_indir_biri(h)
			if h.indirilen >= 6 and h.t > 7.5: _hal(h, "kalk")
		"bekle":
			_pervane_tozu(a, dt)
		"kalk":
			a.yuk = move_toward(a.yuk, 15.0, 3.4 * dt)
			if a.yuk < 8.0: _pervane_tozu(a, dt)
			if a.yuk > 9.0: _git(a, a.p + Vector2(0, 40), 12.0, dt)
			if h.t > 6.0 and not tahliye: _hal(h, "git")      # indirdikten sonra hepsi ayrılır
		"git":
			if _git(a, Vector2([-50.0, 50.0, 0.0][h.sira], 300), 24.0, dt) < 40.0:
				s.araclar.erase(a)
				a.dugum.visible = false
				_hal(h, "uzakta")
		"destek":
			a.yuk = move_toward(a.yuk, 12.0, 4.0 * dt)
			var t: float = s._zaman * .55
			# Ateş edeceği silahlının ilerisinde döner: hedefi ve timi ekranda kapatmaz. Hedef yoksa timin ilerisinde.
			var d = _heli_hedef()
			var m: Vector2 = d.p if d != null else _cephe()
			_git(a, m + Vector2(cos(t) * 13.0, sin(t) * 5.0 - 17.0), 24.0, dt)

## Nişancının hedefi: işaretli silahlı, yoksa komandolara en yakın olan. Mağaradakini göremez.
func _heli_hedef():
	var dostlar := korumalar()
	if odak != null and odak.can > 0 and not odak.has("magara"): return odak
	var en = null
	var m := NOBET_MENZIL
	for d in canli():
		if d.has("magara"): continue
		for u in dostlar:
			var x: float = u.p.distance_to(d.p)
			if x < m:
				m = x
				en = d
	return en

func _hal(h: Dictionary, ne: String) -> void:
	h.hal = ne
	h.t = 0.0

func _pervane_tozu(a: Dictionary, dt: float) -> void:
	var y: float = yer_y(a.p)
	for i in s.efekt.adet(34, dt):
		var yon := Vector2.from_angle(randf() * TAU)
		var q: Vector2 = a.p + yon * randf_range(2.5, 6.5)
		s.efekt.toz(Vector3(q.x, y + .15, q.y), Vector3(yon.x * 7.0, .3, yon.y * 7.0), 1, Color(.78, .66, .48, .34 * clampf(1.2 - a.yuk / 9.0, .2, 1.0)), 3.2)

func _indir_biri(h: Dictionary) -> void:
	var no: int = h.indirilen
	h.indirilen += 1
	# Her helikopterden altı komando: iki helikopter üç tim kurar.
	var t: int = (h.sira * 6 + no) / 4      # altışar gelen komandolar dörderli timlere ayrılır
	while s.ekipler.size() <= t:
		var e: Dictionary = s._ekip_kur("komando", 4, h.a.p)
		e.u.clear()
	var e: Dictionary = s.ekipler[t]
	var yan_: float = 1.0 if h.sira == 1 else -1.0
	var kapi: Vector2 = h.a.p + Vector2(yan_ * 1.8, .4)
	var u := {"atla": 1.1, "p": kapi, "yol": [], "can": 100.0, "yere": false, "yon": 0.0, "hareket": false, "koru": 0.0, "salla": 0.0, "bek": 0.0, "no": e.u.size(), "gorev": null, "tutsak": null, "is_": "", "mud": 0.0, "hed": null, "hk": null, "hd": 99.0, "alev": null, "at": 9.0, "atis": ""}
	var toplan := Vector2([-7.0, 0.0, 7.0][t % 3], DagHarita.LZ_Z - 14.0 + (t / 3) * 5.0)
	u.yol = [kapi + Vector2(yan_ * 3.0, 0), toplan + Vector2((e.u.size() % 2) * 1.2 - .6, (e.u.size() / 2) * 1.3)]
	e.u.append(u)
	if h.indirilen == 1: Ses.telsiz()

## Komandolar indi mi?
func indi_mi() -> bool: return heliler.all(func(h): return h.indirilen >= 6)

func komando_sayisi() -> int: return heliler.size() * 6

# --- Adım ---------------------------------------------------------------------

func canli() -> Array: return dusman.filter(func(d): return d.can > 0)
func _kampta() -> Array: return canli()

## Kamp temizlendi mi, mağaralar arandı mı?
func temiz() -> bool: return canli().is_empty() and magaralar.all(func(m): return m.bakildi)

## Çatışmanın olduğu yer: düşmana en yakın komando.
func _cephe() -> Vector2:
	var l := korumalar()
	if l.is_empty(): return DagHarita.KAMP
	var en: Vector2 = l[0].p
	var m := 1e9
	for u in l:
		for d in canli():
			var x: float = u.p.distance_to(d.p)
			if x < m:
				m = x
				en = u.p
	return en

func adim(dt: float) -> void:
	if s.asama == "son": return
	_tut_sn -= dt
	if _tut_sn <= 0:
		_tut_sn = .3
		for p in duman: s.efekt.at("duman", p, Vector3(randf_range(-.1, .4), randf_range(.8, 1.3), randf_range(-.2, .2)), randf_range(2.5, 4.0), .3, 2.0, Color(.3, .28, .27, .34), 0, .02, .3, .2)
	if evre == "yol":
		if indi_mi():
			evre = "pusu"
			s.baslat()
			s.soyle("Tim indi. Kamp 380 metre kuzeyde: Kampa ilerle’ye bas, tim kendi yürür. Yere dokunursan oraya gider.", 7)
		return
	if not _eb.is_empty(): _eb_adim(dt)
	var dostlar := korumalar()
	var yakin := 1e9
	for d in canli():
		for u in dostlar: yakin = minf(yakin, d.p.distance_to(u.p))
	temas = yakin < 36.0
	if not temas: _temas_sn = 0.0
	if temas and not _temas_bildi:
		_temas_bildi = true
		if not otomatik:
			for e in s.ekipler: _siper(e, Vector2.ZERO)
		s.soyle("Temas! Tim siper aldı. Yandan sarmak için yere dokun.", 5)
		Ses.siren()
	if yakin > 60.0: _temas_bildi = false
	# Temas yokken tim koşar adım ilerler.
	if yakin > 48.0:
		for u in dostlar:
			if not u.yol.is_empty(): s._yuru(u, 2.4, dt)
	_oto_adim(dostlar, dt)
	_catisma(dt)
	if s.asama == "son": return
	for u in dostlar: u.p = _disari(u.p)
	for d in canli(): d.p = _disari(d.p)
	_magara_bak(dostlar)
	_nobet_ates(dt)
	for u in dostlar:
		if u.get("atla", 0.0) > 0: u.atla = maxf(0.0, u.atla - dt * 3.4)
	if tahliye: _tahliye_adim(dt)

## Duvar, çadır, araç gibi yüksek engellerin içinde kalan birim en yakın kenara itilir.
func _disari(p: Vector2) -> Vector2:
	for k in engeller:
		if k[3] < 1.3 or p.distance_squared_to(k[0]) > 40.0: continue
		var u: Vector2 = (p - k[0]).rotated(k[1])
		var h: Vector2 = k[2] + Vector2(.3, .3)
		if absf(u.x) >= h.x or absf(u.y) >= h.y: continue
		if h.x - absf(u.x) < h.y - absf(u.y): u.x = h.x * (1.0 if u.x >= 0 else -1.0)
		else: u.y = h.y * (1.0 if u.y >= 0 else -1.0)
		p = k[0] + u.rotated(-k[1])
	return p

func _magara_bak(dostlar: Array) -> void:
	for i in magaralar.size():
		var m: Dictionary = magaralar[i]
		var ic_yer: Vector2 = DagHarita.MAGARA[i] + MAGARA_IC
		for u in dostlar:
			if not m.cikti and u.p.distance_to(m.p) < 22.0:
				m.cikti = true
				var d := _dusman(ic_yer + Vector2(randf_range(-1.5, 1.5), -2.0))
				d.hat = 0
				d.tip = "nobet"
				d.magara = i
				d.yon = PI
				dusman.append(d)
				s.soyle("%d. mağaranın içinde silahlı var." % (i + 1), 3)
			if not m.bakildi and u.p.distance_to(ic_yer) < 3.6 and not canli().any(func(d): return d.get("magara", -1) == i):
				m.bakildi = true
				s.soyle("%d. mağara temizlendi." % (i + 1), 3)

## Yaralanma ve süre.
func _bitis_bak() -> void:
	if korumalar().is_empty() and _binen == 0:
		s.neden = "Komando timi etkisiz kaldı."
		s._sonuc(false)
	elif s.saat >= s.limit:
		s.neden = "Operasyon süresi doldu."
		s._sonuc(false)

func _bos_tim(dt: float) -> void:
	if otomatik: return
	for e in s.ekipler:
		e.emir = maxf(0.0, e.get("emir", 0.0) - dt)
		var ayakta: Array = e.u.filter(func(u): return not u.yere)
		var bos: bool = temas and not ayakta.is_empty() and ayakta.all(func(u): return u.yol.is_empty() and u.get("hed") == null)
		e.bos = e.get("bos", 0.0) + dt if bos and e.emir <= 0 else 0.0
		if e.bos < 9.0: continue
		e.bos = 0.0
		var d = null
		for o in canli():
			if d == null or o.p.distance_to(ayakta[0].p) < d.p.distance_to(ayakta[0].p): d = o
		if d == null or d.p.distance_to(ayakta[0].p) > 45.0: continue
		var q: Vector2 = DagHarita.kisit(d.p + Vector2(4.0 if ayakta[0].p.x > d.p.x else -4.0, 12.0))
		var l := _dizi(e, q)
		for i in e.u.size():
			if e.u[i].yere: continue
			e.u[i].siper = false
			e.u[i].yol = _rota(e.u[i].p, l[i])

## Siperin güneyinde iki sıra.
func _dizi(e: Dictionary, c: Vector2) -> Array:
	var l := []
	for i in e.u.size():
		l.append(DagHarita.kisit(c + Vector2((i % 3 - 1) * 1.05, .95 + (i / 3) * 1.15)))
	return l

func _orta(e: Dictionary) -> Vector2:
	var m := Vector2.ZERO
	var n := 0
	for u in e.u:
		if not u.yere:
			m += u.p
			n += 1
	return m / maxi(1, n)

## Time en yakın siperi bulur; baskıda düşmana doğru olanı seçer.
func _siper(e: Dictionary, _m: Vector2) -> void:
	var c := _orta(e)
	var hedef = null
	for d in canli():
		if hedef == null or c.distance_to(d.p) < c.distance_to(hedef.p): hedef = d
	var arama := c
	if ileri and hedef != null and c.distance_to(hedef.p) > 14.0: arama = c.move_toward(hedef.p, 10.0)
	var q := arama
	var en := 17.0
	var siperde := false
	for k in engeller:
		if k[3] > 1.75: continue
		var x: float = arama.distance_to(k[0])
		var dolu: bool = s.ekipler.any(func(o): return o != e and _orta(o).distance_to(k[0]) < 2.6)
		if x < en and not dolu and (hedef == null or k[0].distance_to(hedef.p) > 9.0):
			en = x
			q = k[0]
			siperde = true
	var l := _dizi(e, q if siperde else q - Vector2(0, 1.4))
	for i in e.u.size():
		var u: Dictionary = e.u[i]
		if u.yere: continue
		u.erase("sira_yol")
		u.siper = true
		u.yol = _rota(u.p, l[i])

## Yol ızgarası: bina, çadır, araç ve vadinin dışı kapalıdır.
func _ag_kur() -> void:
	_ag = AStarGrid2D.new()
	_ag.region = Rect2i(-48, -165, 97, 320)
	_ag.cell_size = Vector2(KARE, KARE)
	_ag.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_ag.update()
	for i in range(-48, 49):
		for j in range(-165, 155):
			var p := Vector2(i, j) * KARE
			if p.distance_to(DagHarita.kisit(p)) > .8: _ag.set_point_solid(Vector2i(i, j))
	for k in engeller:
		if k[3] < 1.3: continue
		var h: Vector2 = k[2] + Vector2(.45, .45)
		var r := int((h.x + h.y) / KARE) + 1
		var c := Vector2i((k[0] / KARE).round())
		for i in range(c.x - r, c.x + r + 1):
			for j in range(c.y - r, c.y + r + 1):
				var u: Vector2 = (Vector2(i, j) * KARE - k[0]).rotated(k[1])
				if absf(u.x) < h.x and absf(u.y) < h.y and _ag.region.has_point(Vector2i(i, j)): _ag.set_point_solid(Vector2i(i, j))

func _kapali_kare(p: Vector2) -> bool:
	var c := Vector2i((p / KARE).round())
	return not _ag.region.has_point(c) or _ag.is_point_solid(c)

## p'ye en yakın açık kare.
func _bos_kare(p: Vector2) -> Vector2i:
	var c := Vector2i((p / KARE).round()).clamp(_ag.region.position, _ag.region.end - Vector2i.ONE)
	for r in 8:
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var q := c + Vector2i(i, j)
				if _ag.region.has_point(q) and not _ag.is_point_solid(q): return q
	return c

func _duz(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / .7) + 1
	for i in range(1, n + 1):
		if _kapali_kare(a.lerp(b, float(i) / n)): return false
	return true

## Engelleri ve yamacı dolanan yol: ızgarada bulunur, görüşü açık noktalar arası düzleştirilir.
func _rota(bas: Vector2, son: Vector2) -> Array:
	if _ag == null: _ag_kur()
	if _kapali_kare(son): son = Vector2(_bos_kare(son)) * KARE
	if _duz(bas, son): return [son]
	var iz := _ag.get_point_path(_bos_kare(bas), _bos_kare(son), true)
	if iz.is_empty(): return [son]
	iz.append(son)
	var yol: Array = []
	var p := bas
	var i := 0
	while i < iz.size():
		var j := i
		while j + 1 < iz.size() and _duz(p, iz[j + 1]): j += 1
		p = iz[j]
		yol.append(p)
		i = j + 1
	return yol

## Ekranda dokunulan noktanın yerdeki karşılığı: seçili timin çevresinde kabadan inceye aranır.
func _yerde(p: Vector2, nok: Callable) -> Vector2:
	var en := odak_noktasi()
	for x in [[220.0, 6.0], [6.0, .5]]:
		var merkez := en
		var m := 1e12
		var n := int(x[0] * 2 / x[1]) + 1
		for i in n:
			for j in n:
				var q: Vector2 = merkez + Vector2(-x[0] + i * x[1], -x[0] + j * x[1])
				var d: float = nok.call(q, 0.0).distance_squared_to(p)
				if d < m:
					m = d
					en = q
	return en

func _mermi(bas: Vector2, son: Vector2, h: Dictionary, kirmizi: bool) -> void:
	var y: float = h.yuk
	var a: Vector3 = s.efekt.v3(bas, yer_y(bas) + maxf(1.38, y + .1))
	var b: Vector3 = s.efekt.v3(h.son, yer_y(h.son) + maxf(1.15, y))
	s.efekt.mermi_izi(a, b, kirmizi)
	if not h.acik: s.efekt.toz(s.efekt.v3(h.son, yer_y(h.son) + 1.0), Vector3(0, 1, 0), 3, Color(.9, .85, .6, .8), .35)
	Ses.gurultu("silah", .28, .35, .5)

func _patlat(p: Vector2) -> void:
	var y := yer_y(p)
	s.efekt.namlu(s.efekt.v3(p, y + .4), Vector3.UP)
	s.efekt.toz(s.efekt.v3(p, y + .3), Vector3(0, 2, 0), 18, Color(.8, .7, .55, .6), 2.6)
	for i in 14: s.efekt.at("duman", s.efekt.v3(p, y + .6), s.efekt.rast(2.0) + Vector3(0, 1.5, 0), randf_range(.8, 1.8), .8, 2.6, Color(.2, .18, .16, .6), 0, .05, .3, .2)
	Ses.gurultu("silah", .6, .3, .8)

func _bombala(dt: float) -> void:
	for b in bombalar:
		b.t += dt
		if b.t >= 1.6: _bomba_patla(b)
	bombalar = bombalar.filter(func(b): return b.t < 1.6)
	_bomba_bek -= dt
	if _bomba_bek > 0 or not temas: return
	_bomba_bek = BOMBA_ARA + 3.0
	var dostlar := korumalar()
	var atan := canli().filter(func(d): return d.yol.is_empty() and dostlar.any(func(u): return u.p.distance_to(d.p) < 26.0))
	if atan.is_empty(): return
	var d: Dictionary = atan.pick_random()
	var yakin := dostlar.filter(func(u): return u.p.distance_to(d.p) < 26.0)
	var q: Vector2 = yakin.pick_random().p
	if sis_sn > 0: q += Vector2(randf_range(-5, 5), randf_range(-5, 5))
	var m := MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = .2
	k.height = .4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2f3d24")
	k.material = mat
	m.mesh = k
	s.add_child(m)
	bombalar.append({"bas": d.p, "son": q, "t": 0.0, "dugum": m})
	s.soyle("BOMBA!", 1.5)

func _bomba_patla(b: Dictionary) -> void:
	b.dugum.queue_free()
	_patlat(b.son)
	for u in korumalar():
		if u.p.distance_to(b.son) < BOMBA_R and randf() < (.3 if u.get("siper", false) else .75): _koruma_vur(u, 55.0)

func _eb_adim(dt: float) -> void:
	_eb.t += dt
	var k: float = minf(1.0, _eb.t / 1.0)
	var p: Vector2 = _eb.bas.lerp(_eb.son, k)
	_eb.dugum.position = Vector3(p.x, yer_y(p) + 1.3 + sin(k * PI) * 2.6 - k * 1.1, p.y)
	if _eb.t < 1.2: return
	_patlat(_eb.son)
	for d in canli():
		if d.p.distance_to(_eb.son) < EB_R: _dusman_vur(d, 100.0)
	_eb.dugum.queue_free()
	_eb = {}

## Harekat'ın süreli helikopter ateşi burada yok: nişancıyı _nobet_ates yürütür.
func _heli_ates(_dt: float) -> void: pass

## Çağrılan helikopter süresi boyunca ateş eder, sonra ayrılır.
func _nobet_ates(dt: float) -> void:
	heli_sn = maxf(0.0, heli_sn - dt)
	_heli_bek -= dt
	if tahliye: return
	for h in heliler:
		if h.hal == "destek" and heli_sn <= 0:
			_hal(h, "git")
			s.soyle("Helikopter ayrılıyor.", 2)
	if _heli_bek > 0 or heli_sn <= 0: return
	_heli_bek = .45
	var d = _heli_hedef()
	if d == null: return
	for h in heliler:
		if h.hal != "destek" or d.p.distance_to(h.a.p) > MENZIL + 6.0: continue
		var a: Vector3 = s.efekt.v3(h.a.p, yer_y(h.a.p) + h.a.yuk + .6)
		var hedef: Vector3 = s.efekt.v3(d.p, yer_y(d.p) + .6)
		s.efekt.namlu(a, (hedef - a).normalized())
		for i in 5:
			var q := hedef + Vector3(randf_range(-1.3, 1.3), 0, randf_range(-1.3, 1.3))
			_kalin_iz(a.lerp(q, randf() * .25), q)
			s.efekt.toz(q, Vector3(0, 2.0, 0), 2, Color(.85, .7, .48, .8), 1.0)
		Ses.gurultu("silah", .55, .45, .7)
		if randf() < .3: _dusman_vur(d, 40.0)

## Havadan açılan ateş uzaktan da seçilsin diye kalın iz bırakır.
func _kalin_iz(a: Vector3, b: Vector3) -> void:
	var f := b - a
	s.efekt.at("alev", a, f.normalized() * 60.0, maxf(.06, f.length() / 60.0), .34, .3, Color(1, .86, .35, 1), 3, 0, 0, 0, .05)

# --- Oyuncunun emirleri -------------------------------------------------------

## Bir kez basılınca tim hedef hedef kendi ilerler; tekrar basınca durur.
func ileri_git() -> void:
	if evre != "pusu" or tahliye: return s.soyle("Şu an emir değişmez.")
	otomatik = not otomatik
	if not otomatik:
		for e in s.ekipler:
			for u in e.u:
				u.erase("sira_yol")
				u.yol = []
		return s.soyle("Tim durdu.", 2)
	_sokul = 0
	_oto_bek = 0.0
	_catisiyor = false
	_sikisma = 0.0
	_atil_sn = 0.0
	_yuru_emri()
	s.soyle("Tim mağaralara gidiyor." if canli().is_empty() else "Tim vadiden kampa ilerliyor.", 3)
	Ses.telsiz()

func yuruyerek_atar() -> bool: return true

## Otomatik ilerleme: görünen silahlı varsa tim durup çatışır, temizlenince yürüyüşe döner.
func _oto_adim(dostlar: Array, dt: float) -> void:
	if canli().size() != _son_canli:
		_son_canli = canli().size()
		_sokul = 0
		_sikisma = 0.0
	# Tek sıra kurulsun diye arkadakiler sırayla yola çıkar.
	for u in dostlar:
		if not u.has("sira_yol"): continue
		u.sira_bek -= dt
		if u.sira_bek <= 0:
			u.yol = u.sira_yol
			u.erase("sira_yol")
	if not otomatik or tahliye or temiz():
		_catisiyor = false
		return
	_atil_sn = maxf(0.0, _atil_sn - dt)
	if _atil_sn > 0: return
	if dostlar.any(func(u): return _gorulen(u.p, CATISMA) != null):
		_temiz_sn = 0.0
		if not _catisiyor:
			_catisiyor = true
			_mevzilen(dostlar)
			s.soyle("Temas! Tim durdu, çatışıyor.", 3)
		_sikisma += dt
		if _sikisma > 9.0:      # uzaktan sonuç alınamıyor: sokul
			_sikisma = 0.0
			_sokul += 1
			_catisiyor = false
			_atil_sn = 3.5
			_yuru_emri()
		return
	if _catisiyor:
		_temiz_sn += dt
		if _temiz_sn < 1.5: return
		_catisiyor = false
		_yuru_emri()
		return
	if dostlar.any(func(u): return not u.yol.is_empty() or u.has("sira_yol")):
		_oto_bek = 0.0
		return
	_oto_bek += dt
	if _oto_bek < 1.5: return
	_oto_bek = 0.0
	_sokul += 1
	_yuru_emri()

## Herkes olduğu yerde durur; birkaç adımda siper varsa arkasına geçer.
func _mevzilen(dostlar: Array) -> void:
	var dolu: Array = []
	for u in dostlar:
		u.erase("sira_yol")
		u.yol = []
		u.siper = false
		var en = null
		var m := 6.0
		for k in engeller:
			if k[3] >= 1.75: continue
			var q: Vector2 = k[0] + Vector2(0, .9)
			if u.p.distance_to(q) < m and not dolu.any(func(x): return x.distance_to(q) < 1.1):
				m = u.p.distance_to(q)
				en = q
		if en != null:
			dolu.append(en)
			u.siper = true
			u.yol = _rota(u.p, en)

func _yuru_emri() -> void:
	if canli().is_empty():
		for i in magaralar.size():
			if not magaralar[i].bakildi: return topluca(DagHarita.MAGARA[i] + MAGARA_IC)
		return
	var c := _merkez()
	var d = null
	var m := 1e9
	for o in canli():
		for u in korumalar():
			if u.p.distance_to(o.p) < m:
				m = u.p.distance_to(o.p)
				d = o
	if d == null: return
	# Vadide tek sıra; silahlı yakınsa ya da kampa girildiyse üstüne gidilir.
	# En öndeki kamp ağzına varınca kol biter: kalabalık kolda ortadaki asker oraya hiç ulaşmaz.
	if korumalar().all(func(u): return u.p.y > -110.0) and m > 26.0: return _sira_yuru(-116.0)
	if d.has("magara"): topluca(DagHarita.MAGARA[d.magara] + Vector2(0, -2.0 if _sokul > 0 else 5.0))
	else: topluca(d.p + Vector2(0, maxf(4.0, 17.0 - _sokul * 4.0)))

## Vadinin kenarındaki yürüyüş çizgisi.
func _yan(z: float, yon: float) -> Vector2:
	return DagHarita.kisit(Vector2(DagHarita.orta(z) + yon * minf(DagHarita.genis(z) - 4.0, 6.5), z))      # dikey telefonda ikisi de ekranda kalsın

## İki kol: tim vadinin iki yamacı boyunca tek sıra yürür.
func _sira_yuru(hz: float) -> void:
	var l := korumalar()
	l.sort_custom(func(a, b): return a.p.x < b.p.x)
	var yari := (l.size() + 1) / 2
	for k in 2:
		var kol := l.slice(0, yari) if k == 0 else l.slice(yari)
		kol.sort_custom(func(a, b): return a.p.y < b.p.y)      # en öndeki başta
		var yon := -1.0 if k == 0 else 1.0
		for r in kol.size():
			var u: Dictionary = kol[r]
			var son: float = hz + r * 3.0
			var yol: Array = []
			var p: Vector2 = u.p
			var z: float = u.p.y - 9.0
			while z > son:
				var q := _yan(z, yon)
				yol.append_array(_rota(p, q))
				p = q
				z -= 14.0
			yol.append_array(_rota(p, _yan(minf(son, u.p.y), yon)))
			u.siper = false
			u.yol = []
			u.sira_yol = yol
			u.sira_bek = r * .6

func _merkez() -> Vector2:
	var l := korumalar()
	var m := Vector2.ZERO
	for u in l: m += u.p
	return m / maxi(1, l.size())

## Bütün timi q çevresine yollar; her küme yakınındaki bir siperin arkasına geçer.
func topluca(q: Vector2) -> void:
	q = DagHarita.kisit(q)
	var dar: bool = DagHarita.MAGARA.any(func(m): return q.distance_to(m + MAGARA_IC) < 7.0)
	var ofs: Array = [Vector2(-1.5, .5), Vector2(0, -1.6), Vector2(1.5, .5)] if dar else [Vector2(-5.0, .6), Vector2(0, -.4), Vector2(5.0, .6)]
	var dolu: Array = []
	var no := 0
	for e in s.ekipler:
		if e.u.all(func(u): return u.yere): continue
		var t: Vector2 = DagHarita.kisit(q + ofs[no % 3])
		no += 1
		var siperde := false
		var m := 3.5
		for k in engeller:
			if dar or k[3] >= 1.75 or dolu.any(func(x): return x.distance_to(k[0]) < 2.6): continue
			var x: float = t.distance_to(k[0])
			if x < m:
				m = x
				t = k[0]
				siperde = true
		dolu.append(t)
		var l := _dizi(e, t if siperde else t - Vector2(0, 1.4))
		for i in e.u.size():
			var u: Dictionary = e.u[i]
			if u.yere: continue
			u.erase("sira_yol")
			u.siper = siperde
			u.yol = _rota(u.p, l[i])
		e.emir = 12.0

## Düşmana dokununca ateş ona toplanır, yere dokununca bütün tim oraya gider. Tim seçmek gerekmez.
func dokun(p: Vector2, nok: Callable) -> bool:
	var en = null
	var m := 34.0
	for d in canli():
		var u: float = nok.call(d.p, KULE_Y + 1.0 if d.get("tip", "") == "nisanci" else 1.0).distance_to(p)
		if u < m:
			m = u
			en = d
	if en != null:
		odak = en
		s.soyle("Ateş işaretlenen düşmana.", 2)
		return true
	if evre != "pusu" or tahliye: return false
	otomatik = false
	topluca(_yerde(p, nok))
	s.soyle("Tim gösterilen yere gidiyor.", 2)
	Ses.tik()
	return true

func durus() -> void:
	if evre != "pusu" or tahliye: return s.soyle("Şu an emir değişmez.")
	ileri = not ileri
	for e in s.ekipler: _siper(e, Vector2.ZERO)
	s.soyle("Baskı: tim siperden sipere yaklaşıyor. Daha hızlı ama riskli." if ileri else "Tim yakındaki sipere geçiyor.", 4)

func sis() -> void:
	if evre != "pusu" or _sis_bek > 0: return s.soyle("Sis hazır değil.")
	sis_sn = SIS_SN
	_sis_bek = SIS_BEKLE
	var c := _cephe() + Vector2(0, -7)
	for i in 70:
		var q := c + Vector2(randf_range(-11, 11), randf_range(-3, 3))
		s.efekt.at("duman", s.efekt.v3(q, yer_y(q) + .8), s.efekt.rast(1.2) + Vector3(0, .5, 0), randf_range(6, SIS_SN), 2.0, 5.0, Color(.82, .84, .86, .42), 0, .05, .5, .3)
	Ses.gurultu("sis", .8, .2, .6)
	s.soyle("Sis perdesi: düşman iyi nişan alamıyor.", 3)

func helikopter() -> void:
	if evre != "pusu" or tahliye: return s.soyle("Henüz değil.")
	if heli_hak <= 0: return s.soyle("Helikopterlerin yakıtı yetmez.")
	if havada() or heli_sn > 0: return s.soyle("Helikopter zaten havada.")
	var h = bostaki()
	if h == null: return s.soyle("Helikopter henüz hazır değil.")
	heli_hak -= 1
	heli_sn = CAGRI_SN
	_heli_bek = 0.0
	s.takviye += 1
	var a: Dictionary = h.a
	if not s.araclar.has(a):      # uzaktan geri gelir; hâlâ görünürdeyse olduğu yerden döner
		a.p = Vector2(30, _cephe().y + 120.0)
		a.yuk = 16.0
		a.dugum.visible = true
		s.araclar.append(a)
	_hal(h, "destek")
	s.soyle("Helikopter çağrıldı: kapı nişancısı ateş açacak." if odak == null else "Helikopter işaretli hedefe geliyor.", 4)
	Ses.telsiz()

func havada() -> bool: return heliler.any(func(h): return h.hal == "destek")

## Çağrılabilecek helikopter: indirmeyi bitirip ayrılmış olan.
func bostaki():
	for h in heliler:
		if h.hal in ["git", "uzakta"]: return h
	return null

func el_bombasi() -> void:
	if evre != "pusu" or eb_hak <= 0 or not _eb.is_empty(): return s.soyle("El bombası hazır değil.")
	var dostlar := korumalar()
	var l := canli().filter(func(d): return d.get("tip", "") != "nisanci" and dostlar.any(func(u): return u.p.distance_to(d.p) < EB_MENZIL))
	if l.is_empty(): return s.soyle("El bombası menzilinde hedef yok.")
	var hedef: Dictionary = odak if odak != null and l.has(odak) else l[0]
	if dostlar.any(func(u): return u.p.distance_to(hedef.p) < EB_R + 1.5): return s.soyle("Dost unsur çok yakın: bomba atılamaz.", 3)
	var bas: Vector2 = dostlar[0].p
	for u in dostlar:
		if u.p.distance_to(hedef.p) < bas.distance_to(hedef.p): bas = u.p
	eb_hak -= 1
	var m := MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = .2
	k.height = .4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("9ad06a")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	k.material = mat
	m.mesh = k
	s.add_child(m)
	_eb = {"bas": bas, "son": hedef.p, "t": 0.0, "dugum": m}
	s.soyle("El bombası!", 1.5)

func tahliye_iste() -> void:
	if tahliye: return s.soyle("Helikopterler yolda.")
	if not temiz(): return s.soyle("Önce kampı temizle ve iki mağarayı ara.", 3)
	tahliye = true
	otomatik = false
	heli_sn = 0.0
	for i in heliler.size():
		var h: Dictionary = heliler[i]
		var a: Dictionary = h.a
		if not s.araclar.has(a):
			a.p = ALMA_YER[i] + Vector2(0, 90.0 + i * 24.0)
			a.dugum.visible = true
			s.araclar.append(a)
		a.yuk = maxf(a.yuk, 15.0)
		h.hedef = ALMA_YER[i]
		_hal(h, "gel")
	var no := 0
	for e in s.ekipler:
		for u in e.u:
			if u.yere: continue
			u.siper = false
			u.erase("sira_yol")
			var n := heliler.size()
			var q: Vector2 = ALMA_YER[no % n] + Vector2(((no / n) % 3 - 1) * 1.6, -7.0 - (no / (n * 3)) * 1.4)
			u.yol = _rota(u.p, q)
			no += 1
	s.soyle("Tahliye: helikopterler kampın güneyine iniyor. Timler toplanma yerine.", 5)
	Ses.telsiz()

## Helikopterlerin hepsi inince bekleyen komandolar kapıya koşar; herkes binince havalanır.
func _tahliye_adim(dt: float) -> void:
	if _kalkis_sn > 0:
		_kalkis_sn += dt
		if _kalkis_sn > 6.0:
			s.soyle("Tim tahliye edildi. Operasyon tamam.", 5)
			s._sonuc(true)
		return
	if not heliler.all(func(h): return h.hal == "bekle"): return
	_yuru_bek += dt
	var bekleyen := 0
	for e in s.ekipler:
		for u in e.u.duplicate():
			if u.yere: continue
			var a: Dictionary = heliler[0].a
			for h in heliler:
				if u.p.distance_to(h.a.p) < u.p.distance_to(a.p): a = h.a
			var kapi: Vector2 = a.p + Vector2(1.8 if u.p.x > a.p.x else -1.8, .4)
			if u.p.distance_to(kapi) < 1.0 or _yuru_bek > 30.0:
				e.u.erase(u)
				_binen += 1
			else:
				bekleyen += 1
				if u.yol.is_empty(): u.yol = _rota(u.p, kapi)
	if bekleyen == 0:
		_kalkis_sn = .01
		for h in heliler: _hal(h, "kalk")

# --- Arayüz -------------------------------------------------------------------

func dugmeler() -> Array:
	var hazir := evre == "pusu" and not tahliye
	var bitti := temiz()
	var magaraya := canli().is_empty() and not bitti
	return [
		["Dur" if otomatik and not bitti else "Mağaraları ara" if magaraya else "Kampa ilerle", "geri" if otomatik and not bitti else "ileri", ileri_git, "yesil" if hazir and not otomatik and not bitti else "" if hazir and not bitti else "gri", 0, "Otomatik" if otomatik and not bitti else ""],
		["Siperden ateş" if ileri else "Baskı yap", "geri" if ileri else "ekip", durus, "" if hazir else "gri", 0, "Güvenli" if ileri else "Riskli, hızlı"],
		["Helikopter", "heli", helikopter, "turuncu" if hazir and heli_hak > 0 and heli_sn <= 0 and bostaki() != null else "gri", 0, "Ateşte %d sn" % ceili(heli_sn) if heli_sn > 0 else "Çağır · %d" % heli_hak],
		["Sis at", "gaz", sis, "turuncu" if hazir and _sis_bek <= 0 else "gri", 0, "%d sn" % ceili(_sis_bek) if _sis_bek > 0 else "Perde"],
		["El bombası", "hedef", el_bombasi, "turuncu" if hazir and eb_hak > 0 and _eb.is_empty() else "gri", 0, "%d adet" % eb_hak],
		["Tahliye", "arac", tahliye_iste, "yesil" if bitti and not tahliye else "gri", 0, "Yolda" if tahliye else "Hazır" if bitti else "%d silahlı" % canli().size() if not canli().is_empty() else "Mağara ara"],
	]

func imza() -> String:
	return "%s%s%s%s%d%d%d%d%d%d%s%s" % [evre, ileri, otomatik, tahliye, canli().size(), ceili(_sis_bek), heli_hak, ceili(heli_sn), eb_hak + int(_eb.is_empty()) * 10, magaralar.filter(func(m): return m.bakildi).size(), temas, bostaki() != null]

func durum() -> String:
	if evre == "yol": return "Helikopterler iniş alanında"
	if tahliye: return "Tahliye · %d komando bindi" % _binen
	var m := magaralar.filter(func(x): return x.bakildi).size()
	return "%d silahlı · mağara %d/2 · %d komando" % [canli().size(), m, korumalar().size()]

func ipucu() -> Array:
	if evre != "pusu": return []
	if tahliye: return ["Timler toplanıyor, helikopterleri bekle.", "arac"]
	if temiz(): return ["Kamp temiz: Tahliye’ye bas.", "arac"]
	if canli().is_empty(): return ["Mağaralar aranmadı: Mağaraları ara’ya bas.", "ileri"]
	if not temas and not otomatik: return ["Kampa ilerle’ye bas: tim kendi yürür.", "ileri"]
	if not bombalar.is_empty() and ileri: return ["Bomba atıyorlar: siperden ateşe dön.", "geri"]
	if heli_hak > 0 and heli_sn <= 0 and canli().size() > 6: return ["Sıkışırsan Helikopter’i çağır.", "heli"]
	return ["Düşmana dokun: ateş ona toplanır. Yere dokun: tim oraya gider.", ""]

func odak_noktasi() -> Vector2:
	if evre == "yol": return Vector2(0, DagHarita.LZ_Z - 6.0)
	if tahliye: return DagHarita.ALMA + Vector2(0, -2)
	var c := _cephe() if temas else _merkez()
	return c + Vector2(0, -10 if temas else -5)

func kayip_ipucu() -> String:
	return "Açıkta kalma: tim mevzi, taş ev ve araçların arkasında az vurulur. Helikopter çağrılarını kamp ağzına sakla."

# --- Görüntü ------------------------------------------------------------------

func ciz() -> void:
	for d in dusman:
		var tip: String = d.get("tip", "")
		var x: Array
		var ot: float = s._zaman - d.ates_an
		if d.can <= 0: x = [Modeller.YATIS, 0.0, ""]
		elif not d.yol.is_empty(): x = [Modeller.NISAN_YURU, 0.0, "tufek"]
		elif ot < .6: x = [Modeller.ATES if tip == "nisanci" or tip == "hucum" else Modeller.DIZ_ATES, ot, "tufek"]
		elif tip == "nisanci" or tip == "mg": x = [Modeller.DIZ_NISAN, 0.0, "tufek"]
		elif d.no % 3 == 0 and not temas: x = [Modeller.DUR, 0.0, "tufek"]
		else: x = [Modeller.COMEL, 0.0, "tufek"]
		var yon: float = d.yon if temas or not d.yol.is_empty() else PI + (d.no % 7 - 3) * .35
		s._halk(d, d.p, yon, KULE_Y if tip == "nisanci" else 0.0, x, ["karmaske", 26, 7, d.no % 4, 0])
	for b in bombalar:
		var k: float = b.t / 1.6
		var p: Vector2 = b.bas.lerp(b.son, k)
		b.dugum.position = Vector3(p.x, yer_y(p) + 1.4 + sin(k * PI) * 5.0 - k * 1.2, p.y)
	# Pilotlar: helikopter yerdeyken burnunun yanında nöbette.
	for h in heliler:
		if not h.hal in ["yerde", "bekle"]: continue
		for i in 2:
			if not h.has("p%d" % i): h["p%d" % i] = {"no": 40 + h.sira * 2 + i}
			var o: Dictionary = h["p%d" % i]
			var yan_: float = -2.4 if i == 0 else 2.4
			var p: Vector2 = h.a.p + Vector2(yan_, -4.6)
			s._halk(o, p, 0.0 if i == 0 else PI * .15, 0.0, [Modeller.DUR, 0.0, ""], ["kisa", 5, 3, i, 0])

func ciz_ust(u) -> void:
	for b in bombalar: u._halka(b.son, BOMBA_R, Color(1.0, .25, .15, .9), .22)
	if not _eb.is_empty(): u._halka(_eb.son, EB_R, Color(.6, .9, .3, .9), .2)
	if evre == "yol": return
	if not tahliye:
		for i in magaralar.size():
			var m: Dictionary = magaralar[i]
			if not m.bakildi: u.etiket(u.nok(m.p, 4.0), "Mağara %d" % (i + 1), Color("6a3fd0"), 14)
	else:
		for q in ALMA_YER: u._halka(q, 6.0, Color(.3, 1.0, .5, .9), .25)
	var tim := korumalar()
	if not tim.is_empty() and not tahliye: u.etiket(u.nok(_merkez(), 3.4), "Tim · %d" % tim.size(), Color("057b82"), 16)
	var cephe := _cephe()
	for d in canli():
		if d.p.distance_to(cephe) > 55.0: continue
		var tip: String = d.get("tip", "")
		var ad := "Hedef" if odak == d else "Elebaşı" if d.get("elebasi", false) else "Makineli" if tip == "mg" else "Nişancı" if tip == "nisanci" else "%d" % ceili(d.can)
		u.etiket(u.nok(d.p, KULE_Y + 2.4 if tip == "nisanci" else 2.5), ad, Color("c2410c") if odak == d else Color("8a1c2c"), 12)
	# Kamp ekranda değilken yönü ve uzaklığı yazılır.
	var uz := cephe.distance_to(DagHarita.KAMP)
	if uz > 90.0 and not tahliye: u.etiket(Vector2(u.size.x * .5, 128), "Kamp %d m kuzeyde" % (int(uz / 10.0) * 10), Color("6a3fd0"), 15)
