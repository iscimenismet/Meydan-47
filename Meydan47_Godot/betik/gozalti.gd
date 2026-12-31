class_name Gozalti
extends RefCounted
## Kavga ve önlemde ekip kalabalığın içinden çıkmaz: görevli yanındakini bastırıp kelepçeler, diz çöktürür, sıradakine geçer.
## Alınanlar olay yatışınca araca götürülür. Sokak, savunma ve operasyonda ekip kalabalığa ikişerli kapma timi sokar, hedefi kelepçeler, araca götürüp bindirir.
## Timdeki görevliler hattan eksilir; kalabalığın içine girmek darbe riski taşır.

const ALIR := ["shield", "rapid", "crisis", "jasayis", "police", "warden", "gendarme", "yunus", "traffic", "soldier", "komando", "special", "joh", "joak", "k9", "civil", "responder"]
const SIGA := {4: 24, 11: 16, 13: 12, 29: 4, 6: 8, 0: 3, 8: 3, 22: 3, 32: 3, 28: 3, 36: 3, 2: 6, 9: 4, 12: 5, 15: 6, 16: 8, 33: 8, 34: 5, 41: 6, 10: 4}
const KOSU := 5.3
const MENZIL := 15.0
const DIP := 5.0            # içerideyken görevli bundan uzaktakine gitmez
const BASTIR := .13         # saniyede kırılan direnç payı; beşte ikinin altına inen kelepçelenir
const BOGUS := 2.0          # en kısa boğuşma

var s                       # Saha
var say := 0                # araca bindirilen
var alinan := 0             # kelepçelenen
var _tik := 0.0
var hep := false            # tek düğme: ekipler hepsini alır, sonradan gelen de katılır

func _init(saha) -> void: s = saha

func olur() -> bool: return s.tur in ["fight", "guard", "street", "op", "savun"]
## Kavgada yeni emir verilince gözaltı biter; sessizce kapanır.
func kapa() -> void:
	hep = false
	for e in s.ekipler:
		e.goz = false
		for u in e.u: birak(u, e)
func ic() -> bool: return s.duzen.kip() == "gir"
## Alınacak biri var mı: önlem görevinde kalabalık gelene kadar düğme çıkmaz.
func kalabalik() -> bool: return s.kisiler.any(func(a): return a.git == 0)
func uygun(e) -> bool: return e != null and olur() and e.tip in ALIR

func emir(e: Dictionary) -> void:
	if not uygun(e): return s.soyle("Bu ekip gözaltı yapmaz.")
	e.goz = not e.get("goz", false)
	if e.goz:
		e.izin = true
		if e.mod == "bekle": e.mod = ""
		s.baslat()
		if s.satir != null and s.satir.yontem in ["", "wait"]: s.satir.yontem = "calm"
		s.soyle("%s ekibi gözaltına giriyor. Alınanlar %s götürülecek." % [s.harf(e), "otobüse" if s.araclar.any(func(a): return a.tip in [4, 11] and a.indi) else "araca"], 4)
		Ses.telsiz()
	else:
		for u in e.u: birak(u, e)
		s.soyle("%s ekibi gözaltıyı durdurdu." % s.harf(e))

## Tek düğme: bütün çevik ve polis ekipleri gözaltına başlar, yeniden basınca durur.
func hepsi() -> void:
	if hep:
		hep = false
		for e in s.ekipler:
			if not e.get("goz", false): continue
			e.goz = false
			for u in e.u: birak(u, e)
		return s.soyle("Gözaltı durdu. Alınanlar araca götürülüyor.", 4)
	if not s.ekipler.any(func(e): return uygun(e) and not s.saglam(e).is_empty()): return s.soyle("Sahada gözaltı yapabilecek ekip yok. Çevik ya da polis çağır.", 4)
	hep = true
	if s.satir != null and s.satir.yontem in ["", "wait"]: s.emir("calm")
	s.baslat()
	_katil()
	Ses.telsiz()
	s.soyle(("Gözaltı başladı. Ekipler yanındakini alıyor, olay yatışınca %s götürecek." if s.duzen.kip() != "" else "Gözaltı başladı. Ekipler alıp %s götürecek.") % ("otobüse" if s.araclar.any(func(a): return a.tip in [4, 11]) else "araca"), 4)

