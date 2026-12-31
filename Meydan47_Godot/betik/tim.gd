class_name DagTim
extends RefCounted
## Dağ operasyonundaki komandoların ve karşılarındaki silahlıların davranış canlandırması.
## Her komandonun bir görevi (öncü, komutan, telsizci, ağır yük, sıhhiye, artçı) ve ona göre yürüyüşü, bakışı, tepkisi vardır.
## Ateş, hasar ve hareket kuralları Dag'da kalır; burası yalnız hangi pozun oynayacağını, başın nereye döneceğini
## ve adımın temposunu seçer. Dag'a başvuru saklanmaz (döngü olmasın), her çağrıda verilir.

enum { ONCU, KOMUTAN, TELSIZCI, AGIR, SIHHIYE, ARTCI }
const TEMPO := [1.04, 1.0, .98, .9, 1.0, .95]       # adım hızı: göreve göre
const ADIM := [1.0, .97, .93, .84, 1.03, .9]        # adım sıklığı: ağır yük uzun ve seyrek basar
const TEPKI := [.08, .2, .35, .5, .4, .28]          # düşmanı görünce irkilme gecikmesi (sn)
const GEC := [0.0, .25, .4, .55, .7, 1.1]           # yürüyüşe başlama gecikmesi (sn)
# Boştayken yapılan hareketler: [poz, süre]. Listeden rastgele seçilir.
const BOS := [
	[[Modeller.GOZLE, 3.4], [Modeller.GOZLE, 2.6], [Modeller.ISARET, 1.6]],
	[[Modeller.ISARET, 2.0], [Modeller.TELSIZ, 3.0], [Modeller.GOZLE, 2.4]],
	[[Modeller.TELSIZ, 4.0], [Modeller.TELSIZ, 2.6], [Modeller.ASKI, 2.0]],
	[[Modeller.ASKI, 2.4], [Modeller.ASKI, 1.8], [Modeller.SOLUK, 3.0]],
	[[Modeller.CANTA, 3.6], [Modeller.ASKI, 2.0], [Modeller.GOZLE, 2.4]],
	[[Modeller.GOZLE, 3.0], [Modeller.ASKI, 1.8]]]

var _cek: Array = []          # sinematik kamera: [{kim, uz, egim, don, sure}]
var _cek_bas := 0.0
var _gordu_kamp := false
var _indi := false
var _kalkti := false
var _girdi_kamp := false
var _bitti := false
var _ses_bek := 0.0
var _ruzgar_bek := 0.0
var _simdi := 0.0

## Helikopterden inen komandoya görevini verir.
func kaydet(u: Dictionary, no: int) -> void:
	u.rol = no % 6
	u.adim = ADIM[u.rol]
	u.tempo = TEMPO[u.rol]
	if u.rol == AGIR: u.ol = 1.05
	u.jest_bek = 3.0 + randf() * 4.0
	u.yorgun = 0.0
	u.eski_can = u.can

func _isaret(u: Dictionary) -> bool:
	var x: float = _simdi - u.get("isaret_an", -99.0)
	return x >= 0.0 and x < 2.0

func _ileri(yon: float) -> Vector2: return Vector2(-sin(yon), -cos(yon))

func _yakin(dag, p: Vector2) -> Array:
	var d = null
	var m := 1e9
	for o in dag.dusman:
		if o.can <= 0 or o.has("magara"): continue
		var x: float = p.distance_squared_to(o.p)
		if x < m:
			m = x
			d = o
	return [d, sqrt(m) if d != null else 1e9]

# --- Adım ---------------------------------------------------------------------

