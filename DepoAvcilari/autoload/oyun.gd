extends Node
## Oyunun durumu, kuralları ve kaydı. Ekranlar yalnız buradaki işlemleri çağırır;
## her para/eşya hareketi tek yerde yapılır ve hemen kaydedilir.

signal degisti
signal bildirim(metin: String, tur: String)  # tur: iyi, kotu, bilgi

const SURUM := 1
var yol := "user://kayit.json"
var d: Dictionary = {}
var kayit_acik := true

const YETENEKLER := {
	"deger": ["Değer biçme", "Tahmin aralığı daralır."],
	"pazarlik": ["Pazarlık", "Müşteri daha sabırlı olur, daha çok öder."],
	"kesif": ["Keşif", "İnceleme süresi uzar; 2. seviyede gizli bölme ipucu."],
	"tamir": ["Tamirat", "Tamir daha ucuza gelir."],
	"lojistik": ["Lojistik", "Nakliye ucuzlar (seviye başı %8)."],
	"isletme": ["İşletme", "Günde daha çok müşteri, daha az kira."]}

const GOREVLER := {
	"kutu": ["Üç kutu aç", 3, 600], "kazan": ["Bir açık artırma kazan", 1, 750],
	"kar": ["Satıştan 5.000 TL kâr et", 5000, 1200], "tamir": ["İki eşya tamir et", 2, 800],
	"pazarlik": ["Bir müşteriyle pazarlığı bağla", 1, 500], "nadir": ["Nadir bir eşya bul", 1, 900],
	"sat": ["Üç eşya sat", 3, 700], "ekspertiz": ["Bir eşyayı ekspertize gönder", 1, 400]}

const BASARIMLAR := {
	"ilk_vurgun": ["İlk Vurgun", "İlk kârlı satışını yap."],
	"copten_servet": ["Çöpten Servet", "Tek eşyadan 20.000 TL kâr et."],
	"pazarlik_ustasi": ["Pazarlık Ustası", "25 pazarlık bağla."],
	"antika_avcisi": ["Antika Avcısı", "10 antika sat."],
	"sansli_gun": ["Şanslı Gün", "Efsanevi bir eşya bul."],
	"son_kurus": ["Son Kuruş", "Kasada 500 TL'nin altına düş."],
	"milyoner": ["Milyoner", "Kasanda 1.000.000 TL olsun."],
	"kutu_canavari": ["Kutu Canavarı", "100 kutu aç."],
	"hurdadan_altina": ["Hurdadan Altına", "Hurda bir eşyayı tamir et."],
	"depolarin_krali": ["Depoların Kralı", "50 depo satın al."],
	"koleksiyon": ["Koleksiyon Delisi", "Koleksiyonuna 10 parça ekle."],
	"riskin_adami": ["Riskin Adamı", "Bir depoya 50.000 TL öde."],
	"tamir_ustasi": ["Tamir Ustası", "25 tamir yap."],
	"sessiz_zengin": ["Sessiz Zengin", "Hiç borç görmeden 10. güne ulaş."],
	"buyuk_tuccar": ["Büyük Tüccar", "Toplam 500.000 TL satış yap."]}

const MUSTERILER := [
	["Öğrenci", 0.9, 2, ["elektronik", "muzik", "mobilya"]], ["Koleksiyoncu", 1.2, 2, ["koleksiyon", "oyuncak", "antika"]],
	["Ev kuran çift", 1.0, 3, ["mobilya", "beyaz_esya", "ev_esyasi"]], ["Antikacı", 0.95, 2, ["antika", "mucevher"]],
	["Tamirci", 0.9, 2, ["sanayi", "arac_parcasi"]], ["Hurdacı", 0.75, 3, []],
	["Zengin müşteri", 1.3, 1, ["mucevher", "antika", "giyim", "ozel"]], ["Teknoloji meraklısı", 1.1, 2, ["elektronik"]],
	["Pazarlıkçı müşteri", 0.95, 4, []], ["Aceleci müşteri", 1.1, 1, []], ["Düzenli müşteri", 1.05, 3, []]]

func _ready() -> void:
	d = _bos()

func _notification(ne: int) -> void:
	if ne in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if not d.is_empty() and d.get("basladi", false):
			kaydet()

