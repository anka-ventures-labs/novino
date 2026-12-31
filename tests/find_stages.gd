extends SceneTree
## Finds where in the town each cutscene of story/cutscenes.json has room: a middle near its anchor and a turn, so that everybody stands on open, level ground, the
## camera is outside of walls and sees all of them, and there is a view behind them. And the widest free ground near each anchor, for a fight.
##   sh tools/mac.sh test tests/find_stages.gd
## Prints data/novino/stages.json. Rows with "by": "hand" there are kept by whoever copies it over.
const Town := preload("res://addons/anka_world/streets/town.gd")
var town
var foot
var net


func _initialize() -> void:
	town = Town.new()
	root.add_child(town)
	town.open("res://data/town")
	foot = town.footing
	var solids: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/furniture_solids.json"))
	foot.furnish(solids.boxes, solids.rounds)
	net = town.network()
	var anchors: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/anchors.json"))
	var shots := {}
	for scene in JSON.parse_string(FileAccess.get_file_as_string("res://story/cutscenes.json")).cutscenes:
		for shot in scene.shots:
			var here: String = shot.get("place", scene.place)
			var row := {"people": [], "eyes": []}
			for tag in shot.get("put", {}): row.people.append(at(shot.put[tag]))
			for tag in shot.get("go", {}): row.people.append(at(shot.go[tag]))
			var eye := at(shot.cam.from)
			row.eyes.append(eye)
			if shot.cam.has("dolly"): row.eyes.append(eye + at(shot.cam.dolly))
			row.look = at(shot.cam.to)
			shots.get_or_add(here, []).append(row)
	var out := {}
	for id in anchors:
		var middle := Vector3(anchors[id].at[0], 0, anchors[id].at[1])
		var fight := widest(middle)
		out[id] = {"fight": fight}
		if shots.has(id): out[id].stage = best(middle, shots[id])
		else: out[id].stage = best(middle, [{"people": [Vector3(-0.8, 0, 0), Vector3(0.8, 0, 0)], "eyes": [Vector3(-2, 1.6, 3), Vector3(2, 1.6, 3)], "look": Vector3(0, 1.4, 0)}])
	print("STAGES ", JSON.stringify(out))
	quit()


static func at(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2])


func open(p: Vector3, r: float) -> bool: return foot.room(Vector3(p.x, foot.floor_height_at(p), p.z), r)


func lane(p: Vector3) -> float:
	var near: Dictionary = net.nearest(p, Vector3.ZERO, 12.0)
	return 12.0 if near.is_empty() else (net.point(near.lane, near.s) - p).slide(Vector3.UP).length()


func best(middle: Vector3, rows: Array) -> Array:
	var most := -INF
	var found := []
	for ring in 7:
		for k in (1 if ring == 0 else ring * 6):
			var p := middle + Vector3(ring * 2.5, 0, 0).rotated(Vector3.UP, TAU * k / maxf(ring * 6, 1))
			var ground: float = foot.floor_height_at(p)
			if is_nan(ground) or not open(p, 0.5): continue
			for turn in 24:
				var score := judge(Transform3D(Basis(Vector3.UP, TAU * turn / 24), p), ground, rows) - ring * 0.5
				if score > most:
					most = score
					found = [snappedf(p.x, 0.01), snappedf(p.z, 0.01), snappedf(TAU * turn / 24, 0.0001), snappedf(score, 0.1)]
	return found


func judge(frame: Transform3D, ground: float, rows: Array) -> float:
	var score := minf(lane(frame.origin), 8.0) * 1.2
	for row in rows:
		for person: Vector3 in row.people:
			var p := frame * person
			var y: float = foot.floor_height_at(p)
			if is_nan(y) or not open(p, 0.3): score -= 12.0
			elif absf(y - ground) > 0.06: score -= 4.0 + 20.0 * minf(absf(y - ground), 0.5)
			if lane(p) < 2.2: score -= 3.0
			for eye: Vector3 in row.eyes:
				if foot.hit(frame * eye, p + Vector3.UP * 1.4, 0.05) >= 0: score -= 6.0
		for eye: Vector3 in row.eyes:
			var e := frame * eye
			var y: float = foot.floor_height_at(e)
			if is_nan(y) or not open(e, 0.25): score -= 8.0
			# Something to see: neither a wall at their backs nor nothing at all.
			var way: Vector3 = (frame * row.look - e).slide(Vector3.UP).normalized()
			var far := 120.0
			for d in [8.0, 14.0, 22.0, 35.0, 60.0, 90.0]:
				if foot.hit(e, e + way * d, 0.05) >= 0:
					far = d
					break
			score += 0.0 if far <= 8.0 else 3.0 if far <= 14.0 else 5.0 if far < 100.0 else 3.0
	return score


func widest(middle: Vector3) -> Array:
	var most := -INF
	var found := []
	for ring in 12:
		for k in (1 if ring == 0 else ring * 6):
			var p := middle + Vector3(ring * 3.0, 0, 0).rotated(Vector3.UP, TAU * k / maxf(ring * 6, 1))
			var ground: float = foot.floor_height_at(p)
			if is_nan(ground) or not open(p, 0.5): continue
			var free := 0.0
			for r in [2.0, 3.5, 5.0, 6.5, 8.0, 9.5, 11.0]:
				var fine := true
				for a in 16:
					var q := p + Vector3(r, 0, 0).rotated(Vector3.UP, TAU * a / 16)
					var y: float = foot.floor_height_at(q)
					if is_nan(y) or absf(y - ground) > 0.2 or not open(q, 0.35): fine = false
				if not fine: break
				free = r
			var score := free * 2.0 - ring * 0.7 + minf(lane(p), 9.0) * 0.6
			if score > most:
				most = score
				found = [snappedf(p.x, 0.01), snappedf(p.z, 0.01), free, snappedf(lane(p), 0.1)]
	return found
