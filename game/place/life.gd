extends Node3D
# Everybody else: cars, taxis, motorbikes with their riders, buses on their stops, cars at the kerb and people on foot. Who and how many is
# data/life.json. All else is Atum World's: around, traffic, parked, strollers, buses and fleet in streets/, and people/crowd.gd.
# A model whose folder is not there yet borrows the shape of its fallback at its own size.

const Around := preload("res://addons/anka_world/streets/around.gd")
const Buses := preload("res://addons/anka_world/streets/buses.gd")
const Surroundings := preload("res://addons/anka_world/surroundings.gd")
const Fleet := preload("res://addons/anka_world/streets/fleet.gd")
const Parked := preload("res://addons/anka_world/streets/parked.gd")
const Strollers := preload("res://addons/anka_world/streets/strollers.gd")
const People := preload("res://addons/anka_world/people/people.gd")
const Visitors := preload("res://addons/anka_world/people/visitors.gd")
const Crowd := preload("res://addons/anka_world/people/crowd.gd")
const Web := preload("res://web.gd")
const Shopfronts := preload("shopfronts.gd")
## Metres to which scooters stand before the houses.
const STANDS := 75.0
const FOLDERS := ["res://assets/cars/", "res://assets/bikes/"]

var main
var data: Dictionary
var around := Around.new()
var buses := Buses.new()
var parked := Parked.new()
var strollers := Strollers.new()
var fleet := Fleet.new()
var _reflected := {}
var crowd := Crowd.new()
## Those who stand and look, data/people.json.
var visitors := Visitors.new()
## Models with a folder of their own, for a report.
var real := []
var _level := 0
var _bus := {}
var _depot: Array[Transform3D] = []
var _stands: Array = []
# Cars that stand off the road.
var _lot: Array[Dictionary] = []
# Who sits, sells and talks before shophouses, by tools/dress.py: [pose, x, y, z, turn].
var _company: Array = []
var _guests := []
var _asked := Vector3.INF
var _scooters: Array = []
var _drawn := true
var _settled := 0
# Where a scene is filmed nobody else stands about: the middle and how far, or nothing.
var _set := []
var _models: Array


## Prepare the two groups off the tree while the streets are being dressed.
func read(traffic) -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/life.json"))
	_level = int(data.level)
	crowd.open("res://assets/people")
	_models = the_models()
	fleet.near = data.whole.within
	fleet.drivers = Fleet.people("res://assets/people/rocketbox")
	fleet.setup(traffic, _models)


