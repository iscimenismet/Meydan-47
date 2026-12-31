extends SceneTree
# Meydan 47 — Gece Konvoyu reklam filmi (24 sn, 1080x1920, 60 kare). Oyundan bağımsız sahne;
# oyundan yalnız araç ağları (res://model) ve yazı tipi alınır. Meydan47_Godot/ içinden:
#   xvfb-run -a -s "-screen 0 1080x1920x24" godot --rendering-method forward_plus --rendering-driver vulkan \
#     --audio-driver Dummy --fixed-fps 60 --resolution 1080x1920 -s ../kaynak/video/gece_film.gd -- <klasor> [bas son | an,an,...]
func _initialize(): _g.call_deferred()
func _g():
	var arg := OS.get_cmdline_user_args()
	var ad := "binis_sahne.gd" if arg.size() > 1 and arg[1] == "binis" else "gece_sahne.gd"
	root.add_child(load(ProjectSettings.globalize_path("res://").path_join("../kaynak/video/" + ad)).new())
