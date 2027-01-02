extends SceneTree
## Akış testi: godot --headless --fixed-fps 30 --audio-driver Dummy -s test/vadi_akis.gd
var v: Node
var hata := 0
var Ayar
func bak(k: bool, ad: String):
	print("  tamam " if k else "  HATA  ", ad)
	if not k: hata += 1
func _initialize(): _g.call_deferred()
func ac(devam := false):
	Ayar.devam = devam
	v = load("res://vadi.tscn").instantiate(); root.add_child(v); v.set_process(false); v.rng.seed = 7
func yurut(sn: float):
	for i in int(sn * 10): v.adim(0.1)
func bekle(kosul: Callable, sn: float) -> bool:
	for i in int(sn * 10):
		if kosul.call(): return true
		v.adim(0.1)
	return false
func _g():
	Ayar = load("res://betik/vadi/ayar.gd")
	DirAccess.remove_absolute("user://vadi.json")
	ac()
	bak(v.giris_t > 0 and v.mac.s.left == 90.0, "açılış sahnesi, sayaç bekliyor")
	yurut(3.0); bak(v.mac.s.left == 90.0 and v.araclar[0].position.z < 55, "devriye kapıdan giriyor, süre işlemiyor")
	bak(bekle(func(): return v.giris_t <= 0, 8), "açılış bitti")
	# iki kurulum
	v.komut_degistir()
	v.onizle(0); bak(v.onizleme == 0 and v._onizleme_dugum != null, "yarı saydam önizleme")
	v.iptal_onizleme(); bak(v.onizleme == -1, "önizleme iptali")
	v.onizle(0); bak(v.kurulum_onayla(), "1. kurulum onayı")
	bak(v.mac.s.pads[0] == null, "asker varmadan kurulum başlamaz")
	v.onizle(1); bak(v.kurulum_onayla(), "2. kurulum onayı")
	v.onizle(2); bak(v.onizleme == -1, "üçüncü silah reddedildi")
	bak(bekle(func(): return v.mac.s.pads[0] != null and v.mac.s.pads[1] != null, 30), "askerler platforma vardı")
	bak(v.kaideler.is_empty(), "kurulum bitmeden kaide yok")
	bak(bekle(func(): return v.kaideler.size() == 2, 12), "6 sn sonunda iki kaide")
	bak(bekle(func(): return v.mac.s.pads[0].operator != null and v.mac.s.pads[1].operator != null, 10), "kurucular silah başında")
	var op: String = v.mac.s.pads[0].operator
	bak(v.emir_ver(op, "git", Vector2(6, -12)) and v.mac.s.pads[0].operator == null, "görev değiştirme silahı boşaltır")
	var baska := "A7" if op != "A7" else "A6"
	bak(v.emir_ver(baska, "kaide", Vector2.ZERO, 0), "boş silaha başka asker")
	bak(not v.emir_ver("A5", "kaide", Vector2.ZERO, 0), "aynı mevziyi iki kişi alamaz")
	bak(v.emir_ver("A5", "takip") and v.emir_ver("A5", "toplan"), "takip ve geri çağır")
	v.komut_degistir()
	# oyuncu boş silaha geçer
	v.emir_ver(baska, "toplan")
	var q: Vector3 = v.pad_yeri(0)
	v.oyuncu.position = Vector3(q.x + 1.4, q.y, q.z)
	bak(v.etkilesim().size() and v.etkilesim()[0] == "silah", "SİLAHA GEÇ görünür"); v.eylem(); yurut(0.5)
	bak(v.kaidede == 0, "oyuncu silahta"); v.eylem(); bak(v.kaidede == -1, "silahtan kalkış")
	# araç
	var a: Node3D = v.araclar[0]
	v.oyuncu.position = Vector3(a.position.x - 2.4, a.position.y, a.position.z)
	var e: Array = v.etkilesim(); bak(e.size() > 0 and e[0] == "bin", "ARACA BİN görünür"); v.eylem()
	bak(v.surulen == a, "bindi")
	var once: Vector2 = a.nokta()
	v.joy = Vector2(0, -1); yurut(1.2); v.joy = Vector2.ZERO
	bak(a.nokta().distance_to(once) > 2.0, "araç sürülüyor (%.1f m)" % a.nokta().distance_to(once))
	bak(not v.aractan_in(), "hareket halinde inilmez")
	v.fren_basili = true; yurut(1.5); v.fren_basili = false
	bak(absf(a.hiz) < 0.5, "fren")
	bak(v.aractan_in() and v.surulen == null and v.dunya.ag.bos(v.oyuncu.nokta()), "güvenli inme")
	# takviye
	bak(v.takviye_iste() and not v.takviye_iste(), "takviye bir kez")
	bak(v.araclar.size() == 2 and v.takviye_arac != null, "tek takviye aracı")
	yurut(10.0)
	bak(v.dostlar.size() == 8, "süre dolmadan takviye yok")
	# arka plan ve kayıttan devam
	var onceki: float = v.mac.s.elapsed
	v.duraklat(); bak(v.durdu, "odak kaybında duraklar")
	for i in 30: await process_frame
	bak(v.mac.s.elapsed == onceki, "arka planda süre ilerlemez")
	v.surdur()
	var d1: Dictionary = v.durum()
	v.free(); await process_frame
	ac(true)
	bak(is_equal_approx(v.mac.s.elapsed, onceki) and v.kaideler.size() == 2 and v.mac.s.called, "kayıt yüklendi")
	bak(v.dostlar.size() == 8 and v.takviye_arac != null, "takım ve takviye aracı geri geldi")
	bak(v.oyuncu.nokta().distance_to(Vector2(d1.dost.K.x, d1.dost.K.z)) < 0.1, "oyuncu aynı yerde")
	bak(bekle(func(): return v.dostlar.size() == 11, 12), "takviye indi: 10 dost + komutan")
	bak(bekle(func(): return v.mac.s.stage == "wave" and v.mac.s.live.size() >= 3, 120), "1. dalga")
	yurut(3.0)
	var canli: Array = v.mac.s.live.duplicate()
	var hp: int = v.mac.s.hp
	v.kaydet(); v.free(); await process_frame
	ac(true)
	bak(v.mac.s.live == canli and v.mac.s.hp == hp, "dalga ortasında kayıt: aynı rakipler")
	bak(v.dusmanlar.size() == canli.size(), "ikinci kez rakip doğmaz (%d/%d)" % [v.dusmanlar.size(), canli.size()])
	var disarida := true
	bak(bekle(func(): return v.mac.s.stage != "wave", 120), "dalga çözüldü")
	# yere düşme
	v.oyuncu.hasar(200.0); v._dustu_isle(v.oyuncu)
	var eski: Node3D = v.oyuncu
	var yeni := ""
	for id in v.dostlar:
		if id != "K" and not v.dostlar[id].dustu: yeni = id; break
	v.dusunce_gec(yeni); bak(v.oyuncu != eski and v.oyuncu.id == yeni, "takım arkadaşına geçiş")
	v.oyuncu.hasar(200.0); v._dustu_isle(v.oyuncu); yurut(11.0)
	bak(not v.oyuncu.dustu or v.bitti, "kurtarılma, kilitlenme yok")
	# kayıp ve yeniden başlatma
	v.free(); await process_frame
	DirAccess.remove_absolute("user://vadi.json")
	var sayilar: Array = []
	for n in 4:
		ac(); v.gec()
		bak(bekle(func(): return v.bitti, 600) and v.mac.s.stage == "lost", "deneme %d: emirsiz maç kayıpla biter" % (n + 1))
		bak(not FileAccess.file_exists("user://vadi.json"), "biten maçın kaydı silinir")
		v.free()
		for i in 4: await process_frame
		sayilar.append([int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))])
	print("  [düğüm, nesne, yetim] ", sayilar)
	bak(sayilar[-1][0] == sayilar[1][0] and sayilar[-1][2] <= sayilar[1][2], "yeniden başlatmada birikme yok")
	print("SONUC hata=", hata)
	quit(1 if hata else 0)