func setup(place) -> void:
	main = place
	if data.is_empty(): read(main.traffic)
	_drawn = DisplayServer.get_name() != "headless"
	add_child(crowd)
	add_child(visitors)
	# A local library is optional. The path comes only from the local environment, never from a saved game.
	var library = null
	var humans := OS.get_environment("ATUM_HUMANS")
	if humans.is_absolute_path() and FileAccess.file_exists(humans.path_join("library/looks.json")):
		library = People.new(humans.path_join("library"))
	var gathering: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json"))
	Web.defer_visitors(visitors, gathering.rows, "res://assets/people/lookout", main.town.footing, library)
	var models := _models
	fleet.most = int(data.whole.at_most)
	# A whole car has up to 170,000 triangles, drawn again for each shadow map.
	if main.parts.has("finish") and main.parts.finish.finish.middle: fleet.most = 2
	if main.parts.has("finish") and main.parts.finish.finish.cheap: fleet.most = 1
	# One picture of the street for the paint and glass of all vehicles near the eye.
	if main.parts.has("finish"): fleet.mirror = main.parts.finish.finish.mirror
	add_child(fleet)
	var kinds := Fleet.kinds(models)
	around.busy = data.busy
	around.count = int(data.levels[_level])
	around.setup(main.traffic, kinds.filter(func(k): return k.as != "bus"), int(data.seed))
	for tree in main.town.plan.trees: parked.clear.append([Vector3(tree[0], 0, tree[-1]) if tree is Array else Vector3(tree.at[0], 0, tree.at[-1]), 0.5])
	for spot in data.parked.get("clear", {}).get("spots", []): parked.clear.append([Vector3(spot[0], 0, spot[1]), spot[2]])
	for there in Shopfronts.Named.said().values(): for spot in there.get("clear", []): parked.clear.append([Vector3(spot[0], 0, spot[1]), spot[2]])
	# Nobody parks where people cross: x, z, turn and how wide the road is there.
	for row in JSON.parse_string(FileAccess.get_file_as_string("res://data/ground/crossings.json")).rows:
		var over: Vector3 = Basis(Vector3.UP, row[2]) * Vector3(0, 0, row[3] * 0.5)
		for end in [-1.0, 1.0]: parked.clear.append([Vector3(row[0], 0, row[1]) + over * end, 3.0])
	# Nor in the way through the gate of a school.
	for g in JSON.parse_string(FileAccess.get_file_as_string("res://data/finish/grounds.json")).gates: parked.clear.append([Vector3(g.at[0], 0, g.at[-1]), g.wide * 0.5 + 2.5])
	# Nor among tables, stalls and their guests: middle, turn, width along the wall and depth of each group.
	var company := Shopfronts.company(main)
	for g in company.groups:
		for k in [-1.0, 0.0, 1.0]: parked.clear.append([Vector3(g[0], 0, g[2]) + Basis(Vector3.UP, g[3]) * Vector3(k * maxf(g[4] - g[5], 0.0) * 0.5, 0, 0), g[5] * 0.5])
	var standing := kinds.filter(func(k): return k.as == "car" and not k.has("use"))
	var bikes := kinds.filter(func(k): return k.as == "motorcycle")
	var all: float = bikes.reduce(func(sum, k): return sum + k.share, 0.0)
	standing.append_array(bikes.map(func(k): return k.merged({"share": data.parked.bikes * k.share / all}, true)))
	_cars_there(standing, models)
	parked.mixed = float(data.parked.mixed)
	parked.ways = data.parked.ways
	parked.setup(main.traffic.net, main.town.footing, int(data.seed), data.parked.share, standing)
	if main.parts.has("finish") and main.parts.finish.finish.how:
		# Four marked bays put a wheel through a garden wall. Back those
		# scooters out on the pavement, keeping their numbers for old saves.
		const BACK := {782.758: 0.65, 784.152: 0.55, -211.517: 0.45, -115.851: 0.8}
		for row in main.parts.finish.finish._things.get("scooter", []):
			if BACK.has(row[0]):
				var move: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, row[3]) * BACK[row[0]]
				row = row.duplicate()
				row[0] += move.x
				row[2] += move.z
			_stands.append(row)
	if main.parts.has("garage"): _stands = _stands + main.parts.garage.scooters
	# Who sits and sells before the shops, where a table or a cart stands for them: shopfronts.gd.
	_company = company.people
	# Twenty places in the rows, shared out as the traffic is.
	for k in bikes: for n in roundi(20.0 * k.share / all): _scooters.append(k)
	if bikes.is_empty(): _stands = []
	_bus = kinds.filter(func(k): return k.as == "bus")[0]
	var street: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ground/set.json"))
	for row in street.get("buses", []): _depot.append(Transform3D(Basis(Vector3.UP, row[2]), Vector3(row[0], 0, row[1])))
	pavement(main.town.footing, street.set, main.parts.finish.finish.book if main.parts.has("finish") else {}, company.groups)
	strollers.count = int(data.walkers)
	strollers.far = data.get("walkers_within", 100.0)
	strollers.cast = maxi(1, crowd.people.size())
	strollers.tints = data.clothes.map(func(c): return Color(Color(c), 0.35))
	strollers.travel = func(who): return crowd.travel("walk", who) if who < crowd.people.size() else 1.3
	strollers.unseen = main.unseen
	strollers.blocked = _taken
	if "avoid_furniture" in strollers: strollers.set("avoid_furniture", true)
	strollers.setup(footways(), main.town.footing, int(data.seed))
	buses.unseen = main.unseen
	if not buses.setup(main.traffic, kinds.filter(func(k): return k.as == "bus")[0], JSON.parse_string(FileAccess.get_file_as_string("res://data/buses.json")).stops, int(data.bus.count), data.bus.stands, int(data.seed)):
		push_error("The town is newer than data/buses.json. Run tools/buses.gd")


