extends SceneTree
# Pictures and frame times of the place, always from the cameras of place_views.json.
#   sh tools/mac.sh draw OUT tests/look_place.gd -- --only s1-plaza,lagoon-pier        --size 1600x900 is usual, --views res://tests/x.json another list
#   sh tools/mac.sh draw OUT tests/look_place.gd -- --pace --middle                    frame times at the views marked `play`, as the game draws them in a window of this size
#   ... --played                           pictures as the player's window shows them: its size, its lines, made larger as there
#   ... --dressed                          things before the shops as the town was dressed, without place/shopfronts.gd
#   ... --set NAME=VALUE,NAME=X:Y          a number of the Environment, or `profile.NAME` of the light rig, tried without changing a file.
#                                          `look.KEY` puts a value, or three as X:Y:Z, into every row of data/look.json,
#                                          `moon.X` and `mirror.X` set those two, `view.X` the viewport. With a slash
#                                          between them several are drawn after one another, VIEW@1.png and so on

# A car draws its mirrors at once when the eye jumps into it, and here never again. After a view at night they still show the dark, so draw a car view after one by
# day. In play they are drawn anew all the time.

const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Pace := preload("res://addons/anka_world/lab/pace.gd")
var main: Node
var target: SubViewport
var tried := {}
var held := {}


func _initialize() -> void: run.call_deferred()


func said(name: String, usual := "") -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(name)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else usual


