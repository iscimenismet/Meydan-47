class_name Taktik
extends RefCounted
## Silahlı olay taktiği. Özel birim kalkanlı önde tek sıra ilerler; istenirse zırhlının yanında, siperinde gider.
## şüphelilere sokulmaz: 13-20 metreden, aracın ya da beton siperin arkasından çatışır.
## Şüpheliler siper arkasında saklanır, kalkıp ateş eder, siperden sipere koşar.
## Polis ve jandarma yalnız dış çemberi tutar; özel birim yoksa çatışmaya onlar girer.

const MENZIL := 25.0
const HASAR := 60.0             # şüphelinin isabetli atışı
const ARA := 1.4                # şüphelinin atış aralığı
const KALKAN := .78             # şüphelinin kalkanlıya ateş etme payı: sıkı kolda arkadakileri kalkan örter
const VURUS := 2.3              # timin isabetli atışı
const HIZ := 2.2                # zırhlının siper hızı
const SIPER := [0, 2, 9, 12, 15, 16, 17, 32, 33, 34, 41]      # timin yanında yürüyebileceği araçlar
const KORDON := [Vector2(-32, 5), Vector2(32, 5), Vector2(0, -33)]
const GERI := [Vector2(-9, 20.5), Vector2(9, 20.5), Vector2(-15, 21), Vector2(15, 21)]
const KAY := [5.6, -5.6, 12.6, -12.6, 0.0]

var s                           # Saha
var faz := "dizil"              # dizil, ilerle, ates, geri, temiz
var _sn := 0.0
var _tik := 0.0

func _init(saha) -> void: s = saha

static var tek_sira := true     # tim araçtan bağımsız, tek sıra yürür. Seçim sonraki göreve de geçer.

## Tek sıra ile araç siperi arasında geçiş; tim o an nerede ise oradan sürer.
func yuruyus() -> void:
	tek_sira = not tek_sira
	for e in s.ekipler:
		e.yp = e.p
		e.erase("elle")
	if faz == "ates": _faz("ilerle")
	s.soyle("Tim tek sıra ilerliyor, araç geride kalır." if tek_sira else "Tim aracın siperinde ilerliyor.", 4)

const CAGRI := 10.0
var _cagri := -99.0
## Teslim çağrısı: megafonla seslenilir, şüphelilerin bir kısmı silahını bırakır.
func cagri() -> void:
	if not faz in ["ilerle", "ates"] or s._zaman - _cagri < CAGRI or s.kisiler.is_empty() or timler().is_empty(): return
	_cagri = s._zaman
	var e: Dictionary = timler()[0]
	s.seslen(s.saglam(e)[0].p, "TESLİM OL, ETRAFIN SARILI!", 2.4)
	Ses.uyari(e.tip in ["joh", "joak", "gendarme"])
	_birakan(.07)

func merkez() -> Vector2: return s.noktalar[s.asama_no].p
func timler() -> Array: return s.ekipler.filter(func(e): return s.giren(e) and not s.saglam(e).is_empty())
func izinli() -> bool: return not s.satir.yontem in ["", "wait"]

## Olay noktalarındaki siper eşyaları.
func esya() -> void:
	var b := Modeller.Kurucu.new()
	b.izle = true
	var no := {}
	for n in s.noktalar: no[n.p] = 1
	for p in no: OpYeri.siperler(b, s.mekan, p)
	s._dekor(b.bitir(), Vector2.ZERO, 0)
	s.engel.izler("Siper", b.iz)

# --- Çember ------------------------------------------------------------------

func kordon_kur() -> void:
	for i in 3:
		var e: Dictionary = s._ekip_kur("gendarme" if s.q.district == 2 else "police", 3, KORDON[i])
		e.cevre = true
		e.kor = i
		var bas: Vector2 = KORDON[i] + (Vector2(0, 11) if i < 2 else Vector2(0, -11))
		for u in e.u: u.p = bas + Vector2(u.no - 1, 0)
	s.secili = -1

