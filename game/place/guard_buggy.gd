extends Node3D
## A short directed approach to the last report. The crew leave on foot
## at the first obstruction, even if a route changed after dispatch.
const Car := preload("res://addons/anka_world/vehicles/car.gd")
const Astride := preload("astride.gd")
const MODEL := "res://assets/cars/vinfast_vf3"
const HALF := Vector2(0.87, 1.65)
const WIDTH := 2.2 # clearance with mirrors, wider than the village alley
var net
var heat
var car := Car.new()
var half := HALF
var rider: Astride
var route := PackedInt32Array()
var metres := 0.0
var stop := 0.0
var speed := 0.0
var crew := false
var sure := 0.0
var block := false
var beacon := StandardMaterial3D.new()
var clock := 0.0
## When the player last drove into it, in the seconds of the sandbox.
var rammed := -INF
var feet


func setup(guards, pose: Transform3D, scooter := false) -> void:
	feet = guards.feet
	net = guards.net
	heat = guards.heat
	global_transform = pose
	add_child(car)
	if scooter:
		car.open("res://assets/bikes/vinfast_evo200", {"pigment": "#305da3", "throws": false})
		car.put(0)
		half = Vector2(car.sheet.size[1], car.sheet.size[0]) * 0.5
		rider = Astride.new()
		add_child(rider)
		rider.dress(guards._dressed("bql_guard"))
		_pose(0.4)
		beacon = box(self, Vector3(0, 0.88, 0.78), Vector3(0.25, 0.055, 0.09), Color("ffb627"))
		beacon.emission_enabled = true
		beacon.emission = Color("ffad08")
		solid(true)
		return
	car.open(MODEL, {"pigment": "#305da3", "throws": false})
	car.put(0)
	box(self, Vector3(0, 1.65, -0.18), Vector3(1.05, 0.075, 0.26), Color("19263d"))
	beacon = box(self, Vector3(0, 1.73, -0.18), Vector3(0.98, 0.095, 0.21), Color("ffb627"))
	beacon.emission_enabled = true
	beacon.emission = Color("ffad08")
	for x in [-0.84, 0.84]:
		box(self, Vector3(x, 0.89, 0), Vector3(0.045, 0.09, 1.64), Color("dcf356"))
	solid(true)


## Neither feet nor wheels go through it. It lifts its own block while it drives, or it would stand in its own way.
func solid(on: bool) -> void:
	if on: feet.blocks[name] = {"at": global_position + Vector3.UP * 0.8, "size": Vector3(half.x * 2.0, 1.6, half.y * 2.0), "rotation": global_rotation.y}
	else: feet.blocks.erase(name)


## Whether a point lies in it, or within `more` metres of it.
func holds(at: Vector3, more := 0.0) -> bool:
	var local := to_local(at)
	return absf(local.x) < half.x + more and absf(local.z) < half.y + more


static func box(parent: Node3D, at: Vector3, size: Vector3, colour: Color) -> StandardMaterial3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return piece(parent, at, mesh, colour)


static func piece(parent: Node3D, at: Vector3, mesh: Mesh, colour: Color) -> StandardMaterial3D:
	var part := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	part.mesh = mesh
	part.material_override = mat
	part.position = at
	parent.add_child(part)
	return mat


static func cone(parent: Node3D, at: Vector3) -> void:
	box(parent, at + Vector3.UP * 0.03, Vector3(0.43, 0.06, 0.43), Color("242732"))
	for i in 5:
		var taper := CylinderMesh.new()
		taper.height = 0.13
		taper.bottom_radius = 0.18 - 0.03 * i
		taper.top_radius = taper.bottom_radius - 0.03
		piece(parent, at + Vector3.UP * (0.125 + i * 0.13), taper, Color("ff5914" if i % 2 == 0 else "fafafa"))


static func horn() -> Node3D:
	var prop := Node3D.new()
	box(prop, Vector3.ZERO, Vector3(0.04, 0.15, 0.05), Color("182339"))
	var bell := CylinderMesh.new()
	bell.bottom_radius = 0.045
	bell.top_radius = 0.14
	bell.height = 0.3
	piece(prop, Vector3(0, 0.105, -0.08), bell, Color("eeeeef"))
	prop.get_child(1).rotation.x = -PI / 2
	var rim := CylinderMesh.new()
	rim.height = 0.025
	rim.top_radius = 0.145
	rim.bottom_radius = 0.145
	piece(prop, Vector3(0, 0.105, -0.23), rim, Color("233551"))
	prop.get_child(2).rotation.x = -PI / 2
	return prop


static func pose_at(streets, lane: int, s: float) -> Transform3D:
	return Transform3D(Basis.looking_at(streets.way(lane, s)), streets.point(lane, s))


