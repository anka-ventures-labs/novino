extends "res://tests/look_place.gd"
# Does anything that comes into the picture for the first time make the game compile a pipeline while it draws? That would be a hitch, and it shows on a busy machine as well.
#   sh tools/mac.sh draw OUT tests/look_first.gd -- --middle
#   ... --only night_street,fight      leaves out all other places. `title` is always first, as in the game
#   ... --who night_street             names what compiles there: everything is hidden, and comes back one group after the other
#   ... --flip dry_street              turns over, one after the other, what only some pictures have, and says what each alone compiles
#   ... --cold                         without what place/early.gd draws unseen, to compare
#   ... --new                          names what early.gd had not seen before that place
#   ... --unread                       a fight before the game has read who is in it, and before it has made anybody ready
#   ... --patient                      the title stands until early.gd has nothing left to do
#   ... --deep                         where the time of the first thirty pictures of a fight goes
#   ... --long, --pause                a fight of 360 pictures in place of 90, and one before which everything stands still for a second. To see whether a fight is slow for long, or only differently
#   ... --hurry                        the title is left after a fifth of a second, as by somebody who clicks at once
# Opens the title, walks through places one after the other, and then does what a player does first. Prints what was compiled in each, and for what reason: "draw" and "surface" are the
# ones that make a picture wait. Then how long the pictures took: the worst one of the first two (they always wait for the town after a jump), the worst after them, and the middle.

const PLACES := [
	{"id": "dry street", "at": [780, 1.65, 246], "look": [820, 1.5, 252], "hour": 16.5, "fov": 58},
	{"id": "rain begins, no spray", "at": [780, 1.65, 246], "look": [820, 1.5, 252], "hour": 16.5, "rain": 0.7, "fov": 58, "without": true},
	{"id": "first spray", "at": [780, 1.65, 246], "look": [820, 1.5, 252], "hour": 16.5, "rain": 0.7, "fov": 58},
	{"id": "lawn", "at": [-764, 1.65, 55], "look": [-745, 2.0, 30], "hour": 9.0, "fov": 62},
	{"id": "night street", "at": [780, 1.65, 246], "look": [820, 1.5, 252], "hour": 21.5, "fov": 58},
	{"id": "canopy, unlit", "at": [1206, 1.65, 103], "look": [1219, 2.8, 82], "hour": 21.5, "fov": 62, "dark": true},
	{"id": "canopy", "at": [1206, 1.65, 103], "look": [1219, 2.8, 82], "hour": 21.5, "fov": 62},
	{"id": "fountain at night", "at": [-661.5, 2.1, 587.0], "look": [-657.5, 1.2, 588.0], "hour": 23.35, "fov": 60},
	{"id": "plaza", "at": [-640, 1.65, 44], "look": [-596, 9, 14], "hour": 7.33, "fov": 60},
	# What a player does first: on foot at S1, up to somebody, onto the scooter, into a fight.
	{"id": "stranger", "do": "_stranger"},
	{"id": "scooter", "do": "_scooter"},
	{"id": "fight", "do": "_fight"},
]
const WHY := {"mesh": Performance.PIPELINE_COMPILATIONS_MESH, "surface": Performance.PIPELINE_COMPILATIONS_SURFACE, "draw": Performance.PIPELINE_COMPILATIONS_DRAW,
	"better form": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION, "canvas": Performance.PIPELINE_COMPILATIONS_CANVAS}
