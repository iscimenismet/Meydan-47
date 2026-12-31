class_name Karayel
extends Dag
## Operasyon Karayel: seçilen sayıda (1–4) zırhlı dağ yolundan vadiye girer, komandolar arka kapılardan tek tek iner,
## tim araçların yanında yürüyerek kampa ilerler. Yaralıyı iki arkadaşı en yakın araca taşır.
## Kamp ve mağaralar temizlenince herkes araçlara biner, konvoy döner.
## Harita, düşman, siper ve yürüyüş kuralları Dag'dan gelir; helikopter yoktur.

const ARAC := 34                     # tekerlekli zırhlı
const ARAC_EN_COK := 4
const KOLTUK := 4                    # araç başına komando
const BAS_Z := 162.0                 # konvoyun vadiye girdiği yer
const DURAK_Z := 128.0               # komandoların indiği düzlük
const SON_Z := -100.0                # kamp ağzı: araç buradan öteye gitmez
const ARA_Z := 10.0
const INIS_ARA := 1.1                # aynı kapıdan iki iniş arası
const MERMI := 60                    # araç silahlarının toplam atışı
# Aracın çevresindeki yürüyüş yerleri: iki yan ve arka.
const YUVA := [Vector2(-2.9, .6), Vector2(2.9, .6), Vector2(-2.1, 4.8), Vector2(2.1, 4.8)]

var zirhlar: Array = []              # konvoy sırasıyla
var arac_sayi := ARAC_EN_COK          # oyuncunun seçtiği zırhlı sayısı
var kapilar: Array = []              # her aracın arka rampası
var icler: Array = []                # her aracın iç mekânı ve içinde oturanlar (AracIci)
var ilerliyor := false               # tim araçlarla birlikte ilerliyor
var arac_ates := true
var mermi := MERMI
var tasinan: Array = []              # {w, e, k: [u, u]}
var tahliye_edilen := 0
var _inis_bek := 1.2
var _inen := 0
var _ates_bek := 0.0
var _ates_sira := 0
var _sakin := 0.0
var _donus := 0.0

func kur() -> void:
	s.limit = 840.0      # tek manga çatışır: ilerleyiş ağırdır
	s.hedef = 600.0
	eb_hak = 4
	heli_hak = 0
	destek_kalan = 0
	for a in s.araclar.duplicate():
		a.dugum.visible = false      # aynı karede silmek motorda "material is null" hatası basıyor
		s.araclar.erase(a)
	# Kaç zırhlı seçildiyse o kadar gider.
	var secilen: int = s.satir.birim.count(ARAC) if s.satir != null else 0
	arac_sayi = mini(secilen, ARAC_EN_COK) if secilen > 0 else ARAC_EN_COK
	sira = range(arac_sayi)
	for i in arac_sayi:
		var z := BAS_Z + i * ARA_Z
		var a := _arac(ARAC, Vector2(DagHarita.orta(z), z), 0.0)
		a.hava = false
		a.indi = true
		a.yol = []
		a.pusu_arac = true
		a.hp = a.p
		a.onc = a.p
		s.araclar.append(a)
		zirhlar.append(a)
		kapilar.append(_kapi_ekle(a))
	var n := -1
	for x in KAMPTA + YOLDA:
		n += 1
		if x[1] == "" and not x in YOLDA and n % 2 == 1: continue      # manga düzeninde bütün kamp nöbeti fazla uzun sürüyor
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
	s.toplam = dusman.size() + DagHarita.MAGARA.size()

## Arka rampa ve arkasındaki iç mekân (AracIci): menteşe alttadır, kapı açılınca yere doğru iner.
func _kapi_ekle(a: Dictionary) -> Node3D:
	var q := AracIci.zirhli(a.dugum, KOLTUK)
	icler.append(q)
	return q.kapi

func _kapi(i: int, acik: bool, dt: float) -> void:
	kapilar[i].rotation.x = move_toward(kapilar[i].rotation.x, 2.3 if acik else 0.0, dt * 2.6)
	icler[i].ic.visible = kapilar[i].rotation.x > .02