func _katil() -> void:
	for e in s.ekipler:
		if e.get("goz", false) or not uygun(e): continue
		e.goz = true
		e.izin = true
		if e.mod == "bekle": e.mod = ""

func birak(u: Dictionary, e: Dictionary) -> void:
	if u.get("kap") == null: return
	u.kap.erase("kapan")
	u.kap = null
	u.yol = s.duzen.donus(u, e)

func adim(dt: float) -> void:
	_tik -= dt
	var yenile := _tik <= 0
	if yenile: _tik = .25
	for e in s.ekipler:
		for u in e.u:
			var a = u.get("kap")
			if a == null: continue
			u.kap_sn += dt
			if u.yere or a.can <= 0 or a.git != 0 or u.kap_sn > 9 or not a in s.kisiler:
				birak(u, e)
				if u.yere: u.yol = []
				continue
			if u.p.distance_to(a.p) < 1.25 and not u.get("yardim", false):
				u.bog = u.get("bog", 0.0) + dt
				if ic() and (a.can > a.top * .4 or u.bog < BOGUS):      # direnen önce bastırılır
					a.can = maxf(a.top * .1, a.can - a.top * BASTIR * dt)
					u.yon = s._yone(a.p - u.p)
				else: _yakala(u, e, a)
			elif yenile: u.yol = yol(u.p, a.p + (u.p - a.p).normalized() * (.6 if not u.get("yardim", false) else 1.1))
	if not yenile or not olur() or s.asama == "yol": return
	if hep: _katil()
	_sahipsiz()
	for e in s.ekipler:
		if e.get("goz", false): _hedef_ver(e)

func _hedef_ver(e: Dictionary) -> void:
	if e.degis > 0: return
	var g: Array = s.saglam(e)
	var bos := g.filter(func(u): return u.tutsak == null and u.gorev == null and u.get("kap") == null and u.salla <= 0 and not u.has("nam"))
	# Ekibin üçte biri hattı tutar.
	var hak := maxi(1, g.size() * 2 / 3) - (g.size() - bos.size())
	if ic(): hak = bos.size()
	if hak <= 0: return
	var var_ := false
	while hak > 0 and not bos.is_empty():
		var h = _hedef(e, bos[0].p)
		if h == null: break
		var_ = true
		bos.sort_custom(func(x, y): return x.p.distance_squared_to(h.p) < y.p.distance_squared_to(h.p))
		h.kapan = true
		for i in mini(2 if g.size() > 3 else 1, bos.size()):
			var u: Dictionary = bos.pop_front()
			u.kap = h
			u.kap_sn = 0.0
			u.bog = 0.0
			u.yardim = i > 0
			u.yol = yol(u.p, h.p)
			hak -= 1
	if not var_ and g.all(func(u): return u.get("kap") == null and u.tutsak == null):
		e.goz_bos = e.get("goz_bos", 0.0) + .25
		if e.goz_bos > 3:
			e.goz_bos = 0.0
			if not hep and s.kisiler.is_empty(): e.goz = false
			elif s.sokak == null and e.is == null and not ic(): _yaklas(e)
	else: e.goz_bos = 0.0

## Menzilde kimse yoksa ekip en yakın kalabalığa kendisi yürür.
func _yaklas(e: Dictionary) -> void:
	var en = null
	for a in s.kisiler: if not a.silah and a.git == 0 and a.gecikme <= 0 and (en == null or a.p.distance_squared_to(e.p) < en.p.distance_squared_to(e.p)): en = a
	if en != null and en.p.distance_to(e.p) > MENZIL * .6: s._diz(e, s.yola_cek(en.p + (e.p - en.p).normalized() * 5.0))

