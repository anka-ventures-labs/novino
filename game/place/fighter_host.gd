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
const Forms := preload("res://place/forms.gd")
const Prop := preload("res://place/prop.gd")
const Footwork := preload("res://place/footwork.gd")
const FIGHTING := "res://addons/anka_world/fighting/"
const BODY := "res://addons/anka_world/reacting/body.gd"
const CLIPS := "res://assets/walkers/rocketbox/clips.res"
const FLAT := Vector3(1, 0, 1)
## Physics layers: scenery that also stops a look, people, and the edge of the ground, which only stops feet.
const SCENERY := 1
const PEOPLE := 2
const EDGE := 8
const THICK := 6.0        # metres of the edge, outwards: physics pushes whoever is flung past the middle of a thin wall out on its far side

# Gameplay estimates, all of them.
const PLAYER_WIND := 100.0
const JOG := 3.0
const SPRINT := 4.6
const STALK := 1.9
const WALL_J := 34.0
## Techniques of fighting/ that no lesson in story/moves.json teaches. Everybody who boxes has them.
const BASICS := ["kick", "shoulder", "catch_knee", "wrist_palm", "flying"]
## What each kind of rival throws. Red ones cannot be blocked. `armed` counts instead while there is something in the hand, and `ways` are for somebody who
## fights another way each time they get up.
const REPERTOIRE := {
	"varsity_jock": {"blows": ["jab", "cross", "smash"], "red": ["shoulder"], "red_every": 5, "harm": 8.0, "windup": 0.66, "rest": 1.5},
	"haiau_rider": {"blows": ["cross", "hook", "kick"], "red": ["drive"], "red_every": 5, "harm": 7.0, "windup": 0.62, "rest": 1.7,
		"armed": {"blows": ["bat_swing_r", "bat_swing_l"], "red": ["bat_heavy"], "red_every": 4, "harm": 8.0, "windup": 0.74, "rest": 1.9}},
	"bql_guard": {"blows": ["jab", "smash"], "red": ["shoulder"], "red_every": 3, "harm": 6.0, "windup": 0.70, "rest": 1.6},
	"chu_tam": {"ways": [
		{"style": "boxing", "blows": ["jab", "cross", "hook", "rising"], "red": ["smash"], "red_every": 4, "harm": 7.0, "windup": 0.56, "rest": 0.8},
		{"style": "muay_thai", "blows": ["jab", "kick", "cross", "elbow"], "red": ["sweep_low"], "red_every": 4, "harm": 7.0, "windup": 0.56, "rest": 0.8},
		{"style": "wing_chun", "blows": ["wc_chain_l", "wc_chain_r", "cross", "wc_elbow_in"], "red": ["wc_stop_kick"], "red_every": 4, "harm": 7.0, "windup": 0.54, "rest": 0.7}]}}
