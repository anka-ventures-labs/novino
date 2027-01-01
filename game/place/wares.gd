extends RefCounted
## What shops put out that the engine does not make: a folding board with nothing on it, a rail of clothes, a bucket of cut flowers, parcels and old tyres. Few corners,
## for many stand about. For the engine's ware shader: the origin is on the ground, +Z faces the street, and what is white takes the colour of its copy.

const Kit := preload("res://addons/anka_world/roadside/kit.gd")
const UP := Basis(Vector3.RIGHT, -PI / 2)
const CLOTH := ["d8d2c4", "2c3550", "a63d40", "e6b8b0", "50624f", "ece8e0", "3a3a3c", "c79a4b", "7a94b0", "8a5a6b", "f0eee8", "6b5a48"]


static func make(kind: String) -> ArrayMesh:
	var s := Kit.Shapes.new()
	match kind:
		"board": _board(s)
		"rail": _rail(s)
		"flowers": _flowers(s)
		"boxes": _boxes(s)
		"tyres": _tyres(s)
	return Kit._done(s)


# Frame in the colour of the copy, a dark face within it, wiped clean.
static func _board(s: Kit.Shapes) -> void:
	for z in [-1.0, 1.0]:
		var tilt := Basis(Vector3.RIGHT, -z * 0.2)
		Kit._box(s, Vector3(0, 0.5, z * 0.1), Vector3(0.6, 0.98, 0.018), Kit.tone("ffffff", 0.6), tilt, 0.004)
		Kit._box(s, Vector3(0, 0.53, z * 0.1) + tilt * Vector3(0, 0, z * 0.01), Vector3(0.52, 0.84, 0.006), Kit.tone("30363a", 0.75), tilt, 0.001)


static func _rail(s: Kit.Shapes) -> void:
	var steel := Kit.tone("b9bdbd", 0.3)
	for x in [-0.8, 0.8]:
		s.tube(PackedVector3Array([Vector3(x, 0.06, 0), Vector3(x, 1.45, 0)]), PackedFloat32Array([0.014]), 6, steel)
		s.tube(PackedVector3Array([Vector3(x, 0.05, -0.24), Vector3(x, 0.05, 0.24)]), PackedFloat32Array([0.014]), 6, steel)
	s.tube(PackedVector3Array([Vector3(-0.84, 1.45, 0), Vector3(0.84, 1.45, 0)]), PackedFloat32Array([0.014]), 6, steel)
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for i in 17:
		var x := -0.7 + i * 0.0875 + dice.randf_range(-0.012, 0.012)
		var long := dice.randf_range(0.55, 0.95)
		var wide := dice.randf_range(0.19, 0.23)
		var tone := Kit.tone(CLOTH[dice.randi() % CLOTH.size()], 0.92)
		# A shirt or a dress from the side of its hanger: neck, shoulder, sleeve, hem.
		var half := [Vector2(0.05, 0.0), Vector2(wide * 0.78, -0.055), Vector2(wide + 0.03, -0.27), Vector2(wide - 0.045, -0.31), Vector2(wide * 0.66, -0.19), Vector2(wide * 0.6, -0.42), Vector2(wide * dice.randf_range(0.66, 0.9), -long)]
		var outline := PackedVector2Array(half)
		for k in range(half.size() - 1, -1, -1): outline.append(Vector2(-half[k].x, half[k].y))
		s.plate(Transform3D(Basis(Vector3.UP, dice.randf_range(-0.38, 0.38)) * Basis(Vector3.FORWARD, dice.randf_range(-0.04, 0.04)), Vector3(x, 1.39, 0)), outline, dice.randf_range(0.014, 0.03), tone, 0.006)
		s.tube(PackedVector3Array([Vector3(x, 1.38, 0), Vector3(x, 1.46, 0)]), PackedFloat32Array([0.004]), 3, steel)


static func _flowers(s: Kit.Shapes) -> void:
	s.turned(Transform3D(UP, Vector3.ZERO), PackedVector2Array([Vector2(0.10, 0.0), Vector2(0.135, 0.27), Vector2(0.145, 0.28), Vector2(0.125, 0.28), Vector2(0.0, 0.25)]), 10, Kit.tone("5f6a6e", 0.45))
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i in 16:
		var round_ := i * 2.4
		var out := 0.03 + 0.17 * sqrt((i + 0.5) / 16.0)
		var tip := Vector3(cos(round_) * out, 0.62 - out * 0.55 + dice.randf_range(-0.03, 0.03), sin(round_) * out)
		s.tube(PackedVector3Array([Vector3(tip.x * 0.4, 0.24, tip.z * 0.4), tip]), PackedFloat32Array([0.004]), 3, Kit.tone("4d6b32", 0.8))
		var lean := Basis(Quaternion(Vector3.UP, (tip - Vector3(0, 0.1, 0)).normalized()))
		var large := dice.randf_range(0.03, 0.042)
		s.turned(Transform3D(lean * UP, tip), PackedVector2Array([Vector2(large * 0.35, -large * 0.5), Vector2(large, large * 0.25), Vector2(large * 0.75, large * 0.75), Vector2(0, large * 0.55)]), 7, Kit.tone("ffffff", 0.75))
		# Two leaves on each stalk.
		for k in 2:
			var way := Basis(Vector3.UP, round_ + k * 2.6 + 0.5)
			var foot := Vector3(tip.x * 0.75, 0.36 + 0.07 * k, tip.z * 0.75)
			s.skin([PackedVector3Array([foot, foot + way * Vector3(0.035, 0.05, 0.035)]), PackedVector3Array([foot + way * Vector3(-0.02, 0.05, 0.05), foot + way * Vector3(0.0, 0.07, 0.11)])], Kit.tone(["47692f", "5b7f3c"][k], 0.7))


static func _boxes(s: Kit.Shapes) -> void:
	for row in [[Vector3(-0.02, 0.17, 0.0), Vector3(0.56, 0.34, 0.42), 0.04], [Vector3(0.03, 0.47, 0.01), Vector3(0.44, 0.26, 0.36), -0.14], [Vector3(-0.02, 0.69, -0.02), Vector3(0.32, 0.18, 0.26), 0.3]]:
		var turn := Basis(Vector3.UP, row[2])
		Kit._box(s, row[0], row[1], Kit.tone(["b08a5c", "a67f52", "bb9668"][int(row[2] * 10.0 + 2.0) % 3], 0.9), turn, 0.006)
		# Tape over the lid and down the front.
		Kit._box(s, row[0], Vector3(0.05, row[1].y + 0.004, row[1].z + 0.004), Kit.tone("cdb88a", 0.35), turn, 0.001)


static func _tyres(s: Kit.Shapes) -> void:
	var rubber := Kit.tone("1d1d1e", 0.88)
	for k in 5:
		var at := Vector3([0.0, 0.02, -0.015, 0.01, -0.02][k], 0.05 + k * 0.095, [0.0, -0.01, 0.02, -0.02, 0.0][k])
		s.turned(Transform3D(UP, at), PackedVector2Array([Vector2(0.2, -0.04), Vector2(0.27, -0.045), Vector2(0.295, -0.02), Vector2(0.295, 0.02), Vector2(0.27, 0.045), Vector2(0.2, 0.04), Vector2(0.21, 0.0), Vector2(0.2, -0.04)]), 16, rubber)
