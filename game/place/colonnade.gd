extends Node3D
## The two arcs of columns before VinUni, which landmarks.gd draws: here they get a stone floor in the lawn, lamps in the beam, and for M9 the gym crew's corner between the columns.
## data/landmarks.json, row "vinuni colonnade", says where they stand, and everything here is reckoned from it.
##
##   colonnade.setup(main)        once, after the town is there
##   Colonnade.bare(image, town)  takes the grass away under the floor, before lawn and tufts are made (finish.gd)
##   Colonnade.gym(sandbox)       mats, a bench, weights: a node in the frame of the crew (stages.json, vinuni_arches, "crew"), which tells footing what stands there as long as it lives

const Shapes := preload("res://addons/anka_world/props/shapes.gd")
const Named := preload("res://place/named.gd")
const ID := "vinuni colonnade"
## How far the floor reaches beyond the middle of both rows of columns, and past the last column, in metres.
const OVER := 0.95
const PAST := 1.1
## It lies in the lawn and not on it: nobody steps up. A centimetre is enough for the picture.
const PROUD := 0.012
const STONE := Color("b9b4a8")
const JOINT := Color("7d796f")

var main
var _bays := []
var _near := Vector3.INF


static func row() -> Dictionary:
	for one: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/landmarks.json")).rows: if one.id == ID: return one
	return {}


static func _place(one: Dictionary) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(one.turn)), Vector3(one.at[0], 0, one.at[1]))


# The ends of the floor of an arc, in radians, the smaller first.
static func _ends(one: Dictionary, arc: Array) -> Vector2:
	var past: float = PAST / one.radius
	return Vector2(deg_to_rad(minf(arc[0], arc[1])) - past, deg_to_rad(maxf(arc[0], arc[1])) + past)


static func bare(image: Image, town: Array) -> void:
	var one := row()
	if one.is_empty(): return
	var metres := Vector2(town[2], town[3]) / Vector2(image.get_size())
	var back := _place(one).affine_inverse()
	var half: float = one.deep * 0.5 + OVER
	for arc: Array in one.arcs:
		var ends := _ends(one, arc)
		var done := {}
		for i in ceili((ends.y - ends.x) * one.radius / (metres.x * 0.5)) + 1:
			var a := minf(ends.x + i * metres.x * 0.5 / one.radius, ends.y)
			for k in range(-ceili(half / (metres.y * 0.5)), ceili(half / (metres.y * 0.5)) + 1):
				var r: float = one.radius + clampf(k * metres.y * 0.5, -half, half)
				var p := _place(one) * Vector3(sin(a) * r, 0, cos(a) * r)
				var at := Vector2i(((Vector2(p.x, p.z) - Vector2(town[0], town[1])) / metres).floor())
				if done.has(at) or at.x < 0 or at.y < 0 or at.x >= image.get_width() or at.y >= image.get_height(): continue
				done[at] = true
				image.set_pixelv(at, Color(0, 0, 0, 1))


func setup(place) -> void:
	main = place
	name = "Colonnade"
	var one := row()
	if one.is_empty(): return
	var f := _place(one)
	for arc: Array in one.arcs:
		var ends := _ends(one, arc)
		var half: float = one.deep * 0.5 + OVER
		var step: float = (ends.y - ends.x) / one.columns
		# Overlap slightly at the outer edge so there is no crack between bays.
		var wide: float = (one.radius + half) * tan(step * 0.5)
		for i in int(one.columns):
			var a := ends.x + step * (i + 0.5)
			var p: Vector3 = f * (Vector3(sin(a), 0, cos(a)) * one.radius)
			_bays.append({"at": p, "min_x": p.x - wide, "max_x": p.x + wide, "min_z": p.z - half, "max_z": p.z + half,
				"rotation": a + deg_to_rad(one.turn), "y": main.town.footing.kerb + PROUD, "ceiling": one.high - 1.2})
	if DisplayServer.get_name() == "headless" or not main.parts.has("landmarks"): return
	var marks: Node3D = main.parts.landmarks
	for arc: Array in one.arcs:
		var s := Shapes.new()
		_floor(s, one, f, _ends(one, arc))
		var mesh := ArrayMesh.new()
		s.add_to(mesh, marks.ware)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 420.0
		add_child(node)
		_lamps(marks, one, f, arc)


# The painted slabs stand a kerb above the lawn in the map. Share their
# height with walkers and the fight mesh, only near the player.
func think(_dt: float, _eye: Vector3) -> void:
	var at: Vector3 = main.walker.body
	if at.distance_squared_to(_near) < 25.0: return
	_near = at
	var floors: Array = main.town.footing.floors
	for bay: Dictionary in _bays:
		var near: bool = at.distance_squared_to(bay.at) < 400.0
		if near and not floors.has(bay): floors.append(bay)
		elif not near: floors.erase(bay)


