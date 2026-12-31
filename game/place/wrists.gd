extends RefCounted
## Arms and hands of an animated humanoid, for place/actor.gd and place/fighter_host.gd: brings a hand to a place with the palm where it should look, keeps
## every wrist inside what a wrist can do, and closes fingers. What a hand turns about its own length is shared between the forearm and the wrist, as Atum
## World's people/player.gd does it on a handlebar.
##
##   var wrists := Wrists.new(skeleton)
##   wrists.place("right", at, elbow, palm)           in the space of the skeleton: where the palm goes, where the elbow points, where the palm looks
##   wrists.shape("right", Wrists.SHAPES.grip)
##   wrists.limit()                                   last of all, after any animation
##   wrists.angles("right") -> {"flex", "side", "twist", "fore"}      degrees
##
## Everything is reckoned from the pose at rest, so the skeleton may name its axes as it likes. Resting arms are held a little forward and the thumb is on
## the side that the elbow bends to: a forearm turned by nothing.

## How far a wrist goes, in degrees: first freely, then ever more stiffly, never beyond the second.
const FLEX := Vector2(48.0, 68.0)
const SIDE := Vector2(16.0, 30.0)
const TWIST := Vector2(26.0, 42.0)
## A forearm with its wrist, inwards and outwards from the thumb up.
const ROLL := 92.0
## The share of a turn that the wrist takes when a hand is placed.
const SHARE := 0.4

## Degrees at the root, the middle and the end of index, middle, ring and little finger, and how far the thumb closes from 0 to 1.
const SHAPES := {
	"open": [[4, 6, 4], [3, 5, 4], [5, 7, 5], [8, 9, 6], 0.0],
	"relaxed": [[16, 24, 12], [22, 30, 15], [27, 34, 17], [31, 36, 18], 0.18],
	"flat": [[2, 3, 2], [2, 3, 2], [3, 3, 2], [4, 4, 3], 0.10],
	"cup": [[24, 26, 14], [26, 28, 16], [28, 30, 17], [30, 32, 18], 0.25],
	"fist": [[68, 88, 42], [70, 90, 44], [72, 90, 44], [74, 88, 42], 1.0],
	"grip": [[56, 62, 32], [60, 66, 34], [63, 68, 35], [66, 70, 36], 0.80],
	"wide": [[34, 44, 24], [36, 46, 25], [38, 48, 26], [42, 50, 27], 0.42],
	"point": [[2, 5, 4], [66, 84, 40], [70, 88, 42], [72, 86, 42], 0.85],
	"pinch": [[44, 40, 18], [40, 46, 22], [36, 42, 22], [32, 38, 20], 0.62],
	"phone": [[24, 34, 22], [27, 38, 24], [30, 42, 26], [36, 46, 28], 0.34],
	"thumb": [[68, 88, 42], [70, 90, 44], [72, 90, 44], [74, 88, 42], -0.25]}
const FINGERS := ["Index", "Middle", "Ring", "Little"]

var rig: Skeleton3D
var hands := {}


class Hand:
	var side := 1.0
	var clavicle: int
	var upper: int
	var lower: int
	var hand: int
	## Bases at rest turned back, by bone.
	var back := {}
	## At rest and in the space of the skeleton: along the upper arm, the forearm and the hand, from the little finger to the first, out of the palm.
	var to_elbow := Vector3.ZERO
	var to_wrist := Vector3.ZERO
	var ahead := Vector3.ZERO
	var across := Vector3.ZERO
	var palm := Vector3.ZERO
	## The way the forearm goes when the elbow bends.
	var bends := Vector3.ZERO
	## Middle of what a closed hand holds, and how far its fingers are from there.
	var hollow := Vector3.ZERO
	var fingers := []
	var thumb := []


