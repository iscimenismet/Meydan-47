extends Node3D
## Vadi 47 maçı: akış, simülasyon, emirler, kamera, kayıt.

const Mac := preload("res://betik/vadi/mac.gd")
const Dunya := preload("res://betik/vadi/dunya.gd")
const Ajan := preload("res://betik/vadi/ajan.gd")
const Arac := preload("res://betik/vadi/arac.gd")
const Hud := preload("res://betik/vadi/hud.gd")
const Ayar := preload("res://betik/vadi/ayar.gd")
const KAYIT := "user://vadi.json"
const SURUM := 1

const ADLAR := {"A1": "Er Demir", "A2": "Er Yılmaz", "A3": "Onb. Kaya", "A4": "Çvş. Arslan", "A5": "Er Şahin",
	"A6": "Er Aydın", "A7": "Onb. Çelik", "T1": "Er Koç", "T2": "Er Kurt", "T3": "Çvş. Öztürk", "K": "Komutan"}
const NOBET := {"A1": [8.0, -10.0, "Röle nöbeti"], "A2": [14.0, -1.0, "Röle nöbeti"], "A3": [-3.0, -28.0, "Kuzey kapısı"],
	"A4": [3.0, -28.0, "Kuzey kapısı"], "A5": [-3.0, 27.0, "Güney kapısı"], "A6": [4.0, 27.0, "Güney kapısı"], "A7": [-9.0, 4.0, "İhtiyat"]}
const TOPLAN := Vector2(9, -1)
const JENERATOR := Vector2(16, -8)
const GIRIS_ANLATI := "Vadi 47, bağlantıyı koruyun. İlk temas için 90 saniyeniz var."

var dunya: Node3D
var mac: RefCounted
var hud: CanvasLayer
var kamera := Camera3D.new()
var dostlar := {}                # id -> Ajan (komutan dahil)
var dusmanlar := {}              # id -> Ajan
var oyuncu: Node3D
var araclar: Array = []          # devriye, ZPT, (takviye)
var surulen: Node3D = null
var kaidede := -1                # oyuncunun geçtiği silah
var kaideler := {}               # pad -> {dugum, donus, kok}
var insa_halka := {}             # pad -> Label3D
var giris_t := 0.0               # >0 iken açılış sahnesi
var durdu := false
var bitti := false
var komut := false               # üstten görünüm
var secili := ""
var bekleyen_emir := ""          # "git", "kaide"
var onizleme := -1
var enerji := {"kesik": false, "sure": 0.0, "oldu": false, "yedek": 0.0}
var baglanti := 1.0              # 3. dalgada telsiz bağlantısı
var takviye_ani := -1.0
var takviye_arac: Node3D = null
var dusme_t := 0.0               # oyuncu yerdeyken geri sayım
var bak_yaw := PI
var bak_egim := 0.16
var ust_hedef := Vector2(0, 0)
var karisim := 0.0
var comel := false
var ates_basili := false
var eylem_basili := false
var fren_basili := false
var joy := Vector2.ZERO
var egitim := -1                 # ilk oyun öğreticisi adımı
var alarm_t := 0.0
var _kayit_t := 0.0
var _izler: Array = []           # mermi izi havuzu
var _iz_i := 0
var _onizleme_dugum: Node3D
var _hayalet_mat := StandardMaterial3D.new()
var _sesler := {}
var _atis: AudioStreamWAV
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	dunya = Dunya.new()
	add_child(dunya)
	dunya.kur()
	Ayar.goruntu(get_viewport(), dunya.gunes)
	add_child(kamera)
	kamera.fov = 62
	kamera.far = 700.0
	_izleri_kur()
	_atis = _atis_sesi()
	var jen: Node3D = load("res://model/Donati/Jenerator.glb").instantiate()
	jen.position = Vector3(JENERATOR.x, dunya.yukseklik(JENERATOR.x, JENERATOR.y), JENERATOR.y)
	add_child(jen)
	dunya.ag.engel(Rect2(JENERATOR.x - 1, JENERATOR.y - 0.7, 2, 1.4))
	hud = Hud.new()
	hud.oyun = self
	add_child(hud)
	var devam: bool = Ayar.devam and FileAccess.file_exists(KAYIT)
	Ayar.devam = false
	if devam and _yukle():
		hud.soyle("Kayıttan devam.", 3.0)
	else:
		_yeni()
	if not Ayar.oku().get("egitim", false):
		egitim = 0
	_kamera_guncelle(1.0)

# --- kurulum ---

func _asker(id: String, p: Vector2, dusman := false) -> Node3D:
	var a = Ajan.new()
	add_child(a)
	a.kur(dunya.model("Karakter/Piyade.glb"), dunya.model("Karakter/Piyade_LOD.glb"), dusman)
	a.id = id
	a.ad = ADLAR.get(id, "Rakip")
	a.position = Vector3(p.x, dunya.yukseklik(p.x, p.y), p.y)
	(dusmanlar if dusman else dostlar)[id] = a
	return a

func _arac_kur(tip: String, ad: String, p: Vector2, yaw: float, yari: Vector2) -> Node3D:
	var a = Arac.new()
	add_child(a)
	a.kur(dunya.model("Arac/%s.glb" % tip), ad, yari)
	a.position = Vector3(p.x, dunya.yukseklik(p.x, p.y), p.y)
	a.rotation.y = yaw
	return a

func _park(a: Node3D, i: int) -> void:
	## Gövde boyunca küçük kareler: çapraz park eden araç çevresini gereksiz kapatmasın.
	var l: Array = []
	if a != surulen and a.yol.is_empty():
		for t in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var m: Vector2 = a.nokta() + a.ileri() * (a.yari.y - a.yari.x) * t
			l.append(Rect2(m - Vector2.ONE * a.yari.x, Vector2.ONE * a.yari.x * 2.0))
	dunya.ag.gecici("arac%d" % i, l)

func _takim_kur() -> void:
	var c: Array = Mac.AYAR.vehicles
	araclar = [_arac_kur("Devriye", "Devriye aracı", Vector2(c[1][0], c[1][1]), PI, Vector2(1.3, 2.5)),
		_arac_kur("ZPT", "Zırhlı araç", Vector2(c[0][0], c[0][1]), 0.0, Vector2(1.5, 3.5))]
	for id in NOBET:
		var a := _asker(id, Vector2(NOBET[id][0], NOBET[id][1]))
		a.gorev = NOBET[id][2]
		a.hedef = a.nokta()
		a.rotation.y = rng.randf_range(-PI, PI)
	oyuncu = _asker("K", Vector2(6, 3))
	oyuncu.rotation.y = PI
	oyuncu.tam_zorla = true
	oyuncu.isaret.visible = false