# Slabs in rings round the middle of the court, a hand's breadth of darker stone at the edge. No two are quite one colour.
func _floor(s: Shapes, one: Dictionary, f: Transform3D, ends: Vector2) -> void:
	var ground: float = main.town.footing.kerb
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	var half: float = one.deep * 0.5 + OVER
	var inner: float = one.radius - half
	var at := func(a: float, r: float, y: float) -> Vector3: return f * Vector3(sin(a) * r, ground + y, cos(a) * r)
	var flat := func(a0: float, a1: float, r0: float, r1: float, y: float, tint: Color) -> void:
		var rows := []
		for r in [r1, r0]:
			var line := PackedVector3Array()
			for k in 3: line.append(at.call(lerpf(a0, a1, k / 2.0), r, y))
			rows.append(line)
		s.skin(rows, tint)
	var tone := func(c: Color, much: float) -> Color:
		var out := c.lightened(dice.randf_range(0.0, much)).darkened(dice.randf_range(0.0, much))
		out.a = 0.78
		return out
	# Mortar below, slabs a few millimetres over it.
	var dark := JOINT
	dark.a = 0.9
	var many := ceili((ends.y - ends.x) * one.radius / 4.0)
	for i in many: flat.call(lerpf(ends.x, ends.y, i / float(many)), lerpf(ends.x, ends.y, (i + 1) / float(many)), inner, inner + half * 2.0, PROUD - 0.006, dark)
	var edge := 0.22
	var wide := (half * 2.0 - edge * 2.0) / 5.0
	for course in 7:
		var r0 := inner if course == 0 else inner + edge + (course - 1) * wide
		var deep := edge if course in [0, 6] else wide
		var long := 1.3 if course in [0, 6] else 1.05
		var count := roundi((ends.y - ends.x) * (r0 + deep * 0.5) / long)
		var off := 0.5 if course % 2 else 0.0
		for i in range(-1, count + 1):
			var a0 := clampf(lerpf(ends.x, ends.y, (i + off) / count), ends.x, ends.y)
			var a1 := clampf(lerpf(ends.x, ends.y, (i + 1 + off) / count), ends.x, ends.y)
			if a1 - a0 < 0.002: continue
			var gap := 0.004
			flat.call(a0 + gap / r0, a1 - gap / r0, r0 + gap, r0 + deep - gap, PROUD, tone.call(STONE.darkened(0.16) if course in [0, 6] else STONE, 0.07))


# Round lamps in the underside of the beam, over the middle of every second bay.
func _lamps(marks: Node3D, one: Dictionary, f: Transform3D, arc: Array) -> void:
	var glass: StandardMaterial3D = Named._lamp(marks, "ffe6c2", 2.6, 0.1)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.16
	disc.bottom_radius = 0.16
	disc.height = 0.03
	disc.radial_segments = 20
	disc.rings = 0
	var bays := int(one.columns) - 1
	for i in bays:
		var a := deg_to_rad(lerpf(arc[0], arc[1], (i + 0.5) / bays))
		var at: Vector3 = f * Vector3(sin(a) * one.radius, one.high - 1.215, cos(a) * one.radius)
		var lamp := MeshInstance3D.new()
		lamp.mesh = disc
		lamp.material_override = glass
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.visibility_range_end = 220.0
		add_child(lamp)
		lamp.global_position = at
		if i % 2 == 0: marks.porch.row(Transform3D(Basis(Vector3.UP, a + f.basis.get_euler().y), at), 3.0, Color("ffe2ba"), 1.5)


# --- the crew's corner

class Gym extends Node3D:
	var foot
	func _exit_tree() -> void: for i in 3: foot.blocks.erase("gym %d" % i)


