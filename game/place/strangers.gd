extends Node3D
## Gives the few people of the street who are near the eye a face: whoever walks by, stands talking or serves at a stall is then one of the wardrobe, with a
## mouth, eyes that look and feet that stand. The town's own crowd (addons/anka_world/people/crowd.gd) draws hundreds at once and has none of these.
## They wear what their double in the crowd wears. The change happens far enough away, or out of the picture. life.gd asks `has` whom it need not draw.
##
##   strangers.setup(sandbox)            strangers.step(dt, eye, people)       from life.gd in every picture; `people` are the rows of the crowd
##   strangers.speaker(at)               somebody near who has something to say now: a figure for hud.bark's "from", or null
##   strangers.owner(at, toward)         the same, for whoever had to leave a car or a scooter there
##   strangers.dressed(one)              a figure that looks like this row of the crowd

const Actor := preload("res://place/actor.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
## How many at once, and from which distance until which. Nobody changes in plain sight nearer than PLAIN.
const MOST := 3
const NEAR := 13.0
const GONE := 17.0
const PLAIN := 7.0
const HEARD := 14.0
## What people of the crowd do that a figure can do too. Whoever sits stays as they are.
const DO := ["walk", "idle", "talk", "serve"]
## By the figures of the crowd: the outfit whose cut is most like theirs, and their colours. Knitted cotton above, denim or cotton below.
const CLOTHES := {
	"summer_1": ["lagoon", "7d3a93", "23241f", 2], "summer_2": ["varsity_orange", "a9abad", "1e242b", 2], "summer_3": ["varsity_orange", "8b8c89", "35506f", 3], "summer_4": ["varsity_orange", "4fa377", "7fa0ba", 3],
	"summer_5": ["uniform", "23232b", "6f8697", 3], "summer_6": ["lagoon", "d8d0c6", "a79a74", 12], "summer_7": ["uniform", "2e2c25", "5b7c99", 3], "summer_8": ["uniform", "44628f", "5f7d97", 3]}
## Whose heads they borrow: roles that come in numbers, and which one of them.
const HEADS := {"f": [["adult_resident", 0], ["student", 0], ["adult_resident", 1], ["student", 2], ["adult_resident", 2]], "m": [["varsity_jock", 0], ["varsity_jock", 1], ["varsity_jock", 2]]}

var sandbox
var main
var most := MOST
var rows := {}	# by id: {one, actor, says: seconds that they still stand and look at whom they speak to}
var _kept := {}	# people who went out of sight, by their looks
var _next := 0.0
var _new := 1.0	# seconds in which nobody has seen anybody yet
var _eye := Vector3.INF
var _time := 0.0
var _numbers := 1000000	# ids for owners. The walkers of the town count from one, the guests of life.gd below nought


func setup(host) -> void:
	sandbox = host
	main = host.main
	if main.parts.has("finish") and main.parts.finish.finish.cheap: most = 1


func has(one: Dictionary) -> bool: return rows.has(one.get("id"))


func clear() -> void:
	for id in rows.keys(): _leave(id)


func step(dt: float, eye: Vector3, people: Array) -> void:
	_time += dt
	_next -= dt
	_new = 1.0 if not _eye.is_finite() or _eye.distance_to(eye) > 8.0 else maxf(_new - dt, 0.0)
	_eye = eye
	var here := {}
	var next := {}
	var gap := NEAR
	for one in people:
		if not one.has("id") or one.clip not in DO: continue
		var away: float = one.at.origin.distance_to(eye)
		if has(one):
			here[one.id] = away
			rows[one.id].one = one
		elif away < gap and (away > PLAIN or _new > 0.0 or not _seen(one.at.origin)):
			gap = away
			next = one
	for id in rows.keys(): if not here.has(id) or here[id] > GONE: _leave(id)
	if next and rows.size() < most and (_next <= 0.0 or _new > 0.0) and join(next): _next = 0.3
	for row in rows.values(): _go(row, dt)


func _seen(at: Vector3) -> bool:
	return main.camera.is_position_in_frustum(at + Vector3.UP * 0.9) or main.camera.is_position_in_frustum(at + Vector3.UP * 1.6)


## This one is a figure from now on. False if they are not read yet.
func join(one: Dictionary) -> bool:
	if has(one): return true
	var look := _look(one)
	if not look: return false
	var actor: Actor = _kept.get(look.key)
	if actor:
		_kept.erase(look.key)
		actor.show()
	else:
		actor = Actor.new()
		add_child(actor)
		actor.setup(_dress(look), main.town.footing.floor_height_at)
	# Rivals speak for themselves.
	var role: String = sandbox.role_of(one)
	actor.figure.id = role if role in ["adult_resident", "student"] else "stranger"
	actor.global_transform = one.at.orthonormalized()
	actor.reset()
	rows[one.id] = {"one": one, "actor": actor, "says": 0.0, "key": look.key}
	return true


func _leave(id) -> void:
	var row: Dictionary = rows[id]
	rows.erase(id)
	row.actor.hide()
	row.actor.talking = false
	row.actor.look(null)
	# The same people come by again. A few of them wait in the wardrobe.
	if _kept.size() >= 5 or _kept.has(row.key): row.actor.queue_free()
	else: _kept[row.key] = row.actor


func _go(row: Dictionary, dt: float) -> void:
	var one: Dictionary = row.one
	var actor: Actor = row.actor
	var at: Transform3D = one.at.orthonormalized()
	if row.says > 0.0:
		row.says -= dt
		var to: Vector3 = sandbox.position() - at.origin
		if row.says > 0.0:
			# They stand and turn to whom they speak to.
			one.clip = "idle"
			one.yaw = lerp_angle(one.get("yaw", 0.0), atan2(-to.x, -to.z), 1.0 - exp(-5.0 * dt))
			one.at = Transform3D(Basis(Vector3.UP, one.yaw), at.origin)
			at = one.at
			actor.look(sandbox.position() + Vector3.UP * 1.5)
		else:
			one.clip = row.does
			actor.look(null)
	elif not actor.figure.says:
		# Those who stand together take turns, and whoever sells something calls out now and then.
		actor.talking = one.clip == "talk" and sin(_time * 0.8 + one.id * 2.1) > -0.1 or one.clip == "serve" and sin(_time * 0.5 + one.id) > 0.55
	actor.global_transform = at
	actor.step(dt)


# --- who has something to say

## Whoever of the street is nearest to `at` and can be heard. They stop and turn to the player for as long as the words last.
func speaker(at: Vector3) -> Node3D:
	if not main.parts.has("life"): return null
	var best := {}
	var gap := HEARD
	for one in main.parts.life.strollers.people:
		var away: float = one.body.distance_to(at)
		if away < gap and main.town.footing.hit(at + Vector3.UP, one.body + Vector3.UP, 0.02) < 0:
			gap = away
			best = one
	return speaks(best) if best else null


## This one of the crowd says something.
func speaks(one: Dictionary) -> Node3D:
	if not one.has("clip") or not join(one): return null
	var row: Dictionary = rows[one.id]
	if row.says <= 0.0: row.does = one.clip
	one.merge({"wait": 0.0, "speed": 0.0}, true)
	row.says = 4.5
	return row.actor.figure


## Whoever had to get out of a car or off a scooter at `at` stands there, says what they think of it, and walks home.
func owner(at: Vector3) -> Node3D:
	if not main.parts.has("life") or main.parts.life.crowd.people.is_empty(): return null
	var life = main.parts.life
	var spot: Vector3 = main.town.footing.standing(at)
	var way := _way(at)
	if not spot.is_finite() or spot.distance_to(at) > 3.0 or not way: return null
	_numbers += 1
	var one: Dictionary = life.strollers._person(way, 0.0)
	one.merge({"id": _numbers, "who": randi() % life.crowd.people.size(), "clip": "walk", "body": spot, "stepped": one.phase}, true)
	one.at = Transform3D(Basis(Vector3.UP, one.yaw), spot)
	life.strollers.people.append(one)
	return speaks(one)


# The nearest place on a footway, as strollers.gd has them: a line and how far along.
func _way(at: Vector3) -> Array:
	var walks = main.parts.life.strollers
	var best := []
	var gap := 40.0
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			for spot in walks._cells.get(Vector2i(floori(at.x / walks.CELL) + x, floori(at.z / walks.CELL) + z), []):
				var away: float = walks.point(spot[0], spot[1]).distance_to(Vector2(at.x, at.z))
				if away >= gap or walks.lines[spot[0]].kind == "crossing" or not walks.walkable(spot[0]): continue
				gap = away
				best = spot
	return best


# --- what they look like

## A figure like this one of the crowd, or null as long as it is not read.
func dressed(one: Dictionary) -> Wardrobe.Figure:
	var look := _look(one)
	if has(one): _leave(one.id)
	return _dress(look) if look else null


func _look(one: Dictionary) -> Dictionary:
	var people: Array = main.parts.life.crowd.people
	var person: String = people[one.who].person if one.who < people.size() else ""
	if not CLOTHES.has(person): return {}
	var heads: Array = HEADS.f if int(person.right(1)) < 5 else HEADS.m
	var id := absi(one.get("id", 0))
	var worn: Array = rows.values().filter(func(row): return row.one.id != one.get("id")).map(func(row): return row.key.get_slice(" ", 1))
	for i in heads.size():
		var head: Array = heads[(one.get("head", id) + i) % heads.size()]
		var name := "%s%d" % head
		# Nobody meets their twin.
		if name in worn and i < heads.size() - 1: continue
		if not sandbox._wardrobe.ready(head[0], CLOTHES[person][0], head[1]): return {}
		one.head = (one.get("head", id) + i) % heads.size()
		return {"key": person + " " + name, "head": head, "clothes": CLOTHES[person], "tint": one.get("tint", Color(1, 1, 1, 0))}
	return {}


func _dress(look: Dictionary) -> Wardrobe.Figure:
	var out: Wardrobe.Figure = sandbox._wardrobe.dress(look.head[0], {"outfit": look.clothes[0]}, look.head[1])
	var cloth: ShaderMaterial = out.paints[0]
	var tint: Color = look.tint
	# As crowd.gdshader dyes them.
	var top := Color(look.clothes[1]) * Color.WHITE.lerp(Color(tint, 1.0) * 1.35, tint.a)
	for row in [["top", top], ["trim", top.darkened(0.25)], ["shirt", top.lightened(0.5)], ["legs", Color(look.clothes[2])], ["print", 0], ["badge", Vector2.ZERO], ["stuff_top", 1], ["stuff_legs", look.clothes[3]]]: cloth.set_shader_parameter(row[0], row[1])
	return out
