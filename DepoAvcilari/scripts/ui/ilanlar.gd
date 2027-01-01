extends Ekran

func kur() -> void:
	var v := sayfa("Bugünkü Artırmalar", func(): ana.git("dukkan"), 170, 1.0)
	alt_menu("ilanlar")
	bilgi_seridi(v)
	if Oyun.d.egitim:
		var p := Tema.panel(v, Color("#3a2f1a"), Tema.VURGU)
		Tema.yazi(p, "Kemal Usta: İlk depo küçük olsun. Listenin başındakine gir.", 34)
	for i in Oyun.d.ilanlar:
		var b: Dictionary = Veri.denge().boyutlar[i.boyut]
		var p := Tema.panel(v)
		Tema.yazi(p, "DEPO %03d  •  Adana Sanayi" % i.no, 42, Tema.VURGU)
		Tema.yazi(p, "%s depo, %d m²  •  Hava: %s\nNakliye: %s" % [b.ad, b.m2, i.hava, Veri.tl(Oyun.nakliye(i.boyut))], 32, Tema.SOLUK)
		if i.durum == "acik":
			var no: int = i.no
			var d := Tema.dugme(p, "Artırmaya git", func():
				if Oyun.muzayede_baslat(no):
					ana.git("muzayede"), true)
			d.name = "ilan_%d" % Oyun.d.ilanlar.find(i)
		else:
			Tema.yazi(p, "Satıldı", 32, Tema.SOLUK)
	Tema.yazi(v, "Bugünlük bitince Dükkân'dan günü bitir; yarın yeni depolar çıkar.", 30, Tema.SOLUK)