func _bos() -> Dictionary:
	return {"surum": SURUM, "basladi": false, "ad": "Avcı", "dukkan_ad": "Bereket Eskicilik", "renk": 0,
		"para": int(Veri.denge().baslangic_para), "gun": 1, "xp": 0, "itibar": 0, "puan": 0,
		"yetenek": {"deger": 0, "pazarlik": 0, "kesif": 0, "tamir": 0, "lojistik": 0, "isletme": 0},
		"arac": 0, "dukkan": 0, "envanter": [], "koleksiyon": [], "talep": {}, "haberler": [], "mesajlar": [],
		"ilanlar": [], "aktif": {}, "musteri": {}, "musteri_kalan": 0, "teslimat_gun": 0, "gorevler": [], "basarim": {},
		"gecmis": [], "kacan": [], "hafiza": {}, "islemler": [], "egitim": true, "depo_no": 0,
		"istat": {"depo": 0, "kutu": 0, "satis": 0, "gelir": 0, "pazarlik": 0, "tamir": 0, "antika": 0,
			"en_kar": 0, "en_zarar": 0, "en_degerli": "", "en_degerli_tl": 0, "ilk_depo": ""},
		"ayarlar": {"grafik": 1, "ses": 0.9, "efekt": 0.8, "yazi": 1.0, "az_animasyon": false, "renk_korlugu": false}}

func yeni_oyun(ad: String, dukkan_ad: String, renk: int) -> void:
	var ayar: Dictionary = d.get("ayarlar", _bos().ayarlar)
	d = _bos()
	d.ayarlar = ayar
	d.basladi = true
	d.ad = ad if ad.strip_edges() != "" else "Avcı"
	d.dukkan_ad = dukkan_ad if dukkan_ad.strip_edges() != "" else "Bereket Eskicilik"
	d.renk = renk
	_gun_hazirla()
	mesaj("Kemal Usta", "Hayırlı olsun evlat. İlk depoyu beraber alalım, Açık Artırma'ya bak.")
	kaydet()

# --- Kayıt ---------------------------------------------------------------

## Önce geçici dosyaya yazılır, eski kayıt yedeğe alınır: yarıda kapanma kaydı bozmaz.
func kaydet() -> bool:
	if not kayit_acik or not d.get("basladi", false):
		return false
	var f := FileAccess.open(yol + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	if _oku(yol) != null:
		DirAccess.copy_absolute(yol, yol + ".bak")
	return DirAccess.rename_absolute(yol + ".tmp", yol) == OK

func _oku(p: String):
	if not FileAccess.file_exists(p):
		return null
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(p)) != OK or not j.data is Dictionary or not j.data.has("para"):
		return null
	return j.data

func kayit_var() -> bool:
	return _oku(yol) != null or _oku(yol + ".bak") != null

func yukle() -> bool:
	var j = _oku(yol)
	if j == null:
		j = _oku(yol + ".bak")
	if j == null:
		return false
	var temel := _bos()
	j = _tam(j)
	# Eski sürüm kaydı: eksik alanlar varsayılanla tamamlanır.
	for k in temel:
		if not j.has(k):
			j[k] = temel[k]
		elif temel[k] is Dictionary and not temel[k].is_empty():
			for a in temel[k]:
				if not j[k].has(a):
					j[k][a] = temel[k][a]
	d = j
	return true

func _tam(v):
	if v is float and v == floorf(v) and absf(v) < 1e15:
		return int(v)
	if v is Dictionary:
		for k in v:
			v[k] = _tam(v[k])
	elif v is Array:
		for i in v.size():
			v[i] = _tam(v[i])
	return v