var _took := []
var _last := 0
var _why := []       # what each picture compiled, beside _took from its end
var _were := {}
var _says_of := []   # and in a fight, where its time went


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var began := Time.get_ticks_msec()
	main = load("res://main.tscn").instantiate()
	# Not the game that somebody has saved on this machine: it would open with their car, place and hour.
	main.saves = "user://test-nobody"
	# As the game itself: main.gd asks whether it is the scene that runs.
	main.tree_entered.connect(func(): current_scene = main)
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.keep = null
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var early = main.parts.get("early")
	if early and args.has("--cold"): early.on = false
	var before := counts()
	var host = main.sandbox
	var steps := []
	var n := -1
	while n < (5 if args.has("--hurry") else 89) or args.has("--patient") and early and early._due.size() > 0:
		n += 1
		var at := Time.get_ticks_usec()
		host.present(1 / 30.0)
		var ours := (Time.get_ticks_usec() - at) / 1000.0
		await picture()
		if n > 0: _says_of.append("%.0f the game's own, strangers %.1f, early.gd draws %d kinds" % [ours, host.strangers.took if host.strangers.made else 0.0, early._shown.size() if early else 0])
		if host.strangers.made:
			steps.append(host.strangers.took)
			if host.strangers.took > 12.0 and host.strangers.get("did"): print("    a long step, %.0f ms: %s" % [host.strangers.took, host.strangers.did])
		if n == 0: print("first picture after %.2f s" % ((Time.get_ticks_msec() - began) / 1000.0))
	said_("title", before)
	_slowest(8)
	_says_of = []
	_says("steps toward the company", steps)
	if early: print("  prepared %d kinds, %d wait" % [early._known.size(), early._due.size()])
	before = counts()
	var cut := Time.get_ticks_msec()
	# Take the live cut. A town stepped by hand normally jumps straight to the street.
	main.set_physics_process(true)
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	main.set_physics_process(false)
	while main.load_curtain and main.load_curtain.busy: await RenderingServer.frame_post_draw
	var after := counts()
	print("  cut %.2f s, surface %d, draw %d" % [(Time.get_ticks_msec() - cut) / 1000.0, after.surface - before.surface, after.draw - before.draw])
	host.story.pending.clear()
	host.hud.visible = false
	var spray: Node3D = main.parts.ground.get("spray")
	var only := said("--only").replace("_", " ")
	for place: Dictionary in PLACES:
		if only and not place.id in only.split(","): continue
		before = counts()
		_took = []
		_last = 0
		var had: Array = early._known.keys() if early else []
		if place.has("do"): await call(place["do"])
		else:
			main.show_view(place)
			if said("--who").replace("_", " ") == place.id:
				await who()
				return
			for i in 90:
				if i == 60 and said("--flip").replace("_", " ") == place.id: await flip()
				main.traffic.step(1 / 30.0, [])
				main.seen_from(1 / 30.0, main.camera)
				if place.has("without") and spray: spray.visible = false
				if place.has("dark") and main.parts.landmarks.get("porch"): main.parts.landmarks.porch.visible = false
				await picture()
				if main.parts.landmarks.get("porch"): main.parts.landmarks.porch.visible = true
		said_(place.id, before)
		if early and args.has("--new"):
			for kind in early._known:
				if kind in had: continue
				# Label3D has a list of drawing flags in place of a mesh layout.
				if kind[1] is bool: print("    new: ", kind)
				else: print("    new: %s, layout %x" % [named(kind[0]), kind[1]])
	quit()


# A shader without a file of its own by its first words.
func named(program: Variant) -> String:
	if program is String: return program.get_file() if program.begins_with("res://") else program.left(400).replace("\n", " ").right(330)
	return str(program)


func picture() -> void:
	await RenderingServer.frame_post_draw
	var now := Time.get_ticks_usec()
	if _last: _took.append((now - _last) / 1000.0)
	_last = now
	var all := counts()
	_why.append(", ".join(WHY.keys().filter(func(k): return all[k] > _were.get(k, 0)).map(func(k): return "%s %d" % [k, all[k] - _were.get(k, 0)])))
	_were = all


func said_(name: String, before: Dictionary) -> void:
	var after := counts()
	var late: Array = _took.slice(2)
	late.sort()
	print("first %-22s %s | pictures %4.0f ms, then worst %4.0f, second %4.0f, middle %3.0f" % ([name, ", ".join(WHY.keys().map(func(k): return "%s %d" % [k, after[k] - before[k]]))]
		+ ([_took.slice(0, 2).max(), late[-1], late[-2], late[late.size() / 2]] if late.size() > 2 else [0, 0, 0, 0])))


func counts() -> Dictionary:
	var out := {}
	for k in WHY: out[k] = int(Performance.get_monitor(WHY[k]))
	return out


# The game as it runs, N pictures of it.
func goes(n: int) -> void:
	for i in n:
		main.think(1 / 30.0)
		main.sandbox.tick(1 / 30.0)
		main.advance(1 / 30.0)
		await picture()


# On foot at the start of the story. Half a second is given for the jump itself, which belongs to no moment.
func _on_foot() -> void:
	main.hour = 7.4
	main.rain = 0.0
	main.wet.step(1.0, 0.0, true)
	if main.ride.seated: main.parts.driving.act("leave")
	main.light()
	main.look_out(0.0)
	main.fill(main.camera.global_position)


