class_name Kurtarma
extends RefCounted
## İtfaiyenin kurtarma işleri.
## Kazada: araca sıkışan yaralıyı itfaiye ya da kurtarma ekibi keserek çıkarır; çıkmadan ambulansa alınamaz.
## Yangında: merdivenli araç penceredeki kişiyi sepetle indirir.

const MERDIVEN := 26
const EKIPLER := ["fire", "rescue"]      # merdivene ve sepete koşanlar
const KESICI := ["fire"]                 # araçtan sıkışanı yalnız itfaiye keserek çıkarır
const UZAN := 3.5          # merdivenin pencereye uzanma süresi
const IN := 3.5            # sepetin inme süresi
const MENZIL := 30.0       # bundan uzaktaki pencereye araç kendiliğinden gitmez

var s: Saha
var _yalniz := 0.0
var kendi := false         # filodaki bir ekip sıkışan çıkardı: ek ödenek
var odenen := 0            # belediye itfaiyesine ödenen

func _init(saha: Saha) -> void: s = saha

# --- Kaza --------------------------------------------------------------------

## Bölgedeki yaralıların dörtte biri (en az biri) kaza yapan arabalarda sıkışır.
func sikistir(yaralilar: Array, arabalar: Array) -> void:
	for i in mini(ceili(yaralilar.size() / 4.0), arabalar.size() * 2):
		var h: Dictionary = yaralilar[i]
		var c: Array = arabalar[i % arabalar.size()]      # [yer, yön]
		var yan := Vector2(cos(c[1]), -sin(c[1])) * (-1.0 if i < arabalar.size() else 1.0)
		h.sik = {"il": 0.0, "arac": c[0], "disari": c[0] + yan * 2.4}
		h.p = c[0] + yan * 1.15
		h.durum = 100.0

func sikisan() -> Array: return s.isaretler.filter(func(h): return h.has("sik") and not h.tamam)

func _araclar() -> Array: return s.araclar.filter(func(a): return a.tip in Oyun.ITFAIYE)

func cagirilir() -> bool: return s.tur == "crash" and not sikisan().is_empty() and _araclar().is_empty() and not s.ekipler.any(func(e): return e.tip in KESICI)

## Filoda boşta duran itfaiye aracı; yoksa -1.
func bostaki() -> int:
	for i in [25, 45, 44, 26]:
		if Oyun.bos(i) > 0: return i
	return -1

## Önce kendi aracın gider (takviye sayılmaz). Yoksa ücretli belediye itfaiyesi gelir.
func cagir(oto := false) -> void:
	if not cagirilir(): return
	var i := bostaki()
	if i >= 0:
		if s.satir != null: s.satir.birim.append(i)
		s._arac_gonder(i, s.araclar.size(), false)
		s.soyle(Oyun.veri.arac[i] + " yolda. Sıkışanı çıkarırsa ek ödenek alırsın.", 4)
	else:
		s._arac_gonder(25, s.araclar.size(), false)
		s.araclar[-1].belediye = true
		odenen = Oyun.itfaiye_ucreti(s.q)
		# Hemen kesilir: olayı yeniden denemek ücreti geri getirmez.
		Oyun.kazan(-odenen)
		Oyun.kaydet()
		s.soyle(("Sıkışan bekletilemez, belediye itfaiyesi kendiliğinden çağrıldı." if oto else "Belediye itfaiyesi yolda.") + " Ücret " + Oyun.lira(odenen) + ".", 4)
	Ses.siren()

func odenek() -> int: return Oyun.itfaiye_odenegi(s.q) if kendi else 0

