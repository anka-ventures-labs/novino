extends Node3D
## The inside of the car parks. A front only knows an opening with paper-thin partitions in it, blank from floor to ceiling, and one of them stands beside the
## spot where the game begins. Here every open storey gets columns, beams, strip lamps, a red pipe, walls painted to the height of a bumper, a floor with bays
## and, on the ground, cars and scooters that life.gd parks there.
##
## Where the openings are is read from the records of the fronts, so a rebuilt town needs nothing new. Every size is an estimate.
##
## A module of eight metres is one mesh for each kind of storey, stretched to the cell it stands in. Nobody can walk in: the outline of the house stops them.

const Surroundings := preload("res://addons/anka_world/surroundings.gd")
const LOOK := preload("garage.gdshader")
const FIELDS := 20
## Kind of cell: how deep, metres from the foot of the cell to its floor, from its head to the ceiling, and whether anybody parks there.
const STOREYS := {"g open": {"deep": 5.94, "floor": 0.44, "head": 0.5, "parks": true}, "g band": {"deep": 4.94, "floor": 0.02, "head": 0.3, "parks": false}}
const SEEN := 170.0
## The floor over the datum of the town, a finger above the pavement outside.
const FLOOR := 0.14
## Share of the bays that are taken, and of the cells with scooters in place of cars.
const TAKEN := 0.38
const BIKES := 0.3

var main
## For life.gd: rows as it has them, cars [x, z, turn, ""] and scooters [x, y, z, turn].
var cars: Array = []
var scooters: Array = []
var _looks: Array[ShaderMaterial] = []
var _lamps: Array[OmniLight3D] = []


## Partitions out of the kinds, so that a storey is one hall. Before the fronts are dressed.
static func opened(kinds: Dictionary) -> void:
	for name in STOREYS: if kinds.has(name): kinds[name].cheeks = 0.0


func setup(to) -> void:
	main = to
	if not main.parts.has("finish") or main.parts.finish.finish.how.is_empty(): return
	var walls: Dictionary = main.parts.finish.finish.how.walls
	var fronts = main.parts.finish.fronts
	if fronts.index.is_empty(): return
	var places := {}
	for section: Dictionary in fronts.index.sections:
		for i in range(int(section.strips[0]), int(section.strips[0] + section.strips[1])):
			var k: int = i * FIELDS
			var kind: String = fronts.index.kinds[int(fronts._records[k + 12])]
			if not STOREYS.has(kind): continue
			var row: PackedFloat32Array = fronts._records.slice(k, k + FIELDS)
			for storey in int(row[14]):
				var key := [section.id, kind, snappedf(row[17], 0.01)]
				if not places.has(key): places[key] = []
				places[key].append([Vector3(row[3], row[7] + storey * row[17], row[11]), Vector3(row[0], 0, row[8]).normalized(), row[16]])
	for key: Array in places: _hall(key[1], key[2], places[key], walls, fronts)