func komando_sayisi() -> int: return arac_sayi * KOLTUK
func indi_mi() -> bool: return _inen >= komando_sayisi()

func arka(a: Dictionary) -> Vector2: return a.p + Vector2(0, 3.7)

# --- Araçlar ------------------------------------------------------------------

func arac_adimi(_a: Dictionary, _dt: float) -> void: pass

## Aracı vadinin ortasından hedef z'ye sürer; vardıysa true.
func _sur(a: Dictionary, hz: float, hiz: float, dt: float) -> bool:
	var f: float = hz - a.p.y
	if absf(f) < .05: return true
	var v := hiz * clampf(absf(f) / 8.0, .2, 1.0)
	a.p.y += clampf(f, -v * dt, v * dt)
	a.p.x = DagHarita.orta(a.p.y)
	a.ha = atan2(-(DagHarita.orta(a.p.y - 2.0) - DagHarita.orta(a.p.y + 2.0)), 4.0)
	if s.efekt.adet(6, dt) > 0 and v > 1.0:
		s.efekt.toz(s.efekt.v3(a.p + Vector2(randf_range(-1.2, 1.2), 2.8), yer_y(a.p) + .2), Vector3(0, .5, 1.0), 1, Color(.74, .63, .46, .35), 2.0)
	return false

func _konvoy_surus(z: float, hiz: float, dt: float) -> bool:
	var vardi := true
	for i in zirhlar.size():
		if not _sur(zirhlar[i], z + i * ARA_Z, hiz, dt): vardi = false
	return vardi

# --- İniş ---------------------------------------------------------------------

## Kapılar açılır, her araçtan sırayla birer komando rampadan atlar.
func _inis_adim(dt: float) -> void:
	for i in zirhlar.size(): _kapi(i, true, dt)
	_inis_bek -= dt
	if _inis_bek > 0 or indi_mi(): return
	_inis_bek = INIS_ARA / arac_sayi
	var no := _inen
	_inen += 1
	var oturan: Array = icler[no % arac_sayi].tim
	if no / arac_sayi < oturan.size(): oturan[no / arac_sayi].visible = false
	var i := no % arac_sayi
	var sira := no / arac_sayi
	var a: Dictionary = zirhlar[i]
	while s.ekipler.size() <= i:
		var e: Dictionary = s._ekip_kur("komando", KOLTUK, a.p)
		e.u.clear()
	var e: Dictionary = s.ekipler[i]
	var q: Vector2 = a.p + Vector2(0, 3.0)      # rampanın üstünde belirir, arkaya inip yerine geçer
	var u := {"atla": 1.1, "p": q, "yol": [arka(a) + Vector2(0, .8), DagHarita.kisit(a.p + YUVA[sira])], "can": 100.0, "yere": false, "yon": PI, "hareket": false, "koru": 0.0, "salla": 0.0, "bek": 0.0, "no": e.u.size(), "gorev": null, "tutsak": null, "is_": "", "mud": 0.0, "hed": null, "hk": null, "hd": 99.0, "alev": null, "at": 9.0, "atis": "", "arac_no": i, "yuva": sira}
	tim.kaydet(u, no)
	e.u.append(u)
	s.efekt.toz(s.efekt.v3(q, yer_y(q) + .15), Vector3(0, .6, 0), 6, Color(.74, .63, .46, .5), 1.4)
	Ses.gurultu("adim", .3, .5, .5)
	if no == 0: s.soyle("Komutan: Kapılar açık. Tek tek inin, aracın yanında yer alın.", 4)

# --- Ses ----------------------------------------------------------------------

var _adim_sn := 0.0
var _yuruyor := false

## Dağ uğultusu, araç motoru ve yürüyen timin adımları.
func _sesler(dt: float) -> void:
	Ses.motor("k:dag", .22)
	if evre == "yol" or ilerliyor or _donus > 0: Ses.motor("k:motor", .2)
	_adim_sn -= dt
	if _adim_sn > 0: return
	_adim_sn = .4
	_yuruyor = evre == "pusu" and korumalar().any(func(u): return u.hareket)
	if _yuruyor: Ses.adim_sesi(.28)

# --- Adım ---------------------------------------------------------------------

