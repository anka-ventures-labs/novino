extends Node3D
## Story vehicles. The mission host owns when an event begins and ends.
signal won(id: String)
signal lost(id: String, why: String)
signal marked(id: String, n: int, of: int)
signal cornered(id: String)
signal parked(id: String)
signal opened(id: String)
signal landed(at: Vector3, kind: String, on: Variant)

const Driving := preload("driving.gd")
const Route := preload("wheels_route.gd")
const Ride := Driving.Ride
const Astride := preload("astride.gd")
const Props := preload("wheels_props.gd")
const BUS := Driving.FOLDER + "vinfast_vinbus"
const VAN := Driving.FOLDER + "vinfast_ecvan"
const VF7 := Driving.FOLDER + "vinfast_vf7"
const VF9 := Driving.FOLDER + "vinfast_vf9"
const RIVAL := "wheels rival"

var main
var drive
var ride
var data: Dictionary
var anchors: Dictionary
var course: Route
var _loop := PackedVector3Array()
var _delivery := PackedVector3Array()
var _pursuit := PackedVector3Array()
var _lap := 0.0
var saved_chase := {}
var saved_van := {}
var saved_loan := {}
var rival: Ride.Car
## Races that Tú has won since the player last did. Each makes him 4 % slower, up to three: nobody has to lose the same race all night.
var beaten := 0
var rider
var _tread: Ride.Scooter
var _half: Vector2
var _lean := 0.0
var _side := 0.0
var _look_in := 0.0
var _pace := INF
var _s := {}
var _gates := []
var _start: Transform3D
var _last := ""
var _rows := {}
var _cargo := {}
var _serial := 0
var _smashed := 0
var _props := []
var _boots := {}
var _thrown := preload("res://addons/anka_world/weapons/thrown.gd").new()
var _beacon: Node3D
var _escort := ""
var _impact_time := -1.0


func setup(sandbox) -> void:
	main = sandbox.main
	drive = main.parts.driving
	ride = main.ride
	drive.borrowed.connect(_borrowed)
	drive.struck_story.connect(_struck)
	_thrown.bounced.connect(_bounce)
	_thrown.lost.connect(func(item): item.node.free())
	ride.driver.crashed.connect(_impact)
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/wheels.json"))
	anchors = JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/anchors.json"))
	# Mark the loop before a borrowed scooter leaves the previous vehicle
	# across a lane. A parked van must not erase the entire return leg.
	_delivery = route("old_village_edge", "lagoon_gate")
	var via: Array = data.m8.via
	for i in range(1, via.size()): _loop.append_array(route(via[i-1], via[i]))
	via = data.m11.via
	for i in range(1, via.size()):
		_pursuit.append_array(route(via[i-1], via[i]))
		if i == via.size() - 2:
			for j in range(1, _pursuit.size()): _lap += _pursuit[j - 1].distance_to(_pursuit[j])


func point(key) -> Vector3:
	if key is Vector3: return key
	var xy: Array = anchors[key].at if key is String else key
	var at := Vector3(xy[0], 0, xy[1])
	var y: float = main.town.footing.floor_height_at(at)
	if is_finite(y): at.y = y
	return at


func route(from_anchor, to_anchor) -> PackedVector3Array:
	# Turn at the mouth. The nearest lane leads INTO the alley and takes a
	# van around a dead end. The outbound edge is narrower than the van.
	var village: bool = from_anchor is String and from_anchor == "old_village_edge"
	if village and to_anchor is String and to_anchor == "lagoon_gate" and _delivery.size(): return _delivery
	if village: from_anchor = [-1224, 728]
	if to_anchor is String and to_anchor == "old_village_edge": to_anchor = [-1224, 726]
	var points := Route.between(main.traffic.net, point(from_anchor), point(to_anchor))
	if village:
		for i in points.size() - 1:
			var left := 1.4 * (1.0 - smoothstep(30, 42, points[0].distance_to(points[i])))
			# The wall on the right projects into the bend. Give a van
			# room for its rear axle to cut the corner as well.
			left += 0.9 * (1.0 - smoothstep(7, 24, points[i].distance_to(Vector3(-992, 0, 917))))
			if left > 0: points[i] -= points[i].direction_to(points[i+1]).cross(Vector3.UP) * left
	return points


