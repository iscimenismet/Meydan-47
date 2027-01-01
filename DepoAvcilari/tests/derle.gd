extends SceneTree
## Bütün betikleri yükler; ayrıştırma hatası varsa burada görünür.
func _initialize() -> void:
	_git.call_deferred()

func _git() -> void:
	var hata := 0
	for k in ["res://autoload", "res://scripts/core", "res://scripts/gorsel", "res://scripts/ui", "res://tests"]:
		for f in DirAccess.get_files_at(k):
			if f.ends_with(".gd"):
				var s = load(k + "/" + f)
				if s == null or not s.can_instantiate():
					hata += 1
					print("DERLENEMEDİ ", f)
	print("DERLEME hata=", hata)
	quit(hata)
