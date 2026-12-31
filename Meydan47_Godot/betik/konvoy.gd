class_name Konvoy
extends RefCounted
## VIP koruma: konvoy yolda ilerler, önü kesilir, iki taraf araçların arkasından çatışır.
## Konuk bir konuttan ötekine gider: yolda konvoyun sırasını, hızını ve aralığını oyuncu belirler; pusunun yeri
## bilinmez. Pusuda ekiplerin duruşunu seçer, sis atar, destek ve helikopter çağırır, yolu açıp konvoyu kaçırır.

const KESEN_HA := -2.45           # yolu enine kesen kamyonun açısı
const PUSU_Z := 0.0               # makam aracı buraya varınca pusu patlar
const KESEN_Z := -46.0            # yolu kesen kamyonun durduğu yer
const HIZ := 8.0
const BINEK := [0, 8, 9, 18, 22, 32, 36]      # kapısı yana açılan araçlar; motosiklet ve zırhlıya kapı takılmaz
# Yoldaki sürüş: ad, hız, pusu patladığında öndeki aracın yeri (dikkatli giden geride durur).
const SURUS := [["Normal", 8.0, -8.0], ["Hızlı", 13.0, -12.0], ["Dikkatli", 5.5, -2.0]]
const ARALIK := [["Sıkı", 7.5], ["Açık", 10.0]]
const HABERLER := ["Merkez: güzergâh şimdilik temiz.", "Merkez: güzergâhta silahlı bir grup ihbarı var, yeri belli değil.",
	"Kontrol noktası geçildi. Trafik ekibi yolu açtı.", "Öncü: ileride hareketlilik yok. Gözünüzü açık tutun."]
const MENZIL := 30.0
const MAKAM := 36                 # makam aracının modeli (sivil binek)
const PUSU_SAYI := 10
const BOMBA_ARA := 7.0
const BOMBA_R := 3.4
const TAKVIYE_SAYI := 8
const TAKIP_SAYI := 4             # konvoy ayrılınca artçıya yüklenen yeni saldırgan
const TAKVIYE_AN := 16.0          # pusudan bu kadar sonra arkadan ikinci grup gelir
const DESTEK_BEKLE := 18.0
const SIS_BEKLE := 26.0
const SIS_SN := 12.0
const HELI_SN := 22.0
const BOS_SN := 1.2              # kimseyi göremeyen görevli bu kadar sonra yardıma gider

var s                              # Saha
var harita := "otoban"             # otoban · dag · kopru (betik/yol.gd)
var yan := 1.0                     # pusunun yan kolu: 1 doğu, -1 batı, 0 yalnız ön ve arka
var bombali := false
var bombalar: Array = []           # {bas, son, t, dugum}
var _bomba_bek := 8.0
var _gelen: Dictionary = {}        # arkadan yetişen saldırgan aracı
var evre := "yol"                  # yol · pusu · binis · kacis
var uzun := false                  # iki konut arası tam yolculuk (yalnız VIP koruma)
# Pusunun biçimi her seferinde kurayla: yol kesme, önce yol kenarı bombası, ya da yanında keskin nişancı.
const PUSU_TURLERI := ["kesme", "bomba", "nisanci"]
const EYP_R := 9.0                  # sıkı düzende yandaki araç da bu yarıçapa girer, açık düzende girmez
var tur := "kesme"
var varis := -96.0                 # diğer konut: konvoyun kurtulduğu yer
var oncu_z := -8.0                 # konvoyun başının olması gereken yer
var kenar := 0.0                   # yola çıkmadan konvoyun beklediği şerit: konutun önü
var konut_x := 0.0                 # konut kapısı; bahçe duvarı bunun 6,6 m yol tarafında, asfaltın dışında
var yol_sonu := 130.0              # haritanın güney ucu
var surus_no := 0
var aralik_no := 0
var duzen_iste := false            # arayüz konvoy düzeni penceresini açsın
var kamera_iste := false           # pusu patladı: kamera geniş açıya geçsin
var toren: Toren = null
var yol_sozleri := false           # kısa açılıştan sonra araç içi konuşmaların kalanı yolda duyulur
var _soz_no := 0
var _soz_sn := 0.0
var _sivil: Array = []             # karşı şeritte akan trafik (yalnız otoban)
# [konvoy başı bu z'ye gelince, konuşan, söz]; sesleri ses/konusma içindedir
const YOL_SOZLERI := [[285.0, "koruma", "Evet, ben de fark ettim. Biraz garip."],
	[255.0, "telsiz", "Merkezden tüm birimlere, konvoy hareket halinde. Herhangi bir olumsuzluk var mı?"],
	[206.0, "koruma", "Şu an için herhangi bir olumsuzluk görünmüyor, devam ediyoruz."],
	[173.0, "arka", "Başkanımız araçta, her şey yolunda."],
	[146.0, "surucu", "Şu virajı geçtik mi yol biraz daha açılıyor."],
	[66.0, "koruma", "Bir dakika… Yavaşla."],
	[48.0, "surucu", "Ne oldu?"],
	[37.0, "koruma", "İleride bir şey var. Dur, dur!"]]
# Pusudan önceki araç içi sinematik yalnız arayüzde istenir (botlarda yoktur).
const FILM_AN := 6.0              # yola çıktıktan bu kadar sonra araç içine geçilir
var yol_sn := 0.0
var film_iste := false
var film_bekle := false
var bildir := false                # film bitti, pusu başlayınca görev güncellemesi gösterilsin
var supheli: Array = []            # filmde yol kenarında oyalananlar
var _kapilar: Array = []           # pusuda açılan araç kapıları: [düğüm, yön]
var _kapi_an := 0.0
var _haber_sn := 7.0
var _haber_no := 0
var _saldiran: Array = []          # pusuda yolun ilerisinden sürüp gelen araçlar; durunca içindekiler iner
var makam: Dictionary = {}
var makam_can := 100.0
var kesen: Dictionary = {}
var dusman: Array = []             # {p, yol, can, bek, ates_an, kesici, gorunur}
var ileri := false                 # false: siperde bekle · true: üstlerine yürü
var odak = null                    # oyuncunun işaretlediği saldırgan
var destek_kalan := 2
var _destek_bek := 0.0
var _sis_bek := 0.0
var _dagil_bek := 0.0
var sis_sn := 0.0
var heli_sn := 0.0
var _heli: Dictionary = {}
var _heli_bek := 0.0
var heli_hak := 2
var pusu_sn := 0.0
var _takviye_geldi := false
var engeller: Array = []           # saldırgan araçları: [yer, açı, yarı boyut, yükseklik]
var _konvoy: Array = []            # yola çıkan kendi araçların, makam dahil
var artci: Dictionary = {}         # yol açılınca geride kalıp kaçışı koruyan araç
var artci_toplam := 0             # geride kalan ekibin mevcudu
var _binecek: Array = []           # [ekip, bineceği araç]
var _gidecek: Array = []           # binenlerle birlikte yola çıkacak araçlar
var _binis_sn := 0.0

func _init(saha, o := {}) -> void:
	s = saha
	harita = o.get("harita", "otoban")
	bombali = o.get("bomba", false)
	yan = {"otoban": 1.0, "dag": -1.0, "kopru": 0.0}[harita]
	uzun = not (self is Harekat or self is Miting)
	if uzun:
		# Pusu yolun neresinde belli değil: hem gidiş hem kalan yol her seferinde farklıdır.
		if harita == "dag" and randf() < .5: yan = -yan      # otobanda sağ taraf orta refüje denk gelirdi
		oncu_z = -8.0 + randf_range(440.0, 500.0)      # film pusuya 430 m kala başlar
		yol_sonu = oncu_z + 100.0
		varis = -randf_range(100.0, 190.0)
		kenar = {"otoban": 8.0, "dag": 3.5, "kopru": 5.5}[harita]
		konut_x = {"otoban": 20.8, "dag": 17.0, "kopru": 18.6}[harita]
		kenar += Yol.kay(self, oncu_z)      # konut virajın gerisinde
		konut_x += Yol.kay(self, oncu_z)
		tur = PUSU_TURLERI.pick_random()

# --- Kuruluş -----------------------------------------------------------------

## Araçlar gönderildikten sonra hepsi tek sıraya dizilir; saldırganlar pusu patlayınca yolun ilerisinden gelir.
## Saha silinirken karşılıklı başvurular koparılır; yoksa görev her kapanışta bellekte kalır.
func birak() -> void:
	toren = null

