extends SceneTree
# Sahne ayrı dosyada: oyun sınıfları otomatik yükler hazır olduktan sonra derlenebiliyor.
func _initialize(): _g.call_deferred()
func _g():
	root.add_child(load(ProjectSettings.globalize_path("res://").path_join("../kaynak/video/vip_sahne.gd")).new())
