extends Node
## Seslerin çoğu çalışma anında üretilir. Kayıtlar ses/ altındadır: görevli uyarıları, sinematik
## replikleri (ses/konusma), dağ operasyonu paketi (ses/karayel) ve genel paket (ses/saha, efekt, ortam,
## arayuz; kaynak/ses/v3.py üretir). Kaydı olan ses kayıttan, olmayan üretilerek çalınır.

# Paketteki repliklerin sözleri; altyazı buradan yazılır.
const SOZ := {
	"d_komutan_02": "Arkadaşlar, hazır olun.", "d_komutan_03": "Geldik. Herkes araçtan insin.", "d_komutan_04": "Beni takip edin.",
	"d_komutan_09": "Herkes durum bildirsin.", "d_personel_01": "Emredersiniz komutanım.", "d_personel_02": "Personel hazır.",
	"d_personel_04": "Geliyorum.", "d_personel_05": "Burada bekliyorum.", "d_personel_07": "İyiyim komutanım!",
	"d_personel_10": "Yaralıyla ilgileniyorum.", "r_komutan_01": "Merkez, Karayel intikal hâlinde.",
	"r_merkez_01": "Karayel, merkez dinlemede.", "r_merkez_02": "Anlaşıldı Karayel. Görev bölgesine yaklaşıyorsunuz.",
	"r_merkez_04": "Destek aracı yolda."}
const ADIM := ["bot1", "bot2", "bot3", "bot4", "bot5", "bot6"]

const HZ := 22050
var _kanal: Array[AudioStreamPlayer] = []
var _bellek := {}
var _ugultu: AudioStreamPlayer
var _sira := 0

func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_kanal.append(p)
	_ugultu = AudioStreamPlayer.new()
	_ugultu.volume_db = -80
	add_child(_ugultu)
	var u: AudioStreamOggVorbis = _yukle("ortam/kalabalik_sakin")
	u.loop = true
	_ugultu.stream = u

func _dalga(d: PackedByteArray, dongu := false) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	w.data = d
	if dongu:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = d.size() / 2
	return w

func ton(a: float, b: float, sn: float, ses := .35, gecikme := 0.0) -> void:
	if not Oyun.k.ses or DisplayServer.get_name() == "headless": return
	if gecikme > 0: await get_tree().create_timer(gecikme).timeout
	var ad := "%d_%d_%d" % [a, b, sn * 1000]
	if not _bellek.has(ad):
		var n := int(HZ * sn)
		var d := PackedByteArray()
		d.resize(n * 2)
		var faz := 0.0
		for i in n:
			var t := float(i) / n
			faz += lerpf(a, b, t) / HZ
			var uc := 4 * absf(fposmod(faz, 1.0) - .5) - 1
			d.encode_s16(i * 2, int(uc * (1 - t) * minf(1, i / 60.0) * 14000))
		_bellek[ad] = _dalga(d)
	_cal(_bellek[ad], ses)

## Süzülmüş gürültü: cop, gaz, su, patlama. tiz 0 boğuk, 1 cızırtılı.
var _son_g := {}
func gurultu(ad: String, sn: float, tiz: float, ses := .3, gecikme := 0.0) -> void:
	if not Oyun.k.ses or DisplayServer.get_name() == "headless": return
	if gecikme > 0: await get_tree().create_timer(gecikme).timeout
	if ad == "silah" and (sn < .45 or sn < .9 and tiz > .3): return _atis(ses)      # gerisi patlama
	if ad == "alev": return motor("o:alev", ses, 1500)
	var t := Time.get_ticks_msec()
	if t - _son_g.get(ad, -999) < 70: return
	_son_g[ad] = t
	var yol := _kayitli(ad, sn, tiz)
	if yol != "": return _cal(_yukle(yol), minf(1.0, ses * 1.5))
	var anahtar := "g_%s_%d_%d" % [ad, sn * 100, tiz * 100]      # aynı adın boğuk ve tiz hâlleri ayrı seslerdir
	if not _bellek.has(anahtar):
		var n := int(HZ * sn)
		var d := PackedByteArray()
		d.resize(n * 2)
		var x := 0.0
		var surekli := sn > .8
		for i in n:
			var u := float(i) / n
			var h := randf_range(-1, 1)
			x = lerpf(x, h, .06 + tiz * .5)
			var y := lerpf(x * 2.2, h - x, clampf(tiz * 2 - 1, 0, 1))
			var zarf := minf(1, i / 900.0) * minf(1, (1 - u) * 3) if surekli else pow(1 - u, 3) * minf(1, i / 25.0)
			var tok := sin(TAU * lerpf(150, 60, u) * i / HZ) * (1 - tiz) * .9 if not surekli else 0.0
			d.encode_s16(i * 2, int(clampf((y + tok) * zarf, -1, 1) * 20000))
		_bellek[anahtar] = _dalga(d)
	_cal(_bellek[anahtar], ses)