func kur() -> void:
	var sira: Array = s.araclar.filter(func(a): return not a.hava)
	makam = _arac(MAKAM, Vector2(0, 0), 0.0)
	makam.makam = true
	makam.dugum.mesh = Modeller.arac(97)      # uzun, siyah, krom ve forslu
	makam.lamba = 97                          # parıltı ve çevre ışığı sivil aracın tepe lambasından gelmesin
	sira.insert(mini(1, sira.size()), makam)
	_konvoy = sira
	for i in sira.size():
		var a: Dictionary = sira[i]
		a.p = Vector2(kenar, oncu_z + i * ARALIK[aralik_no][1])
		a.hp = a.p
		a.onc = a.p
		a.ha = 0.0
		a.hz = 0.0
		a.yol = []
		a.dugum.position = Vector3(a.p.x, 0, a.p.y)
		a.dugum.rotation.y = 0.0
	s.araclar.append(makam)
	kesen = _arac(13, Vector2(0, KESEN_Z - 70.0), PI)
	s.araclar.append(kesen)
	# Saldırgan araçlarının duracağı yerler. [araç yeri, açısı, görünüm, adamlar, yolu kesiyor, uzak]
	var diz: Array = []
	if yan != 0:
		diz = [[Vector2(yan * 4.4, -38), PI / 2, 9, [Vector2(yan * 1.7, -38.9), Vector2(yan * 7.2, -38.9)], true, false],
			[Vector2(-yan * 4.4, -39), PI / 2, 23, [Vector2(-yan * 1.7, -39.9), Vector2(-yan * 7.2, -39.9)], true, true],
			[Vector2(yan * 8.8, -13), 0.0, 16, [Vector2(yan * 9.3, -16.0), Vector2(yan * 9.3, -10.0)], false, false],
			[Vector2(yan * 9.2, -3), .15, 2, [Vector2(yan * 9.7, -6.0), Vector2(yan * 9.7, .0)], false, false],
			[Vector2(yan * 8.8, 8), -.1, 30, [Vector2(yan * 9.3, 5.0), Vector2(yan * 9.3, 11.0)], false, false]]
	else:
		diz = [[Vector2(-4.8, -30), PI / 2, 9, [Vector2(-7.7, -30.9), Vector2(-4.8, -31.8), Vector2(-1.9, -30.9)], true, false],
			[Vector2(4.8, -30), PI / 2, 23, [Vector2(7.7, -30.9), Vector2(4.8, -31.8), Vector2(1.9, -30.9)], true, false],
			[Vector2(-6.0, -36), PI / 2, 16, [Vector2(-8.9, -36.9), Vector2(-3.1, -36.9)], true, true],
			[Vector2(6.0, -36), PI / 2, 2, [Vector2(8.9, -36.9), Vector2(3.1, -36.9)], true, true]]
	for x in diz:
		# Yanda duracaklar düz gelir; yolu kapatacaklar sonradan gelip son metrelerde enine kayar.
		var yol_: float = (75.0 if absf(x[0].x) < 5.0 else 95.0) if x[4] else 70.0
		var bas: Vector2 = x[0] - Vector2(0, yol_)
		var arac_: MeshInstance3D = s._dekor(Doga.trafikte(x[2]), bas, PI)
		arac_.visible = false
		var adamlar: Array = []
		for p in x[3]:
			var d := _dusman(p)
			d.kesici = x[4]
			d.uzak = x[5]
			adamlar.append(d)
		_saldiran.append({"dugum": arac_, "p": bas, "hedef": x[0], "aci": x[1], "enine": x[4], "adamlar": adamlar})
	s.toplam = PUSU_SAYI + TAKVIYE_SAYI
	kesen.dugum.visible = false
	toren = Toren.new(self)
	toren.kur()
	if uzun and harita == "otoban": _trafik_kur()

## Karşı yönde farklı hızlarda giden sivil araçlar; konvoyun şeridi boş kalır.
func _trafik_kur() -> void:
	for i in 9:
		var serit := -14.0 if i % 2 else -20.5
		var z := lerpf(-200.0, oncu_z + 60.0, (i + randf() * .6) / 9.0)
		var d: MeshInstance3D = s._dekor(Doga.trafikte(i * 7 + 2), Vector2(serit + Yol.kay(self, z), z), PI)
		_sivil.append([d, serit, z, (13.0 if i % 2 else 17.0) + randf_range(-1.5, 1.5)])

func trafik(dt: float) -> void:
	for x in _sivil:
		x[2] += x[3] * dt
		if x[2] > yol_sonu - 10.0: x[2] -= yol_sonu + 220.0
		x[0].position = Vector3(x[1] + Yol.kay(self, x[2]), 0, x[2])
		x[0].rotation.y = PI + Yol.yonu(self, x[2])

## Kısa açılışta söylenmeyen replikler, konvoy ilgili yere gerçekten yaklaşınca sırayla duyulur.
func _yol_sozu(dt: float) -> void:
	_soz_sn -= dt
	if _soz_no >= YOL_SOZLERI.size() or oncu_z > YOL_SOZLERI[_soz_no][0] or _soz_sn > 0.0: return
	var x: Array = YOL_SOZLERI[_soz_no]
	_soz_no += 1
	# Hızlı gidişte geride kalan söz atlanır.
	if _soz_no < YOL_SOZLERI.size() and oncu_z <= YOL_SOZLERI[_soz_no][0]: return
	if x[1] in ["telsiz", "arka"]: Ses.telsiz()
	_soz_sn = maxf(1.4, Ses.konus(x[1], x[2]) + .2)
	s.soyle("%s: %s" % [KonvoySinema.AD[x[1]], x[2]], _soz_sn + .6)

## Konvoyda bir aracı öne (-1) ya da arkaya (+1) alır. Yoldaysa araçlar yan şeritten geçerek yer değiştirir.
func tasi(i: int, yon_: int) -> void:
	var j := i + yon_
	if i < 0 or j < 0 or i >= _konvoy.size() or j >= _konvoy.size(): return
	var a: Dictionary = _konvoy[i]
	_konvoy[i] = _konvoy[j]
	_konvoy[j] = a

## Henüz yola çıkılmadıysa araçlar yeni sıraya hemen dizilir.
func dizil() -> void:
	for i in _konvoy.size():
		var a: Dictionary = _konvoy[i]
		a.p = Vector2(kenar, oncu_z + i * ARALIK[aralik_no][1])
		a.hp = a.p
		a.onc = a.p
		a.dugum.position = Vector3(a.p.x, 0, a.p.y)
	s.konvoy_tasi()
	if toren != null: toren.yerlestir()

## Yoldaki araç kendi sırasındaki yere yanaşır; yeri uzaksa sol şeride çıkıp geçer.
func _konvoyda(a: Dictionary, dt: float) -> void:
	var i := 0
	while i < _konvoy.size() and not is_same(_konvoy[i], a): i += 1
	var hedef_z: float = oncu_z + i * ARALIK[aralik_no][1]
	var fark: float = a.p.y - hedef_z
	var v: float = SURUS[surus_no][1]
	a.yol = [Vector2((3.0 if absf(fark) > 3.0 else 0.0) + Yol.kay(self, a.p.y - 9.0), a.p.y - 9.0)]
	s._surus(a, clampf(v + fark * 1.2, 0.0, v + 7.0), dt)

func hiz_degis() -> void:
	surus_no = (surus_no + 1) % SURUS.size()
	s.soyle(["Normal seyir.", "Hızlı gidiliyor: pusuya daha yakın girersiniz ama saldırganlar hazırlıksız yakalanır.", "Dikkatli seyir: öncü yol kenarındaki düzeneği fark edebilir, pusuda konvoy daha geride durur."][surus_no], 4)

func aralik_degis() -> void:
	aralik_no = 1 - aralik_no
	s.soyle("Araçlar arası açıldı: yol kenarı bombası yalnız öndeki aracı vurur." if aralik_no == 1 else "Sıkı düzen: ekipler birbirini daha iyi korur.", 4)

func _arac(tip: int, p: Vector2, ha: float) -> Dictionary:
	var a := {"tip": tip, "p": p, "hp": p, "onc": p, "ha": ha, "yol": [], "hz": 0.0, "su_sn": 0.0, "su_hedef": Vector3.ZERO, "yon": 0.0, "indi": false, "hava": false, "su": false, "bek": 0.0, "gaz": 0.0, "hareket": false,
		"no": 1, "yuk": 0.0, "dugum": null, "destek": false, "sira": s.araclar.size(), "pusu_arac": true}
	a.dugum = s._arac_dekor(tip, p, ha)
	return a

func _dusman(p: Vector2) -> Dictionary:
	return {"p": p, "hedef_yer": p, "yol": [], "can": 100.0, "bek": randf_range(.6, 2.0), "ates_an": -9.0, "kesici": false, "no": randi() % 1000, "yon": 0.0, "nisan": p + Vector2(0, 1), "uzak": false}

# --- Adım --------------------------------------------------------------------

func arac_adimi(a: Dictionary, dt: float) -> void:
	if a.hava:
		if a == _heli: _heli_ucus(a, dt)
		return
	if evre == "yol" and uzun and _konvoy.any(func(o): return is_same(o, a)): return _konvoyda(a, dt)
	var v := HIZ if evre != "pusu" else 18.0 if a == kesen else 7.0
	if evre == "yol" and s.asama == "son": v = 0.0
	s._surus(a, v, dt)
	# Destek zırhlısı yerine varınca timi iner.
	if a.get("destek_timi", false) and not a.indi and a.yol.is_empty():
		a.indi = true
		var n: int = mini(6, Oyun.veri.koltuk[a.tip])
		if n <= 0 or evre == "kacis": return
		_siper(s._ekip_kur("koruma" if a.tip == 18 else Oyun.veri.ekip[a.tip], n, a.p + Vector2(1.8, 0), a), a.p)
		Ses.telsiz()