func sil() -> void:
	for p in [yol, yol + ".bak", yol + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	var ayar: Dictionary = d.ayarlar
	d = _bos()
	d.ayarlar = ayar

# --- Ortak ---------------------------------------------------------------

func para(n: int, aciklama: String) -> void:
	d.para = int(d.para) + n
	d.islemler.push_front([d.gun, aciklama, n])
	if d.islemler.size() > 60:
		d.islemler.pop_back()
	if d.para < 500:
		basarim("son_kurus")
	if d.para >= 1000000:
		basarim("milyoner")

func mesaj(kim: String, metin: String) -> void:
	d.mesajlar.push_front([d.gun, kim, metin])
	if d.mesajlar.size() > 30:
		d.mesajlar.pop_back()

func seviye() -> int:
	return 1 + int(sqrt(float(d.xp) / 150.0))

func seviye_ilerleme() -> float:
	var s := seviye()
	var a := 150.0 * (s - 1) * (s - 1)
	var b := 150.0 * s * s
	return clampf((d.xp - a) / (b - a), 0.0, 1.0)

func xp(n: int) -> void:
	var once := seviye()
	d.xp += n
	if seviye() > once:
		d.puan += seviye() - once
		bildirim.emit("Seviye %d! Bir yetenek puanı kazandın." % seviye(), "iyi")
		Ses.cal("seviye")

func basarim(id: String) -> void:
	if not d.basarim.has(id):
		d.basarim[id] = d.gun
		bildirim.emit("Başarım: " + BASARIMLAR[id][0], "iyi")

func gorev(id: String, n: int = 1) -> void:
	for g in d.gorevler:
		if g.id == id and not g.bitti:
			g.sayi += n
			if g.sayi >= GOREVLER[id][1]:
				g.bitti = true
				para(GOREVLER[id][2], "Görev ödülü: " + GOREVLER[id][0])
				xp(40)
				bildirim.emit("Görev tamam: %s (+%s)" % [GOREVLER[id][0], Veri.tl(GOREVLER[id][2])], "iyi")

func yetenek_al(id: String) -> bool:
	if d.puan <= 0 or d.yetenek[id] >= 5:
		return false
	d.puan -= 1
	d.yetenek[id] += 1
	kaydet()
	degisti.emit()
	return true

# --- Gün ------------------------------------------------------------------

func arac() -> Dictionary:
	return Veri.denge().araclar[d.arac]

func dukkan() -> Dictionary:
	return Veri.denge().dukkanlar[d.dukkan]

func kira() -> int:
	return int(dukkan().kira * (1.0 - 0.05 * d.yetenek.isletme))

func nakliye(boyut: int) -> int:
	return int(Veri.denge().boyutlar[boyut].nakliye * (1.0 - 0.08 * d.yetenek.lojistik))

func _gun_hazirla() -> void:
	var r := RandomNumberGenerator.new()
	r.randomize()
	var turler: Array = Veri.depolar().turler
	d.ilanlar = []
	var hava := ["Güneşli", "Bulutlu", "Yağmurlu", "Gün batımı", "Sisli", "Gece"]
	for i in 3:
		d.depo_no += 1
		var boyut := 0
		if i == 1:
			boyut = 1
		elif i == 2:
			boyut = 2 if seviye() >= 2 or d.para >= 20000 else 1
		d.ilanlar.append({"no": d.depo_no, "tohum": r.randi_range(1000, 2000000000), "boyut": boyut,
			"tur": turler[r.randi() % turler.size()].id, "hava": hava[r.randi() % (hava.size() if d.gun > 2 else 2)], "durum": "acik", "egitim": false})
	if d.egitim and d.gun == 1:  # ucuz eğitim deposu yalnız ilk gün
		var ilk: Dictionary = d.ilanlar[0]
		ilk.merge({"tohum": 4747, "boyut": 0, "tur": "aile", "hava": "Güneşli", "egitim": true}, true)
	var secim := GOREVLER.keys()
	secim.shuffle()
	d.gorevler = []
	for i in 3:
		d.gorevler.append({"id": secim[i], "sayi": 0, "bitti": false})
	d.musteri_kalan = int(dukkan().musteri) + d.yetenek.isletme + mini(3, int(d.itibar / 25))
	d.musteri = {}

func gunu_bitir() -> Dictionary:
	if not d.aktif.is_empty():
		return {}
	var gider := kira()
	var ozet := {"gun": d.gun, "kira": gider, "haber": ""}
	para(-gider, "Dükkân kirası ve elektrik")
	d.gun += 1
	# Talep yavaşça 1.0'a döner, her gün bir kategori oynar.
	var katlar: Array = Veri.depolar().kategoriler.keys()
	for k in d.talep:
		d.talep[k] = lerpf(float(d.talep[k]), 1.0, 0.25)
	var k: String = katlar[randi() % katlar.size()]
	var artar := randf() < 0.55
	var oran := randf_range(0.12, 0.3)
	d.talep[k] = clampf(float(d.talep.get(k, 1.0)) * (1.0 + oran if artar else 1.0 - oran), 0.6, 1.5)
	var haber: String = ("%s ürünlerine ilgi arttı, fiyatlar %%%d yükseldi." if artar else "%s piyasası durgun, fiyatlar %%%d geriledi.") % [Veri.kat_ad(k), int(oran * 100)]
	d.haberler.push_front([d.gun, haber])
	if d.haberler.size() > 20:
		d.haberler.pop_back()
	ozet.haber = haber
	if d.gun >= 10 and d.para >= 0:
		basarim("sessiz_zengin")
	_gun_hazirla()
	if d.gun % 3 == 0:
		var t: Dictionary = Veri.depo_turu(d.ilanlar[2].tur)
		mesaj("Kemal Usta", "Bugün bir %s satışta diyorlar. Bir göz at derim." % t.ad.to_lower())
	kaydet()
	degisti.emit()
	return ozet

## Parasız kalan oyuncu buradan toparlanır.
func teslimat_isi() -> bool:
	if d.teslimat_gun == d.gun:
		return false
	d.teslimat_gun = d.gun
	var n := randi_range(16, 26) * 100
	para(n, "Küçük teslimat işi")
	kaydet()
	degisti.emit()
	bildirim.emit("Teslimat işinden %s kazandın." % Veri.tl(n), "iyi")
	return true

# --- Açık artırma ---------------------------------------------------------

func ilan(no: int) -> Dictionary:
	for i in d.ilanlar:
		if i.no == no:
			return i
	return {}

## İlan için depo ve rakipleri hazırlar. İçerik tohumdan gelir, sonradan değişmez.
func muzayede_baslat(no: int) -> bool:
	if not d.aktif.is_empty():
		return false
	var i := ilan(no)
	if i.is_empty() or i.durum != "acik":
		return false
	var depo := DepoUretici.uret(i.tohum, i.boyut, i.tur, seviye())
	if i.egitim:
		depo.konteynerler.append({"tip": "sandik", "dolu": 1, "acildi": false, "etiket": "", "ipucu": "", "gorunum": ""})
		depo.esyalar.append({"uid": "egitim-saat", "tip": "cep_saati", "kon": 0.78, "sahte": false, "sapma": 0.0, "yer": str(depo.konteynerler.size() - 1)})
		depo.esyalar.append({"uid": "egitim-kamera", "tip": "kamera", "kon": 0.7, "sahte": false, "sapma": 0.1, "yer": "acik"})
	var r := RandomNumberGenerator.new()
	r.seed = i.tohum + 7
	var havuz: Array = Veri.rakipler().duplicate()
	var adlar: Array = []
	# Eğitimde Kemal Usta ve Ece hep oradadır.
	if i.egitim:
		adlar = ["Kemal Usta", "Ece", "Hurdacı İsmail", "Ayşe"]
	else:
		while adlar.size() < 4:
			adlar.append(havuz.pop_at(r.randi() % havuz.size()).ad)
	d.aktif = {"asama": "muzayede", "no": no, "depo": depo, "rakipler": adlar, "muzayede": {}, "incelendi": false}
	kaydet()
	return true

func rakip_verisi(adlar: Array) -> Array:
	var c: Array = []
	for ad in adlar:
		for v in Veri.rakipler():
			if v.ad == ad:
				c.append(v)
	return c

func muzayede_kur() -> Muzayede:
	var a: Dictionary = d.aktif
	var m := Muzayede.new()
	var veri := rakip_verisi(a.rakipler)
	if ilan(a.no).egitim:
		veri = veri.duplicate(true)
		for v in veri:
			v.risk = float(v.risk) * 0.6
			v.blof = 0.0
	m.kur(a.depo, veri, d.talep, d.hafiza)
	if ilan(a.no).egitim:  # ilk depo ucuza kapanır, oyuncu kârı görür
		for i in m.rakipler.size():
			m.rakipler[i].tavan = mini(m.rakipler[i].tavan, 3000 + i * 900)
	if not a.muzayede.is_empty():  # yarıda kalan artırma kaldığı yerden sürer
		m.fiyat = a.muzayede.fiyat
		m.lider = a.muzayede.lider
		m.oyuncu_cekildi = a.muzayede.cekildi
	return m

func muzayede_kaydet(m: Muzayede) -> void:
	d.aktif.muzayede = {"fiyat": m.fiyat, "lider": m.lider, "cekildi": m.oyuncu_cekildi}
	kaydet()

## Artırma sonucu. Ödeme yalnız bir kez ve yalnız bu aşamada yapılır.
func muzayede_bitir(m: Muzayede) -> bool:
	var a: Dictionary = d.aktif
	if a.is_empty() or a.asama != "muzayede":
		return false
	var i := ilan(a.no)
	i.durum = "bitti"
	if m.teklif_sayisi > 0 or m.lider != -2:
		for x in m.rakipler:
			if x.tavan > m.acilis:
				d.hafiza[x.d.ad] = int(d.hafiza.get(x.d.ad, 0)) + (1 if m.lider == -1 else 0)
	if m.lider != -1:
		var gercek := 0
		var en := ["", 0]
		for o in a.depo.esyalar:
			var v := Ekonomi.deger(o, d.talep)
			gercek += v
			if v > en[1]:
				en = [Veri.esya(o.tip).ad, v]
		d.kacan.push_front({"no": a.no, "gun": d.gun, "kim": m.rakipler[m.lider].d.ad if m.lider >= 0 else "Kimse",
			"fiyat": m.fiyat, "deger": gercek, "en": en[0], "en_tl": en[1]})
		if d.kacan.size() > 12:
			d.kacan.pop_back()
		d.aktif = {}
		if i.egitim:  # eğitim deposu kaçarsa eğitim biter
			d.egitim = false
		kaydet()
		return false
	var nak := nakliye(a.depo.boyut)
	d.depo_no = maxi(d.depo_no, a.no)
	para(-m.fiyat, "Depo %03d satın alma" % a.no)
	para(-nak, "Depo %03d nakliye" % a.no)
	d.aktif = {"asama": "depo", "no": a.no, "depo": a.depo, "fiyat": m.fiyat, "nakliye": nak, "sefer": 1,
		"kamyon": [], "alinan": [], "yerinde": 0, "satilan_gelir": 0, "xp": 0, "egitim": i.egitim}
	d.istat.depo += 1
	if d.istat.ilk_depo == "":
		d.istat.ilk_depo = "Gün %d, %s" % [d.gun, Veri.tl(m.fiyat)]
	if m.fiyat >= 50000:
		basarim("riskin_adami")
	if d.istat.depo >= 50:
		basarim("depolarin_krali")
	gorev("kazan")
	xp(60)
	kaydet()
	return true

# --- Depo boşaltma --------------------------------------------------------

## Depoda görünür durumdaki (henüz alınmamış) eşyalar.
func acik_esyalar() -> Array:
	var c: Array = []
	for o in d.aktif.depo.esyalar:
		if o.yer == "acik" or d.aktif.depo.konteynerler[int(o.yer)].acildi:
			if not o.uid in d.aktif.alinan:
				c.append(o)
	return c

func depo_esya(uid: String) -> Dictionary:
	for o in d.aktif.depo.esyalar:
		if o.uid == uid:
			return o
	return {}

func kutu_ac(k: int) -> Array:
	var kt: Dictionary = d.aktif.depo.konteynerler[k]
	if kt.acildi:
		return []
	kt.acildi = true
	var icinden: Array = []
	for o in d.aktif.depo.esyalar:
		if o.yer == str(k):
			icinden.append(o)
			_kesfet(o)
	d.istat.kutu += 1
	gorev("kutu")
	if d.istat.kutu >= 100:
		basarim("kutu_canavari")
	xp(8)
	kaydet()
	return icinden

func _kesfet(o: Dictionary) -> void:
	var nadir := int(Veri.esya(o.tip).nadir)
	if nadir >= 2:
		gorev("nadir")
		xp(20 * nadir)
	if nadir >= 4:
		basarim("sansli_gun")
	var v := Ekonomi.deger(o, d.talep)
	if v > d.istat.en_degerli_tl and not o.get("sahte", false):
		d.istat.en_degerli_tl = v
		d.istat.en_degerli = Veri.esya(o.tip).ad

## Mobilyanın gizli bölmesi. Bulunan eşya depoya eklenir.
func gizli_ara(uid: String) -> Dictionary:
	var o := depo_esya(uid)
	if o.is_empty() or o.get("arandi", false):
		return {}
	o.arandi = true
	var g: Dictionary = {}
	if o.has("gizli"):
		g = o.gizli.duplicate()
		d.aktif.depo.esyalar.append(g)
		o.erase("gizli")
		_kesfet(g)
		xp(30)
	kaydet()
	return g

func kamyon_hacmi() -> int:
	var t := 0
	for u in d.aktif.kamyon:
		t += int(Veri.esya(depo_esya(u).tip).hacim)
	return t

func dukkan_hacmi() -> int:
	var t := 0
	for o in d.envanter:
		t += int(Veri.esya(o.tip).hacim)
	return t

func yukle_kamyona(uid: String) -> bool:
	var o := depo_esya(uid)
	if o.is_empty() or uid in d.aktif.alinan:
		return false
	if kamyon_hacmi() + int(Veri.esya(o.tip).hacim) > arac().kapasite:
		bildirim.emit("Kamyonette yer kalmadı. Ek sefer yap ya da yerinde sat.", "kotu")
		return false
	d.aktif.kamyon.append(uid)
	d.aktif.alinan.append(uid)
	kaydet()
	return true

## Yerinde hurdacıya/toptancıya satış: taşıma derdi yok, fiyat düşük.
func yerinde_sat(uid: String) -> int:
	var o := depo_esya(uid)
	if o.is_empty() or uid in d.aktif.alinan:
		return 0
	var v := int(Ekonomi.deger(o, d.talep) * (float(Veri.denge().toptanci_orani) - 0.1))
	d.aktif.alinan.append(uid)
	d.aktif.yerinde += v
	para(v, "Yerinde satış: " + Veri.esya(o.tip).ad)
	d.istat.satis += 1
	d.istat.gelir += v
	gorev("sat")
	kaydet()
	return v

## Kamyoneti dükkâna boşaltır. Dükkâna sığmayan toptancıya gider.
func _bosalt() -> int:
	var tasan := 0
	for u in d.aktif.kamyon:
		var o := depo_esya(u).duplicate()
		o.erase("gizli")
		o.yer = "dukkan"
		o.depo = d.aktif.no
		var t := Ekonomi.tahmin(o, d.talep, d.yetenek.deger)
		o.fiyat = int((t[0] + t[1]) * 0.55 / 50) * 50
		if dukkan_hacmi() + int(Veri.esya(o.tip).hacim) > dukkan().kapasite:
			var v := int(Ekonomi.deger(o, d.talep) * float(Veri.denge().toptanci_orani))
			para(v, "Dükkâna sığmadı, toptancıya: " + Veri.esya(o.tip).ad)
			d.aktif.yerinde += v
			d.istat.gelir += v
			tasan += 1
		else:
			d.envanter.append(o)
	d.aktif.kamyon = []
	return tasan

func ek_sefer() -> bool:
	if d.aktif.kamyon.is_empty():
		return false
	var nak := nakliye(d.aktif.depo.boyut)
	para(-nak, "Depo %03d ek sefer" % d.aktif.no)
	d.aktif.nakliye += nak
	d.aktif.sefer += 1
	var tasan := _bosalt()
	if tasan > 0:
		bildirim.emit("Dükkân doldu: %d eşya toptancıya gitti." % tasan, "kotu")
	kaydet()
	return true

func acilmamis() -> int:
	var n := 0
	for k in d.aktif.depo.konteynerler:
		if not k.acildi:
			n += 1
	return n

## Depodan ayrılır; sonuç kaydını döndürür. Maliyet eşyalara değerleri oranında dağıtılır.
func depodan_ayril() -> Dictionary:
	var a: Dictionary = d.aktif
	if a.is_empty() or a.asama != "depo":
		return {}
	_bosalt()
	var maliyet: int = a.fiyat + a.nakliye
	var benim: Array = d.envanter.filter(func(o): return o.get("depo", 0) == a.no)
	var toplam := 0
	var en := ["-", 0]
	var nadir := 0
	var bulunan := 0
	var kutu := 0
	for k in a.depo.konteynerler:
		kutu += int(k.acildi)
	for o in a.depo.esyalar:
		if o.yer == "acik" or a.depo.konteynerler[int(o.yer)].acildi:
			bulunan += 1
			var v := Ekonomi.deger(o, d.talep)
			if v > en[1]:
				en = [Veri.esya(o.tip).ad, v]
			if int(Veri.esya(o.tip).nadir) >= 2:
				nadir += 1
	for o in benim:
		toplam += Ekonomi.deger(o, d.talep)
	var payda: int = toplam + a.yerinde
	var tahmini := 0
	for o in benim:
		var v := Ekonomi.deger(o, d.talep)
		o.maliyet = int(float(maliyet) * v / maxi(1, payda))
		var t := Ekonomi.tahmin(o, d.talep, d.yetenek.deger)
		tahmini += int((t[0] + t[1]) * 0.5)
	var k := {"no": a.no, "gun": d.gun, "fiyat": a.fiyat, "nakliye": a.nakliye, "tamir": 0, "ekspertiz": 0,
		"gelir": a.yerinde, "tahmini": tahmini, "kalan": benim.size(), "bulunan": bulunan, "en": en[0], "en_tl": en[1], "nadir": nadir, "kutu": kutu}
	d.gecmis.push_front(k)
	if d.gecmis.size() > 40:
		d.gecmis.pop_back()
	if a.egitim:
		mesaj("Kemal Usta", "İlk depon hayırlı olsun. Rafa koyduklarını müşteriye sat, kârı o zaman görürsün.")
	d.aktif = {}
	_kar_zarar(k)
	kaydet()
	return k

func depo_kaydi(no: int) -> Dictionary:
	for k in d.gecmis:
		if k.no == no:
			return k
	return {}

func _kar_zarar(k: Dictionary) -> void:
	if k.is_empty() or k.kalan > 0:
		return
	var net: int = k.gelir - k.fiyat - k.nakliye - k.tamir - k.ekspertiz
	d.istat.en_kar = maxi(d.istat.en_kar, net)
	d.istat.en_zarar = mini(d.istat.en_zarar, net)

# --- Dükkân ---------------------------------------------------------------

func envanter(uid: String) -> Dictionary:
	for o in d.envanter:
		if o.uid == uid:
			return o
	return {}

func _cikar(uid: String) -> Dictionary:
	for i in d.envanter.size():
		if d.envanter[i].uid == uid:
			return d.envanter.pop_at(i)
	return {}

## Satış: eşya envanterden çıkar, para bir kez girer.
func sat(uid: String, tutar: int) -> bool:
	var o := _cikar(uid)
	if o.is_empty():
		return false
	var e := Veri.esya(o.tip)
	para(tutar, "Satış: " + e.ad)
	var kar: int = tutar - int(o.get("maliyet", 0))
	d.istat.satis += 1
	d.istat.gelir += tutar
	gorev("sat")
	if kar > 0:
		basarim("ilk_vurgun")
		gorev("kar", kar)
		xp(mini(150, 10 + kar / 200))
	if kar >= 20000:
		basarim("copten_servet")
	if e.kat == "antika":
		d.istat.antika += 1
		if d.istat.antika >= 10:
			basarim("antika_avcisi")
	if d.istat.gelir >= 500000:
		basarim("buyuk_tuccar")
	var k := depo_kaydi(o.get("depo", -1))
	if not k.is_empty():
		k.gelir += tutar
		k.kalan -= 1
		_kar_zarar(k)
	kaydet()
	degisti.emit()
	return true

func toptanci_fiyati(o: Dictionary) -> int:
	return int(Ekonomi.deger(o, d.talep) * float(Veri.denge().toptanci_orani) / 10) * 10

func temizle(uid: String) -> bool:
	var o := envanter(uid)
	if o.is_empty() or o.get("temiz", false):
		return false
	o.temiz = true
	o.fiyat = int(o.fiyat * (1.0 + float(Veri.denge().temizlik_bonusu)))
	xp(5)
	kaydet()
	degisti.emit()
	return true

func tamir(uid: String) -> bool:
	var o := envanter(uid)
	if o.is_empty() or o.kon >= 0.9:
		return false
	var b := Ekonomi.tamir_bedeli(o, d.yetenek.tamir)
	if d.para < b:
		bildirim.emit("Tamir için paran yetmiyor.", "kotu")
		return false
	var once := Ekonomi.deger(o, d.talep)
	if o.kon < 0.18:
		basarim("hurdadan_altina")
	para(-b, "Tamir: " + Veri.esya(o.tip).ad)
	o.kon = Ekonomi.tamir_sonrasi(o)
	o.fiyat = int(o.fiyat * float(Ekonomi.deger(o, d.talep)) / maxi(1, once))
	o.maliyet = int(o.get("maliyet", 0)) + b
	var k := depo_kaydi(o.get("depo", -1))
	if not k.is_empty():
		k.tamir += b
	d.istat.tamir += 1
	if d.istat.tamir >= 25:
		basarim("tamir_ustasi")
	gorev("tamir")
	xp(25)
	kaydet()
	degisti.emit()
	return true

func ekspertiz(uid: String) -> bool:
	var o := envanter(uid)
	if o.is_empty() or o.get("ekspertiz", false):
		return false
	var b := Ekonomi.ekspertiz_bedeli(o)
	if d.para < b:
		bildirim.emit("Ekspertiz için paran yetmiyor.", "kotu")
		return false
	para(-b, "Ekspertiz: " + Veri.esya(o.tip).ad)
	o.ekspertiz = true
	o.maliyet = int(o.get("maliyet", 0)) + b
	var k := depo_kaydi(o.get("depo", -1))
	if not k.is_empty():
		k.ekspertiz += b
	var v := Ekonomi.deger(o, d.talep)
	o.fiyat = int(v * 1.1 / 10) * 10
	gorev("ekspertiz")
	xp(10)
	kaydet()
	degisti.emit()
	bildirim.emit("Ekspertiz: %s — %s" % ["REPLİKA" if o.sahte else "Orijinal", Veri.tl(v)], "kotu" if o.sahte else "iyi")
	return true

func koleksiyona(uid: String) -> bool:
	var o := envanter(uid)
	if o.is_empty():
		return false
	for k in d.koleksiyon:
		if k.tip == o.tip:
			bildirim.emit("Koleksiyonda bu parçadan zaten var.", "bilgi")
			return false
	var k := depo_kaydi(o.get("depo", -1))
	if not k.is_empty():
		k.kalan -= 1
	d.koleksiyon.append(_cikar(uid))
	d.itibar += 3 * (1 + int(Veri.esya(o.tip).nadir))
	xp(30)
	if d.koleksiyon.size() >= 10:
		basarim("koleksiyon")
	kaydet()
	degisti.emit()
	return true

func arac_al() -> bool:
	var liste: Array = Veri.denge().araclar
	if d.arac + 1 >= liste.size() or d.para < liste[d.arac + 1].fiyat:
		return false
	d.arac += 1
	para(-int(arac().fiyat), "Araç: " + arac().ad)
	kaydet()
	degisti.emit()
	return true

func dukkan_buyut() -> bool:
	var liste: Array = Veri.denge().dukkanlar
	if d.dukkan + 1 >= liste.size() or d.para < liste[d.dukkan + 1].fiyat:
		return false
	d.dukkan += 1
	para(-int(dukkan().fiyat), "Dükkân: " + dukkan().ad)
	kaydet()
	degisti.emit()
	return true

# --- Müşteri --------------------------------------------------------------

## Sıradaki müşteri. Rafta ilgisini çeken bir eşya seçer.
func musteri_cagir() -> bool:
	if not d.musteri.is_empty() or d.musteri_kalan <= 0 or d.envanter.is_empty():
		return false
	var tip: Array = MUSTERILER[randi() % MUSTERILER.size()]
	var adaylar: Array = d.envanter.filter(func(o): return Veri.esya(o.tip).kat in tip[3])
	if adaylar.is_empty():
		adaylar = d.envanter
	var o: Dictionary = adaylar[randi() % adaylar.size()]
	var deger := Ekonomi.deger(o, d.talep)
	var tavan := int(deger * float(tip[1]) * randf_range(0.88, 1.2) * (1.0 + 0.03 * d.yetenek.pazarlik))
	var istek: int = o.fiyat
	var teklif := int(mini(istek, int(tavan * randf_range(0.72, 0.88))) / 50) * 50
	d.musteri_kalan -= 1
	d.musteri = {"tip": tip[0], "uid": o.uid, "tavan": tavan, "teklif": maxi(50, teklif),
		"sabir": tip[2] + int(d.yetenek.pazarlik / 2), "soz": "", "ses": "musteri_01"}
	var m: Dictionary = d.musteri
	if istek <= tavan and randf() < 0.45:
		m.teklif = istek
		m.soz = "Fiyat makul, alıyorum."
		m.ses = "musteri_06"
	elif istek > tavan * 1.6:
		m.soz = "Bu fiyat biraz uçuk olmuş. %s veririm." % Veri.tl(m.teklif)
		m.ses = "musteri_05"
	elif m.teklif == 6000:
		m.soz = Veri.replik("musteri_04")
		m.ses = "musteri_04"
	else:
		m.soz = "Bunun biraz masrafı var gibi. %s olursa alırım." % Veri.tl(m.teklif)
		m.ses = "musteri_03"
	kaydet()
	return true

## Karşı teklif. Döner: "satildi", "devam", "gitti".
func pazarlik(istenen: int) -> String:
	var m: Dictionary = d.musteri
	if m.is_empty():
		return "gitti"
	if istenen <= m.tavan:
		var uid: String = m.uid
		d.musteri = {}
		sat(uid, istenen)
		d.istat.pazarlik += 1
		d.itibar += 1
		gorev("pazarlik")
		if d.istat.pazarlik >= 25:
			basarim("pazarlik_ustasi")
		kaydet()
		return "satildi"
	m.sabir -= 1
	if m.sabir <= 0 or istenen > m.tavan * 1.5:
		d.musteri = {}
		kaydet()
		return "gitti"
	m.teklif = int(lerpf(m.teklif, m.tavan, 0.5) / 50) * 50
	m.soz = "En fazla %s çıkarım." % Veri.tl(m.teklif)
	m.ses = "musteri_05"
	kaydet()
	return "devam"

func musteri_gonder() -> void:
	d.musteri = {}
	kaydet()