## Üretilen sesin yerine geçen kayıt; yoksa "".
func _kayitli(ad: String, sn: float, tiz: float) -> String:
	match ad:
		"silah": return "efekt/patlama_buyuk" if sn >= .9 else "efekt/patlama_%d" % (1 + randi() % 2)
		"cop": return "efekt/cop_%d" % (1 + randi() % 4) if sn < .13 else "efekt/bariyer" if sn >= .3 else "efekt/kalkan_%d" % (1 + randi() % 3)
		"savur": return "efekt/savur_%d" % (1 + randi() % 3)
		"pop": return "efekt/gaz_atar_%d" % (1 + randi() % 2)
		"su": return "efekt/su_hortum" if tiz > .6 else "efekt/su_bosalt"
		"tis": return "efekt/gaz_tis"
		"sis": return "efekt/sis"
		"flas": return "efekt/flasbang"
		"fisek": return "efekt/fisek"
		"motor": return "ortam/jet"
	return ""

func _yukle(yol: String) -> AudioStream: return load("res://ses/%s.ogg" % yol)

## Genel paketten tek seferlik efekt: kapı kırma, kelepçe, çarpışma...
func vur(ad: String, ses := .7) -> void:
	if not Oyun.k.ses or DisplayServer.get_name() == "headless": return
	var t := Time.get_ticks_msec()
	if t - _son_g.get(ad, -999) < 400: return
	_son_g[ad] = t
	_cal(_yukle("efekt/" + ad), ses)

## Saha repliği: aynı söz sık tekrarlanmaz, iki kişi aynı anda konuşmaz; acil söz ötekini keser.
const CESIT := {"anlasildi": 4, "bolge_temiz": 2, "dagilin": 2, "ekip_vardi": 3, "ekip_yolda": 3, "emredersin": 3, "flas": 2,
	"imdat": 2, "jandarma_dur": 3, "merkez_ihbar": 3, "polis_birak": 3, "polis_dur": 3, "supheli_tamam": 2, "temas": 2, "yaralimiz": 2}
const ACIL := ["bomba", "temas", "yaralimiz", "vip_nisanci", "vip_arka_uyari"]
var _sahaci: AudioStreamPlayer
var _saha_an := {}
func saha(ad: String, ara := 8.0) -> void:
	if not Oyun.k.ses or DisplayServer.get_name() == "headless": return
	var t := Time.get_ticks_msec()
	if t - _saha_an.get(ad, -999999) < ara * 1000: return
	if _sahaci == null:
		_sahaci = AudioStreamPlayer.new()
		add_child(_sahaci)
	if _sahaci.playing and not ad in ACIL: return
	if _replik != null and _replik.playing: return
	_saha_an[ad] = t
	_sahaci.stream = _yukle("saha/%s%s" % [ad, "_%d" % (1 + randi() % CESIT[ad]) if CESIT.has(ad) else ""])
	_sahaci.play()

## Paketten tek seferlik efekt.
func efekt(ad: String, ses := 1.0, gecikme := 0.0) -> void:
	if not Oyun.k.ses or DisplayServer.get_name() == "headless": return
	if gecikme > 0: await get_tree().create_timer(gecikme).timeout
	_cal(kayit(ad), ses)

func kayit(ad: String) -> AudioStream: return load("res://ses/karayel/%s.ogg" % ad)

func adim_sesi(ses := .3) -> void: efekt(ADIM[randi() % ADIM.size()], ses)

## Silah sesi uzun yankılıdır; öteki sesleri boğmasın diye kendi kanallarında ve seyrek çalar.
var _atici: Array[AudioStreamPlayer] = []
var _atis_an := 0
func _atis(ses: float) -> void:
	var an := Time.get_ticks_msec()
	if an - _atis_an < 140: return
	_atis_an = an
	if _atici.is_empty():
		for i in 4:
			var p := AudioStreamPlayer.new()
			add_child(p)
			_atici.append(p)
	var z := randf()
	_sira = (_sira + 1) % _atici.size()
	var c := _atici[_sira % _atici.size()]
	c.stream = kayit("uzak") if z < .08 else kayit("seri") if z < .2 else _yukle("efekt/silah_%s_%d" % ["tabanca" if ses < .4 else "tufek", 1 + randi() % 3])
	c.pitch_scale = randf_range(.94, 1.07)
	c.volume_db = linear_to_db(ses)
	c.play()

