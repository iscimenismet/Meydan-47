class_name Havaya
extends RefCounted
## Havaya uyarı ateşi: en yakın iki görevli tabancasını göğe sıkar. Kalabalık ürker, geri çekilir, kararsızlar dağılır; çevredeki siviller kaçışır.
## Polise saldırı varken haklıdır. Ortada saldırı yokken güven götürür. Sık yinelenirse etkisi azalır.

const KAPSAM := ["fight", "guard", "street", "savun", "op"]
const CEKMEZ := ["medic", "liaison", "fire", "rescue", "eod", "k9", "traffic"]
const MENZIL := 15.0            # ateş edenle kalabalık arası
const BEKLE := 14.0
const SURE := 2.0               # silah havada kalır
const KENDI := 3.5              # saldırıya uğrayan görevli emir gelmezse kendisi ateş eder
const INAT := 8.0
const DUR := 9.0                # ateşten sonra kavga bu kadar durur
const ETKI := [1.0, .6, .35, .15]

var s                           # Saha
var bekle := 0.0
var sayi := 0
var guven := 0.0
var saldiri = null              # [görevli, ekip]: ağır darbe alan
var _sal_sn := 0.0
var _ara := 0.0
var inat := 0.0                 # araya girildiği hâlde süren kavga
var _atis := []                 # [an, görevli]

func _init(saha) -> void: s = saha

func olur() -> bool: return (s.asama == "sahada" or s.tur == "op") and s.tur in KAPSAM and not s.kisiler.is_empty() and not s.bicak.aktif()
func acil() -> bool: return (saldiri != null or ayrilmiyor()) and bekle <= 0 and olur()
## Ekipler içeride ama kavga sürüyor: havaya ateş haklıdır.
func ayrilmiyor() -> bool: return inat > INAT and sayi < 3
func yonlendir() -> Array: return ["Polise saldırıyorlar. Havaya ateş’e bas, geri çekilsinler." if saldiri != null else "Ayrılmıyorlar. Havaya ateş’e bas, kavga dursun.", "havaya"]

func _uygun(x: Array) -> bool: return s.duzen._musait(x[0]) and not x[1].tip in CEKMEZ and not s.geride(x[1]) and not x[0].has("hav") and x[0].salla <= 0

func _hedefler(p: Vector2) -> Array:
	return s.kisiler.filter(func(a): return a.git == 0 and not a.silah and a.gecikme <= 0 and not a.has("bekle") and a.p.distance_to(p) < MENZIL)

## Kalabalığa en yakın görevliler. Seçili birlik varsa yalnız ondan.
func _kim() -> Array:
	var sec: Array = s.secililer()
	var l: Array = s.herkes().filter(func(x): return _uygun(x) and x[0].hk != null and x[0].hd < MENZIL and (sec.is_empty() or sec.any(func(e): return is_same(e, x[1]))))
	# Kalkanı bırakmak çemberi açar; önce kalkansız görevli çeker.
	var puan := func(x): return x[0].hd + (5.0 if s._kalkanli(x[1]) else 0.0)
	l.sort_custom(func(a, b): return puan.call(a) < puan.call(b))
	return l.slice(0, 2)

func bas() -> void:
	if bekle > 0 or not olur(): return
	var l := []
	if saldiri != null and _uygun(saldiri): l.append(saldiri)
	for x in _kim(): if l.size() < 2 and not l.any(func(y): return is_same(y[0], x[0])): l.append(x)
	if l.is_empty(): return s.soyle("Kalabalığa yakın görevli yok. Önce ekip yaklaştır.")
	_at(l)

func _at(l: Array) -> void:
	bekle = BEKLE
	for i in l.size():
		var u: Dictionary = l[i][0]
		u.hav = s._zaman
		u.yol = []
		if u.hk != null: u.yon = s._yone(u.hk.p - u.p)
		for j in 2: _atis.append([s._zaman + .55 + i * .22 + j * .55, u])
	s.seslen(l[0][0].p, "Geri çekilin!", 2.2, Color("1b4fa0"))
	Ses.uyari(l[0][1].tip in ["jasayis", "gendarme"])
	var hakli := saldiri != null or ayrilmiyor()
	var inatci := saldiri == null
	inat = 0.0
	saldiri = null
	_urkut(l[0][0].p, hakli, inatci)

