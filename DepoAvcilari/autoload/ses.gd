extends Node
## Replikler varlık paketinden, efektler kodla üretilir. assets/ses/<ad>.wav ya da .ogg
## konursa üretilen efektin yerine o dosya çalar (kod değişmez).

var _konusma := AudioStreamPlayer.new()
var _efektler: Array = []
var _sira := 0
var _onbellek: Dictionary = {}
var _kuyruk: Array = []
var ortam := AudioStreamPlayer.new()

func _ready() -> void:
	add_child(_konusma)
	add_child(ortam)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_efektler.append(p)
	_konusma.finished.connect(_sonraki)

func _duzey(ad: String) -> float:
	var a: Dictionary = Oyun.d.get("ayarlar", {})
	return linear_to_db(maxf(0.0001, float(a.get(ad, 0.8))))

## Replikler üst üste binmez; kes = true öncekini susturur.
func soyle(id: String, kes: bool = true) -> void:
	var p := "res://depo_v1/ses/%s.wav" % id
	if id == "" or not ResourceLoader.exists(p):
		return
	if kes:
		_kuyruk.clear()
		_konusma.stop()
	elif _konusma.playing:
		_kuyruk.append(id)
		return
	_konusma.stream = load(p)
	_konusma.volume_db = _duzey("ses")
	_konusma.play()

func _sonraki() -> void:
	if not _kuyruk.is_empty():
		soyle(_kuyruk.pop_front())

func sus() -> void:
	_kuyruk.clear()
	_konusma.stop()

func cal(ad: String, perde: float = 1.0) -> void:
	var s := _efekt(ad)
	if s == null:
		return
	var p: AudioStreamPlayer = _efektler[_sira]
	_sira = (_sira + 1) % _efektler.size()
	p.stream = s
	p.pitch_scale = perde
	p.volume_db = _duzey("efekt")
	p.play()

func _efekt(ad: String) -> AudioStream:
	if _onbellek.has(ad):
		return _onbellek[ad]
	for uz in ["ogg", "wav"]:
		var p := "res://assets/ses/%s.%s" % [ad, uz]
		if ResourceLoader.exists(p):
			_onbellek[ad] = load(p)
			return _onbellek[ad]
	var s: AudioStream = null
	match ad:
		"tik": s = _uret(0.05, func(t, r): return sin(t * 5200.0) * exp(-t * 90.0) * 0.4)
		"teklif": s = _uret(0.18, func(t, r): return (sin(t * 4150.0) + sin(t * 6220.0) * 0.5) * exp(-t * 20.0) * 0.35)
		"para": s = _uret(0.5, func(t, r): return (sin(t * 8290.0) * float(t < 0.12) + sin(t * 11060.0) * float(t >= 0.09)) * exp(-t * 7.0) * 0.3)
		"kilit": s = _uret(0.35, func(t, r): return r * (exp(-t * 60.0) + exp(-absf(t - 0.2) * 90.0)) * 0.5 + sin(t * 2400.0) * exp(-t * 14.0) * 0.2)
		"kepenk": s = _uret(2.6, func(t, r): return (r * 0.35 + sin(t * 430.0 + sin(t * 37.0) * 6.0) * 0.18) * (0.55 + 0.45 * signf(sin(t * 88.0))) * minf(1.0, t * 6.0) * minf(1.0, (2.6 - t) * 3.0))
		"bant": s = _uret(0.16, func(t, r): return r * (0.35 + 0.3 * sin(t * 900.0)) * exp(-t * 12.0))
		"karton": s = _uret(0.3, func(t, r): return r * exp(-t * 13.0) * 0.35)
		"kapak": s = _uret(0.4, func(t, r): return sin(t * (700.0 - t * 600.0)) * exp(-t * 9.0) * 0.4 + r * exp(-t * 40.0) * 0.3)
		"kesif": s = _uret(1.1, func(t, r): return (sin(t * 3290.0) * float(t < 0.18) + sin(t * 4150.0) * float(t >= 0.18 and t < 0.36) + (sin(t * 4930.0) + sin(t * 6580.0) * 0.5) * float(t >= 0.36)) * exp(-maxf(0.0, t - 0.36) * 4.0) * 0.28)
		"seviye": s = _uret(0.9, func(t, r): return sin(TAU * (330.0 + 110.0 * floorf(t * 8.0)) * t) * exp(-t * 2.5) * 0.25)
		"zil": s = _uret(1.0, func(t, r): return (sin(t * 12566.0) + sin(t * 15080.0) * 0.6) * exp(-t * 5.0) * 0.22)
		"hata": s = _uret(0.25, func(t, r): return signf(sin(t * 900.0)) * exp(-t * 12.0) * 0.18)
		"motor": s = _uret(1.4, func(t, r): return (signf(sin(TAU * (42.0 + t * 22.0) * t)) * 0.22 + r * 0.1) * minf(1.0, t * 5.0) * minf(1.0, (1.4 - t) * 3.0))
		"supurme": s = _uret(0.22, func(t, r): return r * sin(t * PI / 0.22) * 0.18)
	_onbellek[ad] = s
	return s

func _uret(sure: float, f: Callable) -> AudioStreamWAV:
	var hiz := 22050
	var n := int(sure * hiz)
	var b := PackedByteArray()
	b.resize(n * 2)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var onceki := 0.0
	for i in n:
		onceki = lerpf(onceki, r.randf_range(-1.0, 1.0), 0.55)
		b.encode_s16(i * 2, int(clampf(f.call(float(i) / hiz, onceki), -1.0, 1.0) * 30000))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = hiz
	s.data = b
	return s