## Telsiz replikleri sıraya girer, üst üste binmez.
var _kuyruk: Array = []
var _telsizci: AudioStreamPlayer
func telsiz_soz(ad: String) -> void:
	if not Oyun.k.ses or DisplayServer.get_name() == "headless": return
	if _kuyruk.size() < 3 and not ad in _kuyruk: _kuyruk.append(ad)

func _cal(w: AudioStream, ses: float) -> void:
	_sira = (_sira + 1) % _kanal.size()
	_kanal[_sira].stream = w
	_kanal[_sira].volume_db = linear_to_db(ses)
	_kanal[_sira].play()

## Hava araçlarının sürekli sesi. Her karede istenir; istenmezse (duraklama, görev sonu) kendiliğinden söner.
var _motor := {}
func motor(ad: String, ses: float, tut := 0) -> void:
	if not Oyun.k.ses or DisplayServer.get_name() == "headless": return
	if not _motor.has(ad):
		var p := AudioStreamPlayer.new()
		if ad.begins_with("k:"):      # paketteki ortam döngüsü
			var w: AudioStreamOggVorbis = kayit(ad.substr(2))
			w.loop = true
			p.stream = w
		elif ad.begins_with("o:") or ad in ["heli", "ucak"]:
			var yol := "ortam/helikopter" if ad == "heli" else "ortam/ucak" if ad == "ucak" else "efekt/alev" if ad == "o:alev" else "ortam/" + ad.substr(2)
			var w: AudioStreamOggVorbis = _yukle(yol)
			w.loop = true
			p.stream = w
		else: p.stream = _motor_dalga(ad)
		add_child(p)
		_motor[ad] = {"p": p, "simdi": 0.0, "hedef": 0.0, "kare": -1, "kadar": 0}
	var m: Dictionary = _motor[ad]
	var kare := Engine.get_process_frames()
	m.hedef = maxf(m.hedef, ses) if m.kare == kare else ses
	m.kare = kare
	m.kadar = Time.get_ticks_msec() + tut

func _process(dt: float) -> void:
	_muzik_isle(dt)
	if not _kuyruk.is_empty():
		if _telsizci == null:
			_telsizci = AudioStreamPlayer.new()
			add_child(_telsizci)
		if not _telsizci.playing:
			efekt("tus", .5)
			_telsizci.stream = kayit(_kuyruk.pop_front())
			_telsizci.play()
	for m in _motor.values():
		var hedef: float = m.hedef if (Engine.get_process_frames() - m.kare < 4 or Time.get_ticks_msec() < m.kadar) and Oyun.k.ses else 0.0
		m.simdi = move_toward(m.simdi, hedef, dt * 1.4)
		var p: AudioStreamPlayer = m.p
		if m.simdi <= .001:
			if p.playing: p.stop()
			continue
		p.volume_db = linear_to_db(m.simdi)
		if not p.playing: p.play()

## Bir saniyelik döngü; bütün frekanslar tam sayı olduğu için ek yeri duyulmaz.
func _motor_dalga(ad: String) -> AudioStreamWAV:
	var d := PackedByteArray()
	d.resize(HZ * 2)
	var x := 0.0
	var y := 0.0
	for i in HZ:
		var t := float(i) / HZ
		var h := randf_range(-1, 1)
		var v := 0.0
		if ad == "heli":
			# Saniyede on bir pala vuruşu, üstünde ince türbin ıslığı.
			x = lerpf(x, h, .12)
			var vur := pow(maxf(0.0, sin(TAU * 11 * t)), 6)
			v = x * (.5 + 4.2 * vur) + sin(TAU * 55 * t) * vur * .55 + sin(TAU * 165 * t) * vur * .3 + sin(TAU * 1240 * t) * .035
		else:
			# Pervaneli uçak: kalın uğultu, harmonikleri ve iki motorun vuruşması.
			x = lerpf(x, h, .2)
			y = lerpf(y, h, .02)
			for k in 6: v += (2.0 * fposmod(92.0 * (k + 1) * t, 1.0) - 1.0) * .2 / (k + 1) + sin(TAU * (92 * (k + 1) + 4) * t) * .16 / (k + 1)
			v = v * (1.0 + .18 * sin(TAU * 8 * t)) + x * .25 + y * 1.2
		d.encode_s16(i * 2, int(clampf(v * .8, -1, 1) * 24000))
	return _dalga(d, true)

