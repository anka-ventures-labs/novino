extends Node
## Weight for what hangs on somebody: long hair, skirts, hems, open jackets, ties and the strings of a hood. They lag behind, swing past and come to rest.
##
## Nothing here is cloth that is worked out thread by thread. A few weights hang on springs from the bones: two for the hair, one under the other, one for
## what hangs from the hips and one for what hangs from the neck. Their places go to the shaders (hair.gdshaderinc, studio_hair.gdshader, cloth.gdshader),
## which bend every point by how far it hangs down (stock.gd says how far that is for cloth) and keep it out of the body: hair out of an oval that stands for
## the chest, a skirt out of both thighs and what is between them.
##
## It listens to the skeleton, so it sees the pose that is drawn, whoever made it: a clip, a gesture, a blow, a fall or a scooter. Far away it sleeps.

const NEAR := 14.0	# metres. Beyond, nobody sees it
const HALF := 7.0	# and beyond this every second picture is enough
const LEAP := 0.6	# metres in one picture that are a cut and no movement
const HEM := 0.20	# metres of free cloth that the weight at the hips stands for, as in stock.gd
const CORD := 0.45
## Half the breadth and depth of the chest, and how far its middle is in front of the joint, for men and women as they were cut.
const CHEST := {"m": Vector3(0.200, 0.132, 0.022), "f": Vector3(0.160, 0.118, -0.012)}
## How much of the wind of going a rider feels. Whoever sits behind somebody gets less, see astride.gd.
var air := 1.0

var rig: Skeleton3D
var cloth: ShaderMaterial
## What is worn over it and hangs as it does, or null.
var over: ShaderMaterial
var locks: Array[ShaderMaterial] = []
var under: Array[ShaderMaterial] = []	# what long hair lies on, see mane.gdshaderinc
var _sex := ""
var _wide := 1.0	# of the build
var _thigh := 1.0
var _hangs := 0.0	# metres of hair that hang free
var _root := 0.0
var _lies := []	# for hair on the back: what carries its middle and its ends, as stock.gd says
var _covers := false	# hair that is let down hides the collar
var _off_back := [1.15, 1.15]	# how far from the middle of the chest those two lie at rest, in chests
var _hem := 0.0	# metres that the weight at the hips may go
var _skirt := false
var _cords := false
var _b := {}
var _rest := {}
var _time := 0.0
var _left := 0.0
var _awake := true
var _cut := true
var _was := Vector3.INF
var _go := Vector3.ZERO	# how fast the head goes
var _mid := Vector3.ZERO
var _mid_v := Vector3.ZERO
var _tip := Vector3.ZERO
var _tip_v := Vector3.ZERO
var _hip := Vector3.ZERO
var _hip_v := Vector3.ZERO
var _yaw := 0.0
var _yaw_v := 0.0
var _turn := 0.0
var _neck := Vector3.ZERO
var _neck_v := Vector3.ZERO
var _in_hair := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
var _in_cloth := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])


func setup(skeleton: Skeleton3D, sex: String, build: RefCounted, paints: Array) -> void:
	rig = skeleton
	name = "Swing"
	_sex = sex
	cloth = paints[0]
	locks.assign([paints[2], paints[3]])
	under.assign([paints[0], paints[1]])
	if build: _wide = build.grown[rig.find_bone("UpperChest")].x.x
	for bone in ["Hips", "UpperChest", "Head", "LeftUpperLeg", "LeftLowerLeg", "RightUpperLeg", "RightLowerLeg"]:
		_b[bone] = rig.find_bone(bone)
		_rest[bone] = rig.get_bone_global_rest(_b[bone]).origin
	if build: _thigh = build.grown[_b.LeftUpperLeg].x.x
	rig.skeleton_updated.connect(_drawn)
	# A person in the wardrobe hangs still.
	_sleep()


## Other clothes: what stock.gd says about how this garment hangs.
func wears(hang: Dictionary) -> void:
	_skirt = hang.get("skirt", false)
	_cords = hang.get("cords", false)
	_hem = hang.get("free", 0.0)
	_cut = true


