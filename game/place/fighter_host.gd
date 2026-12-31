extends Node3D
## Novino's side of Atum World's fighting/: who stands where, what a blow does to them, whose turn it is and what the player sees and hears of it. Every
## member that fighting/README.md asks a host for is here. docs/PLAYABLE_ARENA.md says how to start one.
##
##   var host := Host.new()
##   add_child(host)
##   if not host.begin(loc, hud): return          # fighting/ is not pinned yet
##   var phong := host.enter("player", at, yaw)
##   host.enter("varsity_jock", at, yaw, 1, {"wind": 150.0})
##   host.step(dt, {"strike": true}, {"sprint": false})     once each physics tick
##
## Nobody dies here. Wind runs out, place/bears.gd says surrender, and whoever is beaten gets up and sits down on the kerb.

signal beaten(who: Node3D)
signal player_down
## For witnesses and heat, once the town is around it.
signal noise_made(at: Vector3, loud: float)

const Blow := preload("res://addons/anka_world/blow.gd")
const Bears := preload("res://place/bears.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
const FIGHTING := "res://addons/anka_world/fighting/"
const BODY := "res://addons/anka_world/reacting/body.gd"
const CLIPS := "res://assets/walkers/rocketbox/clips.res"
const FLAT := Vector3(1, 0, 1)
## Physics layers: scenery that also stops a look, people, and the edge of the ground, which only stops feet.
const SCENERY := 1
const PEOPLE := 2
const EDGE := 8

# Gameplay estimates, all of them.
const PLAYER_WIND := 100.0
const JOG := 3.0
const SPRINT := 4.6
const STALK := 1.9
const WALL_J := 34.0
## Techniques of fighting/ that no lesson in story/moves.json teaches. Everybody who boxes has them.
const BASICS := ["kick", "shoulder", "catch_knee", "wrist_palm", "flying"]
## What each kind of rival throws. Red ones cannot be blocked.
const REPERTOIRE := {
	"varsity_jock": {"blows": ["jab", "cross", "smash"], "red": ["shoulder"], "red_every": 5, "harm": 8.0, "windup": 0.66, "rest": 1.5},
	"haiau_rider": {"blows": ["cross", "hook", "kick"], "red": ["drive"], "red_every": 5, "harm": 7.0, "windup": 0.62, "rest": 1.7},
	"bql_guard": {"blows": ["jab", "smash"], "red": ["shoulder"], "red_every": 3, "harm": 6.0, "windup": 0.70, "rest": 1.6},
	"chu_tam": {"blows": ["jab", "cross", "hook", "kick", "rising"], "red": ["sweep_low"], "red_every": 4, "harm": 7.0, "windup": 0.56, "rest": 0.8}}
# Poses of the same kind as fighting/forms, for what a fight itself does not need.
const OWN_MOVES := {
	"shuffle": [0.46, true, [0.0, {}], [0.115, {"lf": [0.13, 0.15, 0.31], "hip": [0, -0.09, 0.01]}], [0.23, {"hip": [0, -0.06, 0.02]}],
		[0.345, {"rf": [-0.19, 0.15, -0.19], "hip": [0, -0.09, 0.01]}], [0.46, {}]],
	"sit_down": [0.75, false, [0.0, {"fist": 0.4}], [0.28, {"hip": [0, -0.32, -0.12], "lean": 0.35, "turn": -0.2, "L": [0.3, 0.9, 0.1], "R": [-0.35, 0.8, -0.1], "fist": 0.1}],
		[0.55, {"hip": [0, -0.74, -0.24], "lean": -0.1, "turn": 0.0, "L": [0.32, 0.35, -0.42], "R": [-0.34, 0.35, -0.42], "lf": [0.16, 0.1, 0.42], "rf": [-0.18, 0.1, 0.36], "fist": 0.0}],
		[0.75, {"hip": [0, -0.76, -0.24], "lean": 0.05, "turn": 0.0, "L": [0.3, 0.12, -0.46], "R": [-0.32, 0.12, -0.46], "lf": [0.16, 0.1, 0.44], "rf": [-0.18, 0.1, 0.36], "fist": 0.0}]],
	"floor_sit": [2.2, true, [0.0, {"hip": [0, -0.76, -0.24], "lean": 0.05, "turn": 0.0, "L": [0.3, 0.12, -0.46], "R": [-0.32, 0.12, -0.46], "lf": [0.16, 0.1, 0.44], "rf": [-0.18, 0.1, 0.36], "fist": 0.0}],
		[1.0, {"hip": [0, -0.76, -0.24], "lean": 0.14, "nod": 0.2, "turn": 0.0, "L": [0.3, 0.12, -0.46], "R": [-0.32, 0.12, -0.46], "lf": [0.16, 0.1, 0.44], "rf": [-0.18, 0.1, 0.36], "fist": 0.0}],
		[2.2, {"hip": [0, -0.76, -0.24], "lean": 0.05, "turn": 0.0, "L": [0.3, 0.12, -0.46], "R": [-0.32, 0.12, -0.46], "lf": [0.16, 0.1, 0.44], "rf": [-0.18, 0.1, 0.36], "fist": 0.0}]],
	# Hands on the knees on a kerb of 0.36 m that begins 0.28 m behind the feet, out of breath.
	"kerb_sit": [1.9, true, [0.0, {"hip": [0, -0.41, -0.42], "lean": 0.55, "nod": 0.1, "turn": 0.0, "twist": 0.0, "L": [0.19, 0.60, 0.02], "R": [-0.19, 0.60, 0.0], "le": [1, -0.3, -0.4], "re": [-1, -0.3, -0.4], "lf": [0.17, 0.1, 0.04], "rf": [-0.17, 0.1, 0.0], "fist": 0.25}],
		[0.8, {"hip": [0, -0.41, -0.42], "lean": 0.42, "nod": 0.28, "turn": 0.0, "twist": 0.0, "L": [0.19, 0.60, 0.02], "R": [-0.19, 0.60, 0.0], "le": [1, -0.3, -0.4], "re": [-1, -0.3, -0.4], "lf": [0.17, 0.1, 0.04], "rf": [-0.17, 0.1, 0.0], "fist": 0.25}],
		[1.9, {"hip": [0, -0.41, -0.42], "lean": 0.55, "nod": 0.1, "turn": 0.0, "twist": 0.0, "L": [0.19, 0.60, 0.02], "R": [-0.19, 0.60, 0.0], "le": [1, -0.3, -0.4], "re": [-1, -0.3, -0.4], "lf": [0.17, 0.1, 0.04], "rf": [-0.17, 0.1, 0.0], "fist": 0.25}]]}
# There is no recording of a blow in the public bank. These are stand-ins that nobody has judged by ear.
const HEARD := {"light": ["step_wood", 74.0, 1.25], "heavy": ["door_shut", 80.0, 1.7], "impact": ["door_shut", 84.0, 1.0], "guard": ["step_stone", 72.0, 0.9]}

var loc
var hud
var fight
var turns
var eye
var player: Fighter
var rivals: Array[Fighter] = []
var wardrobe: Wardrobe
## Where the beaten sit, in the world. +Z looks away from the kerb.
var seats: Array[Transform3D] = []
## x, z, half width and half depth of the ground that is fought on, or empty.
var bounds := Rect2()
var camera: Camera3D
var voices
## As ui/menu.gd sends them, each from 0 to 1.
var settings := {"combat_camera": 1.0, "slow_motion": 1.0, "shockwave": 1.0, "camera_shake": 0.6}
## Ids of story/moves.json that the player has been taught.
var learned := {}
## Rivals think and throw. False for a drill in which they only stand.
var ai := true
## World direction the player wants to go, up to a length of 1.
var wish := Vector3.ZERO
var tally := {"blows": 0, "surrenders": 0, "deaths": 0, "falls": 0}
var history: Array[Dictionary] = []

var _clock := 0.0
var _crowd: Array = []
var _story_moves := []
var _forms_known := {}
var _styles := {}
var _moved := {}
var _wind_seconds := 0.0
var _hit_at := {}
var _barks := {}
var _said := {}
var _tick := 0
var _stop := 0.0
var _slow := 0.0
var _streak
var _sprint := false
var _over := false
static var _taught := {}


## One person in the fight: the actor that is moved and the figure that acts. place/bears.gd speaks to it as if it were a reacting Body.
class Fighter extends CharacterBody3D:
	enum {FIGHTS, DOWN, LEAVES, SITS}
	var host
	var role := ""
	var side := 0
	var wind := 100.0
	var full := 100.0
	## How often they still have to be put down. Somebody with more than one gets up with new wind.
	var rounds := 1
	var bears := Bears.new()
	var figure: Wardrobe.Figure
	var player: AnimationPlayer
	var body            # reacting/body.gd, where Jolt and its clips are there
	var state := FIGHTS
	var beaten := false
	var stance := "fists"
	var busy_until := -INF
	var attacks := 0
	var next_blow := {}
	var goal := Vector3.INF
	var seat := -1
	var drops := false
	var _pace := 0.0
	var _twist := 0.0
	var _since := 0.0

	func act(clip: String) -> float:
		if state != FIGHTS or not player.has_animation("fight/" + clip): return 0.0
		_play("fight/" + clip, 0.05)
		var long := player.get_animation("fight/" + clip).length
		busy_until = host.now() + long
		return long

	func pose(clip: String) -> void:
		stance = clip
		if state == FIGHTS and host.now() >= busy_until: _play("fight/" + clip, 0.12, true)

	func look_at_point(at: Vector3) -> void:
		var way := (at - global_position) * FLAT
		if way.length_squared() > 1e-4: face(way)

	# The actor turns at once, because the fight asks where it looks. The figure follows in a few frames.
	func face(way: Vector3) -> void:
		var to := atan2(way.x, way.z)
		_twist = wrapf(_twist + rotation.y - to, -PI, PI)
		rotation.y = to

	func heading() -> Vector3:
		return (global_basis.z * FLAT).normalized()

	# --- what place/bears.gd calls. A standing blow is answered by its paired clip, so neither pain nor a fall may start anything physical here.
	func mass() -> float: return body.mass() if body else 70.0
	func pain(_part: String, _much: float) -> void: pass
	func fall(_impulse := Vector3.ZERO, _part := "Hips") -> void: drops = true

	## Off their feet, once. fighting/ has ended any travel by now.
	func drop(impulse: Vector3) -> void:
		if state != FIGHTS: return
		drops = false
		state = DOWN
		_since = 0.0
		host.tally.falls += 1
		_twist = 0.0
		if figure: figure.rotation.y = 0.0
		if body:
			body.ragdoll.simulator.influence = 1.0
			body.fall(impulse)
		else: _play("fight/sit_down", 0.08)

	func up() -> void:
		if beaten:
			state = LEAVES
			_since = 0.0
		else:
			state = FIGHTS
			busy_until = host.now() + 0.3

	func moved(speed: float) -> void: _pace = speed

	func tick(dt: float) -> void:
		_since += dt
		# On their feet the clips have them again. A body left physical would catch on kerbs, and have no layer to be hit on.
		if body and state != DOWN and body.ragdoll.is_puppet(): body._rest(dt)
		match state:
			DOWN:
				if body: body.go(Vector3.ZERO, dt)
				elif _since > 1.6: up()
			LEAVES: _leave(dt)
			FIGHTS: if host.now() >= busy_until: _stand()
		_pace = 0.0

	func _stand() -> void:
		if _pace < 0.25: _play("fight/" + stance, 0.14, true)
		elif _pace < 3.4 or not player.has_animation("Run"):
			_play("fight/shuffle", 0.12, true)
			player.speed_scale = clampf(_pace / 1.7, 0.7, 2.4)
		else:
			_play("Run", 0.14, true)
			player.speed_scale = clampf(_pace / 3.1, 0.6, 1.8)

	func _leave(dt: float) -> void:
		var to: Transform3D = host.seat_for(self)
		var way := (to.origin - global_position) * FLAT
		# Whoever cannot get there sits down where they are.
		if way.length() < 0.12 or _since > 9.0:
			var there := way.length() < 0.6
			if there: global_transform = Transform3D(to.basis.orthonormalized(), to.origin)
			_play("fight/kerb_sit" if there else "fight/floor_sit", 0.5)
			state = SITS
			return
		face(way)
		host.walk(self, way.normalized() * minf(1.6, way.length() / dt), dt)
		_play("Walk" if player.has_animation("Walk") else "fight/shuffle", 0.25, true)

	func _play(clip: String, blend: float, keep := false) -> void:
		if keep and player.current_animation == clip: return
		player.speed_scale = 1.0
		var again := player.current_animation == clip
		player.play(clip, blend)
		if again: player.seek(0.0)

	func _process(dt: float) -> void:
		if state in [DOWN, SITS] or not figure: return
		_twist *= exp(-18.0 * dt)
		figure.rotation.y = _twist


# --- making ready

static func ready_to_fight() -> bool:
	return ResourceLoader.exists(FIGHTING + "freeflow.gd")


## False, with a warning, as long as Atum World's fighting/ is not in the tree.
func begin(for_loc, for_hud) -> bool:
	loc = for_loc
	hud = for_hud
	if not ready_to_fight():
		push_warning("Atum World's fighting/ is not here yet. See docs/PLAYABLE_ARENA.md.")
		return false
	fight = load(FIGHTING + "freeflow.gd").new(self)
	turns = load(FIGHTING + "turns.gd").new()
	eye = load(FIGHTING + "eye.gd").new()
	_streak = load(FIGHTING + "streak.gd").new()
	add_child(_streak)
	if not wardrobe: wardrobe = Wardrobe.new()
	_story_moves = JSON.parse_string(FileAccess.get_file_as_string("res://story/moves.json"))
	_barks = JSON.parse_string(FileAccess.get_file_as_string("res://story/barks.json"))
	# Which discipline a blow belongs to is the name of the book it stands in.
	for file in DirAccess.get_files_at(FIGHTING + "forms"):
		if file.get_extension() != "json": continue
		for id in JSON.parse_string(FileAccess.get_file_as_string(FIGHTING + "forms/" + file)).hits: _styles[id] = file.get_basename()
	return true


## The story ids of what the player knows. With no list, everything of those disciplines.
func teach(ids: Array, disciplines := []) -> void:
	learned.clear()
	_forms_known.clear()
	for id in BASICS: _forms_known[id] = true
	for row in _story_moves:
		if row.id not in ids and row.discipline not in disciplines: continue
		learned[row.id] = true
		_forms_known[row.move] = true


## Puts somebody of data/novino/cast.json on the ground. Side 0 is the player's. Null if the cast does not know them.
func enter(id: String, at: Vector3, yaw: float, side := 0, more := {}) -> Fighter:
	var who := Fighter.new()
	who.host = self
	who.role = id
	who.side = side
	who.full = more.get("wind", PLAYER_WIND)
	who.wind = who.full
	who.rounds = more.get("rounds", 1)
	who.figure = wardrobe.dress(id, more.get("config", {}), int(more.get("nth", 0)))
	if not who.figure:
		who.free()
		return null
	who.collision_layer = PEOPLE
	who.collision_mask = SCENERY | EDGE
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.26
	shape.shape.height = 1.74
	shape.position.y = 0.87
	who.add_child(shape)
	who.add_child(who.figure)
	who.name = "%s%d" % [id.to_pascal_case(), get_child_count()]
	add_child(who)
	who.global_position = at
	who.rotation.y = yaw
	_animate(who)
	who.bears.surrendered.connect(_surrendered.bind(who))
	if side == 0 and not player: player = who
	else:
		rivals.append(who)
		_crowd.append(fight.record(who))
		fight.record(who).reload = 0.6 + 0.35 * rivals.size()
	who.pose("fists")
	return who


func _animate(who: Fighter) -> void:
	var rig := who.figure.skeleton
	var clips: AnimationLibrary = load(CLIPS) if ResourceLoader.exists(CLIPS) else null
	# The ragdoll was tuned on Jolt. Godot's own physics throws it off the floor.
	if clips and ResourceLoader.exists(BODY) and ProjectSettings.get_setting("physics/3d/physics_engine", "") == "Jolt Physics":
		who.body = load(BODY).new(who, rig, clips)
		who.body.bears = who.bears
		who.body.lie_for = 1.0
		who.body.stood_up.connect(who.up)
		who.body.died.connect(func(): tally.deaths += 1)
		who.add_child(who.body)
		who.player = who.body.player
	else:
		who.player = AnimationPlayer.new()
		who.add_child(who.player)
		who.player.root_node = who.player.get_path_to(rig.get_parent())
	# Taught once for each kind of skeleton.
	var root := rig.get_parent()
	var key := "%s %s %d" % [who.figure.source, rig.name, hash(range(rig.get_bone_count()).map(func(i): return rig.get_bone_rest(i)))]
	if not _taught.has(key):
		var Motions = load(FIGHTING + "motions.gd")
		var library := AnimationLibrary.new()
		var own := {"moves": _own_moves(), "hits": {}, "contact": {}, "mirrored": false}
		var hands := palms(rig, Motions.humanoid(), root)
		if not Motions.teach(library, rig, hands, Motions.humanoid(), fight.book, root) or not Motions.teach(library, rig, hands, Motions.humanoid(), own, root):
			push_error("This skeleton cannot be taught to fight: " + who.role)
		_taught[key] = library
	who.player.add_animation_library("fight", _taught[key])


## Where each palm looks at rest, for Motions.teach. Its own guess is the back of the hand, and fists then close the wrong way. This one follows from which
## hand it is, so it stays right when the guess is mended. docs/PLAYABLE_ARENA.md has the measurements.
static func palms(rig: Skeleton3D, names: Dictionary, root: Node3D) -> Dictionary:
	var model := rig.transform
	var node := rig.get_parent()
	while rig != root and node != root:
		model = node.transform * model
		node = node.get_parent()
	var out := {}
	for s in ["L", "R"]:
		var at := []
		for bone in ["Hand", "Finger1", "Finger2", "Finger4"]:
			var i := rig.find_bone(names.get(s + " " + bone, ""))
			if i < 0: break
			at.append(model * rig.get_bone_global_rest(i).origin)
		if at.size() < 4: continue
		var palm: Vector3 = (at[3] - at[1]).cross(at[2] - at[0]) * (1.0 if s == "L" else -1.0)
		if palm.length_squared() > 1e-10: out[s] = {"palm": palm.normalized()}
	return out


static func _own_moves() -> Dictionary:
	var out := OWN_MOVES.duplicate(true)
	for move in out.values():
		for i in range(2, move.size()):
			var pose: Dictionary = move[i][1]
			for key in pose: if pose[key] is Array: pose[key] = Vector3(pose[key][0], pose[key][1], pose[key][2])
	return out


## Everybody goes, and the clock runs as it should again.
func _exit_tree() -> void:
	Engine.time_scale = 1.0


# --- one tick

func step(dt: float, pressed := {}, held := {}) -> void:
	if not fight or not player: return
	_clock += dt
	_tick += 1
	_moved.clear()
	_sprint = held.get("sprint", false)
	if _over or player.beaten:
		pressed = {}
		held = {}
		wish = Vector3.ZERO
	if player.state == Fighter.FIGHTS: fight.tick(dt, pressed, held)
	if player.state == Fighter.FIGHTS and not _over and not _moved.has(player) and now() >= player.busy_until - 0.12 and wish.length() > 0.1:
		walk(player, wish * (SPRINT if _sprint else JOG), dt)
		player.face(wish)
	if ai and not _over: _think(dt)
	for who: Fighter in [player] + rivals: who.tick(dt)
	if fight.flow != hud._flow: hud.set_flow(fight.flow)


## Everybody who still fights on the other side.
func standing() -> Array[Fighter]:
	return rivals.filter(func(g): return not g.beaten)


## Stops the fight where it is, for a card.
func finish() -> void:
	_over = true
	_calm()


func walk(who: Fighter, velocity: Vector3, dt: float) -> void:
	move_fighter(who, velocity, dt)
	who.moved(velocity.length())


# Four or sixteen of them share one turn. One leads, the others leave him a lane.
func _think(dt: float) -> void:
	var crowd := _crowd.filter(func(r): return eligible(r.actor))
	if crowd.is_empty() or player.beaten: return
	var centre := player.global_position
	var lead = turns.active if turns.active != null else turns.choose(crowd, centre, self)
	for i in crowd.size():
		var who: Fighter = crowd[i].actor
		if crowd[i].busy or crowd[i].staggered > 0.0 or now() < who.busy_until or _moved.has(who): continue
		if (_tick + i) % 6 == 0 or not who.goal.is_finite(): who.goal = turns.lane(crowd[i], crowd, centre, lead, self)
		who.look_at_point(centre)
		if is_same(turns.active, crowd[i]): continue
		var way := (who.goal - who.global_position) * FLAT
		if way.length() > 0.12: walk(who, way.normalized() * minf(STALK * (1.35 if is_same(lead, crowd[i]) or way.length() > 3.0 else 1.0), way.length() / dt), dt)
	if turns.active == null and lead != null and player.state == Fighter.FIGHTS: _throw(crowd, centre)
	_strike(crowd, centre)


func _throw(crowd: Array, centre: Vector3) -> void:
	var one = turns.begin(crowd, centre, self)
	if one == null: return
	var who: Fighter = one.actor
	var can: Dictionary = REPERTOIRE.get(who.role, REPERTOIRE.varsity_jock)
	turns.due = now() + can.windup      # who it is, and so how fast, is known only now
	who.attacks += 1
	var red: bool = who.attacks % int(can.red_every) == 0
	var from: Array = can.red if red else can.blows
	who.next_blow = {"clip": from[who.attacks % from.size()], "red": red, "played": false}
	_wind_seconds = can.windup
	fight.warn(who, who.next_blow.clip, can.windup, red)


func _strike(crowd: Array, centre: Vector3) -> void:
	if turns.active != null:
		var who: Fighter = turns.active.actor
		if who.next_blow and not who.next_blow.played and now() >= turns.due - fight.book.contact.get(who.next_blow.clip, 0.2):
			who.next_blow.played = true
			who.act(who.next_blow.clip)
	var one = turns.advance(crowd, centre, self)
	if turns.active == null: _calm()
	if one == null: return
	var who: Fighter = one.actor
	var can: Dictionary = REPERTOIRE.get(who.role, REPERTOIRE.varsity_jock)
	one.reload = can.rest
	var red: bool = who.next_blow.get("red", false)
	var share: float = fight.takes(who, red)
	if share > 0.0: _hurt(who, can.harm * (1.6 if red else 1.0) * share, share < 1.0)


func _hurt(by: Fighter, harm: float, blocked: bool) -> void:
	player.wind = maxf(0.0, player.wind - harm)
	var at := player.global_position + Vector3.UP * 1.4
	eye.jolt(0.25 if blocked else 0.9)
	cue("guard" if blocked else "light", at)
	if not blocked: player.act(fight.book.hits[by.next_blow.clip].receive)
	if player.wind > 0.0 or player.beaten: return
	# The player is as mortal as the rest: they sit down.
	var way := (player.global_position - by.global_position) * FLAT
	player.bears.felt(player, Blow.of(at, way, Bears.SURRENDER_J, 20.0, "blunt", {"by": by, "on": player}), "Chest")
	player.drop(way.normalized() * 60.0)


# --- the contract: people

func me() -> Node3D: return player
func figure(who): return who
func now() -> float: return _clock
func hostile(who) -> bool: return who is Fighter and who.side != player.side
func eligible(who) -> bool: return is_instance_valid(who) and who is Fighter and not who.beaten and who.state == Fighter.FIGHTS
func facing(who) -> Vector3: return who.heading()
func steer() -> Vector3: return wish


func around(at: Vector3, r: float) -> Array:
	var out := []
	for who: Fighter in [player] + rivals:
		if eligible(who) and who.global_position.distance_squared_to(at) <= r * r: out.append(who)
	return out


## `id` is what a rule of a form asks for: a blow, or a technique under its name in story/moves.json. Either way the lesson decides.
func knows(id: String) -> bool:
	return _forms_known.has(id) or learned.has(id)


func setting(key: String) -> Variant:
	return settings.get(key, 1.0)


# --- the contract: the ground

func ray(from: Vector3, to: Vector3, mask := SCENERY) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask))