func _urkut(p: Vector2, hakli: bool, inatci: bool) -> void:
	var k: float = ETKI[mini(sayi, ETKI.size() - 1)]
	sayi += 1
	var h := _hedefler(p)
	for a in h:
		var c: float = .24 * k * (1.0 - .5 * a.p.distance_to(p) / MENZIL) * (s.sokak.siper(a) if s.sokak != null else 1.0) * (.4 if a.has("elebasi") else 1.0)
		if randf() < .1 * k and not a.has("elebasi"): c = 1.0      # kararsız olan tümden gider
		a.urk = [s._zaman + .6 + randf() * .3, c * a.top, p]
	if h.size() > 2:
		s.seslen(h.pick_random().p, "Havaya sıktılar, dağılın!", 2.0)
		s.seslen(h.pick_random().p, "Kaçın!", 2.4)
	if hakli:
		if s.gerginlik >= 0: s.gerginlik = maxf(0, s.gerginlik - 5)
		s.soyle("Polis havaya ateş etti, kavga durdu." if inatci else "Polis havaya ateş etti, saldıranlar geri çekiliyor.", 4)
	else:
		guven -= 1.5
		if s.gerginlik >= 0: s.gerginlik = minf(95, s.gerginlik + 6)
		s.soyle("Havaya ateş edildi. Saldırı yokken güven düşürür." if k > .3 else "Kalabalık havaya ateşe alıştı, artık pek aldırmıyor.", 4)

## Kalabalıktan darbe alan görevli yaralanır ya da yarı canının altına düşerse saldırı sayılır.
func darbe(u: Dictionary, e: Dictionary) -> void:
	if not s.tur in KAPSAM or saldiri != null or bekle > 0 or _ara > 0 or u.can > 50: return
	saldiri = [u, e]
	_sal_sn = KENDI
	_ara = 22.0

func adim(dt: float) -> void:
	bekle = maxf(0, bekle - dt)
	_ara = maxf(0, _ara - dt)
	for x in _atis.duplicate():
		if x[0] > s._zaman: continue
		_atis.erase(x)
		if x[1].yere: continue
		x[1].ates_an = s._zaman
		s.son_patlama = s._zaman
		s.son_patlama_yer = x[1].p
		s.son_patlama_r = 45.0
		var sag := Vector2(cos(x[1].yon), -sin(x[1].yon)) * .2
		s.efekt.namlu(s.efekt.v3(x[1].p + sag, 2.35), Vector3(0, 1, 0))
		Ses.gurultu("silah", .34, .42, .6)
	for a in s.kisiler:
		if not a.has("urk") or a.urk[0] > s._zaman: continue
		var f: Vector2 = a.p - a.urk[2]
		a.can -= a.urk[1]
		a.it = maxf(a.it, 1.6)
		a.bek = maxf(a.get("bek", 0.0), 4.0)
		a.itme = (a.itme + f.normalized() * .9).limit_length(1.6)
		a.kork = s._zaman + randf_range(2.4, 3.8)
		a.kork_p = a.urk[2]
		a.kork_u = .5 if randf() < .3 else randf_range(1.6, 2.8)      # kimi yere çöker, kimi kaçar
		a.erase("urk")
		a.dingin = s._zaman + DUR * ETKI[mini(sayi - 1, ETKI.size() - 1)]
		a.es = null
	for x in s.herkes(): if x[0].has("hav") and s._zaman - x[0].hav > SURE: x[0].erase("hav")
	if s.duzen.kip() == "gir" and bekle <= 0:
		var es := 0
		for a in s.kisiler: if a.get("es") != null: es += 1
		var ic := 0
		for x in s.herkes(): if x[0].hd < 2.6: ic += 1
		inat = inat + dt if es >= 4 and ic >= 2 else maxf(0, inat - dt)
	if saldiri == null: return
	if s.bicak.aktif() or s.kisiler.is_empty():
		saldiri = null
		return
	_sal_sn -= dt
	if _sal_sn > 0: return
	# Emir gelmedi: saldırıya uğrayan ya da yanındaki kendisi ateş eder.
	var u: Dictionary = saldiri[0]
	var y: Array = s.herkes().filter(func(x): return _uygun(x) and x[0].p.distance_to(u.p) < 8)
	y.sort_custom(func(a, b): return a[0].p.distance_squared_to(u.p) < b[0].p.distance_squared_to(u.p))
	if y.is_empty(): saldiri = null
	else: _at(y.slice(0, 1))

func yazi() -> String: return "Havaya · %d" % ceili(bekle) if bekle > 0 else "Havaya ateş"
func kapat() -> void:
	saldiri = null
	_atis.clear()
	for x in s.herkes(): x[0].erase("hav")
