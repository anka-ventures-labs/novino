extends SceneTree
## Four walks on the real paths. --bench times a full crowd without the measuring work.
const Life := preload("res://place/life.gd")
const Footing := preload("res://addons/anka_world/streets/footing.gd")
const EYES := [Vector3(780, 0, 246), Vector3(152, 0, 30), Vector3(-1076, 0, 112), Vector3(-1280, 0, 728)]
var ground := Footing.new()
var walkers := Life.Strollers.new()
var failed := false
var trees := {}
var shops := 0


func read(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/" + path + ".json"))


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var began := Time.get_ticks_msec()
	ground.open(read("town/town"), "res://data/town")
	var solids := read("furniture_solids")
	var street: Dictionary = read("ground/set").set
	var book := read("finish/finish")
	var lamps := read("lamps")
	for key in ["lamp_alley", "lamp_low"]:
		for p in lamps[key]: solids.rounds.append([p[0], p[2], 0.09])
	ground.furnish(solids.boxes, solids.rounds)
	ground.add_walls(read("finish/grounds").walls)
	# The same shop names, wall records and layout as Walls, without a renderer.
	var before := Life.Shopfronts.new()
	before.how = read("shopfronts")
	before.how.sets = book.how.things.company.kinds.merged(before.how.sets, true)
	var walls: Dictionary = read("finish").over.walls
	before._reckon({"_records": FileAccess.get_file_as_bytes("res://data/finish/fronts/records.bin").to_float32_array(),
		"FIELDS": 20, "index": read("finish/fronts/index"), "_styles": book.how.walls}, walls.signs)
	shops = ground._stood.size() / 5
	var start := Time.get_ticks_usec()
	Life.pavement(ground, street, book, before.groups)
	if "avoid_furniture" in walkers: walkers.set("avoid_furniture", true)
	print("pavement %.2f ms, %d shop groups" % [(Time.get_ticks_usec() - start) * 0.001, before.groups.size()])
	var data := read("life")
	var paths := read("paths")
	village(paths, before.groups)
	walkers.setup(paths, ground, int(data.seed))
	walkers.blocked = func(p): return ground.taken(p, 0.35)
	var bench := OS.get_cmdline_user_args().has("--bench")
	walkers.count = int(data.walkers) if bench else 18
	walkers.far = data.get("walkers_within", 100.0)
	if not bench:
		jump(data)
		walkers.standing = 0.0
		walkers.pairs = 0.5
		check_trees(book)
	for eye in EYES:
		walkers.people.clear()
		walkers.fill(eye)
		if bench:
			for i in 60: walkers.step(1.0 / 60, eye)
			start = Time.get_ticks_usec()
			for i in 600: walkers.step(1.0 / 60, eye)
			print(eye, " ", walkers.people.size(), " people %.3f ms/frame" % [(Time.get_ticks_usec() - start) / 600000.0])
		else: measure(eye)
	print("PAVEMENT ", "FAILED" if failed else "OK", " in %.2f s" % [(Time.get_ticks_msec() - began) * 0.001])
	quit(int(failed))


# Fast travel in every frame of the work on a quarter's parked cars. They come to the same cars as without a jump.
func jump(data: Dictionary) -> void:
	var net := preload("res://addons/anka_world/streets/network.gd").new()
	net.setup(read("town/network"))
	var new := func() -> Life.Parked:
		var out := Life.Parked.new()
		out.setup(net, ground, int(data.seed), data.parked.share, [{"width": 1.8, "length": 4.5, "height": 1.5, "share": 1.0}])
		return out
	var ids := func(of: Life.Parked) -> Array:
		var out := of.cars.map(func(car): return car.id)
		out.sort()
		return out
	var still: Life.Parked = new.call()
	still.follow(EYES[0], true)
	for stop in range(1, 25):
		var it: Life.Parked = new.call()
		for i in stop: it.follow(EYES[2])
		var frames := 0
		while not it.follow(EYES[0]) and frames < 5000: frames += 1
		if it.cars.is_empty() or ids.call(it) != ids.call(still):
			print("other parked cars after a jump in frame ", stop)
			failed = true
			break
	print(still.cars.size(), " parked cars, the same after every jump")


# Check every tree in the dressing against the player's actual collision map, including
# those planted after the street furniture. The builder rounds coordinates to centimetres.
func check_trees(book: Dictionary) -> void:
	var plants: Dictionary = read("green").plants
	var rows := FileAccess.get_file_as_bytes("res://data/finish/plants.bin").to_float32_array()
	var misses := 0
	for kind in book.plants_at:
		if plants[kind].height < 3.0: continue
		var part: Array = book.plants_at[kind]
		for n in range(int(part[0]), int(part[0] + part[1])):
			var p := Vector2(rows[n * 5], rows[n * 5 + 2])
			var found := false
			for i in ground._things.get(Vector2i((p / Footing.BLOCK).floor()), []):
				var k: int = i * 5
				if is_finite(ground._stood[k + 4]): continue
				if p.distance_to(Vector2(ground._stood[k], ground._stood[k + 1])) > 0.01: continue
				trees[i] = true
				found = true
				break
			if not found: misses += 1
	print(trees.size(), " trunks, ", misses, " missing")
	if misses or not trees or ground.room(Vector3(708.53, 0.125, 195.53)): failed = true


func village(paths: Dictionary, groups: Array) -> void:
	# No mapped footways within 186 m of the village. Follow the edge of Ngách 339/43.
	var lane: Array = read("town/network").lanes[707].points
	var edge := []
	for i in range(0, 30, 3):
		var p := Vector2(lane[i], lane[i + 2])
		var d := p.direction_to(Vector2(lane[i + 3], lane[i + 5]))
		p += Vector2(-d.y, d.x) * 1.5
		edge.append_array([p.x, p.y])
	paths.lines.append({"kind": "path", "points": edge})
	for g in groups:
		var front := Vector2(g[0], g[2])
		if front.distance_to(Vector2(-1280, 728)) > 65: continue
		var along := Vector2.RIGHT.rotated(-g[3]) * 5.0
		var middle: Vector2 = front + Vector2.DOWN.rotated(-g[3]) * (g[5] * 0.5 + 0.2)
		var a := middle - along
		var b := middle + along
		paths.lines.append({"kind": "path", "points": [a.x, a.y, b.x, b.y]})


func measure(eye: Vector3) -> void:
	var near := [INF, INF, INF]
	var worst := 0.0
	var stops := 0
	var hits := 0
	var pairs := {}
	var total := 0.0
	for frame in 3600:
		walkers.step(0.05, eye)
		for one in walkers.people:
			if one.has("with"): pairs[one.id] = true
			var p: Vector3 = one.at.origin
			var yaw: float = one.at.basis.get_euler().y
			var turn := angle_difference(one.get("last", yaw), yaw)
			worst = maxf(worst, absf(turn))
			one.spin = one.get("spin", 0.0) + turn
			if absf(one.spin) >= TAU:
				if not failed: print("turned a full circle near ", p)
				failed = true
			one.last = yaw
			total += p.distance_to(one.get("prev", p))
			one.prev = p
			if not one.has("mark") or p.distance_to(one.mark) > 1.0:
				one.mark = p
				one.when = frame
				one.spin = 0.0
			elif frame - one.when == 160:
				if stops < 3: print("stalled ", p, " line ", one.line, " s ", one.s)
				stops += 1
			# Check the actual drawn position against each local shape, including across cell boundaries.
			var here := Vector2(p.x, p.z)
			var contact := false
			var rows: PackedFloat32Array = ground._stood
			for x in range(floori((p.x - 1.0) / Footing.BLOCK), floori((p.x + 1.0) / Footing.BLOCK) + 1):
				for z in range(floori((p.z - 1.0) / Footing.BLOCK), floori((p.z + 1.0) / Footing.BLOCK) + 1):
					for i in ground._things.get(Vector2i(x, z), []):
						var k: int = i * 5
						var off := here - Vector2(rows[k], rows[k + 1])
						var gap := off.length() - rows[k + 2] / 1.77
						if is_finite(rows[k + 4]):
							gap = (off.rotated(rows[k + 4]).abs() - Vector2(rows[k + 2], rows[k + 3]) * 0.5).max(Vector2.ZERO).length()
						var kind := 0 if trees.has(i) else 2 if i >= shops and is_finite(rows[k + 4]) else 1
						near[kind] = minf(near[kind], gap)
						if gap < 0.25 and not contact:
							contact = true
							if hits < 2: print("contact ", p, " line ", one.line, " s ", one.s, " object ", rows.slice(k, k + 5))
							hits += 1
	print(eye, " pairs %d, %.0f m, closest edges (tree/other/shop) %s, contacts %d, stalls %d, max turn %.1f deg" % [pairs.size(), total, near, hits, stops, rad_to_deg(worst)])
	if hits or stops or not pairs or total < 2400 or worst > 0.20: failed = true
	if eye == EYES[-1] and near[2] > 1.0: failed = true
