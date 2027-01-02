extends RefCounted
## Cihaz ayarları ve menüden maça taşınan seçim.

const DOSYA := "user://ayar.json"
static var devam := false

static func oku() -> Dictionary:
	var v = JSON.parse_string(FileAccess.get_file_as_string(DOSYA)) if FileAccess.file_exists(DOSYA) else null
	return v if v is Dictionary else {}

static func yaz(ad: String, deger) -> void:
	var v := oku()
	v[ad] = deger
	var f := FileAccess.open(DOSYA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(v))

static func goruntu(pencere: Viewport, gunes: DirectionalLight3D = null) -> void:
	var dusuk: bool = oku().get("dusuk", false)
	pencere.scaling_3d_scale = 0.65 if dusuk else 1.0
	pencere.msaa_3d = Viewport.MSAA_DISABLED if dusuk else Viewport.MSAA_2X
	if gunes:
		gunes.shadow_enabled = not dusuk