func _kaza(dt: float) -> void:
	var l := sikisan()
	if l.is_empty(): return
	var ekip := s.ekipler.filter(func(e): return e.tip in KESICI and not s.saglam(e).is_empty())
	var alinan := []
	for e in ekip:
		var bos := l.filter(func(h): return not h in alinan)
		if bos.is_empty(): bos = l
		bos.sort_custom(func(a, b): return e.p.distance_to(a.p) < e.p.distance_to(b.p))
		var h: Dictionary = bos[0]
		alinan.append(h)
		var g := s.saglam(e)
		var yanda := g.filter(func(u): return u.p.distance_to(h.p) < 4.2).size()
		if yanda == 0:
			if g.all(func(u): return u.yol.is_empty()): s.ekip_yuru(e, h.sik.arac + (h.p - h.sik.arac) * 1.9)
			continue
		h.sik.il += dt * .028 * mini(yanda, 4)
		if e.kaynak == null or not e.kaynak.get("belediye", false): h.sik.kendi = true
		if randf() < dt * 14:
			s.efekt.at("parlama", s.efekt.v3(h.p.lerp(h.sik.arac, .4), 1.0), s.efekt.rast(3.0) + Vector3(0, 2, 0), .3, .16, .05, Color(1, .75, .3, .9), 4, -9)
	for h in l:
		if h.sik.il >= 1:
			if h.sik.get("kendi", false): kendi = true
			h.p = h.sik.disari
			h.erase("sik")
			Ses.telsiz()
			s.soyle("Sıkışan yaralı araçtan çıkarıldı.")
		elif s.asama == "sahada" and h.durum > 0:
			# Başında sağlıkçı varsa daha uzun dayanır.
			h.durum -= dt * (.35 if s._zaman - h.get("bakim", -9.0) < 1.0 else .85)
			if h.durum <= 0:
				s.sivil_yarali += 1
				s.soyle("Sıkışan yaralı ağırlaştı. İtfaiye geç kaldı.", 5)

# --- Merdiven ----------------------------------------------------------------

## Boşta, park etmiş merdivenli araç.
func merdivenli(h: Dictionary) -> Variant:
	if not h.has("kat"): return null
	for a in s.araclar:
		if a.tip == MERDIVEN and a.indi and a.yol.is_empty() and not a.has("kur") and a.p.distance_to(h.pen) < MENZIL: return a
	return null

func merdivenle(a: Dictionary, h: Dictionary) -> void:
	a.kur = {"k": h, "t": 0.0, "hal": "sur", "tut": Vector3(a.p.x, 4.0, a.p.y)}
	h.merdiven = true
	# Kol yetişecek kadar yanaşır.
	if a.p.distance_to(h.pen) > 13.0:
		var secili = s.araba_secili
		s.araba_secili = a
		s.arac_yuru(h.pen + Vector2(signf(a.p.x - h.pen.x + .1) * 4.5, 9.0))
		s.araba_secili = secili
	s.baslat()
	s.soyle("Merdivenli araç pencereye uzanıyor.", 4)

func _merdiven(dt: float) -> void:
	for a in s.araclar:
		if not a.has("kur"): continue
		var w: Dictionary = a.kur
		var h: Dictionary = w.k
		if h.tamam:
			a.erase("kur")
			continue
		a.su_sn = 0.0
		var pencere := Vector3(h.pen.x, h.kat - 1.0, h.pen.y)      # balkon döşemesi
		match w.hal:
			"sur": if a.yol.is_empty(): w.hal = "uzan"
			"uzan":
				w.t += dt
				w.tut = pencere
				h.il = .5 * w.t / UZAN
				if w.t >= UZAN:
					w.hal = "in"
					w.t = 0.0
			"in":
				w.t += dt
				var yon: Vector2 = (a.p - h.pen).normalized()
				var alt := Vector3(h.pen.x + yon.x * 5.0, .35, h.pen.y + yon.y * 5.0)
				var o := smoothstep(0.0, 1.0, w.t / IN)
				w.tut = pencere.lerp(alt, o)
				h.il = .5 + .5 * w.t / IN
				if w.t >= IN:
					var p := Vector2(alt.x, alt.z)
					h.tamam = true
					s.sahne.append({"p": p, "yon": 0.0, "no": randi() % 1000, "ey": Modeller.YURU, "yol": [p + Vector2(0, 4), Vector2(3.5, 12)], "hiz": 3.0, "sn": 6.0})
					a.erase("kur")
					Ses.telsiz()
					s.soyle("Penceredeki kişi merdivenle indirildi.")

func adim(dt: float) -> void:
	if s.tur == "crash":
		_kaza(dt)
		# Geriye yalnız sıkışanlar kaldıysa ve oyuncu ambulans çağırdıysa, unutulan düğme olayı kaybettirmez.
		if cagirilir() and s.ambulans != null and s.isaretler.all(func(h): return h.tamam or h.has("sik")):
			_yalniz += dt
			if _yalniz > 8.0: cagir(true)
	elif s.yangin != null: _merdiven(dt)