func _yeni() -> void:
	mac = Mac.new(_olay)
	_takim_kur()
	_park(araclar[1], 1)
	# açılış: devriye güney kapısından girer
	var d: Node3D = araclar[0]
	d.position = Vector3(0, dunya.yukseklik(0, 55), 55)
	d.yol = [Vector2(0, 24), Vector2(6, 16), Vector2(12, 12)]
	dunya.kapi(1, true)
	giris_t = 8.0
	hud.soyle(GIRIS_ANLATI, 8.0)

func gec() -> void:
	if giris_t <= 0.0:
		return
	giris_t = 0.0
	hud.soyle("", 0.0)
	var d: Node3D = araclar[0]
	if not d.yol.is_empty():
		d.yol = []
		var c: Array = Mac.AYAR.vehicles[1]
		d.position = Vector3(c[0], dunya.yukseklik(c[0], c[1]), c[1])
		d.rotation.y = PI
	_giris_bitir()

func _giris_bitir() -> void:
	_park(araclar[0], 0)
	dunya.kapi(1, false)
	kaydet()

# --- maç olayları ---

func _olay(olay: String, veri) -> void:
	match olay:
		"build":
			var l := Label3D.new()
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			l.font_size = 48
			l.outline_size = 14
			l.pixel_size = 0.012
			l.position = pad_yeri(veri) + Vector3(0, 2.0, 0)
			add_child(l)
			insa_halka[veri] = l
		"ready":
			_kaide_kur(veri)
			_ses("Onay")
			hud.soyle("Silah hazır. Bir asker ata ya da sen geç.", 4.0)
		"alarm":
			_ses("Alarm")
			alarm_t = 10.0
			Input.vibrate_handheld(400)
			hud.soyle("Temas 10 saniye sonra. Mevzilere!", 4.0)
		"wave":
			_ses("Uyari")
			Input.vibrate_handheld(200)
			dunya.kapi(0, true)
			if veri > 1:
				dunya.kapi(1, true)
			var ipucu: String = ["Rakipler kuzey kapısından geliyor. Askerleri röleyle kapı arasına yerleştir.",
				"İki kapıdan saldırı. Enerji hattı zayıf.", "Son dalga: röle çevresini temiz tut, yoksa telsiz bağlantısı kopar."][veri - 1]
			hud.soyle("DALGA %d/3 — %s" % [veri, ipucu], 6.0)
		"spawn":
			_dusman_uret(veri)
		"radio":
			takviye_ani = mac.s.elapsed
			_ses("Telsiz")
			hud.soyle("Takviye istendi. Güney kapısından 20 saniye içinde.", 4.0)
		"arrive":
			_takviye_vardi(veri)
		"break":
			_ses("Onay")
			dunya.kapi(0, false)
			if takviye_arac == null or takviye_arac.yol.is_empty():
				dunya.kapi(1, false)
			_enerji_ver()
			hud.soyle("Dalga püskürtüldü. 35 saniye: onar, yeniden mevzilen.", 5.0)
		"repair":
			_ses("Insaat")
		"won", "lost":
			_bitir(olay == "won")

func pad_yeri(i: int) -> Vector3:
	var p: Array = Mac.AYAR.pads[i]
	return Vector3(p[0], dunya.yukseklik(p[0], p[1]) + 0.12, p[1])

func kaide_yonu(i: int) -> float:
	return PI if Mac.AYAR.pads[i][1] < 0 else 0.0

func _kaide_kur(i: int) -> void:
	if insa_halka.has(i):
		insa_halka[i].queue_free()
		insa_halka.erase(i)
	var d: Node3D = dunya.model("Karakol/Kaide.glb")
	d.position = pad_yeri(i)
	d.rotation.y = kaide_yonu(i)
	add_child(d)
	kaideler[i] = {"dugum": d, "donus": d.find_child("Turntable", true, false), "ates": 0.0, "kurcu": ""}
	dunya.ag.gecici("kaide%d" % i, [Rect2(d.position.x - 0.5, d.position.z - 0.5, 1, 1)])

func kaide_operator_yeri(i: int, aci: float) -> Vector2:
	## Silahın arkasında 0,738 m.
	var p: Array = Mac.AYAR.pads[i]
	return Vector2(p[0], p[1]) - Vector2(sin(aci), cos(aci)) * 0.738

func _dusman_uret(id: String, p := Vector2.INF) -> Node3D:
	if dusmanlar.has(id):
		return dusmanlar[id]
	var no := int(id.get_slice("_", 1))
	if p == Vector2.INF:
		var guney: bool = mac.s.wave > 1 and no % 2 == 0
		p = Vector2(rng.randf_range(-3, 3), (56.0 if guney else -56.0) + rng.randf_range(-3, 3))
	var a := _asker(id, p, true)
	a.azami = [55.0, 90.0, 110.0][mac.s.wave - 1]
	a.can = a.azami
	var aci := TAU * (no % 6) / 6.0
	var r: Array = Mac.AYAR.relay
	a.hedef = dunya.ag.en_yakin_bos(Vector2(r[0], r[1]) + Vector2(cos(aci), sin(aci)) * 2.8)
	a.emir = "saldir"
	a.git(a.hedef, dunya.ag)
	return a

func _takviye_vardi(ids: Array) -> void:
	var p := Vector2(4.5, 20)
	if takviye_arac:
		takviye_arac.yol = []
		takviye_arac.position = Vector3(p.x, dunya.yukseklik(p.x, p.y), p.y)
		_park(takviye_arac, 2)
	for i in ids.size():
		var a := _asker(ids[i], dunya.ag.en_yakin_bos(p + Vector2(-2.6, -1.6 + i * 1.6)))
		a.gorev = "Takviye"
		a.emir = "toplan"
		a.bastan("Exit")
		a.sure = 1.3
		a.hedef = _toplan_yeri(ids[i])
	_ses("Kapi")
	hud.soyle("Takviye indi: üç asker hazır.", 4.0)

# --- emirler ---

func _toplan_yeri(id: String) -> Vector2:
	var i := absi(id.hash()) % 12
	return dunya.ag.en_yakin_bos(TOPLAN + Vector2((i % 4) * 1.6 - 2.4, (i / 4) * 1.6 - 1.0))