func adim(dt: float) -> void:
	if s.asama == "son": return
	tim.adim(self, dt)
	_sesler(dt)
	match evre:
		"yol":
			if _konvoy_surus(DURAK_Z, 11.0, dt):
				evre = "inis"
				s.soyle("Komutan: Geldik. Herkes araçtan insin.", 4)
				Ses.telsiz_soz("r_komutan_03")
			return
		"inis":
			_inis_adim(dt)
			for u in korumalar(): u.atla = maxf(0.0, u.get("atla", 0.0) - dt * 3.4)
			if indi_mi() and _inis_bek <= -1.5:
				evre = "pusu"
				s.baslat()
				Ses.telsiz_soz("r_personel_03")
				s.soyle("Tim indi. Araçlarla ilerle’ye bas: tim zırhlıların yanında yürür.", 7)
			else: _inis_bek = minf(_inis_bek, INIS_ARA) if not indi_mi() else _inis_bek - dt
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
		_birak_yuruyus()
		_dizilis = true
		if not otomatik: _dagil(savasan())
		s.soyle("Temas var! Araçlar durdu: öndeki manga çatışıyor, ötekiler kanatlardan destek ateşine geçiyor.", 5)
		Ses.telsiz_soz("r_komutan_07")
		for i in 8:
			var q: Vector2 = zirhlar[0].p + Vector2(randf_range(-25, 25), randf_range(-30, -8))
			s.efekt.at("duman", s.efekt.v3(q, yer_y(q) + 6.0), Vector3(randf_range(-4, 4), randf_range(4, 7), randf_range(-4, 4)), 2.0, .25, .25, Color(.08, .08, .08, .9), 0, 0, .1, .1)      # kuşlar havalanır
	if yakin > 46.0:
		if _temas_bildi: Ses.telsiz_soz("r_komutan_08")
		_temas_bildi = false
	_sakin = 0.0 if temas else _sakin + dt
	if ilerliyor and not temas and _sakin > 2.0: _refakat(dt)
	for i in zirhlar.size(): _kapi(i, tahliye, dt)
	_manga_adim(dt)
	_oto_adim(dostlar, dt)
	_catisma(dt)
	if s.asama == "son": return
	_arac_silahi(dt)
	_tasima(dt)
	for u in korumalar():
		u.p = _disari(u.p)
		if u.get("atla", 0.0) > 0: u.atla = maxf(0.0, u.atla - dt * 3.4)
	_takilan(korumalar(), dt)
	for d in canli(): d.p = _disari(d.p)
	_magara_bak(korumalar())
	if tahliye: _tahliye_adim(dt)

## Zırhlılar ağır ağır yürür; her komando kendi aracının yanındaki yerini izler.
func _refakat(dt: float) -> void:
	var geride := korumalar().any(func(u): return u.p.distance_to(zirhlar[u.arac_no].p + YUVA[u.yuva]) > 9.0 and not u.has("tasir"))
	var vardi := _konvoy_surus(SON_Z, 1.2 if geride else 2.3, dt)
	for u in korumalar():
		if u.has("tasir"): continue
		u.siper = false
		u.erase("sira_yol")
		var h: Vector2 = DagHarita.kisit(zirhlar[u.arac_no].p + YUVA[u.yuva])
		s.izlet(u, h, 0.0)
	if vardi:
		ilerliyor = false
		_birak_yuruyus()
		s.soyle("Araçlar kamp ağzında. Buradan sonrası yaya: Kampa yürü’ye bas.", 6)

func _birak_yuruyus() -> void:
	for u in korumalar():
		if u.has("izle"):
			u.erase("izle")
			u.iz_yol = false
			u.yol = []

