extends Control
## The town from above for the list of the stops: water, the larger streets, every stop, and the trip that is looked at. Streets come from the town's own
## network, the water from data/novino/bus_map.json (tests/find_bus_stops.gd writes it), and both are turned into lines once.

const Kit := preload("res://ui/kit.gd")
const Picture := preload("res://ui/picture.gd")
## What of the town is shown, in metres, and how high that is for its width.
const SHOWN := Rect2(-1330, -830, 2830, 1790)
const SHARE := 1790.0 / 2830.0
## On a low screen the map is wider than that, and more of the country beside the town is seen. West of the first number nothing is known.
const KNOWN := Rect2(-1650, -900, 4050, 1930)
## How wide a street of each kind is drawn, and how much of the ink it gets. The rest is too fine for so small a map.
const STREETS := {"primary": [2.2, 0.34], "trunk": [2.2, 0.34], "motorway": [2.2, 0.34], "secondary": [1.8, 0.27], "tertiary": [1.3, 0.2], "residential": [0.8, 0.09]}

var _streets := {}
var _water := []
var _places: Array = []
var _here := -1
var _to := -1
var _goal := Vector3.INF


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true


func take(net, places: Array) -> void:
	_places = places
	if _streets: return
	for lane: Dictionary in net.lanes:
		if lane.has("junction") or not STREETS.has(lane.get("kind", "")): continue
		if not _streets.has(lane.kind): _streets[lane.kind] = PackedVector2Array()
		var points: PackedVector3Array = net.at[lane.id]
		var last := Vector2(points[0].x, points[0].z)
		for i in range(1, points.size()):
			var next := Vector2(points[i].x, points[i].z)
			# No bend of less than some metres can be seen on it.
			if i < points.size() - 1 and next.distance_to(last) < 14.0: continue
			if KNOWN.has_point(last) and KNOWN.has_point(next): _streets[lane.kind].append_array([last, next])
			last = next
	var file := "res://data/novino/bus_map.json"
	if FileAccess.file_exists(file): _water = JSON.parse_string(FileAccess.get_file_as_string(file)).water


func show_trip(here: int, to: int, goal: Vector3) -> void:
	_here = here
	_to = to
	_goal = goal
	queue_redraw()


func _scale() -> float: return minf(size.x / SHOWN.size.x, size.y / SHOWN.size.y)


func _on(at: Vector2) -> Vector2:
	var middle := SHOWN.get_center()
	middle.x = maxf(middle.x, KNOWN.position.x + size.x * 0.5 / _scale())
	return size * 0.5 + (at - middle) * _scale()


func _draw() -> void:
	draw_style_box(Kit.plate(Color("0d1a2b"), 12), Rect2(Vector2.ZERO, size))
	var k := _scale()
	var from := _on(Vector2.ZERO)
	draw_set_transform(from, 0.0, Vector2(k, k))
	for run in _water: draw_rect(Rect2(run[0], run[1], run[2], run[3]), Color("1b5a73"))
	for kind in _streets: if _streets[kind]: draw_multiline(_streets[kind], Color(Kit.INK, STREETS[kind][1]), STREETS[kind][0] / k)
	draw_set_transform(Vector2.ZERO)
	for i in _places.size(): if i not in [_here, _to]: draw_circle(_on(_places[i]), 2.6, Color(Kit.TEAL, 0.9), true, -1.0, true)
	var goal := Vector2(_goal.x, _goal.z) if _goal.is_finite() else Vector2.INF
	if _to >= 0 and _here >= 0:
		draw_dashed_line(_on(_places[_here]), _on(_places[_to]), Kit.TEAL, 2.5, 7.0, true, true)
		if goal.is_finite(): draw_dashed_line(_on(_places[_to]), _on(goal), Color(Kit.GOLD, 0.9), 2.0, 3.0, true, true)
	if _here >= 0:
		draw_circle(_on(_places[_here]), 7.0, Kit.NIGHT, true, -1.0, true)
		draw_circle(_on(_places[_here]), 5.0, Kit.INK, true, -1.0, true)
	if _to >= 0:
		draw_circle(_on(_places[_to]), 9.0, Kit.NIGHT, true, -1.0, true)
		draw_circle(_on(_places[_to]), 7.0, Kit.TEAL, true, -1.0, true)
		draw_circle(_on(_places[_to]), 3.0, Kit.NIGHT, true, -1.0, true)
	if goal.is_finite():
		var at := _on(goal).clamp(Vector2(10, 22), size - Vector2(20, 4))
		draw_set_transform(at - Vector2(4.4, 21))
		for dark in [true, false]:
			for s in Picture.icon("flag", Vector2(22, 22), Kit.NIGHT if dark else Kit.GOLD):
				if s[0] == "line": draw_polyline(s[1], s[2], s[3] + (3.0 if dark else 0.0), true)
				elif dark: draw_polyline(s[1] + PackedVector2Array([s[1][0]]), s[2], 3.0, true)
				else: draw_colored_polygon(s[1], s[2])
		draw_set_transform(Vector2.ZERO)
