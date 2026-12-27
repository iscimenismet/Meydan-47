class_name Dovus
extends RefCounted
## Yakın dövüş. Her vuruşun bir hedefi vardır: vuran mesafeyi kapatır, temas anında karşısındaki
## siper alır, savrulur ya da düşer; hasar, ses ve toz o anda işlenir. Rakibi olmayan boşa vurmaz.

## süre, temas mesafesi, poz, vuruş türleri
const TUR := {
	"cop": [.84, [1.5, 1.45, 1.45, 1.6, 1.35], Modeller.COP],
	"kalkan": [.9, [1.2], Modeller.KALKAN_VUR],
	"yumruk": [.72, [1.15, 1.05], Modeller.HAMLE],
	"tekme": [.95, [1.25], Modeller.HAMLE],
	"itis": [.85, [1.12], Modeller.HAMLE],
	"sopa": [.95, [1.45, 1.42], Modeller.HAMLE]}
const ILK := {"yumruk": 0, "tekme": 2, "itis": 3, "sopa": 4}      # HAMLE içindeki ilk tür
const TEPKI := {"cop": [0, 1, 3, 2, 2], "kalkan": [3], "yumruk": [0, 1], "tekme": [2], "itis": [3], "sopa": [3, 0]}
const KALKAN_PAY := .26          # kalkan öndeyse vuruş ona değer
const UZAK := 1.25               # vuran en çok bu kadar yaklaşır
const DUSME := 2.7

var s                            # Saha
var vurus: Array = []            # süren vuruşlar
var sayac := {"vurus": 0, "temas": 0, "bos": 0}      # ölçüm
var _es_sn := 0.0

func _init(saha) -> void: s = saha

static func yer(o: Dictionary) -> Vector2: return o._v.c if o.has("_v") else o.p + o.get("itme", Vector2.ZERO)
func mesgul(o: Dictionary) -> bool: return o.get("dv_son", -1.0) > s._zaman
func yerde(o: Dictionary) -> bool: return o.get("dus", -1.0) > s._zaman

## Rakibe vuruş başlatır. degince(vuruldu) temas anında çağrılır. Uygun değilse false döner.
func basla(a: Dictionary, b: Dictionary, tip: String, kalkanli := false, degince := Callable()) -> bool:
	if mesgul(a) or yerde(b) or yerde(a): return false
	var t: Array = TUR[tip]
	var v: int = randi() % t[1].size()
	if t[1].size() > 1 and v == a.get("dv_onc", -1): v = (v + 1) % t[1].size()
	a.dv_onc = v
	var r: float = t[1][v] + (KALKAN_PAY if kalkanli else 0.0)
	if yer(a).distance_to(yer(b)) > r + UZAK: return false
	var sure: float = t[0] * randf_range(.94, 1.1)
	var h := {"a": a, "b": b, "tip": tip, "v": v, "r": r, "t": s._zaman, "sure": sure, "degdi": false, "kal": kalkanli, "f": degince, "yay": false, "blok": false}
	vurus.append(h)
	_poz(a, t[2], v + ILK.get(tip, 0), sure)
	sayac.vurus += 1
	# Kalkanlı hep, öbürleri ara sıra darbeyi görüp siper alır.
	if not mesgul(b) and (kalkanli or randf() < .34):
		h.blok = true
		_poz(b, Modeller.BLOK, 1 if kalkanli else 0, sure)
	return true

func _poz(o: Dictionary, ey: int, v: int, sure: float) -> void:
	o.dv = [ey, v, s._zaman, sure]
	o.dv_son = s._zaman + sure

## Kişinin dövüş pozu; yoksa boş.
func eylem(o: Dictionary) -> Array:
	if not mesgul(o): return []
	var d: Array = o.dv
	return [d[0], d[1] + clampf((s._zaman - d[2]) / d[3], 0, .99)]

func _tepki(h: Dictionary, y: Vector2) -> void:
	var b: Dictionary = h.b
	if h.blok: return
	if mesgul(b):
		# Yediği darbe kendi vuruşunu yarıda keser.
		for o in vurus: if is_same(o.a, b) and not o.degdi: o.iptal = true
	var sivil: bool = b.has("itme")
	if sivil and not b.has("elebasi") and h.tip in ["kalkan", "tekme", "itis", "cop"] and randf() < (.16 if h.tip == "kalkan" else .07):
		_poz(b, Modeller.DUS, 0, DUSME)
		b.dus = s._zaman + DUSME
		b.dus_yon = s._yone(-y)
		return
	_poz(b, Modeller.SARSIL, TEPKI[h.tip][h.v], .7)