## Zırhlının silahı menzildeki en yakın silahlıyı baskılar.
func _arac_silahi(dt: float) -> void:
	for a in zirhlar: a.hed = null
	if not arac_ates or mermi <= 0 or not temas: return
	_ates_bek -= dt
	var a: Dictionary = zirhlar[_ates_sira % zirhlar.size()]
	var en = null
	var m := 46.0
	for d in canli():
		if d.has("magara"): continue
		var x: float = a.p.distance_to(d.p)
		if x < m:
			m = x
			en = d
	if en != null: a.hed = en.p
	if _ates_bek > 0: return
	_ates_bek = .55
	_ates_sira += 1
	if en == null: return
	mermi -= 1
	_mermi(a.p, en.p, {"son": en.p + Vector2(randf_range(-.6, .6), randf_range(-.6, .6)), "yuk": 1.9, "acik": false}, false)
	if randf() < .55: _dusman_vur(en, 17.0)

# --- Mangalar -----------------------------------------------------------------
## Her zırhlının dört kişisi bir mangadır. Yalnız öndeki manga ilerler ve binaya girer. Temasta ötekiler
## öne yığılmadan iki kanattan ve ikinci hattan siper alıp destek ateşi verir; temas yokken sırayla yürür.
## Taş evde silahlı varsa öndeki manga evi sarar, biri kapıdan girer.

const EVLER := [Vector2(-11, -4), Vector2(-36, -207), Vector2(36, -209), Vector2(1, -211)]
const MANGA_ARA := 8.0               # mangalar arası boşluk
const DESTEK_MENZIL := 34.0          # bu kadar yakında silahlı varsa arkadakiler destek mevzisine geçer

var sira := [0, 1, 2, 3]             # önden arkaya manga numaraları
var _dizilis := false                # arkadaki mangalar sıra düzeninde mi (araç yanında yürürken değil)
var _dizi_bek := 0.0
var _sarilan = null                  # sarılan evin yeri
var _sarma_sn := 0.0

func manga(no: int) -> Array: return korumalar().filter(func(u): return u.arac_no == no and not u.has("tasir"))

## Öndeki manga. İki kişinin altına düşen arkaya geçer.
func savasan() -> Array:
	for i in arac_sayi - 1:
		if manga(sira[0]).size() >= 3 or range(1, arac_sayi).all(func(k): return manga(sira[k]).size() < 3): break      # eksilen manga geriye alınır
		sira.append(sira.pop_front())
	return manga(sira[0])

func ates_edebilir(_u: Dictionary, _d: Dictionary) -> bool: return true      # görebilen herkes ateş eder

func _gruplar() -> Array:
	_ayrildi = true      # dağ operasyonundaki iki kol burada yok
	return [[] if _sarilan != null else savasan()]

func oncu_degis() -> void:
	if evre != "pusu" or tahliye: return s.soyle("Şu an emir değişmez.")
	sira.append(sira.pop_front())
	_sarilan = null
	_dizilis = true
	ilerliyor = false
	_birak_yuruyus()
	for u in korumalar():
		u.erase("sira_yol")
		u.yol = []
	_kol_sifirla()
	_dizi_bek = 0.0
	if otomatik: _yuru_emri(0, savasan())
	s.soyle("%d. manga öne geçiyor, ötekiler arkasında sıraya giriyor." % (sira[0] + 1), 4)
	Ses.telsiz()

func _manga_adim(dt: float) -> void:
	if tahliye or not (_dizilis or temas) or ilerliyor or temiz(): return
	var on := savasan()
	if on.is_empty(): return
	_sarma_adim(on, dt)
	_dizi_bek -= dt
	if _dizi_bek > 0: return
	_dizi_bek = .8
	var geri: float = on[0].p.y
	var orta_ := Vector2.ZERO
	for u in on:
		geri = maxf(geri, u.p.y)
		orta_ += u.p / on.size()
	# Önde silahlı varsa arkadakiler bekleyip bakmaz: görebildikleri bir mevziye geçip ateş eder.
	var hedef = null
	for d in canli():
		if d.has("magara"): continue
		if hedef == null or orta_.distance_to(d.p) < orta_.distance_to(hedef.p): hedef = d
	if hedef != null and orta_.distance_to(hedef.p) > DESTEK_MENZIL: hedef = null
	var dolu: Array = korumalar().map(func(o): return o.yol[-1] if not o.yol.is_empty() else o.p)
	for k in range(1, arac_sayi):
		var l := manga(sira[k])
		for j in l.size():
			var u: Dictionary = l[j]
			# 1. manga sola, 2. sağa; 3. manga ikişer ikişer iki yana.
			var yan_: float = -1.0 if k == 1 else 1.0 if k == 2 else (-1.0 if j < 2 else 1.0)
			if hedef != null and _destek(u, yan_, orta_, hedef, dolu): continue
			var z: float = geri + MANGA_ARA * k + (j / 2) * 1.8
			var q: Vector2 = DagHarita.kisit(Vector2(DagHarita.orta(z) + (-1.8 if j % 2 == 0 else 1.8), z))
			u.erase("sira_yol")
			u.erase("izle")
			u.siper = false
			u.emir_an = s._zaman + 1.5
			if u.p.distance_to(q) > 3.0:
				if u.yol.is_empty() or u.yol[-1].distance_to(q) > 3.0: u.yol = _rota(u.p, q)
			else: u.yol = []

