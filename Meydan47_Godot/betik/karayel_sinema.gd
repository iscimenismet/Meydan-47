class_name KarayelSinema
extends Sinema
## Operasyon Karayel açılışı: konvoy dağ yolunda, sonra zırhlının içi. İçeride oyuncu ön koltukta oturup
## arka kapıya bakar, sürükleyip etrafı görür, bir komandoya dokunup konuşur; araç durur, arka kapı açılır,
## tim kapıya en yakından başlayarak sırayla iner.
## Yoldaki sohbet (BANTER) yalnız ses dosyaları ses/kabin/ içindeyse oynar; o kadar süre eklenir.

const IC := Vector3(0, 200, 0)          # iç mekân arazinin çok üstünde kurulur
const DIS_SN := 13.0                    # dışarıdan çekim süresi
const FREN := 29.6
const KAPI := 33.0
const IN := 34.8
const INIS := 1.15                      # iki komandonun kalkışı arası
const CIK := 42.0
const SON := 44.4
const KOLTUK := Vector3(-.3, 1.2, -1.9)    # oyuncunun gözü
const EN := 1.28                        # iç yarı genişlik
const BOY := 2.2                        # iç yarı uzunluk
# [yer x, z, ad, eşya, dokununca söyledikleri (ses/karayel)]
const TIM := [
	[.84, -.95, "Komutan", "", ["d_komutan_09", "d_komutan_02"]],
	[-.84, -.95, "Komutan yardımcısı", "tufek", ["d_personel_01", "d_personel_05"]],
	[.84, .1, "Sıhhiye", "canta", ["d_personel_02", "d_personel_10"]],
	[-.84, .1, "Haberleşme", "tufek", ["d_personel_07", "d_personel_02"]],
	[.84, 1.15, "Makineli", "tufek", ["d_personel_04", "d_personel_01"]]]
# Yol boyu konuşma: [an, konuşan, dinleyen, kayıt]. Sıra numarası TIM'e göre; -1 merkez, -2 oyuncu.
const AKIS := [
	[1.0, 0, -1, "r_komutan_01"],
	[4.6, -1, 0, "r_merkez_01"],
	[7.7, -1, 0, "r_merkez_02"],
	[14.0, 0, -2, "d_komutan_09"],
	[16.8, 2, 0, "d_personel_02"],
	[19.0, 3, 0, "d_personel_07"],
	[21.4, -1, 0, "r_merkez_04"],
	[24.0, 0, -2, "d_komutan_02"],
	[26.8, 4, 0, "d_personel_01"],
	[FREN, 0, -2, "d_komutan_03"],
	[IN, 0, -2, "d_komutan_04"]]

const SOHBET_AN := 13.7                 # sohbet burada başlar; sonraki her şey sohbet kadar kayar
# Yoldaki şakalaşma: [kayıt, konuşan, dinleyen]. Metinler kaynak/ses/kabin.py içinde.
const BANTER := [["k01_makineli", 4, 3], ["k02_haberlesme", 3, 4], ["k03_sihhiye", 2, 4], ["k04_makineli", 4, 2], ["k05_sihhiye", 2, 4], ["k06_komutan", 0, 2]]

var _sohbet: Array = []                  # [an, konuşan, dinleyen, kayıt]
var _ek := 0.0                           # sohbetin uzattığı süre
var _ss := 0
var _kayit := ""                         # şu an söylenen (dudak için)
var _kayit_an := 0.0
var _kok: Node3D
var _rampa: Node3D
var _isik: OmniLight3D
var _adam: Array = []                   # {d, ad, esya, faz, soz, no, bas}
var _yaw := 0.0
var _egim := -.12
var _soz := 0
var _soz_bit := 0.0
var _yol_z: Array = []
var _motor := 0.0
var _suruk := 0.0
var _elle := -9.0                      # oyuncunun en son sürüklediği an
var _konusan := -3
var _dinleyen := -2
var _ad: Label3D                        # konuşanın başının üstündeki ad

