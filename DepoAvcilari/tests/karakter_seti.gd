extends SceneTree
## Oyundaki her karakter gömülü fontta var mı? (Web ve telefonda sistem fontu yedeği yoktur.)
func _initialize() -> void:
	var font: Font = ThemeDB.fallback_font
	var eksik := {}
	for k in ["res://autoload", "res://scripts/core", "res://scripts/gorsel", "res://scripts/ui", "res://data", "res://depo_v1"]:
		for f in DirAccess.get_files_at(k):
			if f.get_extension() in ["gd", "json"]:
				var s := FileAccess.get_file_as_string(k + "/" + f)
				for i in s.length():
					var c := s.unicode_at(i)
					if c > 127 and not font.has_char(c):
						eksik[String.chr(c)] = f
	print("FONTTA OLMAYAN: ", eksik)
	quit(eksik.size())