func tutulan() -> int:
	return range(3).filter(func(i): return s.ekipler.any(func(e): return e.get("kor", -1) == i and s.saglam(e).any(func(u): return u.p.distance_to(KORDON[i]) < 4.0))).size()

# --- Kol düzeni --------------------------------------------------------------

const SIK := .74                # koldaki iki kişinin arası

## Tek sıra kol: kalkanlı önde, arkası omuz omuza. Namlular önündekinin yanından çıksın diye hafif şaşırtmalı.
static func sira(j: int) -> Vector2: return Vector2(0 if j == 0 else (.17 if j % 2 else -.1), j * SIK)

## Aracın yanındaki kol yeri. Kalkanlı burun hizasında, gerisi yan gövdeye yaslı; sekizden çok kişi ikili sıra olur.
static func kol(p: Vector2, ha: float, boy: float, en: float, yan: float, j: int, n: int) -> Vector2:
	var f := Vector2(-sin(ha), -cos(ha))
	var r := Vector2(cos(ha), -sin(ha)) * yan
	var iki := n > 8
	var k := (j + 1) / 2 if iki else j
	var o := sira(k)
	return p + f * (boy * .5 + .55 - o.y) + r * (en * .5 + .8 + o.x + (.75 if iki and j > 0 and j % 2 == 0 else 0.0))

## Ateş yeri: kalkanlı burnun köşesinde, üç kişi arkasında kol hâlinde şüpheliye dönük; ikisi arka köşede, gerisi yedekte.
static func siper(p: Vector2, ha: float, boy: float, en: float, yan: float, j: int) -> Vector2:
	var f := Vector2(-sin(ha), -cos(ha))
	var r := Vector2(cos(ha), -sin(ha)) * yan
	if j < 4: return p + f * (boy * .5 + .6) + r * (en * .5 + .2) + Vector2([0.0, .3, -.1, .32][j], j * SIK)
	if j < 6: return p - f * (boy * .5 + .75) + r * (.2 + (j - 4) * 1.0)
	return p + f * (((j - 6) % 3) * .9 - 1.4) + r * (en * .5 + .85 + ((j - 6) / 3) * .8)

## Araçsız tim: tek sıra ilerler; ateşte beton siperin arkasında iki kola ayrılır.
static func yaya(p: Vector2, j: int, ates: bool) -> Vector2:
	if not ates: return p + sira(j)
	return p + Vector2(-.65 if j < 4 else .65, .1) + sira(j % 4) + Vector2(1.3 * (j / 8), 0)

func _arac(e: Dictionary):
	if tek_sira: return null
	var a = e.get("kaynak")
	return null if a == null or a.hava or not a.tip in SIPER else a

## Ateş hattındaki yerler. Kenar noktada ekipler içe doğru açılır.
func _hat() -> Array:
	var m := merkez()
	if absf(m.x) < 8: return KAY.map(func(x): return m.x + x)
	return [5.0, -3.6, -12.0, -20.4, -28.8].map(func(x): return clampf(m.x + x * signf(m.x), -23.4, 23.4))

## Yerler soldan sağa, timlerin o anki sırasına göre verilir; araçlar birbirinin önünü kesmez.
func _dagit() -> void:
	var l: Array = s.ekipler.filter(func(e): return s.giren(e))
	var yeni := l.filter(func(e): return not e.has("hat"))
	if yeni.is_empty(): return
	var h := _hat()
	if faz == "dizil":
		for e in l: e.erase("hat")
		yeni = l
	else:
		for e in l: if e.has("hat"): h.erase(e.hat)
	h = h.slice(0, yeni.size())
	h.sort()
	yeni.sort_custom(func(a, b): return a.kaynak.p.x < b.kaynak.p.x if _arac(a) != null and _arac(b) != null else a.p.x < b.p.x)
	for i in yeni.size(): yeni[i].hat = h[i] if i < h.size() else clampf(merkez().x, -20, 20)

