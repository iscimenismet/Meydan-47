extends SceneTree
## savunma.mjs test.mjs karşılığı: godot --headless -s test/mac.gd
const Mac := preload("res://betik/vadi/mac.gd")
var hata := 0
var log: Array = []
func bak(k: bool, ad: String):
	if not k: hata += 1; print("HATA ", ad)
func olay(o, v): log.append([o, v])
func _initialize():
	var d := Mac.new(olay)
	bak(d.install(0), "kur0"); bak(not d.install(0), "aynı yer"); bak(d.install(3), "kur3"); bak(not d.install(2), "üçüncü silah yok")
	bak(not d.assign("A1", 0), "hazır değil"); d.tick(6); bak(d.assign("A1", 0), "ata"); bak(not d.assign("A2", 0), "dolu")
	bak(d.assign("A1", 3) and d.s.pads[0].operator == null, "yer değiştir")
	bak(d.call_team() and not d.call_team(), "takviye bir kez"); d.tick(19); bak(d.s.squad.size() == 7, "7"); d.tick(1); bak(d.s.squad.size() == 10, "10")
	d = Mac.new(olay, d.save()); bak(not d.call_team(), "kayıttan takviye yok"); d.tick(63); bak(d.s.stage == "prepare", "hazırlık"); d.tick(1); bak(d.s.stage == "wave", "dalga")
	for i in 400:
		if d.ended(): break
		d.tick(1)
		if not d.s.live.is_empty():
			var id: String = d.s.live[0]; bak(d.resolve(id, 1), "çöz"); bak(not d.resolve(id, 1), "iki kez sayma")
		if d.s.stage == "break" and d.s.hp < 100: bak(d.repair(), "onar")
	bak(d.s.stage == "won", "kazan"); bak(log.filter(func(e): return e[0] == "spawn").size() == 27, "27 rakip"); bak(d.s.repairs == 0, "iki onarım")
	var l := Mac.new()
	for i in 190: l.tick(1)
	bak(l.s.live.size() == 6, "en çok 6"); l.resolve(l.s.live[0], 100); bak(l.s.stage == "lost" and not l.call_team(), "kayıp")
	print("SONUC hata=", hata)
	quit(1 if hata else 0)
