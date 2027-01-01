extends Node3D
## Trees of a street stand in the paving as in life: in a square pit with a low border of stone and earth in it. Until now each trunk came straight out of the slabs, in every street of the town.
## Which trees: those on a pavement or on the paved part of a plot, by the maps of what lies where (data/finish/lies.bin, data/lawns.bin). A border lies along the street, whose way the map of the ground knows.
## That streets here have such pits, and their sizes, is an estimate.

const Spread := preload("res://addons/anka_world/roadside/spread.gd")
const Paving := preload("res://addons/anka_world/paving/paving.gd")
const FINISH := "res://data/finish/"
const LAWNS := "res://data/lawns.bin"
# As in LIES, paving/paving.gd.
const ROAD := 1
const PAVEMENT := 2
const GROUND := 5
## Half of a pit from edge to edge, how wide its border is and how far that stands over the slabs.
const HALF := 0.55
const STONE := 0.11
const HIGH := 0.035
## How much of its edges is worn off.
const WORN := 0.025
const SEEN := 90.0
var many := 0
var _trees := {}
var _grove


func setup(finish: Node3D) -> void:
	var grove: Node3D = finish.grove
	_grove = grove
	for kind: Dictionary in grove._kinds.values():
		for v in kind.variants.size(): if kind.variants[v].height >= grove.TREE: _trees[kind.number * 256 + v] = true
	var town: Array = finish.book.maps.town
	var lies := Image.new()
	lies.load_webp_from_buffer(FileAccess.get_file_as_bytes(FINISH + "lies.bin"))
	var land: Image = Paving.map(FINISH + "land.bin").get_image()
	var lawns: Image = Paving.map(LAWNS).get_image()
	var poses: Array[Transform3D] = []
	for cell: Array in grove._cells.values():
		for i in cell[0].size():
			if not _trees.has(cell[1][i]): continue
			var at: Vector3 = cell[0][i]
			var uv := Vector2((at.x - town[0]) / town[2], (at.z - town[1]) / town[3])
			if uv.x < 0.01 or uv.y < 0.01 or uv.x > 0.99 or uv.y > 0.99: continue
			if not _paved(lies, lawns, uv): continue
			var along := land.get_pixelv(Vector2i(uv * Vector2(land.get_size()))).g * PI
			poses.append(Transform3D(Basis(Vector3.UP, -along), at))
	many = poses.size()
	Spread.lay(self, _border(), poses, finish.paving.material("kerb"), SEEN, false, [], "tree pits")
	Spread.lay(self, _earth(), poses, finish.paving.material("soil"), SEEN, false, [], "earth in tree pits")


# On a pavement, on the paved part of a plot, or so near to the kerb that the map, whose squares are a metre wide, has the road there.
static func _paved(lies: Image, lawns: Image, uv: Vector2) -> bool:
	var spot := Vector2i(uv * Vector2(lies.get_size()))
	var what := roundi(lies.get_pixelv(spot).r * 255.0)
	if what == PAVEMENT: return true
	if what == GROUND: return lawns.get_pixelv(Vector2i(uv * Vector2(lawns.get_size()))).r < 0.25
	if what != ROAD: return false
	for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: if roundi(lies.get_pixelv(spot + side).r * 255.0) == PAVEMENT: return true
	return false


# Walls and trunks already stop the camera arm. A low crown beside the
# arm can still fill the lens. Pull in along that same clear line, with
# a soft boundary so a passing tree cannot cause a hard camera cut.
func uncovered(eye: Vector3, focus: Vector3, keep: float) -> Vector3:
	if not _grove or _trees.is_empty() or eye.distance_to(focus) <= keep: return eye
	var here := Vector2(eye.x, eye.z)
	var size: float = _grove.profile.cell
	var low := ((here - Vector2.ONE * 3.0) / size).floor()
	var high := ((here + Vector2.ONE * 3.0) / size).floor()
	var amount := 0.0
	for x in range(int(low.x), int(high.x) + 1):
		for z in range(int(low.y), int(high.y) + 1):
			var cell: Array = _grove._cells.get(Vector2i(x, z), [])
			if not cell: continue
			for i in cell[0].size():
				var at: Vector3 = cell[0][i]
				var high_up := eye.y - at.y
				if high_up < 1.35 or high_up > 6.5: continue
				var gap := here.distance_squared_to(Vector2(at.x, at.z))
				if gap > 9 or not _trees.has(cell[1][i]): continue
				var level := smoothstep(1.35, 1.8, high_up) * (1.0 - smoothstep(5.8, 6.5, high_up))
				amount = maxf(amount, level * (1.0 - smoothstep(1.7, 3.0, sqrt(gap))))
	return eye.move_toward(focus, (eye.distance_to(focus) - keep) * amount)


# Four stones. What they stand on slopes a little, so they go down into it. Their edges are worn off at 45 degrees and catch light from above: as plain uprights these few centimetres were black
# lines under street lamps, which also have the dirt that tyres leave on a kerb.
static func _border() -> ArrayMesh:
	var out := SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := HALF - STONE
	var b := HALF - WORN
	var c := a + WORN
	var foot := HIGH - WORN
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI * 0.5)
		_face(out, turn, [Vector3(-b, HIGH, b), Vector3(b, HIGH, b), Vector3(c, HIGH, c), Vector3(-c, HIGH, c)], Vector3.UP)
		_face(out, turn, [Vector3(-HALF, foot, HALF), Vector3(HALF, foot, HALF), Vector3(b, HIGH, b), Vector3(-b, HIGH, b)], Vector3(0, 1, 1).normalized())
		_face(out, turn, [Vector3(a, foot, a), Vector3(-a, foot, a), Vector3(-c, HIGH, c), Vector3(c, HIGH, c)], Vector3(0, 1, -1).normalized())
		_face(out, turn, [Vector3(-HALF, -0.1, HALF), Vector3(HALF, -0.1, HALF), Vector3(HALF, foot, HALF), Vector3(-HALF, foot, HALF)], Vector3.BACK)
	return out.commit()


static func _earth() -> ArrayMesh:
	var out := SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := HALF - STONE
	_face(out, Basis(), [Vector3(-a, 0.012, a), Vector3(a, 0.012, a), Vector3(a, 0.012, -a), Vector3(-a, 0.012, -a)], Vector3.UP)
	return out.commit()


# Seen from the side to which `n` points.
static func _face(out: SurfaceTool, turn: Basis, c: Array, n: Vector3) -> void:
	for i in [0, 2, 1, 0, 3, 2]:
		out.set_normal(turn * n)
		out.set_uv(Vector2(c[i].x, c[i].y))
		out.add_vertex(turn * c[i])