## x runs along the columns, z towards the fountain, and nought is the middle of an opening of the inner row. The next bay to the left is for lying down, the one to the right for lifting.
static func gym(sandbox) -> Node3D:
	var out := Gym.new()
	out.foot = sandbox.main.town.footing
	if DisplayServer.get_name() == "headless" or not sandbox.main.parts.has("landmarks"): return out
	var s := Shapes.new()
	var black := Color(0.035, 0.036, 0.038, 0.85)
	var rubber := Color(0.06, 0.062, 0.066, 0.92)
	var iron := Color(0.10, 0.10, 0.105, 0.42)
	var steel := Color(0.62, 0.62, 0.63, 0.25)
	var on := func(x: float, y: float, z: float, turn := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, turn), Vector3(x, y, z))
	# Mats of rubber, each a little askew.
	for row in [[-4.45, -1.35, 0.13], [-3.4, -1.28, 0.10], [3.75, -1.3, -0.10]]: s.bar(on.call(row[0], 0.012, row[1], row[2]), Vector3(1.0, 0.016, 1.9), rubber, 0.004)
	# A flat bench, and a bar with two plates a side across the stands at its head.
	var bench: Transform3D = on.call(-4.45, 0.02, -1.35, 0.13)
	s.bar(bench * on.call(0, 0.43, 0), Vector3(0.28, 0.07, 1.22), black, 0.02)
	for z in [-0.46, 0.46]:
		s.bar(bench * on.call(0, 0.03, z), Vector3(0.46, 0.05, 0.06), iron, 0.008)
		s.bar(bench * on.call(0, 0.22, z), Vector3(0.06, 0.36, 0.06), iron, 0.008)
	s.bar(bench * on.call(0, 0.36, 0), Vector3(0.05, 0.05, 0.98), iron, 0.008)
	for x in [-0.52, 0.52]:
		s.bar(bench * on.call(x, 0.48, -0.62), Vector3(0.05, 0.96, 0.05), iron, 0.008)
		s.bar(bench * on.call(x, 0.02, -0.62), Vector3(0.06, 0.04, 0.62), iron, 0.008)
		s.bar(bench * on.call(x, 0.965, -0.575), Vector3(0.05, 0.03, 0.12), iron, 0.006)
	s.bar(bench * on.call(0, 0.10, -0.86), Vector3(1.04, 0.05, 0.05), iron, 0.008)
	var round_ := func(frame: Transform3D, profile: Array, sides: int, tint: Color) -> void:
		s.turned(frame, PackedVector2Array(profile.map(func(p): return Vector2(p[0], p[1]))), sides, tint)
	# turned() draws round its own z.
	var along := Basis(Vector3.UP, PI / 2)
	var bar: Transform3D = bench * Transform3D(along, Vector3(0, 1.0, -0.59))
	round_.call(bar * on.call(0, 0, -0.98), [[0.0, 0.0], [0.014, 0.0], [0.014, 1.96], [0.0, 1.96]], 12, steel)
	var plate := func(frame: Transform3D, r: float, thick: float, tint: Color) -> void:
		round_.call(frame, [[0.02, 0.0], [r * 0.45, 0.0], [r * 0.5, thick * 0.3], [r * 0.82, thick * 0.3], [r * 0.86, 0.0], [r - 0.004, 0.0], [r, 0.004], [r, thick - 0.004], [r - 0.004, thick], [r * 0.86, thick], [r * 0.82, thick * 0.7], [r * 0.5, thick * 0.7], [r * 0.45, thick], [0.02, thick]], 32, tint)
	for side in [-1.0, 1.0]:
		plate.call(bar * on.call(0, 0, side * 0.72 - 0.02), 0.19, 0.04, iron)
		plate.call(bar * on.call(0, 0, side * 0.765 - 0.015), 0.145, 0.03, iron)
	# Dumbbells, two pairs and one that somebody has just put down.
	var bell := func(frame: Transform3D, r: float) -> void:
		round_.call(frame * on.call(0, r * 0.866, -0.07), [[0.0, 0.0], [0.016, 0.0], [0.016, 0.14], [0.0, 0.14]], 10, steel)
		for side in [-1.0, 1.0]: round_.call(frame * on.call(0, r * 0.866, side * 0.105 - 0.045), [[0.0, 0.0], [r * 0.86, 0.0], [r, 0.012], [r, 0.078], [r * 0.86, 0.09], [0.0, 0.09]], 6, rubber)
	for one in [[-3.62, -1.9, 1.45, 0.07], [-3.60, -1.68, 1.50, 0.07], [-3.20, -1.92, 1.66, 0.058], [-3.17, -1.74, 1.62, 0.058], [-3.35, -0.75, 0.5, 0.064]]: bell.call(on.call(one[0], 0.02, one[1], one[2]), one[3])
	# Three kettlebells on the other mat, a skipping rope and a round plate against a column.
	for one in [[3.55, -1.75, 0.105, "b5452f"], [3.86, -1.82, 0.12, "2e5b8a"], [3.72, -1.45, 0.095, "c9a227"]]:
		var r: float = one[2]
		var tint := Color(one[3])
		tint.a = 0.5
		var body: Transform3D = on.call(one[0], 0.02, one[1], one[0] * 3.0)
		round_.call(body * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO), [[0.0, 0.0], [r * 0.62, 0.0], [r * 0.92, r * 0.42], [r, r * 0.9], [r * 0.9, r * 1.4], [r * 0.58, r * 1.78], [0.0, r * 1.88]], 20, tint)
		var grip := PackedVector3Array()
		var thick := PackedFloat32Array()
		for k in 11:
			var t := PI * k / 10.0
			grip.append(body * Vector3(-cos(t) * r * 0.62, r * 1.62 + sin(t) * r * 0.95, 0))
			thick.append(0.0155)
		s.tube(grip, thick, 8, iron)
	var rope := PackedVector3Array()
	var thin := PackedFloat32Array()
	for k in 46:
		var t := k / 45.0 * TAU * 2.15
		rope.append(Vector3(4.15 + cos(t) * (0.2 + 0.015 * k / 45.0), 0.026 + (0.008 if k > 21 else 0.0), -0.85 + sin(t) * (0.16 + 0.02 * k / 45.0)))
		thin.append(0.0035)
	s.tube(rope, thin, 6, Color("d8d4c6"))
	# Bags at the foot of the columns of the outer row, bottles, a towel over the bench.
	for one in [[-2.55, -2.2, 0.25, "26364f"], [2.75, -2.25, -0.35, "2b2c30"]]:
		var bag: Transform3D = on.call(one[0], 0.012, one[1], one[2])
		var tint := Color(one[3])
		tint.a = 0.85
		var skin := []
		for k in 9:
			var t := k / 8.0
			var swell := 0.72 + 0.28 * sin(PI * clampf(t * 1.1 - 0.05, 0.0, 1.0))
			var ring := PackedVector3Array()
			for j in 17:
				var a := TAU * j / 16.0
				ring.append(bag * Vector3(lerpf(-0.27, 0.27, t), 0.14 + sin(a) * 0.14 * swell, cos(a) * 0.13 * swell))
			skin.append(ring)
		s.skin(skin, tint)
		for end in [0, 8]:
			# The flat ends.
			var x := -0.27 if end == 0 else 0.27
			s.bar(bag * on.call(x, 0.14, 0), Vector3(0.012, 0.19, 0.17), tint.darkened(0.2), 0.004)
		for z in [-0.07, 0.07]:
			var strap := PackedVector3Array()
			var w := PackedFloat32Array()
			for k in 9:
				var t := k / 8.0
				strap.append(bag * Vector3(lerpf(-0.13, 0.13, t), 0.25 + sin(PI * t) * 0.10, z * (1.0 + 0.6 * sin(PI * t))))
				w.append(0.009)
			s.tube(strap, w, 6, black)
	for one in [[-2.95, -1.05, "9ec3d6"], [2.35, -2.05, "b9d5de"], [3.2, -0.8, "3c6fa8"]]:
		var tint := Color(one[2])
		tint.a = 0.32
		round_.call(Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(one[0], 0.02, one[1])), [[0.0, 0.0], [0.033, 0.0], [0.035, 0.01], [0.035, 0.15], [0.016, 0.19], [0.016, 0.20]], 16, tint)
		round_.call(Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(one[0], 0.216, one[1])), [[0.0, 0.0], [0.018, 0.0], [0.018, 0.02], [0.0, 0.02]], 14, Color(0.85, 0.86, 0.87, 0.5))
	var towel := Color("dfe3e2")
	towel.a = 0.95
	s.bar(bench * on.call(0.0, 0.473, 0.38, 0.06), Vector3(0.30, 0.012, 0.34), towel, 0.004)
	for side in [-1.0, 1.0]: s.bar(bench * on.call(side * 0.152, 0.40, 0.385, 0.06), Vector3(0.010, 0.14 if side > 0.0 else 0.10, 0.34), towel, 0.003)
	var mesh := ArrayMesh.new()
	s.add_to(mesh, sandbox.main.parts.landmarks.ware)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.visibility_range_end = 160.0
	out.add_child(node)
	return out


## Puts it there. What is too heavy to be kicked aside is told to feet, camera and fighters.
static func lay(out: Node3D, frame: Transform3D) -> void:
	# On the slabs, wherever the ground is.
	frame.origin.y = out.foot.kerb + PROUD - 0.012
	out.global_transform = frame
	for row in [[0, Vector3(-4.45, 0.5, -1.5), Vector3(1.1, 1.0, 1.6), 0.13], [1, Vector3(3.72, 0.15, -1.68), Vector3(0.6, 0.3, 0.62), 0.0], [2, Vector3(-3.4, 0.08, -1.8), Vector3(0.7, 0.16, 0.45), 0.0]]:
		out.foot.blocks["gym %d" % row[0]] = {"at": frame * (row[1] as Vector3), "size": row[2], "rotation": frame.basis.get_euler().y + row[3]}