# After a jump the town hangs in one section after the other. Nobody jumps before a fight or a stranger, so both wait here until that is over.
func _settled() -> void:
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 40000:
		await goes(5)
		if main.town.complete(main.camera.global_position) and main.parts.early._due.is_empty(): break
	print("  the town stands after %.1f s: %s" % [(Time.get_ticks_msec() - from) / 1000.0, main.town.complete(main.camera.global_position)])


# The company of place/strangers.gd is made ready first, and then somebody of the crowd gets a figure of their own. Both are measured apart from the jump across the town before,
# after which one picture always takes long: `steps` are what strangers.gd itself needed in its slowest pictures.
func _stranger() -> void:
	_on_foot()
	var strangers = main.sandbox.strangers
	var most: int = strangers.most
	strangers.most = -1
	var steps := []
	var from := Time.get_ticks_msec()
	var waits := func() -> bool: return strangers._company.values().any(func(member): return not member.ready())
	while waits.call() and Time.get_ticks_msec() - from < 60000:
		await goes(1)
		if strangers.made: steps.append(strangers.took)
	_says("company", steps, "ready after %.1f s" % ((Time.get_ticks_msec() - from) / 1000.0))
	_says("pictures meanwhile", _took.slice(2))
	var life = main.parts.life
	var best := Vector3.INF
	for one in life.strollers.people + life._guests: if one.at.origin.distance_to(main.walker.body) < best.distance_to(main.walker.body): best = one.at.origin
	if best.is_finite():
		var at: Vector3 = main.town.footing.standing(best + Vector3(2.0, 0, 2.0))
		if at.is_finite(): main.walker.place(at)
		main.yaw = atan2(at.x - best.x, at.z - best.z)
	await _settled()
	_says("pictures before", _took.slice(-20))
	strangers.most = most
	strangers._new = 1.0
	_took = []
	steps = []
	var with := []
	for i in 60:
		await goes(1)
		if not strangers.made: continue
		steps.append(strangers.took)
		if _took: with.append(_took[-1])
	_says("steps", steps)
	_says("pictures with a step", with)
	_slowest()
	print("  figures of strangers: %d" % strangers.rows.size())


# The slowest of the pictures since `_took` was emptied: which, how long and what they compiled.
func _slowest(n := 5) -> void:
	var order := range(_took.size())
	order.sort_custom(func(a, b): return _took[a] > _took[b])
	print("  slowest: %s" % "; ".join(order.slice(0, n).map(func(i): return "no. %d %.0f ms%s" % [i, _took[i], (" (%s)" % _why[_why.size() - _took.size() + i]) if _why[_why.size() - _took.size() + i] else ""] + (" [%s]" % _says_of[i] if i < _says_of.size() else ""))))


# The slowest five of some milliseconds, and the middle.
func _says(what: String, all: Array, more := "") -> void:
	var sorted := all.duplicate()
	sorted.sort()
	sorted.reverse()
	print("  %s: worst %s, middle %.1f, of %d. %s" % [what, ", ".join(sorted.slice(0, 5).map(func(ms): return "%.0f" % ms)), sorted[sorted.size() / 2] if sorted else 0.0, sorted.size(), more])


func _scooter() -> void:
	_on_foot()
	var ride = main.ride
	main.walker.place(main.town.footing.standing(ride.driver.pose * Vector3(ride._half.x + 0.7, 0, 0)))
	await goes(5)
	main.parts.driving.act("ride")
	await goes(25)
	main.hands = {"move": Vector2(0, 1)}
	await goes(40)
	main.hands = {}
	print("  in the saddle: %s, %.1f m/s" % [ride.seated, ride.driver.speed()])


