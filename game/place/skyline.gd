extends RefCounted
## How high the town stands round the eye, for water that has no mirror (water.gdshader, open_air). A picture one line high goes once round: in red the tangent
## of the height at which roofs meet the sky, in green how many metres off they are. It is reckoned from the plan of the houses on another thread, and anew
## when the eye has gone some steps, so a frame pays nothing for it.
##
## A second picture of the same kind names the street lamp that shines strongest each way over water: where it is, and in alpha how bright.

const Threads := preload("res://addons/anka_world/threads.gd")
const Web := preload("res://web.gd")
const ROUND := 256
const LAMPS := 512
const STREETS := 256
## How far off lamps still draw a streak, how near water they must stand, and what one throws on a white card one metre off.
const SHINES := 600.0
const BANK := 70.0
const LAMP := 26.0
## The same for streets.
const DOWN := 320.0
const REACH := 1400.0
const STEP := 10.0
const WATER := 9
## What stands on every far shore if no house does: trees.
const TREES := Vector2(0.012, 500.0)
var picture: ImageTexture
var _walls := PackedFloat32Array()      # x, z, x, z, top: one row for each wall
var _stood := Vector3.INF
var _task := -1
var _out := []
var lamps := ImageTexture.create_from_image(Image.create(LAMPS, 1, false, Image.FORMAT_RGBAF))
## The same of all lamps, for wet streets, while `streets` is true.
var over_streets := ImageTexture.create_from_image(Image.create(STREETS, 1, false, Image.FORMAT_RGBAF))
var streets := false
var _heads := PackedVector3Array()
var _all := PackedVector3Array()
var _hung := Vector3.INF
var _hanging := -1
var _seen: Array[Image] = [null, null]
## The first picture's numbers, and for each of its ways how far off the nearest house is that hides a lamp.
var _rim := PackedFloat32Array()
var _hides := PackedFloat32Array()
## A house of this height stands before the head of a street lamp behind it.
const HIDES := 7.5
## The list of houses has only the walls with a front. The map of what lies where knows each whole house, by the metre, but not how high it is: the lowest are about so high.
const HOUSE := 10
const LOW := 6.0
var _lies := PackedByteArray()
var _across := 0
var _corner := Vector2.ZERO
var _house_job := {}
var _hang_pending := []
var _lamp_job := {}


func open(buildings: String) -> void:
	for house: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(buildings)):
		if house.top < 3.0: continue
		for edge: Array in house.fronts: _walls.append_array([edge[0], edge[1], edge[2], edge[3], house.top])
	var empty := Image.create(ROUND, 1, false, Image.FORMAT_RGH if Web.simple() else Image.FORMAT_RGF)
	picture = ImageTexture.create_from_image(empty)


## Every frame. `now` waits for it, for a picture.
func step(eye: Vector3, now := false) -> void:
	_houses(eye, now)
	_lamps(eye, now)


func _houses(eye: Vector3, now: bool) -> void:
	if not Web.threaded():
		_houses_spread(eye, now)
		return
	if _task >= 0 and (now or WorkerThreadPool.is_task_completed(_task)): _take()
	if _task >= 0 or eye.distance_to(_stood) < STEP: return
	_stood = eye
	var walls := _walls
	var out := []
	_out = out
	_task = WorkerThreadPool.add_task(func() -> void: out.assign(_round(walls, Vector2(eye.x, eye.z))))
	if now: _take()


func _houses_spread(eye: Vector3, now: bool) -> void:
	if _house_job.is_empty():
		if eye.distance_to(_stood) < STEP: return
		_stood = eye
		var hides := PackedFloat32Array()
		hides.resize(ROUND)
		hides.fill(REACH)
		var up := PackedFloat32Array()
		up.resize(ROUND * 2)
		for i: int in ROUND:
			up[i * 2] = TREES.x
			up[i * 2 + 1] = TREES.y
		_house_job = {"eye": Vector2(eye.x, eye.z), "i": 0, "up": up, "hides": hides}
	var step_walls := _walls.size() if now else 1500 * 5
	var end := mini(_house_job.i + step_walls, _walls.size())
	_round_slice(_walls, _house_job.eye, _house_job.i, end, _house_job.up, _house_job.hides)
	_house_job.i = end
	if _house_job.i >= _walls.size():
		_out = [_house_job.up, _house_job.hides]
		_house_job = {}
		_apply_houses()


## Whether the sun, or whatever else stands that way, looks over the roofs to the eye.
func open_to(way: Vector3) -> bool:
	if _rim.is_empty(): return true
	return way.y / maxf(Vector2(way.x, way.z).length(), 1e-3) > _rim[posmod(floori(Vector2(way.x, way.z).angle() / TAU * ROUND), ROUND) * 2]


