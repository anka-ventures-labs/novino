extends SceneTree
## What the lobby of the TechnoPark costs: the same picture with it and without it, in turns, so that other work on the machine falls on both alike.
##   sh tools/mac.sh draw OUT tests/cost_lobby.gd -- --play --middle [--pictures 10] [--turns 4] [--near]
## Prints milliseconds of the graphics card and of the renderer's own thread, the middle of all, the draw calls and the triangles; and microseconds of think() and step().
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const DT := 1.0 / 60.0
## In the lobby's frame: from, to.
const VIEWS := {"half a kilometre": [[40, 1.7, 500], [0, 20, 0]], "200 m": [[10, 1.7, 200], [0, 5, 0]], "140 m": [[6, 1.7, 140], [0, 5, 0]], "60 m": [[4, 1.7, 60], [0, 4, 0]], "15 m": [[-5, 1.7, 15], [0.5, 2.8, -3]],
	"in the hall": [[2.2, 1.65, -0.7], [-3.5, 2.4, -9]], "on the gallery": [[-8.6, 4.65, -11], [1.2, 4.2, -16]]}
var game


func _initialize() -> void: run.call_deferred()


func middle(all: Array) -> float:
	all.sort()
	return all[all.size() / 2] if all else 0.0


# The fastest tenth: the clock of a graphics card falls while it has little to do, and that only ever makes a picture slower.
func best(all: Array) -> float:
	all.sort()
	return all[all.size() / 10] if all else 0.0


func run() -> void:
	var view: SubViewport = Capture.attach(root)
	view.size = Vector2i(1280, 720)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	game = load("res://main.tscn").instantiate()
	view.add_child(game)
	for one in [game, game.sandbox, game.sandbox.hud]:
		one.set_process(false)
		one.set_physics_process(false)
	var host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	for i in 60:
		host.present(DT)
		if host.cinema.playing(): host.cinema.skip()
		if host.card.showing(): host.card.dismiss()
		if not host.blocked(): break
	game.hud.visible = false
	host.hud.visible = false
	var args := OS.get_cmdline_user_args()
	var turns := int(args[args.find("--turns") + 1]) if args.has("--turns") else 4
	var many := int(args[args.find("--pictures") + 1]) if args.has("--pictures") else 10
	var lobby: Node3D = game.parts.lobby
	var id := view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(id, true)
	game.hour = 15.0
	game.light()
	for name: String in VIEWS:
		if args.has("--near") and VIEWS[name][0][2] > 20.0: continue
		var at: Vector3 = lobby.global_transform * Vector3(VIEWS[name][0][0], VIEWS[name][0][1], VIEWS[name][0][2])
		game.camera.look_at_from_position(at, lobby.global_transform * Vector3(VIEWS[name][1][0], VIEWS[name][1][1], VIEWS[name][1][2]))
		game.camera.make_current()
		game.fill(at)
		if VIEWS[name][0][1] > 3.0: lobby._holds(true)
		for i in 300:
			game.seen_from(DT, game.camera)
			await process_frame
			if i > 40 and (not lobby.built or lobby.people.size() >= (0 if lobby._away > lobby.PEOPLE else 13 if lobby._pitch else 6)): break
		for i in 12: await Capture.draw(self)
		var got := {true: {"gpu": [], "cpu": [], "calls": 0, "triangles": 0}, false: {"gpu": [], "cpu": [], "calls": 0, "triangles": 0}}
		var more := []
		for turn in turns * 2:
			var on := turn % 2 == 0
			lobby.visible = on
			for i in many + 4:
				# The loop of the engine draws nothing by itself here.
				await Capture.draw(self)
				if i < 4: continue
				got[on].gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(id))
				got[on].cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(id))
			# What this turn and the one before it differ by: neighbours have the same load of others on the card.
			if not on: more.append(middle(got[true].gpu.slice(-many)) - middle(got[false].gpu.slice(-many)))
			got[on].calls = RenderingServer.viewport_get_render_info(id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			got[on].triangles = RenderingServer.viewport_get_render_info(id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		lobby.visible = true
		var from := Time.get_ticks_usec()
		for i in 200: lobby.think(0.0, at)
		var thinks := (Time.get_ticks_usec() - from) / 200.0
		from = Time.get_ticks_usec()
		for i in 60: lobby.step(DT, at)
		var steps := (Time.get_ticks_usec() - from) / 60.0
		print("COST %-18s gpu %.2f with, %.2f without, at best %.2f, %.2f, turn against turn %+.2f (half of them %+.2f to %+.2f)   cpu %.2f, %.2f   calls %d, %d   triangles %dk, %dk   think %.0f us, step %.0f us, people %d" % [name, middle(got[true].gpu), middle(got[false].gpu), best(got[true].gpu), best(got[false].gpu), middle(more), more[more.size() / 4], more[more.size() * 3 / 4], middle(got[true].cpu), middle(got[false].cpu),
			got[true].calls, got[false].calls, got[true].triangles / 1000, got[false].triangles / 1000, thinks, steps, lobby.people.size()])
	quit()
