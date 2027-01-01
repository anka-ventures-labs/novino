extends "res://tests/look_place.gd"
# Does anything that comes into the picture for the first time make the game compile a pipeline while it draws? That would be a hitch, and it shows on a busy machine as well.
#   sh tools/mac.sh draw OUT tests/look_first.gd -- --middle
#   ... --only night_street,fight      leaves out all other places. `title` is always first, as in the game
#   ... --who night_street             names what compiles there: everything is hidden, and comes back one group after the other
#   ... --flip dry_street              turns over, one after the other, what only some pictures have, and says what each alone compiles
#   ... --cold                         without what place/early.gd draws unseen, to compare
#   ... --new                          names what early.gd had not seen before that place
#   ... --unread                       a fight before the game has read who is in it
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


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var began := Time.get_ticks_msec()
	main = load("res://main.tscn").instantiate()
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
	for i in 6 if args.has("--hurry") else 90:
		host.present(1 / 30.0)
		await picture()
		if i == 0: print("first picture after %.2f s" % ((Time.get_ticks_msec() - began) / 1000.0))
	said_("title", before)
	if early: print("  prepared %d kinds, %d wait" % [early._known.size(), early._due.size()])
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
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
		if early and args.has("--new"): for kind in early._known: if not kind in had: print("    new: %s, layout %x" % [named(kind[0]), kind[1]])
	quit()


# A shader without a file of its own by its first words.
func named(program: Variant) -> String:
	if program is Shader: return program.resource_path.get_file() if program.resource_path else program.code.left(400).replace("\n", " ").right(330)
	return str(program)


func picture() -> void:
	await RenderingServer.frame_post_draw
	var now := Time.get_ticks_usec()
	if _last: _took.append((now - _last) / 1000.0)
	_last = now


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


# Somebody of the crowd comes within reach and gets a figure of their own.
func _stranger() -> void:
	_on_foot()
	await goes(20)
	var life = main.parts.life
	var best := Vector3.INF
	for one in life.strollers.people + life._guests: if one.at.origin.distance_to(main.walker.body) < best.distance_to(main.walker.body): best = one.at.origin
	if best.is_finite():
		var at: Vector3 = main.town.footing.standing(best + Vector3(2.0, 0, 2.0))
		if at.is_finite(): main.walker.place(at)
		main.yaw = atan2(at.x - best.x, at.z - best.z)
	await goes(70)
	print("  figures of strangers: %d" % main.sandbox.strangers.rows.size())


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
	_on_foot()
	var host = main.sandbox
	for fact in ["shown.fight", "shown.styles"]: host.story.line.set_fact(fact)
	var ground: Array = host.ground("sapphire_court")
	main.walker.place(main.town.footing.standing(Vector3(ground[0], 0, ground[1] + 3.0)))
	# The game reads one of its people a second beside the play, and this comes earlier than any story does. Without that a fight waits for them: `--unread`.
	if not OS.get_cmdline_user_args().has("--unread"):
		while not range(3).all(func(i): return host._wardrobe.ready("varsity_jock", host._wardrobe.WEARS.varsity_jock, i)): await goes(1)
	await goes(10)
	_took = []
	print("  a fight: %s" % host.street.fight({"ground": ground, "who": "varsity_jock", "waves": [3], "wind": 420.0, "title": "arena.title", "helpers": []}))
	for i in 90:
		if i % 12 == 6: host.street.press(["strike", "heavy", "strike", "dodge"][i / 12 % 4])
		host.present(1 / 30.0)
		await picture()
	host.street.stop()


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
