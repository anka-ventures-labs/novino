extends Node3D
## Somebody of the cast who stands, walks, talks and holds things: in cutscenes, at a mission's mark, on patrol, and the player on foot.
## docs/HOST_CONTRACTS.md is the contract and docs/MOTION.md says how it works. Whoever owns an actor moves the node itself; step() looks at how far it
## went and walks accordingly. The front of an actor is -Z, as cinema.gd and walker.gd have it. The figure inside faces +Z, so it stands turned round.
##
## The recorded clips give the walk its swing. On top of them, in this order: what a gesture does with the back and the hips, place/feet.gd for both legs,
## the head, the arms of the gesture, the fingers, and place/wrists.gd, which has the last word.

const Wardrobe := preload("res://place/wardrobe.gd")
const Feet := preload("res://place/feet.gd")
const Taught := preload("res://place/taught.gd")
const Wrists := preload("res://place/wrists.gd")
const Gestures := preload("res://place/gestures.gd")
const Web := preload("res://web.gd")
const BODY := "res://addons/anka_world/reacting/body.gd"
const CLIPS := Taught.CLIPS
const FLAT := Vector3(1, 0, 1)
## Metres a second from which on somebody walks, runs, and walks again.
const STROLL := 0.12
const RUNS := 2.45
const WALKS := 2.10
## As far as a head turns on the shoulders and nods, in radians.
const GAZE := Vector2(1.15, 0.55)
const BEATS := ["talk_a", "talk_b", "talk_c", "nod", "talk_a", "talk_c"]

var figure: Wardrobe.Figure
var skeleton: Skeleton3D
var player: AnimationPlayer
var feet: Feet
var wrists: Wrists
## func(world: Vector3) -> float, the height of the floor there or NAN.
var floor_at := Callable()
## Whether the mouth and hands go with words. Which words, speech.gd tells the figure.
var talking := false
var held := {}
## Off the ground: the feet hang as the clip has them. Whoever lets an actor jump says so.
var air := false
## Height of what they sit on over their feet. NAN asks floor_at for the ground behind them.
var seat := NAN
var speed := 0.0
## How high the figure itself is over the ground they are on, for hands that go to somebody else's: less than nothing for most who sit. place/astride.gd sets it.
var lifted := 0.0

var _last := Vector3.INF
var _facing := 0.0
var _lag := 0.0
var _velocity := Vector3.ZERO
var _phase := 0.0
var _cut := false
var _gaits := {}
var _plays: Array[Gestures.Play] = []
var _look: Variant = null
var _gaze := Vector2.ZERO
var _gazing := Vector2.ZERO
var _glance := Vector2.ZERO
var _glance_in := 1.5
var _word_in := 0.3
var _time := 0.0
var _random := RandomNumberGenerator.new()
var _bones := {}
var _fit := {}
var _shades: Array[MeshInstance3D] = []
var _lids := []
var _mouths := []
var _blink := 2.0
var _reach := {}
var _pose_dt := 1.0
var _was_visible := false
static var _shade_mesh: PlaneMesh
## Kept, or everybody who comes on would have all clips copied for their skeleton anew.
static var _clips: AnimationLibrary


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
	_random.seed = hash([who.id, get_index(), get_parent().get_child_count() if get_parent() else 0])
	_time = _random.randf() * 20.0
	_blink = _random.randf_range(0.5, 4.0)
	feet = Feet.new(skeleton)
	wrists = Wrists.new(skeleton)
	if ResourceLoader.exists(CLIPS):
		player.add_animation_library("", _walks(skeleton))
		for clip in ["Walk", "Run"]: _gaits[clip] = Feet.gait(player.get_animation(clip), skeleton)
	if player.has_animation("Idle"):
		player.play("Idle")
		# Two people side by side do not breathe together.
		player.seek(_random.randf() * player.current_animation_length)
	for bone in ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head", "LeftShoulder", "RightShoulder", "LeftLowerLeg", "RightLowerLeg"]: _bones[bone] = skeleton.find_bone(bone)
	var arms: Array = ["left", "right"].map(func(s): return skeleton.get_bone_global_rest(wrists.hands[s].upper).origin)
	_fit = {"chest": (arms[0] + arms[1]) * 0.5, "head": _rest("Head").origin, "hips": _rest("Hips").origin.y / Gestures.WROTE.hips,
		"arm": (wrists.hands.right.to_elbow.length() + wrists.hands.right.to_wrist.length()) / Gestures.WROTE.arm}
	_fit.short = maxf(0.0, Gestures.WROTE.chest.y - _fit.chest.y + Gestures.WROTE.arm * (1.0 - _fit.arm))
	_fit.sits = Gestures.WROTE.head.y - Gestures.WROTE.hips - (_fit.head.y - _rest("Hips").origin.y)
	_faces()
	# A person of the library gets new meshes with new clothes, the face among them.
	if figure.person: figure.person.dressed.connect(_faces)
	for i in 2: _shades.append(_shade())