func state() -> Dictionary:
	return _s.duplicate()


func _begin(id: String, folder: String) -> void:
	stop()
	_last = id
	var spec: Dictionary = data[id]
	var path := _loop if id == "m8" else _pursuit.duplicate()
	if id == "m11":
		var end := point("technopark_fountain")
		var kerb := path[-1]
		while path[-1].distance_to(end) < 16: path.remove_at(path.size() - 1)
		path.append(kerb.move_toward(path[-1], 7))
		path.append(end)
	course = Route.new()
	course.build(path, spec.speed, 5.4, 5.5)
	_s = {"id": id, "countdown": 0.0, "time": 0.0, "result": "", "metres": 0.0, "speed": 0.0, "length": course.length}
	rival = Ride.Car.new()
	add_child(rival)
	rival.open(folder, {"probe": false, "pigment": "#d93544" if id == "m8" else "#f6f5f1"})
	_half = Vector2(rival.sheet.size[1], rival.sheet.size[0]) * 0.5
	_lean = 0
	_side = 0
	_look_in = 0.0
	_pace = INF


func race(id := "m8") -> String:
	_begin(id, Driving.EVO)
	rider = Astride.new()
	add_child(rider)
	rider.wear(main.sandbox._wardrobe, "tu")
	_tread = Ride.Scooter.new()
	_tread.fit(rival.sheet)
	_side = 0.82
	# If a car occupies the line, move the pair a few metres along it.
	for offset in range(0, 24, 2):
		var grid := course.pose(offset)
		if not main.traffic.touched(grid, Vector2(1.28, 1.04)) and main.town.footing.body_clear(grid, Vector2(1.28, 1.04)):
			_s.metres = float(offset)
			break
	_start = course.pose(_s.metres, -0.82)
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
	if _thrown.items: _flight(dt)
	for key in _cargo: _carry(key)
	for id in _boots.keys():
		var lid: Node3D = _boots[id]
		lid.rotation.x = move_toward(lid.rotation.x, -1.92, 3.2 * dt)
		if lid.rotation.x < -1.919:
			_boots.erase(id)
			opened.emit(id)
			break
	if not _s or _s.result: return
	if _s.countdown > 0:
		_grid()
		_s.countdown = maxf(0, _s.countdown - dt)
		return
	_s.time += dt
	if _s.id == "m8": _race(dt)
	elif _s.id == "m11": _chase(dt)
	elif _s.id == "m15":
		if _s.load <= 0: _finish("load")
		elif driving(_escort) and main.sandbox.position().distance_to(_s.next) < 18: _finish()


func _race(dt: float) -> void:
	var p: Vector3 = main.sandbox.position()
	var progress := course.line.get_closest_offset(p)
	if progress > course.length - 10 and _s.n == 0: progress = 0
	_s.progress = progress
	var factor := clampf(1.0 + (progress - _s.metres) * 0.002, 0.92, 1.065)
	_move(dt, minf(19.5, course.limit[int(_s.metres)] * factor) * (1.0 - 0.04 * mini(beaten, 3)))
	if ride.seated and ride.bike and p.distance_to(_s.next) < 6:
		_gates[_s.n].hide()
		_s.n += 1
		if _s.n < _s.of: _s.next = _gates[_s.n].position
		marked.emit("m8", _s.n, _s.of)
		if _last != "m8": return
		if _s.n == _s.of:
			_finish()
			return
	if _s.metres >= course.length: _finish("beaten")


func _finish(reason := "") -> void:
	_s.result = reason if reason else "won"
	if _s.id == "m8": beaten = beaten + 1 if reason else 0
	if reason: lost.emit(_s.id, reason)
	else: won.emit(_s.id)


