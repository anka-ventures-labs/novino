extends RefCounted
## School fences and garden walls go into the town's own index for feet and wheels.
## The camera and street fights also allow for the thickness of their piers.
##
##   var fences := Fences.new(town.footing)
##   view.eye(fences.seen(walker), yaw, pitch, dt)      camera/shoulder.gd, which now keeps to the player's side of a fence as of a house wall
##   fences.between(from, to)                           whether one stands in that line, for the camera of a fight
##
## The book already splits the walls at gates. Leave the openings as drawn.

const BOOK := "res://data/finish/grounds.json"
## Made by tests/find_yards.gd.
const YARDS := "res://data/novino/yards.json"
## Squares of so many metres, and for each the numbers of what reaches into it.
const BLOCK := 8.0
## Metres that a fence is thick with its piers, and how near the eye comes to it: RADIUS of camera/sight.gd.
const THICK := 0.3
const RADIUS := 0.15

## What camera/shoulder.gd asks somebody on foot, with this ground in place of theirs.
class Seen extends RefCounted:
	var ground
	var body: Vector3
	var rise: float
	var lift: float
	var stride
	var eye_height: float

var ground
var floors: Array:
	get: return ground.floors
var _rows: Array[PackedFloat32Array] = []		# two ends, foot and top
var _near := {}
var _seen := Seen.new()


func _init(footing, rows := []) -> void:
	ground = footing
	if not rows: rows = JSON.parse_string(FileAccess.get_file_as_string(BOOK)).walls
	ground.add_walls(rows)
	for row: Array in rows: _add(PackedFloat32Array([row[0], row[1], row[2], row[3], row[5] if row.size() > 5 else -60.0, row[4]]))


## Who looks for a place to stand paces off a whole school yard to find its gate, which takes a second. Spots all over those yards that are known to have
## a way out count as streets for it, and the next one is a few steps away.
func yards() -> void:
	if not ("_streets" in ground and FileAccess.file_exists(YARDS)) or ground._streets.is_empty():
		push_warning("Looking for a place to stand in a school yard takes a second.")
		return
	for spot: Array in JSON.parse_string(FileAccess.get_file_as_string(YARDS)).spots: ground._streets[Vector2i(spot[0], spot[1])] = true


# Lane drivers follow a line without asking about walls. Measure each lane
# once, before parked traffic starts changing the available width.
func lanes(net) -> void:
	clearances(net, _rows)


static func clearances(net, rows: Array) -> void:
	for row in rows:
		var a := Vector2(row[0], row[1])
		var b := Vector2(row[2], row[3])
		var middle := (a + b) * 0.5
		var pose := Transform3D(Basis(Vector3.UP, -(b - a).angle()), Vector3(middle.x, 0, middle.y))
		var room: Dictionary = net.passing({"pose": pose, "half": Vector2(a.distance_to(b), THICK) * 0.5}, 1.6)
		for id: int in room: net.lanes[id].clear = minf(net.lanes[id].clear, 2.0 * room[id])


func _add(row: PackedFloat32Array) -> void:
	var a := Vector2(row[0], row[1])
	var b := Vector2(row[2], row[3])
	var done := {}
	# Twice a square, so that a slanted one misses none by more than the spare metre that _around() adds.
	var steps := maxi(1, ceili(a.distance_to(b) / BLOCK * 2.0))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps) / BLOCK
		var key := Vector2i(floori(p.x), floori(p.y))
		if done.has(key): continue
		done[key] = true
		var here: PackedInt32Array = _near.get(key, PackedInt32Array())
		here.append(_rows.size())
		_near[key] = here
	_rows.append(row)


func _around(low: Vector2, high: Vector2) -> Dictionary:
	var out := {}
	for x in range(floori((low.x - 2.0) / BLOCK), floori((high.x + 2.0) / BLOCK) + 1):
		for z in range(floori((low.y - 2.0) / BLOCK), floori((high.y + 2.0) / BLOCK) + 1):
			for i: int in _near.get(Vector2i(x, z), PackedInt32Array()): out[i] = true
	return out


func seen(walker) -> Seen:
	# Only this stays the same from one picture to the next, and camera/sight.gd keeps what it has found by it.
	_seen.ground = self
	_seen.body = walker.body
	_seen.rise = walker.rise
	_seen.lift = walker.lift
	_seen.stride = walker.stride
	_seen.eye_height = walker.eye_height
	return _seen


func height(of: Array, p: Vector3) -> float: return ground.height(of, p)
func over(floor_: Dictionary, p: Vector3) -> bool: return ground.over(floor_, p)
func base(x: float, z: float) -> float: return ground.base(x, z)


func sight(into, at: Vector3, far: float) -> void:
	ground.sight(into, at, far)
	boxes(at, far, into.add)


func boxes(at: Vector3, far: float, put: Callable) -> void:
	var here := Vector2(at.x, at.z)
	for i: int in _around(here - Vector2(far, far), here + Vector2(far, far)):
		var row := _rows[i]
		var a := Vector2(row[0], row[1])
		var b := Vector2(row[2], row[3])
		if Geometry2D.get_closest_point_to_segment(here, a, b).distance_to(here) > far: continue
		put.call(Vector3((a.x + b.x) * 0.5, (row[4] + row[5]) * 0.5, (a.y + b.y) * 0.5), Vector3(a.distance_to(b) + THICK, row[5] - row[4], THICK), -(b - a).angle())


func between(from: Vector3, to: Vector3) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	# As much further as the eye keeps from it.
	var past := b + (b - a).normalized() * (THICK * 0.5 + RADIUS)
	for i: int in _around(a.min(past), a.max(past)):
		var row := _rows[i]
		var hit = Geometry2D.segment_intersects_segment(a, past, Vector2(row[0], row[1]), Vector2(row[2], row[3]))
		if hit == null: continue
		var y := lerpf(from.y, to.y, minf(a.distance_to(hit) / maxf(a.distance_to(b), 0.001), 1.0))
		if y > row[4] - RADIUS and y < row[5] + RADIUS: return true
	return false