# The recorded clips, for a skeleton of this name.
static func _walks(on: Skeleton3D) -> AnimationLibrary:
	on.motion_scale = on.get_bone_global_rest(on.find_bone("Hips")).origin.y
	if not _clips: _clips = load(BODY).fitted(Taught.clips(), on.name)
	return _clips if String(_clips.get_animation("Idle").track_get_path(0)).get_slice(":", 0) == on.name else load(BODY).fitted(Taught.clips(), on.name)


## One piece of what setup() is going to work out for this skeleton, for whoever has the time to do it in several pictures. False if nothing is left of it.
static func learns(on: Skeleton3D) -> bool:
	if not ResourceLoader.exists(CLIPS): return false
	if not _clips:
		_walks(on)
		return true
	for clip: String in ["Walk", "Run"]:
		var film := _walks(on).get_animation(clip)
		if Feet.knows(film, on): continue
		Feet.gait(film, on)
		return true
	return false


func _rest(bone: String) -> Transform3D: return skeleton.get_bone_global_rest(_bones[bone])


## Plays one gesture. False if nobody taught it, and the actor goes on as before. `seconds` is how long one that is held stays.
func act(id: String, seconds := 0.0) -> bool:
	var one := Gestures.play(id, seconds)
	if not one: return false
	one.sat = one.one.has("seat") and not _plays.is_empty() and _plays[-1].one.has("seat")
	one.rises = not one.one.has("seat") and _plays.any(func(other): return other.one.has("seat") and other.share() > 0.5)
	for other in _plays:
		other.ends = true
		other.waits = true
		other.leaves = one.rises
	_plays.append(one)
	return true


## The same as if it had begun before anybody looked: seated, with the arms crossed, the phone at the ear.
func is_at(id: String, seconds := 0.0) -> bool:
	_plays.clear()
	if not act(id, seconds): return false
	_plays[-1].weight = 1.0
	_plays[-1].t = _plays[-1].one.hold[0] if _plays[-1].one.has("hold") else 0.0
	return true


## What they are doing, or "".
func doing() -> String:
	return "" if _plays.is_empty() or _plays[-1].ends else _plays[-1].id


## An expression, one of people/life.gd MOODS: neutral, smile, grin, angry, worried, surprised, hurt, tired, smug. It stays, or passes after `seconds`.
func mood(id: String, seconds := 0.0, much := 1.0) -> void: figure.mood(id, seconds, much)


## Carries a tray in front with both hands, level, standing and walking, until rest().
func serve(tray: Node3D) -> void:
	hold(tray)
	act("tray", INF)


## Lets go of a gesture that is held.
func rest() -> void:
	for one in _plays: one.ends = true


