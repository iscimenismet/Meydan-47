extends "res://safak.gd"
## Kapak karesi: aynı sahne, ön plandaki otlar olmadan.
func _g():
	await kur()
	oyun_gizle()
	for c in ana.get_children():
		if c is CanvasItem: c.visible = false
	cam.make_current()
	guncelle(25.75)
	for n in get_nodes_in_group("ot"): n.visible = false
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