## Timin hedef yeri ve varış açısı. Araç şüphelilere yan döner, gövdesi siper olur.
func _yer_ver(e: Dictionary) -> void:
	var m := merkez()
	var a = _arac(e)
	e.hx = e.get("elle", Vector2(e.hat, m.y + (15.4 if a != null else 13.8)))
	if a == null: return
	if not a.has("kh"):
		a.kh = a.p
		a.park0 = a.p
	var yn: Vector2 = e.hx - a.p
	var ka: float = s._yone(yn) if yn.length() > 1.5 else a.ha
	if not a.has("ka") or yn.length() > 4: a.ka = clampf(ka, -.9, .9) if absf(ka) > .55 else .62 * signf(ka if absf(ka) > .08 else e.hx.x - m.x + .01)
	if absf(e.hx.x) > 15: a.ka = absf(a.ka) * signf(e.hx.x)      # kenarda burun içe bakar, çite girmez
	e.yan = -signf(a.ka)      # şüpheliler hep kuzeyde, tim aracın güney yanında

func asama_basla() -> void:
	for e in s.ekipler:
		e.erase("elle")
		e.erase("hat")
	for t in s.sahne: if t.has("tks"): t.sn = maxf(t.sn, 200.0)
	_faz("ilerle" if faz != "dizil" and izinli() else "dizil")

func _faz(f: String) -> void:
	faz = f
	_sn = 0.0
	if f == "ates": _ihtar()
	s._sarili = f in ["ilerle", "ates", "temiz"]
	for e in s.ekipler: e.varis = false

## Oyuncu haritaya dokununca tim aracıyla oraya kayar; şüpheliye 11 metreden fazla yaklaşmaz.
func yonlendir(e: Dictionary, p: Vector2) -> void:
	var m := merkez()
	p = Vector2(clampf(p.x, -23.0, 23.0), clampf(p.y, m.y + 11.0, 20.0))
	e.elle = p
	e.varis = false
	if faz == "ates": _faz("ilerle")
	s.soyle("%s yer değiştiriyor." % s.harf(e))

# --- Akış --------------------------------------------------------------------

## Her karede: araçlar yürür, kişiler yerini izler.
func adim(dt: float) -> void:
	for e in s.ekipler:
		if not s.giren(e): continue
		var a = _arac(e)
		if a != null and a.has("ka"): _arac_yurut(a, e, dt)
		if e.has("hx"): _tim(e, dt)
	_tik -= dt
	if _tik > 0: return
	_tik = .2
	_akis(.2)
	_dagit()
	var g := 0
	for e in s.ekipler:
		if e.get("cevre", false): _yolla(e.u, func(j): return KORDON[e.kor] + (Vector2(0, (j - 1) * 1.3) if e.kor < 2 else Vector2((j - 1) * 1.3, 0)))
		elif s.giren(e):
			_yer_ver(e)
		elif not e.tip in ["medic", "fire", "rescue"]:
			var gp: Vector2 = GERI[g % 4]
			_yolla(e.u, func(j): return gp + Vector2((j % 4 - 1.5) * 1.05, (j / 4) * 1.1))
			g += 1

func _akis(dt: float) -> void:
	var t := timler()
	if t.is_empty(): return
	_sn += dt
	if not izinli():
		if faz != "dizil": 
			_faz("dizil")
			for e in t:
				var a = _arac(e)
				if a != null and a.has("park0"): a.geri = true
		return
	match faz:
		"dizil":
			var hazir: bool = t.all(func(e): return s.saglam(e).all(func(u): return u.yol.is_empty() and not u.get("ic", false) and u.p.distance_to(u.get("izle", u.p)) < .7))
			if _sn > 2.5 and (tutulan() == 3 and hazir or _sn > 11):
				_faz("ilerle")
				s.soyle("Çember kapandı. Kalkanlı önde, tim %s ilerliyor." % ("tek sıra" if tek_sira else "aracın siperinde"), 4)
				Ses.telsiz()
		"ilerle":
			var var_: bool = t.all(func(e): return e.get("varis", false))
			if var_ or _sn > 20:
				_faz("ates")
				s.soyle("Tim siperde. Önce uyarı, uymazlarsa ateş." if s.satir.yontem == "gun" else "Tim siperde. Teslim çağrısı yapılıyor.", 3.5)
	if s.kisiler.is_empty() and faz == "ates": _faz("temiz")