func _planla(_kisa: bool) -> void:
	planlar = [{"sn": SON}]
	for a in s.konvoy.zirhlar: _yol_z.append(a.p)
	var an := SOHBET_AN
	for b in BANTER:
		var x := KomandoRig.soz(b[0])
		if x.is_empty(): continue
		_sohbet.append([an, b[1], b[2], b[0]])
		an += x.sn + .45
	_ek = an - SOHBET_AN
	planlar = [{"sn": SON + _ek}]
	_ic_kur()

func _basla_plan() -> void:
	_harf = 0.0
	_metin.text = s.q.get("brief", "")

func _ic_kur() -> void:
	_kok = Node3D.new()
	_kok.position = IC
	s.add_child(_kok)
	var b := Modeller.Kurucu.new()
	var sac := Color("4b5138")
	var koyu := Color("262a1e")
	b.kutu(0, -.08, 0, EN * 2 + .2, .08, BOY * 2 + .2, Color("33362a"))
	for sx in [-1.0, 1.0]:
		b.kutu(sx * (EN + .06), 0, 0, .12, 1.15, BOY * 2, sac)
		b.kutu(sx * (EN + .06), 1.42, 0, .12, .45, BOY * 2, sac)
		for i in 4: b.kutu(sx * (EN + .06), 1.15, -BOY + .1 + i * 1.4, .12, .27, .3, sac)      # camların arası
		b.kutu(sx * (EN - .24), .34, -.15, .46, .1, 3.7, Color("3a2f22"))                      # oturma sırası
		b.kutu(sx * (EN - .03), .55, -.15, .05, .5, 3.7, Color("5a4a34"))
		b.kutu(sx * (EN - .1), 1.62, 0, .05, .05, BOY * 2 - .3, Color("8d8f86"))              # tutunma borusu
	b.kutu(0, 0, -BOY - .06, EN * 2, 1.87, .12, koyu)
	b.kutu(0, 1.05, -BOY + .01, .8, .35, .03, Color("8fd0c8"))                                 # sürücü ekranı
	b.kutu(0, 1.87, -.35, EN * 2 + .2, .1, BOY * 2 - .5, koyu)
	for i in 5: b.kutu(.0, 1.8, -BOY + .5 + i * .85, EN * 2, .07, .07, Color("1a1d14"))
	for x in [[-1.05, -1.95, Color("6d5a30")], [1.02, -1.95, Color("5d6238")], [-1.0, 1.75, Color("4c5230")]]: b.kutu(x[0], 0, x[1], .38, .36, .46, x[2])
	var m := MeshInstance3D.new()
	m.mesh = b.bitir()
	_kok.add_child(m)
	# Kurucu kutularının altı çizilmez: tavan ayrıca kapatılır.
	var tv := MeshInstance3D.new()
	tv.mesh = KomandoRig.birlestir([KomandoRig.kutu(Vector3(EN * 2 + .24, .05, BOY * 2 + .2), Vector3(0, 1.9, 0), Color("2b3022"))])
	_kok.add_child(tv)
	_ad_kur()
	# Arka rampa ve dışarısı.
	_rampa = Node3D.new()
	_rampa.position = Vector3(0, 0, BOY)
	_kok.add_child(_rampa)
	var r := Modeller.Kurucu.new()
	r.kutu(0, 0, .05, EN * 2 - .1, 1.87, .1, Color("737a52"))
	for x in [-.55, .55]: r.kutu(x, .2, -.02, .07, 1.45, .05, Color("262a1e"))
	r.kutu(0, .85, -.02, .5, .1, .05, Color("c9ccc0"))
	var rm := MeshInstance3D.new()
	rm.mesh = r.bitir()
	_rampa.add_child(rm)
	var d := Modeller.Kurucu.new()
	d.kutu(0, -.75, BOY + 6.0, 24.0, .1, 10.0, Color("9b8560"))
	for i in 9: d.koni(-9.0 + i * 2.3, -.7, BOY + 7.0 + (i % 3), 1.0, 2.4 + (i % 4) * .4, Color("3f5530"), 6, Color("557040"))
	var dm := MeshInstance3D.new()
	dm.mesh = d.bitir()
	_kok.add_child(dm)
	_isik = OmniLight3D.new()
	_isik.position = Vector3(0, 1.6, -.4)
	_isik.light_color = Color(1.0, .82, .6)
	_isik.light_energy = 3.0
	_isik.omni_range = 5.0
	_kok.add_child(_isik)
	var ikinci := OmniLight3D.new()
	ikinci.position = Vector3(0, 1.5, 1.6)
	ikinci.light_color = Color(.75, .86, 1.0)
	ikinci.light_energy = 1.8
	ikinci.omni_range = 4.0
	_kok.add_child(ikinci)
	# Oyuncunun dizleri, botları ve eldivenli elleri.
	var o := Modeller.Kurucu.new()
	for sx in [-.13, .13]:
		o.kutu(KOLTUK.x + sx, .42, -1.62, .15, .13, .44, Color("5f5c3b"))
		o.kutu(KOLTUK.x + sx, .06, -1.38, .13, .4, .13, Color("5f5c3b"))
		o.kutu(KOLTUK.x + sx, 0, -1.32, .15, .12, .26, Color("17150f"))
		o.kutu(KOLTUK.x + sx, .55, -1.62, .09, .08, .12, Color("2b2c20"))
	o.kutu(KOLTUK.x, .57, -1.48, .09, .09, .6, Color("1c1d1a"))
	var om := MeshInstance3D.new()
	om.mesh = o.bitir()
	_kok.add_child(om)
	for i in TIM.size():
		var t: Array = TIM[i]
		var f := KomandoRig.new()
		_kok.add_child(f)
		f.kur(i, t[3] == "canta")
		f.position = Vector3(signf(t[0]) * .86, 0, t[1])
		f.rotation.y = PI / 2 if t[0] > 0 else -PI / 2
		_adam.append({"d": f, "yaw": f.rotation.y, "ad": t[2], "esya": t[3], "faz": i * 1.7, "soz": t[4], "no": i, "bas": f.position})

