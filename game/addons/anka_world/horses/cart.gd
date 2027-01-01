extends Node3D
## A two-wheeled cart or covered carriage drawn behind a Mount. Follows the
## shafts with bounded articulation, stops at walls on walking/ground.gd or 3D
## physics, rolls its wheels and provides a driver bench() for Rider.bench().

const KINDS := {
	"cart": {"top": 5.0, "far": 2.55, "wide": 0.92, "bench": Vector3(0, 1.14, -0.66), "wheel_r": 0.62},
	"carriage": {"top": 7.0, "far": 2.35, "wide": 0.86, "bench": Vector3(0, 1.36, -0.93), "wheel_r": 0.62},
}
## Maximum shaft bend angle relative to the horse, radians.
const BENDS := 0.62

var kind := "cart"
var yaw := 0.0
var wall_mask := 1
var body_layer := 16
## Optional func(at: Vector3, speed: float) for audio/bank.gd wheel creaks.
var on_creak := Callable()

var _probe := PhysicsShapeQueryParameters3D.new()
var _wheels: Array[Node3D] = []
var _rolled := 0.0
var _creak_dist := 0.0
var _stood_pos := Vector3.INF
var _stood_yaw := NAN


func setup(what := "cart", visual: Node3D = null) -> void:
	kind = what if KINDS.has(what) else "cart"
	var r: float = float(KINDS[kind].wide)
	var ball := CapsuleShape3D.new()
	ball.radius = r - 0.06
	ball.height = 1.75
	_probe.shape = ball
	_probe.collision_mask = wall_mask
	var body := StaticBody3D.new()
	body.collision_layer = body_layer
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(r * 1.9, 1.3, 2.5)
	shape.shape = box
	shape.position = Vector3(0, 1.0, 0.1)
	body.add_child(shape)
	add_child(body)
	if visual != null:
		add_child(visual)
	elif DisplayServer.get_name() != "headless":
		_build()


func top() -> float:
	return float(KINDS[kind].top)


func hitch(mount: Node3D) -> void:
	mount.cart = self
	yaw = float(mount.yaw)
	_stand(mount, _hip(mount) - mount.forward() * float(KINDS[kind].far))
	_stood_pos = mount.global_position
	_stood_yaw = float(mount.yaw)


func unhitch(mount: Node3D) -> void:
	if is_instance_valid(mount) and mount.cart == self:
		mount.cart = null


func bench() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, KINDS[kind].bench as Vector3)


func tail() -> Vector3:
	return global_position + global_basis.z * 1.7


func wheels_rolled() -> float:
	return _rolled


## Before the horse moves: true if the cart stays clear of walls (or is already wedged and freeing itself).
func allows(mount: Node3D, dt: float) -> bool:
	var next := _axle(global_position, float(mount.yaw), _hip(mount) + mount.forward() * float(mount.speed) * dt)
	next.y = global_position.y
	return _free(mount, next) or not _free(mount, global_position)


## After the horse moves: trails the axle behind the horse's hip and rolls the wheels.
func follow(mount: Node3D, dt: float) -> void:
	var h_pos: Vector3 = mount.global_position
	if float(mount.speed) == 0.0 and float(mount.spin) == 0.0 and not bool(mount.flying) and _stood_pos == h_pos and _stood_yaw == float(mount.yaw):
		return
	var was := global_position
	_stand(mount, _axle(global_position, float(mount.yaw), _hip(mount)))
	_stood_pos = h_pos
	_stood_yaw = float(mount.yaw)
	var travel := (global_position - was).dot(-global_basis.z)
	_rolled += travel / float(KINDS[kind].wheel_r)
	for w in _wheels: w.rotation.x = -_rolled
	if on_creak.is_valid() and absf(float(mount.speed)) > 1.0:
		_creak_dist += absf(travel)
		if _creak_dist >= 2.2:
			_creak_dist = 0.0
			on_creak.call(global_position, absf(float(mount.speed)))


func _hip(mount: Node3D) -> Vector3:
	var half: float = mount.half_length() if mount.has_method("half_length") else 0.65
	return mount.global_position - mount.forward() * (half + 0.15)


func _axle(from: Vector3, ahead: float, hip: Vector3) -> Vector3:
	var to := Vector3(hip.x - from.x, 0.0, hip.z - from.z)
	var a := atan2(-to.x, -to.z) if to.length() > 0.1 else ahead
	a = ahead + clampf(wrapf(a - ahead, -PI, PI), -BENDS, BENDS)
	return hip - Basis(Vector3.UP, a) * Vector3.FORWARD * float(KINDS[kind].far)


