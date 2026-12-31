extends SkeletonModifier3D
## Feet and wrists of one fighter of place/fighter_host.gd: place/feet.gd and place/wrists.gd, called after the clip of every frame and before anything asks
## where a hand is. It draws and decides nothing: where a fighter stands, when a blow lands and what it hits are fighting/'s.
##
## A blow goes to the height of whoever takes it. The clips were written for two people of 1.8 m, so on somebody whose shoulders are a hand lower the bat passed
## over the shoulder and a chop to the collar met the jaw. The one who strikes bends the knees a little and leans until hand, elbow or bat is as much lower,
## or higher, as the other's shoulders are. Trunk, both arms and what they hold move as one, so grips and wrists stay as the clip has them.
##
## The clips of the fight have their feet at fixed places under the body. While somebody goes, those feet would skate. Here each stays where it is until the
## body has left it, and then steps after it. Kicks and knees keep the leg that the clip lifts. Whoever lies, falls or is pushed about by physics is left alone.

const Feet := preload("res://place/feet.gd")
const Forms := preload("res://place/forms.gd")
const Wrists := preload("res://place/wrists.gd")
const FLAT := Vector3(1, 0, 1)
const SCENERY := 1
## A blow keeps its height: the hips give this much for a foot, and more only for somebody who walks or runs.
const GIVES := 0.045
## Hips, chest and shoulders at rest of the body that the clips were written for: the plain man of the Rocketbox, in metres.
const WRITTEN := {"hips": 0.895, "shoulders": 1.428}
## In a guard the knees are bent, and legs that are longer by one make the hips higher by this.
const CROUCH := 0.9
## The knees take this share of what a blow has to be lower or higher, up to so many metres. The trunk does the rest, up to so many radians.
const KNEES := 0.4
const KNEES_MOST := 0.045
const LEAN_MOST := 0.42
## Seconds before the contact in which it comes, and how fast it goes again, per second.
const COMES := 0.15
const GOES := 6.0
## On stairs nobody strikes at feet or over a head.
const OFF_MOST := 0.22

var who             # a Fighter
var feet: Feet
var wrists: Wrists
var _velocity := Vector3.ZERO
var _was := Vector3.INF
var _rested := true
## How far the trunk is leaned for the one who is struck, in radians. place/fighter_host.gd turns what is held by as much.
var leaned := 0.0
var _off := 0.0


func _init(fighter) -> void:
	who = fighter
	name = "Footwork"


func _ready() -> void:
	feet = Feet.new(get_skeleton())
	wrists = Wrists.new(get_skeleton())
	# What a clip does with its feet is found out now and not at the first step of a fight. The same bodies share it.
	for clip in who.player.get_animation_list():
		var film: Animation = who.player.get_animation(clip)
		if clip in ["Walk", "Run"]: Feet.gait(film, get_skeleton())
		elif who.player.has_animation(clip + "_walk"): Feet.standing(film, get_skeleton())


## Once each physics tick, after everybody was moved. Between two of them the body does not move, so a drawn frame cannot say how fast it is.
func went(dt: float) -> void:
	var at: Vector3 = who.global_position
	if _was.is_finite(): _velocity = _velocity.lerp((at - _was) * FLAT / dt, 1.0 - exp(-24.0 * dt))
	_was = at


func _process_modification_with_delta(dt: float) -> void: apply(dt)


func apply(dt: float) -> void:
	if dt <= 0.0 or not who.figure: return
	var stands: bool = who.state in [who.FIGHTS, who.LEAVES] and not (who.body and who.body.ragdoll.is_running())
	leaned = 0.0
	_off = _reach_for(dt) if stands else 0.0
	if _off:
		var hips := get_skeleton().find_bone("Hips")
		get_skeleton().set_bone_pose_position(hips, get_skeleton().get_bone_pose_position(hips) + Vector3(0, _knees(), 0))
	if stands: _legs(dt)
	elif not _rested: feet.reset()
	_rested = not stands
	if stands:
		_lean()
		_grip(dt)
	if stands or who.state == who.SITS: wrists.limit()


## How much higher the shoulders of a figure are in a guard than those that the clips were written for, or lower.
static func height(figure) -> float:
	if figure.has_meta("height"): return figure.get_meta("height")
	var rig: Skeleton3D = figure.skeleton
	var up := func(bone: String) -> float: return rig.get_bone_global_rest(rig.find_bone(bone)).origin.y
	var hips: float = up.call("Hips")
	var out: float = (hips - WRITTEN.hips) * CROUCH + (up.call("LeftUpperArm") + up.call("RightUpperArm")) * 0.5 - hips - (WRITTEN.shoulders - WRITTEN.hips)
	figure.set_meta("height", out)
	return out


# Metres that the blow of this instant has to land higher than its clip has it. It is there when the blow lands, stays for the rest of it and then goes.
func _reach_for(dt: float) -> float:
	var clip := String(who.player.current_animation).trim_prefix("fight/")
	var hit: Dictionary = who.host.fight.book.hits.get(clip, {})
	var on = who.host.struck_by(who) if hit and hit.get("aims", true) and (String(hit.feel[2]).ends_with("Hand") or String(hit.feel[2]).ends_with("Forearm")) else null
	# What is left of the blow before runs out beside it.
	var rest := _off * exp(-GOES * dt)
	if not on: return rest if absf(rest) > 0.001 else 0.0
	var lands: float = who.host.fight.book.contact[clip]
	var t: float = who.player.current_animation_position
	var off: float = clampf(height(on.figure) - height(who.figure) + on.global_position.y - who.global_position.y, -OFF_MOST, OFF_MOST)
	off = lerpf(rest, off, smoothstep(lands - COMES, lands, t) * exp(-GOES * maxf(0.0, t - hit.next)))
	return off


