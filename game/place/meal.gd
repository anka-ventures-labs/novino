extends RefCounted
## What somebody who eats or drinks near the eye has before them, and how it grows less. With every bite or sip a share of the rest goes, so a meal never
## ends in the middle of a mouthful. The next order comes when almost nothing is left and nobody looks.
##
##   var meal := Meal.new(clip, actor, tables, id)     `tables`: where the low tables of the town stand
##   meal.step(phase, dt, camera)                      phase: 0 to 1 through one bite, as the crowd counts it
##   meal.clear()
##
## A drink stands in the glass that the hand holds (strangers.gd, _thing). Who sits by a food cart without a table has the bowl in the left hand. Any other
## bowl stands round the full one that addons/anka_world/roadside/trade.gd has
## baked into the table there: see meal.gdshader for why one sees only this one.

const Look := preload("res://place/meal.gdshader")
const KINDS := ["low_eat", "sit_eat"]
## What is left of the rest after one bite or sip, and when in the round it goes: as the chopsticks leave the bowl, and with the glass at the mouth.
const TAKES := {"low_eat": [0.955, 0.06], "sit_eat": [0.90, 0.36]}
## Below this something new is brought.
const ENDS := 0.10
const DRINKS := ["24110a", "6f4526", "7c3a10", "2e160b"]
## The low tables here: metres wide, high and deep. On a low stool a man's knees stand up to 0.55 m high, and with the engine's own 0.62 by 0.46 by 0.46 m they went through the top.
const TABLE := Vector3(0.80, 0.56, 0.56)
## Where trade.gd lays the two bowls on it.
const LAID := [Vector3(-0.27 * TABLE.x, TABLE.y, 0.24 * TABLE.z), Vector3(0.25 * TABLE.x, TABLE.y, -0.2 * TABLE.z)]
const BEFORE := Vector3(0.02, TABLE.y, 0.40)	# where a bowl would be, in the space of the figure

static var _meshes := {}
var left := 1.0	# how much of it is there
var shows := 1.0	# and how much one sees, which follows
var thing: MeshInstance3D
var held := false	# in the left hand
var _look: ShaderMaterial
var _how: Array
var _actor: Node3D
var _was := 0.0


func _init(clip: String, actor: Node3D, tables: Array[Transform3D], id: Variant) -> void:
	_how = TAKES[clip]
	# They come in the middle of a meal, and after some minutes at the same table it is the next one.
	var dice := absi(hash([id, Time.get_ticks_msec() / 240000]))
	left = pow(_how[0], dice % (28 if clip == "low_eat" else 12))
	shows = left
	thing = make(clip, dice)
	_look = thing.material_override
	_look.set_shader_parameter("left", shows)
	if clip == "sit_eat":
		actor.held.right.get_child(0).get_child(0).add_child(thing)
		return
	_actor = actor
	actor.add_child(thing)
	thing.top_level = true
	var near: Vector3 = actor.figure.global_transform.orthonormalized() * BEFORE
	var best := 0.45
	held = true
	for table in tables:
		if table.origin.distance_squared_to(near) > 1.5: continue
		for spot: Vector3 in LAID:
			var at := table * spot
			if at.distance_to(near) < best:
				best = at.distance_to(near)
				thing.global_position = at
				held = false
	_look.set_shader_parameter("round_full", 0.0 if held else 1.0)
	_follows()


# A bowl in the hand stays upright, whatever the hand does. After actor.step().
func _follows() -> void:
	if not held: return
	var side: Vector3 = _actor.figure.global_basis.orthonormalized() * Vector3(-0.90, 0.0, 0.42)
	thing.global_position = _actor.palm("left") + side * 0.062 - Vector3.UP * 0.050


func step(phase: float, dt: float, eye: Camera3D) -> void:
	_follows()
	if phase >= _how[1] and _was < _how[1] or phase < _was - 0.5 and phase >= _how[1]: left *= _how[0]
	_was = phase
	if left < ENDS and eye and not eye.is_position_in_frustum(thing.global_position):
		left = 1.0
		shows = 1.0
		_look.set_shader_parameter("left", shows)
	if shows <= left: return
	shows = maxf(left, shows - 0.12 * dt)
	_look.set_shader_parameter("left", shows)


func clear() -> void:
	if is_instance_valid(thing): thing.queue_free()


