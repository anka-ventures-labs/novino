extends "res://tests/look_place.gd"
# How evenly the pictures come after the eye has jumped across town, as after the title or a scene somewhere else. Mean and worst of each third of a second, in ms.
#   sh tools/mac.sh draw OUT tests/jump_place.gd -- --middle [--most 0]        --most N: so many whole cars near the eye, to see what they cost. --ready: all finer forms of cars are read before.
# --each: every picture after the first jump by itself, and of those above 1.4 times the usual where the time went: our own steps, the frame of the engine, the drawing. --once: only that jump
# --again: the names of the shops are drawn once more after 60 pictures, when nothing else is going on any more

const JUMPS := ["s1-plaza", "vincom-dusk", "lagoon-pier", "s1-plaza"]
const SPAN := 0.333


func run() -> void:
	var views := {}
	for view in JSON.parse_string(FileAccess.get_file_as_string("res://tests/place_views.json")).views: views[view.id] = view
	await stage()
	var fleet = main.parts.life.fleet
	if said("--most"): fleet.most = int(said("--most"))
	if OS.get_cmdline_user_args().has("--ready"):
		var before := Time.get_ticks_msec()
		fleet.prepare()
		print("reading all finer forms of cars took %d ms" % (Time.get_ticks_msec() - before))
	await jumps(views, fleet)
	quit()


## The town, and an eye in it that draws as in the player's window.
func stage() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.keep = null
	main.hud.visible = false
	target = Capture.attach(root)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	target.size = root.size
	target.scaling_3d_mode = root.scaling_3d_mode
	target.scaling_3d_scale = root.scaling_3d_scale
	target.texture_mipmap_bias = root.texture_mipmap_bias
	main.remove_child(main.camera)
	target.add_child(main.camera)
	main.camera.current = true
	# One step here is one picture, as in the game. Else the engine draws the town once more by itself whenever something has changed since.
	RenderingServer.render_loop_enabled = false


func jumps(views: Dictionary, fleet) -> void:
	var each := PackedFloat32Array()
	var parts: Array[Dictionary] = []
	var hung := -1
	for id in JUMPS.slice(0, 1) if OS.get_cmdline_user_args().has("--once") else JUMPS:
		var began := Time.get_ticks_usec()
		main.show_view(views[id])
		print("jump %s took %d ms" % [id, (Time.get_ticks_usec() - began) / 1000])
		var spans := []
		for i in 14 if OS.get_cmdline_user_args().has("--again") else 9:
			var times := PackedFloat32Array()
			var think := 0.0
			var until := Time.get_ticks_usec() + int(SPAN * 1e6)
			while Time.get_ticks_usec() < until:
				var from := Time.get_ticks_usec()
				var before := took.duplicate()
				step()
				var stepped := Time.get_ticks_usec()
				think += stepped - from
				await process_frame
				var framed := Time.get_ticks_usec()
				RenderingServer.force_draw(false)
				var part := {"frame": framed - stepped, "draw": Time.get_ticks_usec() - framed}
				for key in took: part[key] = took[key] - before.get(key, 0)
				parts.append(part)
				times.append((Time.get_ticks_usec() - from) / 1000.0)
				each.append(times[-1])
				if each.size() == 60 and OS.get_cmdline_user_args().has("--again"): again()
				if hung < 0 and main.parts.finish.fronts._solid.get_shader_parameter("anka_front_word_rows"): hung = each.size()
			var sum := 0.0
			for t in times: sum += t
			times.sort()
			spans.append("%.0f/%.0f (%.0f)" % [sum / times.size(), times[-1], think / 1000.0 / times.size()])
		if OS.get_cmdline_user_args().has("--each") and each:
			print("each picture, ms: ", " ".join(Array(each).map(func(t): return "%.0f" % t)))
			print("the names of the shops hung after picture %d" % hung)
			var usual := Array(each)
			usual.sort()
			for i in each.size():
				if each[i] < usual[usual.size() / 2] * 1.4: continue
				var by: Array = parts[i].keys()
				by.sort_custom(func(a, b): return parts[i][a] > parts[i][b])
				print("picture %d, %.0f ms: %s" % [i + 1, each[i], ", ".join(by.slice(0, 4).map(func(key): return "%s %.1f" % [key, parts[i][key] / 1000.0]))])
		each.clear()
		parts.clear()
		var most := took.keys()
		most.sort_custom(func(a, b): return took[a] > took[b])
		print("our steps, ms in all: ", most.slice(0, 6).map(func(key): return "%s %.0f" % [key, took[key] / 1000.0]))
		took.clear()
		print("after %s mean/worst (of it our own steps): %s, %d whole cars, %d wait" % [id, "  ".join(spans), fleet.cars.size(), fleet.waits])


func again() -> void:
	var fronts: Node3D = main.parts.finish.fronts
	var how: Dictionary = main.parts.finish.finish.how.walls
	var faces: Dictionary = fronts.Boards.fonts("res://assets/finish/common/fonts")
	await process_frame
	var boards: SubViewport = fronts.Boards.new()
	fronts.add_child(boards)
	if how.get("sign_tones"): boards.tones = how.sign_tones
	var asked := Engine.get_frames_drawn()
	var picture: Texture2D = await boards.draw(how.signs, faces)
	fronts.tell("anka_front_words", picture)
	boards.queue_free()
	print("the names were drawn again within %d pictures" % (Engine.get_frames_drawn() - asked))


# As main.gd's seen_from(), with a clock beside each part.
var took := {}
func step() -> void:
	var eye: Camera3D = main.camera
	main.rig.toward = -eye.global_basis.z
	clocked("light", main.rig.update_light)
	clocked("town", main.town.follow.bind(eye.global_position))
	for name: String in main.parts:
		if main.parts[name].has_method("step"): clocked(name, main.parts[name].step.bind(1 / 60.0, eye.global_position))
	clocked("rain", main.drops.sync.bind(1 / 60.0, eye.global_position, main.rain, 1.0))


func clocked(name: String, what: Callable) -> void:
	var from := Time.get_ticks_usec()
	what.call()
	took[name] = took.get(name, 0) + Time.get_ticks_usec() - from