## Sinematik repliği: ses/konusma içindeki kayıt (kaynak/ses/v3.py üretir). Dönen: süre, kayıt yoksa 0.
var _replik: AudioStreamPlayer
func konus(kim: String, metin: String, ses := 1.0) -> float:
	sus()
	var yol := "res://ses/konusma/%s.ogg" % (kim + metin).md5_text().left(10)
	if not ResourceLoader.exists(yol): return 0.0
	var w: AudioStream = load(yol)
	if Oyun.k.ses and DisplayServer.get_name() != "headless":
		if _replik == null:
			_replik = AudioStreamPlayer.new()
			add_child(_replik)
		_replik.stream = w
		_replik.volume_db = linear_to_db(ses)
		_replik.play()
	return w.get_length()
## Helikopter kabini konuşması (ses/kabin).
func kabin(ad: String) -> void:
	if not Oyun.k.ses or DisplayServer.get_name() == "headless": return
	if _replik == null:
		_replik = AudioStreamPlayer.new()
		add_child(_replik)
	_replik.stream = _yukle("kabin/" + ad)
	_replik.volume_db = 0.0
	_replik.play()

func sus() -> void:
	_kuyruk.clear()
	if _telsizci != null: _telsizci.stop()
	if _replik != null: _replik.stop()

## Paketten sinematik repliği; dönen süre. Telsiz ve sinematik aynı anda konuşmaz.
func repliki_cal(ad: String) -> float:
	sus()
	var w := kayit(ad)
	if Oyun.k.ses and DisplayServer.get_name() != "headless":
		if _replik == null:
			_replik = AudioStreamPlayer.new()
			add_child(_replik)
		_replik.stream = w
		_replik.volume_db = 0.0
		_replik.play()
	return w.get_length()

func uyari(jandarma := false) -> void: saha("jandarma_dur" if jandarma else ["polis_dur", "polis_dur", "polis_birak"].pick_random(), 5.0)
func flas_de() -> void: saha("flas", 4.0)

func arayuz(ad: String, ses := .8) -> void:
	if not Oyun.k.ses or DisplayServer.get_name() == "headless": return
	_cal(_yukle("arayuz/" + ad), ses)
func tik() -> void: arayuz("tik", .5)
func hata() -> void: arayuz("hata", .7)
func telsiz() -> void: efekt("bip", .45)
func para() -> void: arayuz("para", .7)
func zafer() -> void: arayuz("basari", .8)

## Fon müziği: "menu", "operasyon" ya da "" (sessiz). Geçiş yumuşaktır.
var _muzikler := {}
var _muzik_ad := ""
func muzik(ad: String) -> void:
	_muzik_ad = ad if Oyun.k.ses and Oyun.k.get("muzik", true) and DisplayServer.get_name() != "headless" else ""
	if _muzik_ad == "" or _muzikler.has(_muzik_ad): return
	var p := AudioStreamPlayer.new()
	var w: AudioStreamOggVorbis = _yukle("arayuz/%s_muzik" % _muzik_ad)
	w.loop = true
	p.stream = w
	p.volume_db = -60.0
	add_child(p)
	_muzikler[_muzik_ad] = p

func _muzik_isle(dt: float) -> void:
	for ad in _muzikler:
		var p: AudioStreamPlayer = _muzikler[ad]
		var su := db_to_linear(p.volume_db)
		su = move_toward(su, (.22 if ad == "menu" else .14) if ad == _muzik_ad else 0.0, dt * .25)
		if su <= .001:
			if p.playing: p.stop()
			p.volume_db = -60.0
			continue
		p.volume_db = linear_to_db(su)
		if not p.playing: p.play()

## Kısa siren: döngü kaydından birkaç saniye, sonunda söner.
var _sirenci: AudioStreamPlayer
func siren(tur := "polis") -> void:
	if not Oyun.k.ses or DisplayServer.get_name() == "headless": return
	if _sirenci == null:
		_sirenci = AudioStreamPlayer.new()
		add_child(_sirenci)
	if _sirenci.playing: return
	_sirenci.stream = _yukle("ortam/siren_" + tur)
	_sirenci.volume_db = linear_to_db(.45)
	_sirenci.play()
	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(_sirenci, "volume_db", -40.0, 1.0)
	tw.tween_callback(_sirenci.stop)

## 0 sessiz, 1 en yoğun kalabalık.
func kalabalik(oran: float) -> void:
	var hedef := -80.0 if oran <= 0 or not Oyun.k.ses else linear_to_db(.05 + oran * .3)
	if hedef > -79 and not _ugultu.playing: _ugultu.play()
	_ugultu.volume_db = move_toward(_ugultu.volume_db, hedef, 3)
	if _ugultu.volume_db <= -79 and _ugultu.playing: _ugultu.stop()