func clear(at: Vector3, r: float) -> bool:
	if bounds.has_area() and not bounds.grow(-r).has_point(Vector2(at.x, at.z)): return false
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = r
	query.shape = ball
	query.transform.origin = at + Vector3.UP * (r + 0.12)
	query.collision_mask = SCENERY | EDGE
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Along the walls and onto the floor, at once, so that whoever asks next sees the place that was reached.
func move_fighter(who: Node3D, velocity: Vector3, dt: float) -> void:
	_moved[who] = true
	var way := velocity * FLAT * dt
	who.global_position.y += 0.03     # soles that touch the floor would catch on it
	for i in 3:
		var hit: KinematicCollision3D = who.move_and_collide(way)
		if not hit: break
		way = hit.get_remainder().slide((hit.get_normal() * FLAT).normalized()) * FLAT
	var at := who.global_position
	var floor_ := ray(at + Vector3.UP * 0.6, at + Vector3.DOWN * 1.2)
	who.global_position.y = floor_.position.y if floor_ else at.y - 0.03


# --- the contract: what a blow does

func landed(blow: Dictionary, form: String, on: Node3D) -> void:
	var who := on as Fighter
	if not who or who.beaten: return
	tally.blows += 1
	history.append({"form": form, "on": who, "by": blow.by, "at": now(), "kind": blow.kind, "energy": blow.energy})
	who.wind -= blow.energy
	if _styles.has(form): hud.set_style(_styles[form])
	# One's own wind-up is lost to anything heavier than a jab.
	if turns.active != null and is_same(turns.active.actor, who) and blow.energy >= Bears.STAGGER_J: _parried()
	_judge(who, blow)
	var hit: Dictionary = fight.book.hits.get(form, {})
	# Who is sent flying lands first, and `knocked` follows on a Finisher.
	if who.drops and not hit.has("sends") and not blow.get("finish", false): who.drop(blow.way * blow.push)