func adim(dt: float) -> void:
	if s.asama == "son": return
	trafik(dt)
	if evre != "yol" and not _saldiran.is_empty(): _surup_gel(dt)
	match evre:
		"yol":
			if film_bekle: return
			yol_sn += dt
			if film_iste and uzun and yol_sn >= FILM_AN:
				film_bekle = true
				return
			oncu_z -= SURUS[surus_no][1] * dt
			if yol_sozleri: _yol_sozu(dt)
			_haber_sn -= dt
			if _haber_sn <= 0 and oncu_z > 60.0:
				_haber_sn = 11.0
				s.soyle(HABERLER[_haber_no % HABERLER.size()], 4)
				_haber_no += 1
				Ses.telsiz()
			if oncu_z <= SURUS[surus_no][2]: _pusu()
		"pusu": _catisma(dt)
		"binis":
			_catisma(dt)
			if s.asama != "son": _bin(dt)
		"kacis":
			_catisma(dt)
			if makam.p.y <= varis + 4:
				s.soyle("Konuk diğer konuta ulaştı.", 5)
				s._sonuc(true)

## Sinematik bitti (ya da geçildi): araçlar pusu yerinde, pusu hemen patlar.
func film_bitti() -> void:
	film_iste = false
	film_bekle = false
	supheli = []
	oncu_z = SURUS[surus_no][2]
	bildir = true
	_pusu()
	# Filmde görülen araçlar ve adamlar oldukları yerde kalır: yeniden sürüp gelmezler.
	for x in _saldiran.duplicate():
		x.p = x.hedef
		_vardi(x, true)
	kesen.yol = []
	kesen.p = Vector2(.5, KESEN_Z)
	kesen.ha = KESEN_HA
	kesen.dugum.position = Vector3(kesen.p.x, 0, kesen.p.y)
	kesen.dugum.rotation.y = KESEN_HA

## Ekipler inerken eskort araçlarının kapıları açılır.
func _kapilari_ac() -> void:
	_kapi_an = s._zaman
	for a in _konvoy:
		if not a.tip in BINEK: continue
		var en: float = s._olcu(a.tip).x * .5
		for yon_ in [-1.0, 1.0]:
			# Yalnız ön kapılar açılır: iki kapı açılınca siperdeki görevli arada sıkışıp kalmış görünüyordu.
			var n := Toren.kapi_kur(1.0)
			n.position = Vector3(yon_ * (en - .04), 0, -.7)
			n.visible = false
			a.dugum.add_child(n)
			_kapilar.append([n, yon_])

func _pusu() -> void:
	evre = "pusu"
	if uzun: _kapilari_ac()
	s.baslat()
	if yol_sozleri: Ses.konus("koruma", "Pusu! Pusu var!")
	for a in _konvoy:
		a.yol = []
		a.hz = 0.0
	kamera_iste = true
	kesen.dugum.visible = true
	for x in _saldiran: x.dugum.visible = true
	kesen.yol = [Vector2(-2.0, KESEN_Z - 3.0), Vector2(.5, KESEN_Z)]
	s.soyle("PUSU! Yol kesildi, %s ateş açılıyor. Ekipler araçların arkasına iniyor." % ("iki uçtan" if yan == 0 else "önden ve yandan"), 5)
	Ses.siren()
	Ses.gurultu("silah", .5, .3, .9)
	_ekipleri_indir()
	match tur:
		"bomba": _eyp()
		"nisanci": _nisanci_kur()

## Yol kenarına döşenmiş bomba öndeki aracın yanında patlar. Dikkatli giden öncü çoğu zaman önceden görür.
func _eyp() -> void:
	var on: Dictionary = _konvoy[0]
	if surus_no == 2 and randf() < .75:
		s.soyle("Dikkatli seyir işe yaradı: öncü yol kenarındaki düzeneği gördü, bomba boşa gitti!", 6)
		return
	var p: Vector2 = on.p + Vector2(2.2 if yan >= 0 else -2.2, 0)
	s._patla(p)
	for i in 30: s.efekt.at("duman", s.efekt.v3(p, .6), s.efekt.rast(3.0) + Vector3(0, 2.2, 0), randf_range(1.2, 3.0), 1.2, 4.0, Color(.16, .14, .12, .65), 0, .05, .3, .2)
	s.soyle("YOL KENARINDA BOMBA! Öndeki araç vuruldu.", 5)
	for e in s.ekipler:
		var arac: Dictionary = e.kaynak if e.kaynak != null else makam
		if arac.p.distance_to(on.p) >= EYP_R: continue
		for u in e.u: if randf() < .4: _koruma_vur(u, 55.0)
	if is_same(on, makam): _makam_vur(30.0)
	elif makam.p.distance_to(on.p) < EYP_R: _makam_vur(14.0)

## Uzaktaki keskin nişancı makamı döver: işaretlenmeden zor vurulur, sis görüşünü keser.
func _nisanci_kur() -> void:
	var d := _dusman(Vector2(-10.6 if yan >= 0 else 10.6, -43.0))
	d.nisanci = true
	d.uzak = true
	d.bek = 6.0
	Ses.saha("vip_nisanci")
	dusman.append(d)
	s.toplam += 1

func nisanci_sag() -> bool: return canli().any(func(d): return d.get("nisanci", false))

## Saldırgan araçları hızla gelir, frene basıp yerinde durur; adamlar o zaman iner.
func _surup_gel(dt: float) -> void:
	for x in _saldiran.duplicate():
		var kalan: float = x.hedef.y - x.p.y
		x.p.y = minf(x.hedef.y, x.p.y + minf(26.0, sqrt(2.0 * 18.0 * maxf(0.0, kalan)) + 1.5) * dt)
		x.dugum.position = Vector3(x.p.x, 0, x.p.y)
		# Güneye bakarak gelir; yolu kapatan son 9 metrede direksiyon kırıp yan döner.
		var son: float = PI + x.aci if not x.enine else PI / 2
		x.dugum.rotation.y = lerp_angle(PI, son, smoothstep(9.0, 0.0, kalan) if x.enine else smoothstep(6.0, 0.0, kalan))
		if x.hedef.y - x.p.y > .05: continue
		s.efekt.toz(s.efekt.v3(x.hedef, .2), Vector3(0, .8, 0), 8, Color(.75, .72, .66, .5), .9)
		Ses.gurultu("silah", .3, .4, .8)
		_vardi(x, false)

## Araç yerine vardı: içindekiler iner. hazir: film zaten göstermişti, adamlar yerlerinde bekliyor.
func _vardi(x: Dictionary, hazir: bool) -> void:
	_saldiran.erase(x)
	x.dugum.visible = true
	x.dugum.position = Vector3(x.hedef.x, 0, x.hedef.y)
	x.dugum.rotation.y = PI / 2 if x.enine else PI + x.aci
	_engel_ekle(x.dugum, x.hedef, x.aci)
	for d in x.adamlar:
		var yer: Vector2 = d.p
		d.hedef_yer = yer
		if not hazir:
			d.p = x.hedef + (yer - x.hedef) * .4      # kapıdan iner, yerine koşar
			d.yol = [yer]
		d.bek = randf_range(.3, 1.0) + (1.0 if surus_no == 1 or hazir else 0.0)
		dusman.append(d)

## Yolu kesenlerin hepsi gelip inmiş ve susturulmuş mu?
func on_temiz() -> bool: return _saldiran.is_empty() and onde().is_empty()

## Makamın yakın koruması ve konvoydaki araçların ekipleri araçların siperine iner.
func _ekipleri_indir() -> void:
	var yakin: Dictionary = s._ekip_kur("koruma", 6, makam.p + Vector2(1.8, 0))
	_siper(yakin, makam.p)
	for a in _konvoy:
		if a == makam: continue
		var n: int = mini(6, Oyun.veri.koltuk[a.tip])
		if n <= 0: continue
		a.indi = true
		var e: Dictionary = s._ekip_kur("koruma" if a.tip == 18 else Oyun.veri.ekip[a.tip], n, a.p + Vector2(1.8, 0), a)
		_siper(e, a.p)