func _init(on: Skeleton3D) -> void:
	rig = on
	for name in ["Left", "Right"]:
		var h := Hand.new()
		h.side = 1.0 if name == "Left" else -1.0
		h.clavicle = rig.find_bone(name + "Shoulder")
		h.upper = rig.find_bone(name + "UpperArm")
		h.lower = rig.find_bone(name + "LowerArm")
		h.hand = rig.find_bone(name + "Hand")
		if -1 in [h.upper, h.lower, h.hand]: continue
		for bone in [h.clavicle, h.upper, h.lower, h.hand]: if bone >= 0: h.back[bone] = _rest(bone).basis.orthonormalized().inverse()
		var a := _rest(h.upper).origin
		var b := _rest(h.lower).origin
		var c := _rest(h.hand).origin
		h.to_elbow = b - a
		h.to_wrist = c - b
		var fore := h.to_wrist.normalized()
		var index := rig.find_bone(name + "IndexProximal")
		var middle := rig.find_bone(name + "MiddleProximal")
		var little := rig.find_bone(name + "LittleProximal")
		if -1 in [index, middle, little]:
			h.ahead = fore
			h.across = Vector3.BACK.slide(fore).normalized()
		else:
			h.ahead = (_rest(middle).origin - c).normalized()
			h.across = (_rest(index).origin - _rest(little).origin).slide(h.ahead).normalized()
			h.hollow = (_rest(middle).origin - c) * 0.92
		h.palm = h.ahead.cross(h.across) * h.side
		h.hollow += h.palm * 0.034
		var bent := fore.slide(h.to_elbow.normalized())
		h.bends = (bent if bent.length() > 0.17 else h.across.slide(h.to_elbow.normalized())).normalized()
		for f in FINGERS:
			var chain := []
			for part in ["Proximal", "Intermediate", "Distal"]: chain.append(_joint(name + f + part))
			if not chain.any(func(j): return j.is_empty()): h.fingers.append(chain)
		for part in ["Metacarpal", "Proximal", "Distal"]:
			var joint := _joint(name + "Thumb" + part)
			if joint: h.thumb.append(joint)
		if h.thumb.size() < 3: h.thumb.clear()
		else: _learn_thumb(h)
		hands[name.to_lower()] = h


func _rest(bone: int) -> Transform3D: return rig.get_bone_global_rest(bone)


func _joint(name: String) -> Dictionary:
	var bone := rig.find_bone(name)
	if bone < 0: return {}
	var parent := rig.get_bone_parent(bone)
	return {"bone": bone, "rest": rig.get_bone_rest(bone).basis.get_rotation_quaternion(), "above": rig.get_bone_global_rest(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY}


# Where each joint of the thumb points in a fist: along the hand, then over the second joints of the first two fingers. From place/forms.gd.
func _learn_thumb(h: Hand) -> void:
	var points := [h.ahead * 0.62 + h.palm * 0.72 + h.across * 0.22, h.ahead * 0.50 + h.palm * 0.62 - h.across * 0.52, h.ahead * 0.22 + h.palm * 0.12 - h.across]
	var carried := Quaternion.IDENTITY
	for i in 3:
		var joint: Dictionary = h.thumb[i]
		var next := _rest(h.thumb[mini(i + 1, 2)].bone).origin - _rest(h.thumb[mini(i, 1)].bone).origin
		var now := (carried * next).normalized()
		var turn := Quaternion(now, points[i].normalized()) * carried
		# In the space of the skeleton at rest, what this joint turns more than the one before it.
		joint.shut = (carried.inverse() * turn).normalized()
		carried = turn


# How a bone is turned from rest, in the space of the skeleton, and back.
func _turned(h: Hand, bone: int) -> Basis: return rig.get_bone_global_pose(bone).basis.orthonormalized() * h.back[bone]


func _turn(h: Hand, bone: int, to: Basis, above: Basis) -> void:
	rig.set_bone_pose_rotation(bone, (above.inverse() * (to * (h.back[bone] as Basis).inverse())).get_rotation_quaternion())


static func _twist(q: Quaternion, axis: Vector3) -> float: return wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w), -PI, PI)