# This isolated 6.4 m path crosses the school carriageway. Neither end has a
# pavement link. As a normal path it supplies two spawn points but no exit.
# Keep the crossing geometry and let Strollers exclude it from spawning.
static func footways() -> Dictionary:
	var paths: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/paths.json"))
	for row in paths.lines:
		var xy: Array = row.points
		if row.kind == "path" and xy.size() == 8 and Vector2(xy[0], xy[1]).distance_to(Vector2(-1028.14, 52.0)) < 0.1 and Vector2(xy[-2], xy[-1]).distance_to(Vector2(-1022.49, 48.98)) < 0.1:
			row.kind = "crossing"
	return paths


# main.gd has already furnished the town from tools/furniture.py. Add only what came later.
static func pavement(ground, street: Dictionary, book: Dictionary, groups: Array) -> void:
	var rounds := []
	var boxes := []
	for kind in ["lamp_low", "lamp_park"]:
		for p in street.get(kind, []): rounds.append([p[0], p[2], 0.09])
	# tools/dress.py copies each kind from ground first, then appends the school and garden trees.
	if book.has("plants_at"):
		var planted: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ground/plants.json")).kinds
		var plants: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/green.json")).plants
		var rows := FileAccess.get_file_as_bytes("res://data/finish/plants.bin").to_float32_array()
		for kind in book.plants_at:
			var part: Array = book.plants_at[kind]
			var tree: Dictionary = plants[kind]
			if tree.height < 3.0: continue
			for i in range(int(part[0] + planted.get(kind, [0, 0])[1]), int(part[0] + part[1])):
				rounds.append([rows[i * 5], rows[i * 5 + 2], tree.get("bole", 0.18) * rows[i * 5 + 4]])
		for g in groups: boxes.append([g[0], g[2], g[4] * 0.5, g[5] * 0.5, g[3]])
	ground.furnish(boxes, rounds)


# Cars on the paving before shops, and those that a photograph shows. Each spot always has the same car.
func _cars_there(kinds: Array, models: Array) -> void:
	var cars := kinds.filter(func(k): return k.as == "car")
	if cars.is_empty(): return
	var total := 0.0
	for k in cars: total += k.share
	var rows: Array = data.get("stands", {}).get("rows", []).map(func(r): return [r[0], r[1], deg_to_rad(r[2])] + r.slice(3))
	if main.parts.has("finish") and main.parts.finish.finish.how:
		for r in main.parts.finish.finish._things.get("car", []): rows.append([r[0], r[2], r[3]])
	if main.parts.has("garage"): rows.append_array(main.parts.garage.cars)
	for i in rows.size():
		var row: Array = rows[i]
		var kind: Dictionary = {}
		if row.size() > 3:
			# The last of its kind in the list: a VF 9 from the showroom comes after the one that drives.
			for k in cars:
				if models[k.model].folder.get_file() == row[3]: kind = k
		var dice := absi(hash(i * 5381 + 11)) % 10007 / 10007.0 * total
		for k in cars:
			if kind: break
			dice -= k.share
			if dice <= 0.0: kind = k
		if not kind: kind = cars[0]
		var spot := Vector3(row[0], 0, row[1])
		# Those that a rule has set stood up to half a metre in the lane here and there, and no bus came past. The photographed ones stay where they are.
		if row.size() == 3: spot = Parked.make_way(main.traffic.net, main.town.footing, Transform3D(Basis(Vector3.UP, row[2]), spot), Vector2(kind.width, kind.length) * 0.5).origin
		if not spot.is_finite(): continue
		var y: float = main.town.footing.floor_height_at(spot)
		_lot.append({"kind": kind, "at": Transform3D(Basis(Vector3.UP, row[2]), Vector3(spot.x, (main.parts.garage.FLOOR if main.parts.has("garage") else 0.0) if is_nan(y) else y, spot.z))})
		if row.size() > 4: _lot[-1].paint = {"pigment": row[4], "metal": 0.4, "flake": 0.5}
	main.traffic.stand(_lot.map(func(c): return {"pose": c.at, "half": Vector2(c.kind.width, c.kind.length) * 0.5}))