## Bir aracın siper yerleri, iyiden kötüye: açık kapıların ardı, arka tamponun gerisi, onun arkası. [yer, kapıda mı]
func _yerler(a: Dictionary, p: Vector2) -> Array:
	var o: Vector2 = Vector2(2.02, 5.8) if is_same(a, makam) else s._olcu(a.tip)
	var en: float = o.x * .5
	var arkasi: float = o.y * .5 + .65      # gövdenin dışı: daha yakını araç kişiyi geri iter
	var k := -yan if yan != 0 else -1.0     # korunan yan
	var l: Array = []
	if a.tip in BINEK and not is_same(a, makam):
		for x in [k, -k]:
			l.append([p + Vector2(x * (en + .5), .3), true])      # açık ön kapının gerisi
	for x in [k * .55, -k * .55]: l.append([p + Vector2(x, arkasi), false])
	if not a.tip in BINEK or is_same(a, makam):
		for z in [-.9, .9]: l.append([p + Vector2(k * (en + .55), z), false])
	for x in [k * .8, -k * .2]: l.append([p + Vector2(x, arkasi + .8), false])
	return l

## Ekip, aracını saldırganla arasına alıp dizilir; ileri emrinde en yakın saldırgana doğru açılır.
func _siper(e: Dictionary, merkez: Vector2) -> void:
	for i in e.u.size():
		var u: Dictionary = e.u[i]
		if u.yere or u.has("arka") and not ileri: continue
		u.kapida = false
		var x := -yan if yan != 0 else (-1.0 if i % 2 == 0 else 1.0)
		# Aracın iki ucunda, korunan tarafta: ateş ederken gövdenin üstünden değil köşesinden bakarlar.
		var arac: Dictionary = e.kaynak if e.kaynak != null else makam
		var yarim: float = (5.8 if is_same(arac, makam) else s._olcu(arac.tip).y) * .5
		var yer := merkez + Vector2(x * (.5 + .75 * ((i / 2) % 3)), (1.0 if i % 2 else -1.0) * (yarim + .25 + (i / 4) * .35))
		if yan == 0: yer.x = merkez.x + (-1.0 if i % 4 < 2 else 1.0) * (.7 + (i / 4) * .9)
		if uzun and not ileri:      # kapının ardı ve bagajın gerisi: açıkta duran olmaz
			var l := _yerler(arac, merkez)
			var x_: Array = l[i % l.size()]
			yer = x_[0]
			u.kapida = x_[1]
		u.siper = not ileri
		if ileri:
			var h = _en_yakin(u.p)
			if h != null: yer = u.p.move_toward(h.p, maxf(0.0, u.p.distance_to(h.p) - 9.0))
		u.yol = [Vector2(clampf(yer.x, -12, 12), yer.y)]
		_kose_don(u, arac)

## Aracın öte yanına geçecekse köşesinden dolanır: çaprazdan yürüyen köşeye takılıp kalıyordu.
func _kose_don(u: Dictionary, arac: Dictionary) -> void:
	var yer: Vector2 = u.yol[-1]
	var yarim: float = (5.8 if is_same(arac, makam) else s._olcu(arac.tip).y) * .5
	var en: float = (2.02 if is_same(arac, makam) else s._olcu(arac.tip).x) * .5 + .75
	var yanda: float = u.p.x - arac.p.x
	if absf(u.p.y - arac.p.y) < yarim and absf(yanda) > .5 and signf(yanda) != signf(yer.x - arac.p.x):
		var uc: float = arac.p.y + signf(yer.y - arac.p.y) * (yarim + .7)
		u.yol.push_front(Vector2(arac.p.x - signf(yanda) * en, uc))
		u.yol.push_front(Vector2(arac.p.x + signf(yanda) * en, uc))

## Yakınında silahlı kalmayan ekip başka araca yığılı durmaz: kendi aracının siperine döner.
func _araclara_don() -> void:
	if evre != "pusu" or ileri: return
	for e in s.ekipler:
		var merkez: Vector2 = e.kaynak.p if e.kaynak != null else makam.p
		var l: Array = e.u.filter(func(u): return not u.yere)
		if l.is_empty() or l.any(func(u): return not u.yol.is_empty() or u.p.distance_to(merkez) < 7.0): continue
		if l.any(func(u): return _gorulen(u.p, MENZIL) != null): continue
		_siper(e, merkez)
	if _gelen.get("indi", false) and _arkada().is_empty():      # arka temizlendi: herkes yerine döner
		for u in korumalar(): u.erase("arka")

## Olduğu yerden kimseyi göremeyen görevli beklemez: saldırganı gören en yakın araç siperine koşar.
func _yardima(u: Dictionary) -> void:
	u.bos = 0.0
	var l := canli().filter(func(d): return u.p.distance_to(d.p) < MENZIL * 2.0)
	if l.is_empty(): return
	l.sort_custom(func(a, b): return u.p.distance_squared_to(a.p) < u.p.distance_squared_to(b.p))
	var dolu: Array = korumalar().filter(func(o): return o != u).map(func(o): return o.yol[-1] if not o.yol.is_empty() else o.p)
	for d in l:
		var en = null
		var m := 1e9
		for a in s.araclar:
			if a.hava or a == kesen or a.hz > .5: continue
			# Bir aracın siperine en çok beş kişi sığar: herkes öndeki araca yığılmaz.
			if dolu.filter(func(q): return q.distance_to(a.p) < 4.6).size() >= 5: continue
			for x in _yerler(a, a.p):
				var yer: Vector2 = x[0]
				var uzaklik: float = u.p.distance_to(yer) - (3.0 if x[1] else 0.0)      # kapı ardı öncelikli
				if uzaklik >= m or absf(yer.x) > 12 or yer.distance_to(d.p) > MENZIL - 2.0: continue
				if dolu.any(func(q): return q.distance_to(yer) < .7) or not _hat(yer, d.p).acik: continue
				m = uzaklik
				en = x
		if en != null:
			u.yol = [en[0]]
			u.kapida = en[1]
			return
	if uzun and not ileri: return      # siper yoksa yerinde kalır: açık yolda yürüyen koruma vurulur
	# Uygun siper yoksa en yakın saldırgana doğru açılır.
	var h: Dictionary = l[0]
	# Araç görüşü kapatıyorsa yanına iki adım açılır.
	for x in [2.2, -2.2, 3.8, -3.8]:
		var yer := Vector2(clampf(u.p.x + x, -12.0, 12.0), u.p.y)
		if yer.distance_to(h.p) < MENZIL - 2.0 and not dolu.any(func(q): return q.distance_to(yer) < .7) and _hat(yer, h.p).acik:
			u.yol = [yer]
			return
	if u.p.distance_to(h.p) > 16.0:
		var q: Vector2 = u.p.move_toward(h.p, u.p.distance_to(h.p) - 16.0) + Vector2((u.no % 5 - 2) * 1.5, (u.no % 3 - 1) * 1.6)
		u.yol = [Vector2(clampf(q.x, -12.0, 12.0), q.y)]

func canli() -> Array: return dusman.filter(func(d): return d.can > 0)
func onde() -> Array: return canli().filter(func(d): return d.kesici)

func _en_yakin(p: Vector2):
	var en = null
	var m := MENZIL
	for d in canli():
		var u: float = p.distance_to(d.p)
		if u < m:
			m = u
			en = d
	return en

func korumalar() -> Array:
	var l := []
	for e in s.ekipler:
		for u in e.u: if not u.yere: l.append(u)
	return l

func _engel_ekle(n: MeshInstance3D, p: Vector2, aci: float) -> void:
	var b: Vector3 = n.mesh.get_aabb().size
	engeller.append([p, aci, Vector2(b.x, b.z) * .5, b.y])

## Ateş hattı. Alçak araç, atanın ya da hedefin siperiyse üstünden sıkılır; öteki her araç mermiyi keser.
## Dönen: {acik, son: merminin vardığı yer, yuk: kurşunun yükselmesi gereken boy}
func _hat(bas: Vector2, son: Vector2, haric = null) -> Dictionary:
	var kutular := engeller.duplicate()
	for a in s.araclar:
		if a.hava or haric != null and is_same(a, haric): continue
		var makam_: bool = is_same(a, makam)
		var o: Vector2 = Vector2(2.02, 5.8) if makam_ else s._olcu(a.tip)
		kutular.append([a.p, a.dugum.rotation.y, o * .5, 1.5 if makam_ else float(Modeller.ARAC[a.tip][2]) if Modeller.ARAC.has(a.tip) else 1.1])      # motosikletin kaydı yok: alçak engel
	var en := 2.0
	var yuk := 0.0
	for k_ in kutular:
		var p: Vector2 = k_[0]
		var u: Vector2 = (bas - p).rotated(k_[1])
		var v: Vector2 = (son - p).rotated(k_[1])
		var h: Vector2 = k_[2] - Vector2(.15, .15)
		if Geometry2D.get_closest_point_to_segment(p, bas, son).distance_squared_to(p) > h.length_squared() + .5: continue      # hattın uzağındaki engele bakılmaz
		var t0 := 0.0
		var t1 := 1.0
		var kesti := true
		for i in 2:
			var d: float = v[i] - u[i]
			if absf(d) < .0001:
				if absf(u[i]) > h[i]: kesti = false
				continue
			var a0 := (-h[i] - u[i]) / d
			var a1 := (h[i] - u[i]) / d
			t0 = maxf(t0, minf(a0, a1))
			t1 = minf(t1, maxf(a0, a1))
		if not kesti or t0 > t1: continue
		if k_[3] < 1.75 and (bas.distance_to(p) < 4.6 or son.distance_to(p) < 4.6):
			yuk = maxf(yuk, k_[3] + .12)
			continue
		en = minf(en, t0)
	return {"acik": en > 1.0, "son": son if en > 1.0 else bas.lerp(son, en), "yuk": yuk}