# Match slower traffic before reaching its bumper. Recheck every 0.15 s,
# with the full sweep below still testing each fraction of a metre.
func _traffic_pace() -> float:
	var here := course.pose(_s.metres, _side)
	var pace := INF
	for car in main.traffic.vehicles:
		if car.away: continue
		var pose: Transform3D = main.traffic.pose(car)
		var local := here.affine_inverse() * pose.origin
		if local.z >= 0 or local.length_squared() > 1600: continue
		var ahead := course.pose(minf(course.length, _s.metres + local.length()), _side)
		var side := absf(ahead.basis.x.dot(pose.origin - ahead.origin))
		var along := ahead.basis.z.dot(pose.basis.z)
		var width: float = car.kind.width * absf(along) + car.kind.length * absf(ahead.basis.x.dot(pose.basis.z))
		if side > _half.x + width * 0.5 + 0.1: continue
		var speed := maxf(0, car.v * along)
		var gap := maxf(0, local.length() - _half.y - car.kind.length * 0.5 - 1.2)
		pace = minf(pace, sqrt(speed * speed + 10 * gap))
	return pace


# After waiting, pull out beside the queue. Check the whole lane change and
# the next car length before committing. Keep the normal swept body checks.
func _pass() -> void:
	for side in [0.0, -3.0, 3.0, -5.4, 5.4]:
		if is_equal_approx(_side, side): continue
		var clear := true
		for i in range(1, 13):
			var pose := course.pose(_s.metres, lerpf(_side, side, i / 12.0))
			if not _free_spot(pose, _half):
				clear = false
				break
		if not clear: continue
		for i in range(1, 11):
			if not _free_spot(course.pose(_s.metres + i, side), _half):
				clear = false
				break
		if clear:
			_s.lane = side
			_s.until = _s.metres + 14.0
			return


func _move(dt: float, want: float) -> void:
	_look_in -= dt
	if _look_in <= 0:
		_pace = _traffic_pace()
		_look_in = 0.15
	var blocks: Dictionary = main.town.footing.blocks
	blocks.erase(RIVAL)
	if _s.id == "m11" and want > 0:
		_s.still = _s.still + dt if _s.speed < 0.6 else 0.0
		if _s.still > 1.4 and _side == _s.lane:
			_pass()
			_s.still = 0.0
		if _side != 0 and _s.metres > _s.until and _s.lane != 0:
			if _free_spot(course.pose(_s.metres + 5), _half) and _free_spot(course.pose(_s.metres), _half):
				_s.lane = 0.0
		if _side != _s.lane:
			var next_side: float = move_toward(_side, _s.lane, dt * 2.5)
			if _free_spot(course.pose(_s.metres, next_side), _half):
				_side = next_side
				_look_in = 0.0
			else:
				_s.lane = _side
				_s.until = _s.metres + 3
			want = minf(want, 6)
	want = minf(want, _pace)
	var speed := move_toward(_s.speed, want, dt * (3.0 if want > _s.speed else 6.5))
	var old := course.pose(_s.metres, _side)
	var pose := old
	# Swept in short increments even when a test advances in large steps.
	var left := speed * dt
	while left > 0 and _s.metres < course.length:
		var step := minf(0.65, left)
		var s := minf(course.length, _s.metres + step)
		var next := course.pose(s, _side)
		if not _free_spot(next, _half):
			speed = 0
			break
		pose = next
		_s.metres = s
		left -= step
	if _s.metres >= course.length: speed = 0
	_s.speed = speed
	_s.at = pose.origin
	var size: Array = rival.sheet.size
	blocks[RIVAL] = {"at": pose.origin + Vector3.UP * size[2] * 0.5, "size": Vector3(size[1], size[2], size[0]), "rotation": pose.basis.get_euler().y}
	drive.story_road[RIVAL] = {"pose": pose, "half": _half, "velocity": -pose.basis.z * speed}
	var steer := atan(course.turn(_s.metres) * rival.axle)
	if rider:
		_lean = Driving.Fleet.rolling_lean(_lean, old.basis.z.signed_angle_to(pose.basis.z, Vector3.UP), dt, speed)
		pose.basis *= Basis(Vector3.BACK, _lean)
		pose *= _tread.settle(_lean, steer)
	rival.transform = pose
	rival.move(dt, speed, steer)
	if rider: rider.step(dt, {"how": "astride", "at": pose, "car": rival, "pillion": false, "speed": speed, "helmet": Color("202126")})
	if main.rig:
		rival.show_at(dt, main.camera, {"awake": true, "daylight": main.rig.day})
		rival.light(main.rig)