func _free(mount: Node3D, at: Vector3) -> bool:
	var r: float = float(KINDS[kind].wide) - 0.06
	if mount.has_method("_blocks"):
		var blocks: Dictionary = mount._blocks()
		for id in blocks:
			if mount._box_hit(blocks[id], at, at.y, r, false).x > 0.0:
				return false
	if bool(mount.get("use_physics")) and is_inside_tree():
		var space := get_world_3d().direct_space_state
		if space:
			_probe.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 1.5, 0))
			if not space.intersect_shape(_probe, 1).is_empty():
				return false
	return true


func _stand(mount: Node3D, at: Vector3) -> void:
	var hip := _hip(mount)
	var to := Vector3(hip.x - at.x, 0.0, hip.z - at.z)
	yaw = atan2(-to.x, -to.z)
	var y: float = mount._floor(at, mount.global_position.y) if mount.has_method("_floor") else mount.global_position.y
	if is_nan(y): y = mount.global_position.y
	global_position = Vector3(at.x, y, at.z)
	var rise := atan2(mount.global_position.y - y, maxf(1.0, to.length())) * 0.8
	global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clampf(rise, -0.4, 0.4))


func _build() -> void:
	var wood := _stain(Color("4b2d1c"))
	var lacquer := _stain(Color("5a1712"), 0.45)
	var cloth := _stain(Color("2d3a46"), 0.95)
	var iron := _stain(Color("2a2724"), 0.6)
	_box(Vector3(1.24, 0.09, 2.1), Vector3(0, 0.86, 0.15), wood)
	for x: float in [-0.59, 0.59]:
		_box(Vector3(0.05, 0.42, 1.5), Vector3(x, 1.11, 0.42), lacquer if kind == "carriage" else wood)
		_box(Vector3(0.07, 0.07, 2.9), Vector3(x * 0.86, 0.82, -1.9), wood)
		if kind == "carriage":
			for z: float in [-0.32, 1.16]: _box(Vector3(0.06, 1.22, 0.06), Vector3(x, 1.5, z), wood)
			_box(Vector3(0.03, 0.72, 1.44), Vector3(x, 1.68, 0.42), cloth)
	if kind == "carriage":
		_box(Vector3(1.2, 1.12, 0.03), Vector3(0, 1.48, 1.17), cloth)
		_box(Vector3(1.18, 0.95, 0.03), Vector3(0, 1.56, -0.33), cloth)
		for i in 7:
			var a := lerpf(-1.05, 1.05, i / 6.0)
			var slat := _box(Vector3(0.30, 0.04, 2.0), Vector3(sin(a) * 0.70, 1.92 + cos(a) * 0.34, 0.34), cloth)
			slat.rotation.z = -a
		_box(Vector3(1.1, 0.06, 0.36), Vector3(0, 1.24, -0.98), wood)
		_box(Vector3(1.1, 0.34, 0.05), Vector3(0, 1.05, -0.82), lacquer)
	else:
		_box(Vector3(1.2, 0.42, 0.05), Vector3(0, 1.11, 1.17), wood)
		_box(Vector3(1.1, 0.06, 0.36), Vector3(0, 1.02, -0.68), wood)
	for x: float in [-0.76, 0.76]:
		var wheel := Node3D.new()
		wheel.position = Vector3(x, 0.62, 0.2)
		add_child(wheel)
		var rim := TorusMesh.new()
		rim.inner_radius = 0.53
		rim.outer_radius = 0.62
		rim.ring_segments = 8
		rim.rings = 28
		var ring := MeshInstance3D.new()
		ring.mesh = rim
		ring.rotation.z = PI * 0.5
		ring.material_override = iron
		wheel.add_child(ring)
		for i in 9:
			var spoke := _box(Vector3(0.04, 0.54, 0.05), Vector3.ZERO, wood, wheel)
			spoke.rotation.x = TAU * i / 9.0
			spoke.position = Basis(Vector3.RIGHT, TAU * i / 9.0) * Vector3(0, 0.28, 0)
		_box(Vector3(0.16, 0.18, 0.18), Vector3.ZERO, wood, wheel)
		_wheels.append(wheel)


static func _stain(c: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _box(size: Vector3, at: Vector3, of: Material, to: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	m.material_override = of
	(to if to else self).add_child(m)
	return m
