class_name Karakter
extends Node3D
## Eklemli insan figürü: nefes, bakınma, kol bağlama, teklif kaldırma, sevinme/üzülme, yürüme.

var _govde := Node3D.new()
var _bas := Node3D.new()
var _kol: Array = []    # omuz
var _on: Array = []     # dirsek
var _bacak: Array = []
var _t := 0.0
var _poz := 0           # 0 serbest, 1 kollar bağlı, 2 eller cepte, 3 telefon
var _bekle := 3.0
var _bak := 0.0
var _eylem := ""
var _eylem_t := 0.0
var _hedef = null
var hareketli := true

func kur(ust: Color, alt: Color, aksesuar: String = "", tohum: int = 1) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	_t = r.randf() * 20.0
	_poz = r.randi() % 3
	scale = Vector3.ONE * r.randf_range(0.94, 1.05)
	var ten := Modeller.mat(["#e0b193", "#c9946f", "#b07a56", "#ecc4a6"][r.randi() % 4], 0.65)
	var um := Modeller.mat(ust, 0.85, 0.0, "kumas", 9.0)
	var am := Modeller.mat(alt, 0.9, 0.0, "kumas", 9.0)
	var sac := Modeller.mat(["#1d1510", "#3b2a1c", "#6b6560", "#141210"][r.randi() % 4], 0.9)
	var ayak := Modeller.mat("#1b1714", 0.5)
	for s in [-1, 1]:
		var k := Node3D.new()
		k.position = Vector3(s * 0.1, 0.9, 0)
		add_child(k)
		_bacak.append(k)
		Modeller.silindir(k, 0.068, 0.46, am, Vector3(0, -0.23, 0), Vector3.ZERO, 0.085)
		Modeller.silindir(k, 0.056, 0.42, am, Vector3(0, -0.66, 0), Vector3.ZERO, 0.068)
		Modeller.kutu(k, Vector3(0.11, 0.07, 0.23), ayak, Vector3(0, -0.865, 0.045))
	_govde.position = Vector3(0, 0.9, 0)
	add_child(_govde)
	Modeller.silindir(_govde, 0.15, 0.17, am, Vector3(0, 0.03, 0))
	Modeller.silindir(_govde, 0.145, 0.44, um, Vector3(0, 0.32, 0), Vector3.ZERO, 0.19).scale = Vector3(1.1, 1, 0.72)
	Modeller.kure(_govde, 0.19, um, Vector3(0, 0.52, 0), Vector3(1.12, 0.55, 0.72))
	Modeller.silindir(_govde, 0.05, 0.09, ten, Vector3(0, 0.62, 0))
	_bas.position = Vector3(0, 0.66, 0)
	_govde.add_child(_bas)
	Modeller.kure(_bas, 0.11, ten, Vector3(0, 0.11, 0), Vector3(0.93, 1.15, 0.98))
	Modeller.kure(_bas, 0.115, sac, Vector3(0, 0.155, -0.02), Vector3(0.98, 0.9, 1.0))
	Modeller.kutu(_bas, Vector3(0.022, 0.035, 0.035), ten, Vector3(0, 0.1, 0.112))
	for x in [-0.037, 0.037]:
		Modeller.kure(_bas, 0.012, Modeller.mat("#1a1512", 0.2), Vector3(x, 0.13, 0.1))
		Modeller.kutu(_bas, Vector3(0.04, 0.008, 0.01), sac, Vector3(x, 0.158, 0.102))
		Modeller.kure(_bas, 0.022, ten, Vector3(x * 2.8, 0.11, 0))
	Modeller.kutu(_bas, Vector3(0.048, 0.009, 0.01), Modeller.mat("#8a4f45"), Vector3(0, 0.05, 0.099))
	match aksesuar:
		"kasket":
			Modeller.kure(_bas, 0.12, Modeller.mat(alt.lightened(0.12), 0.9), Vector3(0, 0.19, -0.01), Vector3(1.02, 0.55, 1.05))
			Modeller.kutu(_bas, Vector3(0.15, 0.015, 0.09), Modeller.mat(alt.lightened(0.12), 0.9), Vector3(0, 0.19, 0.11))
		"fotr":
			Modeller.silindir(_bas, 0.18, 0.012, ayak, Vector3(0, 0.2, 0))
			Modeller.silindir(_bas, 0.105, 0.11, ayak, Vector3(0, 0.26, 0), Vector3.ZERO, 0.09)
		"baret":
			Modeller.kure(_bas, 0.13, Modeller.mat("#f2b01e", 0.3), Vector3(0, 0.185, 0), Vector3(1.0, 0.7, 1.05))
		"gozluk":
			for x in [-0.04, 0.04]:
				Modeller.kutu(_bas, Vector3(0.058, 0.032, 0.006), Modeller.mat("#0c0e12", 0.05, 0.6), Vector3(x, 0.13, 0.114))
			Modeller.kutu(_bas, Vector3(0.025, 0.006, 0.006), ayak, Vector3(0, 0.137, 0.115))
	for s in [-1, 1]:
		var omuz := Node3D.new()
		omuz.position = Vector3(s * 0.235, 0.52, 0)
		_govde.add_child(omuz)
		_kol.append(omuz)
		Modeller.kure(omuz, 0.062, um, Vector3.ZERO)
		Modeller.silindir(omuz, 0.043, 0.3, um, Vector3(0, -0.15, 0), Vector3.ZERO, 0.056)
		var dirsek := Node3D.new()
		dirsek.position = Vector3(0, -0.3, 0)
		omuz.add_child(dirsek)
		_on.append(dirsek)
		Modeller.silindir(dirsek, 0.032, 0.27, um, Vector3(0, -0.13, 0), Vector3.ZERO, 0.043)
		Modeller.kure(dirsek, 0.04, ten, Vector3(0, -0.29, 0), Vector3(0.8, 1.25, 0.6))