func emir_ver(id: String, ne: String, p := Vector2.ZERO, pad := -1) -> bool:
	if not dostlar.has(id) or bitti:
		return false
	var a: Node3D = dostlar[id]
	if a == oyuncu or a.dustu:
		hud.soyle("%s emir alamıyor." % a.ad)
		return false
	if baglanti <= 0.0:
		hud.soyle("Telsiz parazitte: röle çevresini temizle.")
		return false
	if ne == "kaide":
		if pad == kaidede or not mac.assign(id, pad):
			hud.soyle("O mevzi dolu ya da hazır değil.")
			return false
	elif _takimda(id):
		mac.assign(id, null)
	if a.emir == "kur" and a.kaide >= 0 and kaideler.get(a.kaide) == null:
		a.kaide = -1
	a.kaide = pad
	a.emir = ne
	a.sure = 0.0
	match ne:
		"toplan":
			a.gorev = "Röleye dönüyor"
			a.hedef = _toplan_yeri(id)
		"takip":
			a.gorev = "Takipte"
			a.hedef = oyuncu.nokta()
		"git":
			var q: Vector2 = dunya.ag.en_yakin_bos(p)
			if not a.git(q, dunya.ag):
				hud.soyle("Oraya yol yok.")
				a.emir = "nobet"
				return false
			a.gorev = "Mevzide"
			a.hedef = q
		"kaide":
			a.gorev = "Silah başı"
			a.hedef = dunya.ag.en_yakin_bos(kaide_operator_yeri(pad, kaide_yonu(pad)))
		"yardim":
			var d: Node3D = _dusen(a.nokta())
			if d == null:
				hud.soyle("Yardım bekleyen yok.")
				a.emir = "toplan"
				a.hedef = _toplan_yeri(id)
				return false
			a.yardim_id = d.id
			a.gorev = "Yardıma gidiyor"
			a.hedef = d.nokta()
	a.git(a.hedef, dunya.ag)
	a.oyna("Idle")
	_ses("Sec")
	egitim_ilerle(2)
	return true

func _takimda(id: String) -> bool:
	return id in mac.s.squad

func _dusen(p: Vector2) -> Node3D:
	var en: Node3D = null
	for a in dostlar.values():
		if a.dustu and (en == null or a.nokta().distance_to(p) < en.nokta().distance_to(p)):
			en = a
	return en

func kurulum_sayisi() -> int:
	var n: int = mac.s.pads.filter(func(x): return x != null).size()
	for a in dostlar.values():
		if a.emir == "kur" and not a.dustu:
			n += 1
	return n

func pad_durumu(i: int) -> String:
	if mac.s.pads[i] != null:
		return "insa" if mac.s.pads[i].timer > 0 else "hazir"
	for a in dostlar.values():
		if a.emir == "kur" and a.kaide == i and not a.dustu:
			return "yolda"
	return "bos"

func kurulabilir(i: int) -> bool:
	return mac.s.stage in ["prepare", "break"] and pad_durumu(i) == "bos" and kurulum_sayisi() < Mac.AYAR.kits

func onizle(i: int) -> void:
	iptal_onizleme()
	if not kurulabilir(i):
		hud.soyle("Kurulum yalnız hazırlık ve arada; en çok iki silah.")
		return
	onizleme = i
	_onizleme_dugum = dunya.model("Karakol/Kaide.glb")
	_onizleme_dugum.position = pad_yeri(i)
	_onizleme_dugum.rotation.y = kaide_yonu(i)
	_hayalet_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hayalet_mat.albedo_color = Color(0.4, 1.0, 0.5, 0.45)
	for m in _onizleme_dugum.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _hayalet_mat
	add_child(_onizleme_dugum)

func iptal_onizleme() -> void:
	onizleme = -1
	if _onizleme_dugum:
		_onizleme_dugum.queue_free()
		_onizleme_dugum = null

func kurulum_onayla() -> bool:
	## En yakın boştaki asker kurma noktasına yürür; kurulum vardığında başlar.
	var i := onizleme
	if i < 0 or not kurulabilir(i):
		iptal_onizleme()
		return false
	var p := Vector2(pad_yeri(i).x, pad_yeri(i).z)
	var aday: Node3D = null
	if secili != "" and dostlar.has(secili) and dostlar[secili] != oyuncu and not dostlar[secili].dustu:
		aday = dostlar[secili]
	else:
		for a in dostlar.values():
			if a == oyuncu or a.dustu or a.emir in ["kur", "kaide"]:
				continue
			if aday == null or a.nokta().distance_to(p) < aday.nokta().distance_to(p):
				aday = a
	iptal_onizleme()
	if aday == null:
		hud.soyle("Boşta asker yok.")
		return false
	if _takimda(aday.id):
		mac.assign(aday.id, null)
	aday.emir = "kur"
	aday.kaide = i
	aday.gorev = "Kuruluma gidiyor"
	aday.hedef = dunya.ag.en_yakin_bos(kaide_operator_yeri(i, kaide_yonu(i)))
	aday.git(aday.hedef, dunya.ag)
	_ses("Onay")
	hud.soyle("%s kuruluma gidiyor." % aday.ad)
	egitim_ilerle(1)
	return true

func kurulum_iptal(i: int) -> void:
	## Asker varmadan önce vazgeç.
	for a in dostlar.values():
		if a.emir == "kur" and a.kaide == i and mac.s.pads[i] == null:
			a.emir = "toplan"
			a.kaide = -1
			a.hedef = _toplan_yeri(a.id)
			a.git(a.hedef, dunya.ag)
			_ses("Iptal")

func takviye_iste() -> bool:
	if not mac.call_team():
		hud.soyle("Takviye hakkı kullanıldı.")
		return false
	oyuncu.bastan("Radio")
	oyuncu.sure = 2.0
	takviye_arac = _arac_kur("ZPT", "Takviye aracı", Vector2(0, 66), PI, Vector2(1.5, 3.5))
	takviye_arac.visible = false
	return true

func onar() -> bool:
	if mac.repair():
		hud.soyle("Röle onarıldı: %%%d" % mac.s.hp)
		return true
	return false

# --- oyuncu etkileşimi ---

func etkilesim() -> Array:
	## Yakındaki nesneye göre tek eylem: [kod, yazı, veri]
	if bitti or giris_t > 0.0 or oyuncu.dustu:
		return []
	if surulen:
		return ["in", "ARAÇTAN İN", null]
	if kaidede >= 0:
		return ["silahtan", "SİLAHTAN KALK", null]
	var p: Vector2 = oyuncu.nokta()
	var d: Node3D = _dusen(p)
	if d and d.nokta().distance_to(p) < 2.2:
		return ["kaldir", "KALDIR (basılı)", d]
	if enerji.kesik and p.distance_to(JENERATOR) < 3.5:
		return ["yedek", "YEDEK GÜÇ (basılı)", null]
	var r: Array = Mac.AYAR.relay
	if mac.s.stage == "break" and mac.s.hp < 100 and mac.s.repairs > 0 and p.distance_to(Vector2(r[0], r[1])) < 4.5:
		return ["onar", "RÖLEYİ ONAR", null]
	for i in kaideler:
		var q := Vector2(pad_yeri(i).x, pad_yeri(i).z)
		if q.distance_to(p) < 2.4 and mac.s.pads[i].operator == null:
			return ["silah", "SİLAHA GEÇ", i]
	for a in araclar:
		if a.visible and a.yol.is_empty() and p.distance_to(a.nokta()) < a.yari.y + 1.4:
			return ["bin", "ARACA BİN", a]
	return []

func eylem() -> void:
	var e := etkilesim()
	if e.is_empty():
		return
	match e[0]:
		"in":
			aractan_in()
		"silahtan":
			_silahtan_kalk()
		"silah":
			kaidede = e[2]
			comel = false
			bak_yaw = kaide_yonu(kaidede)
		"bin":
			araca_bin(e[2])
		"onar":
			onar()