## Destek mevzisi öndeki manganın bir yanındadır (yan_). Siper yoksa açıkta, görüşü olan bir yere çöker.
## Silahlıyı zaten görüyorsa yerinden oynamaz. Mevzi bulunamazsa false (sırada yürür).
func _destek(u: Dictionary, yan_: float, orta_: Vector2, d: Dictionary, dolu: Array) -> bool:
	u.erase("sira_yol")
	u.erase("izle")
	u.emir_an = s._zaman + 1.5
	if not u.yol.is_empty(): return true
	if _gorulen(u.p, MENZIL) != null: return true
	var en = null
	var puan := 1e9
	var siperde := false
	for e in engeller:
		if e[3] >= 1.75 or e[0].distance_to(d.p) > MENZIL or e[0].distance_to(u.p) > 32.0: continue
		var q: Vector2 = e[0] + (e[0] - d.p).normalized() * (minf(e[2].x, e[2].y) + .55)
		var p_ := _mevzi_puani(u, q, yan_, orta_, d, dolu)
		if p_ < puan:
			puan = p_
			en = q
			siperde = true
	if en == null:
		var geri_yon: Vector2 = (orta_ - d.p).normalized()
		for r in [19.0, 24.0, 15.0]:
			for a in [.55, .9, .3, 0.0]:
				# aday açının iki yönü de denenir: mangaya kendi kanadı seçtirilir
				for yon_ in [yan_, -yan_]:
					var q: Vector2 = DagHarita.kisit(d.p + geri_yon.rotated(a * yon_) * r)
					var p_ := _mevzi_puani(u, q, yan_, orta_, d, dolu)
					if p_ < puan:
						puan = p_
						en = q
	if en == null: return false
	dolu.append(en)
	u.siper = siperde
	if u.p.distance_to(en) > 1.0: u.yol = _rota(u.p, en)
	return true

func _mevzi_puani(u: Dictionary, q: Vector2, yan_: float, orta_: Vector2, d: Dictionary, dolu: Array) -> float:
	var uz := q.distance_to(d.p)
	# Silahlının dibine girilmez, dolu yere gidilmez. Kanattaki biraz ileri çıkabilir, ortadaki öndekini geçmez.
	var yanlik: float = (q.x - orta_.x) * yan_
	if uz < 12.0 or uz > MENZIL - 2.0 or q.y < orta_.y - (10.0 if absf(q.x - orta_.x) >= 6.0 else 3.0): return 1e9
	if q.distance_to(DagHarita.kisit(q)) > .5 or dolu.any(func(y): return y.distance_to(q) < 1.8): return 1e9
	if not _hat(q, d.p).acik: return 1e9
	return u.p.distance_to(q) + maxf(0.0, 6.0 - yanlik) * 2.5

