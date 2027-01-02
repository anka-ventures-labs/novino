extends "res://tests/look_place.gd"
# One tree of each kind from all round, as the two forms show it in which it stands a street away: the simple mesh and, farther off, the picture on a pane.
#   sh tools/mac.sh draw OUT tests/look_crowns.gd -- --middle [--kinds shade,royal] [--hour 9] [--away 85] [--fov 62] [--flat-crowns]
# KIND.mesh.png and KIND.pane.png are rows of the same tree, the eye ten degrees farther round it in each. The town between eye and tree is cut away.
# --flat-crowns takes the far pictures as they were before they had depth (turf.gd, ROUND).

const WIDE := 220


func run() -> void:
	var out := OS.get_environment("OUT")
	main = load("res://main.tscn").instantiate()
	main.saves = "user://test-nobody"
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.keep = null
	main.hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	target = Capture.attach(root)
	target.size = root.size
	target.scaling_3d_mode = root.scaling_3d_mode
	target.scaling_3d_scale = root.scaling_3d_scale
	target.texture_mipmap_bias = root.texture_mipmap_bias
	main.remove_child(main.camera)
	target.add_child(main.camera)
	main.camera.current = true
	var away := float(said("--away", "85"))
	var grove = main.parts.finish.finish.grove
	main.show_view({"id": "crowns", "at": [-640, 3, 44], "look": [-596, 5, 14], "hour": float(said("--hour", "9")), "fov": float(said("--fov", "62"))})
	for i in 20:
		main.light()
		await Capture.draw(self)
	for name: String in said("--kinds", "shade,street_a,mantaly,royal").split(","):
		var root_ := nearest(grove, name, Vector3(-640, 0, 44))
		if root_ == Vector3.INF: continue
		for form in said("--forms", "mesh,pane").split(","):
			var mid := away + 30.0 if form == "mesh" else away - 15.0
			for mat: ShaderMaterial in grove.materials():
				var span: Vector2 = mat.get_shader_parameter("span")
				if is_equal_approx(span.y, grove.profile.mid): mat.set_shader_parameter("span", Vector2(span.x, mid))
				if is_equal_approx(span.x, grove.profile.mid): mat.set_shader_parameter("span", Vector2(mid, span.y))
			grove.profile.mid = mid
			grove._sorted = Vector3.INF
			var sheet: Image
			for k in 10:
				var turn := deg_to_rad(10.0 * k)
				main.camera.global_position = root_ + Vector3(sin(turn) * away, 2.6, cos(turn) * away)
				main.camera.look_at(root_ + Vector3.UP * 5.0)
				main.camera.near = away - 14.0
				for i in 12:
					main.seen_from(1 / 60.0, main.camera)
					await Capture.draw(self)
				var image := target.get_texture().get_image()
				image.convert(Image.FORMAT_RGB8)
				if sheet == null: sheet = Image.create(WIDE * 10, WIDE, false, Image.FORMAT_RGB8)
				sheet.blit_rect(image, Rect2i(image.get_width() / 2 - WIDE / 2, image.get_height() / 2 - WIDE / 2, WIDE, WIDE), Vector2i(WIDE * k, 0))
			sheet.save_png(out.path_join("%s.%s.png" % [name, form]))
			print("drew %s %s at %s" % [name, form, root_])
	quit()


func nearest(grove: Node, name: String, at: Vector3) -> Vector3:
	if not grove._kinds.has(name): return Vector3.INF
	var number: int = grove._kinds[name].number
	var best := Vector3.INF
	for cell: Array in grove._cells.values():
		for i: int in cell[0].size():
			if cell[1][i] >> 8 == number and cell[0][i].distance_to(at) < best.distance_to(at): best = cell[0][i]
	return best