## A thrown brick: seconds until it leaves the hand, metres a second, how far anybody aims, and how near the middle of a trunk it passes to hit.
const THROWN := {"after": 0.30, "speed": 9.0, "far": 14.0, "wide": 0.24}
const GUARDS := {"boxing": "fists", "muay_thai": "fists", "wing_chun": "wc_guard"}
# Poses of the same kind as fighting/forms, for what a fight itself does not need.
const OWN_MOVES := {
	"pick_up": [0.56, false, [0.0, {}], [0.2, {"hip": [-0.04, -0.42, 0.02], "lean": 0.85, "turn": -0.2, "R": [-0.2, 0.3, 0.42], "L": [0.26, 0.72, 0.26], "fist": 0.3, "nod": 0.2}],
		[0.3, {"hip": [-0.04, -0.4, 0.02], "lean": 0.8, "turn": -0.25, "R": [-0.2, 0.36, 0.4], "L": [0.26, 0.76, 0.26], "fist": 1.0, "nod": 0.1}], [0.56, {}]],
	# Back behind the shoulder, over it, and let go before the face at THROWN seconds.
	"throw": [0.66, false, [0.0, {}], [0.2, {"hip": [0, -0.09, -0.06], "turn": -0.75, "lean": -0.08, "twist": -0.1, "R": [-0.42, 1.5, -0.12], "re": [-1, -0.2, -0.5], "L": [0.16, 1.36, 0.4], "fist": 0.9}],
		[0.32, {"hip": [0, -0.1, 0.1], "turn": 0.1, "lean": 0.14, "twist": 0.2, "R": [-0.2, 1.52, 0.52], "re": [-1, -0.3, 0], "L": [0.22, 1.2, 0.2], "fist": 0.4}],
		[0.42, {"hip": [0, -0.11, 0.12], "turn": 0.35, "lean": 0.24, "twist": 0.25, "R": [-0.02, 1.16, 0.52], "re": [-1, -0.6, 0], "L": [0.24, 1.14, 0.12], "fist": 0.3}], [0.66, {}]],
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
# Steps from side to side, once for each guard: the arms stay as they are.
const SHUFFLE := [[0.0, {}], [0.115, {"lf": [0.13, 0.15, 0.31], "hip": [0, -0.11, 0.01]}], [0.23, {"hip": [0, -0.08, 0.02]}],
	[0.345, {"rf": [-0.19, 0.15, -0.19], "hip": [0, -0.11, 0.01]}], [0.46, {}]]
# There is no recording of a blow in the public bank. These are stand-ins that nobody has judged by ear. What is in a hand has its own, see place/prop.gd.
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
## What the player fights with: boxing, muay_thai or wing_chun. set_style() changes it at any moment.
var style := "boxing"
var forms: Forms
## Bats and brooms on the ground, for whoever comes by.
var loose: Array[RigidBody3D] = []
## What flies: {body, from, by}. It still lies in `loose`, for afterwards it is on the ground like the rest.
var flying := []
var _tossing := {}
## Rivals think and throw. False for a drill in which they only stand.
var ai := true
## World direction the player wants to go, up to a length of 1.
var wish := Vector3.ZERO
## How much harder than others the player hits with what they hold.
var impact := 1.0
var tally := {"blows": 0, "surrenders": 0, "deaths": 0, "falls": 0}
var history: Array[Dictionary] = []

var _clock := 0.0
var _crowd: Array = []
var _story_moves := []
var _forms_known := {}
## Every clip that can be played, as it was written.
var moves := {}
var _moves := {}
var _ready_made := []       # who waits unseen for their wave
var _taking := {}
var _spark := MeshInstance3D.new()
var _spark_age := INF
var _spark_size := 0.0
var _moved := {}
var _wind_seconds := 0.0
var _hit_at := {}
var _barks := {}
var _said := {}
var _tick := 0
var _stop := 0.0
var _slow := 0.0
var _still := false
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
	var lives := 1
	var bears := Bears.new()
	var figure: Wardrobe.Figure
	var player: AnimationPlayer
	var body            # reacting/body.gd, where Jolt and its clips are there
	var state := FIGHTS
	var beaten := false
	var stance := "fists"
	## The clip that they stand in, and the one that they block with.
	var guard := "fists"
	var shell := "block"
	## What they hold, a Prop, or null.
	var prop: Node3D
	## The last blow sends them back and leaves them standing.
	var stays := false
	var _aim := Vector3.UP
	var _string := -1       # how many blows of a string they have taken
	var _struck := -INF
	var busy_until := -INF
	var attacks := 0
	var next_blow := {}
	var goal := Vector3.INF
	var seat := -1
	var drops := false
	var _pace := 0.0
	var _twist := 0.0
	var _tries := 5.0         # seconds on the ground after which they no longer wait to lie still
	var _since := 0.0
	## Feet and wrists, after every clip.
	var footwork: Footwork

	func act(clip: String) -> float:
		if state != FIGHTS or not player.has_animation("fight/" + clip): return 0.0
		if host.forms.steps.has(clip): return _next_step(clip, host.forms.steps[clip])
		_play("fight/" + clip, 0.05)
		var long := player.get_animation("fight/" + clip).length
		busy_until = host.now() + long
		return long

	# One clip answers all blows of a string. The next blow finds it where it should be and only lets it run on.
	func _next_step(clip: String, begins: Array) -> float:
		var now: float = host.now()
		_string = mini(_string + 1, begins.size() - 1) if now - _struck < 0.6 and player.current_animation == "fight/" + clip else 0
		_struck = now
		var at: float = begins[_string]
		if player.current_animation != "fight/" + clip or absf(player.current_animation_position - at) > 0.05:
			_play("fight/" + clip, 0.05)
			player.seek(at)
		var last := _string == begins.size() - 1
		var long: float = player.get_animation("fight/" + clip).length - at if last else begins[_string + 1] - at + 0.13
		busy_until = now + long
		return long

	## fighting/ knows two poses. Which clips those are follows from the style and from what is held.
	func pose(clip: String) -> void:
		clip = {"fists": guard, "block": shell}.get(clip, clip)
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
		_tries = 5.0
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

	# Propped against a kerb a body twitches, which reacting/body.gd takes for falling, or it has no room to stand. Nobody may lie there for good.
	func _struggle() -> void:
		_tries = _since + 1.0
		if body.rise(): return
		var middle: Vector2 = host.bounds.get_center()
		var to: Vector3 = Vector3(middle.x, 0, middle.y) if host.bounds.has_area() else host.player.global_position
		body.fall(((to - body.ragdoll.bones.Hips.global_position) * FLAT).normalized() * 90.0 + Vector3.UP * 60.0)

	func moved(speed: float) -> void: _pace = speed

	func tick(dt: float) -> void:
		_since += dt
		# On their feet the clips have them again. A body left physical would catch on kerbs, and have no layer to be hit on.
		if body and state != DOWN and body.ragdoll.is_puppet(): body._rest(dt)
		match state:
			DOWN:
				if body:
					body.go(Vector3.ZERO, dt)
					if _since > _tries and body.state == body.LIES: _struggle()
				elif _since > 1.6: up()
			LEAVES: _leave(dt)
			# Whoever is flying keeps the last picture of it.
			FIGHTS: if host.now() >= busy_until and (self == host.player or not host.fight.record(self).busy): _stand()
		_pace = 0.0
		if footwork: footwork.went(dt)

	func _stand() -> void:
		if _pace < 0.25: _play("fight/" + stance, 0.14, true)
		elif _pace < 2.8 or not player.has_animation("Run"):
			_play("fight/" + guard + "_walk", 0.12, true)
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
		_play("Walk" if player.has_animation("Walk") else "fight/fists_walk", 0.25, true)

	func _play(clip: String, blend: float, keep := false) -> void:
		if keep and player.current_animation == clip: return
		player.speed_scale = 1.0
		var again := player.current_animation == clip
		# A clip may ask to be blended into faster than the rest: a short still beat would be lost in it.
		player.play(clip, player.get_animation(clip).get_meta("blend_s", blend))
		if again: player.seek(0.0)

	## Takes something in the right hand, or null for nothing.
	func hold(what: Node3D) -> void:
		if prop and prop != what:
			prop.queue_free()
			prop = null
		prop = what
		if what:
			if not what.get_parent(): figure.add_child(what)
			var rig := figure.skeleton
			if not rig.skeleton_updated.is_connected(_carry): rig.skeleton_updated.connect(_carry)
			_aim = Vector3(-0.2, 1, -0.2).normalized()
		var how: Dictionary = host.forms.props.get(what.kind, {}) if what else {}
		guard = how.get("guard", GUARDS[host.style_of(self)])
		shell = how.get("block", "block")
		pose("fists")

	# The thing goes where the drawn hand is, and points as the clip says. Where a clip says nothing it lies across the knuckles.
	func _carry() -> void:
		if not prop or not is_instance_valid(prop): return
		var rig := figure.skeleton
		if not has_meta("fist"): set_meta("fist", Forms.fist(rig, "Right"))
		var fist: Dictionary = get_meta("fist")
		var hand := figure.global_transform.affine_inverse() * rig.global_transform * rig.get_bone_global_pose(rig.find_bone("RightHand"))
		var clip := String(player.current_animation).trim_prefix("fight/")
		var want: Vector3 = Forms.tip(host.moves[clip], player.current_animation_position) if state == FIGHTS and host.moves.has(clip) else Vector3.ZERO
		var says := want != Vector3.ZERO
		if not says: want = (hand.basis * fist.along).normalized()
		# A new clip takes over in the time it is blended in.
		var soon := says and player.current_animation_position > 0.06
		_aim = want if soon else _aim.slerp(want, 0.35).normalized() if _aim.dot(want) > -0.99 else want
		var points := _aim.rotated(Vector3.RIGHT, footwork.leaned) if says and footwork else _aim
		var side := points.cross(Vector3.FORWARD if absf(points.z) < 0.9 else Vector3.RIGHT).normalized()
		prop.transform = Transform3D(Basis(side, points, side.cross(points)), hand * fist.middle)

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
	forms = Forms.new()
	fight = load(FIGHTING + "freeflow.gd").new(self, forms.book)
	turns = load(FIGHTING + "turns.gd").new()
	eye = load(FIGHTING + "eye.gd").new()
	_streak = load(FIGHTING + "streak.gd").new()
	add_child(_streak)
	if not wardrobe: wardrobe = Wardrobe.new()
	_story_moves = JSON.parse_string(FileAccess.get_file_as_string("res://story/moves.json"))
	_barks = JSON.parse_string(FileAccess.get_file_as_string("res://story/barks.json"))
	_moves = _own_moves(forms)
	moves = forms.book.moves.merged(_moves)
	_build_spark()
	return true


## Another style, at once and in the middle of anything. A blow already on its way still lands.
func set_style(id: String) -> void:
	if id not in Forms.STYLES: return
	style = id
	hud.set_style(id)
	_use()


func style_of(who: Fighter) -> String:
	return style if who == player else _ways(who).get("style", "boxing")


# The keys mean what the hand holds, and with nothing in it what the style says.
func _use() -> void:
	fight.book.rules = forms.rules.get(player.prop.kind if player and player.prop else style, forms.rules[style])
	if player: player.hold(player.prop)


# What a rival does now.
func _ways(who: Fighter) -> Dictionary:
	var can: Dictionary = REPERTOIRE.get(who.role, REPERTOIRE.varsity_jock)
	if can.has("ways"): return can.ways[clampi(who.lives - who.rounds, 0, can.ways.size() - 1)]
	return can.armed if who.prop and can.has("armed") else can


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
	var who: Fighter
	for one in _ready_made: if one.role == id and one.get_meta("more") == more: who = one
	if who:
		_ready_made.erase(who)
		who.process_mode = PROCESS_MODE_INHERIT
		who.visible = true
	else: who = _made(id, side, more)
	if not who: return null
	who.global_position = at
	who.rotation.y = yaw
	if side == 0 and not player: player = who
	else:
		rivals.append(who)
		_crowd.append(fight.record(who))
		fight.record(who).reload = 0.6 + 0.35 * rivals.size()
	who.hold(Prop.make(more.prop) if more.has("prop") else null)
	# Whoever only teaches is not cross.
	who.figure.mood("angry", 0.0, 0.2 if id == "chu_tam" else 0.6)
	return who


## Makes somebody ready who comes later. It costs a frame or two each, and enter() with the same words then costs next to nothing.
func prepare(id: String, side := 0, more := {}) -> void:
	var who := _made(id, side, more)
	if not who: return
	who.set_meta("more", more)
	who.global_position = Vector3(3.0 * _ready_made.size(), -60, 0)
	who.visible = false
	who.process_mode = PROCESS_MODE_DISABLED
	_ready_made.append(who)


func _made(id: String, side: int, more: Dictionary) -> Fighter:
	var who := Fighter.new()
	who.host = self
	who.role = id
	who.side = side
	who.full = more.get("wind", PLAYER_WIND)
	who.wind = who.full
	who.rounds = more.get("rounds", 1)
	who.lives = who.rounds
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
	_animate(who)
	who.bears.surrendered.connect(_surrendered.bind(who))
	return who


func _animate(who: Fighter) -> void:
	var rig := who.figure.skeleton
	var clips: AnimationLibrary = load(CLIPS) if ResourceLoader.exists(CLIPS) else null
	# The ragdoll was tuned on Jolt. Godot's own physics throws it off the floor.
	if clips and ResourceLoader.exists(BODY) and ProjectSettings.get_setting("physics/3d/physics_engine", "") == "Jolt Physics":
		who.body = load(BODY).new(who, rig, clips)
		who.body.bears = who.bears
		who.body.lie_for = 1.0
		# Whoever falls stays on the ground that is fought on, for nobody could come back through its edge.
		who.body.support_mask = SCENERY | EDGE
		who.body.stood_up.connect(who.up)
		who.body.died.connect(func(): tally.deaths += 1)
		who.add_child(who.body)
		who.player = who.body.player
	else:
		who.player = AnimationPlayer.new()
		who.add_child(who.player)
		who.player.root_node = who.player.get_path_to(rig.get_parent())
	# The engine moves hips by shares of this, so that long and short legs can share a clip. See _shares().
	rig.motion_scale = rig.get_bone_global_rest(rig.find_bone("Hips")).origin.y
	# Taught once for each kind of skeleton. It takes a third of a second, so all builds of one sex share the clips of its plain body.
	var drawn := rig
	var mould := Node3D.new()
	if who.figure.form:
		rig = Wardrobe.Stock.rig(who.figure.form)
		mould.add_child(rig)
	var root := rig.get_parent()
	var key := "%s %s %d" % [who.figure.source, rig.name, hash(range(rig.get_bone_count()).map(func(i): return rig.get_bone_rest(i)))]
	if not _taught.has(key):
		var Motions = load(FIGHTING + "motions.gd")
		var library := AnimationLibrary.new()
		var own := {"moves": _moves, "hits": {}, "contact": {}, "blend_s": {}, "mirrored": false}
		# Atum finds the palms itself since the book knows wrist rolls. The first fighting/ took the back of the hand for it.
		var hands := {} if mended(Motions) else palms(rig, Motions.humanoid(), root)
		if not Motions.teach(library, rig, hands, Motions.humanoid(), fight.book, root) or not Motions.teach(library, rig, hands, Motions.humanoid(), own, root):
			push_error("This skeleton cannot be taught to fight: " + who.role)
		Forms.collars(library, rig)
		Forms.grip(library, rig, moves, root)
		Forms.thumbs(library, rig, moves)
		_shares(library, rig)
		_taught[key] = library
	mould.free()
	rig = drawn
	who.player.add_animation_library("fight", _taught[key])
	# The last of all modifiers, so it sees what is drawn.
	who.footwork = Footwork.new(who)
	rig.add_child(who.footwork)


# fighting/ writes the place of the hips in metres. The engine takes it as a share of how high they are at rest, as in every retargeted clip, and multiplied it
# by that height: all who fought stood 9 cm too low, with their shoes in the floor and their knees bent far more than the clips say.
static func _shares(library: AnimationLibrary, rig: Skeleton3D) -> void:
	var high := rig.get_bone_global_rest(rig.find_bone("Hips")).origin.y
	for id in library.get_animation_list():
		var clip := library.get_animation(id)
		for i in clip.get_track_count():
			if clip.track_get_type(i) != Animation.TYPE_POSITION_3D: continue
			for k in clip.track_get_key_count(i): clip.track_set_key_value(i, k, clip.track_get_key_value(i, k) / high)


## True from Atum aa4beac8 on: palms are found the right way round there, and wrists can roll.
static func mended(Motions: Script) -> bool:
	return Motions.get_script_constant_map().get("STAND", {}).has("lr")


## Only for a fighting/ from before that. Where each palm looks at rest, which its Motions.teach took the back of the hand for. docs/PLAYABLE_ARENA.md has
## the measurements.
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


static func _own_moves(all: Forms) -> Dictionary:
	var out := OWN_MOVES.duplicate(true)
	for guard in ["fists", "wc_guard"] + all.props.values().map(func(row): return row.guard):
		if out.has(guard + "_walk") or not all.book.moves.has(guard): continue
		var stands: Dictionary = all.book.moves[guard][2][1]
		out[guard + "_walk"] = [0.46, true] + SHUFFLE.map(func(key): return [key[0], stands.merged({"lf": [0.13, 0.1, 0.25], "rf": [-0.19, 0.1, -0.25], "hip": [0, -0.09, 0]}, true).merged(key[1], true)])
	for move in out.values():
		for i in range(2, move.size()):
			var pose: Dictionary = move[i][1]
			for key in pose: if pose[key] is Array: pose[key] = Vector3(pose[key][0], pose[key][1], pose[key][2])
	return out


## Everybody goes, and the clock runs as it should again.
func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if _still: _rest_bodies(false)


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
	if player.state == Fighter.FIGHTS:
		if player.prop and player.prop.kind == "brick" and ["strike", "heavy", "grab"].any(func(key): return pressed.get(key, false)):
			_toss()
			pressed = pressed.merged({"strike": false, "heavy": false, "grab": false}, true)
		if _tossing and now() >= _tossing.at: _let_fly()
		if pressed.get("grab", false) and _reach_for(): pressed = pressed.merged({"grab": false}, true)
		if _taking and now() >= _taking.at: _take()
		fight.tick(dt, pressed, held)
	if player.state == Fighter.FIGHTS and not _over and not _moved.has(player) and now() >= player.busy_until - 0.12 and wish.length() > 0.1:
		walk(player, wish * (SPRINT if _sprint else JOG), dt)
		player.face(wish)
	if ai and not _over: _think(dt)
	for who: Fighter in [player] + rivals: who.tick(dt)
	if flying: _fly()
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
	var can := _ways(who)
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
	var can := _ways(who)
	one.reload = can.rest
	var red: bool = who.next_blow.get("red", false)
	var share: float = fight.takes(who, red)
	if share > 0.0: _hurt(who, can.harm * (1.6 if red else 1.0) * share, share < 1.0)


func _hurt(by: Fighter, harm: float, blocked: bool) -> void:
	player.wind = maxf(0.0, player.wind - harm)
	var at := player.global_position + Vector3.UP * 1.4
	eye.jolt(0.25 if blocked else 0.9)
	cue(by.next_blow.get("clip", "") if by.prop else "guard" if blocked else "light", at)
	flash(at - (player.global_position - by.global_position).normalized() * 0.2, 0.5 if blocked else 1.0, Color("ffd27a") if blocked else Color.WHITE)
	if not blocked: player.figure.mood("hurt", 0.7)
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


## Whom a blow of somebody is meant for: place/footwork.gd aims it at the height of their shoulders.
func struck_by(who: Fighter) -> Fighter:
	if who != player: return player
	return fight.target as Fighter if is_instance_valid(fight.target) else null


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
	if who == player: velocity = _settled(velocity, dt)
	var way := velocity * FLAT * dt
	who.global_position.y += 0.03     # soles that touch the floor would catch on it
	for i in 3:
		var hit: KinematicCollision3D = who.move_and_collide(way)
		if not hit: break
		way = hit.get_remainder().slide((hit.get_normal() * FLAT).normalized()) * FLAT
	var at := who.global_position
	var floor_ := ray(at + Vector3.UP * 0.6, at + Vector3.DOWN * 1.2)
	who.global_position.y = floor_.position.y if floor_ else at.y - 0.03


# Some blows begin with a still beat. fighting/ would spread the way there over all of it, so it is gone at once and he stands.
func _settled(velocity: Vector3, dt: float) -> Vector3:
	var hit: Dictionary = fight.book.hits.get(fight.form, {})
	if not hit.get("settle", false) or not is_instance_valid(fight.target) or player.player.current_animation != "fight/" + fight.form: return velocity
	if player.player.current_animation_position >= fight.book.contact[fight.form]: return velocity
	var way: Vector3 = (fight.target.global_position - player.global_position) * FLAT
	return way.normalized() * clampf((way.length() - hit.spacing) / dt, -11.0, 11.0)


# --- things to hold

## The nearest thing on the ground that the player could pick up, or null.
func within_reach() -> RigidBody3D:
	if not player or player.prop or player.beaten: return null
	var best: RigidBody3D
	for one in loose:
		if one.global_position.distance_to(player.global_position) < (1.5 if not best else best.global_position.distance_to(player.global_position)): best = one
	return best


## Puts one of place/prop.gd in the player's hand, or with "" nothing. The arena's practice key.
func equip(kind: String) -> void:
	_taking = {}
	player.hold(Prop.make(kind) if kind else null)
	_use()
	hud.set_slot(maxi(hud.SLOTS.find(kind), 0) + 1)


## Leaves what somebody holds on the ground.
func lay_down(who: Fighter, push := Vector3.ZERO) -> void:
	if not who.prop: return
	var what := who.prop
	who.prop = null
	var body := Prop.loose(what, push)
	add_child(body)
	loose.append(body)
	who.hold(null)
	if who == player:
		_use()
		hud.set_slot(1)


# F puts down what is held, and picks up what lies there unless somebody stands near enough to be grabbed.
func _reach_for() -> bool:
	if player.prop:
		lay_down(player, player.heading() * 0.8)
		return true
	var there := within_reach()
	if not there or _taking or now() < player.busy_until - 0.1: return false
	for who in around(player.global_position, 1.45): if who != player: return false
	player.look_at_point(there.global_position)
	player.act("pick_up")
	_taking = {"at": now() + 0.22, "what": there}
	return true


# A brick goes at whoever is fought, or whoever stands nearest before the player.
func _toss() -> void:
	if _tossing or now() < player.busy_until - 0.1: return
	var on: Fighter
	var least: float = THROWN.far
	for who in standing():
		var way := (who.global_position - player.global_position) * FLAT
		var gap := way.length() * (0.5 if is_same(who, fight.target) else 1.0)
		if way.length() > THROWN.far or gap >= least or player.heading().dot(way.normalized()) < 0.2 and way.length() > 3.0: continue
		least = gap
		on = who
	if on: player.look_at_point(on.global_position)
	player.act("throw")
	_tossing = {"at": now() + THROWN.after, "on": on}


func _let_fly() -> void:
	var on: Fighter = _tossing.on if is_instance_valid(_tossing.on) else null
	_tossing = {}
	if not player.prop or player.prop.kind != "brick": return
	var from: Vector3 = player.prop.global_position
	var to: Vector3 = _trunk(on)[1] if on else player.global_position + player.heading() * 7.0
	var way := to - from
	# By the whole way and not by the ground alone: somebody crouching at the player's feet would be hit three times as hard.
	var long := maxf(way.length() / float(THROWN.speed), 0.05)
	var fall: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	lay_down(player, way / long + Vector3.UP * 0.5 * fall * long)
	var body: RigidBody3D = loose.back()
	body.linear_damp = 0.0
	body.angular_velocity = player.global_basis.x * 9.0
	flying.append({"body": body, "from": body.global_position, "until": now() + 3.0})


# From the hips to below the collar. The neck and the head are nobody's target, as with every blow.
func _trunk(who: Fighter) -> Array[Vector3]:
	var rig := who.figure.skeleton
	var out: Array[Vector3] = []
	for bone in ["Hips", "Chest"]: out.append(rig.global_transform * rig.get_bone_global_pose(rig.find_bone(bone)).origin)
	return out


# What a brick brings is what a body of its mass and speed has. landed() adds what Physics taught.
func _fly() -> void:
	for one: Dictionary in flying.duplicate():
		var body: RigidBody3D = one.body
		if not is_instance_valid(body) or now() > one.until or body.linear_velocity.length() < 3.0 and body.global_position != one.from:
			flying.erase(one)
			if is_instance_valid(body): body.linear_damp = 0.4
			continue
		for who in standing():
			var trunk := _trunk(who)
			var near := Geometry3D.get_closest_points_between_segments(one.from, body.global_position, trunk[0], trunk[1])
			if near[0].distance_to(near[1]) > THROWN.wide: continue
			var speed := body.linear_velocity
			var blow := Blow.of(near[0], speed, 0.5 * body.mass * speed.length_squared(), body.mass * speed.length(), "blunt", {"by": player, "on": who})
			cue("heavy", near[0])
			flash(near[0], 1.0, Color.WHITE)
			who.act("rock")
			landed(blow, "brick", who)
			body.linear_velocity = -speed * 0.12
			flying.erase(one)
			body.linear_damp = 0.4
			break
		one.from = body.global_position


func _take() -> void:
	var body: RigidBody3D = _taking.what
	_taking = {}
	if body not in loose: return
	loose.erase(body)
	equip(body.get_meta("prop"))
	body.queue_free()


# --- the contract: what a blow does

func landed(blow: Dictionary, form: String, on: Node3D) -> void:
	var who := on as Fighter
	if not who or who.beaten: return
	if impact != 1.0 and blow.by == player and (player.prop or form == "brick"): blow = blow.merged({"energy": blow.energy * impact, "push": blow.push * impact}, true)
	tally.blows += 1
	history.append({"form": form, "on": who, "by": blow.by, "at": now(), "kind": blow.kind, "energy": blow.energy})
	who.wind -= blow.energy
	who.figure.mood("hurt", 0.7)
	var hit: Dictionary = fight.book.hits.get(form, {})
	# One's own wind-up is lost to anything heavier than a jab.
	if turns.active != null and is_same(turns.active.actor, who) and (blow.energy >= Bears.STAGGER_J or hit.get("interrupts", false)): _parried()
	who.stays = hit.get("stays", false) and not blow.get("finish", false)
	_judge(who, blow)
	# Who is sent flying lands first, and `knocked` follows on a Finisher.
	if who.drops and not hit.has("sends") and not blow.get("finish", false): who.drop(blow.way * blow.push)


# bears.gd has the last word. Out of wind is worth a blow that nobody stays standing after.
func _judge(who: Fighter, blow: Dictionary) -> void:
	var felt := blow
	if who.wind <= 0.0 and who.rounds > 1:
		who.rounds -= 1
		who.wind = who.full
		who.guard = who.guard if who.prop else GUARDS[style_of(who)]
		who.stance = who.guard
		felt = blow.merged({"energy": Bears.FALL_J}, true)
	elif who.wind <= 0.0: felt = blow.merged({"energy": maxf(blow.energy, Bears.SURRENDER_J)}, true)
	who.bears.felt(who, felt, "Chest" if felt.at.y - who.global_position.y > 1.0 else "Hips")


func knocked(on: Node3D, impulse: Vector3, last: bool) -> void:
	var who := on as Fighter
	if not who: return
	var hard: bool = _hit_at.get("tick", -1) == _tick and _hit_at.at.distance_to(who.global_position) < 0.1
	if who.stays and not hard and not last and not who.drops and not who.beaten:
		who.act("rock")
		return
	if hard: who.wind -= WALL_J
	if last: who.wind = 0.0
	if not who.beaten: _judge(who, Blow.of(who.global_position + Vector3.UP * 1.2, impulse if impulse else -who.heading(), Bears.FALL_J, 0.0, "blunt", {"by": player, "on": who}))
	who.drop(impulse)


func _surrendered(who: Fighter) -> void:
	if who.beaten: return
	who.beaten = true
	who.wind = 0.0
	who.figure.mood("tired")
	who.figure.mood("hurt", 3.5)
	if who == player: for one in standing(): one.figure.mood("smug")
	elif standing().is_empty(): player.figure.mood("smile")
	lay_down(who, -who.heading() * 0.6 + Vector3.UP * 1.2)
	if who == player:
		_calm()
		player_down.emit()
		return
	tally.surrenders += 1
	if turns.active != null and is_same(turns.active.actor, who): _parried()
	if who.role == "chu_tam": say("chu_tam_sparring", style, "chu_tam", who.figure)
	else: say("combat_barks", "rival_knockout", who.role, who.figure)
	beaten.emit(who)


## The next line of a group of story/barks.json, in turn, so that nobody says the same twice running.
## `from` is the very person where several share a role.
func say(group: String, kind: String, who := "", from: Node3D = null) -> Dictionary:
	var lines: Array = _barks.get(group, {}).get(kind, [])
	if lines.is_empty(): return {}
	var n: int = _said.get(kind, 0)
	_said[kind] = n + 1
	var line: Dictionary = lines[n % lines.size()].merged({"who": who})
	hud.bark(line.merged({"from": from}) if from else line)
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
	if forms.from.get(id) == "props_nonlethal":
		_thwack(at)
		return
	var heavy: bool = fight.book.hits.has(id) and fight.book.hits[id].feel[1] >= 1.4
	var row: Array = HEARD.get(id, HEARD.heavy if heavy else HEARD.light)
	var sounds = voices.play(row[0], row[1], at if at.is_finite() else null)
	if sounds: sounds.pitch_scale *= row[2]


func kick(at: Vector3, impulse: Vector3, force: float, last: bool) -> void:
	eye.contact(at, impulse, force, last, camera.global_basis if camera else Basis.IDENTITY)
	flash(_far_end(), force, Color(hud.STYLES[style]).lerp(Color.WHITE, 0.72))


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


func _rest_bodies(on: bool) -> void:
	_still = on
	PhysicsServer3D.space_set_active(get_world_3d().space, not on)


func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.01)
	var stood := _stop > 0.0
	if _stop > 0.0:
		_stop -= real
		Engine.time_scale = 0.02
	elif _slow > 0.0:
		_slow -= real
		Engine.time_scale = 0.32
	elif Engine.time_scale != 1.0: Engine.time_scale = 1.0 if _still else minf(1.0, Engine.time_scale * 1.5)
	# Jolt begins each tick with the pushes of the last one, times the length of this by the length of that. A body that met the floor in a tick
	# of 0.02 was shot up at fifty times its push afterwards. So bodies rest while the clock stands, and it comes back from slow motion bit by bit.
	if stood != _still: _rest_bodies(stood)
	_trail(dt)
	_glow(real)


