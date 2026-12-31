extends Node
## What keeps a face of the public cast from standing still: lids that shut now and then, eyes that never rest on one point, and a jaw that goes with
## words. It moves only the five bones of the face, which no clip, gesture or fight touches, and only for somebody near enough to be seen.
##
## A mouth moves while whoever carries the figure says `talking`, as place/actor.gd does. There are no lip shapes for single sounds.

const NEAR := 7.0	# metres, as far as the lashes are drawn
const SHUT := 0.66	# radians from an open lid to a shut one
const LIDS := ["LEyeBlinkTop", "REyeBlinkTop"]
const EYES := ["LEye", "REye"]

var rig: Skeleton3D
var _middles: Array[Vector3] = []	# of the eyes, left and right
var _bones := {}
var _rng := RandomNumberGenerator.new()
var _now := 0.0
var _blink := 1.0	# when the next one begins
var _again := false
var _turn := 0.0
var _gaze := Vector2.ZERO
var _aim := Vector2.ZERO
var _jaw := 0.0
var _awake := true


func setup(skeleton: Skeleton3D, eyes: Array, own: int) -> void:
	rig = skeleton
	name = "Life"
	for p: Array in eyes: _middles.append(Vector3(p[0], p[1], p[2]))
	for bone: String in LIDS + EYES + ["MJaw"]: _bones[bone] = rig.find_bone(bone)
	_rng.seed = own
	_blink = _rng.randf_range(0.5, 4.0)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var close := camera and camera.global_position.distance_squared_to(rig.global_position + Vector3.UP * 1.6) < NEAR * NEAR
	if not close:
		if _awake: pose(0.0, Vector2.ZERO, 0.0)
		_awake = false
		return
	_awake = true
	_now += delta
	# Down in 0.07 s and up in 0.15 s, every few seconds and at times twice.
	var t := _now - _blink
	var lid := 0.0
	if t > 0.0:
		lid = smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.09, 0.24, t))
		if t > 0.26:
			_again = not _again and _rng.randf() < 0.15
			_blink = _now + (0.06 if _again else _rng.randf_range(1.8, 5.5))
	# Eyes jump and rest. A listener's go over a face: some centimetres at a metre and a half.
	if _now > _turn:
		_turn = _now + _rng.randf_range(0.4, 2.2)
		_aim = Vector2(_rng.randfn(0.0, 0.035), _rng.randfn(0.0, 0.018)).clampf(-0.12, 0.12)
	_gaze = _gaze.lerp(_aim, 1.0 - exp(-delta * 45.0))
	var speaks: bool = get_parent().get_parent() != null and get_parent().get_parent().get("talking") == true
	# Syllables come about five in a second, not all alike.
	var wide := (0.35 + 0.65 * absf(sin(_now * 15.0 + 1.7 * sin(_now * 4.1)))) * (0.6 + 0.4 * sin(_now * 2.7)) if speaks else 0.0
	_jaw = lerpf(_jaw, wide, 1.0 - exp(-delta * 22.0))
	pose(lid, _gaze, _jaw)


## Lids from 0 open to 1 shut, eyes in radians to the left and down, jaw from 0 to 1.
func pose(lid: float, gaze: Vector2, jaw: float) -> void:
	for i in 2:
		_around(LIDS[i], _middles[i], Basis(Vector3.RIGHT, clampf(lid + gaze.y * 0.9, -0.10, 1.0) * SHUT))
		_around(EYES[i], _middles[i], Basis.from_euler(Vector3(gaze.y, gaze.x, 0.0)))
	rig.set_bone_pose_rotation(_bones.MJaw, Quaternion(Vector3.RIGHT, jaw * 0.13))


# The bones of the library lie a little beside the eyes of a head that was reshaped, and a lid has to slide on its own eye.
func _around(bone: String, middle: Vector3, turn: Basis) -> void:
	var i: int = _bones[bone]
	var off := middle - rig.get_bone_global_rest(i).origin
	rig.set_bone_pose_position(i, rig.get_bone_rest(i).origin + off - turn * off)
	rig.set_bone_pose_rotation(i, turn.get_rotation_quaternion())