func _sarma_adim(on: Array, dt: float) -> void:
	var orta_ := Vector2.ZERO
	for u in on: orta_ += u.p / on.size()
	if _sarilan == null:
		for ev in EVLER:
			if orta_.distance_to(ev) > 26.0 or not canli().any(func(d): return d.p.distance_to(ev) < 6.5 and not d.has("magara")): continue
			_sarilan = ev
			_sarma_sn = 0.0
			var yerler := [Vector2(0, 7.0), Vector2(-7.0, 1.0), Vector2(7.0, 1.0), Vector2(0, -6.5)]
			for i in on.size():
				on[i].erase("sira_yol")
				on[i].yol = _rota(on[i].p, DagHarita.kisit(ev + yerler[i % 4]))
				on[i].emir_an = s._zaman + 20.0
			s.soyle("%d. manga binayı sarıyor. Ötekiler geride." % (sira[0] + 1), 4)
			Ses.telsiz()
			return
		return
	_sarma_sn += dt
	var bitti: bool = not canli().any(func(d): return d.p.distance_to(_sarilan) < 6.5 and not d.has("magara"))
	if bitti or _sarma_sn > 24.0:
		_sarilan = null
		for u in on: u.emir_an = 0.0
		_kol_sifirla()
		if bitti: s.soyle("Bina temiz.", 3)
		if otomatik: _yuru_emri(0, savasan())
		return
	# Sarma oturunca kapıdaki içeri girer.
	if _sarma_sn > 5.0 and on.all(func(u): return u.yol.is_empty()):
		var giren: Dictionary = on[0]
		for u in on: if u.p.distance_to(_sarilan + Vector2(0, 7.0)) < giren.p.distance_to(_sarilan + Vector2(0, 7.0)): giren = u
		if giren.p.distance_to(_sarilan + Vector2(0, 1.0)) > 1.5:
			giren.yol = [_sarilan + Vector2(0, 3.8), _sarilan + Vector2(0, 1.0)]
			s.soyle("Giriyorum, beni koruyun!", 2)

## Sıra düzeninde çatışan manga birbirini kollar: aldığı hasar azalır.
func _koruma_vur(u: Dictionary, g: float) -> void: super(u, g * .6)

# --- Yaralı -------------------------------------------------------------------

## Vurulanın yanı sakinleşince iki arkadaşı koluna girer ve en yakın aracın arkasına götürür.
func _tasima(dt: float) -> void:
	for e in s.ekipler:
		for w in e.u:
			if not w.yere or tasinan.any(func(t): return is_same(t.w, w)): continue
			if canli().any(func(d): return d.p.distance_to(w.p) < 14.0): continue
			var bos := korumalar().filter(func(u): return not u.has("tasir") and u.p.distance_to(w.p) < 45.0)
			if bos.size() < 3: continue
			bos.sort_custom(func(x, y): return x.p.distance_squared_to(w.p) < y.p.distance_squared_to(w.p))
			var t := {"w": w, "e": e, "k": [bos[0], bos[1]], "al": false}
			for u in t.k:
				u.tasir = w
				u.erase("izle")
				u.erase("sira_yol")
				u.yol = _rota(u.p, w.p)
			tasinan.append(t)
			s.soyle("İki komando yaralıyı araca taşıyor.", 3)
			Ses.telsiz_soz("r_personel_06")
	for t in tasinan.duplicate():
		var w: Dictionary = t.w
		if t.k[0].yere or t.k[1].yere:
			_tasimayi_birak(t)
			continue
		if not t.al:
			if t.k.all(func(u): return u.p.distance_to(w.p) < 1.4) or t.k.any(func(u): return u.p.distance_to(w.p) < 1.4) and t.k.any(func(u): return u.yol.is_empty()):
				t.al = true
				var en: Dictionary = zirhlar[0]
				for a in zirhlar: if a.p.distance_to(w.p) < en.p.distance_to(w.p): en = a
				t.arac = en
				Ses.telsiz_soz("r_personel_10")
				t.yol = _rota(w.p, arka(en))
			else:
				for u in t.k: if u.yol.is_empty(): u.yol = _rota(u.p, w.p)
			continue
		var once: Vector2 = w.p
		if not t.yol.is_empty():
			w.p = w.p.move_toward(t.yol[0], 2.2 * dt)
			if w.p.distance_to(t.yol[0]) < .1: t.yol.pop_front()
		var f: Vector2 = w.p - once
		if f.length() > .001: w.yon = s._yone(-f)
		for j in 2:
			var u: Dictionary = t.k[j]
			var yan_: Vector2 = f.normalized().orthogonal() if f.length() > .001 else Vector2.RIGHT
			u.p = u.p.move_toward(w.p + yan_ * (.55 if j == 0 else -.55), 4.5 * dt)
			u.yol = []
			u.hareket = true
			if f.length() > .001: u.yon = s._yone(f)
		if t.yol.is_empty():
			t.e.u.erase(w)
			tahliye_edilen += 1
			_tasimayi_birak(t)
			s.soyle("Yaralı zırhlıya alındı.", 3)

