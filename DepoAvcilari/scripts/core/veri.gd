class_name Veri
## Oyun verisi (data/*.json). Yeni eşya eklemek için kod değişmez.

static var _esyalar: Array = []
static var _id: Dictionary = {}
static var _rakipler: Array = []
static var _depolar: Dictionary = {}
static var _denge: Dictionary = {}
static var _replik: Dictionary = {}

static func _oku(yol: String):
	var j = JSON.parse_string(FileAccess.get_file_as_string(yol))
	assert(j != null, "Veri okunamadı: " + yol)
	return j

static func esyalar() -> Array:
	if _esyalar.is_empty():
		_esyalar = _oku("res://data/esyalar.json")
		for e in _esyalar:
			_id[e.id] = e
	return _esyalar

static func esya(id: String) -> Dictionary:
	esyalar()
	return _id[id]

static func rakipler() -> Array:
	if _rakipler.is_empty():
		_rakipler = _oku("res://data/rakipler.json")
	return _rakipler

static func depolar() -> Dictionary:
	if _depolar.is_empty():
		_depolar = _oku("res://data/depolar.json")
	return _depolar

static func denge() -> Dictionary:
	if _denge.is_empty():
		_denge = _oku("res://data/denge.json")
	return _denge

static func replik(id: String) -> String:
	if _replik.is_empty():
		for r in _oku("res://depo_v1/replik.json"):
			_replik[r.id] = r.metin
	return _replik.get(id, "")

static func kat_ad(k: String) -> String:
	return depolar().kategoriler.get(k, k)

static func depo_turu(id: String) -> Dictionary:
	for t in depolar().turler:
		if t.id == id:
			return t
	return depolar().turler[0]

## 12.500 TL biçimi.
static func tl(n) -> String:
	var v: int = int(round(float(n)))
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + s + out + " TL"