func retry() -> String:
	if _last == "m8": return race()
	if _last == "m11": return chase()
	if _last == "m15": return escort()
	stop()
	return ""


func stop() -> void:
	saved_van = {}
	saved_loan = {}
	saved_chase = {}
	for item in _thrown.items: item.node.free()
	_thrown.items.clear()
	if is_instance_valid(_beacon): _beacon.free()
	if main: main.town.footing.blocks.erase(RIVAL)
	if drive: drive.story_road.clear()
	for id in _rows:
		var row: Dictionary = _rows[id]
		ride.fleet.claimed.erase(id)
		if row.has("identity"):
			if not ride._returned.has(row.identity): continue
			row = ride._returned[row.identity]
			ride._unpark(row)
		else:
			ride.fleet.standing.erase(row)
			main.town.footing.blocks.erase(id)
		drive.wrecks.release_vehicle(row.id, ride)
		ride.fleet._drop(row.id)
	for cargo in _cargo.values(): cargo.free()
	_cargo.clear()
	_rows.clear()
	_escort = ""
	_smashed = 0
	for part in _gates + _props + [rival, rider]:
		if is_instance_valid(part): part.free()
	rival = null
	rider = null
	course = null
	_tread = null
	_gates.clear()
	_props.clear()
	_boots.clear()
	_s = {}
	_last = ""


func stand(folder: String, at, yaw: float, more := {}) -> String:
	if not FileAccess.file_exists(folder.path_join("sheet.json")): return ""
	var fleet = ride.fleet
	var model: int = fleet.standing_model(folder, main.traffic)
	ride.models = fleet._models
	_serial += 1
	var id: String = more.get("id", "wheels %d" % _serial)
	if _rows.has(id): return id
	# Continue already put this vehicle under its driver. Do not add
	# another one at the original borrowing spot or forget the claim.
	if saved_loan.get("id") == id and saved_loan.identity == ride._identity and ride.folder == folder:
		_rows[id] = {"id": id, "identity": ride._identity, "folder": folder}
		saved_loan = {}
		return id
	var pose := Transform3D(Basis(Vector3.UP, yaw), point(at))
	var size: Array = fleet._sheets[folder].size
	var half := Vector2(size[1], size[0]) * 0.5
	if not _free_spot(pose, half):
		var found := false
		for radius in range(1, 10):
			for i in 12:
				pose.origin = point(at) + Vector3.RIGHT.rotated(Vector3.UP, i * PI / 6) * radius
				if _free_spot(pose, half):
					found = true
					break
			if found: break
		if not found: return ""
	pose.origin.y = main.town.footing.floor_height_at(pose.origin)
	var row := {"story_vehicle": true, "id": id, "at": pose, "folder": folder, "model": model, "empty": true, "awake": false,
		"locked": more.get("locked", folder == VF9 or folder.contains("/bikes/"))}
	if more.has("paint"): row.paint = more.paint
	elif folder == VF9: row.paint = {"pigment": "#f6f5f1"}
	# Ride saves claims on taken vehicles. This is a new mission spawn, even
	# when it reuses the id of a van that was borrowed before a reload.
	fleet.claimed.erase(id)
	_rows[id] = row
	fleet.standing.append(row)
	main.town.footing.blocks[id] = {"at": pose.origin + Vector3.UP * size[2] * 0.5, "size": Vector3(size[1], size[2], size[0]), "rotation": yaw}
	# A stationary obstruction, without closing a lane or evicting traffic.
	drive.story_road[id] = {"pose": pose, "half": half, "velocity": Vector3.ZERO}
	return id


func _free_spot(pose: Transform3D, half: Vector2) -> bool:
	return main.town.footing.body_clear(pose, half) and main.traffic.touched(pose, half).is_empty() and (
		not ride.folder or Ride.Traffic.Contact.overlap(pose, ride.driver.pose, half, ride._half).depth <= 0)