func adim(dag, dt: float) -> void:
	_simdi = dag.s._zaman
	var tim: Array = dag.korumalar()
	var yuruyen := 0
	for e in dag.s.ekipler:
		for u in e.u:
			if not u.has("rol"): continue
			if u.can < u.eski_can - .5:
				u.darbe_an = _simdi
				u.darbe_tur = randi() % 4
			u.eski_can = u.can
			if u.yere: continue
			if u.hareket: yuruyen += 1
			_komando(dag, u, tim, dt)
	for d in dag.dusman: _dusman_adim(dag, d)
	# İlk helikopterden inişi kapı tarafından yakından gösterir.
	if not _indi and not dag.heliler.is_empty() and dag.heliler[0].indirilen >= 1:
		_indi = true
		var p: Vector2 = dag.heliler[0].a.p
		_sinema([{"kim": p + Vector2(-4.0, .5), "uz": 17.0, "egim": .42, "don": -1.25, "sure": 2.4},
			{"kim": p + Vector2(-5.0, 1.0), "uz": 13.0, "egim": .36, "don": -.55, "sure": 2.0}])
	# İndiren helikopter havalanırken birkaçı arkasından bakar.
	if not _kalkti:
		for h in dag.heliler:
			if h.hal != "kalk" or dag.tahliye: continue
			_kalkti = true
			for u in tim:
				if u.rol in [ONCU, SIHHIYE, ARTCI]:
					u.heli_p = h.a.p
					u.heli_son = _simdi + 2.5 + randf()
	_kamp_bak(dag, tim)
	if not _bitti and dag.temiz():
		_bitti = true
		for u in tim: _jest(u, Modeller.ZAFER if u.rol in [ONCU, AGIR, ARTCI] else Modeller.SOLUK, 4.0 + randf() * 2.0, randf() * .8)
		dag.s.soyle("Kamp temiz. Tim soluklanıyor.", 3)
	# Rüzgâr uğultusu ve yürürken teçhizat şıkırtısı.
	_ruzgar_bek -= dt
	if _ruzgar_bek <= 0:
		_ruzgar_bek = randf_range(4.0, 7.0)
		Ses.gurultu("ruzgar", 2.4, .04, .1)
	_ses_bek -= dt
	if _ses_bek <= 0 and yuruyen > 0:
		_ses_bek = randf_range(.25, .7)
		Ses.gurultu("sikirti", .04, .85, minf(.09, .012 * yuruyen))

func _komando(dag, u: Dictionary, tim: Array, dt: float) -> void:
	var yk := _yakin(dag, u.p)
	var uz: float = yk[1]
	# İndikten sonra dizlerini kırıp doğrulur, sonra göreviyle sırasında yürür.
	if u.has("inis_yol"):
		if u.get("atla", 0.0) > 0: return
		u.inis = u.get("inis", 0.0) + dt
		if u.inis < .75 + GEC[u.rol]: return
		if u.yol.is_empty(): u.yol = u.inis_yol
		u.erase("inis_yol")
	# Yamaç, alçak engel ve taşlık zemin.
	var egim := 0.0
	var engel := 0.0
	var tasli := false
	if u.hareket:
		egim = (dag.yer_y(u.p + _ileri(u.yon) * 1.6) - dag.yer_y(u.p)) / 1.6
		for k in dag.engeller:
			if k[3] >= 1.3 or u.p.distance_squared_to(k[0]) > 9.0: continue
			tasli = true
			var y: Vector2 = (u.p - k[0]).rotated(k[1])
			if absf(y.x) < k[2].x and absf(y.y) < k[2].y: engel = maxf(engel, k[3])
	u.egim_ = egim
	u.tasli = tasli
	if engel > 0:
		if u.get("engel", 0.0) <= 0: u.engel_an = _simdi
	u.engel = engel
	u.tirman = move_toward(u.get("tirman", 0.0), engel * .45 if engel > 0 else 0.0, dt * 2.4)
	# Tempo: yokuşta yavaşlar, inişte açılır, kampa yaklaşırken temkinlidir, yaralı aksar.
	var t: float = TEMPO[u.rol]
	if egim > .04: t *= .84 if u.rol == AGIR else .9
	elif egim < -.04: t *= 1.04
	if uz < 55.0: t *= .84
	elif uz <= 75.0: t *= .82       # kamp yakınında koşu yürüyüşe döner
	if u.can < 40.0: t *= .72
	if _isaret(u): t = 0.0      # işaret verirken durur
	u.tempo = t
	# Yorgunluk: ağır yükü taşıyan daha çabuk tükenir.
	var yuk := 1.8 if u.rol == AGIR else 1.3 if u.rol == TELSIZCI else 1.0
	u.yorgun = clampf(u.yorgun + dt * (yuk * (.05 if egim > .04 else .018) if u.hareket else -.035), 0.0, 1.0)
	# Düşmanı ilk görüş: herkes kendi gecikmesiyle irkilir. Uzaklaşınca yeniden şaşırabilir.
	if uz < 38.0 and not u.has("tepki_an"):
		u.tepki_an = _simdi + TEPKI[u.rol] + randf() * .25
		u.erase("jest")
	elif uz > 62.0: u.erase("tepki_an")
	var tetik: bool = u.has("tepki_an") and _simdi >= u.tepki_an
	# Baş: tehdide, yoksa göreve göre çevreye döner. Gövde arkadan gelir.
	var bak := 0.0
	if tetik and yk[0] != null and uz < 45.0: bak = _aci(u, yk[0].p)
	elif _simdi < u.get("heli_son", 0.0): bak = _aci(u, u.heli_p)
	elif u.has("jest"): bak = 0.0
	else:
		var f: float = _simdi + u.no * 2.3 + u.rol * 1.7
		match u.rol:
			ONCU:
				bak = sin(f * .9) * .95
				if u.hareket and fposmod(f, 11.0) < 1.4: bak = 1.6     # dönüp ekibe bakar
			KOMUTAN, TELSIZCI, SIHHIYE:
				if fposmod(f, 7.0) < 2.0:
					var es = _es(u, tim)
					if es != null: bak = _aci(u, es.p)
				elif u.rol == KOMUTAN: bak = sin(f * .45) * .6
			AGIR:
				bak = sin(f * .35) * .35
			ARTCI:
				bak = (1.15 if sin(f * .5) > 0 else -1.15) if fposmod(f, 5.0) < 2.2 else sin(f * .7) * .4
	u.bak = 8 + clampi(roundi(clampf(bak, -1.12, 1.12) / .16), -7, 7)
	_bos_is(dag, u, uz)
	# Ayak izi tozu; taşlık yamaçta ara sıra küçük taş yuvarlanır.
	if u.hareket and randf() < dt * 1.3:
		var y: float = dag.yer_y(u.p)
		dag.s.efekt.toz(Vector3(u.p.x, y + .05, u.p.y), Vector3.ZERO, 1, Color(.74, .64, .48, .22), .7)
		if tasli and absf(egim) > .03 and randf() < .25:
			for i in 3: dag.s.efekt.at("duman", Vector3(u.p.x, y + .3, u.p.y), Vector3(randf_range(-1, 1), randf_range(.4, 1.2), randf_range(.5, 1.6)), randf_range(.5, .9), .16, .12, Color(.42, .37, .3, 1), 1, 9.0, .5, 0.0)