func _arac_yurut(a: Dictionary, e: Dictionary, dt: float) -> void:
	var geri: bool = faz == "dizil" and a.get("geri", false)
	var hd: Vector2 = a.p
	if faz in ["ilerle", "ates"]:
		hd = e.hx
		a.erase("geri")
	elif geri: hd = Vector2(e.hx.x + signf(e.hx.x - merkez().x + .01) * 1.5, minf(e.hx.y + 9.0, 19.0))
	var f: Vector2 = hd - a.p
	var d: float = f.length()
	if d < .12:
		if faz == "ilerle": e.varis = true
		a.khz = 0.0
		return
	# Tim geride kaldıkça araç yavaşlar; birden durup kalkmaz.
	var l: Array = s.saglam(e).filter(func(u): return u.tutsak == null and u.gorev == null)
	var geride := 0.0
	for u in l: geride = maxf(geride, u.p.distance_to(u.get("izle", u.p)))
	var uy := 1.0 if geri else clampf(1.0 - (geride - 1.4) / 2.6, 0.0, 1.0)
	a.khz = move_toward(a.get("khz", 0.0), minf(HIZ, .5 + d * 1.1) * uy, dt * 1.6)
	var yp: Vector2 = a.p + f / d * minf(d, a.khz * dt)
	# Önünde araç varsa yanından dolanır; sıkışırsa beş saniye sonra yine de geçer.
	var iz_: PackedVector2Array = s._iz(yp, a.ha, s._olcu(a.tip), .25)
	for o in s.araclar:
		if is_same(o, a) or o.hava or not o.indi: continue
		var oy: PackedVector2Array = s._iz(o.p, o.ha, s._olcu(o.tip), .15)
		if not Geometry2D.intersect_polygons(iz_, oy).is_empty() and (o.p - a.p).dot(f) > 0:
			a.tikali = a.get("tikali", 0.0) + dt
			if a.tikali > 5.0: continue
			var kac: Vector2 = f.normalized().orthogonal()
			if kac.dot(a.p - o.p) < 0: kac = -kac
			var yy: Vector2 = a.p + kac * HIZ * .6 * dt
			if absf(yy.x) < 23.5 and Geometry2D.intersect_polygons(s._iz(yy, a.ha, s._olcu(a.tip), .25), oy).is_empty():
				a.p = yy
				a.hp = yy
			return
	if a.get("tikali", 0.0) > 0: a.tikali = maxf(0, a.tikali - dt * .3)
	a.p = yp
	a.hp = a.p
	var yon: float = a.ha if geri else (a.ka if d < 3.0 or absf(wrapf(s._yone(f) - a.ka, -PI, PI)) < .3 else s._yone(f))
	a.ha = rotate_toward(a.ha, yon, a.khz / HIZ * dt * .75)

func _tim(e: Dictionary, dt: float) -> void:
	var a = _arac(e)
	var l: Array = e.u.filter(func(u): return not u.yere and u.tutsak == null and u.gorev == null and u.get("kap") == null)
	var ates := faz in ["ates", "temiz"]
	var n := l.size()
	if a != null:
		if is_instance_valid(e.get("panel")):
			e.panel.queue_free()
			e.panel = null
		var o: Vector2 = s._olcu(a.tip)
		e.p = kol(a.p, a.ha, o.y, o.x, e.yan, 0, n)
		_izlet(l, a.ha, func(j): return siper(a.p, a.ha, o.y, o.x, e.yan, j) if ates else kol(a.p, a.ha, o.y, o.x, e.yan, j, n))
	else:
		if not e.has("yp"): e.yp = e.p
		var hd: Vector2 = e.hx if faz in ["ilerle", "ates", "temiz"] else Vector2(e.hx.x, e.hx.y + 8.5)
		e.yp = e.yp.move_toward(hd, HIZ * dt)
		e.p = e.yp
		if faz == "ilerle" and e.yp.distance_to(hd) < .3: e.varis = true
		_izlet(l, 0.0, func(j): return yaya(e.yp, j, ates))
		# Araçsız tim siperini kendi taşır.
		if ates and not is_instance_valid(e.get("panel")):
			e.panel = s._dekor(Modeller.celik_panel(), e.yp + Vector2(0, -1.0), 0)
		elif not ates and is_instance_valid(e.get("panel")):
			e.panel.queue_free()
			e.panel = null
	for j in l.size():
		l[j].sira = j
		l[j].diz = ates and j in [4, 6, 7]

