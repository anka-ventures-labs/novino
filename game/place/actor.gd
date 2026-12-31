extends Node3D
## Somebody of the cast who stands, walks, talks and holds things: in cutscenes, at a mission's mark, on patrol, and the player on foot.
## docs/HOST_CONTRACTS.md is the contract. Whoever owns an actor moves the node itself; step() looks at how far it went and walks accordingly.
## The front of an actor is -Z, as cinema.gd and walker.gd have it. The figure inside faces +Z, so it stands turned round.

const Wardrobe := preload("res://place/wardrobe.gd")
const BODY := "res://addons/anka_world/reacting/body.gd"
const CLIPS := "res://assets/walkers/rocketbox/clips.res"

var figure: Wardrobe.Figure
var skeleton: Skeleton3D
var player: AnimationPlayer
## func(world: Vector3) -> float, the height of the floor there or NAN.
var floor_at := Callable()
## Whether the mouth and hands go with words.
var talking := false
var held := {}
var _last := Vector3.INF
var _look: Variant = null
var _busy := 0.0


func setup(who: Wardrobe.Figure, ground := Callable()) -> void:
	figure = who
	skeleton = who.skeleton
	floor_at = ground
	add_child(who)
	who.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	player = AnimationPlayer.new()
	add_child(player)
	player.root_node = player.get_path_to(skeleton.get_parent())
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if ResourceLoader.exists(CLIPS): player.add_animation_library("", load(BODY).fitted(load(CLIPS), skeleton.name))
	if player.has_animation("Idle"): player.play("Idle")


## Plays one gesture. False if nobody taught it, and the actor goes on as before.
func act(id: String, seconds := 0.0) -> bool:
	if not player.has_animation("act/" + id): return false
	player.play("act/" + id, 0.18)
	_busy = seconds if seconds > 0.0 else player.get_animation("act/" + id).length
	return true


## Puts a thing into a hand, or takes it away with null.
func hold(thing: Node3D, hand := "right") -> void:
	if held.has(hand) and is_instance_valid(held[hand]): held[hand].queue_free()
	held.erase(hand)
	if not thing: return
	var at := BoneAttachment3D.new()
	at.bone_name = ("Left" if hand == "left" else "Right") + "Hand"
	skeleton.add_child(at)
	at.add_child(thing)
	held[hand] = at


## A point in the world to look at, or null.
func look(at: Variant) -> void: _look = at


func step(dt: float) -> void:
	if dt <= 0.0 or not player: return
	var speed := 0.0
	if _last.is_finite(): speed = ((global_position - _last) * Vector3(1, 0, 1)).length() / dt
	_last = global_position
	_busy = maxf(0.0, _busy - dt)
	if _busy <= 0.0 or speed > 0.2:
		var clip := "Idle" if speed < 0.12 or speed > 12.0 else "Run" if speed > 2.4 else "Walk"
		if player.has_animation(clip):
			if player.current_animation != clip: player.play(clip, 0.2)
			player.speed_scale = 1.0 if clip == "Idle" else clampf(speed / (3.1 if clip == "Run" else 1.4), 0.5, 1.7)
	player.advance(dt)