## Başın, gövdeye göre q'ya dönmesi için gereken açı.
func _aci(u: Dictionary, q: Vector2) -> float:
	var f: Vector2 = q - u.p
	var govde: float = u._v.yon if u.has("_v") else u.yon
	return wrapf(atan2(-f.x, -f.y) - govde, -PI, PI)

## Göz göze geleceği en yakın arkadaşı.
func _es(u: Dictionary, tim: Array):
	var en = null
	var m := 36.0
	for o in tim:
		if is_same(o, u): continue
		var x: float = u.p.distance_squared_to(o.p)
		if x < m:
			m = x
			en = o
	return en

func _jest(u: Dictionary, poz: int, sure: float, gecikme := 0.0) -> void:
	u.jest = poz
	u.jest_bas = _simdi + gecikme
	u.jest_son = _simdi + gecikme + sure
	u.jest_bek = u.jest_son + randf_range(2.0, 6.0)

## Duran komandonun kendi işleri: sıhhiye yaralıya gider, artçı arkaya döner, herkes görevine göre oyalanır.
func _bos_is(dag, u: Dictionary, uz: float) -> void:
	if u.hareket or not u.yol.is_empty() or u.has("sira_yol") or uz < 32.0:
		u.durdu_an = _simdi
		if u.get("jest", -1) != Modeller.ZAFER and (u.hareket or uz < 32.0): u.erase("jest")
		u.tedavi = false
		if u.hareket or uz < 32.0: return
	if u.rol == SIHHIYE and not dag.tahliye and dag.evre == "pusu":
		for e in dag.s.ekipler:
			for o in e.u:
				if not o.yere: continue
				var m: float = u.p.distance_to(o.p)
				if m < 1.9:
					u.tedavi = true
					u.yon = atan2(u.p.x - o.p.x, u.p.y - o.p.y)
					return
				if m < 14.0 and uz > 40.0 and u.yol.is_empty(): u.yol = dag._rota(u.p, o.p + (u.p - o.p).normalized() * 1.1)
	u.tedavi = false
	if not u.yol.is_empty(): return
	if u.has("jest"):
		if _simdi >= u.jest_son: u.erase("jest")
		return
	# Artçı durunca arkayı kollar.
	if u.rol == ARTCI and uz > 40.0 and _simdi - u.get("durdu_an", _simdi) > 1.2 and not dag.tahliye: u.yon = PI + sin(_simdi * .4) * .5
	if _simdi >= u.jest_bek:
		var x: Array = BOS[u.rol].pick_random()
		if u.yorgun > .5: x = [Modeller.SOLUK, 3.5]
		_jest(u, x[0], x[1])

# --- Poz seçimi ---------------------------------------------------------------

