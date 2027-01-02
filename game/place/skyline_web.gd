extends "res://addons/anka_world/environment/skyline.gd"
## The engine's roofs and lamps round the eye, for the simple renderer and a browser. WebGL 2 cannot blend between numbers of 32 bits, so the lakes mirrored no town there, and without a second
## thread the engine reckons all of it within one picture, every metre that one walks. Here its own functions reckon it, a part in each picture.
## To be deleted once the engine does this: docs/engine-wishes/06-skyline-in-a-browser.md. Test: tests/test_skyline.gd.

const WALLS := 1500 * 5
const PARTS := 8
## Lamps are asked for anew after so many metres, and not after one.
const MOVES := 2.5

var _from := -1
var _middle := Vector2.ZERO
var _turns := []	# what is left to do: which table, which part of it, the eye, what hides lamps from there, and the lamps


func open(buildings) -> void:
	super(buildings)
	picture = ImageTexture.create_from_image(Image.create(round_size, 1, false, Image.FORMAT_RGH))


func _houses(eye: Vector3, now: bool) -> void:
	if _from < 0 or now:
		if _from < 0 and eye.distance_to(_stood) < step_distance: return
		_stood = eye
		_middle = Vector2(eye.x, eye.z)
		_from = 0
	while _from >= 0:
		var got := _round(_walls.slice(_from, _from + WALLS), _middle, round_size, reach, trees, hides_height)
		_out = got if _from == 0 else _both(_out, got)
		_from = _from + WALLS if _from + WALLS < _walls.size() else -1
		if not now: break
	if _from >= 0: return
	_rim = _out[0]
	_hides = _out[1]
	_hung = Vector3.INF
	var image := Image.create_from_data(round_size, 1, false, Image.FORMAT_RGF, _rim.to_byte_array())
	image.convert(Image.FORMAT_RGH)
	picture.update(image)


# Of two rounds the higher roof each way, and the nearer house.
static func _both(a: Array, b: Array) -> Array:
	var up: PackedFloat32Array = a[0]
	var hides: PackedFloat32Array = a[1]
	var up_: PackedFloat32Array = b[0]
	var hides_: PackedFloat32Array = b[1]
	for i in hides.size():
		hides[i] = minf(hides[i], hides_[i])
		if up_[i * 2] <= up[i * 2]: continue
		up[i * 2] = up_[i * 2]
		up[i * 2 + 1] = up_[i * 2 + 1]
	return [up, hides]


func _lamps(eye: Vector3, now: bool) -> void:
	if _hanging >= 0:
		Threads.finish(_hanging)
		_hanging = -1
	if _turns.is_empty() or now:
		if _turns.is_empty() and eye.distance_to(_hung) < (1.0 if now else MOVES): return
		_hung = eye
		_turns = _shared(0, _heads, eye) + (_shared(1, _all, eye) if streets else [])
		if not now: return
	while not _turns.is_empty():
		var one: Array = _turns.pop_front()
		var many := lamp_bins if one[0] == 0 else street_bins
		var got := _brightest(one[4], one[2], one[3], many, shines if one[0] == 0 else down, 0.12 if one[0] == 0 else 0.6)
		_seen[one[0]].blit_rect(got, Rect2i(many / PARTS * one[1], 0, many / PARTS, 1), Vector2i(many / PARTS * one[1], 0))
		if not now: break
	if not _turns.is_empty(): return
	if _seen[0]:
		_lamps_image = _seen[0]
		lamps.update(_lamps_image)
	if _seen[1]:
		_streets_image = _seen[1]
		over_streets.update(_streets_image)
	_seen = [null, null]


# The lamps of one table that shine as far as the eye, by the part of the way round in which they stand.
func _shared(table: int, heads: PackedVector3Array, eye: Vector3) -> Array:
	if heads.is_empty(): return []
	var many := lamp_bins if table == 0 else street_bins
	var far := shines if table == 0 else down
	_seen[table] = Image.create(many, 1, false, Image.FORMAT_RGBAF)
	var by: Array[PackedVector3Array] = []
	for i in PARTS: by.append(PackedVector3Array())
	for head in heads:
		if eye.distance_squared_to(head) > far * far: continue
		by[posmod(floori(Vector2(head.x - eye.x, head.z - eye.z).angle() / TAU * many), many) / (many / PARTS)].append(head)
	return range(PARTS).map(func(i: int) -> Array: return [table, i, eye, _hides, by[i]])