func _hall(kind: String, high: float, cells: Array, walls: Dictionary, fronts) -> void:
	var how: Dictionary = STOREYS[kind]
	var look := ShaderMaterial.new()
	look.shader = LOOK
	look.set_shader_parameter("skin", fronts._solid.get_shader_parameter("anka_front_skin"))
	var mean: Vector4 = fronts._solid.get_shader_parameter("anka_front_means")[walls.skins.keys().find("concrete")]
	look.set_shader_parameter("mean", Vector3(mean.x, mean.y, mean.z))
	look.set_shader_parameter("layer", maxf(mean.w, 0.0))
	look.set_shader_parameter("deep", how.deep)
	look.set_shader_parameter("high", high - how.head)
	look.set_shader_parameter("ground", how.floor)
	_looks.append(look)
	var middle: Array[Transform3D] = []
	var first: Array[Transform3D] = []
	var last: Array[Transform3D] = []
	for one: Array in cells:
		var right: Vector3 = one[1]
		var at := Transform3D(Basis(right * float(one[2]) / 8.0, Vector3.UP, right.cross(Vector3.UP)), one[0])
		middle.append(at)
		# A hall ends where no cell goes on beside this one.
		var next: Vector3 = one[0] + right * float(one[2])
		if not cells.any(func(o): return o[0].distance_to(next) < 0.6 and o[1].dot(right) > 0.99): last.append(Transform3D(at.basis, next))
		if not cells.any(func(o): return (o[0] + o[1] * float(o[2])).distance_to(one[0]) < 0.6 and o[1].dot(right) > 0.99): first.append(at)
		if not how.parks: continue
		_park(at, one[2])
		_lamp(at * Vector3(4.0, 3.2, -2.4))
	for pair in [[_module(high - how.head, how), middle], [_end(high - how.head, how, 1.0), first], [_end(high - how.head, how, -1.0), last]]:
		if pair[1].is_empty(): continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = pair[0]
		many.instance_count = pair[1].size()
		for i in pair[1].size(): many.set_instance_transform(i, pair[1][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = look
		# The walls of the house throw its shade.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = SEEN
		add_child(node)


# The same cell always has the same guests.
func _park(at: Transform3D, wide: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(str(Vector2i(at.origin.x, at.origin.z)))
	var out := at.basis.z
	var place := func(x: float, z: float) -> Vector3: return at * Vector3(x * 8.0 / wide, STOREYS["g open"].floor, z)
	if dice.randf() < BIKES:
		var x := 0.9
		while x < wide - 0.8:
			if dice.randf() < 0.75:
				var p: Vector3 = place.call(x, -4.3 + dice.randf_range(-0.15, 0.15))
				scooters.append([p.x, p.y, p.z, atan2(out.x, out.z) + dice.randf_range(-0.1, 0.1) + (PI if dice.randf() < 0.2 else 0.0)])
			x += 0.78
		return
	for i in 3:
		if dice.randf() > TAKEN: continue
		var p: Vector3 = place.call(wide * (i + 0.5) / 3.0, -2.95)
		cars.append([p.x, p.z, atan2(out.x, out.z) + (PI if dice.randf() < 0.45 else 0.0) + dice.randf_range(-0.02, 0.02), ""])


# What the strips throw on the vehicles alone. Their light on the walls is in the shader.
func _lamp(at: Vector3) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(0.93, 1.0, 0.97)
	light.light_energy = 1.1
	light.light_cull_mask = Surroundings.LAYER | Surroundings.OTHERS
	light.omni_range = 7.0
	light.distance_fade_enabled = true
	light.distance_fade_begin = 45.0
	light.distance_fade_length = 15.0
	light.position = at
	light.hide()
	add_child(light)
	_lamps.append(light)


## How strong the lamps are by day against the light of the street. With 0.2 a car park was as bright inside as the street before it.
var by_day := 0.07


## By day the lamps burn as well, and count for little.
func lit(_sun: float) -> void:
	for light in _lamps: light.visible = main.rig.day < 0.4
	for look in _looks: look.set_shader_parameter("power", lerpf(0.42, by_day, main.rig.day))


# One piece at a time: corner to corner, which sides show, and the part it is for garage.gdshader.
class Pieces extends RefCounted:
	var at := PackedVector3Array()
	var normals := PackedVector3Array()
	var parts := PackedColorArray()
	var index := PackedInt32Array()

	func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, part: int) -> void:
		var i := at.size()
		at.append_array([a, b, c, d])
		for k in 4:
			normals.append(normal)
			parts.append(Color(part / 16.0, 0, 0))
		index.append_array([i, i + 2, i + 1, i, i + 3, i + 2] if (b - a).cross(c - a).dot(normal) > 0.0 else [i, i + 1, i + 2, i, i + 2, i + 3])

	func box(lo: Vector3, hi: Vector3, part: int, sides := "lrfkb") -> void:
		if "l" in sides: face(Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, hi.y, lo.z), Vector3.LEFT, part)
		if "r" in sides: face(Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3.RIGHT, part)
		if "f" in sides: face(Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), hi, Vector3(lo.x, hi.y, hi.z), Vector3.BACK, part)
		if "k" in sides: face(lo, Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3.FORWARD, part)
		if "b" in sides: face(lo, Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z), Vector3.DOWN, part)
		if "t" in sides: face(Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), hi, Vector3(lo.x, hi.y, hi.z), Vector3.UP, part)

	func pipe(y: float, z: float, r: float, part: int) -> void:
		for k in 8:
			var a := k * TAU / 8.0
			var b := (k + 1) * TAU / 8.0
			var from := Vector3(0, y + cos(a) * r, z + sin(a) * r)
			var to := Vector3(0, y + cos(b) * r, z + sin(b) * r)
			face(from, from + Vector3.RIGHT * 8.0, to + Vector3.RIGHT * 8.0, to, Vector3(0, cos((a + b) * 0.5), sin((a + b) * 0.5)), part)

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = at
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = parts
		arrays[Mesh.ARRAY_INDEX] = index
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return out