func _borrowed(row: Dictionary) -> void:
	if not _rows.has(row.id): return
	row.identity = ride._identity
	drive.story_road.erase(row.id)


func driving(id: String) -> bool:
	return ride.seated and _rows.has(id) and _rows[id].get("identity") == ride._identity


func vehicle(id: String) -> Transform3D:
	var row: Dictionary = _rows[id]
	if row.has("identity"):
		if ride._identity == row.identity: return ride.car.transform
		return ride._returned[row.identity].axles
	return drive.hulls.axles_of(row.folder, row.at)


func load(id: String) -> bool:
	if not _rows.has(id) or _rows[id].folder not in [VAN, BUS]: return false
	if not loaded(id):
		var rig := Props.speakers()
		_cargo[id] = rig
		add_child(rig)
		_carry(id)
	return true


func _carry(id: String) -> void:
	var pose := vehicle(id)
	if _rows[id].folder == BUS:
		# The rear of the VinBus is 5.475 m behind the axle origin.
		pose = pose.translated_local(Vector3(0, 0.25, 3.52))
	_cargo[id].transform = pose


func loaded(id: String) -> bool:
	return _cargo.has(id)


func loan_state() -> Dictionary:
	for id in ["m.getaway", "m.evo", "m.vf7"]:
		if _rows.has(id) and _rows[id].get("identity") == ride._identity:
			return {"id": id, "identity": ride._identity}
	return saved_loan


# Ride saves the vehicle itself. Keep its link to the speakers too, or
# Continue leaves an empty van here and another loaded one in the village.
func van_state() -> Dictionary:
	if saved_van: return saved_van
	for id in _cargo:
		var identity: String = _rows[id].get("identity", "")
		if identity and (identity == ride._identity or ride._returned.has(identity)):
			return {"id": id, "identity": identity, "load": _s.get("load", 1.0)}
	return {}


func resume_van() -> String:
	var van := saved_van
	saved_van = {}
	if not van: return ""
	# Ride saves the previous car as a returned vehicle, with its own axles.
	var folder: String = ride.folder if ride._identity == van.identity else ride._returned.get(van.identity, {}).get("folder", "")
	if folder not in [VAN, BUS]: return ""
	_rows[van.id] = {"id": van.id, "folder": folder, "identity": van.identity}
	self.load(van.id)
	return van.id


func escort(id := "m15") -> String:
	var path := route("old_village_edge", "lagoon_gate")
	var start := Transform3D(Basis.looking_at(path[0].direction_to(path[1])), path[0])
	if _escort and not driving(_escort): stop()
	var left: float = saved_van.get("load", 1.0)
	var resumed := not saved_van.is_empty()
	if resumed: _escort = resume_van()
	elif _cargo: _escort = _cargo.keys()[0]
	if not _cargo:
		_escort = stand(VAN, start.origin, start.basis.get_euler().y)
		if not _escort: return ""
		self.load(_escort)
	elif not resumed:
		if driving(_escort) and (_last == "m15" or ride.car.position.distance_to(start.origin) < 20):
			if not main.traffic.touched(start, ride._half):
				ride.driver.place(start.origin, start.basis.get_euler().y)
				ride.car.transform = ride.driver.stand(0)
				drive.wrecks.heal("own")
				_carry(_escort)
	_last = id
	_impact_time = -1
	_s = {"id": id, "vehicle": _escort, "load": left, "result": "", "time": 0.0, "next": point("lagoon_gate"), "countdown": 0.0}
	return id


func _impact(hit: Dictionary) -> void:
	var closing: float = hit.closing
	if _last == "m11" and not _s.result and _s.phase == "flee" and closing > 2 and _s.time - _impact_time >= 0.8:
		var local: Vector3 = rival.transform.affine_inverse() * hit.at
		if absf(local.x) <= _half.x + 0.45 and absf(local.z) <= _half.y + 0.45:
			_s.rams += 1
			_impact_time = _s.time
	if not _escort or not driving(_escort) or _s.result or closing < 5 or _s.time - _impact_time < 0.45: return
	_impact_time = _s.time
	_s.load = maxf(0, _s.load - clampf((closing - 3) * 0.055, 0.15, 0.65))


