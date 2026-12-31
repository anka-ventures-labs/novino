extends "res://tests/look_motion.gd"
## The people of the street from near: with faces of their own (place/strangers.gd), and as the crowd draws them.
##   sh tools/mac.sh draw OUT tests/look_strangers.gd -- --play [--middle] [--view s1-plaza]
## NAME_faces.jpg and NAME_crowd.jpg show the same corner, NAME_speaks.jpg is a row of pictures of the nearest who says a line.
## --pace times the same corner in turns with nobody, three and six of them, and draws nothing.

func run() -> void:
	var out := OS.get_environment("OUT")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.keep = null
	main.sandbox.menu.close()
	main.sandbox.vista.leave()
	main.hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	target = Capture.attach(root)
	target.size = Vector2i(1600, 900)
	target.msaa_3d = root.msaa_3d
	main.remove_child(main.camera)
	target.add_child(main.camera)
	main.camera.current = true
	var name := said("--view") if said("--view") else "s1-plaza"
	for view in JSON.parse_string(FileAccess.get_file_as_string("res://tests/place_views.json")).views: if view.id == name: main.show_view(view)
	var eye: Camera3D = main.camera
	var faces = main.sandbox.strangers
	var life = main.parts.life
	await goes(150)
	# To where two or three stand or walk together.
	var all: Array = life.strollers.people + life._guests.filter(func(one): return one.clip in ["talk", "serve"])
	print("%d of the street, %d guests" % [life.strollers.people.size(), life._guests.size()])
	var best: Vector3 = eye.global_position
	var most := 0
	for one in all:
		var near := all.filter(func(other): return other.at.origin.distance_to(one.at.origin) < 4.0).size()
		if near > most and one.at.origin.distance_to(eye.global_position) < 60.0:
			most = near
			best = one.at.origin
	eye.global_position = best + Vector3(2.2, 1.6, 3.4)
	eye.look_at(best + Vector3.UP * 1.1)
	main.walker.body = eye.global_position - Vector3.UP * 1.6
	await goes(120)
	print("faces: ", faces.rows.keys(), " kept ", faces._kept.keys())
	if OS.get_cmdline_user_args().has("--pace"):
		await _pace(faces)
		return quit()
	save_jpg(out.path_join(name + "_faces.jpg"))
	var was: int = faces.most
	faces.most = 0
	faces.clear()
	await goes(4)
	save_jpg(out.path_join(name + "_crowd.jpg"))
	faces.most = was
	await goes(60)
	var who = faces.speaker(eye.global_position)
	if who:
		who.says = load("res://place/people/words.gd").line("Hey! What kind of manners is that? Security!", "en", 3.0)
		var cells: Array[Image] = []
		for i in 8:
			for k in 6:
				who.says.at((i * 6 + k) / 60.0)
				await goes(1)
			var head: Vector3 = who.skeleton.global_transform * who.skeleton.get_bone_global_pose(who.skeleton.find_bone("Head")).origin
			var front: Vector3 = who.global_basis.z
			eye.global_position = head + front * 1.5 + Vector3(0.3, 0.1, 0)
			eye.look_at(head)
			await Capture.draw(self)
			var image := target.get_texture().get_image()
			image.convert(Image.FORMAT_RGB8)
			cells.append(image.get_region(Rect2i(500, 100, 600, 700)))
		var sheet := Image.create(2400, 1400, false, Image.FORMAT_RGB8)
		for i in 8: sheet.blit_rect(cells[i], Rect2i(0, 0, 600, 700), Vector2i(i % 4 * 600, i / 4 * 700))
		sheet.save_jpg(out.path_join(name + "_speaks.jpg"), 0.9)
	quit()


func goes(n: int) -> void:
	for i in n:
		main.parts.life.think(1 / 60.0, main.camera.global_position)
		main.seen_from(1 / 60.0, main.camera)
		if i % 3 == 0: await Capture.draw(self)


func save_jpg(path: String) -> void:
	var image := target.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_jpg(path, 0.92)


func _pace(faces) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	target.size = root.size
	target.scaling_3d_mode = root.scaling_3d_mode
	target.scaling_3d_scale = root.scaling_3d_scale
	var took := {0: [], 3: [], 6: []}
	for turn in 7:
		for n: int in took:
			faces.most = n
			faces.clear()
			await goes(40)
			var t: Dictionary = await preload("res://addons/anka_world/lab/pace.gd").measure(self, func(): main.seen_from(1 / 60.0, main.camera), 40, 5)
			# The first turn warms up.
			if turn: took[n].append(t.median)
			if turn == 1: print("%d wanted, %d there" % [n, faces.rows.size()])
	for n: int in took:
		took[n].sort()
		print("%d strangers: median %.1f ms, turns %s" % [n, (took[n][2] + took[n][3]) / 2.0, took[n].map(func(t): return snappedf(t, 0.1))])