func araca_bin(a: Node3D) -> void:
	surulen = a
	a.surucu = true
	oyuncu.bastan("Enter")
	oyuncu.sure = 1.0
	bak_yaw = a.rotation.y
	_park(a, araclar.find(a))
	_ses("Kapi")

func aractan_in() -> bool:
	if surulen == null:
		return false
	if absf(surulen.hiz) > 1.0:
		hud.soyle("Önce dur.")
		return false
	var a: Node3D = surulen
	surulen = null
	_park(a, araclar.find(a))
	var q: Vector2 = a.inme_noktasi(dunya.ag)
	if q == Vector2.INF:
		surulen = a
		_park(a, araclar.find(a))
		hud.soyle("Kapı açılacak yer yok.")
		return false
	a.surucu = false
	a.hiz = 0.0
	a.model.rotation = Vector3.ZERO
	oyuncu.visible = true
	oyuncu.position = Vector3(q.x, dunya.yukseklik(q.x, q.y), q.y)
	oyuncu.bastan("Exit")
	oyuncu.sure = 1.0
	_ses("Kapi")
	return true

func _silahtan_kalk() -> void:
	if kaidede < 0:
		return
	var i := kaidede
	kaidede = -1
	var q: Vector2 = dunya.ag.en_yakin_bos(kaide_operator_yeri(i, bak_yaw) - Vector2(sin(bak_yaw), cos(bak_yaw)))
	oyuncu.position = Vector3(q.x, dunya.yukseklik(q.x, q.y), q.y)

func dusunce_gec(id: String) -> void:
	## Yere düşen oyuncu bir takım arkadaşına geçer.
	if not oyuncu.dustu or not dostlar.has(id) or dostlar[id].dustu:
		return
	var eski := oyuncu
	oyuncu = dostlar[id]
	if _takimda(id):
		mac.assign(id, null)
	eski.tam_zorla = false
	eski.isaret.visible = true
	oyuncu.tam_zorla = true
	oyuncu.isaret.visible = false
	oyuncu.emir = "nobet"
	oyuncu.kaide = -1
	oyuncu.dur()
	dusme_t = 0.0
	bak_yaw = oyuncu.rotation.y
	hud.soyle("%s olarak devam ediyorsun." % oyuncu.ad)

func dusunce_bekle() -> void:
	dusme_t = minf(dusme_t, 5.0)

# --- simülasyon ---

func _process(dt: float) -> void:
	if not durdu:
		adim(minf(dt, 0.1))
	_kamera_guncelle(minf(dt, 0.1))
	hud.guncelle(dt)

func adim(dt: float) -> void:
	for a in dostlar.values() + dusmanlar.values():
		a.ciz(dt, kamera.global_position)
	if bitti:
		return
	if giris_t > 0.0:
		giris_t -= dt
		araclar[0].otomatik(dt, 7.0)
		araclar[0].position.y = dunya.yukseklik(araclar[0].position.x, araclar[0].position.z)
		if giris_t <= 0.0:
			_giris_bitir()
		return
	mac.tick(dt)
	if bitti:
		return
	alarm_t = maxf(0.0, alarm_t - dt)
	_enerji_adimla(dt)
	_baglanti_adimla(dt)
	_takviye_adimla(dt)
	_oyuncu_adimla(dt)
	for a in dostlar.values():
		if a != oyuncu:
			_dost_adimla(a, dt)
	for a in dusmanlar.values():
		_dusman_adimla(a, dt)
	_kaide_adimla(dt)
	for i in insa_halka:
		var t: float = mac.s.pads[i].timer
		var oran := 1.0 - t / Mac.AYAR.install
		insa_halka[i].text = "◔◑◕●"[clampi(int(oran * 4), 0, 3)] + " %d sn" % int(ceil(t))
	_kayit_t += dt
	if _kayit_t > 2.0:
		kaydet()

func _takviye_adimla(_dt: float) -> void:
	if takviye_arac == null or mac.s.eta == null:
		return
	var eta: float = mac.s.eta
	if eta < 7.0:      # araç, süre dolduğunda yerinde olacak şekilde yola çıkar
		takviye_arac.visible = true
		dunya.kapi(1, true)
		var z := lerpf(20.0, 66.0, clampf(eta / 7.0, 0.0, 1.0))
		takviye_arac.position = Vector3(4.5 * (1.0 - clampf((z - 40.0) / 10.0, 0.0, 1.0)), dunya.yukseklik(0, z), z)
		takviye_arac.yol = [Vector2(4.5, 20)]

func _enerji_adimla(dt: float) -> void:
	if mac.s.stage == "wave" and mac.s.wave == 2 and mac.s.sent >= 4 and not enerji.oldu:
		enerji.oldu = true
		enerji.kesik = true
		enerji.sure = 25.0
		dunya.enerji(false)
		_ses("Uyari")
		hud.soyle("Enerji kesildi, silahlar sustu! Jeneratörden yedek gücü aç.", 6.0)
	if enerji.kesik:
		enerji.sure -= dt
		var yakin := false
		for a in dostlar.values():
			if a != oyuncu and not a.dustu and a.nokta().distance_to(JENERATOR) < 3.0:
				yakin = true
		var e := etkilesim()
		if yakin or (eylem_basili and not e.is_empty() and e[0] == "yedek"):
			enerji.yedek += dt
		if enerji.yedek >= 3.0:
			_enerji_ver()
			hud.soyle("Yedek güç devrede.")
		elif enerji.sure <= 0.0:
			_enerji_ver()
			hud.soyle("Şebeke geri geldi.")

func _enerji_ver() -> void:
	if enerji.kesik:
		enerji.kesik = false
		dunya.enerji(true)
		_ses("Onay")

func _baglanti_adimla(dt: float) -> void:
	if mac.s.stage != "wave" or mac.s.wave != 3:
		baglanti = 1.0
		return
	var r: Array = Mac.AYAR.relay
	var baski := false
	for d in dusmanlar.values():
		if not d.dustu and d.nokta().distance_to(Vector2(r[0], r[1])) < 10.0:
			baski = true
	var once := baglanti
	baglanti = clampf(baglanti + (-dt / 8.0 if baski else dt / 5.0), 0.0, 1.0)
	if once > 0.0 and baglanti <= 0.0:
		_ses("Uyari")
		hud.soyle("Telsiz bağlantısı koptu: emir veremezsin!", 4.0)

# --- çatışma ---

func _hedef_bul(p: Vector2, menzil: float, liste: Dictionary) -> Node3D:
	var en: Node3D = null
	var em := menzil
	for d in liste.values():
		if d.dustu:
			continue
		var m: float = p.distance_to(d.nokta())
		if m < em and dunya.ag.gorur(p, d.nokta()):
			en = d
			em = m
	return en