## saha.gd'nin figür çizimine verilen [poz, faz, eşya].
func eylem(dag, u: Dictionary) -> Array:
	var z: float = dag.s._zaman
	var f: float = z * 5.0 + u.no * 1.9
	if u.yere:
		u.bak = 0
		return [Modeller.YATIS, 0.0, ""]
	if u.has("tasir"): return [Modeller.TASI, f, ""]      # yaralıya omuz veriyor
	if u.get("atla", 0.0) > 0: return [Modeller.ATLA, 0.0, "tufek"]
	if u.has("inis_yol") and u.get("inis", 0.0) < .75: return [Modeller.ATLA, u.get("inis", 0.0) / .75, "tufek"]
	var x: float = z - u.get("irkil_an", -9.0)
	if x >= 0 and x < 1.1: return [Modeller.IRKIL, x / 1.1, "tufek"]
	x = z - u.get("darbe_an", -9.0)
	if x >= 0 and x < .7: return [Modeller.SARSIL, u.get("darbe_tur", 0) + x / .7, "tufek"]
	x = z - u.get("tepki_an", -9.0)
	if u.has("tepki_an") and x >= 0 and x < .55: return [Modeller.SASIR, x / .55, "tufek"]
	var yk := _yakin(dag, u.p)
	var uz: float = yk[1]
	if _isaret(u) and uz > 34.0: return [Modeller.ISARET, z - u.isaret_an, "tufek"]
	var ot: float = z - u.get("ates_an", -9.0)
	if not u.hareket and ot < .5: return [Modeller.DIZ_ATES if u.get("siper", false) or u.no % 2 else Modeller.ATES, ot, "tufek"]
	if u.hareket:
		var h: float = u._v.h if u.has("_v") else 0.0
		if u.get("engel", 0.0) >= 1.15: return [Modeller.TIRMAN, f * .8, "tufek"]
		if u.get("engel", 0.0) > .25: return [Modeller.ENGEL, clampf((z - u.get("engel_an", z)) / .6, 0.0, 1.0), "tufek"]
		if u.can < 40.0: return [Modeller.TOPALLA, 0.0, "tufek"]
		if uz < 34.0: return [Modeller.NISAN_YURU, 0.0, "tufek"]
		if h > 4.6: return [Modeller.YURU, 0.0, "tufek"]        # çizim bunu adıma bağlı depara çevirir
		if h > 3.8: return [Modeller.KOSAR, f, "tufek"]
		if uz < 55.0: return [Modeller.EGIL_YURU, 0.0, "tufek"]
		var egim: float = u.get("egim_", 0.0)
		if egim > .04: return [Modeller.YOKUS, 0.0, "tufek"]
		if egim < -.04: return [Modeller.INIS_YURU, 0.0, "tufek"]
		if u.get("tasli", false): return [Modeller.KAYA_YURU, 0.0, "tufek"]
		return [Modeller.DAG_YURU, 0.0, "tufek"]
	if u.get("tedavi", false): return [Modeller.TEDAVI, f, ""]
	if u.has("tepki_an") and uz < 45.0: return [Modeller.DIZ_NISAN if u.get("siper", false) or u.rol != AGIR else Modeller.NISAN, f, "tufek"]
	if u.has("jest") and z >= u.jest_bas and z < u.jest_son:
		var j: int = u.jest
		var faz: float = z - u.jest_bas if j == Modeller.ISARET else z * 2.0 + u.no
		return [j, faz, "tufek"]
	if u.yorgun > .55: return [Modeller.SOLUK, z * 3.0 + u.no, "tufek"]
	return [Modeller.TETIKTE if uz < 70.0 else Modeller.DUR, z * 1.5 + u.no * 1.3, "tufek"]

# --- Karşı taraf --------------------------------------------------------------

func _dusman_adim(dag, d: Dictionary) -> void:
	if d.can <= 0:
		d.bak = 0
		if not d.has("oldu"):
			d.oldu = true
			for o in dag.dusman:      # yanındaki vurulan irkilir
				if o.can > 0 and o.p.distance_to(d.p) < 9.0: o.irkil_an = _simdi + randf_range(.1, .4)
		return
	var en = null
	var m := 46.0 * 46.0
	for u in dag.korumalar():
		var x: float = u.p.distance_squared_to(d.p)
		if x < m:
			m = x
			en = u
	if en == null:
		d.bak = 8 + roundi(sin(_simdi * .6 + d.no) * 5.0)     # nöbette çevreyi kollar
		return
	if not d.has("tepki_an"): d.tepki_an = _simdi + randf_range(.1, .9)
	d.bak = 8 + clampi(roundi(_aci(d, en.p) / .16), -7, 7)