## Kol yürürken herkes aracın yanındaki yerini kesintisiz izler, namlu ileride.
func _izlet(l: Array, yon: float, yer: Callable) -> void:
	for j in l.size(): if not l[j].get("ic", false): s.izlet(l[j], yer.call(j), yon)

func _yolla(l: Array, yer: Callable) -> void:
	for j in l.size():
		var u: Dictionary = l[j]
		if u.yere or u.tutsak != null or u.gorev != null or u.get("kap") != null: continue
		var h: Vector2 = yer.call(j)
		var d: float = u.p.distance_to(h)
		if d < .3: continue
		if not u.yol.is_empty() and u.yol[-1].distance_to(h) < .25: continue
		u.yol = [h] if d < 4.0 else s.yol(u.p, h)

# --- Uyarı ve flaş ------------------------------------------------------------

const UYAR := 2.6               # çatışmadan önce sesli uyarı süresi
var _uy := 0.0                  # uyarının bittiği an
var _uy_as := -1                # uyarının yapıldığı aşama
var flas := 0
var _uy_bit := -1

## Mevziye varınca önce uyarı yapılır. Ortada sivil varsa ateşten önce flaş atılır.
func _ihtar() -> void:
	if _uy_as == s.asama_no or s.kisiler.is_empty(): return
	_uy_as = s.asama_no
	_uy = s._zaman + UYAR
	var t := timler()
	if t.is_empty(): return
	var u: Dictionary = s.saglam(t[0])[0]
	s.seslen(u.p, "SİLAHINI BIRAK, TESLİM OL!", 2.2)
	Ses.uyari(t[0].tip in ["joh", "joak", "gendarme"])
	flas = 1 if s.isaretler.any(func(x): return not x.tamam) and t.any(func(e): return e.tip in ["special", "joh", "joak"]) else 0

func _flas_at() -> void:
	flas = 0
	for e in timler():
		if not e.tip in ["special", "joh", "joak"]: continue
		var l: Array = s.saglam(e).filter(func(u): return u.tutsak == null)
		if l.is_empty(): continue
		var u: Dictionary = l[mini(1, l.size() - 1)]
		u.at = 0.0
		u.atis = "ses"
		s._efekt.append({"tur": "flas", "p": u.p, "h": merkez() + Vector2(0, -.6), "t": -.3, "sn": .95})
		s.seslen(u.p, "FLAŞ!", 1.0, Color("e08a12"))
		return Ses.flas_de()

func flas_patladi(p: Vector2) -> void:
	s.flas_patla(p)
	for a in s.kisiler:
		if a.p.distance_to(p) > 9.0: continue
		a.kor = s._zaman + 2.4
		a.et = "ses"
		a.et_sn = 2.4
		a.kilit = 0
	_birakan(.12)

func _birakan(pay: float) -> void:
	for a in s.kisiler:
		if randf() > pay / Oyun.pay_zor(): continue
		a.can = 0.0
		s.teslim_say += 1
		s.seslen(a.p, "Teslim!", 1.6, Color("1d7a4c"))

## Tim ateş edebilir mi? Uyarı bitmeden yalnız ateş açılırsa karşılık verir.
func serbest() -> bool: return faz == "ates" and s._zaman > _uy or s.kisiler.any(func(a): return s._zaman - a.get("ates_an", -9.0) < 2.5)

# --- Çatışma -----------------------------------------------------------------

func _siper_sec(a: Dictionary) -> void:
	var bos := range(OpYeri.SIPER.size()).filter(func(i): return not s.kisiler.any(func(o): return not is_same(o, a) and o.get("sip", -1) == i))
	if bos.is_empty(): return
	a.sip = bos.pick_random()
	a.ev = merkez() + OpYeri.SIPER[a.sip] + Vector2(randf_range(-.4, .4), -1.05)
	a.gel = true
	a.giz = false