## Whether a house stands before what is there. It is reckoned only every ten metres, and so given some room.
static func _hidden(hides: PackedFloat32Array, eye: Vector3, at: Vector3) -> bool:
	return hides.size() > 0 and hides[posmod(floori(Vector2(at.x - eye.x, at.z - eye.z).angle() / TAU * ROUND), ROUND)] < eye.distance_to(at) - STEP


func hidden(eye: Vector3, at: Vector3) -> bool: return _hidden(_hides, eye, at) or _behind(eye, at)


## Whether the way from the eye goes through a house, low ones too: a step of a metre and a half at a time, but for the last two before the lamp.
func _behind(eye: Vector3, at: Vector3) -> bool:
	if _lies.is_empty(): return false
	var from := Vector2(eye.x, eye.z) - _corner
	var way := Vector2(at.x - eye.x, at.z - eye.z)
	var far := way.length()
	way /= maxf(far, 0.01)
	# Beyond this the line to a high lamp has risen over a low roof.
	var end := minf(far - 2.0, INF if at.y <= LOW else far * (LOW - eye.y) / (at.y - eye.y))
	var down := _lies.size() / _across
	var s := 1.0
	while s < end:
		var p := from + way * s
		if p.x >= 0.0 and p.y >= 0.0 and p.x < _across and p.y < down and _lies[int(p.y) * _across + int(p.x)] == HOUSE: return true
		s += 1.5
	return false


## Tells of the street lamps. `lies` is the map of what lies where in the town and `frame` its corner and size in metres.
func hang(heads: PackedVector3Array, lies: String, frame: Array) -> void:
	_all = heads
	if not Web.threaded():
		_hang_pending = [heads, lies, frame]
		return
	_hanging = WorkerThreadPool.add_task(func() -> void: _load_lies(heads, lies, frame))


func _load_lies(heads: PackedVector3Array, lies: String, frame: Array) -> void:
	var what := Image.new()
	if what.load_webp_from_buffer(FileAccess.get_file_as_bytes(lies)) != OK: return
	what.convert(Image.FORMAT_R8)
	_heads = _by_water(heads, what, frame)
	_across = what.get_width()
	_corner = Vector2(frame[0], frame[1])
	_lies = what.get_data()


# Lamps are near where the eye is, so they are reckoned anew far sooner than houses.
func _lamps(eye: Vector3, now: bool) -> void:
	if not Web.threaded():
		_lamps_spread(eye, now)
		return
	if _hanging < 0 and (_heads.is_empty() or eye.distance_to(_hung) < 1.0): return
	if _hanging >= 0:
		if not now and not WorkerThreadPool.is_task_completed(_hanging): return
		Threads.finish(_hanging)
		_hanging = -1
		if _seen[0]: lamps.update(_seen[0])
		if _seen[1]: over_streets.update(_seen[1])
	if _heads.is_empty() or eye.distance_to(_hung) < 1.0: return
	_hung = eye
	var heads := _heads
	var all := _all if streets else PackedVector3Array()
	var out: Array[Image] = [null, null]
	_seen = out
	var hides := _hides
	_hanging = WorkerThreadPool.add_task(func() -> void:
		out[0] = _brightest(heads, eye, hides, LAMPS, SHINES, 0.12)
		if all.size(): out[1] = _brightest(all, eye, hides, STREETS, DOWN, 0.6))
	if now: _lamps(eye, true)


func _lamps_spread(eye: Vector3, now: bool) -> void:
	if not _hang_pending.is_empty():
		var args := _hang_pending
		_hang_pending = []
		_load_lies(args[0], args[1], args[2])
		if not now: return
	if _heads.is_empty(): return
	if _lamp_job.is_empty():
		if eye.distance_to(_hung) < (1.0 if now else 2.5): return
		_hung = eye
		var rows0 := PackedVector4Array()
		rows0.resize(LAMPS)
		var rows1 := PackedVector4Array()
		if streets: rows1.resize(STREETS)
		_lamp_job = {"eye": eye, "hides": _hides, "i0": 0, "i1": 0, "rows0": rows0, "rows1": rows1, "streets": streets}
	var chunk := maxi(_heads.size(), _all.size()) if now else 256
	if _lamp_job.i0 < _heads.size():
		var end0 := mini(_lamp_job.i0 + chunk, _heads.size())
		_brightest_slice(_heads, _lamp_job.eye, _lamp_job.hides, _lamp_job.i0, end0, LAMPS, SHINES, 0.12, _lamp_job.rows0)
		_lamp_job.i0 = end0
		if not now and _lamp_job.i0 < _heads.size(): return
	if _lamp_job.streets and _lamp_job.i1 < _all.size():
		var end1 := mini(_lamp_job.i1 + chunk, _all.size())
		_brightest_slice(_all, _lamp_job.eye, _lamp_job.hides, _lamp_job.i1, end1, STREETS, DOWN, 0.6, _lamp_job.rows1)
		_lamp_job.i1 = end1
		if not now and _lamp_job.i1 < _all.size(): return
	lamps.update(Image.create_from_data(LAMPS, 1, false, Image.FORMAT_RGBAF, _lamp_job.rows0.to_byte_array()))
	if _lamp_job.streets:
		over_streets.update(Image.create_from_data(STREETS, 1, false, Image.FORMAT_RGBAF, _lamp_job.rows1.to_byte_array()))
	_lamp_job = {}