static func _soft(x: float, room: Vector2) -> float:
	var free := deg_to_rad(room.x)
	var more := deg_to_rad(room.y) - free
	return x if absf(x) <= free else signf(x) * (free + more * (1.0 - exp(-(absf(x) - free) / more)))


# --- what a wrist does now

func _read(h: Hand, fore: Basis, hand: Basis) -> Vector3:
	var axis := h.to_wrist.normalized()
	var q := (fore.inverse() * hand).get_rotation_quaternion()
	var twist := _twist(q, axis)
	var points := (q * Quaternion(axis, -twist)) * axis
	var palm := h.palm.slide(axis).normalized()
	var across := axis.cross(palm)
	var on := points.dot(axis)
	return Vector3(atan2(points.dot(palm), Vector2(on, points.dot(across)).length() * (-1.0 if on < 0.0 else 1.0)), atan2(points.dot(across), absf(on)), twist)


## Degrees: towards the palm, towards the thumb or away from it, about its own length, and the turn of the forearm on the elbow.
func angles(side: String) -> Dictionary:
	var h: Hand = hands[side]
	var fore := _turned(h, h.lower)
	var read := _read(h, fore, _turned(h, h.hand))
	var elbow := (_turned(h, h.upper).inverse() * fore).get_rotation_quaternion()
	return {"flex": rad_to_deg(read.x), "side": rad_to_deg(read.y), "twist": rad_to_deg(read.z), "fore": rad_to_deg(_twist(elbow, h.to_wrist.normalized()))}


## Keeps both wrists inside their range. What is too much about the length goes to the forearm, so the hand still looks where it did.
func limit() -> void:
	for h: Hand in hands.values(): _limit(h)


func _limit(h: Hand) -> void:
	var axis := h.to_wrist.normalized()
	var upper := _turned(h, h.upper)
	var fore := _turned(h, h.lower)
	var hand := _turned(h, h.hand)
	var now := _read(h, fore, hand)
	var held := Vector3(_soft(now.x, FLEX), _soft(now.y, SIDE), _soft(now.z, TWIST))
	var rolled := _twist((upper.inverse() * fore).get_rotation_quaternion(), axis)
	var over := clampf(rolled + now.z - held.z, -deg_to_rad(ROLL), deg_to_rad(ROLL)) - rolled
	# A forearm that the clip itself has turned further than that is left where it is.
	if absf(rolled) > deg_to_rad(ROLL): over = 0.0
	if held.is_equal_approx(now) and absf(over) < 1e-4: return
	fore = fore * Basis(axis, over)
	hand = fore * _wrist(h, held)
	_write(h, upper, fore, hand)


func _write(h: Hand, upper: Basis, fore: Basis, hand: Basis) -> void:
	_turn(h, h.lower, fore, upper * (h.back[h.upper] as Basis).inverse())
	_turn(h, h.hand, hand, fore * (h.back[h.lower] as Basis).inverse())


# A hand on its forearm, bent, tipped and turned by that much.
func _wrist(h: Hand, by: Vector3) -> Basis:
	var axis := h.to_wrist.normalized()
	var palm := h.palm.slide(axis).normalized()
	var across := axis.cross(palm)
	var points := axis * cos(by.x) * cos(by.y) + across * cos(by.x) * sin(by.y) + palm * sin(by.x)
	return Basis(Quaternion(axis, points.normalized())) * Basis(axis, by.z)


# --- bringing a hand somewhere