const KULE_MENZIL := 32.0

func catis(dt: float, polis: Array) -> void:
	if s.tukendi(): return
	if s.satir.yontem == "calm" and faz == "ates": cagri()
	if faz == "ates" and _uy > 0 and s._zaman > _uy - .9 and flas > 0: _flas_at()
	if faz == "ates" and _uy > 0 and s._zaman > _uy and _uy_bit != s.asama_no:
		_uy_bit = s.asama_no
		_birakan(.06)
	var ic := polis.filter(func(x): return s.giren(x[1]) and not x[0].get("ic", false))
	var z: float = Oyun.pay_zor()
	var gun: bool = s.satir.yontem == "gun"
	var var_ := false
	for a in s.kisiler:
		var yakin := ic.filter(func(x): return x[0].p.distance_to(a.p) < MENZIL)
		if not yakin.is_empty() and not a.gel: a.yon = s._yone(yakin[0][0].p - a.p)
		if yakin.is_empty() or not faz in ["ilerle", "ates"]:
			a.giz = not a.gel
			continue
		var_ = true
		var ezik: bool = s._zaman - a.get("vurul", -9.0) < 1.2
		if faz == "ates":
			# Teslim çağrısı sabırla çözer; silahlı çatışmada asıl işi isabet görür.
			a.can -= dt * (.42 if gun else .95) * minf(1.25, .45 + yakin.size() * .1) * s.beceri() * z
		a.giz_sn = a.get("giz_sn", randf_range(.2, 1.6)) - dt
		if a.giz_sn <= 0 and not a.gel:
			a.giz = not a.get("giz", true)
			a.giz_sn = randf_range(.9, 1.8) * (1.5 if ezik else 1.0) if a.giz else randf_range(1.5, 2.8)
		a.tas = a.get("tas", randf_range(3.0, 7.0)) - dt * (1.6 if ezik else 1.0)
		if a.tas <= 0:
			a.tas = randf_range(4.0, 8.0) * z
			_siper_sec(a)
		a.bek -= dt
		if a.bek > 0 or a.get("giz", false) or a.get("kor", 0.0) > s._zaman: continue
		var v = null
		for x in yakin: if is_same(x[0], a.get("hd_u")): v = x
		if v == null:
			var on := yakin.filter(func(x): return s.oncu(x[1], x[0]))
			v = on.pick_random() if not on.is_empty() and randf() < KALKAN else yakin.pick_random()
			a.hd_u = v[0]
			a.kilit = 0
		a.kilit += 1
		var sans: float = (.46 if a.gel else .7) + minf(.2, a.kilit * .05)
		if faz == "ates" and not s.oncu(v[1], v[0]): sans -= .24 if v[0].get("sira", 0) < 6 else .5
		if v[0].hareket: sans -= .16
		var isabet := randf() < sans
		s._ates(a.p, v[0].p if isabet else v[0].p + Vector2.from_angle(randf() * TAU) * randf_range(.8, 1.5), true, 3 if a.no % 3 == 0 else 1)
		a.ates_an = s._zaman
		if isabet: s._vur(v[0], v[1], HASAR / z)
		a.bek = ARA * randf_range(.75, 1.25) * z * (1.0 if gun else 1.6)
	var izin := serbest()
	if var_ and izin: _kule_ates(dt, gun)
	s._rehin(dt, var_ and faz == "ates")
	if s.asama == "son" or s.kisiler.is_empty() or not izin: return
	for x in ic:
		var u: Dictionary = x[0]
		if u.get("sira", 0) > 5 or u.tutsak != null: continue
		var yolda: bool = faz != "ates"
		if yolda and (faz != "ilerle" or not gun or u.get("sira", 0) > 1): continue
		u.nis = u.get("nis", randf_range(.1, .9)) - dt
		if u.nis > 0: continue
		u.nis = randf_range(.8, 1.4) * (1.0 if gun else 2.2)
		var h = null
		for a in s.kisiler:
			var d: float = a.p.distance_to(u.p) + (6.0 if a.get("giz", false) else 0.0) + float((a.no + u.no) % 3)
			if a.p.distance_to(u.p) < MENZIL and (h == null or d < h[1]): h = [a, d]
		if h == null: continue
		var a: Dictionary = h[0]
		u.yon = s._yone(a.p - u.p)
		u.ates_an = s._zaman
		var n: int = s.otomatik(x[1], u)
		if a.get("giz", false):
			# Baskı ateşi: siper önünden toz kalkar, şüpheli kafasını kaldıramaz.
			var c: Vector2 = a.p + Vector2(randf_range(-.7, .7), 1.2)
			s._ates(u.p, c, false, n)
			s.efekt.toz(s.efekt.v3(c, .7), Vector3(0, .8, 1.0), 4, Color(.72, .68, .6, .5), .8)
			if randf() < .3: a.giz_sn += .35
			continue
		var isb: bool = randf() < (.4 if a.gel else .6) - (.2 if u.hareket else 0.0)
		s._ates(u.p, a.p if isb else a.p + Vector2(randf_range(-1.2, 1.2), randf_range(-.4, 1.2)), false, n)
		if isb:
			a.can -= VURUS * (1.0 if n > 1 else .6) * s.beceri()
			a.vurul = s._zaman