func _ates(kim: Node3D, hedef: Node3D, isabet: float, guc: float, yukseklik := 1.4) -> void:
	var a: Vector3 = kim.position + Vector3(sin(kim.rotation.y), 0, cos(kim.rotation.y)) * 0.6 + Vector3(0, yukseklik, 0)
	var vurdu := rng.randf() < isabet
	var b: Vector3 = hedef.position + Vector3(0, 1.2, 0)
	if not vurdu:
		b += Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.8), rng.randf_range(-1, 1))
	_iz(a, b)
	_atis_cal(a, kim == oyuncu)
	if vurdu:
		hedef.hasar(guc)
		if hedef == oyuncu:
			hud.hasar_goster(kim.position)
		if hedef.dustu:
			_dustu_isle(hedef)

func _dustu_isle(a: Node3D) -> void:
	if a.taraf == "dusman":
		mac.resolve(a.id, 0)
		a.sure = 4.0
		a.cubuk_yaz("")
		return
	if a.kaide >= 0 and _takimda(a.id):
		mac.assign(a.id, null)
	a.kaide = -1
	a.emir = "nobet"
	a.gorev = "Yaralı"
	a.sure = 0.0
	if a == oyuncu:
		if surulen:
			surulen.surucu = false
			surulen = null
		kaidede = -1
		dusme_t = 10.0
		ates_basili = false

func _silahli_ates(a: Node3D, d: Node3D, dt: float) -> void:
	a.don(d.nokta() - a.nokta(), dt, 9.0)
	if a.doldur > 0.0:
		a.doldur -= dt
		a.oyna("Reload")
		return
	a.ates_bekle -= dt
	if a.ates_bekle > 0.0:
		if a.ates_bekle < 0.75:
			a.oyna("Aim")
		return
	a.bastan("Fire")
	_ates(a, d, 0.4, 10.0)
	a.ates_bekle = 1.0 + rng.randf() * 0.3
	a.mermi -= 1
	if a.mermi <= 0:
		a.mermi = 12
		a.doldur = 2.25

func _dost_adimla(a: Node3D, dt: float) -> void:
	if a.dustu:
		a.position.y = dunya.yukseklik(a.position.x, a.position.z)
		return
	a.cubuk_yaz("" if a.can >= 99.0 else "▮".repeat(int(ceil(a.can / 20.0))), Color(0.4, 1.0, 0.6))
	if a.klip() in ["Exit", "StandUp"] and a.sure > 0.0:
		a.sure -= dt
		return
	var p: Vector2 = a.nokta()
	if a.emir == "takip" and p.distance_to(oyuncu.nokta()) > 4.0 and (a.vardi() or a.hedef.distance_to(oyuncu.nokta()) > 3.0):
		a.hedef = oyuncu.nokta()
		a.git(a.hedef, dunya.ag)
	if not a.vardi():
		var temas: bool = mac.s.stage == "wave" or alarm_t > 0.0
		var uzak: bool = p.distance_to(a.yol[a.yol.size() - 1]) > 3.0
		var kl := ("RifleRun" if uzak else "RifleWalk") if temas or a.emir == "kur" else ("Run" if uzak else "Walk")
		var v: float = Ajan.HIZ[kl]
		a.oyna(kl)
		a.yurut(dt, v, dunya.ag)
		a.position.y = dunya.yukseklik(a.position.x, a.position.z)
		return
	match a.emir:
		"kur":
			if mac.install(a.kaide):
				a.emir = "kuruyor"
				a.gorev = "Silah kuruyor"
				a.bastan("CrouchDown")
			elif mac.s.pads[a.kaide] == null:
				if mac.s.stage == "wave":
					a.emir = "toplan"
					a.gorev = "Kurulum yarım kaldı"
					a.kaide = -1
			return
		"kuruyor":
			a.don(Vector2(pad_yeri(a.kaide).x, pad_yeri(a.kaide).z) - p, dt)
			a.oyna("CrouchIdle")
			if mac.s.pads[a.kaide].timer == 0.0:
				var i: int = a.kaide
				a.kaide = -1
				a.emir = "nobet"
				if kaidede != i and mac.assign(a.id, i):
					a.emir = "kaide"
					a.kaide = i
					a.gorev = "Silah başı"
				a.bastan("StandUp")
				a.sure = 0.6
			return
		"kaide":
			return      # _kaide_adimla yönetir
		"yardim":
			var h: Node3D = dostlar.get(a.yardim_id)
			if h == null or not h.dustu:
				a.emir = "nobet"
				a.gorev = "Mevzide"
				return
			if p.distance_to(h.nokta()) > 1.8:
				a.hedef = h.nokta()
				a.git(a.hedef, dunya.ag)
				return
			a.oyna("CrouchIdle")
			a.sure += dt
			if a.sure >= 4.0:
				_ayaga_kaldir(h)
				a.emir = "toplan"
				a.gorev = "Röleye dönüyor"
				a.hedef = _toplan_yeri(a.id)
				a.git(a.hedef, dunya.ag)
			return
	var d := _hedef_bul(p, 18.0, dusmanlar)
	if d:
		_silahli_ates(a, d, dt)
	else:
		a.oyna("Ready" if mac.s.stage == "wave" or alarm_t > 0.0 else ("Look" if a.id.hash() % 2 else "Idle"))
		if a.emir == "takip":
			a.don(oyuncu.nokta() - p, dt, 3.0)

func _ayaga_kaldir(h: Node3D) -> void:
	h.kaldir(50.0)
	h.sure = 0.6
	h.gorev = "Ayağa kalktı"
	if h == oyuncu:
		dusme_t = 0.0

func _dusman_adimla(d: Node3D, dt: float) -> void:
	d.position.y = dunya.yukseklik(d.position.x, d.position.z)
	if d.dustu:
		d.sure -= dt
		if d.sure <= 0.0:
			_dusman_sil(d.id)
		return
	d.cubuk_yaz("" if d.can >= d.azami - 1 else "▮".repeat(int(ceil(d.can / d.azami * 5.0))), Color(1.0, 0.5, 0.4))
	var p: Vector2 = d.nokta()
	if d.emir == "etkile":
		var r: Array = Mac.AYAR.relay
		d.don(Vector2(r[0], r[1]) - p, dt)
		d.oyna("CrouchIdle")
		d.sure += dt
		d.cubuk_yaz("SABOTAJ " + "▮".repeat(int(d.sure) + 1), Color(1.0, 0.25, 0.15))
		if d.sure >= 4.0:
			if mac.resolve(d.id, 15):
				_ses("Iptal")
				hud.soyle("Röle hasar aldı: %%%d" % mac.s.hp, 3.0)
				_dusman_sil(d.id)
		return
	# yakındaki dosta ateş: en çok 2 sn durur, sonra hedefe yürümeyi sürdürür
	d.ates_bekle -= dt
	var h := _hedef_bul(p, 17.0, dostlar)
	if h and d.durus < 2.0:
		d.durus += dt
		d.don(h.nokta() - p, dt, 9.0)
		d.oyna("Aim")
		if d.ates_bekle <= 0.0:
			d.bastan("Fire")
			_ates(d, h, 0.5, 14.0)
			d.ates_bekle = 1.1 + rng.randf() * 0.5
		return
	if h == null:
		d.durus = maxf(0.0, d.durus - dt * 0.5)
	if d.vardi():
		if p.distance_to(d.hedef) < 1.5:
			d.emir = "etkile"
			d.sure = 0.0
			d.bastan("CrouchDown")
		else:
			d.git(d.hedef, dunya.ag)
			if d.vardi():     # yol bulunamadı (kapı kapanmış olabilir): kapıyı aç
				dunya.kapi(0 if p.y < 0 else 1, true)
				d.git(d.hedef, dunya.ag)
		return
	d.oyna("RifleRun", 0.8)
	d.yurut(dt, 2.7, dunya.ag)
	if d.durus >= 2.0:
		d.durus += dt
		if d.durus > 6.0:
			d.durus = 0.0