# How much of its full number something has at this hour.
func _share(what: String) -> float:
	var line: Array = data.get("hours", {}).get(what, [[0, 1], [24, 1]])
	for i in line.size() - 1:
		if main.hour <= line[i + 1][0]: return remap(main.hour, line[i][0], line[i + 1][0], line[i][1], line[i + 1][1])
	return line[-1][1]


func _numbers() -> void:
	around.count = roundi(data.levels[_level] * _share("traffic"))
	strollers.count = roundi(data.walkers * _share("walkers"))


# data/life.json as streets/fleet.gd wants it: one model for each row that drives.
func the_models() -> Array:
	var plates := {}
	for name in ["private", "trade", "motorcycle", "showroom"]: plates[name] = Fleet.plates("res://data/plates/" + name)
	var out := []
	# How much of the private cars other makes are is one number, `others` in the data.
	var ours := 0.0
	var theirs := 0.0
	var private: Array = data.moving.filter(func(row): return row.get("as", "car") == "car" and not row.has("use"))
	for row in private:
		if row.model.begins_with("vinfast_"): ours += row.share
		else: theirs += row.share
	var scale: float = 0.0 if theirs <= 0.0 else ours * data.others.share / (1.0 - data.others.share) / theirs
	for row in private: if not row.model.begins_with("vinfast_"): row.share *= scale
	var weights := _bikes()
	for row in data.moving + [data.bus]:
		var sort: String = row.get("as", "car")
		var folders := [_folder(row.model)] if sort != "motorcycle" else weights.keys()
		# Another make that this copy of the game does not carry.
		if folders == [""] and not data.models.has(row.model): continue
		for folder: String in folders:
			var model := {"folder": folder, "as": sort, "share": row.get("share", 0.0) * weights.get(folder, 1.0)}
			for key in ["use", "roads"]:
				if row.has(key): model[key] = row[key]
			model.merge(data.driving[sort])
			if row.has("route"):
				var sign := Image.new()
				if sign.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/" + row.route)) == OK: model.shows = {"route": sign}
			if folder == "":
				var size: Array = data.models[row.model]
				model.merge({"folder": FOLDERS[0] + data.fallback[sort], "size": size.slice(0, 3), "axles": size[3]}, true)
			elif sort != "motorcycle": real.append(row.model)
			var own: Dictionary = Fleet.Car.sheet_of(model.folder)
			model.paints = [row.paint] if row.has("paint") else data.bike_paints if sort == "motorcycle" and not own.has("paints") else Fleet.paints_of(own) if folder != "" and own.has("paints") else data.car_paints
			var not_these: Array = data.others.two_wheelers.without.get(folder.get_file(), [])
			if not_these: model.paints = own.paints.keys().filter(func(name): return not not_these.has(name)).map(func(name): return own.paints[name])
			model.merge(plates["motorcycle" if sort == "motorcycle" else row.get("plate", "trade" if row.has("use") else "private")])
			if sort == "motorcycle": model.riders = data.riders.merged({"cast": maxi(1, crowd.people.size()), "helmets": data.helmets, "clips": crowd.people[0].clips.keys() if crowd.people else []})
			out.append(model)
	return out


# Where it lies, if tools/vehicles/far.py has made its light copy too. A street full of whole bodies would stop the game.
func _folder(id: String) -> String:
	var at: String = FOLDERS[0] + id
	if not FileAccess.file_exists(at + "/sheet.json") or Fleet.Car.Folder.wrong(at) != "": return ""
	# A taxi may bring only what it has more than the car it is.
	return at if FileAccess.file_exists(Fleet.Car.Folder.files(at, "far.glb.bin")[0]) else ""


# Whatever two-wheelers there are, by folder: how much of all of them each kind is. `others.two_wheelers` in the data says how many are not VinFast's.
func _bikes() -> Dictionary:
	var how: Dictionary = data.others.two_wheelers
	var ours := []
	var theirs := {}
	for name in DirAccess.get_directories_at(FOLDERS[1]):
		if not FileAccess.file_exists(FOLDERS[1] + name + "/far.glb.bin"): continue
		if name.begins_with("vinfast_"): ours.append(name)
		elif how.models.has(name): theirs[name] = float(how.models[name])
	var out := {}
	var total: float = theirs.values().reduce(func(a, b): return a + b, 0.0)
	var rest: float = how.share if theirs and ours else 1.0 if theirs else 0.0
	for name in ours: out[FOLDERS[1] + name] = (1.0 - rest) / ours.size()
	for name in theirs: out[FOLDERS[1] + name] = rest * theirs[name] / total
	real.append_array(out.keys())
	return out if out else {FOLDERS[1] + data.fallback.motorcycle: 1.0}