## Something over the clothes, or nothing. Long hair lies on it as well.
func covers(paint: ShaderMaterial) -> void:
	if over: under.erase(over)
	over = paint
	if over: under.append(over)
	_cut = true


## Other hair: it hangs from `up` metres over the joint of the head to `down` metres under it, as stock.gd says.
func combs(up: float, down: float, lies: Array, tied := false) -> void:
	_hangs = up + down if down > 0.045 else 0.0
	_root = up
	_lies = lies
	_covers = not lies.is_empty() and not tied
	if not _covers: for paint in under: paint.set_shader_parameter("mane", PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]))
	for i in lies.size(): _off_back[i] = _off(_carried(lies[i], true) - rig.get_bone_global_rest(_b.UpperChest).origin - Vector3(0, 0, CHEST[_sex].z)).length()
	_cut = true


## At rest from here on, as after a cut.
func still() -> void: _cut = true


func _drawn() -> void:
	if not is_inside_tree() or not rig.is_visible_in_tree(): return
	step(get_process_delta_time())


func step(dt: float) -> void:
	if dt <= 0.0 or not (_hangs or _hem or _cords): return
	var camera := get_viewport().get_camera_3d()
	var far := camera.global_position.distance_squared_to(rig.global_position) if camera else INF
	if far > NEAR * NEAR:
		if _awake: _sleep()
		return
	if not _awake: _cut = true
	_awake = true
	_left += dt
	if far > HALF * HALF and _left < 0.03 and not _cut: return
	dt = minf(_left, 0.1)
	_left = 0.0
	_time += dt
	var world := rig.global_transform
	var to := world.affine_inverse().basis
	var head: Transform3D = world * rig.get_bone_global_pose(_b.Head)
	if _was.is_finite() and _was.distance_to(head.origin) > maxf(LEAP, 16.0 * dt): _cut = true
	if _cut or not _was.is_finite(): _go = Vector3.ZERO
	else: _go = _go.lerp((head.origin - _was) / dt, 1.0 - exp(-14.0 * dt))
	_was = head.origin
	# What pulls on all of it: the ground below, and the air that somebody goes through.
	var gust := 1.0 + 0.30 * sin(_time * 10.7) + 0.18 * sin(_time * 17.3 + 1.0)
	var pull := Vector3.DOWN * 9.8 - _go * (_go.length() * 0.13 * air * gust)
	if _hangs: _hair(dt, world, to, head, pull)
	if _hem or _cords: _clothes(dt, world, to, pull)
	_cut = false
	_tell()


func _sleep() -> void:
	_awake = false
	_was = Vector3.INF
	for i in _in_hair.size(): _in_hair[i] = Vector4.ZERO
	for i in _in_cloth.size(): _in_cloth[i] = Vector4.ZERO
	_tell()


# A copy each time: a material that is given the same array again takes it for unchanged, whatever is in it now.
func _tell() -> void:
	if _hangs or not _awake: for paint in locks: paint.set_shader_parameter("swing", _in_hair.duplicate())
	if _covers or not _awake: for paint in under: paint.set_shader_parameter("mane", _in_hair.duplicate())
	if _hem or _cords or not _awake: for paint: ShaderMaterial in [cloth, over]: if paint: paint.set_shader_parameter("swing", _in_cloth.duplicate())


# One step of a weight on a spring, that cannot run away however long the step is. `loss` is lost against the body, not against the air.
static func _pull(at: Vector3, v: Vector3, want: Vector3, want_v: Vector3, k: float, loss: float, dt: float) -> Vector3:
	return (v + dt * (k * (want - at) + loss * want_v)) / (1.0 + dt * loss + dt * dt * k)


# --- hair

