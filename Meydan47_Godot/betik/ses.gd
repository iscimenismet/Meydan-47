extends Node
## Bütün sesler çalışma anında üretilir, ses dosyası gerekmez.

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
	var n := HZ * 2
	var d := PackedByteArray()
	d.resize(n * 2)
	var x := 0.0
	for i in n:
		x = x * .93 + randf_range(-1, 1) * .07
		var kenar := minf(1.0, minf(i, n - i) / 800.0)
		d.encode_s16(i * 2, int(clampf(x * (2.2 + sin(i * TAU / n * 3)) * kenar, -1, 1) * 22000))
	_ugultu.stream = _dalga(d, true)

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
	var t := Time.get_ticks_msec()
	if t - _son_g.get(ad, -999) < 70: return
	_son_g[ad] = t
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

func _cal(w: AudioStream, ses: float) -> void:
	_sira = (_sira + 1) % _kanal.size()
	_kanal[_sira].stream = w
	_kanal[_sira].volume_db = linear_to_db(ses)
	_kanal[_sira].play()

## Hava araçlarının sürekli sesi. Her karede istenir; istenmezse (duraklama, görev sonu) kendiliğinden söner.
var _motor := {}
func motor(ad: String, ses: float) -> void:
	if not Oyun.k.ses or DisplayServer.get_name() == "headless": return
	if not _motor.has(ad):
		var p := AudioStreamPlayer.new()
		p.stream = _motor_dalga(ad)
		add_child(p)
		_motor[ad] = {"p": p, "simdi": 0.0, "hedef": 0.0, "kare": -1}
	var m: Dictionary = _motor[ad]
	var kare := Engine.get_process_frames()
	m.hedef = maxf(m.hedef, ses) if m.kare == kare else ses
	m.kare = kare

func _process(dt: float) -> void:
	for m in _motor.values():
		var hedef: float = m.hedef if Engine.get_process_frames() - m.kare < 4 and Oyun.k.ses else 0.0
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

## Görevlilerin sesli uyarısı: kısa konuşma kaydı.
var _soz := {}
func soz(ad: String, ses := .8) -> void:
	if not Oyun.k.ses or DisplayServer.get_name() == "headless": return
	if not _soz.has(ad): _soz[ad] = load("res://ses/%s.wav" % ad)
	if _soz[ad] != null: _cal(_soz[ad], ses)
func uyari(jandarma := false) -> void: soz("jandarma" if jandarma else "polis", .95)
func flas_de() -> void: soz("flas", .9)

func tik() -> void: ton(500, 620, .07, .2)
func hata() -> void: ton(210, 150, .16)
func telsiz() -> void:
	ton(880, 905, .12)
	ton(1120, 1040, .15, .35, .11)
func para() -> void:
	ton(880, 1180, .09)
	ton(1320, 1560, .13, .3, .07)
func zafer() -> void:
	var g := 0.0
	for f in [523, 659, 784, 1046]:
		ton(f, f * 1.01, .28, .35, g)
		g += .11
func siren() -> void:
	for i in 3:
		ton(620, 980, .22, .2, i * .44)
		ton(980, 620, .22, .2, i * .44 + .22)

## 0 sessiz, 1 en yoğun kalabalık.
func kalabalik(oran: float) -> void:
	var hedef := -80.0 if oran <= 0 or not Oyun.k.ses else linear_to_db(.05 + oran * .3)
	if hedef > -79 and not _ugultu.playing: _ugultu.play()
	_ugultu.volume_db = move_toward(_ugultu.volume_db, hedef, 3)
	if _ugultu.volume_db <= -79 and _ugultu.playing: _ugultu.stop()
