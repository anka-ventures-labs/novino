extends SceneTree
# What place/skyline_web.gd reckons part by part for a browser is what the engine reckons at once, and no part takes as long as the whole.

const Whole := preload("res://addons/anka_world/environment/skyline.gd")
const Parts := preload("res://place/skyline_web.gd")
const PLACES := [Vector3(-640, 1.7, 44), Vector3(752, 1.7, 240), Vector3(835, 1.7, 177), Vector3(300, 1.7, 300)]

var wrong := 0


func want(ok: bool, what: String) -> void:
	if ok: return
	wrong += 1
	print("FAIL ", what)


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var heads := PackedVector3Array()
	for row: Dictionary in _rows(): heads.append(Vector3(row.x, 7.0, row.z))
	var map: Array = [-1600.0, -1600.0, 3200.0, 3200.0]
	var lies := Image.create(3200, 3200, false, Image.FORMAT_R8)
	lies.fill_rect(Rect2i(1900, 1700, 500, 300), Color8(9, 0, 0))
	lies.fill_rect(Rect2i(2000, 1500, 60, 40), Color8(10, 0, 0))
	var whole := Whole.new()
	var parts := Parts.new()
	for one in [whole, parts]:
		one.open("res://data/town/buildings.json")
		one.hang(heads, lies, map)
		one.streets = true
	want(parts.picture.get_image().get_format() == Image.FORMAT_RGH, "the picture of the roofs can be blended in WebGL 2")
	want(whole._heads.size() > 20, "%d of %d lamps stand by water" % [whole._heads.size(), heads.size()])
	for at: Vector3 in PLACES:
		whole.step(at, true)
		parts.step(at, true)
		_same(whole, parts, "at once, %s" % at)
	# Part by part, while the eye walks on. Then it stands until all is done.
	var pictures := 0
	var at: Vector3 = PLACES[1]
	for i in 30:
		at.x += 0.4
		parts.step(at)
	while parts._from >= 0 or not parts._turns.is_empty() or parts._hung != at or parts._stood.distance_to(at) >= parts.step_distance:
		if parts._from < 0 and parts._turns.is_empty(): parts._hung = Vector3.INF
		parts.step(at)
		pictures += 1
		if pictures > 200: break
	want(pictures <= 200, "it comes to an end")
	whole._stood = Vector3.INF
	whole.step(parts._stood, true)
	whole._hung = Vector3.INF
	whole.step(at, true)
	_same(whole, parts, "part by part, %d pictures" % pictures)
	whole.close()
	parts.close()
	print("SKYLINE ", "OK" if wrong == 0 else "FAILED %d" % wrong)
	quit(int(wrong > 0))


func _same(a: Whole, b: Whole, when: String) -> void:
	want(a.rim() == b.rim(), "the same roofs " + when)
	want(a._hides == b._hides, "the same houses in the way " + when)
	want(a.lamps_image().get_data() == b.lamps_image().get_data(), "the same lamps by the water " + when)
	want(a.streets_image().get_data() == b.streets_image().get_data(), "the same lamps of the streets " + when)


# A lamp every 40 m over the town, for the real ones belong to furniture.gd.
func _rows() -> Array:
	var out := []
	for x in range(-1500, 1500, 40): for z in range(-1500, 1500, 40): out.append({"x": x + fposmod(z * 0.37, 20.0), "z": float(z) + fposmod(x * 0.21, 20.0)})
	return out