func in_the_way() -> Array:
	return strollers.on_the_road()


# For a picture, what near cars mirror is taken once more when the light has settled: driving.gd does the same for the player's.
func lit(sun_height: float) -> void:
	if not main.capturing: return
	_settled += 1
	if _settled != 3: return
	var mirror = main.parts.finish.finish.mirror if main.parts.has("finish") else null
	if not mirror: return
	for car in fleet.cars.values(): if is_instance_valid(car): mirror.offer(car.global_position + Vector3.UP * 1.75)
	if main.ride and main.ride.seated: mirror.offer(main.ride.car.global_position + Vector3.UP * 1.75)
	mirror.about(main.camera.position, sun_height, true)


func view(_row: Dictionary) -> void: _settled = 0


## The simulation without its picture.
func think(dt: float, eye: Vector3) -> void:
	if dt <= 0.0: return
	_numbers()
	around.step(dt, eye)
	buses.step(dt)
	if parked.follow(eye):
		_park(eye)
		main.traffic.stand(parked.news(), true)
	strollers.step(dt, eye, main.traffic)


func step(dt: float, eye: Vector3) -> void:
	if not _drawn: return
	visitors.step(dt, eye)
	fleet.eyes = main.ride.car.mirrors.eyes() if main.ride and main.ride.car.mirrors else []
	fleet.show_at(dt, main.camera, {"daylight": main.rig.day, "rain": main.rain})
	_reflect()
	if crowd.people:
		var here: Array = strollers.people.filter(func(one): return not _filmed(one.at.origin)) + _seated(dt, eye)
		# Street fights pause the town. Keep passing walkers outside the ring
		# in the picture instead of freezing them between the fighters.
		if main.sandbox and main.sandbox.street.state:
			var ring: Array = main.sandbox.street.ground
			var centre := Vector2(ring[0], ring[1])
			here = here.filter(func(one): return centre.distance_to(Vector2(one.at.origin.x, one.at.origin.z)) > ring[2])
		# Whoever is near has a face of their own.
		var faces = main.sandbox.strangers if main.sandbox else null
		if faces:
			faces.step(dt, eye, here, fleet)
			here = here.filter(func(one): return not faces.has(one))
		crowd.show_people(eye, here + (fleet.riders.filter(func(one): return not faces.has(one)) if faces else fleet.riders))


# A street-wide MultiMesh intersects all six faces of the paint probe. Keep it for the eye and the
# rear-view mirrors. Give the probe the same vehicles with individual bounds, so Godot culls each face.
func _reflect() -> void:
	var probe := fleet.mirror
	if not probe or not fleet.distant or not main.parts.finish.finish.middle: return
	# Once the probe has finished, the next capture will put the current fleet here again.
	if probe.whole(): return
	var extent := Vector3.ONE * probe.max_distance
	var reach := AABB(probe.global_position - extent, extent * 2.0)
	for model: Dictionary in fleet.distant.models.values():
		var source: MultiMeshInstance3D = model.node
		# The regular far batch and the reflection-only copy of the nearer batch use this same mesh.
		# OTHERS as on the nearer batch: the camera that looks back while a car reverses leaves out all that is on LAYER alone.
		source.layers = Surroundings.LAYER | Surroundings.OTHERS
		if model.low: model.low.visible = false
		var pool: Array = _reflected.get_or_add(source, [])
		var box := source.multimesh.mesh.get_aabb()
		var used := 0
		for row in model.kept.rows + model.rows + model.kept.mids + model.mids:
			var at: Transform3D = row[0]
			var bounds := at * box
			if not reach.intersects(bounds): continue
			if used == pool.size():
				var copy := fleet.distant._twin(source, source.multimesh.mesh)
				copy.layers = Surroundings.PAINT
				copy.multimesh.instance_count = 1
				pool.append(copy)
			var node: MultiMeshInstance3D = pool[used]
			node.visible = true
			node.custom_aabb = bounds
			node.multimesh.set_instance_transform(0, at)
			node.multimesh.set_instance_custom_data(0, Fleet.Distant.told(row))
			used += 1
		for i in range(used, pool.size()): pool[i].visible = false


