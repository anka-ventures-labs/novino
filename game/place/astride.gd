extends Node3D
## Somebody of the cast on a scooter: the same dressed figure as on foot, with both hands on the grips, the feet on the board and one foot on the road
## while it stands. It takes what Atum World's people/player.gd takes, so whoever moved that one can move this one.
##
##   rider.dress(wardrobe.dress("player", {...}))
##   rider.step(dt, {"how": "astride", "at": car.global_transform, "car": car, "pillion": false, "speed": 3.0, "helmet": Color.YELLOW})
##
## A sheet says where the hips, ankles and grips are, in metres with -Z ahead. A light copy in the street has no `car`, only its `sheet`: it has no springs
## and its bar stands straight. In a cutscene (scenes.gd) `"acts": true` lets them go on with gestures and words while they sit, `"seat"` is any other place to sit
## or lean in the words of a sheet, and `gets_on(seconds)` shows how they got there. strangers.gd lends somebody who walks elsewhere: `borrow(actor)`, and `give_back()` when they get off.

const Actor := preload("res://place/actor.gd")
const Wrists := preload("res://place/wrists.gd")
const Things := preload("res://place/things.gd")
const HALF_TURN := Basis(Vector3.UP, PI)

var who: Actor
var _helmet: Node3D
var _hat: Variant = null	# its colour
var _worn := []
var _foot := 0.0
var _acts := false
var _was := {}		# the pose that they got on from
var _gets := 1.0
var _takes := 1.0


func dress(figure) -> void:
	if who: who.queue_free()
	_helmet = null
	_hat = null
	_worn = []
	who = Actor.new()
	add_child(who)
	who.setup(figure)
	for shade in who._shades: shade.visible = false


## An actor who belongs to somebody else, for a ride that began before anybody looked. `stands`: with a foot on the road.
func borrow(actor: Actor, stands: bool) -> void:
	who = actor
	_foot = float(stands)
	for shade in who._shades: shade.visible = false


## From how they stand now to how they sit, in so many seconds.
func gets_on(seconds: float) -> void:
	var rig := who.skeleton
	_was = {"at": who.figure.global_transform, "hips": rig.get_bone_pose_position(who._bones.Hips), "turns": range(rig.get_bone_count()).map(func(i): return rig.get_bone_pose_rotation(i))}
	_gets = 0.0
	_takes = maxf(seconds, 0.05)


func give_back() -> void:
	if who: who.lifted = 0.0
	if not who or (DisplayServer.get_name() == "headless" and OS.get_cmdline_user_args().has("--no-poses")): return
	_cover(null)
	if who.figure.swing: who.figure.swing.air = 1.0
	who.figure.transform = Transform3D(HALF_TURN, Vector3.ZERO)
	who = null


## The player in the clothes and hair that the story names, changed only when they change.
func wear(wardrobe, id: String, more := {}) -> void:
	var wants := [id, more.get("outfit"), more.get("hair")]
	if who and wants == _worn: return
	if who and _worn and _worn[0] == id: wardrobe.wear(who.figure, more)
	else: dress(wardrobe.dress(id, more))
	_worn = wants


static func _point(p: Array, side := 1.0) -> Vector3: return Vector3(side * p[0], p[1], p[2])


func step(dt: float, now: Dictionary) -> void:
	if not who: return
	_cover(now.get("helmet"))
	var car = now.get("car")
	var pillion: bool = now.get("pillion", false)
	_acts = now.get("acts", false)
	var seat: Dictionary = now.seat if now.has("seat") else (car.sheet if car else now.sheet).get("pillion" if pillion else "rider", {})
	if not seat: return
	var at: Transform3D = now.at
	var road := at
	if car: at *= car.springs.body()
	var bars := Transform3D.IDENTITY
	var fork: Dictionary = car._fork() if car else {}
	if fork and not pillion: bars = car.about(_point(fork.pivot), _point(fork.axis), car.bar_angle(fork))
	var speed := absf(now.get("speed", 9.0))
	# Slow enough, and the left foot goes down to the road.
	_foot = move_toward(_foot, 1.0 if speed < 0.7 and not pillion and not now.has("seat") else 0.0, dt * 2.6)
	_sit(maxf(dt, 0.0001), at, road, seat, bars, speed)
	if _gets < 1.0: _comes(dt)