func chase_state() -> Dictionary:
	if saved_chase: return saved_chase
	if _s.get("phase") != "flee" or _s.result: return {}
	return {"state": _s.duplicate(), "side": _side, "impact": _impact_time}


func chase(id := "m11") -> String:
	var resume := saved_chase
	var loan := loan_state()
	_begin(id, VF9)
	# The pursuit removes parked props. Keep the link to a borrowed VF 7.
	if loan.get("id") == "m.vf7" and loan.identity == ride._identity:
		_rows[loan.id] = {"id": loan.id, "identity": loan.identity, "folder": VF7}
	if resume:
		_s = resume.state.duplicate()
		_side = resume.side
		_impact_time = resume.impact
		_move(0, 0)
		return id
	_impact_time = -1
	_s.merge({"phase": "flee", "close": 0.0, "away": 0.0, "rams": 0, "gap": 0.0, "metres": 17.0, "hold": 0.0, "lap": _lap, "still": 0.0, "lane": 0.0, "until": 0.0}, true)
	for offset in range(17, 55, 3):
		if _free_spot(course.pose(offset), _half):
			_s.metres = float(offset)
			break
	_move(0, 0)
	return id


func _chase(dt: float) -> void:
	if _s.phase == "parked": return
	_s.gap = main.sandbox.position().distance_to(_s.at)
	if _s.phase == "flee":
		_s.away = _s.away + dt if _s.gap > 160 else 0.0
		if _s.away > 12:
			_finish("gap")
			return
		# Give him time to pull round a stopped car. Pinning him against
		# a wall indefinitely is neither keeping pace nor winning the chase.
		var blocked: bool = _s.speed < 0.6 and ride.folder != "" and absf(ride.driver.speed()) < 0.5 and Ride.Traffic.Contact.overlap(
			course.pose(_s.metres + 0.75, _side), ride.driver.pose, _half, ride._half).depth > 0
		_s.blocked = _s.get("blocked", 0.0) + dt if blocked else 0.0
		if _s.blocked > 12.0:
			_finish("escaped")
			return
		if _s.gap <= 25 and ride.seated and _s.speed > 0.5 and absf(ride.driver.speed()) > 0.5:
			_s.close += dt
		if _s.metres >= _lap and (_s.close >= 45 or _s.rams >= 3): _s.phase = "braking"
	if _s.phase == "hold":
		_s.hold -= dt
		if _s.hold > 0: return
		_s.phase = "plaza"
	var want := minf(course.limit[int(_s.metres)], sqrt(maxf(0, (course.length - _s.metres) * 9)))
	# Both cars corner alike, so ground lost in one bend could never be won back.
	# Long lifts off while the player is in sight but behind, and flees again when close.
	if _s.phase == "flee" and _s.gap > 22 and _s.gap < 110: want *= 0.78
	_move(dt, 0.0 if _s.phase == "braking" else want)
	if _s.phase == "braking":
		if _s.speed > 0: return
		_s.phase = "hold"
		_s.hold = 1.5
		cornered.emit("m11")
		return
	if _s.metres < course.length - 0.02: return
	if _s.phase == "flee":
		_finish("escaped")
		return
	_park_star()


## The player can reach the fountain before Long. Then Long's car is put where it was going, so that there is only one.
func arrive() -> void:
	if _s.get("phase", "") in ["hold", "plaza"]: _park_star()


func _park_star() -> void:
	main.town.footing.blocks.erase(RIVAL)
	drive.story_road.erase(RIVAL)
	var yaw := course.pose(course.length).basis.get_euler().y
	rival.free()
	rival = null
	_s.phase = "parked"
	_s.speed = 0
	_s.vehicle = stand(VF9, "technopark_fountain", yaw)
	parked.emit(_s.vehicle)


