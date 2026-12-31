extends Node3D
## Gives the people of the street who are near the eye a face: whoever walks by, stands talking, sells or eats at a stall is then one of the wardrobe, with a
## mouth, eyes that look and feet that stand. The town's own crowd (addons/anka_world/people/crowd.gd) draws hundreds at once and has none of these.
##
## The figures are a company of fourteen who are made ahead, one step in a picture, and wait out of sight. Whoever comes near gets the one of them who is
## most like their double in the crowd, puts on what that one wears and goes on in the middle of the same step. So that nobody shrinks then, the crowd is
## drawn as tall as the figure will be from a good way off. The change happens far enough away, or out of the picture. life.gd asks `has` whom it need not draw.
##
##   strangers.setup(sandbox)            strangers.step(dt, eye, people)       from life.gd in every picture; `people` are the rows of the crowd
##   strangers.speaker(at)               somebody near who has something to say now: a figure for hud.bark's "from", or null
##   strangers.owner(at, toward)         the same, for whoever had to leave a car or a scooter there
##   strangers.dressed(one)              a figure that looks like this row of the crowd

const Actor := preload("res://place/actor.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
## How many at once, and from which distance until which. Nobody changes in plain sight nearer than PLAIN. From KNOWN on it is settled who will be whom.
const MOST := 8
const NEAR := 22.0
const GONE := 27.0
const PLAIN := 13.0
const KNOWN := 34.0
## The same for --cheap, which has one of them.
const CHEAP := {"most": 1, "near": 13.0, "gone": 17.0, "plain": 7.0}
const HEARD := 14.0
## What people of the crowd do that a figure can do too, and as which gesture if it is no plain standing and walking.
const DO := {"walk": "", "idle": "", "talk": "", "serve": "", "low": "stool", "low_eat": "stool_eat", "low_talk": "stool_talk", "sit": "chair", "sit_eat": "chair_eat"}
## By the figures of the crowd: the outfit whose cut is most like theirs, the colours of top and legs, the stuff of the legs, and the shoes. Knitted cotton above, denim or cotton below.
const CLOTHES := {
	"summer_1": ["lagoon", "93307f", "23241f", 2, "2a2422"], "summer_2": ["varsity_orange", "a9abad", "1e242b", 2, "2b2a2c"], "summer_3": ["varsity_orange", "8b8c89", "3b4d5c", 3, "3a322c"], "summer_4": ["varsity_orange", "6cbb92", "a6c0ce", 3, "8a8078"],
	"summer_5": ["uniform", "23232b", "8a969a", 3, "3a3532"], "summer_6": ["lagoon", "d8d0c6", "a79a74", 12, "6b5138"], "summer_7": ["uniform", "2e2c25", "7d8f9a", 3, "57422f"], "summer_8": ["uniform", "41607f", "78868e", 3, "8d8a86"]}
## The company, and for each figure of the crowd who of it is most like them, by their hair: first those who may take their place in plain sight.
const COMPANY := {"f": ["street_f1", "street_f2", "street_f4", "street_f6", "street_f7", "street_f3", "street_f5"], "m": ["street_m1", "street_m2", "street_m4", "street_m5", "street_m6", "street_m7", "street_m3"]}
const LIKE := {
	"summer_1": ["street_f1", "street_f7", "street_f3"], "summer_2": ["street_f2", "street_f3", "street_f7"], "summer_3": ["street_f7", "street_f1", "street_f6"], "summer_4": ["street_f4", "street_f6", "street_f1"],
	"summer_5": ["street_m6", "street_m4", "street_m1"], "summer_6": ["street_m2", "street_m5", "street_m3"], "summer_7": ["street_m7", "street_m1", "street_m2"], "summer_8": ["street_m4", "street_m5", "street_m6"]}
## How tall the people of the crowd are, in metres, and as what share of that they are drawn when nobody knows yet who will be whom.
const TALL := 1.78
const USUAL := {"f": 0.92, "m": 0.96, "": 1.0}

var sandbox
var main
var most := MOST
var near := NEAR
var gone := GONE
var plain := PLAIN
## id of the crowd: {one, actor, says, does, who}
var rows := {}
## Milliseconds that the last step() took, and whether it made something: for tests/look_strangers.gd.
var took := 0.0
var made := false
var _company := {}	# id: Member
var _kept := {}	# id of the crowd: the Member who is their figure, or will be
var _next := 0.0
var _new := 1.0	# seconds in which nobody has seen anybody yet
var _eye := Vector3.INF
var _time := 0.0


class Member:
	var id := ""
	var sex := ""
	var figure: Wardrobe.Figure
	var actor: Actor
	var tall := 0.0
	## Of whom in the crowd they are the figure, or will be, and how far away that one is.
	var whose: Variant = null
	var away := 0.0
	## How many of their garments have been put on once.
	var done := 0
	func ready() -> bool: return done > 1


func setup(host) -> void:
	sandbox = host
	main = host.main
	var cheap: bool = main.parts.has("finish") and main.parts.finish.finish.cheap
	if cheap:
		most = CHEAP.most
		near = CHEAP.near
		gone = CHEAP.gone
		plain = CHEAP.plain
	# Women and men in turns, so that whoever comes early finds one of either.
	for i in 2 if cheap else COMPANY.f.size():
		for sex: String in COMPANY:
			var one := Member.new()
			one.id = COMPANY[sex][i]
			one.sex = sex
			_company[one.id] = one


## Those who are made and wait.
func waits() -> Array: return _company.values().filter(func(one): return one.ready() and one.whose == null).map(func(one): return one.id)


func has(one: Dictionary) -> bool: return rows.has(one.get("id"))


func clear() -> void:
	for id in rows.keys(): _leave(id)


func step(dt: float, eye: Vector3, people: Array) -> void:
	var from := Time.get_ticks_usec()
	_time += dt
	_next -= dt
	_new = 1.0 if not _eye.is_finite() or _eye.distance_to(eye) > 8.0 else maxf(_new - dt, 0.0)
	_eye = eye
	var here := {}
	var close := []
	for one in people:
		if not one.has("id") or one.clip not in DO: continue
		var away: float = one.at.origin.distance_to(eye)
		if away > KNOWN: continue
		if has(one): rows[one.id].one = one
		here[one.id] = away
		close.append([away, one])
	close.sort_custom(func(a, b): return a[0] < b[0])
	for id in rows.keys(): if not here.has(id) or here[id] > gone: _leave(id)
	for id in _kept.keys():
		if here.has(id): _kept[id].away = here[id]
		else: _lets_go(id)
	for row in close: if not _kept.has(row[1].id): _knows(row[1], row[0])
	made = false
	if rows.size() <= most and (_next <= 0.0 or _new > 0.0): _come(close, here)
	if not made: made = _prepare()
	for row in rows.values(): _go(row, dt)
	# The crowd is as tall as the company, and nobody of it changes size at the change.
	for one in people:
		if _kept.has(one.get("id")): one.tall = _kept[one.id].tall
		elif not one.has("tall"): one.tall = USUAL[_sex(_person(one))]
		one.at.basis = one.at.basis.orthonormalized().scaled(Vector3.ONE * one.tall)
	took = (Time.get_ticks_usec() - from) / 1000.0


# Whoever is nearest and has no figure yet gets one, if need be that of somebody farther away.
func _come(close: Array, here: Dictionary) -> void:
	for row in close:
		var one: Dictionary = row[1]
		if row[0] > near: return
		if has(one) or not _may_change(one, row[0]) or not _who(one): continue
		if rows.size() >= most:
			var far = null
			for id in rows: if here[id] > row[0] + 4.0 and rows[id].says <= 0.0 and (far == null or here[id] > here[far]) and _may_change(rows[id].one, here[id]): far = id
			if far == null: return
			_leave(far)
		if join(one):
			made = true
			_next = 0.06
			return


func _may_change(one: Dictionary, away: float) -> bool: return away > plain or _new > 0.0 or not _seen(one.at.origin)


func _seen(at: Vector3) -> bool:
	return main.camera.is_position_in_frustum(at + Vector3.UP * 0.9) or main.camera.is_position_in_frustum(at + Vector3.UP * 1.6)


## This one is a figure from now on. False if nobody is ready for it.
func join(one: Dictionary) -> bool:
	if has(one): return true
	var member := _now(one)
	if not member:
		_prepare()
		return false
	var actor := member.actor
	_wear(member, one)
	actor.show()
	actor.process_mode = Node.PROCESS_MODE_INHERIT
	# Rivals speak for themselves.
	var role: String = sandbox.role_of(one)
	actor.figure.id = role if role in ["adult_resident", "student"] else "stranger"
	actor.global_transform = one.at.orthonormalized()
	actor.goes_on(-actor.global_basis.z * float(one.get("speed", 0.0)) if one.clip == "walk" else Vector3.ZERO, one.phase)
	actor.sits(DO.get(one.clip, ""), one.phase)
	actor.hold(_thing(one.clip))
	if actor.figure.swing: actor.figure.swing.still()
	one.tall = member.tall
	rows[one.id] = {"one": one, "actor": actor, "says": 0.0, "does": one.clip}
	return true


func _leave(id) -> void:
	var actor: Actor = rows[id].actor
	if rows[id].says > 0.0: _resume(rows[id])
	rows.erase(id)
	actor.talking = false
	actor.look(null)
	_waits(actor)


func _waits(actor: Actor) -> void:
	actor.hide()
	actor.process_mode = Node.PROCESS_MODE_DISABLED


# In strollers.gd an idle walker with no wait stands there for good.
func _resume(row: Dictionary) -> void:
	row.one.clip = row.does
	row.one.wait = row.wait


func _go(row: Dictionary, dt: float) -> void:
	var one: Dictionary = row.one
	var actor: Actor = row.actor
	var at: Transform3D = one.at.orthonormalized()
	var sits: String = DO.get(one.clip, "")
	if row.says > 0.0:
		row.says -= dt
		var to: Vector3 = sandbox.position() - at.origin
		if row.says <= 0.0:
			_resume(row)
			actor.look(null)
		else:
			# They stand and turn to whom they speak to. Whoever sits only looks up.
			if not sits:
				one.yaw = lerp_angle(one.get("yaw", 0.0), atan2(-to.x, -to.z), 1.0 - exp(-5.0 * dt))
				one.at = Transform3D(Basis(Vector3.UP, one.yaw), at.origin)
				at = one.at
			actor.look(sandbox.position() + Vector3.UP * 1.5)
	elif not actor.figure.says:
		# Those who stand or sit together take turns, and whoever sells something calls out now and then.
		actor.talking = one.clip in ["talk", "low_talk"] and sin(_time * 0.8 + one.id * 2.1) > -0.1 or one.clip == "serve" and sin(_time * 0.5 + one.id) > 0.55
	actor.global_transform = at
	actor.sits(sits, one.phase)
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
	if row.says <= 0.0:
		row.does = one.clip
		row.wait = one.get("wait", 0.0)
	if not DO.get(one.clip, ""): one.clip = "idle"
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
	var one: Dictionary = life.strollers._person(way, 0.0)
	one.merge({"who": randi() % life.crowd.people.size(), "clip": "walk", "body": spot, "stepped": one.phase}, true)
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


# --- the company

# Whoever is dressed and not in the street yet belongs to nobody.
func _exit_tree() -> void: for member: Member in _company.values(): if member.figure and not member.actor: member.figure.free()


# The next step toward a company that waits complete. True if it took a while.
func _prepare() -> bool:
	for member: Member in _company.values():
		if member.ready(): continue
		var wardrobe: Wardrobe = sandbox._wardrobe
		var worn := []
		for person: String in CLOTHES:
			var outfit: String = CLOTHES[person][0]
			if _sex(person) == member.sex and outfit not in worn: worn.append(outfit)
		if not member.actor:
			# Read beside the game, then handed to the renderer one by one.
			if not worn.map(func(outfit): return wardrobe.ready(member.id, outfit)).all(func(all): return all): return false
			for outfit in worn: if not wardrobe.laid_out(member.id, outfit): return true
			if not member.figure:
				member.figure = wardrobe.dress(member.id, {"outfit": worn[0]})
				return member.figure != null
			var figure := member.figure
			member.actor = Actor.new()
			add_child(member.actor)
			member.actor.setup(figure, main.town.footing.floor_height_at)
			member.tall = (figure.skeleton.get_bone_global_rest(figure.skeleton.find_bone("Head")).origin.y + 0.235) / TALL
		else:
			# Every shoe is looked at once from below.
			wardrobe.wear(member.actor.figure, {"outfit": worn[-1 - member.done]})
			member.actor.shod()
			member.done += 1
		_waits(member.actor)
		return true
	return false


func _who(one: Dictionary) -> Member:
	var member: Member = _kept.get(one.get("id"))
	return member if member and member.ready() else null


func _lets_go(id) -> void:
	_kept[id].whose = null
	_kept.erase(id)


# Settles who of the company this one will be: whoever is most like them and free, or kept for somebody who is much farther away.
func _knows(one: Dictionary, away: float, least := 8.0) -> void:
	var person := _person(one)
	if not person: return
	var all: Array = LIKE[person] + COMPANY[_sex(person)]
	for free: bool in [true, false]:
		for id: String in all:
			var member: Member = _company.get(id)
			if not member or not member.ready() or member.whose != null and (free or rows.has(member.whose) or member.away < away + least): continue
			if member.whose != null: _lets_go(member.whose)
			member.whose = one.id
			member.away = away
			_kept[one.id] = member
			one.tall = member.tall
			return


# The same for somebody who has to have one at once.
func _now(one: Dictionary) -> Member:
	if not _kept.has(one.get("id")): _knows(one, 0.0, 0.0)
	return _who(one)


# --- what they look like

func _sex(person: String) -> String: return "" if not person else "f" if int(person.right(1)) < 5 else "m"


func _person(one: Dictionary) -> String:
	var people: Array = main.parts.life.crowd.people
	var person: String = people[one.who].person if one.get("who", 99) < people.size() else ""
	return person if CLOTHES.has(person) else ""


## Somebody new who looks like this one of the crowd, or null as long as nobody is read.
func dressed(one: Dictionary) -> Wardrobe.Figure:
	var member := _now(one)
	if not member: return null
	if has(one): _leave(one.id)
	var out: Wardrobe.Figure = sandbox._wardrobe.dress(member.id, {"outfit": CLOTHES[_person(one)][0]})
	_dye(out, one)
	return out


func _wear(member: Member, one: Dictionary) -> void:
	var figure := member.actor.figure
	var outfit: String = CLOTHES[_person(one)][0]
	if figure.outfit != outfit:
		sandbox._wardrobe.wear(figure, {"outfit": outfit})
		member.actor.shod()
	_dye(figure, one)


# Chopsticks over a bowl, and a glass in a café.
static func _thing(clip: String) -> Node3D:
	if clip not in ["low_eat", "sit_eat"]: return null
	var out := Node3D.new()
	var eats := clip == "low_eat"
	out.set_meta("fingers", "pinch" if eats else "wide")
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.40, 0.24, 0.13) if eats else Color(0.62, 0.74, 0.78, 0.55)
	paint.roughness = 0.6 if eats else 0.1
	if not eats: paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for x: float in [-0.004, 0.004] if eats else [0.0]:
		var one := MeshInstance3D.new()
		var form := CylinderMesh.new()
		form.top_radius = 0.0020 if eats else 0.034
		form.bottom_radius = 0.0033 if eats else 0.028
		form.height = 0.23 if eats else 0.11
		form.radial_segments = 6 if eats else 16
		form.rings = 0
		form.material = paint
		one.mesh = form
		if eats: one.transform = Transform3D(Basis(Vector3.RIGHT, 1.15) * Basis(Vector3.BACK, x * 6.0), Vector3(x, 0.045, 0.075))
		out.add_child(one)
	return out


# As crowd.gdshader dyes them.
func _dye(figure: Wardrobe.Figure, one: Dictionary) -> void:
	var clothes: Array = CLOTHES[_person(one)]
	var tint: Color = one.get("tint", Color(1, 1, 1, 0))
	var top := Color(clothes[1]) * Color.WHITE.lerp(Color(tint, 1.0) * 1.35, tint.a)
	for row in [["top", top], ["trim", top.darkened(0.25)], ["shirt", top.lightened(0.5)], ["legs", Color(clothes[2])], ["shoes", Color(clothes[4])], ["print", 0], ["badge", Vector2.ZERO], ["stuff_top", 1], ["stuff_legs", clothes[3]]]: figure.paints[0].set_shader_parameter(row[0], row[1])