## Mermiyi hattına göre çizer: araca çarpan orada kalır.
func _mermi(bas: Vector2, son: Vector2, h: Dictionary, kirmizi: bool) -> void:
	var y: float = h.yuk
	s.efekt.mermi_izi(s.efekt.v3(bas, maxf(1.38, y + .1)), s.efekt.v3(h.son, maxf(1.15, y)), kirmizi)
	if not h.acik: s.efekt.toz(s.efekt.v3(h.son, 1.0), Vector3(0, 1, 0), 3, Color(.9, .85, .6, .8), .35)
	Ses.gurultu("silah", .28, .35, .5)

## Görülen en yakın saldırgan; işaretlenen görülüyorsa o.
func _gorulen(p: Vector2, menzil: float, haric = null, arkaya := false):
	var l := canli().filter(func(d): return p.distance_to(d.p) < menzil)
	# Arkayı tutanlar önce arkadakilere bakar.
	l.sort_custom(func(a, b): return p.distance_squared_to(a.p) < p.distance_squared_to(b.p) if not arkaya or (a.p.y > p.y) == (b.p.y > p.y) else a.p.y > p.y)
	if odak != null and odak.can > 0 and l.has(odak): l.push_front(odak)
	for d in l: if _hat(p, d.p, haric).acik: return d
	return null

## Zırhlıların uzaktan kumandalı kuleleri; konvoy kaçarken araçlardakiler de camdan ateş eder.
func _arac_atesi(dt: float) -> void:
	for a in s.araclar:
		if a.hava or a == kesen or not a.indi: continue
		var kule: bool = a.tip in Araclar.SILAHLI
		var giden: bool = evre == "kacis" and _gidecek.any(func(o): return is_same(o, a))
		if not kule and not giden: continue
		a.at_bek = a.get("at_bek", randf_range(.2, .8)) - dt
		var h = _gorulen(a.p, MENZIL + (6.0 if kule else 0.0), a)
		if h == null: continue
		a.nisan = h.p      # kule döner
		if a.at_bek > 0: continue
		if kule:
			a.at_bek = .7
			var f: Vector2 = (h.p - a.p).normalized()
			for i in 3: s.efekt.mermi_izi(s.efekt.v3(a.p + f * 1.6, 3.1), s.efekt.v3(h.p + Vector2(randf_range(-.5, .5), randf_range(-.5, .5)), .9), false)
			s.efekt.namlu(s.efekt.v3(a.p + f * 1.6, 3.1), Vector3(f.x, 0, f.y))
			Ses.gurultu("silah", .4, .5, .7)
			if randf() < .3: _dusman_vur(h, 34.0)
		else:
			a.at_bek = randf_range(.5, 1.0)
			var f: Vector2 = h.p - a.p
			var cam: Vector2 = a.p + Vector2(signf(f.x) * 1.15, randf_range(-.8, .8))
			_mermi(cam, h.p, _hat(cam, h.p, a), false)
			s.efekt.namlu(s.efekt.v3(cam, 1.3), Vector3(signf(f.x), 0, 0))
			if randf() < .14: _dusman_vur(h, 34.0)

func _catisma(dt: float) -> void:
	pusu_sn += dt
	_destek_bek = maxf(0, _destek_bek - dt)
	_sis_bek = maxf(0, _sis_bek - dt)
	sis_sn = maxf(0, sis_sn - dt)
	if heli_sn > 0: _heli_ates(dt)
	if bombali: _bombala(dt)
	if not _gelen.is_empty(): _gelen_adim(dt)
	if not _takviye_geldi and pusu_sn >= TAKVIYE_AN and evre == "pusu": _takviye()
	# Bizimkiler ateş eder: işaretlenen saldırgan menzildeyse önce ona.
	_arac_atesi(dt)
	_dagil_bek -= dt
	if _dagil_bek <= 0:
		_dagil_bek = 2.0
		_araclara_don()
	for u in korumalar():
		u.at_bek = u.get("at_bek", randf_range(.3, 1.2)) - dt
		if u.at_bek <= 0 or not u.has("hed") or u.hed == null or u.hed.can <= 0: u.hed = _gorulen(u.p, MENZIL, null, u.has("arka"))
		var h = u.hed
		u.bos = u.get("bos", 0.0) + dt if h == null and u.yol.is_empty() and evre == "pusu" else 0.0
		if h == null:
			u.hd = 99.0
			if u.bos > BOS_SN: _yardima(u)
			# Hedefi görmese de saldırganın geldiği yöne bakar ve silahını doğrultur.
			if u.yol.is_empty():
				var en = null
				for d in canli(): if en == null or u.p.distance_to(d.p) < u.p.distance_to(en.p): en = d
				if en != null: u.yon = atan2(u.p.x - en.p.x, u.p.y - en.p.y)
			continue
		u.hd = u.p.distance_to(h.p)
		var f: Vector2 = h.p - u.p
		if u.yol.is_empty(): u.yon = atan2(-f.x, -f.y)
		if u.at_bek > 0 or not u.yol.is_empty() and not ileri: continue
		u.at_bek = randf_range(.8, 1.5) * (.8 if ileri else 1.0)
		var hat := _hat(u.p, h.p)
		if not hat.acik:
			u.hed = null
			continue
		u.ates_an = s._zaman
		_mermi(u.p, h.p + Vector2(randf_range(-.4, .4), randf_range(-.4, .4)), hat, false)
		# Kamyonun ardındaki yol kesiciler siperden vurulmaz: üstlerine yürümek, helikopter ya da işaretleyip yüklenmek gerekir.
		var isabet: float = (.3 if ileri else .2) * clampf(1.3 - u.hd / MENZIL, .35, 1.0) * (1.6 if h == odak else 1.0)
		if h.uzak and not ileri and h != odak: isabet *= .3
		if randf() < isabet: _dusman_vur(h, 34.0)
	for d in canli():
		s._yuru(d, 3.6, dt)
		d.bek -= dt
		if d.get("nisanci", false):
			d.nisan = makam.p
			d.yon = atan2(d.p.x - makam.p.x, d.p.y - makam.p.y)
			if d.bek <= 0:
				d.bek = randf_range(3.5, 4.5)
				d.ates_an = s._zaman
				if sis_sn > 0: continue
				_mermi(d.p, makam.p, {"acik": true, "son": makam.p, "yuk": 2.2}, true)
				_makam_vur(6.0 * _baski())
				if s.asama == "son": return
			continue
		var hedef = _hedef_sec(d)
		if hedef == null: continue
		var q: Vector2 = makam.p if hedef is String else hedef.p
		d.nisan = q
		var f: Vector2 = q - d.p
		if d.yol.is_empty(): d.yon = atan2(-f.x, -f.y)
		if d.bek > 0 or not d.yol.is_empty() or d.p.distance_to(q) > MENZIL: continue
		d.bek = randf_range(1.1, 2.2)
		# Hedefi araç kapatıyorsa görebildiği birine döner; kimseyi göremiyorsa araca sıkar.
		var haric = makam if hedef is String else null
		var hat := _hat(d.p, q, haric)
		if not hat.acik:
			for u in korumalar():
				if d.p.distance_to(u.p) < MENZIL and _hat(d.p, u.p).acik:
					hedef = u
					q = u.p
					hat = _hat(d.p, q)
					break
		d.ates_an = s._zaman
		_mermi(d.p, q + Vector2(randf_range(-.5, .5), randf_range(-.5, .5)), hat, true)
		if not hat.acik: continue
		var sis := (.35 if sis_sn > 0 else 1.0) * _baski()
		if hedef is String:
			if randf() < .6 * sis: _makam_vur(2.4)
		elif randf() < (.42 if ileri else .17 if evre == "kacis" else .25) * sis: _koruma_vur(hedef, 34.0)      # artçı iyice siner
	if korumalar().is_empty() and evre != "kacis":
		s.neden = "Koruma ekibi etkisiz kaldı, konuk savunmasız."
		s._sonuc(false)
	elif s.saat >= s.limit:
		s.neden = "Destek yetişmeden süre doldu, konuk tahliye edilemedi."
		s._sonuc(false)

## Saldırganların yarısı makam aracını, gerisi en yakın görevliyi hedef alır.
func _hedef_sec(d: Dictionary):
	var uzakta: bool = evre == "kacis" and d.p.distance_to(makam.p) > MENZIL
	if d.no % 2 == 0 and not uzakta: return "makam"
	var en = null
	var m := MENZIL
	for u in korumalar():
		var x: float = d.p.distance_to(u.p)
		if x < m:
			m = x
			en = u
	return en if en != null else "makam"