func showcase() -> Array:
	var ids := []
	for i in 5:
		ids.append(stand(Driving.EVO, point("haiau_2") + Vector3((i - 2) * 1.85, 0, 0), PI,
			{"paint": {"pigment": ["#cd2433", "#edb218", "#138883", "#f2f4e7", "#284481"][i]}}))
	ids.append(getaway())
	return ids


func getaway() -> String:
	# On the street side of the trees. From the pavement the first turn
	# out wedges the car between the trunk and the post.
	return stand(VF7, point("haiau_2") + Vector3(9, 0, 4.6), PI / 2, {"id": "m.getaway"})


func _struck(id: String) -> void:
	if not _rows.has(id): return
	var row: Dictionary = _rows[id]
	row.hits = row.get("hits", 0) + 1
	if row.folder.contains("/bikes/") and not row.get("fallen", false):
		# Replace the row so Fleet invalidates its cached distant pose.
		var index: int = ride.fleet.standing.find(row)
		row = row.duplicate()
		_rows[id] = row
		ride.fleet.standing[index] = row
		row.fallen = true
		var fragments := Props.fragments(row.get("paint", {}).get("pigment", "#35373a"), _smashed)
		add_child(fragments)
		fragments.transform = row.at
		_props.append(fragments)
		row.at.origin.y += 0.245
		row.at.basis *= Basis(Vector3.UP, sin(_smashed * 7.1) * 0.13) * Basis(Vector3.BACK, 1.24)
		row.steer = -0.43 + 0.17 * _smashed
		var block: Dictionary = main.town.footing.blocks[id]
		block.size = Vector3(1.18, 0.52, 1.81)
		block.at = row.at.origin + row.at.basis.y.slide(Vector3.UP) * 0.48
		drive.story_road[id] = {"pose": Transform3D(Basis(Vector3.UP, block.rotation), block.at), "half": Vector2(0.59, 0.91)}
		# The fallen bike is wider. It can cover the player's toes, especially
		# when Continue restages two wrecks in a different order.
		var feet = main.town.footing
		if not ride.seated and not feet.room(main.walker.body):
			var out: Vector3 = feet.standing(main.walker.body)
			if out.is_finite() and out.distance_to(main.walker.body) < 3: main.walker.place(out)
		_smashed += 1
		marked.emit("m6", _smashed, 5)
	elif row.folder == VF9 and row.hits == 3:
		var boot := Props.hatch()
		add_child(boot)
		_props.append(boot)
		boot.transform = vehicle(id)
		_boots[id] = boot.get_meta("lid")


func beacon(at) -> Node3D:
	if at == null or (at is Vector3 and not at.is_finite()):
		if is_instance_valid(_beacon): _beacon.free()
		return null
	if not is_instance_valid(_beacon):
		_beacon = Props.marker()
		add_child(_beacon)
	_beacon.position = point(at)
	return _beacon


func throw(from: Vector3, velocity: Vector3, kind: String) -> Dictionary:
	var shape := Props.throwable(kind)
	add_child(shape)
	shape.position = from
	var item := _thrown.throw(Transform3D(Basis(), from), velocity, {"speed": velocity.length(),
		"radius": 0.18 if kind == "cone" else 0.06, "bounce": 0.32, "grip": 0.58, "axis": [0, 1, 0]})
	item.kind = kind
	item.node = shape
	return item


func _flight(dt: float) -> void:
	_thrown.tick(dt, get_world_3d().direct_space_state)
	for item in _thrown.items.duplicate():
		item.node.transform = item.place
		if item.time > 10 or item.state == "gone":
			item.node.free()
			_thrown.drop(item)


func _bounce(item: Dictionary, at: Vector3, speed: float) -> void:
	if main.parts.has("sound") and speed > 1:
		var clip: String = {"stone": "step_stone", "bottle": "cup", "cone": "crunch"}.get(item.kind, "step_stone")
		main.parts.sound.voices.play(clip, minf(82, 63 + speed * 1.5), at)
	if item.get("reported", false): return
	item.reported = true
	var body = item.hit.collider
	landed.emit(at, item.kind, body.get_meta("car") if body.has_meta("car") else body)