# bears.gd has the last word. Out of wind is worth a blow that nobody stays standing after.
func _judge(who: Fighter, blow: Dictionary) -> void:
	var felt := blow
	if who.wind <= 0.0 and who.rounds > 1:
		who.rounds -= 1
		who.wind = who.full
		felt = blow.merged({"energy": Bears.FALL_J}, true)
	elif who.wind <= 0.0: felt = blow.merged({"energy": maxf(blow.energy, Bears.SURRENDER_J)}, true)
	who.bears.felt(who, felt, "Chest" if felt.at.y - who.global_position.y > 1.0 else "Hips")


func knocked(on: Node3D, impulse: Vector3, last: bool) -> void:
	var who := on as Fighter
	if not who: return
	if _hit_at.get("tick", -1) == _tick and _hit_at.at.distance_to(who.global_position) < 0.1: who.wind -= WALL_J
	if last: who.wind = 0.0
	if not who.beaten: _judge(who, Blow.of(who.global_position + Vector3.UP * 1.2, impulse if impulse else -who.heading(), Bears.FALL_J, 0.0, "blunt", {"by": player, "on": who}))
	who.drop(impulse)


func _surrendered(who: Fighter) -> void:
	if who.beaten: return
	who.beaten = true
	who.wind = 0.0
	if who == player:
		_calm()
		player_down.emit()
		return
	tally.surrenders += 1
	if turns.active != null and is_same(turns.active.actor, who): _parried()
	if who.role == "chu_tam": say("chu_tam_sparring", _styles.get(fight.form, "boxing"), "chu_tam")
	else: say("combat_barks", "rival_knockout", who.role)
	beaten.emit(who)