## Puts a thing into a hand, or takes it away with null. Its origin lies in the hollow of the fist, +Y runs along the knuckles and out at the thumb, +Z
## looks out of the palm, which is where whoever holds a phone sees its screen. A meta "fingers" names one of Wrists.SHAPES, without it they close to a grip.
func hold(thing: Node3D, hand := "right") -> void:
	if held.has(hand) and is_instance_valid(held[hand]): held[hand].queue_free()
	held.erase(hand)
	if not thing: return
	var at := BoneAttachment3D.new()
	at.bone_name = ("Left" if hand == "left" else "Right") + "Hand"
	skeleton.add_child(at)
	var palm := Node3D.new()
	palm.transform = wrists.grip(hand)
	at.add_child(palm)
	palm.add_child(thing)
	held[hand] = at
	at.set_meta("fingers", thing.get_meta("fingers", "grip"))


## Glasses, before the eyes and with their sides back to the ears, or null to take them off.
func wears_on_face(thing: Node3D) -> void:
	if held.has("face") and is_instance_valid(held.face): held.face.queue_free()
	held.erase("face")
	if not thing: return
	var at := BoneAttachment3D.new()
	at.bone_name = "Head"
	skeleton.add_child(at)
	at.add_child(thing)
	var rest := _rest("Head")
	thing.transform = rest.affine_inverse() * Transform3D(Basis(Vector3.UP, PI), rest.origin + Vector3(0, 0.083, 0.112))
	held.face = at


## What a hand held lies at `place`, in the space of the figure, and the fingers let go of it: by a share, so that it does not jump. After step().
func lays(place: Transform3D, share: float, hand := "right") -> void:
	if not held.has(hand) or not is_instance_valid(held[hand]): return
	var thing: Node3D = held[hand].get_child(0).get_child(0)
	held[hand].set_meta("lies", share > 0.5)
	thing.top_level = share > 0.0
	thing.transform = Transform3D.IDENTITY
	if share <= 0.0: return
	var palm_ := skeleton.global_transform * skeleton.get_bone_global_pose(wrists.hands[hand].hand) * wrists.grip(hand)
	thing.global_transform = palm_.orthonormalized().interpolate_with(figure.global_transform.orthonormalized() * place, smoothstep(0.0, 1.0, share))


## Somewhere else at once, without a walk there: a cut, a car, a chair.
func reset() -> void:
	_last = Vector3.INF
	_plays.clear()
	_pose_dt = 1.0


## Has walked like this before anybody looked: how fast, and at which share of the clip.
func goes_on(velocity: Vector3, share: float) -> void:
	reset()
	_last = global_position
	_facing = global_rotation.y
	_velocity = velocity
	speed = velocity.length()
	_lag = 0.0
	feet.reset()
	if speed < STROLL or not player.has_animation("Walk"): return
	player.play("Walk", 0.0)
	_phase = fposmod(share - _gaits.Walk.legs[0].from, 1.0)


## Sits as this gesture has it, at that share of its round, and sat there before. "" lets them stand.
func sits(id: String, share := 0.0) -> void:
	if not _plays or _plays[-1].id != id or _plays[-1].rate != 0.0:
		_plays.clear()
		if not id or not act(id, INF): return
		_plays[-1].rate = 0.0
		_plays[-1].weight = 1.0
	var hold: Array = _plays[-1].one.hold
	_plays[-1].t = lerpf(hold[0], hold[1], share)


## Other shoes stand on other soles.
func shod() -> void: feet = Feet.new(skeleton)


## A point in the world to look at, or null.
func look(at: Variant) -> void: _look = at


## Where the middle of a palm is in the world, for whoever hands something over.
func palm(hand := "right") -> Vector3:
	var h: Wrists.Hand = wrists.hands[hand]
	return skeleton.global_transform * skeleton.get_bone_global_pose(h.hand) * wrists.grip(hand).origin


