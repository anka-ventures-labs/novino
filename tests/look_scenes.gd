extends SceneTree
## Draws Neon's cutscenes in the real town, two or three pictures for each shot, as the player sees them with subtitles and all.
##
##   sh tools/mac.sh draw OUT tests/look_scenes.gd -- --play --middle --scenes open_eighteen,act1_start [--at 0.3,0.8]
##
## A talk of the dialogue files is drawn by its id too, for example chi.bat.
## The whole game stands in a view of its own, so that no window has to be in front.
const Capture := preload("res://addons/anka_world/lab/capture.gd")
var game
var host
var view: SubViewport


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var said := func(flag: String, other: String) -> PackedStringArray: return (args[args.find(flag) + 1] if args.has(flag) else other).split(",")
	var began := Time.get_ticks_msec()
	view = Capture.attach(root)
	view.size = Vector2i(1280, 720)
	view.handle_input_locally = true
	game = load("res://main.tscn").instantiate()
	view.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.set_process(false)
	host.set_physics_process(false)
	host.hud.set_process(false)
	host.story.pending.clear()
	# The names of the shops hang some fifty pictures after the start, and until then their rooms are anybody's: My's café was full of housewares.
	var walls = game.parts.finish.fronts
	for k in 200:
		if not walls.has_method("named") or walls.named(): break
		await Capture.draw(self)
	print("Ready after %.1f s" % ((Time.get_ticks_msec() - began) / 1000.0))
	var stops: Array = Array(said.call("--at", "0.3,0.8")).map(func(s): return float(s))
	var scenes: PackedStringArray = said.call("--scenes", ",".join(host.scenes.written.keys()))
	for id in scenes:
		for ending in ["broadcast", "pier_clean", "deal"]: host.story.line.facts.erase("finale." + ending)
		if not host.scenes.play({"id": id}) and not host.scenes.talk(host.story.dialogue(id), host._where({"id": id})):
			push_error("Cannot play " + id)
			continue
		host._filmed()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		await scene(id, stops)
	print("Drew in %.1f s" % ((Time.get_ticks_msec() - began) / 1000.0))
	quit()


func scene(id: String, stops: Array) -> void:
	var cinema = host.cinema
	while host.scenes.playing():
		var shot: int = host.scenes._shot
		var now: Dictionary = host.scenes._shots[shot]
		var film: Dictionary = cinema._scene.shots[shot]
		var long: float = film.time if film.has("time") else film.get("lead", 0.0) + film.says[0][2]
		var times := stops.map(func(k): return k * long)
		if now.get("insert"): times.append((now.insert.from + now.insert.to) * 0.5)
		times.sort()
		for i in times.size():
			while host.scenes.playing() and host.scenes._shot == shot and (cinema._time < times[i] - 0.3 or host.scenes._settling):
				host.scenes.tick(0.05)
				host._subtitles()
				host.hud._process(0.05)
			for k in 7:
				host.present(0.045)
				host.hud._process(0.045)
				game.light()
				await Capture.draw(self)
			if not host.scenes.playing() or host.scenes._shot != shot: break
			var picture := view.get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			var file := "%s_%d_%s_%d.jpg" % [id.replace(".", "_"), shot, now.get("id", "talk"), i]
			picture.save_jpg(OS.get_environment("OUT").path_join(file), 0.86)
			print("Drew ", file, " at %.1f of %.1f s" % [cinema._time, long])
		while host.scenes.playing() and host.scenes._shot == shot:
			host.scenes.tick(0.1)
			host.hud._process(0.1)