static func _by_water(heads: PackedVector3Array, what: Image, frame: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for head in heads:
		for i in 24:
			var at := Vector2(head.x, head.z) + Vector2.from_angle(i * TAU / 8.0) * BANK * (i / 8 + 1) / 3.0
			var spot := Vector2i((at - Vector2(frame[0], frame[1])) / Vector2(frame[2], frame[3]) * Vector2(what.get_size()))
			if not Rect2i(Vector2i.ZERO, what.get_size()).has_point(spot) or what.get_pixelv(spot).r8 != WATER: continue
			out.append(head)
			break
	return out


func _brightest(heads: PackedVector3Array, eye: Vector3, hides: PackedFloat32Array, many: int, reach: float, least: float) -> Image:
	var rows := PackedVector4Array()
	rows.resize(many)
	_brightest_slice(heads, eye, hides, 0, heads.size(), many, reach, least, rows)
	return Image.create_from_data(many, 1, false, Image.FORMAT_RGBAF, rows.to_byte_array())


func _brightest_slice(heads: PackedVector3Array, eye: Vector3, hides: PackedFloat32Array, from: int, to: int, many: int, reach: float, least: float, rows: PackedVector4Array) -> void:
	for idx: int in range(from, to):
		var head := heads[idx]
		var far := eye.distance_to(head)
		if far > reach: continue
		var i := posmod(floori(Vector2(head.x - eye.x, head.z - eye.z).angle() / TAU * many), many)
		# Palms and parasols stand before many of them, each time others: a number of the lamp's own says how much is left.
		var power := LAMP * smoothstep(reach, reach * 0.7, far) * lerpf(least, 1.0, fposmod(head.x * 0.37 + head.z * 0.73, 1.0))
		if rows[i].w > 0.0 and eye.distance_to(Vector3(rows[i].x, rows[i].y, rows[i].z)) <= far or _hidden(hides, eye, head) or _behind(eye, head): continue
		rows[i] = Vector4(head.x, head.y, head.z, power)


func close() -> void:
	if _task >= 0: _take()
	if _hanging >= 0: Threads.finish(_hanging)


func _take() -> void:
	Threads.finish(_task)
	_task = -1
	_apply_houses()


func _apply_houses() -> void:
	_rim = _out[0]
	_hides = _out[1]
	# Other lamps are hidden now.
	_hung = Vector3.INF
	var img := Image.create_from_data(ROUND, 1, false, Image.FORMAT_RGF, _rim.to_byte_array())
	if Web.simple(): img.convert(Image.FORMAT_RGH)
	picture.update(img)


static func _round(walls: PackedFloat32Array, eye: Vector2) -> Array:
	var hides := PackedFloat32Array()
	hides.resize(ROUND)
	hides.fill(REACH)
	var up := PackedFloat32Array()
	up.resize(ROUND * 2)
	for i: int in ROUND:
		up[i * 2] = TREES.x
		up[i * 2 + 1] = TREES.y
	_round_slice(walls, eye, 0, walls.size(), up, hides)
	return [up, hides]


static func _round_slice(walls: PackedFloat32Array, eye: Vector2, start: int, end: int, up: PackedFloat32Array, hides: PackedFloat32Array) -> void:
	for i: int in range(start, end, 5):
		var a := Vector2(walls[i], walls[i + 1]) - eye
		if absf(a.x) > REACH or absf(a.y) > REACH: continue
		var b := Vector2(walls[i + 2], walls[i + 3]) - eye
		var from := a.angle() / TAU
		var wide := angle_difference(a.angle(), b.angle()) / TAU
		var many := maxi(1, ceili(absf(wide) * ROUND))
		for k: int in many + 1:
			var share := float(k) / many
			var away := maxf(a.lerp(b, share).length(), 4.0)
			var at := posmod(floori((from + wide * share) * ROUND), ROUND) * 2
			if walls[i + 4] > HIDES: hides[at / 2] = minf(hides[at / 2], away)
			var high := walls[i + 4] / away
			if high <= up[at]: continue
			up[at] = high
			up[at + 1] = away
