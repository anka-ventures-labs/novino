extends SceneTree
## The race against Tú as the player sees it: the last second of the countdown, the start, on the way, the finish won and lost. Each picture in English and
## in Vietnamese.
##   NOVINO_LIMIT=150 sh tools/mac.sh draw build/race tests/look_race.gd -- --play --middle
const Main := preload("res://main.gd")
const DT := 1.0 / 30.0
var out := OS.get_environment("OUT")
var game
var host


func _initialize() -> void: run.call_deferred()


func shots(name: String) -> void:
	for language in ["en", "vi"]:
		host.loc.language = language
		# The texts follow a change of language by themselves, those at the bottom with the next tick.
		host._prompts()
		for i in 12:
			host.hud._process(DT)
			if host.card.showing(): host.present(0.02)
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.save_jpg(out.path_join("%s_%s.jpg" % [name, language]), 0.88)
	print("shot ", name, " ", host.wheels.state().get("time", -1.0))


func go(until: Callable, ticks: int, move := Vector2.ZERO) -> void:
	game.hands = {"move": move}
	for i in ticks:
		if until.call(): return
		if host.scenes.playing(): host.scenes.skip()
		elif host.card.showing(): host.card.dismiss()
		elif host.blocked(): host.present(DT)
		else:
			game.think(DT)
			host.tick(DT)
			game.look_out(DT)
			host.hud._process(DT)
		if i % 10 == 0: await process_frame


func picture() -> void:
	# What one frame of the game does besides walking and driving.
	game.light()
	game.look_out(DT)
	game.seen_from(DT, game.camera)
	game.fill(game.camera.position)
	game.hud.show_now(DT)
	host.layout()


func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(1280, 720)
	game = Main.new()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	var line = host.story.line
	for i in 8:
		var stop: Dictionary = line.stops[i]
		line.set_fact("begun." + stop.id)
		line.done_stops[stop.id] = true
		line.apply(stop.payout)
	host.story.pending.clear()
	host.story._begin(line.stops[8].id)
	if game.ride.seated: game.ride.leave()
	var start: Vector3 = host.missions.point("haiau_start")
	game.walker.place(start)
	var has_race := func(): return host.wheels.state().get("id") == "m8"
	await go(func(): return host.spots.rows.has("m.race") or host.wheels._rows.has("m.evo") and not host.scenes.playing(), 900)
	for i in 400:
		if game.ride.seated and game.ride.bike: break
		game.walker.place(host.wheels.vehicle("m.evo") * Vector3(1.4 if i % 2 else -1.42, 0, -0.4))
		game.parts.driving.after_motion(DT)
		game.parts.driving.borrow(game.walker.body)
		await go(func(): return false, 2)
	print("on the scooter ", game.ride.seated)
	await go(func(): return host.spots.rows.has("m.race"), 300)
	host.spots.use(host.position(), true)
	await go(has_race, 60)
	await go(func(): return host.wheels.state().countdown < 0.6, 200)
	picture()
	await shots("1_countdown")
	await go(func(): return host.wheels.state().time > 0.5, 100, Vector2(0, 1))
	picture()
	await shots("2_go")
	await go(func(): return host.wheels.state().time > 3.5, 200, Vector2(0, 1))
	picture()
	await shots("3_behind")
	var wheels = host.wheels
	game.ride.set_down(wheels.course.pose(wheels.course.length - 4.0, -0.82))
	wheels.lost.emit("m8", "beaten")
	await go(func(): return host.missions.progress().any(func(row): return row.key == "race.lost"), 30)
	host._prompts()
	picture()
	await shots("4_lost")
	# Once more, and won.
	await go(func(): return host.spots.rows.has("m.race"), 900)
	if not game.ride.seated: game.ride.enter()
	game.ride.set_down(Transform3D(Basis(), start))
	await go(func(): return false, 10)
	host.spots.use(host.position(), true)
	await go(has_race, 60)
	await go(func(): return host.wheels.state().time > 1.0, 200)
	game.ride.set_down(wheels.course.pose(wheels.course.length - 4.0, -0.82))
	wheels.won.emit("m8")
	for i in 10:
		if host.card.showing(): break
		host.missions.ticked.emit()
	picture()
	await shots("5_won")
	quit()
