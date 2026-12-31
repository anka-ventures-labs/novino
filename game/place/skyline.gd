extends RefCounted
## How high the town stands round the eye, for water that has no mirror (water.gdshader, open_air). A picture one line high goes once round: in red the tangent
## of the height at which roofs meet the sky, in green how many metres off they are. It is reckoned from the plan of the houses on another thread, and anew
## when the eye has gone some steps, so a frame pays nothing for it.
##
## A second picture of the same kind names the street lamp that shines strongest each way over water: where it is, and in alpha how bright.

const Threads := preload("res://addons/anka_world/threads.gd")
const ROUND := 256
const LAMPS := 512
## How far off lamps still draw a streak, how near water they must stand, and what one throws on a white card one metre off.
const SHINES := 600.0
const BANK := 70.0
const LAMP := 26.0
const REACH := 1400.0
const STEP := 10.0
const WATER := 9
## What stands on every far shore if no house does: trees.
const TREES := Vector2(0.012, 500.0)
var picture: ImageTexture
var _walls := PackedFloat32Array()      # x, z, x, z, top: one row for each wall
var _stood := Vector3.INF
var _task := -1
var _out: Array[Image] = [null]
var lamps := ImageTexture.create_from_image(Image.create(LAMPS, 1, false, Image.FORMAT_RGBAF))
var _heads := PackedVector3Array()
var _hung := Vector3.INF
var _hanging := -1
var _seen: Array[Image] = [null]


func open(buildings: String) -> void:
	for house: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(buildings)):
		if house.top < 3.0: continue
		for edge: Array in house.fronts: _walls.append_array([edge[0], edge[1], edge[2], edge[3], house.top])
	picture = ImageTexture.create_from_image(Image.create(ROUND, 1, false, Image.FORMAT_RGF))


## Every frame. `now` waits for it, for a picture.
func step(eye: Vector3, now := false) -> void:
	_lamps(eye, now)
	if _task >= 0 and (now or WorkerThreadPool.is_task_completed(_task)): _take()
	if _task >= 0 or eye.distance_to(_stood) < STEP: return
	_stood = eye
	var walls := _walls
	var out: Array[Image] = [null]
	_out = out
	_task = WorkerThreadPool.add_task(func() -> void: out[0] = _round(walls, Vector2(eye.x, eye.z)))
	if now: _take()


## Tells of the street lamps. `lies` is the map of what lies where in the town and `frame` its corner and size in metres.
func hang(heads: PackedVector3Array, lies: String, frame: Array) -> void:
	_hanging = WorkerThreadPool.add_task(func() -> void: _heads = _by_water(heads, lies, frame))


# Lamps are near where the eye is, so they are reckoned anew far sooner than houses.
func _lamps(eye: Vector3, now: bool) -> void:
	if _hanging < 0 and (_heads.is_empty() or eye.distance_to(_hung) < 1.0): return
	if _hanging >= 0:
		if not now and not WorkerThreadPool.is_task_completed(_hanging): return
		Threads.finish(_hanging)
		_hanging = -1
		if _seen[0]: lamps.update(_seen[0])
	if _heads.is_empty() or eye.distance_to(_hung) < 1.0: return
	_hung = eye
	var heads := _heads
	var out: Array[Image] = [null]
	_seen = out
	_hanging = WorkerThreadPool.add_task(func() -> void: out[0] = _brightest(heads, eye))
	if now: _lamps(eye, true)


static func _by_water(heads: PackedVector3Array, lies: String, frame: Array) -> PackedVector3Array:
	var what := Image.new()
	if what.load_webp_from_buffer(FileAccess.get_file_as_bytes(lies)) != OK: return PackedVector3Array()
	what.convert(Image.FORMAT_R8)
	var out := PackedVector3Array()
	for head in heads:
		for i in 24:
			var at := Vector2(head.x, head.z) + Vector2.from_angle(i * TAU / 8.0) * BANK * (i / 8 + 1) / 3.0
			var spot := Vector2i((at - Vector2(frame[0], frame[1])) / Vector2(frame[2], frame[3]) * Vector2(what.get_size()))
			if not Rect2i(Vector2i.ZERO, what.get_size()).has_point(spot) or what.get_pixelv(spot).r8 != WATER: continue
			out.append(head)
			break
	return out


static func _brightest(heads: PackedVector3Array, eye: Vector3) -> Image:
	var rows := PackedVector4Array()
	rows.resize(LAMPS)
	for head in heads:
		var far := eye.distance_to(head)
		if far > SHINES: continue
		var i := posmod(floori(Vector2(head.x - eye.x, head.z - eye.z).angle() / TAU * LAMPS), LAMPS)
		# Palms and parasols stand before many of them, each time others: a number of the lamp's own says how much is left.
		var power := LAMP * smoothstep(SHINES, SHINES * 0.7, far) * lerpf(0.12, 1.0, fposmod(head.x * 0.37 + head.z * 0.73, 1.0))
		if rows[i].w == 0.0 or eye.distance_to(Vector3(rows[i].x, rows[i].y, rows[i].z)) > far: rows[i] = Vector4(head.x, head.y, head.z, power)
	return Image.create_from_data(LAMPS, 1, false, Image.FORMAT_RGBAF, rows.to_byte_array())


func close() -> void:
	if _task >= 0: _take()
	if _hanging >= 0: Threads.finish(_hanging)


func _take() -> void:
	Threads.finish(_task)
	_task = -1
	picture.update(_out[0])


static func _round(walls: PackedFloat32Array, eye: Vector2) -> Image:
	var up := PackedFloat32Array()
	up.resize(ROUND * 2)
	for i: int in ROUND:
		up[i * 2] = TREES.x
		up[i * 2 + 1] = TREES.y
	for i: int in range(0, walls.size(), 5):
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
			var high := walls[i + 4] / away
			if high <= up[at]: continue
			up[at] = high
			up[at + 1] = away
	return Image.create_from_data(ROUND, 1, false, Image.FORMAT_RGF, up.to_byte_array())