func run() -> void:
	var out := OS.get_environment("OUT")
	var began := Time.get_ticks_msec()
	var views: Array = JSON.parse_string(FileAccess.get_file_as_string(said("--views", "res://tests/place_views.json"))).views
	var only := said("--only")
	if only: views = views.filter(func(v): return v.id in only.split(","))
	var sets := Array(said("--set").split("/"))
	if OS.get_cmdline_user_args().has("--dressed"): load("res://place/shopfronts.gd").idle = true
	main = load("res://main.tscn").instantiate()
	# Not the game that somebody has saved on this machine: it would open with their car, place and hour.
	main.saves = "user://test-nobody"
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.keep = null
	main.hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("open after %.1f s" % ((Time.get_ticks_msec() - began) / 1000.0))
	target = Capture.attach(root)
	target.use_occlusion_culling = root.use_occlusion_culling
	var size := said("--size", "1600x900")
	target.size = Vector2i(int(size.get_slice("x", 0)), int(size.get_slice("x", 1)))
	# A picture has every line of its own. The window of a dense screen draws one in two and makes it larger, which is what --pace times.
	target.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	target.scaling_3d_scale = 1.0
	main.remove_child(main.camera)
	target.add_child(main.camera)
	main.camera.current = true
	var pace := OS.get_cmdline_user_args().has("--pace")
	if pace:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		views = views.filter(func(v): return v.has("play"))
	if pace or OS.get_cmdline_user_args().has("--played"):
		# As the window that the player gets: main.lines() and Panel_.fit() say how much of it is really drawn.
		target.size = root.size
		target.scaling_3d_mode = root.scaling_3d_mode
		target.scaling_3d_scale = root.scaling_3d_scale
		target.texture_mipmap_bias = root.texture_mipmap_bias
		print("window %s drawn at %.2f, way %d" % [root.size, root.scaling_3d_scale, root.scaling_3d_mode])
	var fronts = main.parts.finish.fronts
	for i in 300:
		if not fronts.has_method("named") or fronts.named(): break
		# The names are made only while pictures are drawn, and behind a locked screen none is unless somebody asks for it.
		await Capture.draw(self)
	var rows := []
	for view in views:
		for i in sets.size(): rows.append([view, sets[i], view.id + ("@%d" % i if sets.size() > 1 else "")])
	for row in rows:
		var view: Dictionary = row[0]
		try_on(row[1])
		main.show_view(view)
		for i in 14:
			# The light of the sky comes round over some frames. That needs no town, which takes long to draw.
			for node: Node3D in [main.town] + main.parts.values(): node.visible = i > 8 or view.has("car")
			again()
			main.drops.sync(1 / 60.0, main.camera.global_position, main.rain, maxf(main.rig.day, 0.5))
			await Capture.draw(self)
		var mirror = main.parts.finish.finish.mirror
		for i in 30:
			if mirror == null or mirror.whole(): break
			await Capture.draw(self)
		# As played there are cars and people too. Those near the eye come as light copies and are made whole one after the other.
		if OS.get_cmdline_user_args().has("--played") or (pace and target.use_occlusion_culling):
			await settle()
			# On a busy machine the bodies of cars are read later than that.
			for i in 900:
				if main.parts.life.fleet.waits == 0: break
				main.seen_from(1 / 60.0, main.camera)
				if i % 3 == 0: await Capture.draw(self)
				else: await process_frame
			if main.parts.life.fleet.waits: print("cars near the eye may still be light copies")
		if pace:
			var eye: Transform3D = main.camera.global_transform
			var t: Dictionary = await Pace.measure(self, func():
				main._sky += 1 / 60.0
				if main._sky > 0.25:
					main._sky = 0.0
					main.light()
				main.seen_from(1 / 60.0, main.camera), 90, 10)
			print("pace %s frame mean %.1f median %.1f p95 %.1f worst %.1f ms, %d draws" % [row[2], t.mean, t.median, t.p95, t.worst, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			main.camera.global_transform = eye
			continue
		# `--walk N`: so many frames of a walk of 3 m/s to the right before the picture, for what an upscaler or a light drags behind it. `--still N` waits instead.
		for i in int(said("--walk", "0")):
			main.camera.global_position += main.camera.global_basis.x * 0.05
			main.seen_from(1 / 60.0, main.camera)
			await Capture.draw(self)
		for i in int(said("--still", "0")): await Capture.draw(self)
		var image := target.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.save_png(out.path_join(row[2] + ".png"))
		var under = main.parts.ground.mirror
		if OS.get_cmdline_user_args().has("--mirror") and under:
			print("light mirror %s for %d, eye %s" % [under.viewport_size(), int(under.active()), under._eye.global_transform])
			var below: Image = under.texture().get_image()
			below.convert(Image.FORMAT_RGB8)
			below.linear_to_srgb()
			below.save_png(out.path_join(row[2] + ".mirror.png"))
		var rig = main.rig
		var env: Environment = rig.environment
		print("light %s sun %.1f day %.2f gain %.2f direct %s sky %s exposure %.2f fill %.2f x %s share %.2f" % [row[2], rad_to_deg(asin(rig.sun_direction.y)), rig.day, rig.gain, few(rig.sun_light()), few(rig.sky_light()), env.tonemap_exposure, env.ambient_light_energy, env.ambient_light_color, env.ambient_light_sky_contribution])
		print("drew %s at %.1f s" % [row[2], (Time.get_ticks_msec() - began) / 1000.0])
	quit()


# Forced draws do not advance Godot's frame counter. A newly hidden object stays visible for nine counted frames.
func settle() -> void:
	RenderingServer.render_loop_enabled = target.use_occlusion_culling
	for i in 90:
		main.seen_from(1 / 60.0, main.camera)
		if i % 3 == 0:
			if RenderingServer.render_loop_enabled: await process_frame
			else: await Capture.draw(self)
	RenderingServer.render_loop_enabled = false


static func few(v: Vector3) -> String: return "(%.3f %.3f %.3f)" % [v.x, v.y, v.z]


# Gives back what the last trial changed, and takes up the next.
func try_on(what: String) -> void:
	for key: String in held: if held[key] != null: put(key, held[key])
	held = {}
	tried = {}
	for pair in what.split(",", false):
		var key := pair.get_slice("=", 0)
		held[key] = null if key.begins_with("global.") else main.rig.profile.grade.duplicate(true) if key.begins_with("look.") else main.rig.profile[key.trim_prefix("profile.")] if key.begins_with("profile.") else part_of(key).get(key.get_slice(".", 1)) if key.contains(".") else main.rig.environment.get(key)
		var text := pair.get_slice("=", 1)
		var parts := Array(text.split(":")).map(func(t): return float(t))
		tried[key] = parts if key.begins_with("look.") and parts.size() == 3 else Vector2(parts[0], parts[1]) if parts.size() == 2 else str_to_var(text)


func put(key: String, value: Variant) -> void:
	if key.begins_with("global."): RenderingServer.global_shader_parameter_set(key.trim_prefix("global."), value)
	elif key.begins_with("look."):
		if value is Array and value[0] is Dictionary: main.rig.profile.grade = value
		else: for hour in main.rig.profile.grade: hour[key.trim_prefix("look.")] = value
	elif key.begins_with("profile."): main.rig.profile[key.trim_prefix("profile.")] = value
	elif key.contains("."): part_of(key).set(key.get_slice(".", 1), value)
	else: main.rig.environment.set(key, value)


func part_of(key: String) -> Object:
	return main.rig.moon if key.begins_with("moon.") else main.parts.finish.shade if key.begins_with("shade.") else main.parts.garage if key.begins_with("garage.") else target if key.begins_with("view.") else main.parts.ground.mirror


func again() -> void:
	main.light()
	for key: String in tried: put(key, tried[key])