func adim(_dt: float) -> void:
	for h in vurus:
		var a: Dictionary = h.a
		var b: Dictionary = h.b
		var v: float = (s._zaman - h.t) / h.sure
		var f := yer(b) - yer(a)
		var u := f.length()
		var y := f / u if u > .05 else Vector2(-sin(a.yon), -cos(a.yon))
		if not h.degdi:
			a.yon = s._yone(y)
			if not yerde(b) and not b.get("yere", false): b.yon = s._yone(-y)
			# Adım: temas anında aradaki uzaklık vuruşun boyuna iner.
			a.kay = y * clampf(u - h.r, -.4, UZAK) * smoothstep(.04, .4, v)
			h.kay = a.kay
			if a.get("yere", false) or b.get("yere", false) or b.get("git", 0.0) > 0 or b.get("tutsak") != null or b.get("can", 1.0) <= 0: h.iptal = true
		else: a.kay = h.kay * (1 - smoothstep(.56, 1.0, v))
		if h.tip == "cop" and v > .3 and not h.yay:
			h.yay = true
			if h.v < 2 and s.efekt != null: s.efekt.cop_yayi(yer(a) + a.kay, a.yon, h.v == 1)
			Ses.gurultu("savur", .12, .8, .08)
		if v >= Modeller.DEGDI and not h.degdi and not h.get("iptal", false):
			h.degdi = true
			var ara: float = u - a.kay.length() * signf(a.kay.dot(y))
			sayac["temas" if absf(ara - h.r) < .3 else "bos"] += 1
			if h.f.is_valid(): h.f.call()
			if b.get("yere", false): continue
			_tepki(h, y)
			if b.has("itme"): b.itme = (b.itme + y * {"cop": .22, "kalkan": .5, "tekme": .34, "itis": .42, "sopa": .3, "yumruk": .16}[h.tip] * (.35 if h.blok else 1.0)).limit_length(1.4)
			if s.efekt != null: s.efekt.darbe(yer(b) - y * (.36 if h.kal else .16), y)
			Ses.gurultu("cop", .09, .45 if h.kal or h.tip == "sopa" else .3, .38 if h.tip in ["cop", "kalkan"] else .2)
		if v >= 1 or h.get("iptal", false) and not h.degdi:
			h.bit = true
			a.kay = Vector2.ZERO
			if v < 1: a.dv_son = minf(a.dv_son, s._zaman + .05) if a.dv[0] in [Modeller.COP, Modeller.HAMLE, Modeller.KALKAN_VUR] else a.dv_son
	vurus = vurus.filter(func(h): return not h.has("bit"))
	for a in s.kisiler: if yerde(a): a.yon = a.dus_yon

## İsyancının elindekine göre vuruşu.
func tip(a: Dictionary, esya: String) -> String:
	if esya in ["sopa", "mesale"]: return "sopa" if randf() < .75 else "tekme"
	if esya == "pankart": return "tekme" if randf() < .5 else "itis"
	return ["yumruk", "yumruk", "tekme", "itis"][randi() % 4]

## İki grubun kavgası: herkes karşı taraftan birini seçer, çiftler birbirinin çevresinde döner ve sırayla vurur.
func esle(dt: float) -> void:
	_es_sn -= dt
	if _es_sn > 0: return
	_es_sn = .4
	var bos := []
	for a in s.kisiler:
		var e = a.get("es")
		if e != null and (e.git != 0 or e.can <= 0 or not is_same(e.get("es"), a) or a.git != 0 or _sakin(a) or _sakin(e) or a.gel or e.gel or _polisle(a) or _polisle(e)): a.es = null
	for a in s.kisiler:
		if a.get("es") == null and a.git == 0 and not a.gel and not a.silah and not a.has("otur") and not a.has("elebasi") and not _sakin(a) and not _polisle(a) and a.gecikme <= 0: bos.append(a)
	for a in bos:
		if a.get("es") != null: continue
		var en = null
		var m := 4.6
		for b in bos:
			if b.get("es") != null or b.get("taraf", 0) == a.get("taraf", 0) or b.nokta != a.nokta: continue
			var d: float = a.ev.distance_to(b.ev)
			if d < m:
				m = d
				en = b
		if en == null: continue
		a.es = en
		en.es = a
		a.es_aci = randf() * TAU
		en.es_aci = a.es_aci
		a.dv_bek = s._zaman + randf_range(.2, 1.4)
		en.dv_bek = s._zaman + randf_range(.5, 1.8)

func _sakin(a: Dictionary) -> bool: return a.can < a.top * .4 or a.get("dingin", 0.0) > s._zaman

## Polis dibine geldiyse artık onunla uğraşır.
func _polisle(a: Dictionary) -> bool: return a.get("pd", 99.0) < 1.75

func kapat() -> void:
	vurus.clear()
	for a in s.kisiler: a.erase("es")

## Çiftteki yerin: ortak merkezin iki yanı, yavaşça döner.
func es_yeri(a: Dictionary) -> Vector2:
	var b: Dictionary = a.es
	var m: Vector2 = (a.ev + b.ev) * .5
	var y: Vector2 = a.ev - b.ev
	if y.length() < .1: y = Vector2(a.taraf, 0)
	return m + y.normalized().rotated(.55 * sin(s._zaman * .45 + a.es_aci)) * (.72 + .1 * sin(s._zaman * 1.3 + a.es_aci))

func es_vur() -> void:
	for a in s.kisiler:
		if a.get("es") == null or a.it > 0 or a.get("dv_bek", 0.0) > s._zaman or mesgul(a) or mesgul(a.es) or a.et_sn > 0: continue
		if a.p.distance_to(a.es.p) > 1.9: continue
		if basla(a, a.es, tip(a, s._isyan_esya(a.no) if s._isyan() else "")):
			a.dv_bek = s._zaman + randf_range(1.1, 2.6)
			a.es.dv_bek = maxf(a.es.get("dv_bek", 0.0), s._zaman + randf_range(.9, 1.5))