func _tasimayi_birak(t: Dictionary) -> void:
	for u in t.k:
		u.erase("tasir")
		u.yol = []
	tasinan.erase(t)

# --- Bitiş --------------------------------------------------------------------

func tahliye_iste() -> void:
	if tahliye: return s.soyle("Tim araçlara biniyor.")
	if not temiz(): return s.soyle("Önce kampı temizle ve iki mağarayı ara.", 3)
	tahliye = true
	otomatik = false
	ilerliyor = false
	_birak_yuruyus()
	for u in korumalar():
		u.siper = false
		u.erase("sira_yol")
		u.yol = _rota(u.p, arka(zirhlar[u.arac_no]))
	s.soyle("Komutan: Kamp temiz. Herkes araçlara.", 5)
	Ses.telsiz_soz("r_komutan_11")

func _tahliye_adim(dt: float) -> void:
	if _donus > 0:
		_donus += dt
		for i in zirhlar.size(): _kapi(i, false, dt)
		if _donus > 1.5: _konvoy_surus(SON_Z + 40.0, 6.0, dt)
		if _donus > 6.0:
			s.soyle("Karayel timi dönüşte. Görev tamam.", 5)
			Ses.telsiz_soz("r_komutan_12")
			Ses.telsiz_soz("r_merkez_06")
			s._sonuc(true)
		return
	_yuru_bek += dt
	var bekleyen := 0
	for e in s.ekipler:
		for u in e.u.duplicate():
			if u.yere:
				if _yuru_bek < 40.0 and tasinan.any(func(t): return is_same(t.w, u)): bekleyen += 1
				continue
			var q := arka(zirhlar[u.arac_no])
			if u.has("tasir"): bekleyen += 1
			elif u.p.distance_to(q) < 1.2 or _yuru_bek > 45.0:
				e.u.erase(u)
				_binen += 1
			else:
				bekleyen += 1
				if u.yol.is_empty(): u.yol = _rota(u.p, q)
	if bekleyen == 0:
		_donus = .01
		s.soyle("Herkes içeride. Konvoy dönüyor.", 4)
		Ses.telsiz_soz("r_personel_11")

# --- Emirler ------------------------------------------------------------------

func arac_emri() -> void:
	if evre != "pusu" or tahliye: return s.soyle("Şu an emir değişmez.")
	ilerliyor = not ilerliyor
	otomatik = false
	_dagildi = false
	if ilerliyor: _dizilis = false
	_sarilan = null
	if not ilerliyor:
		_birak_yuruyus()
		Ses.telsiz_soz("r_komutan_06")
		return s.soyle("Komutan: Dur. Araçların yanında bekle.", 2)
	s.soyle("Komutan: Araçlarla birlikte ilerliyoruz. Aracın gölgesinde kalın.", 3)
	Ses.telsiz_soz("r_komutan_05")

func ates_emri() -> void:
	arac_ates = not arac_ates
	s.soyle("Araç silahları serbest." if arac_ates else "Araç silahları sustu.", 2)

## Kamp ağzından sonrası yaya.
func yaya() -> void:
	ilerliyor = false
	_dizilis = true
	_birak_yuruyus()
	ileri_git()

func ileri_git() -> void:
	ilerliyor = false
	_birak_yuruyus()
	super()

func durus() -> void:
	ilerliyor = false
	_birak_yuruyus()
	super()

func dokun(p: Vector2, nok: Callable) -> bool:
	var oldu: bool = super(p, nok)
	if oldu and odak == null:
		_dizilis = true      # dokunulan yere öndeki manga gider; ötekiler yine arkasını kollar
		ilerliyor = false
		_birak_yuruyus()
	return oldu