## Passers-by and parked things leave this much room for a scene. Without a place all of them are back.
func hush(at := Vector3.INF, room := 0.0) -> void:
	_set = [at, room] if at.is_finite() else []
	_asked = Vector3.INF
	for one in visitors.people: one.visible = not _filmed(one.position)
	if _set: for v in main.traffic.touched(Transform3D(Basis(), at), Vector2.ONE * room): main.traffic.send_off(v)


func _filmed(at: Vector3) -> bool: return not _set.is_empty() and Vector2(at.x - _set[0].x, at.z - _set[0].z).length() < _set[1]


# Each always is the same person. By night most have gone home.
func _seated(dt: float, eye: Vector3) -> Array:
	if _asked.distance_to(eye) > 4.0:
		_asked = eye
		_guests.clear()
		var late: bool = main.hour > 22.5 or main.hour < 6.0
		for i in _company.size():
			var row: Array = _company[i]
			var at := Vector3(row[1], row[2], row[3])
			var dice := absi(hash(i * 7919))
			if at.distance_to(eye) > 70.0 or late and dice % 5 or _filmed(at): continue
			var who := dice / 1000 % crowd.people.size()
			# Nobody shares a table with their twin.
			for k in crowd.people.size():
				if not _guests.any(func(one): return one.who == (who + k) % crowd.people.size() and one.at.origin.distance_to(at) < 5.0):
					who = (who + k) % crowd.people.size()
					break
			if not crowd.people[who].clips.has(row[0]): continue
			# At each table in front of a café one drinks and the other only sits there. Half of those drink too.
			var does: String = "sit_eat" if row[0] == "sit" and dice / 13 % 2 and crowd.people[who].clips.has("sit_eat") else row[0]
			_guests.append({"id": -1 - i, "who": who, "at": Transform3D(Basis(Vector3.UP, row[4]), at), "clip": does, "phase": dice % 101 / 101.0, "helmet": false, "tint": strollers.tints[dice / 7 % strollers.tints.size()]})
	for one in _guests: one.phase = fmod(one.phase + dt / maxf(crowd.people[one.who].clips[one.clip].seconds, 0.1), 1.0)
	return _guests


