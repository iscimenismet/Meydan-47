extends Ekran

func kur() -> void:
	var no: int = get_meta("arg")
	var k := Oyun.depo_kaydi(no)
	var v := sayfa("DEPO %03d — Adana Sanayi" % no)
	var masraf: int = k.fiyat + k.nakliye + k.tamir + k.ekspertiz
	var satir := func(p: Node, a: String, b: String, renk: Color = Tema.METIN):
		var h := Tema.satir(p)
		Tema.yazi(h, a, 34, Tema.SOLUK)
		Tema.yazi(h, b, 36, renk).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var p := Tema.panel(v)
	satir.call(p, "Satın alma", Veri.tl(k.fiyat))
	satir.call(p, "Nakliye", Veri.tl(k.nakliye))
	satir.call(p, "Tamir + ekspertiz", Veri.tl(k.tamir + k.ekspertiz))
	satir.call(p, "Toplam maliyet", Veri.tl(masraf), Tema.VURGU)
	var q := Tema.panel(v)
	var net: int = k.gelir - masraf
	satir.call(q, "Gerçekleşen satış", Veri.tl(k.gelir))
	satir.call(q, "Gerçekleşen net", Veri.tl(net), Tema.iyi() if net >= 0 else Tema.kotu())
	satir.call(q, "Satılmamış %d eşya (tahmin)" % k.kalan, Veri.tl(k.tahmini) if k.kalan > 0 else "-")
	var bekl: int = net + (k.tahmini if k.kalan > 0 else 0)
	satir.call(q, "Beklenen net", Veri.tl(bekl), Tema.iyi() if bekl >= 0 else Tema.kotu())
	var r := Tema.panel(v)
	satir.call(r, "Bulunan eşya", str(k.bulunan))
	satir.call(r, "En değerlisi", "%s (%s)" % [k.en, Veri.tl(k.en_tl)])
	satir.call(r, "Nadir eşya", str(k.nadir))
	satir.call(r, "Açılan kutu", str(k.kutu))
	Tema.dugme(v, "Dükkâna dön", func(): ana.git("dukkan"), true, 42, 130).name = "dukkana"
	Tema.dugme(v, "Bir depo daha", func(): ana.git("ilanlar")).name = "bir_daha"
	Ses.cal("para" if bekl >= 0 else "hata")