## The next line of a group of story/barks.json, in turn, so that nobody says the same twice running.
func say(group: String, kind: String, who := "") -> Dictionary:
	var lines: Array = _barks.get(group, {}).get(kind, [])
	if lines.is_empty(): return {}
	var n: int = _said.get(kind, 0)
	_said[kind] = n + 1
	var line: Dictionary = lines[n % lines.size()].merged({"who": who})
	hud.bark(line)
	return line


func seat_for(who: Fighter) -> Transform3D:
	if who.seat < 0:
		var taken := rivals.map(func(g): return g.seat)
		var best := INF
		for i in seats.size():
			var far := seats[i].origin.distance_squared_to(who.global_position)
			if i in taken or far >= best: continue
			best = far
			who.seat = i
	return seats[who.seat] if who.seat >= 0 else who.global_transform


# --- the contract: what is seen and heard

func noise(at: Vector3, loud: float) -> void: noise_made.emit(at, loud)


func cue(id: String, at := Vector3.INF) -> void:
	if id == "impact": _hit_at = {"tick": _tick, "at": at}
	if not voices: return
	var heavy: bool = fight.book.hits.has(id) and fight.book.hits[id].feel[1] >= 1.4
	var row: Array = HEARD.get(id, HEARD.heavy if heavy else HEARD.light)
	var sounds = voices.play(row[0], row[1], at if at.is_finite() else null)
	if sounds: sounds.pitch_scale *= row[2]