## eylem: "teklif", "sevinc", "uzgun", "sasir", "gosterme"
func oyna(eylem: String) -> void:
	_eylem = eylem
	_eylem_t = 0.0

func yuru(nokta: Vector3) -> void:
	_hedef = nokta

func _process(dt: float) -> void:
	if not hareketli:
		return
	_t += dt
	_bekle -= dt
	if _bekle <= 0.0:
		_bekle = randf_range(2.5, 7.0)
		_bak = randf_range(-0.6, 0.6)
		if randf() < 0.4:
			_poz = randi() % 4
	var om := [Vector3(0, 0, -0.08), Vector3(0, 0, 0.08)]
	var dr := [Vector3(-0.12, 0, 0), Vector3(-0.12, 0, 0)]
	var bas := Vector3(0, _bak, 0)
	var egim := Vector3(0, sin(_t * 0.4) * 0.05, 0)
	var bacak := [0.0, 0.0]
	match _poz:
		1:
			om = [Vector3(-0.35, 0, 0.16), Vector3(-0.35, 0, -0.16)]
			dr = [Vector3(-1.25, 0, 1.0), Vector3(-1.4, 0, -1.0)]
		2:
			om = [Vector3(0.12, 0, -0.2), Vector3(0.12, 0, 0.2)]
			dr = [Vector3(-0.35, 0, 0.35), Vector3(-0.35, 0, -0.35)]
		3:
			om[1] = Vector3(-0.35, 0, 0.05)
			dr[1] = Vector3(-1.55, 0, -0.25)
			bas = Vector3(0.38, -0.1, 0)
	if _hedef != null:
		var f: Vector3 = _hedef - position
		f.y = 0
		if f.length() < 0.06:
			_hedef = null
		else:
			position += f.normalized() * minf(f.length(), 1.15 * dt)
			rotation.y = lerp_angle(rotation.y, atan2(f.x, f.z), minf(1.0, dt * 8.0))
			var s := sin(_t * 7.0) * 0.55
			bacak = [s, -s]
			om = [Vector3(-s * 0.7, 0, -0.08), Vector3(s * 0.7, 0, 0.08)]
			dr = [Vector3(-0.3, 0, 0), Vector3(-0.3, 0, 0)]
	if _eylem != "":
		_eylem_t += dt
		match _eylem:
			"teklif":
				om[1] = Vector3(-2.75, 0, 0.18)
				dr[1] = Vector3(-0.25, 0, 0)
				bas.x = -0.08
			"sevinc":
				om = [Vector3(-2.5, 0, -0.35), Vector3(-2.5, 0, 0.35)]
				dr = [Vector3(-0.5, 0, 0), Vector3(-0.5, 0, 0)]
			"uzgun":
				bas = Vector3(0.45, sin(_eylem_t * 6.0) * 0.25, 0)
				egim.x = 0.08
			"sasir":
				om = [Vector3(-0.9, 0, -0.35), Vector3(-0.9, 0, 0.35)]
				dr = [Vector3(-1.6, 0, 0), Vector3(-1.6, 0, 0)]
				bas.x = -0.2
			"gosterme":
				om[1] = Vector3(-1.5, 0.35, 0.1)
				dr[1] = Vector3(-0.1, 0, 0)
		if _eylem_t > 1.5:
			_eylem = ""
	var k := minf(1.0, dt * 7.0)
	for i in 2:
		_kol[i].rotation = _kol[i].rotation.lerp(om[i], k)
		_on[i].rotation = _on[i].rotation.lerp(dr[i], k)
		_bacak[i].rotation.x = lerpf(_bacak[i].rotation.x, bacak[i], minf(1.0, dt * 12.0))
	_bas.rotation = _bas.rotation.lerp(bas, minf(1.0, dt * 3.5))
	_govde.rotation = _govde.rotation.lerp(egim, minf(1.0, dt * 2.0))
	_govde.position.y = 0.9 + sin(_t * 1.9) * 0.004
