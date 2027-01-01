extends SceneTree
## Ekonomi simülasyonu: 5 stratejinin her biri N açık artırma oynar.
## godot --headless -s tests/sim.gd -- 1000

const STRATEJI := ["hep_teklif", "temkinli", "rastgele", "tahminci", "riskli"]

func _initialize() -> void:
	var n := 1000
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		n = int(args[0])
	var D := Veri.denge()
	var sabit := args.size() > 1 and args[1] == "sabit"  # her artırma aynı bakiyeyle: strateji kârlılığı
	var rapor: Array = []
	for st in STRATEJI:
		var r := RandomNumberGenerator.new()
		r.seed = 12345
		var para := float(D.baslangic_para)
		var kazanilan := 0
		var karli := 0
		var top_fiyat := 0.0
		var top_deger := 0.0
		var top_kar := 0.0
		var top_zarar := 0.0
		var en_kar := 0.0
		var en_zarar := 0.0
		var tikanma := 0
		var rakip_kazanma := {}
		var nadirler := [0, 0, 0, 0, 0, 0]
		var en_yuksek_para := para
		var isler := 0
		for i in n:
			if sabit:
				para = 60000.0
			elif para < 6000:
				tikanma += 1
				isler += 1
				para += 2000.0  # küçük teslimat işi (artırma başına en çok bir)
			var boyut: int = r.randi() % (1 if para < 6000 else (2 if para < 18000 else 3))
			var depo := DepoUretici.uret(1000 + i * 7, boyut)
			for o in depo.esyalar:
				nadirler[int(Veri.esya(o.tip).nadir)] += 1
			var secilen: Array = Veri.rakipler().duplicate()
			var karisik: Array = []
			while karisik.size() < 4:
				karisik.append(secilen.pop_at(r.randi() % secilen.size()))
			var m := Muzayede.new()
			m.kur(depo, karisik, {}, {}, 55 + i)
			var nak: float = D.boyutlar[boyut].nakliye
			var tavan := 0.0
			match st:
				"hep_teklif": tavan = para
				"temkinli": tavan = DepoUretici.gorunen_tahmin(depo, {}) * 0.5 - nak
				"rastgele": tavan = DepoUretici.gorunen_tahmin(depo, {}) * r.randf_range(0.2, 1.4)
				"tahminci": tavan = DepoUretici.gorunen_tahmin(depo, {}, [], 0.85) * 1.05 - nak
				"riskli": tavan = DepoUretici.gorunen_tahmin(depo, {}) * 1.25
			tavan = minf(tavan, para - nak)
			var adim := 0
			while not m.sonuc and adim < 4000:
				if m.lider != -1 and m.sonraki_teklif() <= tavan and m.kalan < 4.0:
					m.oyuncu_teklif(m.sonraki_teklif(), int(para))
				m.adimla(0.25, int(para))
				adim += 1
			assert(m.sonuc, "açık artırma bitmedi")
			if m.lider >= 0:
				var ad: String = m.rakipler[m.lider].d.ad
				rakip_kazanma[ad] = int(rakip_kazanma.get(ad, 0)) + 1
			if m.lider != -1:
				continue
			kazanilan += 1
			var gercek := 0.0
			var hacim := 0
			var tum: Array = depo.esyalar.duplicate()
			for o in depo.esyalar:
				if o.has("gizli") and (st == "tahminci" or r.randf() < 0.3):
					tum.append(o.gizli)
			for o in tum:
				var v := float(Ekonomi.deger(o))
				gercek += v
				hacim += int(Veri.esya(o.tip).hacim)
			var sefer: int = maxi(1, ceili(hacim / 20.0))
			# Satış: dükkânda ortalama %95, toptancıda %55; karışım + günlük kira payı.
			var gelir := gercek * (0.9 if st == "tahminci" else 0.82)
			var masraf: float = m.fiyat + nak * sefer + 350.0 * sefer * 0.5
			var kar := gelir - masraf
			para += kar
			en_yuksek_para = maxf(en_yuksek_para, para)
			top_fiyat += m.fiyat
			top_deger += gercek
			if kar >= 0:
				karli += 1
				top_kar += kar
				en_kar = maxf(en_kar, kar)
			else:
				top_zarar += -kar
				en_zarar = maxf(en_zarar, -kar)
		var k := maxi(1, kazanilan)
		rapor.append({"strateji": st, "artirma": n, "kazanilan": kazanilan, "ort_fiyat": int(top_fiyat / k), "ort_deger": int(top_deger / k),
			"ort_kar": int(top_kar / maxi(1, karli)), "ort_zarar": int(top_zarar / maxi(1, kazanilan - karli)),
			"karli_oran": snappedf(100.0 * karli / k, 0.1), "net": int(top_kar - top_zarar), "son_para": int(para),
			"en_kar": int(en_kar), "en_zarar": int(en_zarar), "tikanma": tikanma, "artirma_basi": int((top_kar - top_zarar) / n), "is": isler, "rakip": rakip_kazanma, "nadir": nadirler})
	for x in rapor:
		print(JSON.stringify(x))
	quit()