func _ad_kur() -> void:
	_ad = Label3D.new()
	_ad.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_ad.no_depth_test = true
	_ad.pixel_size = .0016
	_ad.font_size = 48
	_ad.outline_size = 14
	_ad.modulate = Color("ffd257")
	_ad.visible = false
	_kok.add_child(_ad)

## Yüz ve baş: konuşanın dudağı kayda uyar, sohbette yüzler güler, frenden sonra ciddileşir.
func _yuz(a: Dictionary, i: int, hedef, an: float, dt: float) -> void:
	var r: KomandoRig = a.d
	var konusuyor := i == _konusan and t < _soz_bit
	var yumusat := func(x: float, y: float, hiz: float) -> float: return lerpf(x, y, 1.0 - exp(-dt * hiz))
	var yerel: Vector3 = r.transform.affine_inverse() * (hedef if hedef != null else Vector3(0, .9 + sin(t * .6 + a.faz) * .25, sin(t * .41 + a.faz * 2.0) * 1.5))
	var b := r.bas_acisi(yerel)
	var agz := KomandoRig.ses_agzi(_kayit, t - _kayit_an) if konusuyor else [0.0, 0.0]
	var sohbette := _ss > 0 and _ss < _sohbet.size() and an <= SOHBET_AN
	var ciddi := _kayit == "k06_komutan" or an >= FREN - 6.0
	r.bas_yaw = yumusat.call(r.bas_yaw, b[0], 6.0)
	r.bas_pit = yumusat.call(r.bas_pit, b[1] + agz[0] * .06, 8.0)
	r.goz_yon = Vector2(clampf((b[0] - r.bas_yaw) * 2.0, -1, 1), 0)
	r.agiz = yumusat.call(r.agiz, agz[0], 28.0)
	r.agiz_en = yumusat.call(r.agiz_en, agz[1], 16.0)
	r.gulus = yumusat.call(r.gulus, 0.0 if ciddi else (.9 if i != 0 else .3) if sohbette and _ss > 1 else .15, 4.0)
	r.kas = yumusat.call(r.kas, -.8 if ciddi and i == 0 else -.35 if ciddi else .5 if konusuyor else 0.0, 7.0)
	r.goz_kapak = 1.0 if fposmod(t + a.faz * 1.7, 2.6 + (i % 3) * .5) < .11 else 0.0