## Brings the middle of the palm to `at`, with the elbow on the side of `elbow`. `palm` is where the palm should look and `ahead`, if it is given, where the
## fingers point; without it the hand goes on along the forearm, tipped by `bend` radians to the palm. All in the space of the skeleton. A palm that cannot
## look there looks as nearly there as a wrist allows, and the hand is still at `at`. `share` below 1 is part of the way from what the animation shows.
func place(side: String, at: Vector3, elbow: Vector3, palm: Vector3, ahead := Vector3.ZERO, bend := 0.0, share := 1.0) -> void:
	if share <= 0.001 or not hands.has(side): return
	var h: Hand = hands[side]
	var above := rig.get_bone_global_pose(rig.get_bone_parent(h.upper)).basis.orthonormalized()
	var shoulder := rig.get_bone_global_pose(h.upper).origin
	var wrist := at - (at - shoulder).normalized() * 0.09
	var solved := []
	for i in 4:
		solved = _solve(h, wrist - shoulder, elbow, palm, ahead, bend)
		var off: Vector3 = at - shoulder - (solved[3] as Vector3) - (solved[1] as Basis) * (solved[2] as Basis) * h.hollow
		wrist += off
		if off.length_squared() < 0.000004: break
	if share < 1.0:
		var was_upper := _turned(h, h.upper)
		var was_fore := _turned(h, h.lower)
		var was_wrist := (was_fore.inverse() * _turned(h, h.hand)).get_rotation_quaternion()
		var from := rig.get_bone_global_pose(h.hand).origin - shoulder
		var joint := (rig.get_bone_global_pose(h.lower).origin - shoulder).slide(from.normalized()).normalized()
		var to := wrist - shoulder
		var pole := elbow.slide(to.normalized()).normalized()
		solved = _solve(h, from.lerp(to, share), joint.lerp(pole, share) if joint.dot(pole) > -0.98 else pole, palm, ahead, bend)
		# Each bone lies where it must and is turned about its length by its share.
		solved[0] = _towards(was_upper, h.to_elbow, solved[0], share)
		solved[1] = _towards(was_fore, h.to_wrist, solved[1], share)
		solved[2] = Basis(was_wrist.slerp((solved[2] as Basis).get_rotation_quaternion(), share))
	_turn(h, h.upper, solved[0], above)
	_write(h, solved[0], solved[1], solved[1] * solved[2])


# Upper arm, forearm, the hand on the forearm and where the wrist comes to, all seen from the shoulder.
func _solve(h: Hand, to: Vector3, elbow: Vector3, palm: Vector3, ahead: Vector3, bend: float) -> Array:
	var a := h.to_elbow.length()
	var b := h.to_wrist.length()
	var far := clampf(to.length(), absf(a - b) + 0.05, (a + b) * 0.996)
	var way := to.normalized()
	var along := (a * a + far * far - b * b) / (2.0 * far)
	var pole := elbow.slide(way)
	pole = pole.normalized() if pole.length() > 0.01 else (Vector3.DOWN + Vector3.FORWARD * 0.3).slide(way).normalized()
	var joint := way * along + pole * sqrt(maxf(0.0, a * a - along * along))
	var end := way * far
	var up_way := joint.normalized()
	var fore_way := (end - joint).normalized()
	# The arm bends about the hinge that it has: the upper arm turns until the elbow opens to where the forearm goes.
	var bends := fore_way.slide(up_way)
	bends = bends.normalized() if bends.length() > 0.05 else -pole.slide(up_way).normalized()
	var upper := _frame(up_way, bends) * _frame(h.to_elbow.normalized(), h.bends).transposed()
	var fore := _frame(fore_way, _thumb(up_way, fore_way, bends)) * _frame(h.to_wrist.normalized(), _thumb(h.to_elbow.normalized(), h.to_wrist.normalized(), h.bends)).transposed()
	# How the forearm is turned about itself until the palm looks there.
	var axis := h.to_wrist.normalized()
	var by := Vector3(bend, 0, 0)
	var roll := 0.0
	if ahead != Vector3.ZERO:
		var read := _read(h, fore, _frame(ahead.normalized(), palm) * _frame(h.ahead, h.palm).transposed())
		by = Vector3(read.x, read.y, 0)
		roll = read.z
	else:
		var flat := (fore.inverse() * palm.normalized()).slide(axis)
		if flat.length() > 0.02: roll = h.palm.slide(axis).normalized().signed_angle_to(flat.normalized(), axis)
	roll = clampf(roll, -deg_to_rad(ROLL), deg_to_rad(ROLL))
	return [upper, fore * Basis(axis, roll * (1.0 - SHARE)), _wrist(h, Vector3(_soft(by.x, FLEX), _soft(by.y, SIDE), roll * SHARE)), end]


