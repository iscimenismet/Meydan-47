class_name Ikmal
extends RefCounted
## Biber gazı tüpü sınırlıdır: ekip başına TUP sıkım. Bitince oyuncu Destek kamyonu ister.
## Olay yerindeki her kamyon bir kez bütün ekiplerin tüpünü, fişeğini ve mermisini doldurur.

const TUP := 6
const KAMYON := 13
const SURE := 3.0           # kamyon durduktan sonra dağıtım süresi

var s: Saha
func _init(sh: Saha) -> void: s = sh

func ver(e: Dictionary) -> void:
	e.tup = roundi(TUP * (1 + .15 * Oyun.sv("depo"))) + s.plan.get("gaz", 0)
	e.ilk = e.mermi.duplicate()
func kaldi(e: Dictionary) -> int: return e.mermi.gaz if e.don == "gazatar" else e.tup
func kalan() -> int: return s.gazcilar().reduce(func(t, e): return t + kaldi(e), 0)
## Sıkılmaya başlandıysa ve gazı biten ekipler en az beşte ikiyse.
func bitti() -> bool:
	var l := s.gazcilar()
	return not l.is_empty() and l.filter(func(e): return kaldi(e) <= 0).size() * 5 >= l.size() * 2
func _yuklu(a: Dictionary) -> bool: return a.tip == KAMYON and not a.get("dagitti", false)
func yolda() -> bool: return s.araclar.any(_yuklu)
func gerek() -> bool: return s.satir != null and bitti() and not yolda() and Oyun.bos(KAMYON) > 0
func iste() -> void:
	if not gerek(): return
	s.destek_cagir(KAMYON)
	Ses.telsiz()
	s.soyle("İkmal kamyonu yola çıktı. Gelince bütün ekiplerin gazı dolacak.", 4)
func neden() -> void:
	s.soyle("Gaz bitti, ikmal kamyonu yolda." if yolda() else "Gaz bitti. Boşta Destek kamyonun yok, ekipler gazsız devam ediyor.", 4)

func adim(dt: float) -> void:
	if not s.araclar.any(_yuklu) or not bitti(): return
	for a in s.araclar:
		if not _yuklu(a) or not a.indi: continue
		a.dagit = a.get("dagit", 0.0) + dt
		if a.dagit < SURE: return
		a.dagitti = true
		for e in s.ekipler:
			var m: Dictionary = e.mermi
			var t: int = e.tup
			e.mermi = e.ilk.duplicate()
			ver(e)
			for k in e.mermi: e.mermi[k] = maxi(m.get(k, 0), e.mermi[k])
			e.tup = maxi(t, e.tup)
		s.soyle("İkmal tamam, bütün ekiplerin gazı doldu.", 4)
		return