func _knees() -> float: return clampf(_off * KNEES, -KNEES_MOST, KNEES_MOST)


# Two joints of the back share the lean, each turned about the line across the body until the blow is where it should be.
func _lean() -> void:
	var left := _off - _knees()
	if absf(left) < 0.001: return
	var rig := get_skeleton()
	var to_rig: Basis = rig.global_basis.orthonormalized().inverse() * who.figure.global_basis.orthonormalized()
	var across: Vector3 = (to_rig * Vector3.RIGHT).normalized()
	var up: Vector3 = (to_rig * Vector3.UP).normalized()
	var ahead: Vector3 = across.cross(up)
	var bones := ["Chest", "UpperChest"].map(func(bone): return rig.find_bone(bone))
	for i in 2:
		if bones[i] < 0: continue
		var at := rig.get_bone_global_pose(bones[i])
		var way := _strikes(rig) - at.origin
		var flat := Vector2(way.dot(up), way.dot(ahead))
		var to := acos(clampf((flat.x + left * (0.5 if i == 0 else 1.0)) / maxf(flat.length(), 0.05), -1.0, 1.0)) - flat.angle()
		to = clampf(to, -LEAN_MOST * 0.5, LEAN_MOST * 0.5)
		var above := rig.get_bone_global_pose(rig.get_bone_parent(bones[i])).basis.get_rotation_quaternion()
		rig.set_bone_pose_rotation(bones[i], (above.inverse() * Quaternion(across, to) * at.basis.get_rotation_quaternion()).normalized())
		left -= (Basis(across, to) * way - way).dot(up)
		leaned += to


# The part of the body, or of what is held, that lands.
func _strikes(rig: Skeleton3D) -> Vector3:
	var clip := String(who.player.current_animation).trim_prefix("fight/")
	var limb: String = who.host.fight.book.hits[clip].feel[2] if who.host.fight.book.hits.has(clip) else "R Hand"
	var side := "Left" if limb.begins_with("L") else "Right"
	var hand := rig.get_bone_global_pose(rig.find_bone(side + ("LowerArm" if limb.ends_with("Forearm") else "Hand"))).origin
	var tip: Vector3 = Forms.tip(who.host.moves[clip], who.player.current_animation_position) if who.prop and who.host.moves.has(clip) else Vector3.ZERO
	if tip == Vector3.ZERO: return hand
	return hand + rig.global_basis.orthonormalized().inverse() * (who.figure.global_basis.orthonormalized() * tip) * who.host.Prop.KINDS[who.prop.kind].hits


# The clips of bat and broom lay the knuckles along the wood and ask nothing of the wrists, which bent by up to 178 degrees. Hands go round what they hold.
func _grip(dt: float) -> void:
	var clip := String(who.player.current_animation).trim_prefix("fight/")
	var tip: Vector3 = Forms.tip(who.host.moves[clip], who.player.current_animation_position) if who.host.moves.has(clip) else Vector3.ZERO
	if tip == Vector3.ZERO:
		wrists.let_go()
		return
	var bar: Vector3 = get_skeleton().global_basis.orthonormalized().inverse() * (who.figure.global_basis.orthonormalized() * tip.rotated(Vector3.RIGHT, leaned))
	for side in ["right", "left"]: wrists.regrip(side, bar, dt)


func _legs(dt: float) -> void:
	var rig := get_skeleton()
	var clip: String = who.player.current_animation
	var place: Transform3D = who.figure.global_transform.orthonormalized()
	var how := {}
	var under := _floor(place.origin)
	# Whoever strikes upwards stands up for it only as far as both feet stay where they are.
	feet.drop_most = GIVES + maxf(0.0, _knees())
	feet.sunk_most = 0.0
	if clip in ["Walk", "Run"]:
		var film: Animation = who.player.get_animation(clip)
		var ahead := place.basis.z.signed_angle_to(_velocity, Vector3.UP) if _velocity.length() > 0.3 else 0.0
		how = {"gait": Feet.gait(film, rig), "phase": who.player.current_animation_position / film.length, "way": wrapf(ahead * 2.0, -PI, PI) * 0.5}
		feet.drop_most = Feet.DROP
		feet.sunk_most = 0.06
	elif clip.ends_with("_walk") and who.player.has_animation(clip.trim_suffix("_walk")):
		# The shuffle gives the arms and the bob. The steps are made here, as long and as quick as the way asks.
		how.stand = Feet.standing(who.player.get_animation(clip.trim_suffix("_walk")), rig)
		feet.drop_most = 0.15
	how.raised = _knees()
	if is_finite(under) and place.origin.y - under > 0.09: how.air = true
	feet.step(dt, place, _ground if _uneven(place, under) else Callable(), _velocity, how)


func _floor(at: Vector3) -> float:
	var hit: Dictionary = who.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 0.9, SCENERY))
	return hit.position.y if hit else NAN


func _ground(at: Vector3) -> float: return _floor(Vector3(at.x, who.global_position.y, at.z))


# Nearly every arena is level, and level ground needs no more than these.
func _uneven(place: Transform3D, under: float) -> bool:
	if not is_finite(under): return false
	for way: Vector3 in [Vector3(0.4, 0, 0.5), Vector3(-0.4, 0, 0.5), Vector3(0.3, 0, -0.5), Vector3(-0.3, 0, -0.5)]:
		var y := _floor(place * way)
		if is_finite(y) and absf(y - place.origin.y) > 0.004: return true
	return false