static func allowed(rules, pose: Transform3D) -> bool:
	for corner in [Vector3.ZERO, Vector3(-HALF.x, 0, -HALF.y), Vector3(HALF.x, 0, -HALF.y),
			Vector3(-HALF.x, 0, HALF.y), Vector3(HALF.x, 0, HALF.y)]:
		var p: Vector3 = pose * corner
		if not rules.allows_buggy(Vector2(p.x, p.z)): return false
	return true


## At the village entrance each direction has half of a shared carriageway.
## Use the painted lane for connectivity, the swept clearance for the body.
static func fits(streets, lane: int) -> bool:
	var road: Dictionary = streets.lanes[lane]
	return streets.takes(lane, 1.45, "car") and minf(road.clear, road.get("swept", INF)) >= WIDTH


## Trace incoming lanes backwards so route() is only asked for short,
## connected trips. Each forward plan ends before forbidden ground.
static func approach(guards, target: Vector3, variant: int) -> Dictionary:
	var streets = guards.net
	var lanes: Array = []
	for lane in streets.about(target, 32):
		if not fits(streets, lane): continue
		var where: Dictionary = streets.project(lane, target)
		if where.away < 32: lanes.append({"id": lane, "s": where.s, "away": where.away})
	lanes.sort_custom(func(a, b): return a.away < b.away)
	for dest in lanes:
		var start: int = dest.id
		var s: float = dest.s - 32.0 - 10.0 * (variant % 3)
		for depth in 12:
			if s >= 0: break
			var choices := []
			for prev in streets.before(start):
				if fits(streets, prev): choices.append(prev)
			if choices.is_empty(): break
			start = choices[variant % choices.size()]
			s += streets.length(start)
		if s < 0 or (start == dest.id and s >= dest.s): continue
		var pose := pose_at(streets, start, s)
		var far := pose.origin.distance_to(guards.host.position())
		if far < 18 or far > 90 or not guards._hidden(pose.origin): continue
		if not guards.can_park(pose): continue
		var path: PackedInt32Array = streets.route(start, dest.id, 1.45, "car")
		if path.is_empty() or not Array(path).all(func(id): return fits(streets, id)): continue
		var trip := permitted(streets, guards.heat, path, s, dest.s)
		return trip.merged({"pose": pose, "s": s})
	return {}


static func permitted(streets, rules, path: PackedInt32Array, from: float, to: float) -> Dictionary:
	for i in path.size():
		var end: float = to if i == path.size() - 1 else streets.length(path[i])
		var test := from
		while true:
			if not allowed(rules, pose_at(streets, path[i], test)):
				if test == 0 and i > 0:
					return {"path": path.slice(0, i), "stop": streets.length(path[i - 1])}
				return {"path": path.slice(0, i + 1), "stop": maxf(from, test - 1)}
			if test >= end: break
			test = minf(test + 1.0, end)
		from = 0.0
	return {"path": path, "stop": to}


## Only fresh reports extend the approach. Never send a car round a
## long one-way loop when the driver could get there sooner on foot.
func follow(report: Vector3) -> void:
	if not route or net.point(route[-1], stop).distance_to(report) < 6: return
	var ahead: Dictionary = net.nearest(report, -global_basis.z, 12)
	if not ahead or not fits(net, ahead.lane): return
	if ahead.lane == route[0] and ahead.s <= metres: return
	var search = net.seek(route[0], ahead.lane, 1.45, "car")
	if not search.go_on(20) or not search.way: return
	var length: float = ahead.s - metres
	for i in search.way.size() - 1:
		if not fits(net, search.way[i]): return
		length += net.length(search.way[i])
	if length > 85: return
	var trip := permitted(net, heat, search.way, metres, ahead.s)
	route = trip.path
	stop = trip.stop


func drive(dt: float, guards) -> void:
	clock += dt
	beacon.emission_energy_multiplier = 2.2 if fmod(clock, 0.72) < 0.18 else 0.15
	if not route: return
	speed = move_toward(speed, 10.5, 4.5 * dt)
	var left := speed * dt
	solid(false)
	while left > 0 and route:
		var lane := route[0]
		var end: float = stop if route.size() == 1 else net.length(lane)
		var step := clampf(end - metres, 0.0, minf(0.4, left))
		var pose := pose_at(net, lane, metres + step)
		if not guards.can_park(pose, self) or pose.origin.distance_to(guards.host.position()) < 4.0:
			route.clear()
			break
		global_transform = pose
		metres += step
		left -= step
		if metres >= end - 0.001:
			route.remove_at(0)
			metres = 0
	solid(true)
	if not route: speed = 0
	car.move(dt, speed, 0)
	if rider and crew:
		_pose(dt)


func _pose(dt: float) -> void:
	rider.step(dt, {"at": car.global_transform, "car": car, "speed": speed, "helmet": Color("305da3")})


func obstacle() -> Dictionary:
	return {"pose": global_transform, "half": half, "velocity": -global_basis.z * speed}