## Replik: altyazı, konuşanın adı ve kayıtlı ses. k0 ile başlayanlar yoldaki sohbettir (ses/kabin).
func _soyle(kim: int, kime: int, kayit: String) -> void:
	_konusan = kim
	_dinleyen = kime
	_kayit = kayit
	_kayit_an = t
	var sohbet := kayit.begins_with("k0")
	_yaz("%s: %s" % [TIM[kim][2] if kim >= 0 else "Merkez (telsiz)", KomandoRig.soz(kayit).soz if sohbet else Ses.SOZ[kayit]])
	if kayit.begins_with("r_"): Ses.efekt("tus", .6)
	if sohbet:
		Ses.kabin(kayit)
		_soz_bit = t + KomandoRig.soz(kayit).sn + .4
	else: _soz_bit = t + maxf(2.2, Ses.repliki_cal(kayit) + .3)

## Konuşan dinleyene, dinleyen konuşana bakar; bakılacak yer yoksa null.
func _bakis(i: int) -> Variant:
	if t >= _soz_bit: return null
	var kim := -9
	if i == _konusan: kim = _dinleyen
	elif _konusan >= -1: kim = _konusan
	if kim >= 0 and kim != i: return _adam[kim].bas + Vector3(0, 1.22, 0)
	if kim == -2: return Vector3(KOLTUK.x, 1.2, KOLTUK.z)
	return null

func ilerle(dt: float) -> void:
	if _bitti: return
	t += dt
	toplam += dt
	if t >= SON + _ek: return bitir()
	for x in _kutu.get_children(): if x != _metin: x.visible = t < DIS_SN      # başlık yalnız dış çekimde
	# an: sohbet araya girince akışın (fren, kapı, iniş) beklediği zaman.
	var an := t if t < SOHBET_AN else maxf(SOHBET_AN, t - _ek)
	kam.h_offset = 0
	kam.v_offset = 0
	# Dışarıda dağ ve konvoy, içeride yol gürültüsü; durunca rölanti.
	if t < DIS_SN:
		Ses.motor("k:dag", .5)
		if t - dt <= 0.0: Ses.efekt("konvoy", .7)
	else: Ses.motor("k:yol" if an < FREN + 1.0 else "k:motor", .22 if t < _soz_bit else .4)
	if an >= FREN - .6 and an - dt < FREN - .6: Ses.efekt("fren", .6)
	if t < DIS_SN: _disari(dt)
	else: _icerisi(an, dt)
	_kara.color.a = clampf(maxf(1.0 - t / .5, maxf(1.0 - absf(t - DIS_SN) / .45, 1.0 - (SON + _ek - t) / .6)), 0.0, 1.0)
	if _ss < _sohbet.size() and t >= _sohbet[_ss][0]:
		_soyle(_sohbet[_ss][1], _sohbet[_ss][2], _sohbet[_ss][3])
		_ss += 1
	elif _soz < AKIS.size() and an >= AKIS[_soz][0] and (_ss >= _sohbet.size() or an < SOHBET_AN):
		_soyle(AKIS[_soz][1], AKIS[_soz][2], AKIS[_soz][3])
		_soz += 1
	_harf += dt * 52
	_metin.visible_characters = int(_harf)
	_kutu.modulate.a = 1.0 if t < DIS_SN or t < _soz_bit else 0.0

func _yaz(yazi: String) -> void:
	_metin.text = yazi
	_harf = 0.0
	_soz_bit = t + 3.0

