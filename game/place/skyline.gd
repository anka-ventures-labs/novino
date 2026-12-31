extends RefCounted
## How high the town stands round the eye, for water that has no mirror (water.gdshader, open_air). A picture one line high goes once round: in red the tangent
## of the height at which roofs meet the sky, in green how many metres off they are. It is reckoned from the plan of the houses on another thread, and anew
## when the eye has gone some steps, so a frame pays nothing for it.

const Threads := preload("res://addons/anka_world/threads.gd")
const ROUND := 256
const REACH := 1400.0
const STEP := 10.0
## What stands on every far shore if no house does: trees.
const TREES := Vector2(0.012, 500.0)
var picture: ImageTexture
var _walls := PackedFloat32Array()      # x, z, x, z, top: one row for each wall
var _stood := Vector3.INF
var _task := -1
var _out: Array[Image] = [null]


func open(buildings: String) -> void:
	for house: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(buildings)):
		if house.top < 3.0: continue
		for edge: Array in house.fronts: _walls.append_array([edge[0], edge[1], edge[2], edge[3], house.top])
	picture = ImageTexture.create_from_image(Image.create(ROUND, 1, false, Image.FORMAT_RGF))


## Every frame. `now` waits for it, for a picture.
func step(eye: Vector3, now := false) -> void:
	if _task >= 0 and (now or WorkerThreadPool.is_task_completed(_task)): _take()
	if _task >= 0 or eye.distance_to(_stood) < STEP: return
	_stood = eye
	var walls := _walls
	var out: Array[Image] = [null]
	_out = out
	_task = WorkerThreadPool.add_task(func() -> void: out[0] = _round(walls, Vector2(eye.x, eye.z)))
	if now: _take()


func close() -> void: if _task >= 0: _take()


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