## Silahlının pozu: şaşırma ve irkilme Dag'ın seçtiği pozun önüne geçer.
func dusman_eylem(d: Dictionary, x: Array) -> Array:
	if d.can <= 0: return x
	var a: float = _simdi - d.get("irkil_an", -9.0)
	if a >= 0 and a < 1.0: return [Modeller.IRKIL, a, "tufek"]
	a = _simdi - d.get("tepki_an", -9.0)
	if d.has("tepki_an") and a >= 0 and a < .6: return [Modeller.SASIR, a / .6, "tufek"]
	return x

## Patlama: yakındakiler eğilir, dibindekiler dengesini kaybedip toparlar. Uzaktakine ses geç ulaşır.
func patlama(dag, p: Vector2) -> void:
	for u in dag.korumalar():
		var m: float = u.p.distance_to(p)
		if m < 4.5:
			u.darbe_an = _simdi + .05
			u.darbe_tur = 2 + randi() % 2
		elif m < 14.0: u.irkil_an = _simdi + m * .02 + randf() * .15
	for d in dag.canli():
		if d.p.distance_to(p) < 16.0: d.irkil_an = _simdi + randf() * .3
	var y: float = dag.yer_y(p)
	for i in 26:      # savrulan toprak ve taş
		dag.s.efekt.at("duman", Vector3(p.x, y + .2, p.y), Vector3(randf_range(-5, 5), randf_range(3, 8), randf_range(-5, 5)), randf_range(.7, 1.3), randf_range(.14, .34), .1, Color(.36, .3, .22, 1), 1, 11.0, .2, 0.0)

# --- Sinematik kamera ---------------------------------------------------------

func _kamp_bak(dag, tim: Array) -> void:
	if tim.is_empty() or dag.evre != "pusu" or dag.tahliye: return
	var on: Dictionary = tim[0]
	var komutan = null
	for u in tim:
		if u.p.y < on.p.y: on = u
		if komutan == null and u.rol == KOMUTAN: komutan = u
	if komutan == null: komutan = on
	if not _gordu_kamp and on.p.y < -88.0:
		_gordu_kamp = true
		dag.s.soyle("Kamp göründü. Tim yavaşlıyor.", 3)
		komutan.isaret_an = _simdi + 2.0       # yüz planında durup elini kaldırır
		# Kamp, komutanın yüzü, tim.
		_sinema([{"kim": DagHarita.KAMP + Vector2(0, 14), "uz": 46.0, "egim": .55, "don": 0.0, "sure": 2.0},
			{"kim": komutan, "uz": 7.5, "egim": .42, "don": _acik(dag, komutan.p, 7.5, PI), "sure": 1.7},
			{"kim": on, "uz": 20.0, "egim": .5, "don": .9, "sure": 1.5}])
	elif not _girdi_kamp and _gordu_kamp and on.p.y < -135.0:
		_girdi_kamp = true
		var d = _yakin(dag, on.p)[0]
		var l := [{"kim": on, "uz": 13.0, "egim": .4, "don": -.8, "sure": 1.3}]
		if d != null: l.append({"kim": d, "uz": 12.0, "egim": .45, "don": .6, "sure": 1.2})
		_sinema(l)

## Kamerayla kişinin arasına ağaç ya da kaya girmeyen en yakın açı.
func _acik(dag, p: Vector2, uz: float, don: float) -> float:
	for ek in [0.0, .6, -.6, 1.2, -1.2, 1.8, -1.8]:
		var y := Vector2(sin(don + ek), cos(don + ek))
		var kapali: bool = dag.engeller.any(func(k):
			var f: Vector2 = k[0] - p
			var a: float = f.dot(y)
			return a > 1.0 and a < uz * 1.4 and absf(f.cross(y)) < maxf(k[2].x, k[2].y) + 1.6)
		if not kapali and DagHarita.kisit(p + y * uz).distance_to(p + y * uz) < 3.0: return don + ek
	return don

func _sinema(l: Array) -> void:
	if Oyun.k.sinema != 1: return
	_cek = l
	_cek_bas = _simdi

## Oynayan sahne varsa {p, uz, egim, don, no}, yoksa boş.
func kamera() -> Dictionary:
	var t := _simdi - _cek_bas
	for i in _cek.size():
		var c: Dictionary = _cek[i]
		if t < c.sure:
			return {"p": c.kim if c.kim is Vector2 else c.kim.p, "uz": c.uz, "egim": c.egim, "don": c.don, "no": i}
		t -= c.sure
	_cek = []
	return {}

## Oyuncu ekrana dokununca sahne biter.
func gec() -> void: _cek = []
