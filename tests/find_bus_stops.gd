extends SceneTree
## Looks at the pavement beside every VinBus stop: where one can stand, where the own scooter fits. Prints one line for each.
##
##   sh tools/mac.sh test tests/find_bus_stops.gd
##   sh tools/mac.sh test tests/find_bus_stops.gd -- --water     prints game/data/novino/bus_map.json, the water of the small map of the town

const Town := preload("res://addons/anka_world/streets/town.gd")
const SCOOTER := Vector2(0.45, 1.0)
const BUS := Vector2(1.26, 5.25)


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var town := Town.new()
	root.add_child(town)
	town.open("res://data/town")
	var solids: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/furniture_solids.json"))
	town.footing.furnish(solids.boxes, solids.rounds)
	if OS.get_cmdline_user_args().has("--water"):
		water(town.footing)
		quit()
		return
	var net = town.network()
	var ground = town.footing
	var stops: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/buses.json")).stops
	for i in stops.size():
		var stop: Dictionary = stops[i]
		var lane := int(stop.lane)
		var s := float(stop.s)
		var at: Vector3 = net.point(lane, s)
		var way: Vector3 = net.way(lane, s)
		var right := way.cross(Vector3.UP).normalized()
		var profile := ""
		for n in 32: profile += str(ground.kind(at.x + right.x * n * 0.25, at.z + right.z * n * 0.25))
		var found := []
		for along in [0.0, 1.5, -1.5, 3.0, -3.0, 4.5, -4.5, 6.0, -6.0, 8.0, -8.0]:
			for n in 60:
				var q: Vector3 = at + way * along + right * (1.3 + n * 0.1)
				if ground.kind(q.x, q.z) != ground.RAISED or not ground.room(q, 0.5): continue
				if not ground.gets_out(q, 0.184, 0.2, {}): continue
				found = [along, snappedf(1.3 + n * 0.1, 0.1)]
				break
			if found: break
		var parks := []
		for along in [-7.0, 7.0, -8.5, 8.5, -10.0, 10.0, -12.0, 12.0, -15.0, 15.0]:
			for n in 40:
				var q: Vector3 = at + way * along + right * (1.9 + n * 0.1)
				var pose := Transform3D(Basis.looking_at(way), Vector3(q.x, ground.base(q.x, q.z), q.z))
				if is_nan(ground.floor_height_at(q)) or not ground.body_clear(pose, SCOOTER) or ground.kind(q.x, q.z) != ground.RAISED: continue
				parks = [along, snappedf(1.9 + n * 0.1, 0.1)]
				break
			if parks: break
		var bus: bool = ground.body_clear(Transform3D(Basis.looking_at(way), at), BUS)
		print("STOP %d lane %d w %.1f s %.1f/%.1f off %.1f  %s  feet %s  scooter %s  bus %s  %s" % [i, lane, net.lanes[lane].width, s, net.length(lane),
			Vector2(at.x - stop.at[0], at.z - stop.at[1]).length(), profile, found, parks, bus, stop.get("name", "")])
	quit()


# Rows of ten metres, run by run, and runs that stand over each other as one.
func water(ground) -> void:
	const CELL := 10
	var shown: Rect2 = preload("res://ui/bus_map.gd").KNOWN
	var out := []
	var open := {}
	for z in range(int(shown.position.y), int(shown.end.y), CELL):
		var row := {}
		var start := INF
		for x in range(int(shown.position.x), int(shown.end.x) + CELL, CELL):
			var wet: bool = x < shown.end.x and ground.kind(x + CELL * 0.5, z + CELL * 0.5) == ground.WET
			if wet and is_inf(start): start = x
			elif not wet and not is_inf(start):
				row[Vector2i(int(start), x - int(start))] = true
				start = INF
		for run in row:
			if open.has(run): open[run][3] += CELL
			else: open[run] = [run.x, z, run.y, CELL]
		for run in open.keys():
			if row.has(run): continue
			out.append(open[run])
			open.erase(run)
	out.append_array(open.values())
	print('{"about": "The water of Ocean Park 1 for ui/bus_map.gd, in metres: x, z, width, depth. tests/find_bus_stops.gd -- --water", "water": ', JSON.stringify(out), "}")
