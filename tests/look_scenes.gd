extends SceneTree
## Draws Neon's cutscenes in the real town, two or three pictures for each shot, as the player sees them with subtitles and all.
##
##   sh tools/mac.sh draw OUT tests/look_scenes.gd -- --play --middle --scenes open_eighteen,act1_start [--at 0.3,0.8]
##
## A talk of the dialogue files is drawn by its id too, for example m6_chi_bat, and one of a mission by its path and place: m10/lobby@technopark_lobby.
##
## To watch a scene move, draw it as a strip, ten small pictures for each second, with everything in the game going on as it does for a player:
##
##   sh tools/mac.sh draw OUT tests/look_scenes.gd --fixed-fps 30 -- --play --middle --strip 10 --scenes act1_start [--shots cctv_slip_insert] [--lang vi] [--close linh]
##   python3 tests/strips.py OUT                     # puts them on sheets, with the time, who speaks and what is said
##
## Beside the pictures lies one .jsonl for each scene, in which tests/watch.gd says who can be seen and what they do.
## The whole game stands in a view of its own, so that no window has to be in front.
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Watch := preload("res://tests/watch.gd")
var game
var host
var view: SubViewport


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var said := func(flag: String, other: String) -> PackedStringArray: return (args[args.find(flag) + 1] if args.has(flag) else other).split(",")
	var began := Time.get_ticks_msec()
	view = Capture.attach(root)
	var strip := int(said.call("--strip", "0")[0])
	view.size = Vector2i(1280, 720)
	if strip:
		# Small pictures with the words as large as they are on a screen.
		var wide := int(said.call("--wide", "640")[0])
		view.size = Vector2i(wide, roundi(wide * 9.0 / 16.0))
		view.size_2d_override = Vector2i(1280, 720)
		view.size_2d_override_stretch = true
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
	# The language is a setting that stays, so a film in Vietnamese would make the next one Vietnamese too.
	host.loc.set_language(said.call("--lang", "en")[0])
	if args.has("--close"): host.story.counters["regard." + said.call("--close", "")[0]] = 3
	var stops: Array = Array(said.call("--at", "0.3,0.8")).map(func(s): return float(s))
	var scenes: PackedStringArray = said.call("--scenes", ",".join(host.scenes.written.keys()))
	for id in scenes:
		for ending in ["broadcast", "pier_clean", "deal"]: host.story.line.facts.erase("finale." + ending)
		var said_there: bool = "@" in id and host.scenes.talk(host.missions.says(id.get_slice("@", 0)), host._where(id.get_slice("@", 1)))
		if not said_there and not host.scenes.play({"id": id}, {"fine": 200000}) and not host.scenes.talk(host.story.dialogue(id), host._where({"id": id}), {}, {}, id):
			push_error("Cannot play " + id)
			continue
		host._filmed()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if strip: await film(id, strip, said.call("--shots", ""))
		else: await scene(id, stops)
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
			var file := "%s_%d_%s_%d.jpg" % [id.get_slice("@", 0).replace(".", "_").replace("/", "_"), shot, now.get("id", "talk"), i]
			picture.save_jpg(OS.get_environment("OUT").path_join(file), 0.86)
			print("Drew ", file, " at %.1f of %.1f s" % [cinema._time, long])
		while host.scenes.playing() and host.scenes._shot == shot:
			host.scenes.tick(0.1)
			host.hud._process(0.1)


# The game itself runs, 30 steps in a second whatever the machine needs for them, and every third is drawn.
func film(id: String, rate: int, only: PackedStringArray) -> void:
	var watch := Watch.new(host)
	var notes := FileAccess.open(OS.get_environment("OUT").path_join(id.get_slice("@", 0).replace(".", "_").replace("/", "_") + ".jsonl"), FileAccess.WRITE)
	game.set_process(true)
	host.set_process(true)
	host.hud.set_process(true)
	@warning_ignore("integer_division")
	var every := maxi(1, 30 / rate)
	var n := 0
	var drawn := 0
	var was := -1
	while host.scenes.playing():
		var wanted: bool = only[0] == "" or only.has(host.scenes._shots[host.scenes._shot].id if host.scenes._shots[host.scenes._shot].has("id") else "")
		if host.scenes._shot != was:
			was = host.scenes._shot
			n = 0
		if wanted and n % every == 0 and not host.scenes._settling:
			await Capture.draw(self)
			if not host.scenes.playing(): break
			var now := watch.now()
			now.file = "%s_%d_%s_%04d.jpg" % [id.get_slice("@", 0).replace(".", "_").replace("/", "_"), host.scenes._shot, now.shot, roundi(now.t * 100.0)]
			var picture := view.get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			picture.save_jpg(OS.get_environment("OUT").path_join(now.file), 0.86)
			notes.store_line(JSON.stringify(now))
			drawn += 1
		else: await process_frame
		n += 1
	notes.close()
	game.set_process(false)
	host.set_process(false)
	host.hud.set_process(false)
	host.story.pending.clear()
	print("Filmed ", id, ": ", drawn, " pictures")
