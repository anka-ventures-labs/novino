extends SceneTree
## sh tools/mac.sh draw out/start tests/startup.gd -- --play --middle --timing
## The live title, then the street the player returns to. Same fixed steps for comparisons.


func _initialize() -> void: run.call_deferred()


func run() -> void:
	print("boot tree")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var host = game.sandbox
	if not host.vista.now: host.present(0.0)
	print("boot vista")
	await RenderingServer.frame_post_draw
	print("boot title")
	for i in 10:
		host.present(1.0 / 30)
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT").path_join("title.png"))
	print("boot shot")
	host.menu.hide()
	if OS.get_cmdline_user_args().has("--cover") and not OS.has_environment("ATUM_HUMANS"):
		await RenderingServer.frame_post_draw
		var cover := root.get_texture().get_image()
		cover.convert(Image.FORMAT_RGB8)
		cover.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		cover.save_png(OS.get_environment("OUT").path_join("cover.png"))
	host.vista.leave()
	print("boot return")
	game.hud.hide()
	for i in 10:
		game.seen_from(1.0 / 30, game.camera)
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT").path_join("town.png"))
	# `--settle`: once more after five seconds, when everything near has its best shape.
	if OS.get_cmdline_user_args().has("--settle"):
		for i in 150:
			if i % 8 == 0: game.light()
			game.seen_from(1.0 / 30, game.camera)
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("OUT").path_join("settled.png"))
	print("boot town from %s to %s" % [game.camera.global_position, game.camera.global_position - game.camera.global_basis.z * 20.0])
	quit()