## Konvoy dağ yolunda: önce yukarıdan, sonra öndeki aracın tekerlek hizasından.
func _disari(dt: float) -> void:
	var z: float = Karayel.BAS_Z + (DIS_SN - t) * 2.4      # vadinin düz tabanında: arkadaki yamaçtan inmiş görünmez
	for i in s.konvoy.zirhlar.size():
		var a: Dictionary = s.konvoy.zirhlar[i]
		a.p = Vector2(DagHarita.orta(z + i * 10.0), z + i * 10.0)
		if s.efekt.adet(9, dt) > 0: s.efekt.toz(s.efekt.v3(a.p + Vector2(randf_range(-1.2, 1.2), 3.0), s.yer_y(a.p) + .25), Vector3(0, .7, 1.6), 1, Color(.76, .64, .46, .45), 2.6)
	var on: Dictionary = s.konvoy.zirhlar[0]
	var y: float = s.yer_y(on.p)
	var u := Vector3(on.p.x, y, on.p.y)
	kam.near = .3
	if t < 7.0:
		var k := smoothstep(0.0, 7.0, t)
		kam.fov = 48
		kam.look_at_from_position(u + Vector3(14.0, 30.0, -46.0).lerp(Vector3(9.0, 11.0, -20.0), k), u + Vector3(0, 1.0, 6.0))
	else:
		var k := (t - 7.0) / (DIS_SN - 7.0)
		kam.fov = 52
		var sars := sin(t * 31.0) * .025
		kam.look_at_from_position(u + Vector3(8.0 - k * 1.5, 1.6 + sars, -8.0 + k * 9.0), u + Vector3(0, 1.3, 1.0 + k * 3.0))

