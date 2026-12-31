extends Node3D
## A bat, a bamboo broom or a brick, made here from a few numbers: no model, no edge and no point. +Y runs from the hand to the far end, and nought is where the
## right hand holds it. In a fist it is moved by place/fighter_host.gd, and on the ground it lies as a body of its own.
##
##   var bat := Prop.make("bat")
##   var lying := Prop.loose(bat, at, way)

## `grip` is from the butt to the right hand, `tip` from there to the far end, `hits` where it strikes. Metres.
const KINDS := {
	"bat": {"grip": 0.17, "tip": 0.66, "hits": 0.52, "thick": 0.034, "kilos": 0.9},
	"stick": {"grip": 0.32, "tip": 1.26, "hits": 1.14, "thick": 0.05, "kilos": 0.7},
	# Vietnam's plain brick of 210 by 100 by 60 mm, with holes. It is thrown and not swung.
	"brick": {"grip": 0.105, "tip": 0.105, "hits": 0.0, "thick": 0.034, "kilos": 1.6}}
## Radius by the metre from the butt: a youth bat of 83 cm. By eye, from what a bat looks like.
const BAT := [[0.0, 0.0], [0.004, 0.022], [0.016, 0.025], [0.026, 0.017], [0.04, 0.0125], [0.28, 0.0135], [0.42, 0.019], [0.54, 0.029], [0.62, 0.0335], [0.79, 0.034],
	[0.815, 0.030], [0.828, 0.016], [0.83, 0.0]]

static var _made := {}
static var _sound: AudioStreamWAV

var kind := ""


static func make(what: String) -> Node3D:
	if not KINDS.has(what):
		push_error("Nothing to hold is called " + what)
		return null
	var out: Node3D = load("res://place/prop.gd").new()
	out.kind = what
	out.name = what.capitalize()
	if not _made.has(what): _made[what] = {"bat": _bat, "stick": _broom, "brick": _brick}[what].call()
	var seen := MeshInstance3D.new()
	seen.mesh = _made[what]
	seen.position.y = -KINDS[what].grip
	out.add_child(seen)
	return out


## Where it strikes, in the world.
func far() -> Vector3: return global_transform * Vector3(0, KINDS[kind].hits, 0)


## The same thing on the ground. Nobody trips over it: it rests on the scenery and is felt by nothing else.
static func loose(what: Node3D, push := Vector3.ZERO) -> RigidBody3D:
	var body := RigidBody3D.new()
	var how: Dictionary = KINDS[what.kind]
	var place := (what.global_transform if what.is_inside_tree() else what.transform).orthonormalized()
	body.mass = how.kilos
	body.collision_layer = 0
	body.collision_mask = 1
	body.angular_damp = 1.5
	body.linear_damp = 0.4
	body.set_meta("prop", what.kind)
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = how.thick
	shape.shape.height = how.grip + how.tip
	shape.position.y = (how.tip - how.grip) * 0.5
	body.add_child(shape)
	if what.get_parent(): what.get_parent().remove_child(what)
	body.add_child(what)
	what.transform = Transform3D.IDENTITY
	body.transform = place
	body.linear_velocity = push
	body.angular_velocity = Vector3(push.z, 0.6, -push.x) * 1.4
	return body


# --- how they are made

static func _bat() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	_turned(mesh, BAT.filter(func(row): return row[0] <= 0.281), _paint("20242b", 0.92))
	_turned(mesh, BAT.filter(func(row): return row[0] >= 0.279 and row[0] <= 0.54), _paint("c9ced6", 0.34, 0.75))
	_turned(mesh, [[0.54, 0.029], [0.56, 0.0305]], _paint("e5484d", 0.5))
	_turned(mesh, [[0.56, 0.0305], [0.62, 0.0335], [0.76, 0.034]], _paint("c9ced6", 0.34, 0.75))
	_turned(mesh, [[0.76, 0.034], [0.775, 0.034]], _paint("e5484d", 0.5))
	_turned(mesh, [[0.775, 0.034], [0.79, 0.034], [0.815, 0.030], [0.828, 0.016], [0.83, 0.0]], _paint("c9ced6", 0.34, 0.75))
	return mesh