# Between standing and sitting: up a little, over and down.
func _comes(dt: float) -> void:
	_gets = minf(1.0, _gets + dt / _takes)
	var k := smoothstep(0.0, 1.0, _gets)
	var rig := who.skeleton
	var figure := who.figure
	var sits := figure.global_transform
	figure.global_transform = (_was.at as Transform3D).interpolate_with(sits, k)
	figure.global_position.y += sin(k * PI) * 0.07
	for i in rig.get_bone_count(): rig.set_bone_pose_rotation(i, (_was.turns[i] as Quaternion).slerp(rig.get_bone_pose_rotation(i), k))
	var hips: int = who._bones.Hips
	rig.set_bone_pose_position(hips, (_was.hips as Vector3).lerp(rig.get_bone_pose_position(hips), k))


# By how much a leg of this length is too short to reach down `way` from the hip.
static func _lacks(way: Vector3, long: float) -> float: return way.y - sqrt(maxf(0.0, pow(long * 0.999, 2.0) - way.x * way.x - way.z * way.z))


# How far a foot points down when its ankle stands that much higher than on the whole sole and its toes lie flat.
static func _tiptoe(leg: RefCounted, lacks: float) -> float:
	var least := 0.0
	var most := 1.0
	for k in 8:
		var pitch := (least + most) * 0.5
		var foot := Basis(Vector3.RIGHT, pitch)
		var low := INF
		for p: Vector3 in leg.sole_foot: low = minf(low, (foot * p).y)
		for p: Vector3 in leg.sole_toes: low = minf(low, (foot * leg.joint).y + p.y)
		if low > leg.points[0].y - lacks: least = pitch
		else: most = pitch
	return least