func step(dt: float) -> void:
	if dt <= 0.0 or not player: return
	_time += dt
	_move(dt)
	if DisplayServer.get_name() == "headless" and OS.get_cmdline_user_args().has("--no-poses"):
		_gesture(dt)
		return
	_gesture(dt)
	var vis := is_visible_in_tree()
	var cadence := _pose_cadence(vis)
	_was_visible = vis
	_pose_dt += dt
	if cadence > 0.0 and _pose_dt < cadence: return
	var pdt := minf(_pose_dt, 0.08)
	_pose_dt = 0.0
	_advance(pdt)
	var poses := []
	for one in _plays: poses.append(Gestures.pose(one.one, one.t))
	var how := _body(poses)
	var place := figure.global_transform.orthonormalized()
	var walks := player.current_animation in _gaits and speed >= STROLL
	if walks:
		var ahead := place.basis.z.signed_angle_to(_velocity, Vector3.UP) if _velocity.length() > 0.05 else 0.0
		how.merge({"gait": _gaits[player.current_animation], "phase": _shown(), "stretch": _stretch(), "way": wrapf(ahead * 2.0, -PI, PI) * 0.5})
	if air: how.air = true
	feet.step(pdt, place, floor_at, _velocity, how)
	_head(minf(pdt, 0.05), poses)
	_arms(pdt, poses)
	if doing() == "tray": lays(Transform3D(Basis.IDENTITY, Gestures.TRAY), 1.0)
	wrists.limit()
	_face(pdt)
	_ground()


# Far, off-screen or still actors update their skeleton less often while keeping
# travel and gestures smooth; close, speaking or newly visible actors run every frame.
func _pose_cadence(vis: bool) -> float:
	if DisplayServer.get_name() == "headless" or not is_inside_tree(): return 0.0
	if _cut or (vis and not _was_visible): return 0.0
	if not vis: return 0.25
	if talking or (figure and figure.says != null) or air or speed > 1.0: return 0.0
	for one in _plays:
		if not one.ends and one.weight < 0.99: return 0.0
	var cam := get_viewport().get_camera_3d()
	if not cam: return 0.0
	var at := global_position
	var dist := cam.global_position.distance_to(at + Vector3.UP)
	if dist < 9.0: return 0.0
	var seen := cam.is_position_in_frustum(at + Vector3.UP * 0.9) or cam.is_position_in_frustum(at + Vector3.UP * 1.6)
	if not seen: return 0.15 if Web.simple() else 0.10
	if dist > 18.0: return 0.08 if speed < STROLL else 0.05
	if Web.simple():
		if dist > 12.0: return 0.05 if speed < STROLL else 0.033
		if speed < STROLL: return 0.033
	return 0.0


# --- going

func _move(dt: float) -> void:
	var at := global_position
	var yaw := global_rotation.y
	var went := (at - _last) * FLAT if _last.is_finite() else Vector3.ZERO
	var jumped := not _last.is_finite() or went.length() > maxf(0.8, 12.0 * dt)
	if jumped:
		_cut = true
		went = Vector3.ZERO
		_velocity = Vector3.ZERO
		_lag = 0.0
		feet.reset()
	else: _lag = wrapf(_lag + _facing - yaw, -PI, PI)
	_last = at
	_facing = yaw
	# Somebody who is turned at once still turns in a moment.
	_lag -= clampf(_lag * 9.0, -6.5, 6.5) * dt if absf(_lag) > 0.002 else _lag
	figure.rotation.y = PI + _lag
	_velocity = _velocity.lerp(went / dt, 1.0 - exp(-18.0 * dt))
	speed = _velocity.length()
	var clip: String = player.current_animation
	if clip in _gaits:
		var back := went.dot(figure.global_basis.z) < -0.35 * went.length()
		_phase = fposmod(_phase + (-1.0 if back else 1.0) * went.length() / (_gaits[clip].stride * _stretch()), 1.0)


# A short step for a stroll and a long one for haste: both the length and the beat grow with the speed.
func _stretch() -> float:
	var usual: float = _gaits[player.current_animation].speed
	return clampf(pow(maxf(speed, 0.05) / usual, 0.5), 0.42, 1.22)