static func make(clip: String, dice := 0) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	var bowl := clip == "low_eat"
	if not _meshes.has(clip): _meshes[clip] = _bowl() if bowl else _drink()
	out.mesh = _meshes[clip]
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visibility_range_end = 30.0
	var look := ShaderMaterial.new()
	look.shader = Look
	look.set_shader_parameter("noodles", 1.0 if bowl else 0.0)
	look.set_shader_parameter("other", (dice / 7 % 97) / 97.0)
	look.set_shader_parameter("sinks", Vector4(0.014, 0.060, 0.042, 0.0745) if bowl else Vector4(-0.046, 0.034, 0.0268, 0.0315))
	look.set_shader_parameter("drink", Color(DRINKS[dice / 5 % DRINKS.size()]))
	out.material_override = look
	return out


static func _bowl() -> ArrayMesh:
	var s := _begin()
	var white := Color("d5d1c6").srgb_to_linear()
	white.a = 0.3
	# Outside, over the rim, and down inside.
	_turned(s, [Vector2(0.040, 0.0), Vector2(0.046, 0.0), Vector2(0.066, 0.030), Vector2(0.081, 0.056), Vector2(0.0895, 0.074)], white, Vector2(0, 2))
	_turned(s, [Vector2(0.0895, 0.074), Vector2(0.0885, 0.0755), Vector2(0.0855, 0.0745), Vector2(0.076, 0.056), Vector2(0.060, 0.030), Vector2(0.042, 0.013), Vector2(0.0, 0.011)], white, Vector2(0, 1))
	_turned(s, [Vector2(1.0, 0.0), Vector2(0.66, 0.0), Vector2(0.33, 0.0), Vector2(0.0, 0.0)], white, Vector2(1, 1))
	return s.commit()


static func _drink() -> ArrayMesh:
	var s := _begin()
	var tone := Color(1, 1, 1, 0.1)
	_turned(s, [Vector2(0.0, -0.046), Vector2(0.0268, -0.046)], tone, Vector2(-1, 0))
	_turned(s, [Vector2(0.0268, -0.046), Vector2(1.0, 0.0)], tone, Vector2(-1, 0), Vector2(1, 0))
	_turned(s, [Vector2(1.0, 0.0), Vector2(0.0, 0.0)], tone, Vector2(1, 0))
	var ice := Color(0.42, 0.46, 0.48, 0.12)
	for row in [[Vector3(0.010, 0.0, 0.007), Vector3(0.3, 0.4, 0.1)], [Vector3(-0.011, 0.002, 0.004), Vector3(-0.2, 1.3, 0.25)], [Vector3(0.001, -0.002, -0.013), Vector3(0.15, 2.2, -0.3)]]:
		var at := Transform3D(Basis.from_euler(row[1]), row[0])
		for face in [Basis.IDENTITY, Basis(Vector3.UP, PI / 2), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI / 2), Basis(Vector3.RIGHT, PI / 2), Basis(Vector3.RIGHT, -PI / 2)]:
			for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
				_point(s, at * (face * Vector3(corner.x, corner.y, 1.0) * 0.0075), at.basis * (face * Vector3.BACK), ice, Vector2(2, 0))
	return s.commit()


static func _begin() -> SurfaceTool:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	return s


static func _point(s: SurfaceTool, at: Vector3, normal: Vector3, colour: Color, kind: Vector2) -> void:
	s.set_normal(normal.normalized())
	s.set_color(colour)
	s.set_uv(kind)
	s.add_vertex(at)


# A line of points [how far out, how high] turned round the middle. `upper` is the kind of the last of them if that is another.
static func _turned(s: SurfaceTool, line: Array, colour: Color, kind: Vector2, upper := kind, sides := 20) -> void:
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var out := Vector2(b.y - a.y, a.x - b.x)
		if upper != kind: out = Vector2(1, 0)
		for k in sides:
			var p := [Vector2.from_angle(TAU * k / sides), Vector2.from_angle(TAU * (k + 1) / sides)]
			for corner in [[a, 0, kind], [b, 1, upper], [b, 0, upper], [a, 0, kind], [a, 1, kind], [b, 1, upper]]:
				var way: Vector2 = p[corner[1]]
				_point(s, Vector3(way.x * corner[0].x, corner[0].y, way.y * corner[0].x), Vector3(way.x * out.x, out.y, way.y * out.x), colour, corner[2])