func _icerisi(an: float, dt: float) -> void:
	for i in s.konvoy.zirhlar.size(): s.konvoy.zirhlar[i].p = _yol_z[i]
	var yolda := an < FREN
	var sars := (sin(t * 13.0) * .012 + sin(t * 29.0) * .006 + maxf(0.0, sin(t * 1.9)) * sin(t * 23.0) * .018) * (1.0 if yolda else maxf(0.0, 1.0 - (an - FREN) / 1.2))
	# Frende herkes öne savrulur, sonra oturur.
	var fren := 0.0
	if an > FREN and an < FREN + 1.6: fren = sin((an - FREN) * 5.0) * exp(-(an - FREN) * 2.2)
	_rampa.rotation.x = 1.9 * smoothstep(KAPI + .4, KAPI + 1.8, an)
	_isik.light_energy = 3.0 + 1.5 * smoothstep(KAPI + .4, KAPI + 1.8, an)
	if an >= KAPI and an - dt < KAPI:
		Ses.efekt("kilit", .9)
		Ses.efekt("mentese", .8, .4)
	for i in _adam.size():
		var a: Dictionary = _adam[i]
		var r: KomandoRig = a.d
		var sira: float = IN + (_adam.size() - 1 - i) * INIS      # kapıya en yakın olan önce
		var x: float = an - sira
		var otur_yon: float = a.yaw
		if x < .45:
			var kalk := smoothstep(0.0, .45, x)
			r.otur(kalk, sars * (1.0 + i % 3 * .4), sin(t * (.9 + i * .13) + a.faz) * .025, t * .7 + a.faz)
			r.position = a.bas + Vector3(0, 0, -fren * .1)
			r.rotation.y = otur_yon
			_yuz(a, i, _bakis(i), an, dt)
			r.uygula()
			continue
		if x - dt <= .45: Ses.efekt("ekipman", .35)
		if x >= .9 and x - dt < .9: Ses.efekt("basamak", .8)
		if x >= 1.75 and x - dt < 1.75: Ses.efekt("inis", .8)
		var kapi := Vector3(0, 0, BOY - .1)
		var orta := Vector3(0, 0, a.bas.z + .25)      # önce koridora çıkar, sonra kapıya yürür
		if x < 1.4:
			var k := smoothstep(.45, 1.4, x)
			var p: Vector3 = a.bas.lerp(orta, k * 2.0) if k < .5 else orta.lerp(kapi, k * 2.0 - 1.0)
			var yon: Vector3 = (orta - a.bas) if k < .45 else (kapi - orta)
			var yol: float = a.bas.distance_to(orta) * minf(1.0, k * 2.0) + orta.distance_to(kapi) * maxf(0.0, k * 2.0 - 1.0)
			r.position = p
			r.rotation.y = lerp_angle(r.rotation.y, atan2(-yon.x, -yon.z), minf(1.0, dt * 10.0))
			r.durus(yol, .8, 0.0)
			r.kalca.y -= .1
			r.egim += .22      # alçak tavan
		else:
			# Rampadan aşağı atlar.
			var k := clampf((x - 1.4) / .7, 0.0, 1.0)
			r.rotation.y = PI
			r.position = kapi + Vector3(0, -k * .66 + sin(k * PI) * .18, k * 2.2)
			r.durus(.4, 0.0, 0.0)
			r.kalca.y -= sin(k * PI) * .2
			for f in 2: r.ayak[f].y += sin(k * PI) * .25
			r.visible = x < 2.2
		r.bas_yaw = 0.0
		r.agiz = 0.0
		r.uygula()
	var konusur := _konusan >= 0 and t < _soz_bit and an < IN
	_ad.visible = konusur and _adam[_konusan].d.position.distance_to(KOLTUK) > 2.1      # burnunun dibinde ad koca görünür
	if konusur:
		_ad.text = TIM[_konusan][2]
		_ad.position = _adam[_konusan].d.position + Vector3(0, 1.62, 0)
	# Oyuncu kendi bakmıyorsa başı konuşana doğru hafifçe döner.
	if t - _elle > 3.0 and an < CIK:
		var h := 0.0
		if konusur:
			var f: Vector3 = _adam[_konusan].bas - Vector3(KOLTUK.x, 0, KOLTUK.z)
			h = clampf(angle_difference(PI, atan2(-f.x, -f.z)) * .8, -.45, .45)
		_yaw = lerp_angle(_yaw, h, minf(1.0, dt * 2.5))
	var goz := IC + KOLTUK + Vector3(0, sars, fren * .14)
	var bakis := Basis.from_euler(Vector3(_egim, _yaw + PI, 0))
	kam.near = .06
	kam.fov = 90 if get_viewport_rect().size.y > get_viewport_rect().size.x else 68      # dar ekranda iki sıra da görünsün
	if an < CIK: kam.look_at_from_position(goz, goz - bakis.z)
	else:
		# Koltuktan kalkıp rampadan iner: önce botlar, sonra ufuk.
		var k := smoothstep(CIK, SON - .3, an)
		var p := goz.lerp(IC + Vector3(0, 1.35, .9), minf(1.0, k * 2.2)).lerp(IC + Vector3(0, .75, BOY + 2.4), maxf(0.0, k * 2.0 - 1.0))
		var bk := IC + Vector3(0, .3, BOY + 3.0 + maxf(0.0, k - .6) * 12.0)
		kam.look_at_from_position(p, bk)

func _gui_input(e: InputEvent) -> void:
	if t < DIS_SN: return
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_yaw = clampf(_yaw + e.relative.x * .006, -1.7, 1.7)
		_egim = clampf(_egim + e.relative.y * .005, -.9, .45)
		_suruk += e.relative.length()
		_elle = t
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if e.pressed: _suruk = 0.0
		elif _suruk < 12.0: _konus(e.position)

## Dokunulan komando kısa bir şey söyler.
func _konus(p: Vector2) -> void:
	for a in _adam:
		if not a.d.visible or t - _ek >= IN: continue
		var bas: Vector3 = a.d.global_position + Vector3(0, 1.2, 0)
		if kam.is_position_behind(bas) or kam.unproject_position(bas).distance_to(p) > get_viewport_rect().size.y * .09: continue
		_soyle(a.no, -2, a.soz[int(t) % a.soz.size()])
		return

func bitir() -> void:
	if _bitti: return
	for i in s.konvoy.zirhlar.size(): s.konvoy.zirhlar[i].p = _yol_z[i]
	Ses.sus()
	_kok.queue_free()
	kam.near = .4
	super()
