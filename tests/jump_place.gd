extends "res://tests/look_place.gd"
# How evenly the pictures come after the eye has jumped across town, as after the title or a scene somewhere else. Mean and worst of each third of a second, in ms.
#   sh tools/mac.sh draw OUT tests/jump_place.gd -- --middle [--most 0]        --most N: so many whole cars near the eye, to see what they cost. --ready: all finer forms of cars are read before

const JUMPS := ["s1-plaza", "vincom-dusk", "lagoon-pier", "s1-plaza"]
const SPAN := 0.333


func run() -> void:
	var views := {}
	for view in JSON.parse_string(FileAccess.get_file_as_string("res://tests/place_views.json")).views: views[view.id] = view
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
	var fleet = main.parts.life.fleet
	if said("--most"): fleet.most = int(said("--most"))
	if OS.get_cmdline_user_args().has("--ready"):
		var before := Time.get_ticks_msec()
		fleet.prepare()
		print("reading all finer forms of cars took %d ms" % (Time.get_ticks_msec() - before))
	for id in JUMPS:
		var began := Time.get_ticks_usec()
		main.show_view(views[id])
		print("jump %s took %d ms" % [id, (Time.get_ticks_usec() - began) / 1000])
		var spans := []
		for i in 9:
			var times := PackedFloat32Array()
			var think := 0.0
			var until := Time.get_ticks_usec() + int(SPAN * 1e6)
			while Time.get_ticks_usec() < until:
				var from := Time.get_ticks_usec()
				step()
				think += Time.get_ticks_usec() - from
				await process_frame
				RenderingServer.force_draw(false)
				times.append((Time.get_ticks_usec() - from) / 1000.0)
			var sum := 0.0
			for t in times: sum += t
			times.sort()
			spans.append("%.0f/%.0f (%.0f)" % [sum / times.size(), times[-1], think / 1000.0 / times.size()])
		var most := took.keys()
		most.sort_custom(func(a, b): return took[a] > took[b])
		print("our steps, ms in all: ", most.slice(0, 6).map(func(key): return "%s %.0f" % [key, took[key] / 1000.0]))
		took.clear()
		print("after %s mean/worst (of it our own steps): %s, %d whole cars, %d wait" % [id, "  ".join(spans), fleet.cars.size(), fleet.waits])
	quit()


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
