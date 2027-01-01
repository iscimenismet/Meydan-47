class_name Arama
extends RefCounted
## Arama görevi. Kayıpların yeri bilinmez: yalnız son görüldükleri alan bellidir.
## Oyuncu ekipleri alanlara yollar, seslenip cevap dinler, iz bularak alanı daraltır ve bulunanları araçlara getirir.

const ALAN := 12.0               # ilk arama alanının yarıçapı
const DAR := 4.5                 # iz bulununca kalan yarıçap
const MENZIL := {"rescue": 6.5, "k9": 7.5}   # görevlinin kaybı fark ettiği uzaklık; ötekiler 4.5
const HAVA_MENZIL := 6.0
const SES_MENZIL := 24.0
const SES_BEKLE := 7.0
const DONUS := 6.0               # araca bu kadar yaklaşınca teslim edilir

var s: Saha
var ses_bek := 0.0
var _izler := []                 # iz nesneleri

func _init(saha: Saha) -> void: s = saha

## Bölge noktaları arama alanının merkezi olur; kişiler alanın içinde bir yerdedir.
func kur(noktalar: Array) -> void:
	var n := noktalar.size()
	for i in n: ekle(noktalar[i], s.q.count / n + (1 if i < s.q.count % n else 0))

func ekle(yer: Vector2, kisi: int) -> Dictionary:
	var i: int = _izler.size()
	var alan: Vector2 = s.yola_cek(yer)
	var p: Vector2 = s.yola_cek(alan + Vector2.from_angle(randf() * TAU) * randf_range(5.0, ALAN - 1.5))
	var h := s._isaret(p)
	h.merge({"alan": alan, "r": ALAN, "kisi": kisi, "bulan": null, "bulundu": false, "durum": 100.0, "yanki": 0.0, "yanki_p": p, "arka": [],
		"no": i * 7 + 3, "sira": i, "iz": s.yola_cek(p.lerp(alan, .7) + Vector2.from_angle(randf() * TAU) * 1.5), "iz_var": true})
	s.isaretler.append(h)
	_izler.append(s._dekor(_canta(), h.iz, randf() * TAU))
	return h

func _canta() -> ArrayMesh:
	var c := Modeller.Kurucu.new()
	c.kutu(0, 0, 0, .55, .5, .34, Color("d9480f"), .85)
	c.kutu(0, .5, 0, .4, .1, .28, Color("f76707"), .7)
	c.kutu(0, .1, -.2, .36, .24, .08, Color("ffd257"), .9)
	return c.bitir()

func kayiplar() -> Array: return s.isaretler.filter(func(h): return not h.bulundu and not h.tamam)

## Havada duran araçlar: onlar da anons yapar ve iz görür.
func havadakiler() -> Array: return s.araclar.filter(func(a): return a.hava and a.indi)

func seslen() -> void:
	if ses_bek > 0: return
	var u: Array = s.herkes().map(func(x): return x[0].p) + havadakiler().map(func(a): return a.p)
	if u.is_empty(): return s.soyle("Ekipler daha varmadı.")
	ses_bek = SES_BEKLE
	s.baslat()
	Ses.ton(520, 320, .5)
	var n := 0
	for h in kayiplar():
		var d: float = u.reduce(func(m, p): return minf(m, p.distance_to(h.p)), 1e9)
		if d > SES_MENZIL: continue
		n += 1
		# Uzaktaki sesin yönü daha kaba anlaşılır.
		h.yanki = 6.0
		h.yanki_p = h.p + Vector2.from_angle(randf() * TAU) * d * .2
	s.soyle("Cevap geldi! Sesin geldiği yere ekip yolla." if n > 0 else "Cevap yok. Başka bir alanda dene.", 4)

## Birim seçilmeden yere dokununca en yakın boş ekip gider.
func yolla(p: Vector2) -> bool:
	var l := s.ekipler.filter(func(e): return not s.saglam(e).is_empty() and not _goturuyor(e))
	if l.is_empty():
		var hava := havadakiler()
		if hava.is_empty():
			s.soyle("Boşta ekip yok.")
			return false
		hava[0].yol = [p]
		s.baslat()
		return true
	var yurumeyen := l.filter(func(e): return s.saglam(e).all(func(u): return u.yol.is_empty()))
	if not yurumeyen.is_empty(): l = yurumeyen
	l.sort_custom(func(a, b): return a.p.distance_to(p) < b.p.distance_to(p))
	s.ekip_yuru(l[0], p)
	s.baslat()
	return true

func _goturuyor(e: Dictionary) -> bool: return s.isaretler.any(func(h): return is_same(h.bulan, e) and not h.tamam)

func _usler() -> Array:
	var l := s.araclar.filter(func(a): return not a.hava and a.indi).map(func(a): return a.p)
	return l if not l.is_empty() else [Vector2(0, 12)]

func _us(p: Vector2) -> Vector2:
	var l := _usler()
	l.sort_custom(func(a, b): return a.distance_to(p) < b.distance_to(p))
	return l[0]

