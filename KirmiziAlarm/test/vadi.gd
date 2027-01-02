extends SceneTree
## Maçı ekransız oynar: godot --headless --fixed-fps 30 --audio-driver Dummy -s test/vadi.gd -- <strateji> <tekrar>
## strateji: hic (hiçbir şey yapmaz), orta (yalnız mevzi), iyi (silah, mevzi, takviye, onarım)
var v: Node
func _initialize(): _g.call_deferred()
func _g():
	var arg := OS.get_cmdline_user_args()
	var yol: String = arg[0] if arg.size() else "iyi"
	var tekrar := int(arg[1]) if arg.size() > 1 else 1
	var Ayar = load("res://betik/vadi/ayar.gd")
	for n in tekrar:
		Ayar.devam = false
		v = load("res://vadi.tscn").instantiate(); root.add_child(v)
		v.set_process(false)
		v.rng.seed = 100 + n
		v.gec()
		if yol == "iyi": _hazirlik()
		var t := 0.0
		var en_cok := 0
		var son_dalga := 0
		while not v.bitti and t < 900.0:
			v.adim(0.1); t += 0.1
			en_cok = maxi(en_cok, v.mac.s.live.size())
			if yol != "hic": _oyna(t, yol == "iyi")
			if v.mac.s.wave != son_dalga:
				son_dalga = v.mac.s.wave
				print("  dalga ", son_dalga, " t=", int(t), " role=", v.mac.s.hp)
			if int(t * 10) % 300 == 0: await process_frame
		var r: Dictionary = v.sonuc()
		print("SONUC %s #%d: %s role=%d dalga=%d ayakta=%d/%d sure=%d en_cok_rakip=%d silah=%s" % [yol, n,
			"KAZANDI" if r.kazandi else ("KAYBETTI" if v.bitti else "BITMEDI"), r.role, r.dalga, r.ayakta, r.toplam, int(t), en_cok, v.kaideler.keys()])
		v.free()
		await process_frame
	quit()
func _hazirlik():
	v.komut_degistir()
	for i in [0, 1]:
		v.onizle(i); v.kurulum_onayla()
func _oyna(t: float, tam: bool):
	if int(t * 10) % 20 != 0: return
	var s: Dictionary = v.mac.s
	var mevzi := {"A1": Vector2(6, -14), "A2": Vector2(15, -12), "A3": Vector2(-4, -20), "A4": Vector2(4, -20), "A5": Vector2(6, 6), "A6": Vector2(16, 4), "A7": Vector2(8, -18)}
	for id in v.dostlar:
		if id == "K": continue
		var a: Node3D = v.dostlar[id]
		if a.dustu or a.emir in ["kur", "kuruyor", "kaide", "yardim"]: continue
		var yarali: bool = v.dostlar.values().any(func(x): return x.dustu)
		if yarali: v.emir_ver(id, "yardim"); continue
		var p: Vector2 = mevzi.get(id, Vector2(9, 2))
		if a.emir != "git" or a.hedef.distance_to(p) > 3.0: v.emir_ver(id, "git", p)
	if not tam: return
	if s.stage == "wave" and s.wave >= 2 and not s.called: v.takviye_iste()
	if s.stage == "break": v.onar()
