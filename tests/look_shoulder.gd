extends SceneTree
## The player on foot in Ocean Park, drawn over the shoulder: standing, walking, running, in every outfit, with a wall behind, getting off a scooter.
##   NOVINO_LIMIT=150 sh tools/mac.sh draw build/shoulder tests/look_shoulder.gd -- --play --cheap [--short]
const Main := preload("res://main.gd")
const DT := 1.0 / 60.0
var short := "--short" in OS.get_cmdline_user_args()   # only a walk, a wall behind and first person
var out := OS.get_environment("OUT")
var game


func _initialize() -> void: run.call_deferred()


func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	image.save_jpg(out.path_join(name + ".jpg"), 0.85)
	print("shot ", name, " at ", game.walker.body, " seen ", game.parts.shoulder.visible, " arm %.2f" % game.parts.shoulder.view.boom.length)


func go(seconds: float, move := Vector2.ZERO, run_ := false) -> void:
	game.hands = {"move": move, "run": run_}
	for i in roundi(seconds / DT):
		game.think(DT)
		game.sandbox.tick(DT)
		game.look_out(DT)
		if i % 6 == 0: await process_frame
	game.town.follow(game.camera.position)


func run() -> void:
	var start := Time.get_ticks_msec()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(1280, 720)
	game = Main.new()
	root.add_child(game)
	game.set_physics_process(false)
	print("town after ", Time.get_ticks_msec() - start)
	var host = game.sandbox
	host.start_new_game({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	for i in 40:
		host.present(DT)
		if host.cinema.playing(): host.cinema.skip()
		if host.card.showing(): host.card.dismiss()
		if not host.blocked(): break
	print("blocked ", host.blocked(), " state ", game.state())
	await go(0.3)
	game.act("leave")
	print("left ", game.state())
	await go(0.35)
	await shot("0_getting_off")
	await go(1.2)
	game.fill(game.camera.position)
	await shot("1_stands")
	await go(1.6, Vector2(0, 1))
	await shot("2_walks")
	if not short:
		game.yaw += 0.8
		await go(1.5, Vector2(0, 1), true)
		await shot("3_runs")
		host.story.outfit = "haiau"
		host.story.hair = "quiff"
		await go(1.0, Vector2(1, 0.2))
		await shot("4_side_haiau")
		game.pitch = -0.35
		game.yaw += 2.4
		await go(0.8)
		await shot("5_turned")
	# Back against whatever wall is near.
	game.pitch = 0.0
	var body: Vector3 = game.walker.body
	var best := 40.0
	var way := Vector3.ZERO
	for i in 16:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16)
		if game.town.footing.hit(body, body + d * best, 0.2) < 0: continue
		var near := 0.0
		while best - near > 0.05:
			var half := (near + best) * 0.5
			if game.town.footing.hit(body, body + d * half, 0.2) < 0: near = half
			else: best = half
		way = d
	if way:
		game.walker.place(body + way * (best - 0.35))
		game.yaw = atan2(way.x, way.z)
		await go(0.6)
		await shot("6_wall")
	game.act("view")
	await go(0.2)
	await shot("7_first_person")
	if short:
		quit()
		return
	game.act("view")
	game.act("back_to_car")
	await go(0.3)
	game.act("ride")
	print("on again: ", game.state())
	await go(1.2)
	await shot("8_rides")
	quit()
