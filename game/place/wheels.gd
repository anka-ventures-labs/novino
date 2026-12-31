extends Node3D
## Story vehicles. The mission host owns when an event begins and ends.
signal won(id: String)
signal lost(id: String, why: String)
signal marked(id: String, n: int, of: int)
signal cornered(id: String)

const Driving := preload("driving.gd")
const Route := preload("wheels_route.gd")
const Ride := Driving.Ride
const PLAYER := preload("res://addons/anka_world/people/player.gd")
const RIVAL := "wheels rival"

var main
var drive
var ride
var data: Dictionary
var anchors: Dictionary
var course: Route
var rival: Ride.Car
var rider
var _tread: Ride.Scooter
var _half: Vector2
var _lean := 0.0
var _side := 0.0
var _s := {}
var _gates := []
var _start: Transform3D
var _last := ""


func setup(sandbox) -> void:
	main = sandbox.main
	drive = main.parts.driving
	ride = main.ride
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/wheels.json"))
	anchors = JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/anchors.json"))


func point(key) -> Vector3:
	if key is Vector3: return key
	var xy: Array = anchors[key].at if key is String else key
	var at := Vector3(xy[0], 0, xy[1])
	var y: float = main.town.footing.floor_height_at(at)
	if is_finite(y): at.y = y
	return at


func route(from_anchor, to_anchor) -> PackedVector3Array:
	return Route.between(main.traffic.net, point(from_anchor), point(to_anchor))


func state() -> Dictionary:
	return _s.duplicate()


func _begin(id: String, folder: String) -> void:
	stop()
	_last = id
	var spec: Dictionary = data[id]
	var path := PackedVector3Array()
	for i in range(1, spec.via.size()): path.append_array(route(spec.via[i-1], spec.via[i]))
	course = Route.new()
	course.build(path, spec.speed, 5.4, 5.5)
	_s = {"id": id, "countdown": 0.0, "time": 0.0, "result": "", "metres": 0.0, "speed": 0.0, "length": course.length}
	rival = Ride.Car.new()
	add_child(rival)
	rival.open(folder, {"probe": false, "pigment": "#d93544" if id == "m8" else "#f6f5f1"})
	_half = Vector2(rival.sheet.size[1], rival.sheet.size[0]) * 0.5
	_lean = 0
	_side = 0


func race(id := "m8") -> String:
	_begin(id, Driving.EVO)
	rider = PLAYER.new()
	add_child(rider)
	rider.open(Driving.PLAYER)
	_tread = Ride.Scooter.new()
	_tread.fit(rival.sheet)
	_side = 0.82
	_start = course.pose(0, -0.82)
	_s.merge({"countdown": 3.0, "n": 0, "of": data[id].gates_m.size(), "progress": 0.0}, true)
	for mark in data[id].gates_m:
		var gate := _gate(course.pose(mark if mark > 0 else course.length))
		_gates.append(gate)
	_s.next = _gates[0].position
	_grid()
	_move(0, 0)
	return id


func _grid() -> void:
	# Ride.set_down sends other traffic away. Hold the grid without evicting it.
	if not ride.seated or not ride.bike: return
	ride.driver.place(_start.origin, _start.basis.get_euler().y)
	ride.car.transform = ride.driver.stand(0)
	ride.lean = 0
	drive._pose_riders(0)


func _gate(pose: Transform3D) -> Node3D:
	var gate := Node3D.new()
	add_child(gate)
	gate.transform = pose
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.12, 2.5, 1.9)
	for side in [-1, 1]:
		for z in [0.0, 0.85]:
			var strip := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(3.5, 0.028, 0.18)
			box.material = mat
			strip.mesh = box
			gate.add_child(strip)
			strip.position = Vector3(1.68 * side, 0.065, z + 0.48)
			strip.rotation.y = -side * 0.28
	return gate


func tick(dt: float) -> void:
	if not _s or _s.result: return
	if _s.countdown > 0:
		_grid()
		_s.countdown = maxf(0, _s.countdown - dt)
		return
	_s.time += dt
	if _s.id == "m8": _race(dt)


func _race(dt: float) -> void:
	var p: Vector3 = main.sandbox.position()
	var progress := course.line.get_closest_offset(p)
	if progress > course.length - 10 and _s.n == 0: progress = 0
	_s.progress = progress
	var factor := clampf(1.0 + (progress - _s.metres) * 0.002, 0.92, 1.065)
	_move(dt, minf(19.5, course.limit[int(_s.metres)] * factor))
	if ride.seated and ride.bike and p.distance_to(_s.next) < 6:
		_gates[_s.n].hide()
		_s.n += 1
		if _s.n < _s.of: _s.next = _gates[_s.n].position
		marked.emit("m8", _s.n, _s.of)
		if not _s: return
		if _s.n == _s.of:
			_finish()
			return
	if _s.metres >= course.length: _finish("beaten")


func _finish(reason := "") -> void:
	_s.result = reason if reason else "won"
	if reason: lost.emit(_s.id, reason)
	else: won.emit(_s.id)


func _clear(pose: Transform3D) -> bool:
	if not main.town.footing.body_clear(pose, _half): return false
	if ride.folder and Ride.Traffic.Contact.overlap(pose, ride.driver.pose, _half, ride._half).depth > 0: return false
	return main.traffic.touched(pose, _half).is_empty()


func _move(dt: float, want: float) -> void:
	var blocks: Dictionary = main.town.footing.blocks
	blocks.erase(RIVAL)
	var speed := move_toward(_s.speed, want, dt * (3.0 if want > _s.speed else 6.5))
	var old := course.pose(_s.metres, _side)
	var pose := old
	# Swept in short increments even when a test advances in large steps.
	var left := speed * dt
	while left > 0 and _s.metres < course.length:
		var step := minf(0.65, left)
		var s := minf(course.length, _s.metres + step)
		var next := course.pose(s, _side)
		if not _clear(next):
			speed = 0
			break
		pose = next
		_s.metres = s
		left -= step
	_s.speed = speed
	_s.at = pose.origin
	var size: Array = rival.sheet.size
	blocks[RIVAL] = {"at": pose.origin + Vector3.UP * size[2] * 0.5, "size": Vector3(size[1], size[2], size[0]), "rotation": pose.basis.get_euler().y}
	drive.story_road = [{"pose": pose, "half": _half, "velocity": -pose.basis.z * speed}]
	var steer := atan(course.turn(_s.metres) * rival.axle)
	if rider:
		_lean = Driving.Fleet.rolling_lean(_lean, old.basis.z.signed_angle_to(pose.basis.z, Vector3.UP), dt, speed)
		pose.basis *= Basis(Vector3.BACK, _lean)
		pose *= _tread.settle(_lean, steer)
	rival.transform = pose
	rival.move(dt, speed, steer)
	if rider: rider.step(dt, {"how": "astride", "at": pose, "car": rival, "pillion": false})
	if main.rig:
		rival.show_at(dt, main.camera, {"awake": true, "daylight": main.rig.day})
		rival.light(main.rig)


func retry() -> String:
	if _last == "m8": return race()
	stop()
	return ""


func stop() -> void:
	if main: main.town.footing.blocks.erase(RIVAL)
	if drive: drive.story_road.clear()
	for part in _gates + [rival, rider]:
		if is_instance_valid(part): part.free()
	rival = null
	rider = null
	_gates.clear()
	_s = {}
	_last = ""
