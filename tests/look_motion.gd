extends "res://tests/look_place.gd"
# What MetalFX Temporal drags behind it when the eye moves fast: a ride and quick turns, at 30 pictures a second, as the player's window draws them.
#   sh tools/mac.sh draw OUT tests/look_motion.gd -- --middle [--only ride,turn] [--hour 20] [--thin 0,0.7]
# NAME.0.png to NAME.2.png follow each other in motion. NAME.rest.png is the last of them again, after the eye and the town have stood still for 24 pictures.
# --thin draws each of them again for each width in pixels from which a fence's bars become a pane (roadside/bars.gdshaderinc). 0: always steel, as before.
# --still 1,0.15 does the same for what is left at speed of the pattern by which leaves are cut out (turf.gd, rides()). 1: all of it, as before.
# --row N draws N pictures in a row in place of three, and says in which of them plants were sorted anew.
# --mix with --row 12 turns the list of every plant round before the sixth picture, as the worst that sorting can do. --plants-kept turns steady_plants on.
# Whatever is in the last one of the row and not in the one at rest is a ghost or a smear.

# From a view of place_views.json, near_views.json, day_views.json or far_views.json: how far to turn first, degrees to the left, metres a second straight on, and degrees a second to the left.
const MOVES := {"ride": {"view": "vinschool-gate", "first": 34.0, "go": 12.0, "turn": 0.0}, "turn": {"view": "sapphire-court", "first": 25.0, "go": 0.0, "turn": -120.0},
	"night": {"view": "village-alley", "first": 20.0, "go": 3.0, "turn": -90.0}, "plaza": {"view": "s1-plaza", "first": 20.0, "go": 4.0, "turn": -60.0},
	"leaves": {"view": "leaf-lane-back", "first": 8.0, "go": 1.5, "turn": -20.0}, "lawn": {"view": "lawn-day", "first": 0.0, "go": 4.0, "turn": 0.0}, "lawn_night": {"view": "court-night", "first": 0.0, "go": 4.0, "turn": 0.0},
	# Along fences of thin bars, on foot and riding.
	"garden": {"view": "fence-garden", "first": 0.0, "go": 1.35, "turn": 0.0}, "garden_ride": {"view": "fence-garden", "first": 0.0, "go": 8.0, "turn": 0.0},
	"school": {"view": "fence-school", "first": 0.0, "go": 1.35, "turn": 0.0}, "school_ride": {"view": "fence-school", "first": 0.0, "go": 8.0, "turn": 0.0},
	# Past gates of gardens on the other side of the street, and under trees at the speed of a car.
	"gates": {"view": "gate-row", "first": 0.0, "go": 1.35, "turn": 0.0}, "gates_ride": {"view": "gate-row", "first": 0.0, "go": 8.0, "turn": 0.0}, "trees_ride": {"view": "tree-road", "first": 0.0, "go": 14.0, "turn": 0.0}, "trees_eight": {"view": "tree-road", "first": 0.0, "go": 8.0, "turn": 0.0},
	# Towards walls 60, 150 and 400 m away, and past them (far_views.json).
	"walls": {"view": "tower-150-day", "first": 0.0, "go": 8.0, "turn": 0.0}, "walls_past": {"view": "tower-60-day", "first": 20.0, "go": 8.0, "turn": -10.0},
	"walls_far": {"view": "tower-400-day", "first": 0.0, "go": 8.0, "turn": -6.0}, "walls_row": {"view": "row-150-late", "first": 0.0, "go": 8.0, "turn": 0.0}}
const STEP := 1.0 / 30.0
const MOVING := 14


func run() -> void:
	var out := OS.get_environment("OUT")
	var views := {}
	for list in ["place", "near", "day", "far"]: for view in JSON.parse_string(FileAccess.get_file_as_string("res://tests/%s_views.json" % list)).views: views[view.id] = view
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
	target = Capture.attach(root)
	target.use_occlusion_culling = root.use_occlusion_culling
	target.size = root.size
	target.scaling_3d_mode = root.scaling_3d_mode
	target.scaling_3d_scale = root.scaling_3d_scale
	target.texture_mipmap_bias = root.texture_mipmap_bias
	main.remove_child(main.camera)
	target.add_child(main.camera)
	main.camera.current = true
	var only := said("--only")
	for name: String in MOVES: for thin: String in (said("--thin", said("--still")).split(",") if said("--thin", said("--still")) else PackedStringArray([""])):
		if only and not name in only.split(","): continue
		if said("--still"): main.parts.finish.turf.still = float(thin)
		elif thin: for look: ShaderMaterial in main.parts.finish.finish.bars: look.set_shader_parameter("thinnest", float(thin))
		var shown := name + ("_" + thin if thin else "") + ("_at_" + said("--hour") if said("--hour") else "")
		var move: Dictionary = MOVES[name]
		var view: Dictionary = views[move.view].duplicate()
		if said("--hour"): view.hour = float(said("--hour"))
		main.show_view(view)
		var eye: Camera3D = main.camera
		eye.global_rotation.y += deg_to_rad(move.first)
		await settle()
		var ahead := Vector3(-eye.global_basis.z.x, 0, -eye.global_basis.z.z).normalized()
		var row := int(said("--row", "3"))
		var moving := maxi(MOVING, row + 4)
		var grove = main.parts.finish.finish.grove
		RenderingServer.render_loop_enabled = target.use_occlusion_culling
		for i in moving:
			eye.global_position += ahead * move.go * STEP
			eye.global_rotation.y += deg_to_rad(move.turn) * STEP
			main.seen_from(STEP, eye)
			if OS.get_cmdline_user_args().has("--mix") and i == moving - row + 5: mix(grove)
			if RenderingServer.render_loop_enabled: await process_frame
			else: await Capture.draw(self)
			if i < moving - row: continue
			save(out.path_join("%s.%d.png" % [shown, i - moving + row]))
			if row > 3: print("picture %d, sorting %s, sorted at %s" % [i - moving + row, grove._sorts >= 0, grove._sorted])
		RenderingServer.render_loop_enabled = false
		main.parts.finish.turf.rides(0.0)
		for i in 24:
			await Capture.draw(self)
		save(out.path_join(shown + ".rest.png"))
		print("drew ", shown)
	quit()


func save(path: String) -> void:
	var image := target.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(path)


# The same plants in the opposite order on the card, as the worst that sorting them anew can do.
func mix(grove: Node) -> void:
	for node in grove._lies:
		var rows: PackedFloat32Array = grove._lies[node]
		var back := PackedFloat32Array()
		for i in range(rows.size() / 12 - 1, -1, -1): back.append_array(rows.slice(i * 12, i * 12 + 12))
		if back: node.multimesh.buffer = back