## A short burst of light where a blow lands, as bright as the shockwave slider allows. It outlives the hit stop by a few frames.
func flash(at: Vector3, force: float, color: Color) -> void:
	var much: float = setting("shockwave")
	if much <= 0.0: return
	_spark.global_position = at
	_spark_age = 0.0
	_spark_size = 0.16 + 0.17 * minf(force, 2.4)
	var paint: ShaderMaterial = _spark.material_override
	paint.set_shader_parameter("hue", Color(color, clampf(0.35 + 0.3 * force, 0.0, 1.0) * much))
	paint.set_shader_parameter("turn", randf() * TAU)


func _build_spark() -> void:
	var quad := QuadMesh.new()
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform vec4 hue : source_color; uniform float age; uniform float turn;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x) + turn;
	float rays = pow(abs(cos(a * 3.0)), 14.0) + 0.6 * pow(abs(cos(a * 2.0 + 0.7)), 26.0);
	float heart = exp(-r * r * 34.0);
	float star = rays * exp(-r * 4.2) * smoothstep(1.0, 0.55, r);
	float ring = exp(-pow((r - 0.25 - 0.6 * age) * 16.0, 2.0)) * 0.35;
	ALBEDO = hue.rgb * (heart * 1.5 + star + ring) * hue.a * (1.0 - age) * (1.0 - age);
}"
	_spark.mesh = quad
	_spark.material_override = paint
	_spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spark.top_level = true
	_spark.visible = false
	add_child(_spark)


