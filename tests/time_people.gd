extends SceneTree
## What one person of the cast costs, in milliseconds a frame, near and far. A window is needed, because only then does the graphics card work.
##   sh tools/mac.sh draw OUT tests/time_people.gd -- [--plain]
##   NOVINO_PRIVATE=1 sh tools/mac.sh draw OUT tests/time_people.gd -- --private		the private cast, where there is one
## --street measures the eight people of place/strangers.gd in their clothes instead, 4 to 20 m away. --small draws 1280 x 720 without samples, as --cheap does.
## --gathers draws as the window of a Mac does with --middle: 65 of 100 lines and no samples, gathered by MetalFX.
## --plain measures the older stand-ins instead, to compare. Each row draws the empty ground first, then the same people, and prints the difference over
## how many they are: how much longer a whole frame takes, and how much of that the processor needs to give the orders.
## The twenty are twenty different heads, so nothing is saved by equal ones.

const Wardrobe := preload("res://place/wardrobe.gd")
## metres to the middle of the group, how many, metres apart
const ROWS := [["hair close up, 0.5 m", 0.5, 1, 0.0], ["close-up, 1.5 m", 1.5, 1, 0.0], ["scene for three, 2.5 m", 2.5, 3, 0.7], ["fight, sixteen round 6 m", 6.0, 16, 1.5], ["crowd, 15 m", 15.0, 20, 1.6], ["crowd, 40 m", 40.0, 20, 2.4]]
const FRAMES := 40
const Strangers := preload("res://place/strangers.gd")


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var plain := OS.get_cmdline_user_args().has("--plain")
	var wardrobe := Wardrobe.new() if OS.get_cmdline_user_args().has("--private") else Wardrobe.new("")
	wardrobe.stocked = not plain
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var view := SubViewport.new()
	var small := OS.get_cmdline_user_args().has("--small")
	view.size = Vector2i(1280, 720) if small else Vector2i(1920, 1080)
	view.msaa_3d = Viewport.MSAA_DISABLED if small else Viewport.MSAA_4X
	var gathers := OS.get_cmdline_user_args().has("--gathers")
	if gathers:
		view.msaa_3d = Viewport.MSAA_DISABLED
		view.scaling_3d_scale = 0.65
		view.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_TEMPORAL
		RenderingServer.global_shader_parameter_set("novino_turn", 0.5)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.own_world_3d = true
	root.add_child(view)
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
	var world := Node3D.new()
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 120.0
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(200, 200)
	world.add_child(ground)
	var camera := Camera3D.new()
	camera.near = 0.05
	world.add_child(camera)
	var ids: Array = wardrobe.cast.keys()
	# --rows 0,1 only some rows, and no more people than these need. --who my,co_lan who stands nearest.
	var asked := OS.get_cmdline_user_args()
	var rows: Array = Array(asked[asked.find("--rows") + 1].split(",")).map(func(i): return ROWS[int(i)]) if asked.has("--rows") else ROWS
	if asked.has("--who"): ids = Array(asked[asked.find("--who") + 1].split(",")) + ids.filter(func(id): return not asked[asked.find("--who") + 1].split(",").has(id))
	if asked.has("--rows"): ids = ids.slice(0, rows.map(func(row): return row[2]).max())
	var street := OS.get_cmdline_user_args().has("--street")
	if street: ids = range(8).map(func(i): return Strangers.LIKE["summer_%d" % (i + 1)][0])
	var people: Array[Node3D] = []
	# The picture, its four samples and the shadow need room of their own, which is there only after a few frames.
	for i in 8: await process_frame
	var before := _held()
	var began := Time.get_ticks_usec()
	for id: String in ids:
		var clothes: Array = Strangers.CLOTHES["summer_%d" % (people.size() % 8 + 1)]
		var who: Node3D = wardrobe.dress(id, {"outfit": clothes[0]} if street else {})
		world.add_child(who)
		people.append(who)
	print("dressed in %.0f ms, the longest wait is the first time a file is read" % ((Time.get_ticks_usec() - began) / 1000.0))
	began = Time.get_ticks_usec()
	for id: String in ids: wardrobe.dress(id).free()
	print("and once their files are in memory in %.1f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	for i in 3: await process_frame
	var full := _held()
	print("they hold %.0f MB on the graphics card: pictures %.0f, shapes %.0f. And %.0f MB of ordinary memory" % [full[0] - before[0], full[1] - before[1], full[2] - before[2], full[3] - before[3]])
	print("%d of them are performers of the private studio" % people.filter(func(p): return p.source == "studio").size())
	print("%s, %s, sun with shadow" % ["stand-ins" if plain else "cast", "1280 x 720" if small else "1920 x 1080, MetalFX" if gathers else "1920 x 1080, 4x MSAA"])
	for row in rows if not street else [["the street, 4 to 20 m", 4.0, 8, 0.0]]:
		var wide := ceili(sqrt(float(row[2])))
		camera.fov = 32.0 if row[2] < 4 else 55.0
		camera.look_at_from_position(Vector3(0, 1.6 if row[2] < 4 else 2.2, row[1] if row[1] > 1.0 else row[1] + 0.1), Vector3(0, 1.6 if row[1] < 1.0 else 1.45 if row[2] < 4 else 1.0, 0))
		for i in people.size():
			people[i].visible = false
			people[i].position = Vector3((i % 2 - 0.5) * (1.2 + i * 0.5), 0, -i * 2.2) if street else Vector3((i % wide - (wide - 1) / 2.0) * row[3], 0, -(i / wide - (wide - 1) / 2.0) * row[3])
		# In turns, so that somebody else's work on this Mac falls on both alike.
		var without: Array[float] = []
		var with: Array[float] = []
		var orders := [[], []]
		var faces := 0
		var calls := 0
		for turn in 4:
			for shown in [false, true]:
				for i in people.size(): people[i].visible = shown and i < row[2]
				for i in 6 + FRAMES / 4:
					# Bones move in play, so skins are worked out anew in every frame.
					if shown:
						for k in row[2]:
							var rig: Skeleton3D = people[k].skeleton
							rig.set_bone_pose_rotation(rig.find_bone("Spine"), Quaternion(Vector3.UP, 0.05 * sin(i + k)))
					# Metal has no clock of its own to read, and a window waits for the screen. So a frame is drawn without being shown, and reading
					# it back waits until the card is done: orders and drawing together.
					var start := Time.get_ticks_usec()
					RenderingServer.force_draw(false, 1.0 / 60.0)
					view.get_texture().get_image()
					var gpu := (Time.get_ticks_usec() - start) / 1000.0
					if i % 8 == 0: await process_frame
					if i < 6: continue
					(with if shown else without).append(gpu)
					orders[int(shown)].append(RenderingServer.viewport_get_measured_render_time_cpu(view.get_viewport_rid()))
				if shown:
					faces = RenderingServer.viewport_get_render_info(view.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
					calls = RenderingServer.viewport_get_render_info(view.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var empty := _middle(without)
		var cost := _middle(with) - empty
		var order := _middle(orders[1]) - _middle(orders[0])
		print("  %-26s %2d people  %.1f ms empty  whole frame +%.2f ms, %.3f each  of it orders %.2f ms, %.3f each  %dk faces, %d calls" % [row[0], row[2], empty, cost, cost / row[2], order, order / row[2], faces / 1000, calls])
	print("TIME PEOPLE OK")
	Wardrobe.forget()
	quit()


# The lower quarter rather than the mean: what it costs when nobody else is using the machine.
func _middle(all: Array) -> float:
	all.sort()
	return all[all.size() / 4]


## Megabytes in use: the graphics card, its pictures, its shapes, and ordinary memory (nought in a release build).
func _held() -> Array:
	return [RenderingServer.RENDERING_INFO_VIDEO_MEM_USED, RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED, RenderingServer.RENDERING_INFO_BUFFER_MEM_USED].map(
		func(what: int) -> float: return RenderingServer.get_rendering_info(what) / 1048576.0) + [OS.get_static_memory_usage() / 1048576.0]