# The walks begin their share when the left foot lands, so one can take over from another.
func _shown() -> float: return fposmod(_phase + _gaits[player.current_animation].legs[0].from, 1.0)


func _advance(dt: float) -> void:
	var was: String = player.current_animation
	var clip := "Idle"
	if speed >= STROLL: clip = "Run" if speed > (WALKS if was == "Run" else RUNS) else "Walk"
	if player.has_animation(clip) and was != clip:
		if was not in _gaits and clip in _gaits:
			# The foot that is further back goes first.
			var front := figure.global_basis.z
			var soles := feet.legs.map(func(leg): return (leg.ankle as Vector3).z + leg.offset.dot(front))
			_phase = 0.24 if soles[0] >= soles[1] else 0.74
		# After a cut they stand as they stand. Feet that were set down out of half a step would have to sort themselves out first.
		player.play(clip, 0.0 if _cut else 0.22 if clip != "Idle" else 0.30)
	_cut = false
	if player.current_animation in _gaits:
		var long := player.current_animation_length
		player.seek(fposmod(_shown() * long - dt, long))
	skeleton.reset_bone_poses()
	player.advance(dt)


# --- the back, the hips and the head

func _gesture(dt: float) -> void:
	for one in _plays:
		# Whoever goes puts down what has no end, such as crossed arms. Only what is carried goes along.
		if speed > 0.25 and not (one.one.get("walk", false) and (one.left < 1e6 or one.one.has("carries"))): one.ends = true
		one.step(dt)
	_plays = _plays.filter(func(one): return not one.ends or one.weight > 0.0)
	# One body: what fades gives way to what comes, and both together are never more than one of them.
	var left := 1.0
	var comes := false
	for i in range(_plays.size() - 1, -1, -1):
		var one: Gestures.Play = _plays[i]
		var there := one.there()
		one.most = left
		one.waits = comes
		left = maxf(0.0, left - one.share() * there)
		if not one.ends and there < 1.0: comes = true
	_word_in -= dt
	if not talking or _word_in > 0.0: return
	# Hands that go with words: never the same one twice running, never as large or as fast as the last time, and often none at all.
	_word_in = _random.randf_range(0.5, 2.2)
	var busy := doing()
	if busy and busy not in BEATS or not busy and not _plays.is_empty(): return
	var id: String = BEATS[_random.randi() % BEATS.size()]
	if busy == id or held.has("right") and id != "talk_c": id = "nod"
	if not act(id): return
	_plays[-1].rate = _random.randf_range(0.82, 1.15)
	_plays[-1].much = _random.randf_range(0.62, 1.0)
	_word_in += _plays[-1].one.keys[-1][0] * 0.7


func _sum(poses: Array, key: String, usual: Variant) -> Variant:
	var out = usual
	for i in poses.size(): out += poses[i].get(key, usual) * _plays[i].share()
	return out


# Turns a bone and all that hangs on it, about its own joint, in the space of the skeleton.
func _spin(bone: String, by: Basis) -> void:
	var i: int = _bones[bone]
	var parent := skeleton.get_bone_parent(i)
	var above := skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	skeleton.set_bone_pose_rotation(i, (above.inverse() * by * skeleton.get_bone_global_pose(i).basis).get_rotation_quaternion())