func _dusman_vur(d: Dictionary, g: float) -> void:
	if d.can <= 0: return
	d.can -= g
	if d.can > 0: return
	d.yol = []
	s.cozulen += 1
	if odak == d: odak = null

func _koruma_vur(u: Dictionary, g: float) -> void:
	u.can -= g * s.plan.get("hasar", 1.0)
	if randf() < .5: Ses.vur("arac_mermi_%d" % (1 + randi() % 3), .5)      # siperdeki araca çarpan
	if u.can > 0: return
	u.can = 0.0
	u.yere = true
	u.yol = []
	s.yarali += 1
	s.soyle("Bir görevli vuruldu!", 3)

func _makam_vur(g: float) -> void:
	if evre == "kacis": g *= .5      # zırhlı makam hareket halinde zor vurulur
	var once := makam_can
	Ses.vur("cam_mermi_%d" % (1 + randi() % 2), .6)
	makam_can -= g
	if once > 50 and makam_can <= 50: s.soyle("Makam aracı ağır hasar alıyor! Sis at, saldırganları sustur.", 4)
	if makam_can <= 0:
		makam_can = 0.0
		s.neden = "Makam aracı delik deşik oldu."
		s._sonuc(false)

func _takviye() -> void:
	_takviye_geldi = true
	_gelen = {"p": Vector2(0, 72), "dugum": s._dekor(Doga.trafikte(9), Vector2(0, 72), 0.0), "indi": false, "z": 34.0}
	for a in _konvoy: _gelen.z = maxf(_gelen.z, a.p.y + 7.0)      # açık düzende konvoyun kuyruğu uzar
	s.soyle("Arkadan bir araç daha geliyor! Destek çağır ya da yolu açıp kaç.", 5)
	Ses.saha("vip_arka_uyari")
	Ses.siren()

## Arkadan gelen araç yolu enine kapatır; içindekiler arkasında siper alır.
func _gelen_adim(dt: float) -> void:
	if _gelen.indi: return
	_gelen.p = _gelen.p.move_toward(Vector2(0, _gelen.z), 16.0 * dt)
	_gelen.dugum.position = Vector3(_gelen.p.x, 0, _gelen.p.y)
	_gelen.dugum.rotation.y = lerp_angle(0.0, PI / 2, smoothstep(_gelen.z + 9.0, _gelen.z, _gelen.p.y))      # frenle birlikte yan döner
	if _gelen.p.y > _gelen.z + .1: return
	_gelen.indi = true
	_engel_ekle(_gelen.dugum, _gelen.p, PI / 2)
	for i in TAKVIYE_SAYI:
		var x := (1.0 if i % 2 else -1.0) * (.6 + (i / 2) % 2 * 1.3)
		var d := _dusman(Vector2(x, _gelen.z + .9))
		d.hedef_yer = Vector2(x, _gelen.z + 1.7 + (i / 4) * 1.3)      # arabayı kendine siper eder
		d.yol = [d.hedef_yer]
		dusman.append(d)
	if uzun: _arkaya_don()

## Arkadan gelenler için ekibin bir bölümü ayrılır: en geridekiler kuyruk aracının iki yanına dizilip arkayı tutar.
func _arkaya_don() -> void:
	if evre != "pusu": return
	var l := korumalar()
	l.sort_custom(func(a, b): return a.p.y > b.p.y)
	var son: Dictionary = makam
	for a in _konvoy: if a.p.y > son.p.y: son = a
	var yarim: float = (5.8 if is_same(son, makam) else s._olcu(son.tip).y) * .5
	var en: float = (2.02 if is_same(son, makam) else s._olcu(son.tip).x) * .5
	for i in mini(8, l.size() * 2 / 5):
		var u: Dictionary = l[i]
		u.arka = true
		u.siper = true
		u.erase("hed")
		u.kapida = false
		var yx := -1.0 if i % 2 else 1.0
		u.yol = [son.p + [Vector2(yx * .55, -yarim - .65), Vector2(yx * (en + .55), -yarim * .5)][(i / 2) % 2] + Vector2(0, -(i / 4) * .8)]
		_kose_don(u, son)
	s.soyle("Arka taraf! Ekibin bir bölümü geriye dönüp arkayı tutuyor.", 4)

func _arkada() -> Array: return canli().filter(func(d): return d.p.y > makam.p.y + 6.0)

## Saldırganlar ara ara el bombası atar. Siperdeki ekip daha az etkilenir.
func _bombala(dt: float) -> void:
	for b in bombalar:
		b.t += dt
		if b.t >= 1.6: _bomba_patla(b)
	bombalar = bombalar.filter(func(b): return b.t < 1.6)
	_bomba_bek -= dt
	if _bomba_bek > 0: return
	_bomba_bek = BOMBA_ARA
	var atan := canli().filter(func(d): return d.yol.is_empty())
	var hedef := korumalar()
	if atan.is_empty() or hedef.is_empty(): return
	var d: Dictionary = atan.pick_random()
	var q: Vector2 = makam.p + Vector2(randf_range(-2, 2), randf_range(-2, 2)) if randf() < .35 else hedef.pick_random().p
	if sis_sn > 0: q += Vector2(randf_range(-5, 5), randf_range(-5, 5))
	var m := MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = .28
	k.height = .56
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2f3d24")
	k.material = mat
	m.mesh = k
	s.add_child(m)
	bombalar.append({"bas": d.p, "son": q, "t": 0.0, "dugum": m})
	d.ates_an = -9.0
	s.soyle("BOMBA!", 1.5)

func _bomba_patla(b: Dictionary) -> void:
	b.dugum.queue_free()
	s._patla(b.son)
	for i in 14: s.efekt.at("duman", s.efekt.v3(b.son, .6), s.efekt.rast(2.0) + Vector3(0, 1.5, 0), randf_range(.8, 1.8), .8, 2.6, Color(.2, .18, .16, .6), 0, .05, .3, .2)
	for u in korumalar():
		if u.p.distance_to(b.son) < BOMBA_R and randf() < (.35 if u.get("siper", false) else .8): _koruma_vur(u, 55.0)
	if makam.p.distance_to(b.son) < BOMBA_R + 1.0: _makam_vur(9.0)

# --- Oyuncunun emirleri ------------------------------------------------------

func durus() -> void:
	if evre == "yol": return s.soyle("Konvoy yolda.")
	if evre == "binis": return s.soyle("Ekipler araçlara biniyor.")
	ileri = not ileri
	for e in s.ekipler:
		var m := Vector2.ZERO
		for u in e.u: m += u.p / e.u.size()
		_siper(e, e.kaynak.p if e.kaynak != null else makam.p)
	s.soyle("Ekipler saldırganların üstüne yürüyor: daha çok vurur, daha çok vurulur." if ileri else "Ekipler araçların siperine çekiliyor.", 4)

func sis() -> void:
	if evre == "yol" or _sis_bek > 0: return s.soyle("Sis hazır değil.")
	sis_sn = SIS_SN
	var orta: Vector2 = artci.p if evre == "kacis" and artci_toplam > 0 else makam.p
	_sis_bek = SIS_BEKLE
	for i in 70: s.efekt.at("duman", s.efekt.v3(orta + Vector2(randf_range(-6, 6), randf_range(-6, 6)), .8), s.efekt.rast(1.2) + Vector3(0, .5, 0), randf_range(6, SIS_SN), 2.0, 5.0, Color(.82, .84, .86, .42), 0, .05, .5, .3)
	Ses.gurultu("sis", .8, .2, .6)
	s.soyle("Sis atıldı: saldırganlar iyi nişan alamıyor.", 3)
	Ses.saha("vip_sis", 4.0)

## Güneyden PÖH zırhlısı yetişir.
func destek() -> void:
	if evre == "yol": return s.soyle("Henüz bir şey yok.")
	if destek_kalan <= 0: return s.soyle("Merkezde boşta tim kalmadı.")
	if _destek_bek > 0: return s.soyle("Yeni tim %d saniye sonra yola çıkabilir." % ceili(_destek_bek))
	destek_kalan -= 1
	_destek_bek = DESTEK_BEKLE
	s.takviye += 1
	var a := _arac(15, Vector2(0, 62), 0.0)      # taretli zırhlı
	s.araclar.append(a)
	karsila(a)
	s.soyle("PÖH timi yola çıktı.", 4)
	Ses.telsiz()

## Telsizden çağrılan araçlar da güneyden gelir, yerine varınca ekibi iner.
func karsila(a: Dictionary) -> void:
	a.pusu_arac = true
	if a.hava:
		if _heli.is_empty() or heli_sn <= 0:
			_heli = a
			a.destek = true
			heli_sn = HELI_SN
		return
	var n: int = s.araclar.filter(func(o): return o.get("destek_timi", false)).size()
	var x := 4.8 if n % 2 else -4.8      # iki sıra, aralarında birer araç boyu
	a.p = Vector2(x, 62.0 + n * 5.0)
	a.hp = a.p
	a.onc = a.p
	a.ha = 0.0
	a.hz = 12.0
	a.dugum.position = Vector3(a.p.x, 0, a.p.y)
	a.dugum.rotation.y = 0.0
	a.destek_timi = true
	a.yol = [Vector2(x, 22.0 - (n / 2) * 9.5)]