func _hair(dt: float, world: Transform3D, to: Basis, head: Transform3D, pull: Vector3) -> void:
	var up := head.basis.orthonormalized().y
	var root := head.origin + up * _root + head.basis.z.normalized() * -0.07
	var chest: Transform3D = world * rig.get_bone_global_pose(_b.UpperChest)
	# As it was combed: down from the head, or where the bones have taken what lies on the back.
	var lie := root - up * _hangs
	var bow := root - up * _hangs * 0.5
	if _lies:
		bow = world * _carried(_lies[0])
		lie = world * _carried(_lies[1])
	var hung := (lie - root).normalized()
	var long := root.distance_to(lie)
	var part := clampf((bow - root).dot(hung) / long, 0.3, 0.7)
	# As the weight wants it. Hair is stiff enough to keep a little of its comb.
	var way := hung.lerp(pull.normalized(), 0.8).normalized()
	var half := _hangs * 0.5
	if _cut:
		_mid = root + way * half
		_tip = root + way * _hangs
		_mid_v = Vector3.ZERO
		_tip_v = Vector3.ZERO
	# Long hair swings more slowly.
	var k := 9.8 / maxf(_hangs, 0.10) * 2.6
	var knee := root + way * half
	_mid_v = _pull(_mid, _mid_v, knee, _go, k * 2.2, 7.5, dt)
	_mid = root + (_mid + _mid_v * dt - root).limit_length(half * 1.02)
	var next := _mid + ((_mid - root).normalized() * 0.35 + way * 0.65).normalized() * half
	_tip_v = _pull(_tip, _tip_v, next, _mid_v, k * 1.6, 5.0, dt)
	_tip = _mid + (_tip + _tip_v * dt - _mid).limit_length(half * 1.05)
	# The back stops both of them, and they lose what they came with.
	var form: Vector3 = CHEST[_sex]
	var turned := chest.basis.orthonormalized()
	var middle := chest.origin + turned.z * form.z
	var knee_was := _mid
	var tip_was := _tip
	_mid = _outside(_mid, minf(_off_back[0], 0.95) if _lies else minf(_off((bow - middle) * turned).length(), 1.15), middle, turned)
	_tip = _outside(_tip, minf(_off_back[1], 1.15) if _lies else minf(_off((lie - middle) * turned).length(), 1.15), middle, turned)
	if _mid != knee_was: _mid_v = _mid_v.lerp(_go, 0.35)
	if _tip != tip_was: _tip_v = _tip_v.lerp(_go, 0.35)
	# Whoever lies has it on the ground and not in it.
	var ground := rig.global_position.y + 0.03
	_mid.y = maxf(_mid.y, minf(ground, root.y))
	_tip.y = maxf(_tip.y, minf(ground, root.y))
	var m := to * (_mid - bow)
	var t := to * (_tip - lie)
	# A bend through both of them, nought at the root.
	var b := (m - t * part) / (part * part - part)
	var a := t - b
	var n := to * hung / long
	var o := to * (root - world.origin)
	_in_hair[0] = Vector4(a.x, a.y, a.z, 0.0)
	_in_hair[1] = Vector4(b.x, b.y, b.z, 0.0)
	_in_hair[2] = Vector4(n.x, n.y, n.z, -n.dot(o))
	turned = to * turned
	middle = to * (middle - world.origin)
	var across := turned.x / (form.x * _wide)
	var ahead := turned.z / form.y
	_in_hair[3] = Vector4(across.x, across.y, across.z, -across.dot(middle))
	_in_hair[4] = Vector4(ahead.x, ahead.y, ahead.z, -ahead.dot(middle))


# Out of the oval of the chest: no nearer to its middle than `least`, where it hangs at rest.
func _outside(at: Vector3, least: float, middle: Vector3, turned: Basis) -> Vector3:
	var q := (at - middle) * turned
	var flat := _off(q)
	if flat.length() >= least: return at
	flat = flat.normalized() * least if flat.length() > 0.05 else Vector2(0, -least)
	return middle + turned * Vector3(flat.x * CHEST[_sex].x * _wide, q.y, flat.y * CHEST[_sex].y)


# How far a point is from the middle of the chest, to the side and to the back. One is the skin.
func _off(q: Vector3) -> Vector2: return Vector2(q.x / (CHEST[_sex].x * _wide), q.z / CHEST[_sex].y)