func _sit(dt: float, at: Transform3D, road: Transform3D, seat: Dictionary, bars: Transform3D, speed: float) -> void:
	var rig: Skeleton3D = who.skeleton
	who._time += dt
	rig.reset_bone_poses()
	who.player.play("Idle")
	who.player.advance(dt)
	var figure := who.figure
	figure.global_transform = at * Transform3D(HALF_TURN, Vector3.ZERO)
	var hips: int = who._bones.Hips
	figure.global_position += at * (_point(seat.hip) + Vector3(0, 0.02, 0)) - rig.to_global(rig.get_bone_global_pose(hips).origin)
	# The hips roll back on the saddle, the back leans to the bars and the head stays up.
	var lean := deg_to_rad(seat.get("lean", 0.0)) + 0.05 + sin(who._time * TAU * 0.24) * 0.008
	for bone in ["Spine", "Chest", "UpperChest"]: who._spin(bone, Basis(Vector3.RIGHT, lean / 3.0))
	who._spin("Neck", Basis(Vector3.RIGHT, -lean * 0.8))
	var poses := []
	if _acts:
		who.speed = 0.0
		who.lifted = figure.global_position.y - road.origin.y
		who._gesture(dt)
		for one in who._plays: poses.append(Actor.Gestures.pose(one.one, one.t))
		who._body(poses)
	var to_rig := rig.global_transform.affine_inverse()
	var above := rig.get_bone_global_pose(hips)
	var down := smoothstep(0.0, 1.0, _foot)
	for i in 2:
		var leg = who.feet.legs[i]
		var side := -1.0 if i == 0 else 1.0
		var name := "Left" if i == 0 else "Right"
		for bone in ["UpperLeg", "LowerLeg"]:
			if not who._bones.has(name + bone): who._bones[name + bone] = rig.find_bone(name + bone)
		var out: float = seat.get("knees", 0.18)
		who._spin(name + "UpperLeg", Basis(Vector3.UP, -side * out) * Basis(Vector3.RIGHT, -1.35))
		who._spin(name + "LowerLeg", Basis(Vector3.RIGHT, 1.2))
		var ankle := at * _point(seat.feet, side)
		var turned := rig.global_basis.orthonormalized() * Basis(Vector3.UP, -side * 0.12)
		var foot := turned
		if i == 0 and down > 0.0:
			var ground := road * Vector3(-0.30, 0.0, -0.02)
			ground += road.basis.y.normalized() * (rig.get_bone_global_rest(leg.foot).origin.y + 0.004)
			# Short legs do not reach from the saddle to the road: such a foot stands on its ball.
			var lacks := _lacks(rig.global_transform * (above * rig.get_bone_pose(leg.hip)).origin - ground, leg.upper + leg.lower)
			if lacks > 0.0:
				ground.y += lacks
				foot = turned * Basis(Vector3.RIGHT, _tiptoe(leg, lacks) * down)
			ankle = ankle.lerp(ground, down) + road.basis.y * sin(down * PI) * 0.05
		who.feet._bend(leg, above, to_rig, rig.global_transform, [ankle, foot, turned, true])
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var name := "left" if i == 0 else "right"
		var turn := to_rig.basis.orthonormalized() * at.basis.orthonormalized()
		var elbow := turn * Vector3(side * 0.55, -1.0, 0.30)
		if not seat.has("grips") and not seat.has("hands"): continue
		if not seat.has("grips"):
			# On the hips of whoever sits in front.
			who.wrists.place(name, to_rig * (at * _point(seat.hands, side)), elbow, turn * Vector3(-side, -0.1, 0.0), turn * Vector3(-side * 0.25, 0.05, -1.0))
			who.wrists.shape(name, Wrists.SHAPES.cup)
			continue
		# The bar lies in the hollow of the hand and runs out at the thumb. The palm comes from above and behind.
		var grip := bars * _point(seat.grips, side)
		var along := (bars.basis * _point(seat.get("bar", [1, 0, 0]), side)).normalized()
		var palm := (bars.basis * Vector3(0, -0.80, -0.60)).slide(along).normalized()
		var fingers := Wrists.fingers_of(name, palm, -along)
		who.wrists.place(name, to_rig * (at * grip), elbow, turn * palm, turn * fingers)
		who.wrists.shape(name, Wrists.SHAPES.grip)
	if _acts: who._arms(dt, poses)
	who.wrists.limit()
	who.speed = 0.0 if _acts else speed
	who._head(dt, poses)
	who._face(dt)
	# Behind somebody's back there is less wind.
	if figure.swing: figure.swing.air = 1.0 if seat.has("grips") else 0.45
	if _helmet:
		var head := rig.get_bone_global_pose(who._bones.Head) * _helmet.transform
		_tell_hair("shell", (head * Transform3D(Basis.from_scale(Things.SHELL), Vector3.ZERO)).affine_inverse())


# The studio's hair is high. Its shader presses it under the shell.
func _tell_hair(what: String, value) -> void:
	if who.figure.paints.size() > 3: who.figure.paints[3].set_shader_parameter(what, value)


func _cover(color) -> void:
	if color == _hat: return
	_hat = color
	if _helmet: _helmet.get_parent().queue_free()
	_helmet = null
	_tell_hair("covered", float(color != null))
	if color == null: return
	var rig: Skeleton3D = who.skeleton
	var on := BoneAttachment3D.new()
	on.bone_name = "Head"
	rig.add_child(on)
	_helmet = Things.make("helmet", color if color is Dictionary else {"color": color})
	on.add_child(_helmet)
	var rest := rig.get_bone_global_rest(rig.find_bone("Head"))
	# Wide enough for the real hair of the cast, and with the rim above the eyebrows.
	_helmet.transform = rest.affine_inverse() * Transform3D((Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.14)).scaled(Vector3(1.05, 1.09, 1.09)), rest.origin + Vector3(0, 0.118, 0.004))


## How far the visor is up, from 0 before the face to 1 on top of the shell.
func lifts_visor(share: float) -> void:
	var visor: Node3D = _helmet.get_node_or_null("Visor") if _helmet else null
	if visor: visor.rotation.x = share * 1.42