## Zırhlının kulesi ekibe destek verir: siperdekini bastırır, açıktakini vurur.
func _kule_ates(dt: float, gun: bool) -> void:
	for a in s.araclar:
		if not a.tip in Araclar.SILAHLI or not a.get("indi", false) or not a.yol.is_empty(): continue
		var h = null
		for x in s.kisiler:
			var d: float = x.p.distance_to(a.p) + (5.0 if x.get("giz", false) else 0.0)
			if x.can > 0 and x.p.distance_to(a.p) < KULE_MENZIL and (h == null or d < h[1]): h = [x, d]
		if h == null: continue
		var k: Dictionary = h[0]
		a.nisan = k.p
		a.bek -= dt
		if a.bek > 0 or not s.nisanda(a, k.p): continue
		a.bek = randf_range(1.9, 2.7) * (1.0 if gun else 2.0)
		if a.has("g"): a.g.tep = .5
		var giz: bool = k.get("giz", false)
		var isb := not giz and randf() < .42
		var c: Vector2 = k.p if isb else k.p + Vector2(randf_range(-.8, .8), 1.2)
		for i in 4: s._seri.append([s._zaman + i * .09, a.p, c + Vector2(randf_range(-.3, .3), randf_range(-.3, .3)), false, s.namlu(a)])
		Ses.gurultu("silah", .3, .45, .45)
		if isb:
			k.can -= VURUS * .8 * s.beceri()
			k.vurul = s._zaman
		else:
			s.efekt.toz(s.efekt.v3(c, .7), Vector3(0, .9, 1.0), 6, Color(.72, .68, .6, .55), 1.0)
			if giz: k.giz_sn += .5

func ipucu() -> String:
	if s.kisiler.is_empty() and s.yarali > 0 and s.ambulans == null: return "Yaralı görevli var. Olay ambulans gelmeden kapanmaz, ambulans çağır."
	if s.satir != null and s.satir.yontem == "wait": return s.kayip_yazi() + "Tim araca çekildi, toparlanıyor. Hazır olunca yeniden gir."
	match faz:
		"dizil": return "Tim %s diziliyor. Çember %d/3." % ["tek sıra" if tek_sira else "aracın yanında", tutulan()]
		"ilerle": return s.kayip_yazi() + ("Kalkanlı önde, tim tek sıra ilerliyor." if tek_sira else "Zırhlı siper olarak ilerliyor, tim yanında.")
		"ates": return s.kayip_yazi() + ("Tim siperden çatışıyor. Yere dokunursan yer değiştirir." if s.kayip()[0] == 0 else "Geri çekil, yaralılar toparlansın.")
	return "Şüpheliler teslim. Siviller çıkıyor."