# A point of the hair that several bones carry, in the space of the skeleton.
func _carried(row: Array, rest := false) -> Vector3:
	var out := Vector3.ZERO
	for one: Array in row:
		var bone := rig.find_bone(one[0])
		out += (rig.get_bone_global_rest(bone) if rest else rig.get_bone_global_pose(bone)) * (one[2] as Vector3) * float(one[1])
	return out


# --- cloth

func _clothes(dt: float, world: Transform3D, to: Basis, pull: Vector3) -> void:
	var hips: Transform3D = world * rig.get_bone_global_pose(_b.Hips)
	var up := hips.basis.orthonormalized().y
	var long := 0.35 if _skirt else HEM
	var lie := hips.origin - up * long
	# Cloth on a body is held by it, so little of the weight's own way is left.
	var want := lie + (pull.normalized() + up) * long * (0.30 if _skirt else 0.22)
	var ahead := hips.basis.z
	var yaw := atan2(ahead.x, ahead.z) if absf(up.y) > 0.5 else _yaw
	if _cut:
		_hip = want
		_hip_v = Vector3.ZERO
		_yaw = yaw
		_yaw_v = 0.0
		_turn = yaw
	_hip_v = _pull(_hip, _hip_v, want, _go, 120.0, 7.0, dt)
	_hip += _hip_v * dt
	var off := _hip - lie
	# Along the legs it does not go: no fall and no wind lifts a hem.
	off = (off - up * off.dot(up)).limit_length(_hem)
	_hip = lie + off + up * minf((_hip - lie).dot(up), 0.0)
	# It turns after the hips and past them.
	var spin := angle_difference(_turn, yaw)
	_turn = yaw
	_yaw = _turn - spin + angle_difference(_turn - spin, _yaw)
	_yaw_v = (_yaw_v + dt * 110.0 * angle_difference(_yaw, yaw) + dt * 6.0 * spin / dt) / (1.0 + dt * 6.0 + dt * dt * 110.0)
	_yaw += _yaw_v * dt
	var twist := clampf(angle_difference(yaw, _yaw), -0.30, 0.30)
	_yaw = yaw + twist
	var d := to * off
	var axis := to * up
	var o := to * (hips.origin - world.origin)
	_in_cloth[0] = Vector4(d.x, d.y, d.z, twist)
	_in_cloth[1] = Vector4(axis.x, axis.y, axis.z, 0.0)
	_in_cloth[2] = Vector4(o.x, o.y, o.z, 0.0)
	if _cords: _cord(dt, world, to, pull)
	if _skirt:
		# Both thighs, and how much of a lap each of them is: nought hangs down, one lies level or higher.
		for i in 2:
			var side: String = ["Left", "Right"][i]
			var hip := rig.get_bone_global_pose(_b[side + "UpperLeg"]).origin
			var knee := rig.get_bone_global_pose(_b[side + "LowerLeg"]).origin
			var lap := smoothstep(0.45, 0.95, 1.0 + (world.basis * (knee - hip)).normalized().y)
			_in_cloth[4 + i * 2] = Vector4(hip.x, hip.y, hip.z, lap)
			_in_cloth[5 + i * 2] = Vector4(knee.x, knee.y, knee.z, _thigh)


# Ties and strings: from the neck down the chest, and off it when somebody bends.
func _cord(dt: float, world: Transform3D, to: Basis, pull: Vector3) -> void:
	var chest: Transform3D = world * rig.get_bone_global_pose(_b.UpperChest)
	var basis := chest.basis.orthonormalized()
	var lie := chest.origin - basis.y * CORD
	var want := lie + (pull.normalized() + basis.y) * CORD * 0.85
	if _cut:
		_neck = want
		_neck_v = Vector3.ZERO
	_neck_v = _pull(_neck, _neck_v, want, _go, 60.0, 4.0, dt)
	_neck += _neck_v * dt
	var off := (_neck - lie).limit_length(CORD * 0.8)
	_neck = lie + off
	var d := to * off
	var out := to * basis.z
	_in_cloth[3] = Vector4(d.x, d.y, d.z, 0.0)
	_in_cloth[8] = Vector4(out.x, out.y, out.z, 0.0)
