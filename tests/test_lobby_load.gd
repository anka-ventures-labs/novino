extends "res://tests/play_missions.gd"
## Run with -- --play --prepare once headless, then -- --play --test-fade, or draw with -- --play --cheap.
## Continue on the gallery and load a hand save on the stairs from the far end of town.
const SLOT := "user://test-review7-lobby"


func run() -> void:
	var prepare := "--prepare" in OS.get_cmdline_user_args()
	game = load("res://main.tscn").instantiate()
	game.saves = SLOT
	root.add_child(game)
	host = game.sandbox
	var lobby = game.parts.lobby
	var gallery: Vector3 = lobby.spot(-3.9, -11.36, lobby.data.up)
	var stair: Vector3 = lobby.spot(-10.2, -8.75)
	if prepare:
		game.set_physics_process(false)
		game.set_process(false)
		host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
		if game.ride.seated: game.ride.leave()
		check(not game.ride.seated, "on foot")
		jump(10)
		host.story.set_fact("m10.tray")
		host.story.acquired.technopark_badge = true
		host.story.inspect_artifact("technopark_badge")
		host.story.look()
		host.story.increment("m10.lobby")
		host._draw()
		game.yaw = lobby.data.here.turn
		game.walker.place(gallery)
		lobby.think(DT, gallery)
		check(host.story.current_step().id == "swap_usb", "during the pitch")
		check(game.keep.write("auto", game.snapshot()), "save on the gallery")
		game.walker.place(stair)
		check(game.walker.body.y > 1.0 and game.keep.write("hand", game.snapshot()), "save on the stairs")
		print("PREPARED ", lobby.inside(game.walker.body))
	else:
		check(host.started and game.walker.body.distance_to(gallery) < 0.01, "continue on the gallery")
		host.menu.continue_game.emit()
		await opening(lobby, "Continue")
		for i in 5: await physics_frame
		check(host.spots.near(game.walker.body).get("id") == "m.usb", "can plug the USB in")
		var below: Vector3 = lobby.spot(-3.9, -9.8)
		check(game.town.footing.room(below) and host.spots.near(below).get("id") != "m.usb", "cannot plug the USB in from below the gallery")
		game.act("use")
		for i in 30:
			await physics_frame
			if lobby._slide == "reel": break
		check(host.story.current_step().get("id") == "exit_plaza" and lobby._slide == "reel", "the USB starts the reel")
		if DisplayServer.get_name() != "headless": reel(lobby)
		game.walker.place(game.town.footing.standing(game.vector(game.place.start.at)))
		# Both the eye (drawn frames) and the walker (physics) have to leave.
		for i in 30:
			await process_frame
			if not lobby._there: break
		check(not lobby._there, "left the lobby")
		game.act("load")
		await opening(lobby, "F9")
		for i in 5: await physics_frame
		check(game.walker.body.distance_to(Vector3(stair.x, game.town.footing.floor_height_at(stair), stair.z)) < 0.01, "restored tread")
	print("LOBBY LOAD failures=", failures)
	quit(int(failures > 0))


func reel(lobby) -> void:
	check(lobby._pages.size() == 4, "three slides and one invoice")
	if lobby._pages.size() != 4: return
	var slides: Array = host.missions.says("m10/slides")
	lobby.turns_to(0)
	for i in 4:
		var page: Node3D = lobby._pages[i]
		check(lobby._page == i and page.visible and lobby._pages.filter(func(p): return p.visible).size() == 1, "one visible page %d" % i)
		var index: int = [0, -1, 1, 2][i]
		if index < 0: check(page.get_child_count() == 1 and not page.get_child(0) is Label3D, "invoice")
		else: check(page.get_child(1).text == host.loc.pick(slides[index].line), "slide %d" % index)
		lobby.step(lobby._stays, game.camera.position)
	check(lobby._page == 0, "the reel repeats")


func opening(lobby, how: String) -> void:
	var curtain = game.load_curtain
	var covered := false
	while curtain and curtain.busy:
		if curtain.color.a >= 0.999: covered = true
		elif covered: break
		await process_frame
	var at: Vector3 = game.walker.body
	print(how, " at ", lobby.inside(at), " eye ", lobby.inside(game.camera.position), " walls ", lobby._there, " open ", lobby.opened, " screen ", lobby._slide, " built ", lobby.built)
	check(lobby._there and lobby.opened and lobby._slide == "deck", how + " has the checked gate and pitch before play resumes")
	check(absf(at.y - game.town.footing.floor_height_at(at)) < 0.01 and at.y > 1.0, how + " has the right floor")
	if DisplayServer.get_name() != "headless":
		check(lobby._room.is_visible_in_tree(), how + " shows the room as the curtain opens")
		while curtain.busy and curtain.color.a > 0.45: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(OS.get_environment("OUT").path_join(how + ".jpg"))
	while curtain and curtain.busy: await process_frame