# A pole with a joint every 24 cm and a bundle of twigs at the far end, tied twice.
static func _broom() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var pole := [[0.0, 0.0], [0.002, 0.014]]
	for i in 5:
		var at := 0.24 * i
		pole.append_array([[at + 0.01, 0.0145], [at + 0.226, 0.0138], [at + 0.234, 0.0168], [at + 0.24, 0.0168]])
	_turned(mesh, pole, _paint("c2a35a", 0.55))
	_turned(mesh, [[1.16, 0.0], [1.165, 0.021], [1.24, 0.03], [1.42, 0.052], [1.56, 0.062], [1.58, 0.0]], _paint("8a6a3c", 1.0), 9)
	for at in [1.19, 1.245]: _turned(mesh, [[at, 0.026], [at + 0.004, 0.034], [at + 0.012, 0.034], [at + 0.016, 0.026]], _paint("b8322f", 0.8))
	return mesh


# In the hand it lies along the knuckles and out of the palm. Its middle is where a bat has its butt and half of its grip.
static func _brick() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var block := BoxMesh.new()
	block.size = Vector3(0.1, 0.21, 0.06)
	var tool := SurfaceTool.new()
	tool.append_from(block, 0, Transform3D(Basis(), Vector3(0, KINDS.brick.grip, 0)))
	tool.set_material(_paint("a5492f", 0.95))
	tool.commit(mesh)
	return mesh


static func _turned(mesh: ArrayMesh, rows: Array, paint: Material, sides := 16) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, rows.size()):
		for s in sides:
			for corner in [[i - 1, s], [i, s], [i, s + 1], [i - 1, s], [i, s + 1], [i - 1, s + 1]]:
				var turn: float = TAU * corner[1] / sides
				var row: Array = rows[corner[0]]
				var slope: float = (rows[i][1] - rows[i - 1][1]) / maxf(rows[i][0] - rows[i - 1][0], 1e-4)
				tool.set_normal(Vector3(cos(turn), -slope, sin(turn)).normalized())
				tool.add_vertex(Vector3(cos(turn) * row[1], row[0], sin(turn) * row[1]))
	tool.set_material(paint)
	tool.commit(mesh)


static func _paint(color: String, rough: float, metal := 0.0) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = Color(color)
	out.roughness = rough
	out.metallic = metal
	out.cull_mode = BaseMaterial3D.CULL_DISABLED
	return out


## The thwack: a slap, a dull body under it and a little ring of the tube. Computed, not recorded.
static func thwack() -> AudioStreamWAV:
	if _sound: return _sound
	const RATE := 32000
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var data := PackedByteArray()
	data.resize(RATE * 32 / 100 * 2)
	var soft := 0.0
	@warning_ignore("integer_division")
	for i in data.size() / 2:
		var t := float(i) / RATE
		soft = lerpf(soft, random.randf_range(-1.0, 1.0), 0.45)
		var slap := soft * exp(-t * 95.0) * 1.1
		var thud := sin(TAU * (92.0 * t + 46.0 * (1.0 - exp(-t * 38.0)) / 38.0)) * exp(-t * 21.0) * 0.8
		var ring := (sin(TAU * 1180.0 * t) + 0.5 * sin(TAU * 2070.0 * t)) * exp(-t * 34.0) * 0.12
		data.encode_s16(i * 2, int(tanh((slap + thud + ring) * 1.25) * 30000.0 * minf(1.0, t * 2500.0)))
	_sound = AudioStreamWAV.new()
	_sound.format = AudioStreamWAV.FORMAT_16_BITS
	_sound.mix_rate = RATE
	_sound.data = data
	return _sound


static func forget() -> void:
	_made.clear()
	_sound = null