func adim(dt: float) -> void:
	ses_bek = maxf(0, ses_bek - dt)
	var herkes := s.herkes()
	for h in s.isaretler:
		if h.tamam:
			# Uzaktan tamamlanan aramada çanta sahada kalmaz.
			if h.iz_var:
				h.iz_var = false
				_izler[h.sira].queue_free()
			continue
		h.yanki = maxf(0, h.yanki - dt)
		if h.bulundu:
			_getir(h, dt)
			continue
		if h.iz_var and (herkes.any(func(x): return x[0].p.distance_to(h.iz) < 3.5) or havadakiler().any(func(a): return a.p.distance_to(h.iz) < HAVA_MENZIL)):
			_iz_bulundu(h)
		var hiz := 0.0
		var bulan = null
		for x in herkes:
			var tip: String = x[1].tip
			if x[0].p.distance_to(h.p) < MENZIL.get(tip, 4.5):
				var v: float = {"rescue": .6, "k9": .7}.get(tip, .35)
				if v > hiz:
					hiz = v
					bulan = x[1]
		for a in s.araclar:
			if a.hava and a.p.distance_to(h.p) < HAVA_MENZIL and hiz < .28:
				hiz = .28
				bulan = a
		if bulan != null:
			h.il += dt * hiz * (1 + Oyun.amir_gucu(s.satir.amir, s.satir))
			if h.il >= 1: _bulundu(h, bulan)
		elif s.asama == "sahada" and h.durum > 0:
			h.durum -= dt * (.6 if s.q.get("night", false) else .48)
			if h.durum <= 0:
				s.sivil_yarali += 1
				s.soyle("Bir kayıp soğuktan ağırlaştı. Bulmakta geç kalındı.", 5)

func _iz_bulundu(h: Dictionary) -> void:
	h.iz_var = false
	_izler[h.sira].queue_free()
	h.alan = h.p + Vector2.from_angle(randf() * TAU) * randf_range(.5, DAR - 1.5)
	h.r = DAR
	Ses.telsiz()
	s.soyle("İz bulundu! Arama alanı daraldı.", 4)

func _bulundu(h: Dictionary, bulan: Dictionary) -> void:
	h.bulundu = true
	h.bulan = bulan
	h.il = 0.0
	if h.iz_var:
		h.iz_var = false
		_izler[h.sira].queue_free()
	for j in h.kisi: h.arka.append(h.p + Vector2(j % 3 - 1, j / 3) * .8)
	Ses.telsiz()
	if bulan.has("u"):
		s.ekip_yuru(bulan, _us(h.p))
		s.soyle("%d kişi bulundu! %s ekibi araçlara getiriyor." % [h.kisi, s.harf(bulan)], 4)
	else: s.soyle("%d kişi havadan görüldü! Helikopter yukarı alıyor, üstlerinde kalsın." % h.kisi, 4)

## Bulunanlar ekibin peşinden yürür; ekip başka yere yollanırsa onlar da gider.
func _getir(h: Dictionary, dt: float) -> void:
	var e: Dictionary = h.bulan
	if not e.has("u"):      # helikopter vinçle alır
		if e.p.distance_to(h.p) < HAVA_MENZIL: h.il += dt / 5.0
		elif e.yol.is_empty(): e.yol = [h.p]      # başka yere yollandıysa işi bitince döner
		if h.il >= 1: _teslim(h)
		return
	var g := s.saglam(e)
	if g.is_empty():      # ekip düştüyse kişiler yeniden bulunmayı bekler
		h.bulundu = false
		h.bulan = null
		h.il = 0.0
		return
	var once: Vector2 = g[-1].p
	for j in h.arka.size():
		var a: Vector2 = h.arka[j]
		if a.distance_to(once) > 1.1: h.arka[j] = a.move_toward(once, dt * 3.4)
		once = h.arka[j]
	h.p = h.arka[0]
	var us := _us(e.p)
	# Kafile ekibin bir adım gerisinde durur: ekip araca vardıysa teslim sayılır.
	if h.p.distance_to(us) < DONUS * 2 and g.any(func(u): return u.p.distance_to(us) < DONUS): _teslim(h)
	# Yürüyüş bittiyse ve araçtan uzaktaysa yeniden yola koyulur.
	elif g.all(func(u): return u.yol.is_empty()):
		# Kafileyle boş bekleyen ekip kendiliğinden araca döner; unutulan teslim görevi kaybettirmez.
		h.bekle = h.get("bekle", 0.0) + dt
		if g[0].p.distance_to(us) < DONUS: e.p = us
		elif h.bekle > 4.0:
			h.bekle = 0.0
			s.ekip_yuru(e, us)

func _teslim(h: Dictionary) -> void:
	s._bitir_isaret(h)
	Ses.telsiz()
	s.soyle("%d kişi teslim edildi." % h.kisi)

func ciz_ust(u, t: float) -> void:
	for h in s.isaretler:
		if h.tamam: continue
		if h.bulundu:
			u.ayri_etiket(u.nok(h.p, 2.7), "Vinçte %%%d" % int(h.il * 100) if not h.bulan.has("u") else "%d kişi · araca" % h.kisi, Color("2f9e44"), 14)
			continue
		var az: bool = h.durum < 30
		u._halka(h.alan, h.r, Color(1, .42, .42, .9) if az else Color(1, .82, .34, .85))
		u.ayri_etiket(u.nok(h.alan, .5), ("Ağır · " if h.durum <= 0 else "") + "%d kişi · sağlık %d" % [h.kisi, ceili(maxf(0, h.durum))] + (" · %%%d" % int(h.il * 100) if h.il > 0 else ""), Color("b42839") if az else Color("8a6100"), 13)
		if h.iz_var: u.ayri_etiket(u.nok(h.iz, 1.4), "İz?", Color("c2410c"), 12)
		if h.yanki > 0:
			u._halka(h.yanki_p, .8 + fmod(t * 3.0, 3.0), Color("55f0ff"))
			u.ayri_etiket(u.nok(h.yanki_p, 2.0), "Ses!", Color("057b82"), 15)