func _body(poses: Array) -> Dictionary:
	var how := {}
	var hip: Vector3 = _sum(poses, "hip", Vector3.ZERO) * _fit.hips
	var down := 0.0
	for i in poses.size():
		if not _plays[i].one.has("seat"): continue
		var high: float = seat if is_finite(seat) or _plays[i].one.seat is bool else _plays[i].one.seat
		if is_nan(high):
			var behind := figure.global_transform * Vector3(0, 0, -0.32)
			high = clampf(floor_at.call(behind) - global_position.y, 0.0, 0.6) if floor_at.is_valid() and is_finite(floor_at.call(behind)) else 0.0
		down = minf(down, (high + 0.115 - _rest("Hips").origin.y) * _plays[i].share() * _seated(_plays[i]))
	hip.y += down
	# The bar hangs where it hangs. Whoever is shorter jumps higher to it.
	for i in poses.size(): if _plays[i].one.get("to") == "root" and poses[i].has("hip"): hip.y += clampf(poses[i].hip.y / 0.10, 0.0, 1.0) * _fit.short * _plays[i].share()
	if hip != Vector3.ZERO:
		var i: int = _bones.Hips
		skeleton.set_bone_pose_position(i, skeleton.get_bone_pose_position(i) + (skeleton.get_bone_global_pose(skeleton.get_bone_parent(i)).basis.inverse() * hip if skeleton.get_bone_parent(i) >= 0 else hip))
	# Breath: the chest comes up and the shoulders with it, a little deeper after a run.
	var breath := sin(_time * TAU * 0.24) * 0.010
	var lean: float = _sum(poses, "lean", 0.0) - breath
	var turn: float = _sum(poses, "twist", 0.0)
	var side: float = _sum(poses, "side", 0.0)
	if poses or breath:
		var third := Basis(Vector3.UP, turn / 3.0) * Basis(Vector3.RIGHT, lean / 3.0) * Basis(Vector3.BACK, -side / 3.0)
		for bone in ["Spine", "Chest", "UpperChest"]: _spin(bone, third)
		# The face stays up when the back bends.
		_spin("Neck", Basis(Vector3.RIGHT, -lean * 0.45) * Basis(Vector3.UP, -turn * 0.5))
	var up: float = _sum(poses, "sh", 0.0) + breath * 1.2
	_spin("LeftShoulder", Basis(Vector3.BACK, up))
	_spin("RightShoulder", Basis(Vector3.BACK, -up))
	for i in poses.size():
		if _plays[i].one.has("air") and _plays[i].share() > 0.5: how.air = true
		if not poses[i].has("lf") or poses[i].lfw * _plays[i].share() < 0.5 and not _plays[i].ends or _plays[i].ends: continue
		how.stand = [poses[i].lf * Vector3(_fit.hips, 1, _fit.hips), poses[i].rf * Vector3(_fit.hips, 1, _fit.hips)]
	return how


static func _seated(one: Gestures.Play) -> float:
	return 1.0 if one.sat else smoothstep(0.1, 1.0, one.t / one.one.hold[0])


func _head(dt: float, poses: Array) -> void:
	var head := skeleton.get_bone_global_pose(_bones.Head)
	var faces := (head.basis * _rest("Head").basis.inverse()).orthonormalized() * Vector3.BACK
	var shows := Vector2(atan2(faces.x, faces.z), -asin(clampf(faces.y, -1.0, 1.0)))
	_glance_in -= dt
	if _glance_in <= 0.0:
		_glance_in = _random.randf_range(1.4, 4.5)
		_glance = Vector2(_random.randf_range(-0.22, 0.22), _random.randf_range(-0.05, 0.08)) if _random.randf() < 0.6 else Vector2.ZERO
	var want := _glance if speed < STROLL else Vector2.ZERO
	if _look is Vector3 and _look.is_finite():
		var way: Vector3 = skeleton.global_transform.affine_inverse() * (_look as Vector3) - head.origin - Vector3(0, 0.09, 0.05)
		var to := Vector2(atan2(way.x, way.z), -atan2(way.y, Vector2(way.x, way.z).length()))
		# Nobody looks through the back of their own head.
		if absf(to.x) < 2.0: want = Vector2(clampf(to.x, -GAZE.x, GAZE.x), clampf(to.y, -GAZE.y, GAZE.y)) - shows * Vector2(1.0, 0.8)
	# A head sets off softly and arrives softly.
	const PULL := 8.5
	_gazing += ((want - _gaze) * PULL * PULL - _gazing * 2.0 * PULL) * dt
	_gazing = _gazing.limit_length(5.0)
	_gaze += _gazing * dt
	var by := _gaze + Vector2(_sum(poses, "turn", 0.0), _sum(poses, "nod", 0.0) + (figure.says.nod if figure.says else 0.0))
	var tilt: float = _sum(poses, "tilt", 0.0)
	if absf(by.x) > 0.35: _spin("UpperChest", Basis(Vector3.UP, (absf(by.x) - 0.35) * signf(by.x) * 0.22))
	by.x -= maxf(absf(by.x) - 0.35, 0.0) * signf(by.x) * 0.22
	for row in [["Neck", 0.4], ["Head", 0.6]]:
		var across := Basis(Vector3.UP, shows.x + by.x * 0.5) * Vector3.RIGHT
		_spin(row[0], Basis(Vector3.UP, by.x * row[1]) * Basis(across, by.y * row[1]) * Basis(Vector3.BACK, -tilt * row[1]))