func _dusman_sil(id: String) -> void:
	if dusmanlar.has(id):
		dusmanlar[id].queue_free()
		dusmanlar.erase(id)

func _kaide_adimla(dt: float) -> void:
	for i in kaideler:
		var k: Dictionary = kaideler[i]
		var op = mac.s.pads[i].operator
		var kim: Node3D = null
		if kaidede == i:
			kim = oyuncu
		elif op != null and dostlar.has(op):
			var a: Node3D = dostlar[op]
			if a.emir == "kaide" and not a.dustu and a.vardi():
				kim = a
		if kim == null:       # işgal edilmemiş silah çalışmaz
			continue
		var merkez := Vector2(pad_yeri(i).x, pad_yeri(i).z)
		var hedef := _hedef_bul(merkez, 40.0, dusmanlar)
		var aci: float = k.donus.global_rotation.y
		var istenen := aci
		if kim == oyuncu:
			istenen = bak_yaw
		elif hedef:
			var f: Vector2 = hedef.nokta() - merkez
			istenen = atan2(f.x, f.y)
		aci = rotate_toward(aci, istenen, dt * 3.0)
		k.donus.global_rotation.y = aci
		var q := kaide_operator_yeri(i, aci)
		kim.position = Vector3(q.x, pad_yeri(i).y, q.y)
		kim.rotation.y = aci
		var ates: bool = not enerji.kesik and hedef != null
		if kim == oyuncu:
			ates = ates_basili and not enerji.kesik
			hedef = _nisan(merkez, aci, 45.0, 0.3)
		elif ates:
			var f: Vector2 = hedef.nokta() - merkez
			ates = absf(angle_difference(aci, atan2(f.x, f.y))) < 0.15
		k.ates -= dt
		kim.oyna("MG_Fire" if ates else "MG_Idle")
		if ates and k.ates <= 0.0:
			k.ates = 0.16
			if hedef:
				_ates(kim, hedef, 0.35, 8.0, 1.15)
			else:
				var uc := Vector3(q.x, pad_yeri(i).y + 1.1, q.y)
				_iz(uc, uc + Vector3(sin(aci), 0, cos(aci)) * 30.0)
				_atis_cal(uc, true)

func _nisan(p: Vector2, yaw: float, menzil: float, yariaci: float) -> Node3D:
	## Bakılan yöndeki, görünen en yakın rakip.
	var en: Node3D = null
	var em := menzil
	for d in dusmanlar.values():
		if d.dustu:
			continue
		var f: Vector2 = d.nokta() - p
		if f.length() < em and absf(angle_difference(yaw, atan2(f.x, f.y))) < yariaci and dunya.ag.gorur(p, d.nokta()):
			en = d
			em = f.length()
	return en

# --- oyuncu ---

func _oyuncu_adimla(dt: float) -> void:
	var g := joy
	g.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	g.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	g = g.limit_length(1.0)
	if Input.is_physical_key_pressed(KEY_SPACE):
		ates_basili = true
	if oyuncu.dustu:
		dusme_t -= dt
		if dusme_t <= 0.0:
			_ayaga_kaldir(oyuncu)
		return
	oyuncu.can = minf(100.0, oyuncu.can + dt * 1.5)
	if surulen:
		surulen.sur(-g.y, g.x, fren_basili, dt, dunya.ag)
		surulen.position.y = dunya.yukseklik(surulen.position.x, surulen.position.z)
		oyuncu.position = surulen.position
		oyuncu.sure -= dt
		oyuncu.visible = oyuncu.sure > 0.0
		bak_yaw = lerp_angle(bak_yaw, surulen.rotation.y, minf(1.0, dt * 3.0))
		return
	if kaidede >= 0:
		return
	var e := etkilesim()
	if not e.is_empty() and e[0] == "kaldir" and eylem_basili:
		oyuncu.sure += dt
		oyuncu.oyna("CrouchIdle")
		if oyuncu.sure >= 3.0:
			_ayaga_kaldir(e[2])
			oyuncu.sure = 0.0
		return
	var yuruyor := g.length() > 0.15 and not komut
	if oyuncu.sure > 0.0 and oyuncu.klip() in ["Radio", "Exit", "StandUp", "Enter"]:
		oyuncu.sure -= dt
		if not yuruyor:
			return
	oyuncu.sure = 0.0
	if yuruyor:
		var ileri := Vector2(sin(bak_yaw), cos(bak_yaw))
		var sag := Vector2(-ileri.y, ileri.x)
		var yon := ileri * -g.y + sag * g.x
		var temas: bool = mac.s.stage == "wave" or alarm_t > 0.0
		var kl := "CrouchWalk" if comel else ("Sprint" if g.length() > 0.98 and not ates_basili else ("RifleRun" if g.length() > 0.6 and temas else ("Run" if g.length() > 0.6 else ("RifleWalk" if temas else "Walk"))))
		var adim_v: Vector2 = yon.normalized() * Ajan.HIZ[kl] * dt
		for a in [Vector2(adim_v.x, 0), Vector2(0, adim_v.y)]:
			var q: Vector2 = oyuncu.nokta() + a
			if dunya.ag.bos(q + a.normalized() * 0.25):
				oyuncu.position.x = q.x
				oyuncu.position.z = q.y
		oyuncu.don(yon, dt, 9.0)
		oyuncu.oyna(kl)
	oyuncu.position.y = dunya.yukseklik(oyuncu.position.x, oyuncu.position.z)
	if ates_basili:
		var d: Node3D = _nisan(oyuncu.nokta(), bak_yaw, 30.0, 0.5)
		var yon: Vector2 = d.nokta() - oyuncu.nokta() if d else Vector2(sin(bak_yaw), cos(bak_yaw))
		oyuncu.don(yon, dt, 14.0)
		if oyuncu.doldur > 0.0:
			oyuncu.doldur -= dt
			oyuncu.oyna("Reload")
		else:
			oyuncu.ates_bekle -= dt
			if not yuruyor:
				oyuncu.oyna("Fire")
			if oyuncu.ates_bekle <= 0.0:
				oyuncu.ates_bekle = 0.28
				oyuncu.mermi -= 1
				if d:
					_ates(oyuncu, d, 0.7, 14.0)
				else:
					var a: Vector3 = oyuncu.position + Vector3(0, 1.4, 0)
					_iz(a, a + Vector3(sin(bak_yaw), 0, cos(bak_yaw)) * 25.0)
					_atis_cal(a, true)
				if oyuncu.mermi <= 0:
					oyuncu.mermi = 24
					oyuncu.doldur = 2.0
	elif not yuruyor:
		oyuncu.doldur = 0.0
		oyuncu.oyna("CrouchIdle" if comel else ("Ready" if mac.s.stage == "wave" else "Idle"))