func _fight() -> void:
	# Nobody gets off while it rolls. The fight then began 138 m from the player, and the town hung in four of its blocks for it.
	for i in 60: if main.ride.seated and absf(main.ride.driver.speed()) > 0.5: await goes(5)
	_on_foot()
	var host = main.sandbox
	var line = host.story.line
	for fact in ["shown.fight", "shown.styles"]: line.set_fact(fact)
	var ground: Array = host.ground("sapphire_court")
	main.walker.place(main.town.footing.standing(Vector3(ground[0], 0, ground[1] + 3.0)))
	# The story stands before the brawl on the patio, so the game knows who comes next and makes them ready beside the play. This comes earlier than any story does, so it waits for that.
	for stop in ["m0_eighteen", "m1_first_bell"]: line.done_stops[stop] = true
	var street = host.street
	await _settled()
	var memory := OS.get_static_memory_usage()
	var video := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	var steps := []
	var last := ""
	var from := Time.get_ticks_msec()
	if not OS.get_cmdline_user_args().has("--unread"):
		while Time.get_ticks_msec() - from < 60000:
			await goes(1)
			if not street.has_method("make_ready"):
				if range(3).all(func(i): return host._wardrobe.ready("varsity_jock", host._wardrobe.WEARS.varsity_jock, i)): break
				continue
			if street.took <= 0.05 or street.soon == null or street.soon.did == last: continue
			last = street.soon.did
			steps.append(street.took)
			if street.took > 12.0: print("    a long step, %.0f ms: %s" % [street.took, street.soon.did])
			if street.soon and street._wanted.size() > 3 and street.soon.has_ready(street._wanted): break
		_says("made ready", steps, "after %.1f s, %d people, %.0f MB and %.0f MB for the graphics card" % [(Time.get_ticks_msec() - from) / 1000.0, street.soon.waiting() if street.get("soon") else 0,
			(OS.get_static_memory_usage() - memory) / 1e6, (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) - video) / 1e6])
	await goes(20)
	_says("pictures before", _took.slice(-20))
	_took = []
	if OS.get_cmdline_user_args().has("--pause"): OS.delay_msec(1000)
	var began := Time.get_ticks_usec()
	var does: bool = street.fight({"ground": ground, "who": "varsity_jock", "waves": [3], "wind": 420.0, "title": "arena.title", "helpers": []})
	print("  a fight: %s, begun in %.0f ms, %.0f m from where the player stood" % [does, (Time.get_ticks_usec() - began) / 1000.0, main.camera.global_position.distance_to(street.camera.global_position)])
	var deep := OS.get_cmdline_user_args().has("--deep")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var costs := []
	var ticks := [Engine.get_physics_frames()]
	var counted := [counts()]
	_says_of = []
	var long := 360 if OS.get_cmdline_user_args().has("--long") else 90
	for i in long:
		# Nobody wins the long one.
		if i == 90: street.host.ai = false
		if i % 12 == 6 and i < 90: street.press(["strike", "heavy", "strike", "dodge"][i / 12 % 4])
		var at := Time.get_ticks_usec()
		if deep: _in_parts(street.camera)
		else: host.present(1 / 30.0)
		var ours := (Time.get_ticks_usec() - at) / 1000.0
		await picture()
		_says_of.append("%.0f the town's own, %d ticks, strangers %.1f, ready %.1f" % [ours, Engine.get_physics_frames() - ticks[-1], host.strangers.took if host.strangers.made else 0.0, street.took if street.get("took") else 0.0])
		if deep and i < 30: print("    %2d: %3.0f ms, %.1f of it the town's own, %.1f and %.1f to draw it (processor, card), %d things in %d calls, strangers %.1f" % [i, _took[-1], ours, RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()),
			RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), host.strangers.took])
		costs.append([_took[-1], ours, RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()), RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Engine.get_physics_frames() - ticks[-1],
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
		ticks.append(Engine.get_physics_frames())
		counted.append(counts())
	_slowest()
	# The ticks of the fight that fell into each picture behind it, and what it compiled.
	print("  pictures of it: %s" % " ".join(range(30).map(func(i): return "%.0f/%d%s" % [_took[i], ticks[i + 1] - ticks[i], "" if counted[i + 1] == counted[i] else "(%s)" % "+".join(WHY.keys().filter(func(k): return counted[i + 1][k] > counted[i][k]))])))
	for part in range(0, long, 30):
		print("  pictures %d to %d in the middle: %s" % [part, part + 29, ", ".join(range(10).map(func(k: int) -> String:
			var all: Array = costs.slice(part, part + 30).map(func(row: Array) -> float: return row[k])
			all.sort()
			return ["%.1f ms", "the town's own %.1f", "processor %.1f", "card %.1f", "%d things", "%d calls", "%.2f million triangles", "%d ticks", "process %.1f", "a tick %.1f"][k] % all[15]))])
	street.stop()
	if not street.has_method("make_ready"): return
	# What they cost who wait for the next one.
	from = Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 30000 and not (street.soon and street.soon.has_ready(street._wanted)): await goes(1)
	await goes(3)
	if not street.soon: return
	var many: int = street.soon.waiting()
	memory = OS.get_static_memory_usage()
	video = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	street.soon.free()
	street.soon = null
	street._rests = 9.0
	await goes(3)
	print("  %d who wait for the next one: %.1f MB, and %.1f MB for the graphics card" % [many, (memory - OS.get_static_memory_usage()) / 1e6, (video - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) / 1e6])


# main.seen_from(), which is all that the town does in a picture of a fight, and what takes longer than 4 ms in it.
func _in_parts(eye: Camera3D) -> void:
	var slow := []
	var at := eye.global_position
	var from := [Time.get_ticks_usec()]
	var took := func(what: String) -> void:
		var ms: float = (Time.get_ticks_usec() - from[0]) / 1000.0
		if ms > 4.0: slow.append("%s %.0f" % [what, ms])
		from[0] = Time.get_ticks_usec()
	main.rig.toward = -eye.global_basis.z
	main.rig.update_light()
	main.town.follow(at)
	took.call("town")
	for name: String in main.parts:
		if main.parts[name].has_method("step"): main.parts[name].step(1 / 30.0, at)
		took.call(name)
	main.drops.sync(1 / 30.0, at, main.rain, maxf(main.rig.day, 0.5))
	if slow: print("    of the town: ", ", ".join(slow))


# The same street with one thing of its picture turned over: what does that alone compile?
func flip() -> void:
	var air: Environment = main.rig.environment
	for what in ["ssil_enabled", "ssr_enabled", "ssao_enabled"]:
		for turn in ["to %s" % not air.get(what), "back"]:
			var was := counts()
			air.set(what, not air.get(what))
			for i in 4: await picture()
			said_("  %s %s" % [what, turn], was)
	for light: Light3D in [main.rig.sun, main.rig.moon]:
		var before := [light.visible, light.light_energy]
		var was := counts()
		light.visible = not light.visible
		light.light_energy = 1.0
		for i in 4: await picture()
		said_("  %s to %s" % [light.name, light.visible], was)
		light.visible = before[0]
		light.light_energy = before[1]


# Everything hidden first, and then one group after the other.
func who() -> void:
	var groups := {}
	for node: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		var words := PackedStringArray()
		var up: Node = node
		while up and up != main and up != root:
			if up.get_script() and up.get_script().resource_path: words.append(up.get_script().resource_path.get_file().get_basename())
			elif up == node or not str(up.name).begins_with("@"): words.append(str(up.name).rstrip("0123456789"))
			up = up.get_parent()
		words.reverse()
		var key := "/".join(words)
		if not groups.has(key): groups[key] = []
		groups[key].append([node, node.layers])
		node.layers = 0
	var was := counts().draw as int
	for i in 6:
		main.seen_from(1 / 30.0, main.camera)
		await picture()
	print("who: without anything %d" % (counts().draw - was))
	for key in groups:
		was = counts().draw
		for pair in groups[key]: if is_instance_valid(pair[0]): pair[0].layers = pair[1]
		for i in 3:
			main.seen_from(1 / 30.0, main.camera)
			await picture()
		if counts().draw == was: continue
		print("who: %3d %s" % [counts().draw - was, key])
		var looks := {}
		for pair in groups[key]: for text in worn(pair[0]): looks[text] = true
		for text in looks: print("       ", text)
	quit()


func worn(node: Node) -> Array:
	if not is_instance_valid(node): return []
	var mesh: Mesh = node.mesh if node is MeshInstance3D else node.multimesh.mesh if node is MultiMeshInstance3D and node.multimesh else null
	var out := []
	if mesh == null: return [node.get_class()]
	for i in mesh.get_surface_count():
		var look: Material = node.material_override if node.material_override else node.get_surface_override_material(i) if node is MeshInstance3D and node.get_surface_override_material(i) else mesh.surface_get_material(i)
		out.append("%s, %s, format %x, shade %d, %s" % ["many" if node is MultiMeshInstance3D else "one", (look.shader.resource_path.get_file() if look.shader and look.shader.resource_path else "a shader") if look is ShaderMaterial else look.get_class() if look else "nothing",
			mesh.surface_get_format(i) if mesh is ArrayMesh else 0, node.cast_shadow, "seen" if node.is_visible_in_tree() else "hidden"])
	return out
