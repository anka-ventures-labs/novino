extends "res://tests/test_sandbox_host.gd"
## The cutscenes as a viewer meets them, without drawing anything: whoever speaks can be seen saying it, no camera stands in a wall or in a head, and a scene
## can be skipped at every moment and leaves nothing behind.
##   sh tools/mac.sh test tests/test_scenes.gd                                        on the flat street of test_sandbox_host.gd
##   sh tools/mac.sh test tests/test_scenes.gd -- --play --cheap [--scenes act1_end]  in the real town, with its walls
const Look := preload("res://tests/watch.gd")
## Every line has to show its speaker for that much of its time.
const SHARE := 0.25
const STEP := 0.1
## Lines that are heard over something else, and why.
const HEARD := {"graduation_polaroid": "the photographer speaks from behind her camera"}
var look_


func run() -> void:
	var args := OS.get_cmdline_user_args()
	create_timer(900.0).timeout.connect(func(): push_error("Scenes timeout"); quit(1))
	var real := args.has("--play")
	if real:
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
		game.set_process(false)
		game.set_physics_process(false)
	else:
		game = Fixture.new()
		root.add_child(game)
	host = game.sandbox
	await process_frame
	host.loc.language = "en"
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.set_process(false)
	host.set_physics_process(false)
	host.story.pending.clear()
	look_ = Look.new(host)
	var ids := []
	for id in host.scenes.written:
		if not id.begins_with("act4_end_"): ids.append([id, ""])
	ids += [["open_eighteen_gate", ""], ["standoff", ""], ["act4_end", "broadcast"], ["act4_end", "pier_clean"], ["act4_end", "deal"]]
	if args.has("--scenes"):
		var only := args[args.find("--scenes") + 1].split(",")
		ids = ids.filter(func(row): return only.has(row[0]) or only.has(row[0] + "_" + row[1]))
	for row in ids: await watched(row[0], row[1], real)
	for row in ids: await left(row[0], row[1])
	game.free()
	await process_frame
	OS.remove_logger(watch)
	failures += watch.errors
	if not failures: print("SCENES OK ", ids.size())
	quit(int(failures > 0))


func begins(id: String, ending: String) -> bool:
	for way in ["broadcast", "pier_clean", "deal"]: host.story.line.facts.erase("finale." + way)
	if ending: host.story.line.set_fact("finale." + ending)
	return host.scenes.play({"id": id}, {"fine": 200000})


func watched(id: String, ending: String, real: bool) -> void:
	var name_ := id + ("_" + ending if ending else "")
	if not begins(id, ending):
		check(false, "plays " + name_)
		return
	var spoken := {}
	var order := []
	var inside := {}
	var ground = game.town.footing
	while host.scenes.playing():
		host.scenes.tick(STEP)
		if not host.scenes.playing(): break
		if host.scenes._settling: continue
		var now: Dictionary = look_.now()
		var cut := "%s/%s cut at %.1f" % [name_, now.shot, host.scenes.lens.on.get("t", 0.0)]
		var eye: Vector3 = host.cinema.camera.global_position
		if real and not now.insert:
			for what: String in stands_in(ground, eye): inside[cut + what] = true
		for one in now.people: if one.away < 0.35: inside[cut + " stands in " + one.who] = true
		if now.line < 0 or now.who == "" or now.insert or not now.words: continue
		var key := "%s/%s line %d %s" % [name_, now.shot, now.line, now.who]
		if not spoken.has(key):
			spoken[key] = [0, 0, {}]
			order.append(key)
		spoken[key][1] += 1
		var him: Array = now.people.filter(func(p): return p.who == now.who)
		var why := "is not in the scene"
		if him:
			var p: Dictionary = him[0]
			why = "is out of the picture" if not p["in"] else "stands behind " + p.behind if p.behind else "turns away" if p.turned > 88 else "is too small" if p.tall < 0.05 else ""
		if why == "": spoken[key][0] += 1
		else: spoken[key][2][why] = spoken[key][2].get(why, 0) + 1
	for key in order:
		var share: float = float(spoken[key][0]) / spoken[key][1]
		if OS.get_cmdline_user_args().has("--all"): print("%3d %% %s %s" % [share * 100, key, spoken[key][2]])
		check(share >= SHARE or HEARD.has(key.get_slice("/", 1).get_slice(" ", 0)), "%s is seen for %d %% of it, %s" % [key, share * 100, spoken[key][2]])
	for what in inside: check(false, what)


# Skipped at every second of it, and once not at all.
func left(id: String, ending: String) -> void:
	await process_frame
	var children: int = host.scenes.get_child_count()
	var name_ := id + ("_" + ending if ending else "")
	var moment := 0.05
	var goes := true
	while goes:
		if not begins(id, ending): return
		var t := 0.0
		while t < moment and host.scenes.playing():
			host.scenes.tick(0.1)
			t += 0.1
		goes = host.scenes.playing()
		if goes: host.scenes.skip()
		await process_frame
		var still: Array = []
		if host.scenes.playing(): still.append("it still plays")
		if host.scenes.get_child_count() != children: still.append("%d things" % (host.scenes.get_child_count() - children))
		if host.scenes.lens._key.visible or host.scenes.lens._rim.visible: still.append("a film light")
		if not host.cinema.cast.is_empty() and host.cinema.cast.values().any(func(one): return is_instance_valid(one) and one.is_visible_in_tree()): still.append("people")
		if game.rig and game.rig.lens != 1.0: still.append("the exposure")
		host.story.pending.clear()
		if still:
			check(false, "%s skipped after %.1f s leaves %s" % [name_, moment, ", ".join(still)])
			return
		moment += 2.3


## A scooter on the pavement is no wall for a lens above it. A wall is, as is one between the lens and the face that the picture is about.
func stands_in(ground, eye: Vector3) -> Array:
	var out := []
	var lens = host.scenes.lens
	if ground.hit(eye, eye, 0.05) >= 0: out.append(" stands in a wall")
	if lens.on.has("on") and ground.hit(lens.at.middle, eye, 0.02) >= 0: out.append(" has a wall before it")
	# A scene hides the visitors round it, and only what they stand on stays: whoever can still be seen counts.
	for one in game.parts.life.visitors.people:
		if one.visible and Vector2(one.position.x - eye.x, one.position.z - eye.z).length() < 0.35: out.append(" stands in a visitor")
	for of: Dictionary in [ground.blocks, ground.bodies]:
		for id in of:
			var b: Dictionary = of[id]
			if str(id).begins_with("visitor ") or not ground.holds(b, eye, 0.05): continue
			if b.at.y + b.size.y * 0.5 > eye.y: out.append(" stands in %s, %.1f m high" % [id, b.size.y])
	return out