# --- görsel ve ses ---

func _izleri_kur() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.85, 0.4)
	var k := BoxMesh.new()
	k.size = Vector3(0.025, 0.025, 1.0)
	k.material = m
	for i in 24:
		var x := MeshInstance3D.new()
		x.mesh = k
		x.visible = false
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(x)
		_izler.append(x)

func _iz(a: Vector3, b: Vector3) -> void:
	var x: MeshInstance3D = _izler[_iz_i]
	_iz_i = (_iz_i + 1) % _izler.size()
	if a.distance_to(b) < 0.1:
		return
	x.transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) / 2)
	x.scale = Vector3(1, 1, a.distance_to(b))
	x.visible = true
	get_tree().create_timer(0.06).timeout.connect(x.hide)

func _atis_sesi() -> AudioStreamWAV:
	var n := 3000
	var veri := PackedByteArray()
	veri.resize(n * 2)
	var r := RandomNumberGenerator.new()
	r.seed = 47
	var onceki := 0.0
	for i in n:
		onceki = onceki * 0.6 + r.randf_range(-1, 1) * 0.4
		veri.encode_s16(i * 2, int(onceki * exp(-i / 450.0) * 24000))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = 22050
	s.data = veri
	return s

func _atis_cal(p: Vector3, yakin: bool) -> void:
	var m := kamera.global_position.distance_to(p)
	if m > 60.0:
		return
	var s: AudioStreamPlayer = _sesler.get("atis")
	if s == null:
		s = AudioStreamPlayer.new()
		s.stream = _atis
		s.max_polyphony = 6
		add_child(s)
		_sesler.atis = s
	s.volume_db = (-6.0 if yakin else -10.0) - m * 0.35
	s.pitch_scale = rng.randf_range(0.85, 1.1)
	s.play()

func _ses(ad: String) -> void:
	var s: AudioStreamPlayer = _sesler.get(ad)
	if s == null:
		s = AudioStreamPlayer.new()
		s.stream = load("res://ses/%s.wav" % ad)
		add_child(s)
		_sesler[ad] = s
	s.play()

# --- kamera ve girdi yardımcıları ---

func komut_degistir() -> void:
	komut = not komut
	bekleyen_emir = ""
	iptal_onizleme()
	if komut:
		ust_hedef = Vector2(oyuncu.position.x * 0.2, 0)
		ates_basili = false
		egitim_ilerle(0)
	else:
		secili = ""
	_secimi_isle()

func sec(id: String) -> void:
	secili = id if dostlar.has(id) and dostlar[id] != oyuncu else ""
	bekleyen_emir = ""
	_secimi_isle()
	if secili != "":
		_ses("Sec")

func _secimi_isle() -> void:
	for id in dostlar:
		var a: Node3D = dostlar[id]
		a.tam_zorla = a == oyuncu or id == secili
		a.isaret.text = "✚" if a.dustu else ("◆" if id == secili else "●")

func yere_dokun(p: Vector2) -> void:
	## Komut görünümünde haritaya dokunuş.
	if bekleyen_emir == "git" and secili != "":
		if emir_ver(secili, "git", p):
			bekleyen_emir = ""
		return
	for i in 4:
		var q: Array = Mac.AYAR.pads[i]
		if p.distance_to(Vector2(q[0], q[1])) < 3.5:
			if bekleyen_emir == "kaide" and secili != "":
				if emir_ver(secili, "kaide", Vector2.ZERO, i):
					bekleyen_emir = ""
			elif pad_durumu(i) == "yolda":
				kurulum_iptal(i)
			else:
				onizle(i)
			return
	var en := ""
	for id in dostlar:
		if dostlar[id] != oyuncu and dostlar[id].nokta().distance_to(p) < 2.5 \
				and (en == "" or dostlar[id].nokta().distance_to(p) < dostlar[en].nokta().distance_to(p)):
			en = id
	sec(en)
	iptal_onizleme()

func _kamera_guncelle(dt: float) -> void:
	var t: Transform3D
	if giris_t > 0.0:
		var d: Node3D = araclar[0]
		var r: Array = Mac.AYAR.relay
		var role := Vector3(r[0], 6.0, r[1])
		var k := smoothstep(0.0, 1.0, clampf((3.2 - giris_t) / 2.0, 0.0, 1.0))
		var yer := Vector3(-7, 4.5, 16).lerp(Vector3(-6, 7.0, 10), k)
		var bak: Vector3 = (d.position + Vector3(0, 1.5, 0)).lerp(role, k)
		kamera.global_transform = Transform3D(Basis(), yer).looking_at(bak)
		return
	karisim = move_toward(karisim, 1.0 if komut else 0.0, dt / 0.9)
	var ileri := Vector3(sin(bak_yaw), 0, cos(bak_yaw))
	var sag := Vector3(-ileri.z, 0, ileri.x)
	var bas: Vector3 = oyuncu.position + Vector3(0, 1.0 if comel else 1.65, 0) + sag * 0.6
	var geri := -ileri * cos(bak_egim) + Vector3.UP * sin(bak_egim)
	var mesafe := 3.4
	if surulen:
		bas = surulen.position + Vector3(0, 3.0, 0)
		mesafe = 10.0
	elif kaidede >= 0:
		bas = oyuncu.position + Vector3(0, 2.0, 0)
		mesafe = 3.0
	else:
		while mesafe > 0.8 and not dunya.ag.gorur(oyuncu.nokta(), Vector2(bas.x + geri.x * mesafe, bas.z + geri.z * mesafe)):
			mesafe -= 0.3
	var omuz := Transform3D(Basis(), bas + geri * mesafe).looking_at(bas + ileri * 3.0)
	var hedef := Vector3(ust_hedef.x, 0, ust_hedef.y + 9.0)
	var ust := Transform3D(Basis(), hedef + Vector3(0, 74, 38)).looking_at(hedef)
	kamera.global_transform = omuz.interpolate_with(ust, smoothstep(0.0, 1.0, karisim))

func kaydir(g: Vector2) -> void:
	if komut:
		ust_hedef.x = clampf(ust_hedef.x - g.x * 0.13, -35, 35)
		ust_hedef.y = clampf(ust_hedef.y - g.y * 0.13, -40, 40)
	else:
		bak_yaw -= g.x * 0.0065
		bak_egim = clampf(bak_egim + g.y * 0.004, -0.08, 0.7)

