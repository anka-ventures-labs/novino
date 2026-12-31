extends SkeletonModifier3D
## Feet and wrists of one fighter of place/fighter_host.gd: place/feet.gd and place/wrists.gd, called after the clip of every frame and before anything asks
## where a hand is. It draws and decides nothing: where a fighter stands, when a blow lands and what it hits are fighting/'s.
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

var who             # a Fighter
var feet: Feet
var wrists: Wrists
var _velocity := Vector3.ZERO
var _was := Vector3.INF
var _rested := true
var _lower := 0.0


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
	var made: bool = who.figure.legs != 1.0 and String(who.player.current_animation).begins_with("fight/") and not (who.body and who.body.ragdoll.is_running())
	_lower = move_toward(_lower, float(made), dt * 7.0)
	if _lower > 0.0:
		# The clips of the fight were made for the plain body, see fighter_host.gd _animate().
		var hips := get_skeleton().find_bone("Hips")
		get_skeleton().set_bone_pose_position(hips, get_skeleton().get_bone_pose_position(hips) * lerpf(1.0, who.figure.legs, _lower))
	if stands: _legs(dt)
	elif not _rested: feet.reset()
	_rested = not stands
	if stands: _grip(dt)
	if stands or who.state == who.SITS: wrists.limit()


# The clips of bat and broom lay the knuckles along the wood and ask nothing of the wrists, which bent by up to 178 degrees. Hands go round what they hold.
func _grip(dt: float) -> void:
	var clip := String(who.player.current_animation).trim_prefix("fight/")
	var tip: Vector3 = Forms.tip(who.host.moves[clip], who.player.current_animation_position) if who.host.moves.has(clip) else Vector3.ZERO
	if tip == Vector3.ZERO:
		wrists.let_go()
		return
	var bar: Vector3 = get_skeleton().global_basis.orthonormalized().inverse() * (who.figure.global_basis.orthonormalized() * tip)
	for side in ["right", "left"]: wrists.regrip(side, bar, dt)


func _legs(dt: float) -> void:
	var rig := get_skeleton()
	var clip: String = who.player.current_animation
	var place: Transform3D = who.figure.global_transform.orthonormalized()
	var how := {}
	var under := _floor(place.origin)
	feet.drop_most = GIVES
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
		feet.drop_most = 0.12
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
