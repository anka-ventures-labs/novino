extends Node3D
## Live leather reins from the horse's bit rings to the rider's hands (or draped
## to the neck rein points when unmounted). Call `update()` right after stepping
## the horse and rider so both ends match the final bones.

const SEGMENTS := 10
const BIGHT_SEGMENTS := 6
const WIDTH := 0.015
## How far off the line of the model the rein lies at most, for a horse of one metre: that line touches
## the neck where it bends.
const CLEAR := 0.020

var horse: Node3D
## Optional people/controller.gd (reads palm("left") and palm("right")).
var person: Node3D
## Optional func(side: float) -> Vector3 overriding where the rein ends at the hand (-1 left, +1 right).
var hand_at := Callable()
## Slack factor (1.08 means 8% extra length before pulling taut).
var slack := 1.08
var colour := Color(0.11, 0.06, 0.032)

var _mesh := ImmediateMesh.new()
var _view := MeshInstance3D.new()
var _mat := StandardMaterial3D.new()
var _hides: Node3D
var _lines := { -1: PackedVector3Array(), 1: PackedVector3Array() }
var _ends := { -1: [Vector3.ZERO, Vector3.ZERO], 1: [Vector3.ZERO, Vector3.ZERO] }


func _init(of_horse: Node3D = null, of_person: Node3D = null) -> void:
	horse = of_horse
	person = of_person
	top_level = true
	_mat.albedo_color = colour
	_mat.roughness = 0.62
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_view.mesh = _mesh
	_view.material_override = _mat
	_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_view)


func _exit_tree() -> void:
	_hide_of(null)


## The model's own reins go while these are drawn, and come back after.
func _hide_of(whose: Node3D) -> void:
	if is_same(_hides, whose): return
	if is_instance_valid(_hides): _hides.own_reins(true)
	_hides = whose
	if whose != null: whose.own_reins(false)


## Returns [bit_world, hand_world] of the most recently drawn rein on `side` (-1 left, +1 right).
func endpoints(side: float) -> Array:
	return _ends[-1 if side < 0.0 else 1]


## The points of the rein drawn last on `side`, from the bit to the hand.
func line(side: float) -> PackedVector3Array:
	return _lines[-1 if side < 0.0 else 1]


func update() -> void:
	_mesh.clear_surfaces()
	if not is_instance_valid(horse) or not horse.has_method("bit") or not horse.tacked():
		_view.visible = false
		_hide_of(null)
		return
	_view.visible = true
	_hide_of(horse if horse.has_method("own_reins") else null)
	var basis := horse.global_basis.orthonormalized()
	var withers: float = float(horse.size.get("withers", 1.3))
	var hands := {}
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: int in [-1, 1]:
		var a: Vector3 = horse.bit(s)
		var b := _hand(float(s))
		_ends[s] = [a, b]
		hands[s] = b
		var dist := a.distance_to(b)
		var rest := maxf(dist, withers * 0.56 * slack)
		var extra := maxf(0.0, rest - dist)
		var sag := clampf(sqrt(extra * 0.16), 0.012, 0.18)
		var out_dir := basis.x * float(s)
		# Along the neck where the model has reins of its own, drawn to where the hand is now.
		var pts: PackedVector3Array = horse.rein_line(s) if horse.has_method("rein_line") else PackedVector3Array()
		var along := pts.size() - 1
		if along > 0:
			var to_bit := a - pts[0]
			var to_hand := b - pts[along]
			# Toward the middle only past the withers: before that the neck is in the way.
			var inward := out_dir * minf(0.0, to_hand.dot(out_dir))
			for i in along + 1:
				var t := float(i) / float(along)
				pts[i] += to_bit * (1.0 - t) * (1.0 - t) + (to_hand - inward) * t * t + inward * pow(t, 12.0) + out_dir * (CLEAR * withers * sin(PI * t))
		else: pts.resize(SEGMENTS + 1)
		for i in SEGMENTS + 1 if along <= 0 else 0:
			var t := float(i) / float(SEGMENTS)
			var arch := 4.0 * t * (1.0 - t)
			pts[i] = a.lerp(b, t) - Vector3.UP * (sag * arch) + out_dir * (0.022 * sin(PI * t))
		_lines[s] = pts
		_emit_ribbon(pts, out_dir)
	# Short bight connecting the two hands.
	var hl: Vector3 = hands[-1]
	var hr: Vector3 = hands[1]
	if hl.distance_to(hr) > 0.01 and hl.distance_to(hr) < 1.2:
		var bight := PackedVector3Array()
		bight.resize(BIGHT_SEGMENTS + 1)
		var drop := clampf(0.04 + hl.distance_to(hr) * 0.08, 0.03, 0.12)
		for i in BIGHT_SEGMENTS + 1:
			var t := float(i) / float(BIGHT_SEGMENTS)
			bight[i] = hl.lerp(hr, t) - Vector3.UP * (drop * 4.0 * t * (1.0 - t))
		_emit_ribbon(bight, -basis.z)
	_mesh.surface_end()


func _hand(side_sign: float) -> Vector3:
	if hand_at.is_valid():
		var p: Variant = hand_at.call(side_sign)
		if p is Vector3 and (p as Vector3).is_finite(): return p
	if is_instance_valid(person) and person.has_method("palm"):
		var sname := "left" if side_sign < 0.0 else "right"
		return person.palm(sname)
	return horse.rein(side_sign)


func _emit_ribbon(pts: PackedVector3Array, hint: Vector3) -> void:
	var half := WIDTH * 0.5
	var n := pts.size()
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_n := Vector3.UP
	for i in n:
		var tangent := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var across := tangent.cross(hint)
		if across.length_squared() < 1e-6: across = tangent.cross(Vector3.UP)
		if across.length_squared() < 1e-6: across = Vector3.RIGHT
		across = across.normalized()
		var norm := across.cross(tangent).normalized()
		var pl := pts[i] - across * half
		var pr := pts[i] + across * half
		if i > 0:
			_mesh.surface_set_normal(prev_n)
			_mesh.surface_add_vertex(prev_l)
			_mesh.surface_add_vertex(prev_r)
			_mesh.surface_set_normal(norm)
			_mesh.surface_add_vertex(pl)
			_mesh.surface_set_normal(prev_n)
			_mesh.surface_add_vertex(prev_r)
			_mesh.surface_set_normal(norm)
			_mesh.surface_add_vertex(pr)
			_mesh.surface_add_vertex(pl)
		prev_l = pl
		prev_r = pr
		prev_n = norm