func _glow(real: float) -> void:
	if _spark_age > 1.0:
		_spark.visible = false
		return
	_spark.visible = true
	_spark.scale = Vector3.ONE * _spark_size * (0.75 + 0.9 * sqrt(_spark_age)) * 2.0
	_spark.material_override.set_shader_parameter("age", _spark_age)
	_spark_age += real / 0.15


func _thwack(at: Vector3) -> void:
	var one := AudioStreamPlayer3D.new()
	one.stream = Prop.thwack()
	one.pitch_scale = randf_range(0.92, 1.08)
	one.unit_size = 6.0
	one.volume_db = -3.0
	one.finished.connect(one.queue_free)
	add_child(one)
	one.global_position = at if at.is_finite() else player.global_position
	one.play()


# The end of what the player strikes with.
func _far_end() -> Vector3:
	var ends := _ends()
	return ends[0].lerp(ends[1], 1.1) if ends else player.global_position + Vector3.UP * 1.2


func _ends() -> Array:
	if player.prop: return [player.prop.global_position, player.prop.far()]
	var limb: String = fight.book.hits[fight.form].feel[2] if fight.book.hits.has(fight.form) else "R Hand"
	var side := "Left" if limb.begins_with("L") else "Right"
	var bones: Array = [side + "LowerLeg", side + "Foot"] if limb.ends_with("Foot") or limb.ends_with("Calf") else [side + "UpperArm", side + "LowerArm"] if limb.ends_with("Forearm") else [side + "LowerArm", side + "Hand"]
	var rig := player.figure.skeleton
	return bones.map(func(b): return rig.global_transform * rig.get_bone_global_pose(rig.find_bone(b)).origin)


# Light off the hand or foot that strikes, from just before it lands until just after.
func _trail(dt: float) -> void:
	if not _streak or not player or not fight.book.hits.has(fight.form): return
	if player.player.current_animation == "fight/" + fight.form and absf(player.player.current_animation_position - fight.book.contact[fight.form]) < 0.09:
		var ends := _ends()
		_streak.add(ends[0].lerp(ends[1], 0.6), ends[0].lerp(ends[1], 1.15))
	_streak.tick(dt, Color(hud.STYLES[hud._style], 0.5))