func _arac_bitti() -> bool: return zirhlar.is_empty() or zirhlar[0].p.y <= SON_Z + .5

func dugmeler() -> Array:
	var hazir := evre == "pusu" and not tahliye
	var bitti := temiz()
	var yaya_ := _arac_bitti() or canli().is_empty()
	var ilk: Array
	if yaya_: ilk = ["Dur" if otomatik and not bitti else "Mağaraları ara" if canli().is_empty() and not bitti else "Kampa yürü", "geri" if otomatik and not bitti else "ileri", yaya, "yesil" if hazir and not otomatik and not bitti else "" if hazir and not bitti else "gri", 0, "Yaya"]
	else: ilk = ["Dur" if ilerliyor else "Araçlarla ilerle", "dur" if ilerliyor else "arac", arac_emri, "" if ilerliyor else "yesil" if hazir else "gri", 0, "Zırhlı yanında"]
	return [ilk,
		["Baskı yap" if _dagildi else "Sipere dağıl", "ileri" if _dagildi else "ekip", durus, "" if hazir else "gri", 0, "Riskli, hızlı" if _dagildi else "Siperden ateş"],
		["Araç ateşi", "hedef", ates_emri, "gri" if not hazir or mermi <= 0 else "turuncu" if arac_ates else "", 0, "%s · %d" % ["Serbest" if arac_ates else "Kapalı", mermi]],
		["Sis at", "gaz", sis, "turuncu" if hazir and _sis_bek <= 0 else "gri", 0, "%d sn" % ceili(_sis_bek) if _sis_bek > 0 else "Perde"],
		["El bombası", "hedef", el_bombasi, "turuncu" if hazir and eb_hak > 0 and _eb.is_empty() else "gri", 0, "%d adet" % eb_hak],
		["Araçlara bin", "arac", tahliye_iste, "yesil" if not tahliye else "gri", 0, "Biniyorlar" if tahliye else "Hazır"] if bitti or tahliye else ["Kampa yürü", "ileri", yaya, "" if hazir else "gri", 0, "Araçsız"] if not yaya_ else ["Öncüyü değiştir", "hat", oncu_degis, "" if hazir else "gri", 0, "%d. manga önde" % (sira[0] + 1)],
	]

func imza() -> String: return "%s%s%s%d%d%s%s" % [ilerliyor, arac_ates, _arac_bitti(), mermi, tahliye_edilen, super(), evre + str(sira[0])]

func durum() -> String:
	if evre == "yol": return "Konvoy dağ yolunda"
	if evre == "inis": return "İniş · %d/%d komando" % [_inen, komando_sayisi()]
	if tahliye: return "Dönüş · %d komando bindi" % _binen
	var m := magaralar.filter(func(x): return x.bakildi).size()
	return "%d silahlı · mağara %d/2 · %d komando%s" % [canli().size(), m, korumalar().size(), " · %d yaralı araçta" % tahliye_edilen if tahliye_edilen else ""]

func ipucu() -> Array:
	if evre != "pusu": return []
	if tahliye: return ["Tim araçlara biniyor.", "arac"]
	if temiz(): return ["Kamp temiz: Araçlara bin’e bas.", "arac"]
	if canli().is_empty(): return ["Mağaralar aranmadı: Mağaraları ara’ya bas.", "ileri"]
	if not temas and not ilerliyor and not otomatik: return ["Araçlarla ilerle’ye bas: tim zırhlıların yanında yürür." if not _arac_bitti() else "Kampa yürü’ye bas.", "arac"]
	return ["Düşmana dokun: ateş ona toplanır. Yere dokun: tim oraya gider.", ""]

func odak_noktasi() -> Vector2:
	if evre == "yol" or evre == "inis" or tahliye: return zirhlar[mini(1, arac_sayi - 1)].p + Vector2(0, -2)
	if ilerliyor and not temas: return zirhlar[0].p + Vector2(0, 7)
	return super()

func kayip_ipucu() -> String:
	return "Araçlarla ilerle: tim zırhlıların yanında yürüsün, temasta araç silahı serbest kalsın."