## Kelepçeli kalıp başında kimse olmayanı en yakın boş görevli alır.
func _sahipsiz() -> void:
	for t in s.sahne:
		if t.get("tut", false) or t.ey != Modeller.KELEPCE: continue
		t.sn = maxf(t.sn, 20.0)
		if t.has("tks") and not s.kisiler.is_empty(): continue
		if s.kisiler.any(func(a): return a.p.distance_to(t.p) < 5.0): continue
		if not t.has("tks") and yersiz(): continue
		var en = null
		for e in s.ekipler:
			if not e.tip in ALIR or t.has("tks") and not s.giren(e) or s.duzen.mesgul(e): continue
			for u in e.u:
				if u.yere or u.tutsak != null or u.gorev != null or u.get("kap") != null or u.get("tasir") != null: continue
				var d: float = u.p.distance_to(t.p)
				if d < 28 and (en == null or d < en.p.distance_to(t.p)): en = u
		if en == null: continue
		if not t.get("kap", false):
			t.kap = true
			alinan += 1
		s._yanina(en, t, "gozalti")
		en.mud = .8
		en.yol = yol(en.p, en.yol[-1])

## Araç istemek oyuncunun işidir: yer kalmayınca düğme çıkar, istenmezse açıkta kalanlar olay sonunda bırakılır.
const ISTE := [[4, "Otobüs iste"], [11, "Midibüs iste"], [13, "Kamyon iste"], [0, "Araç iste"]]
func acikta() -> int:
	if alinan == 0 or s.satir == null or not olur(): return 0
	var n := 0
	for t in s.sahne: if not t.has("tks") and not t.has("arac") and not t.has("sedye") and (t.ey == Modeller.KELEPCE or t.get("kelepce", false)): n += 1
	# Yoldaki araç da sayılır.
	for a in s.araclar: if not a.hava and SIGA.has(a.tip): n -= maxi(0, SIGA[a.tip] - a.get("yolcu", 0) - a.get("gelen", 0))
	return maxi(0, n)
func yersiz() -> bool: return s.satir != null and olur() and arac(s.sef) == null
func istenen() -> Array:
	for x in ISTE: if Oyun.bos(x[0]) > 0: return x
	return []
func gerek() -> bool: return acikta() > 0 and not istenen().is_empty()
func iste() -> void:
	var x := istenen()
	if x.is_empty(): return
	s.destek_cagir(x[0])
	Ses.telsiz()
	s.soyle("%s yola çıktı. Bekleyenler onunla götürülecek." % Oyun.veri.arac[x[0]], 4)

func _hedef(e: Dictionary, p: Vector2):
	var en = null
	var puan := 999.0
	for a in s.kisiler:
		if a.silah or a.git != 0 or a.gecikme > 0 or a.has("kapan") or a.can <= 0: continue
		if s.sokak != null and s.sokak.siper(a) < .44: continue      # barikat hiç açılmadıysa arkasına geçilmez
		var d: float = a.p.distance_to(p)
		if d > (DIP if ic() else MENZIL + 6 if a.has("elebasi") else MENZIL): continue
		d -= 12.0 if a.has("elebasi") else (3.0 if a.has("otur") else 0.0)
		if d < puan:
			puan = d
			en = a
	return en

func _yakala(u: Dictionary, e: Dictionary, a: Dictionary) -> void:
	var cevre: int = s.kisiler.filter(func(x): return not is_same(x, a) and not x.has("otur") and x.p.distance_to(a.p) < 2.8).size()
	s.kisiler.erase(a)
	s.cozulen += 1
	alinan += 1
	for o in e.u:
		if o.get("yardim", false) and is_same(o.get("kap"), a):
			o.kap = null
			o.yol = s.duzen.donus(o, e)
	u.kap = null
	var t := {"p": a.p, "yon": a.yon, "no": a.no, "ey": Modeller.KELEPCE, "yol": [], "hiz": 2.6, "sn": 120.0, "silah": false, "tut": false, "gor": s._gor(a), "kap": true}
	t._v = a.get("_v")
	s._yanina(u, t, "gozalti")
	u.mud = 1.5
	s.sahne.append(t)
	Ses.gurultu("cop", .12, .3, .3)
	if s.gerginlik >= 0: s.gerginlik = clampf(s.gerginlik + (-13.0 if a.has("elebasi") else (.3 if a.has("otur") else .9)), 0, 100)
	if a.has("elebasi"):
		s.elebasi_al += 1
		for x in s.kisiler: if x.p.distance_to(a.p) < 12: x.can -= x.top * .22
		s.soyle("Elebaşı gözaltında. Kalabalık başsız kaldı.", 4)
		Ses.telsiz()
	# Kalabalığın ortasına giren görevli darbe alabilir.
	if cevre >= 3 and randf() < .1 + .03 * mini(cevre, 8): s._vur(u, e, 20)