static func _towards(was: Basis, along: Vector3, goal: Basis, share: float) -> Basis:
	var laid := Basis(Quaternion((was * along).normalized(), (goal * along).normalized())) * was
	return Basis(laid.get_rotation_quaternion().slerp(goal.get_rotation_quaternion(), share))


# Where the thumb of a forearm that is not turned looks: back to the shoulder once the elbow is bent, and where it bends to while the arm is straight.
static func _thumb(upper: Vector3, fore: Vector3, bends: Vector3) -> Vector3:
	return -upper if upper.slide(fore).length() > 0.17 else bends


static func _frame(along: Vector3, to: Vector3) -> Basis:
	var z := to.slide(along).normalized()
	if z == Vector3.ZERO: z = along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.UP).normalized()
	return Basis(along.cross(z), along, z).orthonormalized()


# --- fingers

## Closes the fingers of one hand to one of SHAPES, or to `to` with a share of another. `share` below 1 is part of the way from what the animation shows.
func shape(side: String, to: Array, share := 1.0) -> void:
	if share <= 0.001 or not hands.has(side): return
	var h: Hand = hands[side]
	for f in h.fingers.size():
		# Fingers come a little together as they close.
		var spread := deg_to_rad([-2.0, 0.0, 2.0, 5.0][f]) * clampf(to[f][0] / 60.0, 0.0, 1.0) * h.side
		for j in 3:
			var joint: Dictionary = h.fingers[f][j]
			var fold := h.ahead.cross(h.palm).normalized()
			var by := Quaternion(fold, deg_to_rad(to[f][j]))
			if j == 0: by = Quaternion(h.palm, spread) * by
			_finger(joint, by, share)
	if h.thumb:
		for joint in h.thumb:
			var shut: Quaternion = Quaternion.IDENTITY.slerp(joint.shut, absf(to[4]))
			_finger(joint, shut if to[4] >= 0.0 else shut.inverse(), share)


func _finger(joint: Dictionary, by: Quaternion, share: float) -> void:
	# `by` is in the space of the skeleton at rest, a pose in that of the bone above.
	var goal: Quaternion = (joint.above.inverse() * by * joint.above * joint.rest).normalized()
	rig.set_bone_pose_rotation(joint.bone, goal if share >= 0.999 else rig.get_bone_pose_rotation(joint.bone).slerp(goal, share))


## Two shapes, and how much of the second.
static func between(a: Array, b: Array, share: float) -> Array:
	if share <= 0.0: return a
	if share >= 1.0: return b
	var out := []
	for f in 4: out.append([lerpf(a[f][0], b[f][0], share), lerpf(a[f][1], b[f][1], share), lerpf(a[f][2], b[f][2], share)])
	out.append(lerpf(a[4], b[4], share))
	return out


## The frame of whatever a hand holds, seen from the bone of the hand: the origin is in the hollow of the fist, +Y runs along the knuckles to the thumb,
## +Z looks out of the palm.
func grip(side: String) -> Transform3D:
	var h: Hand = hands[side]
	var back: Basis = h.back[h.hand]
	var scaled := _rest(h.hand).basis.get_scale()
	return Transform3D(back * Basis(h.across.cross(h.palm), h.across, h.palm).orthonormalized(), back * h.hollow / scaled)


## Where the fingers point when the palm looks there and the thumb side there.
static func fingers_of(side: String, palm: Vector3, thumb: Vector3) -> Vector3:
	return thumb.cross(palm) if side == "left" else palm.cross(thumb)
