extends Node3D
## Lamps of the traffic at night. The engine lights them on the car itself and throws light only for the car of the player. This adds what one sees of all others
## first: a glow round each lamp, the light of the low beam on the road, and, for wet streets, where the lamps are (the engine's paving draws them in the water). One draw.

const REACH := 130.0
const MOST := 40
## As many as the engine's paving and spray.gdshader take.
const IN_WATER := 12
const HEAD := Vector3(1.0, 0.95, 0.86)
const TAIL := Vector3(1.0, 0.055, 0.03)
var _main: Node
var _look := ShaderMaterial.new()
var _many := MultiMesh.new()
var _node := MultiMeshInstance3D.new()
var _paving: RefCounted
var _told := 0
## Which vehicles a house hides, by what traffic.gd made for them. Six of the near ones at most are looked at anew in a frame.
var _hid := {}
var _turn := 0
## The vehicles within reach, nearest first: [metres, pose, vehicle]. Reckoned at night, and by day while the road is wet.
var near := []
## Another material that wants to know the lamps, and which way each shines: spray.gd.
var spray: ShaderMaterial


## `paving` draws the lamps in the water.
func setup(main: Node, paving: RefCounted) -> void:
	_main = main
	_paving = paving
	_look.shader = preload("beams.gdshader")
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_colors = true
	_many.use_custom_data = true
	_many.mesh = QuadMesh.new()
	_many.instance_count = MOST * 6
	_many.visible_instance_count = 0
	_node.multimesh = _many
	_node.material_override = _look
	_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_node)


func step(eye: Vector3, night: float) -> void:
	visible = night > 0.02
	near = []
	if visible or spray and _main.wet.amount > 0.05: _gather(eye)
	if not visible:
		_tell([])
		return
	_look.set_shader_parameter("damp", 1.0 + 0.9 * _main.rain)
	var n := 0
	var seen := []
	_turn += 1
	var was := _hid
	_hid = {}
	var skyline = _main.parts.ground.skyline
	for i in near.size():
		var row: Array = near[i]
		var at: Transform3D = row[1]
		var kind: Dictionary = row[2].kind
		var bike: bool = kind.get("as", "car") == "motorcycle"
		var half: float = kind.length * 0.5
		var side: float = 0.0 if bike else kind.width * 0.36
		var ahead := -at.basis.z
		if seen.size() < IN_WATER and _main.wet.amount > 0.01:
			var key: int = row[2].id
			_hid[key] = was[key] if was.has(key) and i % 7 != _turn % 7 else skyline.hidden(eye, at.origin + Vector3.UP * 0.8)
		var share: float = smoothstep(REACH, REACH * 0.7, row[0]) * night
		for back in [false, true]:
			var way := -ahead if back else ahead
			var middle := at.origin + way * (half * (0.8 if bike else 0.95)) + Vector3.UP * (0.85 if back or bike else 0.7)
			var faces := smoothstep(-0.1, 0.75, way.dot((eye - middle).normalized()))
			var power := (0.4 if row[2].brake else 0.13) if back else 0.11
			if faces <= 0.0: continue
			for s in ([0.0] if bike else [-side, side]):
				_put(n, Transform3D(Basis.from_scale(Vector3.ONE * (0.7 if back else 1.1)), middle + at.basis.x * s), (TAIL if back else HEAD) * power * faces * share, 0.0)
				n += 1
			if back:
				# Red light on the road right behind it. The streak in the water begins where water mirrors the lamp, some metres nearer to the eye, and hung there by itself.
				_put(n, Transform3D(Basis(at.basis.x * (1.6 if bike else 3.0), way * -2.8, Vector3.UP), at.origin + way * (half * 0.9 + 1.4) + Vector3.UP * 0.07), TAIL * (0.45 if row[2].brake else 0.24) * share, 2.0)
				n += 1
			if seen.size() < IN_WATER and not _hid.get(row[2].id, true): seen.append([middle, (9.0 if row[2].brake else 4.0) if back else 9.0 * faces, TAIL if back else HEAD, way])
		# The beam on the road: a square on its back, its foot at the bumper.
		var lying := Basis(at.basis.x * 9.0, ahead * -17.0, Vector3.UP)
		_put(n, Transform3D(lying, at.origin + ahead * (half + 8.5) + Vector3.UP * 0.07), HEAD * (0.10 if bike else 0.2) * share * lerpf(1.0, 0.5, _main.wet.amount), 1.0)
		n += 1
	_many.visible_instance_count = n
	_many.custom_aabb = AABB(eye - Vector3(REACH, 20, REACH), Vector3(REACH, 20, REACH) * 2.0)
	_tell(seen if _main.wet.amount > 0.01 else [])


func _gather(eye: Vector3) -> void:
	for v: Dictionary in _main.traffic.vehicles:
		if v.away: continue
		var at: Transform3D = _main.traffic.pose(v)
		var far := at.origin.distance_to(eye)
		if far < REACH: near.append([far, at, v])
	near.sort_custom(func(a, b): return a[0] < b[0])
	near.resize(mini(near.size(), MOST))


func _put(i: int, at: Transform3D, tone: Vector3, lies: float) -> void:
	_many.set_instance_transform(i, at)
	_many.set_instance_color(i, Color(tone.x, tone.y, tone.z))
	_many.set_instance_custom_data(i, Color(lies, 0, 0, 0))


func _tell(seen: Array) -> void:
	if seen.is_empty() and _told == 0: return
	_told = seen.size()
	var lamps := PackedVector4Array()
	var tones := PackedVector3Array()
	var ways := PackedVector3Array()
	for one in seen:
		lamps.append(Vector4(one[0].x, one[0].y, one[0].z, one[1]))
		tones.append(one[2])
		ways.append(one[3])
	_paving.car_lamps(lamps, tones)
	if spray == null: return
	lamps.resize(IN_WATER)
	tones.resize(IN_WATER)
	ways.resize(IN_WATER)
	spray.set_shader_parameter("car_ways", ways)
	spray.set_shader_parameter("cars", _told)
	spray.set_shader_parameter("car_lamps", lamps)
	spray.set_shader_parameter("car_tones", tones)