## Sokak görevinde yol barikatın açılan bölümünden geçer.
func yol(a: Vector2, b: Vector2) -> Array:
	if s.sokak == null: return s.yol(a, b)
	for br in s.sokak.barikatlar:
		if br.kirik or (a.y - br.p.y) * (b.y - br.p.y) > 0: continue
		var en := 0
		for i in 3: if br.bol[i] <= 0 and (br.bol[en] > 0 or absf((i - 1) * 3.7 - a.x) < absf((en - 1) * 3.7 - a.x)): en = i
		var x := (en - 1) * 3.7
		var yon := signf(b.y - a.y)
		return [Vector2(x, br.p.y - yon * 1.9), Vector2(x, br.p.y + yon * 1.9), b]
	return [b]

## En uygun araç: önce boş yeri olan otobüs, yoksa en yakın araç.
func arac(p: Vector2):
	var en = null
	var puan := 9999.0
	for a in s.araclar:
		if a.hava or not a.indi or not SIGA.has(a.tip) or a.get("yolcu", 0) + a.get("gelen", 0) >= SIGA[a.tip]: continue
		var d: float = a.p.distance_to(p) - (16.0 if a.tip in [4, 11] else 0.0)
		if d < puan:
			puan = d
			en = a
	return en

func kapi(a: Dictionary) -> Vector2:
	var o: Vector2 = s._olcu(a.tip)
	var c := cos(a.ha)
	var n := sin(a.ha)
	var yan := 1.0 if s.sokak == null or a.p.x < 0 else -1.0
	return a.p + Vector2(c, -n) * yan * (o.x * .5 + .75) - Vector2(n, c) * o.y * (.3 if a.tip in [4, 11, 13] else .05)

## Kelepçeli kişi yola çıkarken çağrılır. Araç yoksa yanlış döner.
func gotur(t: Dictionary) -> bool:
	var a = arac(t.p)
	if a == null: return false
	a.gelen = a.get("gelen", 0) + 1
	t.arac = a
	t.yol = _araca(t)
	t.ey = Modeller.YURU
	t.kelepce = true
	t.sn = 60.0
	t.hiz = 3.6
	return true

func _araca(t: Dictionary) -> Array:
	var k := kapi(t.arac)
	if s.sokak != null: return yol(t.p, k)
	return s.yol(t.p, k)

## Araca varınca basamağı çıkıp içeri girer. Doğru dönerse kişi sahneden kalkar.
func bin(t: Dictionary, dt: float) -> bool:
	var a: Dictionary = t.arac
	if not t.has("bin"):
		if t.p.distance_to(kapi(a)) > 1.6:
			t.yol = _araca(t)
			return false
		t.bin = 0.0
	t.bin += dt / .9
	t.p = t.p.move_toward(a.p, dt * .8)
	t.y = .5 * minf(1, t.bin * 1.6)
	if t.bin < 1: return false
	a.gelen = maxi(0, a.get("gelen", 1) - 1)
	a.yolcu = a.get("yolcu", 0) + 1
	say += 1
	Ses.gurultu("cop", .1, .16, .22)
	if a.yolcu == SIGA[a.tip]: s.soyle("%s doldu. Yeni alınanlar başka araca götürülecek." % Oyun.veri.arac[a.tip])
	return true

func vazgec(t: Dictionary) -> void:
	if t.has("arac") and not t.has("bin"): t.arac.gelen = maxi(0, t.arac.get("gelen", 1) - 1)

## Götüren görevli düşerse kelepçeli olduğu yerde diz çöker, başkası devralır.
func yerinde(t: Dictionary) -> void:
	if not t.get("kelepce", false) or t.has("bin") or t.sn <= 0: return
	vazgec(t)
	t.erase("arac")
	t.kelepce = false
	t.ey = Modeller.KELEPCE
	t.yol = []
	t.sn = 120.0
