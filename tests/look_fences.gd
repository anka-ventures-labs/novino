extends SceneTree
## The player beside the school fence of Brighton, with and without the camera that knows of fences, and the talk of M3 there from several stages.
##   sh tools/mac.sh draw OUT tests/look_fences.gd -- --play --middle [--hour 16,21] [--stages "a:-803.4:153.9:1.01,b:..."] [--only walk]
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const DT := 1.0 / 30.0
## Where somebody stands or sets out, which way they look, and seconds they walk.
const SPOTS := {"m3_yard": [-809.6, 156.9, 1.01, 0.0], "m4_away": [-806.9, 152.4, 1.01, 0.8], "along": [-802.6, 144.0, 2.58, 2.5], "street": [-803.2, 153.2, 4.35, 0.0]}
var game
var host
var view: SubViewport


func _initialize() -> void: run.call_deferred()


func said(flag: String, other: String) -> PackedStringArray:
	var args := OS.get_cmdline_user_args()
	return (args[args.find(flag) + 1] if args.has(flag) else other).split(",")


func save(name: String) -> void:
	for i in 5: await Capture.draw(self)
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_png(OS.get_environment("OUT").path_join(name + ".png"))
	print("Drew ", name, ", player at ", game.walker.body, ", eye at ", view.get_camera_3d().global_position)


func run() -> void:
	view = Capture.attach(root)
	view.size = Vector2i(1600, 900)
	view.handle_input_locally = true
	game = load("res://main.tscn").instantiate()
	view.add_child(game)
	for one in [game, game.sandbox, game.sandbox.hud]:
		one.set_process(false)
		one.set_physics_process(false)
	host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	for i in 60:
		host.present(DT)
		if host.cinema.playing(): host.cinema.skip()
		if host.card.showing(): host.card.dismiss()
		if not host.blocked(): break
	if game.state() != "foot": game.act("leave")
	var shoulder = game.parts.shoulder
	var fences = shoulder.fences
	var before = game.Town.read("res://data/town").footing
	var solids: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/furniture_solids.json"))
	before.furnish(solids.boxes, solids.rounds)
	var only := said("--only", "walk,talk")
	var ours: Array = host.scenes.stages.brighton_gate.talk
	for hour: String in said("--hour", "16,21"):
		game.hour = float(hour)
		host.story.trip.hour = float(hour)
		game.light()
		for name: String in SPOTS if "walk" in only else {}:
			for with in [false, true]:
				shoulder.fences = fences if with else null
				game.walker.ground = game.town.footing if with else before
				var row: Array = SPOTS[name]
				var at := Vector3(row[0], 0, row[1])
				at.y = game.town.footing.floor_height_at(at)
				game.walker.place(at)
				game.yaw = row[2]
				game.pitch = -0.05
				game.camera.global_position = at + Vector3.UP * 2
				game.fill(at)
				for i in roundi((row[3] + 1.0) / DT):
					game.hands = {"move": Vector2(0, 1) if i * DT > 1.0 else Vector2.ZERO, "run": false}
					game.think(DT)
					game.look_out(DT)
					game.draw_in(DT)
					game.parts.shoulder._process(DT)
				game.seen_from(DT, game.camera)
				await save("%s_%sh_%s" % [name, hour, "after" if with else "before"])
		shoulder.fences = fences
		for one: String in said("--stages", "now:0:0:0") if "talk" in only else PackedStringArray():
			var row := one.split(":")
			host.scenes.stages.brighton_gate.talk = ours if row[0] == "now" else [float(row[1]), float(row[2]), float(row[3])]
			if not host.scenes.talk(host.missions.says("m3/ringers/before"), host._where("brighton_gate"), {}):
				push_error("No talk")
				continue
			host._filmed()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			game.fill(host.cinema.camera.global_position)
			var last := -1
			while host.scenes.playing() and host.scenes._shot < 3:
				host.present(0.05)
				if host.scenes._shot != last and host.cinema._time > 1.0:
					last = host.scenes._shot
					game.hour = float(hour)
					game.light()
					await save("talk_%s_%sh_%d" % [row[0], hour, last])
			host.scenes.abort()
			for i in 30:
				host.present(DT)
				if not host.blocked(): break
	quit()
