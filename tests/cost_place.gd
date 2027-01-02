extends SceneTree
# What a frame of one place costs, and which part of it. Everything is timed in one run and in turns, since the machine is never quiet: each round draws the
# usual picture and every switch once, in another order each time, and what counts is the median frame of a turn and then the median of the rounds.
#   sh tools/mac.sh draw OUT tests/cost_place.gd -- --view s1-plaza --list                          what there is before the camera, by group
#   sh tools/mac.sh draw OUT tests/cost_place.gd -- --view s1-plaza --off "sun shade,grove,fronts"  each of these left out by itself. A + between two leaves out both
#   A name of two words is written with an underscore: every_cell
#   ... --script                             what the parts' own work takes
#   ... --views res://tests/near_views.json  another list of cameras
#   ... --off "pass_seven,nothing_too"       what picture pass seven costs: its light under roofs, spray, tufts and near leaves, in turns with the picture without them
#   ... --off "old_fences,roof_shade,old_green,nothing_too"   the same for picture pass eight
#   ... --off "pass_ten,nothing_too"         what picture pass ten costs: relief on walls, dressed windows, blades on the ground
#   ... --off "no_bunches,nothing_too"       what light and dark bunches in crowns cost (picture pass twelve), for the leaves to 75 m
#   ... --off "bare_far,nothing_too"         what people have on far walls costs: far strips with the program without it (fronts.lived)
#   ... --off "crowd_talks,nothing_too"     what moving mouths and heads of the crowd cost (place/chatter.gd), against the engine's own program: below 0 is what is paid
#   ... --settle 15                          first draws so many seconds untimed: programs and people are made ready in the first ones
#   ... --turn /tmp/x --me old --other new   two programs at the same time, each in its own lane, which take the rounds in turns: a shared machine that gets warm or busy does it to both.
#                                             Write "old" into /tmp/x before the start. Useless while the screen of that Mac is locked: pictures come in steps of 33 ms then
#   ... --tight                              draws all pictures of a turn one right after the other, and asks for no screen: it works while the screen of that Mac is locked. What scripts take
#                                             is not in it, for the town stands still meanwhile, so it is for what the graphics card does
#   ... --alone walls                        everything but this group is left out, so that what it costs is not lost in the noise of the rest
#   ... --off "walls:old,ground:old"         the same walls or ground with the programs in tests/programs/old, which are laid there by hand: cell.gdshader, shell.gdshader and front.gdshaderinc of
#                                             another engine, or turf.gd. Two programs within one run, which is surer than two runs. What a place puts into the engine's text goes into them as well
#   ... --off "walls:old,walls:new"          with the programs before and after in two folders: the running walls have a program each for plain wall and rooms, which these do without, so
#                                             only the two against each other say what a change costs
#   ... --rounds 6 --frames 12 --middle       A switch is one of those in switches() below, or a part of the name of groups that --list prints,
#                                             or `shade:` before such a name, which keeps the things and takes away only their shadows

const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Pace := preload("res://addons/anka_world/lab/pace.gd")
var main: Node
var target: SubViewport
var groups := {}
var stepped := 0
var idle := false
var _plain: Shader
var _ground: Shader
var _even := {}
var _leafy := []
var _fences := []
var _was := {}
var _programs := {}


func _initialize() -> void: run.call_deferred()


func said(name: String, usual := "") -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(name)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else usual


func run() -> void:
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
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	target.size = root.size
	target.scaling_3d_mode = root.scaling_3d_mode
	# With `--lines 1` a place has four times the points of `--middle`: what a shader costs a point shows four times as strong, and the noise does not.
	target.scaling_3d_scale = float(said("--lines", str(root.scaling_3d_scale)))
	target.texture_mipmap_bias = root.texture_mipmap_bias
	main.remove_child(main.camera)
	target.add_child(main.camera)
	main.camera.current = true
	RenderingServer.viewport_set_measure_render_time(target.get_viewport_rid(), true)
	if said("--settle"):
		main.show_view(JSON.parse_string(FileAccess.get_file_as_string(said("--views", "res://tests/place_views.json"))).views.filter(func(v): return v.id == said("--view", "s1-plaza").get_slice(",", 0))[0])
		var until := Time.get_ticks_msec() + int(float(said("--settle")) * 1000)
		while Time.get_ticks_msec() < until:
			step()
			await Capture.draw(self)
	var views: Array = JSON.parse_string(FileAccess.get_file_as_string(said("--views", "res://tests/place_views.json"))).views
	for id in said("--view", "s1-plaza").split(","):
		var view: Dictionary = views.filter(func(v): return v.id == id)[0]
		if said("--hour"): view.hour = float(said("--hour"))
		main.show_view(view)
		# Only regular frames advance Godot's nine-frame wait before hiding an occluded object.
		RenderingServer.render_loop_enabled = target.use_occlusion_culling
		for i in 30:
			# Grass, litter and plants come round the eye over some frames.
			step()
			if RenderingServer.render_loop_enabled: await process_frame
			else: await Capture.draw(self)
		RenderingServer.render_loop_enabled = false
		group()
		print("cost %s, window %s drawn at %.2f" % [id, root.size, target.scaling_3d_scale])
		if OS.get_cmdline_user_args().has("--list"): await listed()
		if OS.get_cmdline_user_args().has("--script"): await scripts()
		var others := func(): pass
		if said("--alone") and not groups.keys().any(func(key): return key.contains(said("--alone"))):
			push_error("Nothing is called " + said("--alone"))
			quit(1)
			return
		if said("--alone"): others = without(groups.keys().filter(func(key): return not key.contains(said("--alone"))).reduce(func(sum, key): return sum + groups[key], []))
		if said("--off"): await turns(said("--off").replace("_", " ").split(","))
		others.call()
	if said("--turn"): hand(said("--other") + " alone")
	quit()