# --- the arms

# How what a hand goes with has moved from where it is at rest, and where a place that was written for the usual body is on this one.
func _frame(to: String, at: Vector3, side: String) -> Array:
	match to:
		"head":
			var now := skeleton.get_bone_global_pose(_bones.Head) * _rest("Head").affine_inverse()
			return [now.orthonormalized() * (_fit.head + at - Gestures.WROTE.head), now.basis.orthonormalized()]
		"root": return [at - Vector3(0, lifted, 0), Basis.IDENTITY]
		# What lies on the table is where it is, and the mouth of somebody short is lower.
		"table": return [at - Vector3(0, _fit.sits * smoothstep(0.40, 0.74, at.y - (skeleton.get_bone_global_pose(_bones.Hips).origin.y - 0.115)), 0), Basis.IDENTITY]
		"knees":
			var name := side.capitalize() + "LowerLeg"
			var wrote := Vector3(0.109 if side == "left" else -0.109, 0.497, 0.016)
			return [skeleton.get_bone_global_pose(_bones[name]).origin + at - wrote, Basis.IDENTITY]
	var chest := skeleton.get_bone_global_pose(_bones.UpperChest) * _rest("UpperChest").affine_inverse()
	return [chest.orthonormalized() * (_fit.chest + (at - Gestures.WROTE.chest) * _fit.arm), chest.basis.orthonormalized()]


func _arms(dt: float, poses: Array) -> void:
	for i in poses.size():
		var one := _plays[i]
		var pose: Dictionary = poses[i]
		for side in ["left", "right"]:
			var s := "L" if side == "left" else "R"
			if not pose.has(s + "w"): continue
			var share: float = clampf(pose[s + "w"], 0.0, 1.0) * one.hands()
			if share <= 0.001: continue
			var there := _frame(one.one.get("to", "chest"), pose[s], side)
			var turned: Basis = there[1]
			var at: Vector3 = there[0]
			# A hand between the table and the knee.
			if pose.get(s + "k", 0.0) > 0.0: at = at.lerp(_frame("knees", pose[s], side)[0], pose[s + "k"])
			var looks: Vector3 = pose[s + "p"]
			var ahead: Vector3 = pose.get(s + "a", Vector3.ZERO)
			if pose.has(s + "t"): ahead = Wrists.fingers_of(side, looks, pose[s + "t"])
			if one.one.has("aims"):
				var aim := _aim(side)
				var from := skeleton.get_bone_global_pose(wrists.hands[side].upper).origin
				at = from + aim * (at - from)
				turned = aim * turned
			wrists.place(side, at, turned * pose[s + "e"], turned * looks, turned * ahead, pose[s + "b"], share)
			wrists.shape(side, pose[s + "h"], share) if pose.has(s + "h") else null
	for side in ["left", "right"]:
		var on: bool = held.has(side) and is_instance_valid(held[side]) and not held[side].get_meta("lies", false)
		_reach[side] = move_toward(_reach.get(side, 0.0), 1.0 if on else 0.0, dt * 6.0)
		if on: wrists.shape(side, Wrists.SHAPES[held[side].get_meta("fingers", "grip")], _reach[side])


