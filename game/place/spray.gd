extends MultiMeshInstance3D
## Spray behind the wheels of whatever drives on a wet road near the eye: the more the faster it goes and the more water lies. One draw for all, and none while the road is dry
## or nobody is fast enough. All of its movement is in spray.gdshader. Here a wheel only gets its place, its speed and its water. beams.gd says where lamps shine.

const REACH := 50.0
const MOST := 8
## Squares behind one wheel: mist, then drops.
const MIST := 16
const DROPS := 9
const SLOW := 3.5
var look := ShaderMaterial.new()
var _seconds := 0.0
## Pictures after the start in which one wheel without water is drawn: nothing can be seen of it, and the first rain has nothing left to compile.
var _early := 20


func _init() -> void:
	look.shader = preload("spray.gdshader")
	look.set_shader_parameter("cloud", _cloud())
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _bundle()
	multimesh.instance_count = MOST * 4
	multimesh.visible_instance_count = 0
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## `movers`: [metres away, pose, {"kind", "v"}], the nearest first. `water`: 0 for a dry road. `light`: on a white card outside.
func step(dt: float, eye: Vector3, movers: Array, water: float, light: Vector3) -> void:
	_seconds = fposmod(_seconds + dt, 850.0)
	var n := 0
	if water > 0.05:
		for i in mini(movers.size(), MOST):
			var pace: float = absf(movers[i][2].v)
			if movers[i][0] > REACH: break
			if pace < SLOW: continue
			var at: Transform3D = movers[i][1]
			var kind: Dictionary = movers[i][2].kind
			var bike: bool = kind.get("as", "car") == "motorcycle"
			var half: float = kind.get("axles", kind.length * 0.6) * 0.5
			var aside: float = 0.0 if bike else kind.width * 0.4
			# Broad tyres throw more, and those in front throw it at the arch and the sill.
			var share := (0.65 if bike else 1.0) * smoothstep(0.05, 0.6, water)
			if movers[i][2].v < 0.0: at.basis = at.basis.rotated(Vector3.UP, PI)
			for front in [false, true]:
				for s: float in ([0.0] if bike else [-1.0, 1.0]):
					multimesh.set_instance_transform(n, Transform3D(at.basis, at.origin + at.basis.z * (half * (-1.0 if front else 1.0) + 0.25) + at.basis.x * aside * s))
					multimesh.set_instance_custom_data(n, Color(pace, share * (0.4 if front else 1.0), -s, fposmod(i * 0.317 + n * 0.173, 1.0)))
					n += 1
	if n == 0 and _early > 0:
		multimesh.set_instance_transform(0, Transform3D(Basis(), eye))
		multimesh.set_instance_custom_data(0, Color(0, 0, 0, 0))
		n = 1
	_early = maxi(_early - 1, 0)
	visible = n > 0
	if not visible: return
	multimesh.visible_instance_count = n
	custom_aabb = AABB(eye - Vector3(REACH, 10, REACH), Vector3(REACH, 10, REACH) * 2.0)
	look.set_shader_parameter("seconds", _seconds)
	look.set_shader_parameter("day", light)


static func _bundle() -> ArrayMesh:
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var which := PackedVector2Array()
	for i in MIST + DROPS:
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			at.append(Vector3(c.x - 0.5, 0.5 - c.y, 0))
			uv.append(c)
			which.append(Vector2(i + 1, 0.0 if i < MIST else 1.0))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = at
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_TEX_UV2] = which
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return mesh


# Plain noise, for the billows of mist and, looked at from near by, for drops.
static func _cloud() -> ImageTexture:
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var bytes := PackedByteArray()
	bytes.resize(64 * 64)
	for i in bytes.size(): bytes[i] = dice.randi() & 255
	var image := Image.create_from_data(64, 64, false, Image.FORMAT_L8, bytes)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