func kick(at: Vector3, impulse: Vector3, force: float, last: bool) -> void:
	eye.contact(at, impulse, force, last, camera.global_basis if camera else Basis.IDENTITY)


## Hit stop, and slow motion on a Finisher. Both follow the one slider and are timed by a real clock.
func pulse(weight: float, last: bool) -> void:
	var much: float = setting("slow_motion")
	_stop = (0.02 + 0.028 * weight) * much
	_slow = 0.5 * much if last else 0.0


func prompt(kind: String, _who) -> void:
	match kind:
		"counter": hud.show_counter(_wind_seconds)
		"red": hud.show_dodge(_wind_seconds)
		"deflected": _parried()
		"riposte": _calm()


func _parried() -> void:
	if turns.active != null:
		turns.active.reload = 1.2
		turns.active.actor.next_blow = {}
	turns.deflected(now())
	_calm()


func _calm() -> void:
	hud.hide_counter()
	hud.hide_dodge()


## What the camera adds this frame: `turn` in radians, `zoom` in degrees off the lens and `shock` for shock.gdshader.
func feel(real: float) -> Dictionary:
	return eye.tick(real, setting("camera_shake"), setting("shockwave") > 0.0)


func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.01)
	if _stop > 0.0:
		_stop -= real
		Engine.time_scale = 0.06
	elif _slow > 0.0:
		_slow -= real
		Engine.time_scale = 0.32
	elif Engine.time_scale != 1.0: Engine.time_scale = 1.0
	_trail(dt)


# Light off the hand or foot that strikes, from just before it lands until just after.
func _trail(dt: float) -> void:
	if not _streak or not player or not fight.book.hits.has(fight.form): return
	if player.player.current_animation == "fight/" + fight.form and absf(player.player.current_animation_position - fight.book.contact[fight.form]) < 0.09:
		var limb: String = fight.book.hits[fight.form].feel[2]
		var side := "Left" if limb.begins_with("L") else "Right"
		var bones: Array = [side + "LowerLeg", side + "Foot"] if limb.ends_with("Foot") or limb.ends_with("Calf") else [side + "LowerArm", side + "Hand"]
		var rig := player.figure.skeleton
		var ends := bones.map(func(b): return rig.global_transform * rig.get_bone_global_pose(rig.find_bone(b)).origin)
		_streak.add(ends[0].lerp(ends[1], 0.6), ends[0].lerp(ends[1], 1.15))
	_streak.tick(dt, Color(hud.STYLES[hud._style], 0.5))