func helikopter() -> void:
	if evre == "yol": return s.soyle("Henüz bir şey yok.")
	if heli_sn > 0: return s.soyle("Helikopter zaten havada.")
	if heli_hak <= 0: return s.soyle("Helikopter yakıt ikmaline döndü.")
	heli_hak -= 1
	heli_sn = HELI_SN
	_heli_bek = .8
	s.takviye += 1
	if not _heli.is_empty() and s.araclar.has(_heli):      # ikinci çağrıda aynı helikopter döner
		s.soyle("Polis helikopteri geri dönüyor.", 3)
	else:
		_heli = _arac(5, makam.p + Vector2(20, 18), 0.0)
		_heli.hava = true
		_heli.yuk = 8.0
		_heli.destek = true
		s.araclar.append(_heli)
		s.soyle("Polis helikopteri havada: yolu kesenleri tarıyor, ateş altındaki saldırgan iyi nişan alamıyor.", 5)
	Ses.telsiz()

func _heli_ucus(a: Dictionary, dt: float) -> void:
	var merkez: Vector2 = artci.p if evre == "kacis" and artci_toplam > 0 else makam.p
	var t: float = s._zaman * .8
	# Makam ile saldırganlar arasında döner: ekranda görünür, gölgesi hedefin üstünden geçer.
	var q := merkez + Vector2(cos(t) * 9.0, sin(t) * 6.0 - 4.0) if heli_sn > 0 else Vector2(40, -90)
	var f: Vector2 = q - a.p
	a.p += f.limit_length(24.0 * dt)
	if f.length() > .2: a.ha = lerp_angle(a.ha, atan2(-f.x, -f.y), minf(1, dt * 3))

## Helikopter ateşi altındaki saldırgan yarı yarıya kötü nişan alır.
func _baski() -> float: return .5 if heli_sn > 0 and not s.konvoy is Harekat else 1.0

func _heli_ates(dt: float) -> void:
	heli_sn -= dt
	_heli_bek -= dt
	if _heli_bek > 0 or _heli.is_empty(): return
	var harekat: bool = s.konvoy is Harekat
	_heli_bek = 1.1 if harekat else .4
	var l := canli()
	if l.is_empty(): return
	var h: Dictionary = odak if odak != null and odak.can > 0 else l.pick_random()
	if harekat:
		if _heli.p.distance_to(h.p) > MENZIL + 8.0: return      # geniş dönüş: menzil de geniş
		s._ates(_heli.p, h.p, false)
		if randf() < .55: _dusman_vur(h, 50.0)
		return
	# Önce işaretlenen, sonra yolu kesenler, sonra makama en yakın olan. Havadan siper işlemez.
	if odak == null or odak.can <= 0:
		var once := canli().filter(func(d): return d.get("nisanci", false))
		if once.is_empty(): once = onde()
		var k: Array = once if not once.is_empty() else l
		h = k[0]
		for d in k: if d.p.distance_to(makam.p) < h.p.distance_to(makam.p): h = d
	if _heli.p.distance_to(h.p) > MENZIL + 14.0: return
	var namlu: Vector3 = s.efekt.v3(_heli.p, _heli.yuk - .6)
	s.efekt.namlu(namlu, Vector3(h.p.x - _heli.p.x, -8, h.p.y - _heli.p.y).normalized())
	for i in 3:
		var son: Vector3 = s.efekt.v3(h.p + Vector2(randf_range(-.6, .6), randf_range(-.6, .6)), .7)
		var f: Vector3 = son - namlu
		s.efekt.at("alev", namlu + f * i * .18, f.normalized() * 60.0, maxf(.06, f.length() / 75.0), .32, .26, Color(1, .86, .35, 1), 3, 0, 0, 0, .05)
	s.efekt.toz(s.efekt.v3(h.p, .2), Vector3(0, 1.4, 0), 5, Color(.85, .8, .65, .6), .5)
	Ses.gurultu("silah", .45, .4, .7)
	if randf() < .34: _dusman_vur(h, 50.0)

## Ön taraf temizlenince kamyon itilir; bir araç ekibiyle geride kalır, ötekiler araçlarına biner.
func yolu_ac() -> void:
	if evre != "pusu" or not _saldiran.is_empty(): return
	if not onde().is_empty(): return s.soyle("Yolu kesenler hâlâ ateşte: önce öndeki %d saldırganı sustur." % onde().size(), 4)
	evre = "binis"
	_binis_sn = 0.0
	kesen.yol = [Vector2(5.0, KESEN_Z - 2.0), Vector2(7.5 if yan <= 0 else -7.5, KESEN_Z - 6.0)]
	artci = _artci_sec()
	var destek_: Array = s.araclar.filter(func(a): return a.get("destek_timi", false) and a.indi)
	artci_toplam = 0
	for e in s.ekipler: if e.kaynak != null and is_same(e.kaynak, artci): artci_toplam += e.u.filter(func(u): return not u.yere).size()      # o an ayakta olanlar
	_gidecek = (_konvoy + destek_).filter(func(a): return not is_same(a, artci))
	_binecek = []
	for e in s.ekipler:
		if e.kaynak != null and is_same(e.kaynak, artci):
			_siper(e, artci.p)
			continue
		# Yakın korumanın aracı yoktur: konukla birlikte makama biner.
		var arac: Dictionary = makam
		for a in _gidecek: if e.kaynak != null and is_same(e.kaynak, a): arac = a
		_binecek.append([e, arac])
		for u in e.u:
			if u.yere: continue
			u.siper = false
			u.erase("arka")
			var bin: Dictionary = arac
			if u.p.distance_to(arac.p) > 8.0:
				for a in _gidecek: if u.p.distance_to(a.p) < u.p.distance_to(bin.p): bin = a
			u.yol = [bin.p + Vector2(1.2 if u.p.x > bin.p.x else -1.2, clampf(u.p.y - bin.p.y, -.7, .7))]
	s.soyle("Yol açıldı! Araçlara binin, bir araç geride kalıp koruyacak.", 5)
	Ses.siren()

## PÖH zırhlısı yetiştiyse geride o kalır; yoksa konvoyun en arkadaki ekipli aracı.
func _artci_sec() -> Dictionary:
	var ekipli: Array = []
	for e in s.ekipler:
		if e.kaynak != null and not is_same(e.kaynak, makam) and e.u.any(func(u): return not u.yere): ekipli.append(e.kaynak)
	if ekipli.is_empty(): return {}
	for a in ekipli: if a.get("destek_timi", false): return a
	var en: Dictionary = ekipli[0]
	for a in ekipli: if a.p.y > en.p.y: en = a
	return en

## Aracına varan görevli içeri girer; herkes binince (en geç 6 saniyede) konvoy hareket eder.
func _bin(dt: float) -> void:
	_binis_sn += dt
	var bekleyen := 0
	for x in _binecek:
		var e: Dictionary = x[0]
		for u in e.u.duplicate():
			if u.yere: continue
			# Kapıya varanlar sırayla biner.
			if u.yol.is_empty() and _binis_sn > .7 + u.no * .4 or _binis_sn > 6.0: e.u.erase(u)
			else: bekleyen += 1
		if e.u.is_empty(): s.ekipler.erase(e)
	if bekleyen > 0: return
	evre = "kacis"
	var sira := _gidecek.duplicate()
	sira.sort_custom(func(a, b): return a.p.y < b.p.y)
	var geri := 0.0
	for a in sira:
		a.indi = true
		# Aralarında en az yedi metre bırakıp tek sıra olurlar.
		geri = maxf(a.p.y - makam.p.y, geri + 7.0 if a.p.y > makam.p.y else a.p.y - makam.p.y)
		a.yol = [Vector2(0, a.p.y - 6), Vector2(0, varis + geri)]
		a.hz = 0.0
	# Kalan saldırganlar siperden çıkıp artçının üstüne yürür.
	if artci_toplam > 0:
		for d in canli(): d.yol = [d.p.move_toward(artci.p, maxf(0.0, d.p.distance_to(artci.p) - 10.0))]
		# Takipçiler artçının arkasından yetişir.
		for i in TAKIP_SAYI:
			var x := (i - (TAKIP_SAYI - 1) / 2.0) * 2.2
			var d := _dusman(Vector2(x, artci.p.y + 17.0 + (i % 2) * 1.5))
			d.yol = [Vector2(x, artci.p.y + 9.0 + (i % 2) * 1.5)]
			d.bek = randf_range(.3, 1.2)
			dusman.append(d)
		s.toplam += TAKIP_SAYI
		s.soyle("Konvoy gidiyor! Artçı ekibi ayakta tut: yarısı vurulursa bir yıldız gider.", 6)
	else: s.soyle("Konvoy hareket ediyor!", 4)
	Ses.saha("vip_yol_acik")
	if artci_ayakta() > 0: s.get_tree().create_timer(2.4).timeout.connect(Ses.saha.bind("vip_artci"))