func yere_izdus(p: Vector2) -> Vector2:
	var o := kamera.project_ray_origin(p)
	var y := kamera.project_ray_normal(p)
	if y.y > -0.01:
		return Vector2.INF
	var q := o - y * (o.y / y.y)
	return Vector2(q.x, q.z)

# --- öğretici ---

const EGITIM := ["KOMUT'a dokun: üssü yukarıdan gör.", "Yeşil halkalı bir platforma dokunup silah kur.",
	"Bir askere dokunup görev ver. Boş silah kendiliğinden ateş etmez."]

func egitim_ilerle(adim_no: int) -> void:
	if egitim == adim_no:
		egitim += 1
		if egitim >= EGITIM.size():
			egitim = -1
			Ayar.yaz("egitim", true)

# --- duraklatma, sonuç, kayıt ---

func _notification(ne: int) -> void:
	if ne in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST]:
		duraklat()

func duraklat() -> void:
	if bitti or hud == null or mac == null:
		return
	durdu = true
	ates_basili = false
	eylem_basili = false
	fren_basili = false
	joy = Vector2.ZERO
	kaydet()
	hud.duraklat_goster()

func surdur() -> void:
	durdu = false

func menuye() -> void:
	if not bitti:
		kaydet()
	get_tree().change_scene_to_file("res://menu.tscn")

func yeniden() -> void:
	if FileAccess.file_exists(KAYIT):
		DirAccess.remove_absolute(KAYIT)
	get_tree().reload_current_scene()

func sonuc() -> Dictionary:
	var s: Dictionary = mac.s
	var ayakta := 0
	var toplam := 0
	for id in dostlar:
		if id != "K":
			toplam += 1
			ayakta += int(not dostlar[id].dustu)
	var tamam: int = 3 if s.stage == "won" else maxi(0, s.wave - (1 if s.stage in ["wave", "lost"] else 0))
	return {"kazandi": s.stage == "won", "role": s.hp, "dalga": tamam, "ayakta": ayakta, "toplam": toplam,
		"takviye": takviye_ani, "sure": s.elapsed}

func _bitir(_kazandi: bool) -> void:
	bitti = true
	ates_basili = false
	if egitim >= 0:
		Ayar.yaz("egitim", true)
	if FileAccess.file_exists(KAYIT):
		DirAccess.remove_absolute(KAYIT)
	_ses("Onay" if _kazandi else "Iptal")
	hud.sonuc_goster(sonuc())

func durum() -> Dictionary:
	var a := {}
	for id in dostlar:
		var x: Node3D = dostlar[id]
		a[id] = {"x": x.position.x, "z": x.position.z, "yaw": x.rotation.y, "can": x.can, "dustu": x.dustu, "emir": x.emir,
			"gorev": x.gorev, "hx": x.hedef.x, "hz": x.hedef.y, "kaide": x.kaide, "yardim": x.yardim_id, "mermi": x.mermi}
	var d := {}
	for id in mac.s.live:
		if dusmanlar.has(id):
			var x: Node3D = dusmanlar[id]
			d[id] = {"x": x.position.x, "z": x.position.z, "can": x.can, "emir": x.emir, "sure": x.sure}
	var v: Array = []
	for x in araclar:
		v.append({"x": x.position.x, "z": x.position.z, "yaw": x.rotation.y})
	return {"surum": SURUM, "mac": mac.save(), "dost": a, "dusman": d, "arac": v, "oyuncu": oyuncu.id,
		"surulen": araclar.find(surulen) if surulen else -1, "kaidede": kaidede, "enerji": enerji, "baglanti": baglanti,
		"takviye_ani": takviye_ani, "takviye_arac": takviye_arac != null, "dusme": dusme_t, "yaw": bak_yaw}

func kaydet() -> void:
	_kayit_t = 0.0
	if bitti or giris_t > 0.0:
		return
	var f := FileAccess.open(KAYIT, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(durum()))

func _yukle() -> bool:
	var k = JSON.parse_string(FileAccess.get_file_as_string(KAYIT))
	if not (k is Dictionary and int(k.get("surum", 0)) == SURUM):
		return false
	mac = Mac.new(_olay, k.mac)
	_takim_kur()
	for id in k.dost:
		var x: Dictionary = k.dost[id]
		var a: Node3D = dostlar[id] if dostlar.has(id) else _asker(id, Vector2(x.x, x.z))
		a.position = Vector3(x.x, dunya.yukseklik(x.x, x.z), x.z)
		a.rotation.y = x.yaw
		a.can = x.can
		a.emir = x.emir
		a.gorev = x.gorev
		a.hedef = Vector2(x.hx, x.hz)
		a.kaide = int(x.kaide)
		a.yardim_id = x.yardim
		a.mermi = int(x.mermi)
		if x.dustu:
			a.dusur()
	oyuncu.tam_zorla = false
	oyuncu.isaret.visible = true
	oyuncu = dostlar[k.oyuncu]
	oyuncu.tam_zorla = true
	oyuncu.isaret.visible = false
	for i in araclar.size():
		var v: Dictionary = k.arac[i]
		araclar[i].position = Vector3(v.x, dunya.yukseklik(v.x, v.z), v.z)
		araclar[i].rotation.y = v.yaw
	if k.takviye_arac:
		var v: Dictionary = k.arac[2] if k.arac.size() > 2 else {"x": 0.0, "z": 66.0, "yaw": PI}
		takviye_arac = _arac_kur("ZPT", "Takviye aracı", Vector2(v.x, v.z), v.yaw, Vector2(1.5, 3.5))
		takviye_arac.visible = mac.s.eta == null or mac.s.eta < 7.0
	for i in mac.s.pads.size():
		var p = mac.s.pads[i]
		if p != null:
			if p.timer > 0:
				_olay("build", i)
			else:
				_kaide_kur(i)
	if mac.s.stage == "wave":
		dunya.kapi(0, true, true)
		if mac.s.wave > 1:
			dunya.kapi(1, true, true)
	for id in mac.s.live:
		var x = k.dusman.get(id)
		var d := _dusman_uret(id, Vector2(x.x, x.z) if x else Vector2.INF)
		if x:
			d.can = x.can
			d.emir = x.emir
			d.sure = x.sure
			if d.emir == "etkile":
				d.dur()
	surulen = araclar[int(k.surulen)] if int(k.surulen) >= 0 else null
	if surulen:
		surulen.surucu = true
	kaidede = int(k.kaidede)
	enerji = k.enerji
	dunya.enerji(not enerji.kesik)
	baglanti = k.baglanti
	takviye_ani = k.takviye_ani
	dusme_t = k.dusme
	bak_yaw = k.yaw
	for i in araclar.size():
		_park(araclar[i], i)
	for a in dostlar.values():
		if not a.dustu and a != oyuncu:
			a.git(a.hedef, dunya.ag)
	_secimi_isle()
	return true