# Waits until the other program has had its round, and draws nothing meanwhile. Whoever is left alone goes on.
func my_turn() -> void:
	if not said("--turn"): return
	for i in 6000:
		if FileAccess.get_file_as_string(said("--turn")).begins_with(said("--me")): return
		OS.delay_msec(20)
	push_error("The other program never gave the turn back.")


func hand(to: String) -> void:
	if not said("--turn") or FileAccess.get_file_as_string(said("--turn")).ends_with("alone"): return
	var file := FileAccess.open(said("--turn"), FileAccess.WRITE)
	file.store_string(to)


# The name of a group: the scripts over a thing, and its own name if somebody gave it one.
func group() -> void:
	groups = {}
	for node: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false) + target.find_children("*", "GeometryInstance3D", true, false):
		var words := PackedStringArray()
		var up: Node = node
		while up and up != main:
			var name := str(up.name)
			if up.get_script() and up.get_script().resource_path: words.append(up.get_script().resource_path.get_file().get_basename())
			elif up == node and not name.begins_with("@"): words.append(name.rstrip("0123456789"))
			up = up.get_parent()
		words.reverse()
		var key := "/".join(words)
		if not groups.has(key): groups[key] = []
		groups[key].append(node)


func info(kind: int) -> Array:
	var id := target.get_viewport_rid()
	return [RenderingServer.viewport_get_render_info(id, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(id, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]


func counts() -> Array: return info(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE) + info(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW)


# Each group taken away in turn, and what the picture and its shadows are short of then: draws and triangles.
func listed() -> void:
	for i in 3: await Capture.draw(self)
	var all := counts()
	print("list all: seen %d draws %d triangles, shade %d draws %d triangles" % all)
	var rows := []
	for key in groups:
		var back := without(groups[key])
		for i in 2: await Capture.draw(self)
		var now := counts()
		back.call()
		var short := [all[0] - now[0], all[1] - now[1], all[2] - now[2], all[3] - now[3], key, groups[key].size()]
		if short[0] or short[2]: rows.append(short)
	rows.sort_custom(func(a, b): return a[1] + a[3] > b[1] + b[3])
	for row in rows: print("list %5d draws %8d tri | shade %5d draws %8d tri | %s (%d)" % row)


# A thing on no layer is seen by no camera and throws nothing. Its own script may go on showing and hiding it.
func without(nodes: Array) -> Callable:
	var was := nodes.map(func(n): return n.layers)
	for n in nodes: n.layers = 0
	return func(): for i in nodes.size(): if is_instance_valid(nodes[i]): nodes[i].layers = was[i]


func unshaded(nodes: Array) -> Callable:
	var only := nodes.filter(func(n): return n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	var both := nodes.filter(func(n): return n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	var back := without(only)
	for n in both: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return func():
		back.call()
		for n in both: if is_instance_valid(n): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


# What each part's own work takes in a frame, the middle of 60, in milliseconds.
func scripts() -> void:
	var finish = main.parts.finish.finish
	var parts := {"first of all": main.rig.update_light, "light": main.light, "light again": main.light, "rig": main.rig.update_light, "town": func(): main.town.follow(main.camera.global_position), "drops": func(): main.drops.sync(1 / 60.0, main.camera.global_position, main.rain, main.rig.day)}
	for name in main.parts: if main.parts[name].has_method("step"): parts[name] = main.parts[name].step.bind(1 / 60.0, main.camera.global_position)
	for name in ["fronts", "grove", "near", "lamps", "foot", "lawn"]:
		var part = finish.get(name)
		parts["finish " + name] = (part.follow if part.has_method("follow") else part.update).bind(main.camera.global_position)
	var life = main.parts.life
	var eye: Vector3 = main.camera.global_position
	parts["life visitors"] = life.visitors.step.bind(1 / 60.0, eye)
	parts["life fleet"] = life.fleet.show_at.bind(1 / 60.0, main.camera, {"daylight": main.rig.day, "rain": main.rain})
	parts["life crowd"] = func(): life.crowd.show_people(eye, life.strollers.people + life.fleet.riders + life._guests)
	parts["life seated"] = life._seated.bind(1 / 60.0, eye)
	parts["light sky"] = main.rig.update_sky
	for name in main.parts: if main.parts[name].has_method("lit"): parts["light " + name] = main.parts[name].lit.bind(main.rig.sun_direction.y)
	parts["light grove"] = finish.grove.light.bind(Vector3.ONE)
	parts["light fronts"] = finish.fronts.light.bind(Vector3.ONE, main.rig.sun_direction, 0.1, 0.0)
	# Chosen anew only when the eye has turned by five degrees or gone a step and a half.
	if finish.fronts.has_method("_gather"): parts["walls chosen anew"] = finish.fronts._gather
	var took := {}
	for name in parts: took[name] = []
	for i in 60:
		for name in parts:
			var began := Time.get_ticks_usec()
			parts[name].call()
			took[name].append((Time.get_ticks_usec() - began) / 1000.0)
		await Capture.draw(self)
	for name in parts:
		took[name].sort()
		print("script %-16s %6.2f ms, worst %6.2f" % [name, took[name][30], took[name][59]])


# As the engine draws them, without shops.gd or turf.gd.
func engine_shops() -> Callable:
	var fronts = main.parts.finish.fronts
	var back := []
	for pair in [[fronts._solid, "cell"], [fronts._shell, "shell"]] + ([[fronts._panes, "cell"], [fronts._blind, "shell"]] if fronts.get("apart") else []): back.append(put(pair[0], "shader", load("res://addons/anka_world/fronts/%s.gdshader" % pair[1])))
	return func(): for one in back: one.call()


# Walls without the fields of bleached and damp paint that shops.gd adds.
func even_walls() -> Callable:
	var fronts = main.parts.finish.fronts
	var back := []
	for mat: ShaderMaterial in fronts.materials().filter(func(one): return one != fronts.get("_flat")):
		if not _even.has(mat):
			var code: String = mat.shader.code
			var from := code.find("	float on = world.x")
			_even[mat] = Shader.new()
			_even[mat].code = code.erase(from, code.find("	float joint = anka_wall_line", from) - from)
		back.append(put(mat, "shader", _even[mat]))
	return func(): for one in back: one.call()


# Near leaves as they were before picture pass seven.
func flat_leaves() -> Callable: return leaves("near leaves", ["NIGHT", "HEDGES", "CLOSE"], [])


# The leaves without some of what turf.gd puts into them. `back` are taken out, the last one first, and `again` go in anew.
func leaves(name: String, back: Array, again: Array) -> Callable:
	var turf = main.parts.finish.turf
	var now: Shader = turf._leaves[0]
	if not _was.has(name):
		var code: String = now.code
		var lists: Dictionary = turf.get_script().get_script_constant_map()
		for list in back:
			var pairs: Array = lists[list]
			for i in range(pairs.size() - 1, -1, -1):
				if not code.contains(pairs[i][1]): push_error("The leaves have changed.")
				code = code.replace(pairs[i][1], pairs[i][0])
		for list in again: for pair in lists[list]: code = code.replace(pair[0], pair[1])
		_was[name] = Shader.new()
		_was[name].code = code.replace("#include \"../", "#include \"res://addons/anka_world/").replace("#include \"sway", "#include \"res://addons/anka_world/planting/sway")
	if _leafy.is_empty():
		var found := {}
		for node: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
			var mesh: Mesh = node.mesh if node is MeshInstance3D else node.multimesh.mesh if node is MultiMeshInstance3D and node.multimesh else null
			var worn := [node.material_override]
			if mesh: for i in mesh.get_surface_count(): worn.append(mesh.surface_get_material(i))
			for mat in worn: if mat is ShaderMaterial and mat.shader == now: found[mat] = true
		_leafy = found.keys()
		print("leaves of %d materials" % _leafy.size())
	var backs := _leafy.map(func(mat): return put(mat, "shader", _was[name]))
	return func(): for one in backs: one.call()


func gone(node: Node3D) -> Callable: return without(node.find_children("*", "GeometryInstance3D", true, false) + ([node] if node is GeometryInstance3D else [])) if node else func(): pass


# Lights under roofs, which come and go by the hour: their reach is what a frame pays for.
func no_porch() -> Callable:
	var lamps: Array = main.parts.landmarks.porch.get_children().filter(func(n): return n is Light3D and n.visible)
	for n in lamps: n.visible = false
	return func(): for n in lamps: n.visible = true


# Some of them: `glass` before windows, `back` what paving throws back, `pools` those under a roof.
func porch_part(what: String) -> Callable:
	var lamps: Array = main.parts.landmarks.porch.get_children().filter(func(n): return n is Light3D and n.visible and ("glass" if n.get_meta("shop") else "back" if n.global_position.y < 0.0 else "pools") == what)
	for n in lamps: n.visible = false
	return func(): for n in lamps: n.visible = true


# A round roof as before picture pass eight: four pools and no light in its middle or from the street.
func roof_shade() -> Callable:
	var lamps: Array = main.parts.landmarks.porch.get_children().filter(func(n): return n is Light3D and n.visible)
	var pools := lamps.filter(func(n): return is_equal_approx(n.spot_angle, 56.0))
	var gone := lamps.filter(func(n): return n.shadow_enabled or n.has_meta("facing"))
	var midst: Array = lamps.filter(func(n): return n.shadow_enabled)
	var more := []
	for n in gone: n.visible = false
	for n in pools:
		n.light_energy *= 2.0
		var other: Light3D = n.duplicate()
		n.get_parent().add_child(other)
		var off: Vector3 = n.position - midst[0].position
		other.position += Vector3(off.z, 0, -off.x) - Vector3(off.x, 0, off.z)
		more.append(other)
	return func():
		for n in gone: n.visible = true
		for n in pools: n.light_energy *= 0.5
		for n in more: n.free()


# The parts of that light one by one: its shadows, the light before the roof, and the pools.
func roof_part(which: String) -> Callable:
	var lamps: Array = main.parts.landmarks.porch.get_children().filter(func(n): return n is Light3D and n.visible)
	if which == "shadows":
		lamps = lamps.filter(func(n): return n.shadow_enabled)
		for n in lamps: n.shadow_enabled = false
		return func(): for n in lamps: n.shadow_enabled = true
	if which == "facing": lamps = lamps.filter(func(n): return n.has_meta("facing"))
	else:
		lamps = lamps.filter(func(n): return is_equal_approx(n.spot_angle, 56.0))
	for n in lamps: n.visible = false
	return func(): for n in lamps: n.visible = true


# Real lights of street lamps: `ours` those that data/novino/story_places.json sets near the eye, `all`, or what shines under the water of a basin.
func street_lamps(which: String) -> Callable:
	var away: Array = main.parts.furniture.lamps._lights.filter(func(n): return n.visible)
	if which == "basin": away = main.parts.landmarks.porch.get_children().filter(func(n): return n is Light3D and n.visible and n.has_meta("night") and not n.has_meta("facing"))
	if which == "ours":
		var feet := []
		for rows in load("res://place/named.gd").lamps().values():
			for row in rows: feet.append(Vector2(row[0], row[2]))
		away = away.filter(func(n): return feet.any(func(at): return at.distance_to(Vector2(n.position.x, n.position.z)) < 4.0))
	for n in away: n.visible = false
	return func(): for n in away: n.visible = true


# The leaves of hedges as before picture pass eight.
func old_green() -> Callable: return leaves("old green", ["NIGHT", "HEDGES"], ["NIGHT"])


func pass_seven() -> Callable:
	var backs := [flat_leaves(), no_porch(), gone(main.parts.ground.spray), gone(main.parts.finish.tufts)]
	return func(): for back in backs: back.call()


# The engine's own crowd behind the panes of cafés and the like, in place of our guests with faces.
func coarse_guests() -> Callable:
	var fronts = main.parts.finish.fronts
	var kinds: int = fronts._roomy.size()
	fronts.tell("anka_front_guests_kinds", 0)
	return func(): fronts.tell("anka_front_guests_kinds", kinds)


# Fences as they were before picture pass eight: wall, rails and bars of a bay in one mesh at any distance.
func old_fences() -> Callable:
	var finish = main.parts.finish.finish
	if _fences.is_empty():
		var Grounds := preload("res://addons/anka_world/roadside/grounds.gd")
		var now: Array = finish.get_children().filter(func(n): return n is MultiMeshInstance3D and n.material_override in finish.bars)
		var long: float = finish.how.grounds.get("bay", 3.0)
		var far: float = 420.0 * (0.5 if finish.cheap else 0.75 if finish.middle else 1.0)
		for kind: String in finish._things:
			if not kind.begins_with("edge "): continue
			var said_: Dictionary = finish.how.grounds.get("looks", {}).get(kind.trim_prefix("edge "), {})
			# The wall alone is there already: what hides it is found by its mesh.
			var many: int = finish.get_child_count()
			preload("res://addons/anka_world/roadside/spread.gd").lay(finish, Grounds.bay(said_, long), finish.poses(kind), finish.ware, far, true, [], "old fence")
			var alone := Grounds.bay(said_, long, false).get_aabb()
			for n in finish.get_children().slice(0, many): if n is MultiMeshInstance3D and n.multimesh.mesh.get_aabb().is_equal_approx(alone) and n.material_override == finish.ware and not n in now: now.append(n)
			_fences.append_array(finish.get_children().slice(many))
		_fences = [now, _fences]
		for n in _fences[1]: n.layers = 0
		print("fences: %d nodes now, %d before" % [_fences[0].size(), _fences[1].size()])
	var back := without(_fences[0])
	for n in _fences[1]: n.layers = 1
	return func():
		back.call()
		for n in _fences[1]: n.layers = 0


func engine_ground() -> Callable:
	if _ground == null:
		_ground = Shader.new()
		_ground.code = FileAccess.get_file_as_string("res://addons/anka_world/paving/laid.gdshader").replace("#include \"../", "#include \"res://addons/anka_world/").replace("#include \"wear", "#include \"res://addons/anka_world/paving/wear")
	var back := []
	for mat in main.parts.finish.finish.paving.materials(): back.append(put(mat, "shader", _ground))
	return func(): for one in back: one.call()


func put(object: Object, key: String, value: Variant) -> Callable:
	var was = object.get(key)
	object.set(key, value)
	return func(): object.set(key, was)


# Takes something away and returns what gives it back.
func switches() -> Dictionary:
	var env: Environment = main.rig.environment
	return {
		"nothing": func(): return func(): pass,
		"nothing too": func(): return func(): pass,        # what this one saves is noise
		"all things": func(): return without(groups.values().reduce(func(a, b): return a + b, [])),
		"sun shade": func(): return put(main.rig.sun, "shadow_enabled", false),
		"one shade map": func(): return put(main.rig.sun, "directional_shadow_mode", DirectionalLight3D.SHADOW_ORTHOGONAL),
		"shade to 130": func(): return put(main.rig.sun, "directional_shadow_max_distance", 130.0),
		"ssao": func(): return put(env, "ssao_enabled", false),
		"ssil": func(): return put(env, "ssil_enabled", false),
		"ssr": func(): return put(env, "ssr_enabled", false),
		"glow": func(): return put(env, "glow_enabled", false),
		"smooth glow": func(): return smooth_glow(),
		"curve": func(): return put(env, "adjustment_enabled", false),
		"msaa": func(): return put(target, "msaa_3d", Viewport.MSAA_DISABLED),
		"smaa": func(): return put(target, "screen_space_aa", Viewport.SCREEN_SPACE_AA_DISABLED),
		"half the lines": func(): return put(target, "scaling_3d_scale", target.scaling_3d_scale * 0.5),
		"msaa 2": func(): return put(target, "msaa_3d", Viewport.MSAA_2X),
		"lines 40": func(): return put(target, "scaling_3d_scale", 0.4),
		"lines 45": func(): return put(target, "scaling_3d_scale", 0.45),
		"lines 60": func(): return put(target, "scaling_3d_scale", 0.6),
		"lines 67": func(): return put(target, "scaling_3d_scale", 0.667),
		"lines 75": func(): return put(target, "scaling_3d_scale", 0.75),
		"one picture": func(): return one_picture(),
		"guests": func(): return guests(),
		"bare far": func(): return bare_far(),
		"crowd talks": func(): return crowd_talks(),
		"finer pictures": func(): return put(target, "texture_mipmap_bias", -0.5),
		"temporal": func(): return put(target, "scaling_3d_mode", Viewport.SCALING_3D_MODE_METALFX_TEMPORAL),
		"fsr": func(): return put(target, "scaling_3d_mode", Viewport.SCALING_3D_MODE_FSR),
		"bilinear": func(): return put(target, "scaling_3d_mode", Viewport.SCALING_3D_MODE_BILINEAR),
		"mirror": func(): return put(main.parts.ground.mirror, "on", false) if main.parts.ground.mirror else func(): pass,
		"probe": func(): return put(main.parts.finish.finish.mirror, "visible", false) if main.parts.finish.finish.mirror else func(): pass,
		"all but the script": func(): return put(self, "idle", true),
		"every cell": func(): return put(main.parts.finish.fronts, "sparing", false),
		"walls to 46": func(): return walls_to(46.0),
		"walls to 30": func(): return walls_to(30.0),
		"sky in water": func(): return sky_in_water(),
		"engine shops": func(): return engine_shops(),
		"even walls": func(): return even_walls(),
		"pass seven": func(): return pass_seven(),
		"near leaves": func(): return flat_leaves(),
		"porch": func(): return no_porch(),
		"porch glass": func(): return porch_part("glass"),
		"porch back": func(): return porch_part("back"),
		"porch pools": func(): return porch_part("pools"),
		"spray": func(): return gone(main.parts.ground.spray),
		"tufts": func(): return gone(main.parts.finish.tufts),
		"old fences": func(): return old_fences(),
		"coarse guests": coarse_guests,
		"roof shade": func(): return roof_shade(),
		"roof shadows": func(): return roof_part("shadows"),
		"facing": func(): return roof_part("facing"),
		"ring": func(): return roof_part("pools"),
		"story lamps": func(): return street_lamps("ours"),
		"street lamps": func(): return street_lamps("all"),
		"basin light": func(): return street_lamps("basin"),
		"lamp pools": func(): return without(main.parts.furniture.lamps.find_children("*", "GeometryInstance3D", true, false)),
		"old green": func(): return old_green(),
		"no bunches": func(): return leaves("no bunches", ["NIGHT", "HEDGES", "CLOSE", "BUNCHES"], ["CLOSE", "HEDGES", "NIGHT"]),
		"engine ground": func(): return engine_ground(),
		"shade": func(): return no_shade(),
		"pits": func(): return gone(main.parts.finish.pits),
		"gates": func(): return no_gates(),
		"faces": func(): return put(main.parts.faces, "on", false),
		"flat walls": func(): return pass_ten(0.0, 1.0, 1.0),
		"old windows": func(): return pass_ten(1.0, 0.0, 1.0),
		"old lawn": func(): return pass_ten(1.0, 1.0, 0.0),
		"pass ten": func(): return pass_ten(0.0, 0.0, 0.0),
		"lod 4": func(): return put(target, "mesh_lod_threshold", 4.0),
	}


# Relief on walls, dressed windows and the blades on the ground at one's feet, each 1 or 0. What their lines cost while they do nothing stays.
func pass_ten(walls: float, windows: float, lawn: float) -> Callable:
	var finish: Node = main.parts.finish
	finish.carve(walls, windows)
	finish.turf.sward(lawn)
	return func():
		finish.carve(1.0)
		finish.turf.sward(1.0)


# The bars of the gates of gardens, near by and far off.
func no_gates() -> Callable:
	var finish = main.parts.finish.finish
	var all: Array = finish.find_children("*", "MultiMeshInstance3D", true, false).filter(func(n): return n.material_override in finish.bars and n.get_parent() != finish)
	for n in all: n.visible = false
	return func(): for n in all: n.visible = true


# The shade between houses, as the engine has it. Its lines stay in the shaders, and turn back at once.
func no_shade() -> Callable:
	var shade: Node = main.parts.finish.shade
	shade.on = false
	shade.lit()
	return func():
		shade.on = true
		shade.lit()


# Glow drawn larger with four samples in place of sixteen.
func smooth_glow() -> Callable:
	RenderingServer.environment_glow_set_use_bicubic_upscale(false)
	return RenderingServer.environment_glow_set_use_bicubic_upscale.bind(true)


# The vehicles of the car parks.
func bare_far() -> Callable:
	var fronts = main.parts.finish.fronts
	if not _programs.has("bare far"):
		_programs["bare far"] = [fronts._shell, fronts._blind].map(func(mat):
			var bare := Shader.new()
			bare.code = mat.shader.code.replace("#define ANKA_LIVED\n", "")
			return bare)
	var backs := [put(fronts._shell, "shader", _programs["bare far"][0]), put(fronts._blind, "shader", _programs["bare far"][1])]
	return func(): for back in backs: back.call()


func crowd_talks() -> Callable:
	var crowd = main.parts.life.crowd
	if not _programs.has("crowd talks"):
		var was: Shader = crowd._looks[0].shader
		var chatter: Node3D = load("res://place/chatter.gd").new()
		main.add_child(chatter)
		chatter.setup(crowd)
		_programs["crowd talks"] = [chatter, chatter._looks[0].shader]
		for i in crowd._looks.size():
			crowd._looks[i].shader = was
			crowd._far[i].material_override = crowd._looks[i]
	var chatter: Node3D = _programs["crowd talks"][0]
	chatter.now += 0.5
	var backs := []
	for i in crowd._looks.size():
		crowd._looks[i].set_shader_parameter("now", chatter.now)
		backs.append(put(crowd._looks[i], "shader", _programs["crowd talks"][1]))
		backs.append(put(crowd._far[i], "material_override", chatter._fars[i]))
	return func(): for back in backs: back.call()


func guests() -> Callable:
	var life = main.parts.life
	var eye: Vector3 = main.camera.global_position
	var was := [life._stands, life._lot]
	life._stands = life._stands.slice(0, life._stands.size() - main.parts.garage.scooters.size())
	var cars := {}
	for car: Array in main.parts.garage.cars: cars[Vector2i(car[0], car[1])] = true
	life._lot = life._lot.filter(func(one): return not cars.has(Vector2i(one.at.origin.x, one.at.origin.z)))
	life._park(eye)
	return func():
		life._stands = was[0]
		life._lot = was[1]
		life._park(eye)


# As `--one-picture`: guessed from one picture, with edges smoothed in the old way.
func one_picture() -> Callable:
	var backs := [put(target, "scaling_3d_mode", Viewport.SCALING_3D_MODE_METALFX_SPATIAL), put(target, "msaa_3d", Viewport.MSAA_4X), put(target, "screen_space_aa", Viewport.SCREEN_SPACE_AA_SMAA)]
	backs.reverse()
	return func(): for back in backs: back.call()


# Water without a mirror sends one plain colour instead of the sky and the town.
func sky_in_water() -> Callable:
	var looks: Array = main.parts.ground.lakes.materials.values().filter(func(m): return m.shader.code.contains("vec3 open_air("))
	var was: Array = looks.map(func(m): return m.shader)
	if _plain == null:
		_plain = Shader.new()
		var code: String = was[0].code.replace("seen = open_air(n, eye, wave.z + 0.006);", "seen = vec3(0.1);")
		if code == was[0].code: push_error("The water has changed.")
		_plain.code = code.replace("#include \"mirror", "#include \"res://place/mirror").replace("#include \"air", "#include \"res://place/air")
	for m in looks: m.shader = _plain
	return func(): for i in looks.size(): looks[i].shader = was[i]


# How far the walls are real geometry. They are chosen anew at once, which otherwise waits for a step of the eye.
func walls_to(metres: float) -> Callable:
	var fronts = main.parts.finish.fronts
	var was: float = fronts.near
	fronts.near = metres
	fronts._stale[0] = true
	return func():
		fronts.near = was
		fronts._stale[0] = true


# Each picture waits for the card to have done the one before the last, so their mean is what the card takes.
func tight(frames: int) -> Dictionary:
	step()
	await process_frame
	for i in 6: RenderingServer.force_draw(false)
	var began := Time.get_ticks_usec()
	var each := PackedFloat32Array()
	for i in frames:
		var b := Time.get_ticks_usec()
		RenderingServer.force_draw(false)
		each.append((Time.get_ticks_usec() - b) / 1000.0)
	if OS.get_cmdline_user_args().has("--each"): print(each)
	return {"median": (Time.get_ticks_usec() - began) / 1000.0 / frames}


# Walls by the programs in tests/programs/NAME, with everything that shops.gd and walls.gd put into them.
func walls_by(name: String) -> Callable:
	var fronts = main.parts.finish.fronts
	var folder := "res://tests/programs/%s/" % name
	if not _programs.has("walls " + name):
		var Shops: GDScript = preload("res://place/shops.gd")
		var Walls: Dictionary = fronts.get_script().get_script_constant_map()
		var made := []
		for kind in ["cell", "shell"]:
			var shared: String = Shops._change(FileAccess.get_file_as_string(folder + "front.gdshaderinc"), Shops.CHANGES)
			var code: String = Shops._change(FileAccess.get_file_as_string(folder + kind + ".gdshader"), Shops.PANES[kind] + [["#include \"front.gdshaderinc\"", shared], ["#include \"../", "#include \"res://addons/anka_world/"]] + Walls.BACK[kind])
			if code.is_empty(): push_error("The lines of shops.gd do not fit " + folder + kind)
			# What the running walls were told to leave out or to add counts here as well, as far as these programs know the word.
			for word in ["ANKA_PLAIN", "ANKA_FITTED", "ANKA_LIVED"]:
				if code.contains("def " + word) and (fronts._shell if kind == "shell" else fronts._solid).shader.code.contains("#define %s\n" % word): code = code.replace("render_mode", "#define %s\nrender_mode" % word)
			made.append(Shader.new())
			made[-1].code = code
		_programs["walls " + name] = made
	var backs := [put(fronts._solid, "shader", _programs["walls " + name][0]), put(fronts._shell, "shader", _programs["walls " + name][1])]
	# Where walls and panes have two programs, both of them draw with the whole one. So do strips with and without openings.
	if fronts.get("apart"): for i in 2: backs.append(put([fronts._panes, fronts._blind][i], "shader", _programs["walls " + name][i]))
	return func(): for back in backs: back.call()


# Roads, pavements and lawns as the turf.gd in that folder writes them.
func ground_by(name: String) -> Callable:
	var key := "ground " + name
	if not _programs.has(key):
		var code: String = FileAccess.get_file_as_string("res://addons/anka_world/paving/laid.gdshader")
		for pair in load("res://tests/programs/%s/turf.gd" % name).GROUND:
			if not code.contains(pair[0]): push_error("The lines of that turf.gd do not fit the ground.")
			code = code.replace(pair[0], pair[1])
		_programs[key] = Shader.new()
		_programs[key].code = code.replace("#include \"../", "#include \"res://addons/anka_world/").replace("#include \"wear", "#include \"res://addons/anka_world/paving/wear")
	var backs: Array = main.parts.finish.finish.paving.materials().map(func(mat): return put(mat, "shader", _programs[key]))
	return func(): for back in backs: back.call()


func off(name: String) -> Callable:
	var backs := []
	for one in name.split("+"):
		var known := switches()
		if known.has(one): backs.append(known[one].call())
		elif one.begins_with("walls:"): backs.append(walls_by(one.get_slice(":", 1)))
		elif one.begins_with("ground:"): backs.append(ground_by(one.get_slice(":", 1)))
		else:
			var word := one.trim_prefix("shade:")
			var some := []
			for key: String in groups: if key.contains(word): some.append_array(groups[key])
			if some.is_empty():
				push_error("Nothing is called " + one)
				quit(1)
			backs.append(unshaded(some) if one.begins_with("shade:") else without(some))
	backs.reverse()
	return func(): for back in backs: back.call()


func step() -> void:
	var began := Time.get_ticks_usec()
	_step()
	stepped += Time.get_ticks_usec() - began


func _step() -> void:
	if idle: return
	main._sky += 1 / 60.0
	if main._sky > 0.25:
		main._sky = 0.0
		main.light()
	main.seen_from(1 / 60.0, main.camera)


func turns(names: PackedStringArray) -> void:
	var list := Array(names)
	list.push_front("nothing")
	var took := {}
	var script := {}
	var sent := {}
	var drew := {}
	for name in list:
		took[name] = []
		script[name] = []
		sent[name] = []
	# A new program is made on the side, and a slower one stands in for it meanwhile.
	if OS.get_cmdline_user_args().has("--tight"):
		for name: String in list:
			var back := off(name)
			for i in 30:
				await process_frame
				RenderingServer.force_draw(false)
			back.call()
	for i in int(said("--rounds", "5")):
		list.shuffle()
		my_turn()
		for name: String in list:
			var back := off(name)
			var frames := int(said("--frames", "12"))
			stepped = 0
			var t: Dictionary = await Pace.measure(self, step, frames, 4) if not OS.get_cmdline_user_args().has("--tight") else await tight(frames)
			took[name].append(t.median)
			script[name].append(stepped / 1000.0 / (frames + 5))
			sent[name].append(RenderingServer.viewport_get_measured_render_time_cpu(target.get_viewport_rid()))
			drew[name] = counts()
			back.call()
		hand(said("--other"))
	if said("--turn"): print("all ", JSON.stringify(took))
	var usual := middle(took.nothing)
	for name in ["nothing"] + Array(names):
		var saves := []
		for i in took[name].size(): saves.append(took.nothing[i] - took[name][i])
		saves.sort()
		print("cost %-34s %6.1f ms, saves %6.1f (half of the rounds %5.1f to %5.1f) | script %4.1f, sending %4.1f | seen %4d draws %8d tri, shade %4d draws %8d tri" % ([name, middle(took[name]), middle(saves), saves[saves.size() / 4], saves[-1 - saves.size() / 4], middle(script[name]), middle(sent[name])] + drew[name]))
		# Other work on a shared machine only ever adds time, so the quietest quarter of the rounds is nearest to the truth.
		print("calm %-34s %6.1f ms, saves %6.1f" % [name, calm(took[name]), calm(took.nothing) - calm(took[name])])


static func calm(of: Array) -> float:
	var sorted := of.duplicate()
	sorted.sort()
	return middle(sorted.slice(0, maxi(1, sorted.size() / 4)))


static func middle(of: Array) -> float:
	var row := of.duplicate()
	row.sort()
	return (row[(row.size() - 1) / 2] + row[row.size() / 2]) * 0.5
