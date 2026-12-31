class_name Saglik
extends RefCounted
## Kazada ambulans döngüsü: ambulanstan iki sedye ekibi iner, yaralının başına gider, müdahale eder,
## sedyeyle araca taşır. Dört yaralı yüklenince ambulans hastaneye gider, iş kaldıysa döner.

const EKIP := 2            # ambulans başına sedye ekibi
const SIGA := 4            # bir seferde taşınan yaralı
const HIZ := 2.8

var s: Saha
var birim: Array = []      # {"a": araç, "hal": gel/saha/hastane/yok, "ekip": [], "yuk": 0, "sn": 0.0}
var _no := 0

func _init(saha: Saha) -> void: s = saha

## Sahadaki ambulanslar; çizim ve adım arası için.
func ekler() -> Array: return birim.filter(func(b): return not is_same(b.a, s.ambulans)).map(func(b): return b.a)

func _bekleyen() -> Array:
	return s.isaretler.filter(func(x): return not x.tamam and not x.has("alindi") and not birim.any(func(b): return b.ekip.any(func(t): return is_same(t.hasta, x))))

func ikinci_olur() -> bool: return s.ambulans != null and birim.size() == 1 and _bekleyen().size() >= 2

func ikinci() -> void:
	if not ikinci_olur(): return
	var p := s.yola_cek(s._merkez + Vector2(2, 34))
	var a := {"tip": 90, "p": p, "yol": [], "yon": 0.0, "hz": 14.0, "hareket": false, "dugum": null, "bek": 0.0, "su_sn": 0.0}
	a.dugum = s._arac_dekor(90, p, 0)
	birim.append(_birim(a))
	Ses.siren("ambulans")
	s.soyle("İkinci ambulans yolda.")

func _birim(a: Dictionary) -> Dictionary: return {"a": a, "hal": "gel", "ekip": [], "yuk": 0, "sn": 0.0}

func _figur(p: Vector2) -> Dictionary:
	_no += 1
	return {"p": p, "yol": [], "yon": 0.0, "hareket": false, "no": _no}

## Aracın arka kapısı.
func _kapi(a: Dictionary) -> Vector2:
	var yon: float = a.dugum.rotation.y if a.dugum != null else 0.0
	return a.p + Vector2(sin(yon), cos(yon)) * 3.3

func _git(t: Dictionary, p: Vector2) -> void:
	for i in 2:
		var q := p + Vector2(.7 if i else -.7, .15)
		t.f[i].yol = s.yol(t.f[i].p, q)

func _vardi(t: Dictionary) -> bool: return t.f.all(func(f): return f.yol.is_empty())

func adim(dt: float) -> void:
	if s.ambulans != null and not birim.any(func(b): return is_same(b.a, s.ambulans)): birim.append(_birim(s.ambulans))
	var yukle := false
	for b in birim:
		var a: Dictionary = b.a
		if not is_same(a, s.ambulans): s._surus(a, 17, dt)
		match b.hal:
			"yok":
				if not _bekleyen().is_empty():
					a.dugum.visible = true
					b.yuk = 0
					b.hal = "gel"
					_yanas(b)
			"hastane":
				if not a.yol.is_empty(): continue
				b.sn -= dt
				if a.dugum.visible:
					a.dugum.visible = false
					b.sn = 8.0 if Oyun.yapildi("hastane") else 12.0
				elif b.sn <= 0: b.hal = "yok"
			"gel":
				if a.yol.is_empty(): b.hal = "saha"
			"saha": yukle = _saha(b, dt) or yukle
	if yukle and s.isaretler.all(func(x): return x.tamam): s._sonraki_asama()

## Yaralı uzaktaysa araç yanaşır.
func _yanas(b: Dictionary) -> void:
	var l := _bekleyen()
	if l.is_empty(): return
	var a: Dictionary = b.a
	l.sort_custom(func(x, y): return a.p.distance_to(x.p) < a.p.distance_to(y.p))
	var alt: float = l.reduce(func(m, x): return maxf(m, x.p.y) if x.p.distance_to(l[0].p) < 12 else m, l[0].p.y)
	var p := Vector2(l[0].p.x + (2.5 if is_same(a, s.ambulans) else -3.5), alt + 7.0)
	a.yol = s._amb_yolu(s.yola_cek(p), a)

func _saha(b: Dictionary, dt: float) -> bool:
	var a: Dictionary = b.a
	var yuklendi := false
	var l := _bekleyen()
	# Sıkışmamışlar önce; sıkışan itfaiyeyi beklerken ekip başında durur.
	l.sort_custom(func(x, y): return a.p.distance_to(x.p) + (100 if x.has("sik") else 0) < a.p.distance_to(y.p) + (100 if y.has("sik") else 0))
	while b.ekip.size() < EKIP and b.yuk + b.ekip.size() < SIGA and not l.is_empty():
		var h: Dictionary = l.pop_front()
		if a.p.distance_to(h.p) > 16 and b.ekip.is_empty():
			_yanas(b)
			b.hal = "gel"
			return false
		var t := {"hasta": h, "hal": "git", "f": [_figur(_kapi(a)), _figur(_kapi(a) + Vector2(.6, 0))]}
		b.ekip.append(t)
		_git(t, h.p)
	for t in b.ekip.duplicate():
		for f in t.f: s._yuru(f, HIZ, dt)
		var h: Dictionary = t.hasta
		match t.hal:
			"git": if _vardi(t): t.hal = "tedavi"
			"tedavi":
				h.bakim = s._zaman
				if h.has("sik"):
					# Başka yaralı bekliyorsa ekip ona geçer.
					if _bekleyen().any(func(x): return not x.has("sik")): b.ekip.erase(t)
					continue
				var polis: int = s.herkes().filter(func(x): return x[1].tip != "fire" and x[0].p.distance_to(h.p) < 7).size()
				var kat := (1.4 if polis >= 2 else 1.0) * (1 + Oyun.etki("revir") * .6) * (1 + Oyun.amir_gucu(s.satir.amir, s.satir))
				if s.araclar.any(func(x): return x.tip == 31 and x.indi): kat *= 1.3
				h.il += dt * .11 * kat
				if h.il >= 1:
					t.hal = "tasi"
					h.alindi = true
					_git(t, _kapi(a))
			"tasi":
				if not _vardi(t): continue
				b.ekip.erase(t)
				b.yuk += 1
				s._bitir_isaret(h)
				Ses.telsiz()
				yuklendi = true
	if b.ekip.is_empty() and (b.yuk >= SIGA or b.yuk > 0 and _bekleyen().is_empty()):
		b.hal = "hastane"
		a.yol = s._amb_yolu(s.yola_cek(a.p + Vector2(0, 34)), a)
		if not _bekleyen().is_empty(): s.soyle("Ambulans hastaneye gidiyor.")
	return yuklendi

# --- Görüntü -----------------------------------------------------------------

## [[figür, eylem]]
func figurler() -> Array:
	var l := []
	for b in birim:
		for t in b.ekip:
			var ey: int = Modeller.TEDAVI if t.hal == "tedavi" else -1
			for f in t.f: l.append([f, ey if ey >= 0 else Modeller.YURU if f.hareket else Modeller.DUR])
	return l

## Sedyede taşınanlar: [yer, yön, yaralı]
func sedyeler() -> Array:
	var l := []
	for b in birim:
		for t in b.ekip:
			if t.hal != "tasi": continue
			var p: Vector2 = (t.f[0].p + t.f[1].p) * .5
			l.append([p, t.f[0].yon, t.hasta])
	return l