## Geride kalanlardan ayakta olanların sayısı.
func artci_ayakta() -> int:
	var n := 0
	for e in s.ekipler:
		if e.kaynak != null and is_same(e.kaynak, artci): for u in e.u: if not u.yere: n += 1
	return n

## Artçının yarıdan fazlası ayakta kaldıysa sağ kurtulmuş sayılır.
func artci_saglam() -> bool: return artci_toplam == 0 or artci_ayakta() * 2 > artci_toplam

func dokun(p: Vector2, nok: Callable) -> bool:
	var en = null
	var m := 46.0
	for d in canli():
		var u: float = nok.call(d.p, 1.0).distance_to(p)
		if u < m:
			m = u
			en = d
	if en == null: return false
	odak = en
	s.soyle("Ateş işaretlenen saldırgana.", 2)
	return true

# --- Arayüz ------------------------------------------------------------------

func dugmeler() -> Array:
	if evre == "yol" and uzun:
		return [
			["Hız", "ileri", hiz_degis, "", 0, SURUS[surus_no][0]],
			["Aralık", "arac", aralik_degis, "", 0, ARALIK[aralik_no][0]],
			["Konvoy düzeni", "hat", func(): duzen_iste = true, "turuncu", 0, "Sırayı değiştir"],
		]
	var bekle := evre == "yol"
	return [
		["Siperden ateş" if ileri else "Üstlerine", "geri" if ileri else "ileri", durus, "gri" if bekle else "", 0, "Riskli, hızlı" if not ileri else "Güvenli"],
		["Sis at", "gaz", sis, "gri" if bekle or _sis_bek > 0 else "turuncu", 0, "%d sn" % ceili(_sis_bek) if _sis_bek > 0 else "Artçıyı gizle" if evre == "kacis" else "Konuğu gizle"],
		["PÖH desteği", "arac", destek, "gri" if bekle or destek_kalan <= 0 or _destek_bek > 0 else "tehlike", 0, "%d sn" % ceili(_destek_bek) if _destek_bek > 0 else "%d hak" % destek_kalan],
		["Helikopter", "heli", helikopter, "gri" if bekle or heli_hak <= 0 else "turuncu", 0, "Havada" if heli_sn > 0 else "%d hak" % heli_hak],
		["Yolu aç", "ileri", yolu_ac, "yesil" if evre == "pusu" and on_temiz() else "gri", 0, "Kaç" if evre == "pusu" and on_temiz() else "Geliyorlar" if evre == "pusu" and not _saldiran.is_empty() else "Önde %d" % onde().size() if evre == "pusu" else "Kaçılıyor" if evre == "kacis" else "Biniliyor" if evre == "binis" else ""],
	]

func imza() -> String: return "%d%d%d%s%s%d%d%d%d%d%d" % [_saldiran.size(), surus_no, aralik_no, evre, ileri, ceili(_sis_bek), destek_kalan, ceili(_destek_bek), heli_hak, int(heli_sn > 0), onde().size()]

func durum() -> String:
	if evre == "yol": return "Konvoy yolda · pusu yeri bilinmiyor" if uzun else "Konvoy ilerliyor"
	var t := "Makam aracı %%%d · %d saldırgan" % [ceili(makam_can), canli().size()]
	if not _saldiran.is_empty(): t = "Makam aracı %%%d · saldırgan araçları yaklaşıyor" % ceili(makam_can)
	if evre == "kacis" and artci_toplam > 0: t += " · artçı %d/%d" % [artci_ayakta(), artci_toplam]
	return t

func ipucu() -> Array:
	if evre == "yol": return ["Konvoy sende: hız, aralık ve sırayı ayarla.", "arac"] if uzun else []
	if evre == "binis": return ["Ekipler araçlara biniyor. Sis binişi korur.", "gaz"]
	if evre == "kacis": return ["Artçıyı koru: sis at, helikopter ya da PÖH çağır.", "gaz"]
	if not _saldiran.is_empty(): return ["Yolu kesmeye geliyorlar: ekipler siper alıyor.", "arac"]
	if nisanci_sag(): return ["Keskin nişancı makamı dövüyor: ona dokun, sis at ya da helikopter çağır.", "gaz"]
	if onde().is_empty(): return ["Ön temiz: Yolu aç’a bas ya da hepsini etkisiz hale getir.", "ileri"]
	if not bombalar.is_empty() and ileri: return ["Bomba atıyorlar: siperden ateşe dön.", "geri"]
	if sis_sn <= 0 and _sis_bek <= 0 and makam_can < 75: return ["Makam aracı vuruluyor: Sis at.", "gaz"]
	if destek_kalan > 0 and _destek_bek <= 0: return ["PÖH desteği çağır. Saldırgana dokunursan ateş ona toplanır.", "arac"]
	return ["Saldırgana dokun, ateş ona toplansın.", ""]

## Kameranın izlediği nokta.
func odak_noktasi() -> Vector2:
	if evre == "yol": return makam.p + Vector2(0, -7)
	if evre == "kacis": return makam.p + Vector2(0, -3)
	return Vector2(0, 0 if _takviye_geldi else -8)

func kayip_ipucu() -> String:
	return "Sis at, PÖH desteğini erken çağır. Önce yolu kesen öndekileri sustur, sonra Yolu aç."

# --- Görüntü -----------------------------------------------------------------

func ciz() -> void:
	if toren != null: toren.ciz()
	for x in supheli:
		var k: float = .5 + .5 * sin(s._zaman * .9 + x.faz)
		var p: Vector2 = x.a.lerp(x.b, k)
		var f: Vector2 = p - x.p
		if f.length() > .002: x.yon = atan2(-f.x, -f.y)
		x.p = p
		s._halk(x, p, x.yon, 0.0, [Modeller.DIZ_NISAN, x.faz, "tufek"], ["karmaske", 26, 7, x.no % 4])
	for x in _kapilar:
		var ac := clampf((s._zaman - _kapi_an - .2) / .5, 0.0, 1.0)
		x[0].visible = ac > 0.0
		x[0].rotation.y = x[1] * 1.15 * ac
	var i := 0
	for d in dusman:
		if uzun and evre == "yol": break
		var x: Array
		var ot: float = s._zaman - d.ates_an
		if d.can <= 0: x = [Modeller.YATIS, 0.0, ""]
		elif not d.yol.is_empty(): x = [Modeller.NISAN_YURU, 0.0, "tufek"]
		elif ot < .6: x = [Modeller.DIZ_ATES if d.no % 2 else Modeller.ATES, ot, "tufek"]
		else: x = [Modeller.COMEL, 0.0, "tufek"]
		s._halk(d, d.p, d.yon, 0, x, ["karmaske", 26, 7, d.no % 4, 0])
		i += 1

	for b in bombalar:
		var k: float = b.t / 1.6
		var p: Vector2 = b.bas.lerp(b.son, k)
		b.dugum.position = Vector3(p.x, 1.4 + sin(k * PI) * 5.0 - k * 1.2, p.y)

func ciz_ust(u) -> void:
	for b in bombalar: u._halka(b.son, BOMBA_R, Color(1.0, .25, .15, .9), .22)
	u.etiket(u.nok(makam.p, 3.2), "Makam %%%d" % ceili(makam_can), Color("b42839") if makam_can <= 50 else Color("6a3fd0"), 15)
	if evre == "yol": return
	for d in canli():
		if not d.get("nisanci", false): continue
		u._halka(d.p, 1.4, Color(1.0, .25, .15, .9), .18)
		u.etiket(u.nok(d.p, 5.0), "Keskin nişancı", Color("b42839"), 14)
	if evre == "kacis" and artci_toplam > 0: _artci_gostergesi(u)
	for d in canli():
		if d.can >= 100.0 and odak != d: continue      # üst üste on tane "100" sahayı kapatıyordu
		u.etiket(u.nok(d.p, 2.5), "Hedef" if odak == d else "%d" % ceili(d.can), Color("c2410c") if odak == d else Color("8a1c2c"), 12)

## Artçı ekranda değilse gösterge ekranın altında ya da üstünde, ona bakan okla durur.
func _artci_gostergesi(u) -> void:
	var n := artci_ayakta()
	var renk := Color("057b82") if artci_saglam() else Color("b42839")
	var p: Vector2 = u.nok(artci.p, 3.4)
	var yazi := "Artçı ekip %d/%d" % [n, artci_toplam]
	var alt: float = u.size.y * .66
	if p.x < -9000 or p.y > alt:
		p = Vector2(u.size.x * .5, alt)
		yazi += " · geride"
	elif p.y < 120:
		p = Vector2(u.size.x * .5, 120)
		yazi += " · ileride"
	u.etiket(p, yazi, renk, 17)
