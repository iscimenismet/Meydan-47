extends RefCounted
## Test botlarının oyuncusu: görev türüne göre, gerçek oyuncunun düğmelerine basar.
## Yarım saniyede bir çağrılır (n: adım sayacı).

static func oyna(s, n: int) -> void:
	if s.asama == "son": return
	if s.karar != null and s.karar.acik != null: s.karar.sec(s.karar.acik.dogru)
	# Arama ve konvoy sahneye girer girmez emir ister; ötekiler ekip varınca.
	if s.tarama != null:
		if n % 45 == 0 and (not s.ekipler.is_empty() or not s.tarama.havadakiler().is_empty()): _ara(s)
		return
	if s.asama != "sahada":
		s.baslat()
		return
	s.anons_yap()
	if s.ambulans == null and (s.tur == "crash" or s.yarali > 0): s.ambulans_cagir()
	for a in s.araclar: if a.tip == 1: a.su = true
	if s.konvoy != null:
		if s.konvoy is Karayel: _karayel(s)
		elif s.konvoy is Dag: _dag(s)
		elif s.konvoy is Miting: _miting(s)
		else: _konvoy(s)
		return
	if s.yangin != null: return _yangin(s, n)
	if s.baskin != null and s.tur == "bina" and not s.baskin.oto: s.baskin.bas()
	if s.sokak != null:
		if not s.sokak.ilerle: s.sokak.ilerle_dur()
		if s.sokak.dayandi():
			if s.sokak.koc_araci() != null: s.sokak.kocla()
			for e in s.ekipler:
				if not e.get("sok", false) and e.get("hatta", true) and not s.saglam(e).is_empty(): s.sokak.sok_degis(e)
	if s.savunma != null or s.op >= 0:
		if n % 300 == 0: (s.savunma.hat_kur if s.savunma != null else s.hat_kur).call()
		if s.op >= 0:
			for j in s.isler:
				if j.bas >= 0 and j.arac == null and j.ekip == null:
					s.secili = s.ekipler.size() - 1
					s.ise_gonder(j)
					s.secili = -1
	if s.kurtarma != null and s.kurtarma.cagirilir(): s.kurtarma.cagir()
	if s.tur == "crash" and n % 150 == 0: s.mudahale()
	if s.tur == "bomb" and n % 90 == 0: s.mudahale()
	if s.tur == "guard" and n % 150 == 0: s.dagit()

static func _ara(s) -> void:
	s.tarama.seslen()
	var verilen := []
	var kalan: Array = s.tarama.kayiplar()
	if kalan.is_empty(): return
	var bosta: Array = s.ekipler.filter(func(e): return not s.tarama._goturuyor(e) and s.saglam(e).all(func(u): return u.yol.is_empty()))
	for e in bosta:
		var l := kalan.filter(func(h): return not h in verilen)
		if l.is_empty(): l = kalan
		l.sort_custom(func(x, y): return e.p.distance_to(x.alan) < e.p.distance_to(y.alan))
		var h: Dictionary = l[0]
		verilen.append(h)
		var p: Vector2 = h.yanki_p if h.yanki > 0 else h.iz if h.iz_var else h.alan + Vector2.from_angle(randf() * TAU) * randf() * h.r * .7
		s.ekip_yuru(e, p)
		s.baslat()
	for arac in s.araclar:
		if arac.hava and arac.indi and arac.yol.is_empty() and not kalan.is_empty():
			var h: Dictionary = kalan[-1]
			arac.yol = [h.yanki_p if h.yanki > 0 else h.alan + Vector2.from_angle(randf() * TAU) * h.r * .6]

static func _konvoy(s) -> void:
	var k = s.konvoy
	if k.evre == "pusu":
		if not k is Harekat and k.on_temiz(): return k.yolu_ac()
		var l: Array = k.onde()
		if not l.is_empty(): k.odak = l[0]
		k.destek()
		k.helikopter()
		if k.makam_can < 75: k.sis()
	elif k.evre in ["binis", "kacis"]:
		k.sis()
		k.helikopter()

static func _miting(s) -> void:
	var k = s.konvoy
	for x in k.tehdit:
		if x.bitti: continue
		k.secili = x
		if x.tur == "nisanci": k.nisanci()
		elif x.tur == "canta": k.uzman()
		else: k.yakala()

static func _dag(s) -> void:
	var k = s.konvoy
	if k.evre != "pusu" or k.tahliye: return
	if k.temiz(): return k.tahliye_iste()
	if not k.otomatik: k.ileri_git()
	if k.canli().size() > 6: k.helikopter()
	if not k.bombalar.is_empty() and k.ileri: k.durus()

static func _yangin(s, n: int) -> void:
	var yy = s.yangin
	if n % 90 == 0:
		var bo: Array = s.ekipler.filter(func(e): return e.tip == "fire" and yy._is(e).is == "" and not s.saglam(e).is_empty())
		if not bo.is_empty():
			s.secili = bo[0].no
			yy.sondur()
			s.secili = -1
	if not yy.kisiler().is_empty() and not s.ekipler.any(func(e): return yy._is(e).is == "kurtar"): yy.kurtar()
	if yy.tanklar.any(func(x): return not x.pat and x.isi > 55) and not s.ekipler.any(func(e): return yy._is(e).is == "sogut"): yy.sogut()
	if yy.pompalar().any(func(a): return yy.depo(a) < 30 and not a.has("dol")): yy.su_iste()
	var al: Array = yy.yanan()
	if al.is_empty(): return
	var en = al[0]
	var pu := -INF
	for a in al:
		var m: float = yy.ruzgar.dot(a.yer) * .02
		for b in al: if b.yer.distance_to(a.yer) < 6.6: m += b.guc
		if m > pu:
			pu = m
			en = a
	if not yy.heliler().is_empty() and yy.bekleme(yy.heliler()) == 0: yy.heli_at(en.yer + yy.ruzgar * 2)
	if not yy.ucaklar().is_empty() and yy.bekleme(yy.ucaklar()) == 0:
		s.herkes()
		yy.ucak_at(en.yer + yy.ruzgar * 3)
		if yy._altinda():
			for e in s.ekipler: if e.u.any(func(u): return yy._serit(u.p)): s.ekip_yuru(e, e.p + Vector2(0, 12))

static func _karayel(s) -> void:
	var k = s.konvoy
	if k.evre != "pusu" or k.tahliye: return
	if k.temiz(): return k.tahliye_iste()
	if k.temas:
		if k.ilerliyor or not k.otomatik and not k._dagildi: k.durus()
		k.el_bombasi()
		if k._sis_bek <= 0 and k.korumalar().size() < 9: k.sis()
		return
	if not k._arac_bitti() and not k.canli().is_empty():
		if not k.ilerliyor: k.arac_emri()
	elif not k.otomatik: k.yaya()