# A finger points at what the eyes look at, as far as that arm goes.
func _aim(side: String) -> Basis:
	if not _look is Vector3: return Basis.IDENTITY
	var from := skeleton.get_bone_global_pose(wrists.hands[side].upper).origin
	var way: Vector3 = skeleton.global_transform.affine_inverse() * (_look as Vector3) - from
	var inward := -1.0 if side == "left" else 1.0
	var yaw := clampf(atan2(way.x, way.z) * inward, -1.3, 0.6) * inward
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clampf(-atan2(way.y, Vector2(way.x, way.z).length()), -0.8, 0.6))


# --- the face and the ground

# The public figures have neither lids nor a mouth that opens. Whoever has them uses them.
func _faces() -> void:
	_lids.clear()
	_mouths.clear()
	for mesh: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		if not mesh.mesh: continue
		for i in mesh.get_blend_shape_count():
			var name := String((mesh.mesh as ArrayMesh).get_blend_shape_name(i)).to_lower() if mesh.mesh is ArrayMesh else ""
			if "blink" in name or "eyesclosed" in name: _lids.append([mesh, i])
			elif "jawopen" in name or "mouthopen" in name or name.ends_with("_aa"): _mouths.append([mesh, i])


func _face(dt: float) -> void:
	if _lids:
		_blink -= dt
		if _blink < -0.16: _blink = _random.randf_range(1.8, 6.0)
		var shut := 1.0 - absf(clampf(-_blink / 0.16, 0.0, 1.0) * 2.0 - 1.0)
		for lid in _lids: lid[0].set_blend_shape_value(lid[1], shut)
	for mouth in _mouths:
		var line = figure.says
		var open: float = 0.0 if line and line.over() else 1.6 * line.mouth[0] + 0.25 * line.mouth[1] + 0.2 * line.mouth[2] if line else (0.32 + 0.30 * sin(_time * 21.0) * sin(_time * 7.3)) if talking else 0.0
		mouth[0].set_blend_shape_value(mouth[1], lerpf(mouth[0].get_blend_shape_value(mouth[1]), open, 1.0 - exp(-20.0 * dt)))


# A soft shadow under each shoe, on the ground that this shoe is over. The sun casts the rest.
func _shade() -> MeshInstance3D:
	if not _shade_mesh:
		_shade_mesh = PlaneMesh.new()
		_shade_mesh.size = Vector2(0.34, 0.50)
		var fall := GradientTexture2D.new()
		fall.fill = GradientTexture2D.FILL_RADIAL
		fall.fill_from = Vector2(0.5, 0.5)
		fall.fill_to = Vector2(1, 0.5)
		fall.gradient = Gradient.new()
		fall.gradient.colors = PackedColorArray([Color(0, 0, 0, 0.52), Color(0, 0, 0, 0)])
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_texture = fall
		_shade_mesh.material = paint
	var out := MeshInstance3D.new()
	out.mesh = _shade_mesh
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(out)
	return out


func _ground() -> void:
	for i in 2:
		var sole := feet.sole(i)
		var high: float = maxf(0.0, feet.legs[i].gap)
		var shade := _shades[i]
		shade.visible = high < 0.25
		if not shade.visible: continue
		var ahead := (sole[1] - sole[0]).normalized()
		var low := minf(sole[0].y, minf(sole[1].y, sole[2].y)) - high
		var tilt := ahead if high < 0.02 and feet.legs[i].on == 0 or absf(sole[0].y - sole[1].y) < 0.03 else (ahead * FLAT).normalized()
		var side := Vector3.UP.cross(tilt).normalized()
		var middle := (sole[0] + sole[2]) * 0.5
		shade.global_transform = Transform3D(Basis(side, tilt.cross(side), tilt), Vector3(middle.x, low + 0.006 + absf(sole[0].y - sole[1].y) * (0.5 if tilt == ahead else 0.0), middle.z))
		shade.transparency = smoothstep(0.0, 0.25, high)