# Parked cars are solid for whoever is on foot or drives into them.
func _park(eye: Vector3) -> void:
	var blocks: Dictionary = main.town.footing.blocks
	for key in blocks.keys():
		if key is String and key.begins_with("parked "): blocks.erase(key)
	# A borrowed vehicle stays claimed and Ride owns its parked returns.
	if main.sandbox: fleet.standing = fleet.standing.filter(func(row): return row.get("returned", false) or row.get("story_vehicle", false))
	else: fleet.standing.clear()
	# Buses that stand in their depot, by tools/furniture.py.
	for i in _depot.size():
		var at: Transform3D = _depot[i]
		if at.origin.distance_to(eye) > 320.0: continue
		var id := "parked bus %d" % i
		fleet.standing.append({"id": id, "model": _bus.model, "at": at, "awake": false})
		if at.origin.distance_to(eye) < 95.0: blocks[id] = {"at": at.origin + Vector3.UP * 1.5, "size": Vector3(_bus.width, 3.0, _bus.length), "rotation": at.basis.get_euler().y}
	# Scooters in rows before the houses, by tools/dress.py.
	for i in _stands.size():
		var at := Transform3D(Basis(Vector3.UP, _stands[i][3]), Vector3(_stands[i][0], _stands[i][1], _stands[i][2]))
		if at.origin.distance_to(eye) > STANDS: continue
		var id := "parked scooter %d" % i
		if main.sandbox and fleet.claimed.has(id): continue
		fleet.standing.append({"id": id, "model": _scooters[i * 7 % _scooters.size()].model, "at": at, "awake": false, "lean": 0.14, "empty": true})
		if at.origin.distance_to(eye) < 60.0: blocks[id] = {"at": at.origin + Vector3.UP * 0.6, "size": Vector3(0.7, 1.2, 1.85), "rotation": at.basis.get_euler().y}
	for i in _lot.size():
		var car: Dictionary = _lot[i]
		var off: float = car.at.origin.distance_to(eye)
		if off > 260.0: continue
		var id := "parked lot %d" % i
		if main.sandbox and fleet.claimed.has(id): continue
		var stands := {"id": id, "model": car.kind.model, "at": car.at, "awake": false}
		if car.has("paint"): stands.paint = car.paint
		fleet.standing.append(stands)
		if off < 95.0: blocks[id] = {"at": car.at.origin + Vector3.UP * 0.8, "size": Vector3(car.kind.width, 1.6, car.kind.length), "rotation": car.at.basis.get_euler().y}
	for car in parked.cars:
		var row := {"id": "parked " + car.id, "model": car.kind.model, "at": car.at, "awake": false}
		if main.sandbox and fleet.claimed.has(row.id): continue
		# On its side stand, and nobody on it.
		if car.kind.as == "motorcycle": row.merge({"lean": 0.14, "empty": true})
		fleet.standing.append(row)
		if car.at.origin.distance_to(eye) < 95.0:
			blocks[row.id] = {"at": car.at.origin + Vector3.UP * 0.8, "size": Vector3(car.kind.width, 1.6, car.kind.length), "rotation": car.at.basis.get_euler().y}
	if _set: fleet.standing = fleet.standing.filter(func(row): return row.get("returned", false) or row.get("story_vehicle", false) or not _filmed(row.at.origin))


func _taken(at: Vector3) -> bool:
	# Passers-by go round a scene.
	if _filmed(at): return true
	if main.town.footing.taken(at, 0.35): return true
	return main.state() == "foot" and Vector2(at.x - main.walker.body.x, at.z - main.walker.body.z).length() < 0.6


## The curtain has already given parked.follow time to place the cars.
## Give passers-by the same number of chances as Strollers.fill, spread
## over frames. Show the new traffic and the crowd before the fade.
func arrival(eye: Vector3) -> void:
	_numbers()
	var until := Time.get_ticks_usec() + 16000
	around._leave(eye, true)
	for i in around.count * 6:
		if around.mine.size() >= around.count: break
		around._one(eye, 12.0, around.far, false)
		if Time.get_ticks_usec() >= until:
			await get_tree().process_frame
			until = Time.get_ticks_usec() + 16000
	_park(eye)
	main.traffic.stand(parked.news(), true)
	await get_tree().process_frame
	strollers._leave(eye, true)
	until = Time.get_ticks_usec() + 16000
	for i in strollers.count * 5:
		if strollers.people.size() >= strollers.count: break
		strollers._one(eye, 6.0, strollers.far, false)
		if Time.get_ticks_usec() >= until:
			await get_tree().process_frame
			until = Time.get_ticks_usec() + 16000
	await get_tree().process_frame
	step(0.0, eye)


func fill(eye: Vector3) -> void:
	_numbers()
	around.fill(eye)
	parked.follow(eye, true)
	_park(eye)
	main.traffic.stand(parked.news(), true)
	strollers.fill(eye)
	if not main.capturing: return
	fleet.prepare()
	# Time enough for them to spread out as they would, and for the wheels to turn.
	for i in 240:
		buses.step(1.0 / 20)
		if main.ride and main.ride.seated: main.traffic.step(1.0 / 20, main.on_the_road() + main.ride.driver.seen())
		else: main.traffic.step(1.0 / 20, main.on_the_road())
		strollers.step(1.0 / 20, eye, main.traffic)
	# A picture shows whole cars where a player sees them, not the copies that stand there until their turn comes.
	for i in 4: step(1.0 / 60, eye)
	fleet.complete(main.camera, {"daylight": main.rig.day, "rain": main.rain})
	_reflect()


func act(id: String) -> bool:
	if id != "traffic": return false
	_level = (_level + 1) % data.levels.size()
	_numbers()
	main.hud.tell("world.traffic_near" if around.count else "world.no_traffic", {"n": around.count})
	return true