static func _module(top: float, how: Dictionary) -> ArrayMesh:
	var s := Pieces.new()
	var deep: float = how.deep
	var foot: float = how.floor
	top -= 0.012
	s.face(Vector3(0, top, 0), Vector3(8, top, 0), Vector3(8, top, -deep), Vector3(0, top, -deep), Vector3.DOWN, 0)
	s.face(Vector3(0, foot, -deep), Vector3(8, foot, -deep), Vector3(8, top, -deep), Vector3(0, top, -deep), Vector3.BACK, 2)
	s.face(Vector3(0, foot, 0), Vector3(8, foot, 0), Vector3(8, foot, -deep), Vector3(0, foot, -deep), Vector3.UP, 3)
	# A column between two cells, a beam from it to the back and one along the middle.
	s.box(Vector3(-0.35, foot, -0.72), Vector3(0.35, top, -0.005), 1, "lrk")
	s.box(Vector3(-0.2, top - 0.42, -deep), Vector3(0.2, top, -0.72), 0, "lrb")
	s.box(Vector3(0, top - 0.3, -4.2), Vector3(8, top, -3.9), 0, "fkb")
	for x in [2.0, 6.0]:
		s.box(Vector3(x - 0.62, top - 0.42, -2.66), Vector3(x + 0.62, top - 0.35, -2.54), 4, "lrfkb")
		s.box(Vector3(x - 0.64, top - 0.35, -2.69), Vector3(x + 0.64, top - 0.31, -2.51), 7, "lrfk")
		for side in [-0.5, 0.5]: s.box(Vector3(x + side - 0.012, top - 0.31, -2.612), Vector3(x + side + 0.012, top, -2.588), 7, "lrfk")
	s.pipe(top - 0.42, -1.7, 0.055, 5)
	s.box(Vector3(0, top - 0.13, -3.45), Vector3(8, top - 0.05, -3.2), 7, "fkb")
	if how.parks:
		for i in 3:
			var x := 8.0 * (i + 0.5) / 3.0
			for side in [-0.72, 0.72]: s.box(Vector3(x + side - 0.3, foot, -5.42), Vector3(x + side + 0.3, foot + 0.11, -5.27), 6, "lrft")
	return s.mesh()


# The wall at the end of a hall, seen from inside. `way` 1 for the end from which x runs.
static func _end(top: float, how: Dictionary, way: float) -> ArrayMesh:
	var s := Pieces.new()
	var foot: float = how.floor
	# On the ground floor a pillar of the house stands before it.
	var x := (0.36 if how.parks else 0.02) * way
	s.face(Vector3(x, foot, 0), Vector3(x, top, 0), Vector3(x, top, -how.deep), Vector3(x, foot, -how.deep), Vector3(way, 0, 0), 2)
	return s.mesh()
