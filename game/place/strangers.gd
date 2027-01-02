extends Node3D
## Gives the people of the street who are near the eye a face: whoever walks by, stands talking, sells or eats at a stall is then one of the wardrobe, with a
## mouth, eyes that look and feet that stand. The town's own crowd (addons/anka_world/people/crowd.gd) draws hundreds at once and has none of these. What can be given to all of them is in chatter.gd.
##
## The figures are a company of fourteen who are made ahead, one step in a picture, and wait out of sight. Whoever comes near gets the one of them who is
## most like their double in the crowd, puts on what that one wears and goes on in the middle of the same step. So that nobody shrinks then, the crowd is
## drawn as tall and broad as the figure will be from a good way off. The change happens far enough away, or out of the picture. life.gd asks `has` whom it need not draw.
##
## Whoever rides a scooter near by is one of them too, with a helmet, both hands on the bar and a foot on the road at a stop. astride.gd seats them.
##
##   strangers.setup(sandbox)            strangers.step(dt, eye, people, fleet)  from life.gd in every picture; `people` are the rows of the crowd
##   strangers.speaker(at)               somebody near who has something to say now: a figure for hud.bark's "from", or null
##   strangers.owner(at, toward)         the same, for whoever had to leave a car or a scooter there
##   strangers.dressed(one)              a figure that looks like this row of the crowd

const Actor := preload("res://place/actor.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
const Astride := preload("res://place/astride.gd")
const Gestures := preload("res://place/gestures.gd")
const Meal := preload("res://place/meal.gd")
const Chatter := preload("res://place/chatter.gd")
const Web := preload("res://web.gd")
## How many at once, and from which distance until which. Nobody changes in plain sight nearer than PLAIN. From KNOWN on it is settled who will be whom.
const MOST := 8
const NEAR := 22.0
const GONE := 27.0
const PLAIN := 13.0
const KNOWN := 34.0
## The same for --cheap, which has one of them.
const CHEAP := {"most": 1, "near": 13.0, "gone": 17.0, "plain": 7.0, "riding": 0}
## Browser WebGL 2 budget: fewer near-field detailed figures and smaller prebuilt company to cut skinning passes and VRAM.
const WEB := {"most": 4, "near": 16.0, "gone": 20.0, "plain": 10.0, "riding": 2}
## How many of them may ride.
const RIDING := 4
## Metres a second below which whoever rides puts a foot down.
const STOPS := 0.7
const HEARD := 14.0
## What people of the crowd do that a figure can do too, and as which gesture if it is no plain standing and walking.
const DO := {"walk": "", "idle": "", "talk": "", "serve": "", "low": "stool", "low_eat": "stool_eat", "low_talk": "stool_talk", "sit": "chair", "sit_eat": "chair_eat"}
## Whoever eats or drinks: how many rounds of it, and for how many they then pause, as which gesture.
const MEALS := {"low_eat": [5, 3, "stool_pause"], "sit_eat": [2, 3, "chair_pause"]}
## By the figures of the crowd: the outfit cut from the very clothes they wear (tools/people/dress.py prints these colours), the colours of top and legs, the
## stuff of the legs, the shoes, and what else cloth.gdshader is told (prints from 20 on are the street's, the ones before belong to PRINTS in wardrobe.gd). Knitted cotton above, denim or cotton below.
const CLOTHES := {
	"summer_1": ["street_tee", "93428e", "252620", 2, "504c3d"], "summer_2": ["street_shirt", "989797", "1d2023", 2, "9d9d9d", {"leather": Color("505151"), "sole": Color("6d4c34")}],
	"summer_3": ["street_knit", "8d8c84", "496176", 3, "72422d", {"trim": Color("6b3a28"), "sole": Color("241912"), "leather": Color("d0d0d1")}], "summer_4": ["street_band", "67a87e", "8cafbe", 3, "b99b8a", {"trim": Color("dcd8cc"), "sole": Color("544644")}],
	"summer_5": ["street_tee", "2a2930", "809297", 3, "d9c1a6", {"print": 20, "trim": Color("77767c"), "sole": Color("d1ccb2")}], "summer_6": ["street_knit", "c7beb4", "ac976e", 12, "c5c2be", {"trim": Color("4a4039"), "shirt": Color("4a4039"), "sole": Color("bebebe")}],
	"summer_7": ["street_shirt", "363329", "718e9f", 3, "654c34", {"sole": Color("22160c")}], "summer_8": ["street_tee", "41607f", "78919f", 3, "c9c6c0", {"print": 21, "trim": Color("9fc4da"), "sole": Color("e0ded6")}]}
## The company, and for each figure of the crowd who of it is most like them, by their hair: three women have it long and open, two tied at the back and two short, and two
## men have it tied, in about the shares of the crowd. Both casts keep to that (WOMEN in tools/people/hair.py, CASTING in people/studio.gd).
const COMPANY := {"f": ["street_f1", "street_f2", "street_f4", "street_f5", "street_f3", "street_f6", "street_f7"], "m": ["street_m1", "street_m5", "street_m4", "street_m6", "street_m7", "street_m2", "street_m3"]}
const LIKE := {
	"summer_1": ["street_f1", "street_f5", "street_f7"], "summer_2": ["street_f2", "street_f3", "street_f6"], "summer_3": ["street_f5", "street_f1", "street_f7"], "summer_4": ["street_f4", "street_f6", "street_f7"],
	"summer_5": ["street_m1", "street_m4", "street_m2"], "summer_6": ["street_m6", "street_m5", "street_m7"], "summer_7": ["street_m5", "street_m6", "street_m7"], "summer_8": ["street_m4", "street_m1", "street_m2"]}
## The skin of the crowd, between that of face and arms on its pages. Whoever takes their place is as light or dark as they, and halfway as yellow or red: some of the crowd are
## as orange as no face may be near by. A performer of the studio goes four fifths of the way. Nobody of the crowd is grey, so neither is their double.
const SKIN := {"summer_1": "c18e78", "summer_2": "c89780", "summer_3": "b47f60", "summer_4": "b78262", "summer_5": "cc9c86", "summer_6": "c38855", "summer_7": "c18654", "summer_8": "c4926e"}
const GREY := 0.12
## Pores and the shade between them swallow light too, a little less than cloth does.
const PALER := 1.25
## The weave and the folds in cloth.gdshader swallow light that the page of the crowd still has: a third in the sun, a little more in the shade.
const LIGHTER := 1.5
## How broad, tall and deep the crowd is drawn when nobody knows yet who will be whom: in the middle of the company.
const USUAL := {"f": Vector3(0.97, 0.965, 0.97), "m": Vector3(0.96, 0.985, 0.955), "": Vector3.ONE}

var sandbox
var main
var chatter := Chatter.new()
var most := MOST
var near := NEAR
var gone := GONE
var plain := PLAIN
var riding := RIDING
## id of the crowd: {one, actor, says, does, who}, and `seat` for whoever rides
var rows := {}
## Milliseconds that the last step() took, whether it made something and what: for tests/look_strangers.gd and tests/look_first.gd.
var took := 0.0
var made := false
var did := ""
var _company := {}	# id: Member
var _kept := {}	# id of the crowd: the Member who is their figure, or will be
var _next := 0.0
var _new := 1.0	# seconds in which nobody has seen anybody yet
var _eye := Vector3.INF
var _time := 0.0
var _fleet = null
var _people := []
var _tables: Array[Transform3D] = []	# the low ones, with a bowl on them for whoever eats there


class Member:
	var id := ""
	var sex := ""
	var figure: Wardrobe.Figure
	var actor: Actor
	var seat: Astride
	## How broad, tall and deep their body is as shares of the crowd's, see Stock.drawn().
	var tall := Vector3.ONE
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
		riding = CHEAP.riding
	elif Web.simple():
		most = WEB.most
		near = WEB.near
		gone = WEB.gone
		plain = WEB.plain
		riding = WEB.riding
	add_child(chatter)
	if main.parts.has("life"): chatter.setup(main.parts.life.crowd, CLOTHES)
	# Never seen. early.gd prepares the graphics card for whatever hangs in the tree.
	for clip: String in MEALS:
		for one: Node3D in [Meal.make(clip), _thing(clip)]:
			add_child(one)
			one.hide()
	if main.parts.has("finish"): _tables = main.parts.finish.finish.poses("low_table")
	# Women and men in turns, so that whoever comes early finds one of either.
	for i in 2 if cheap else 3 if Web.simple() else COMPANY.f.size():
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


func step(dt: float, eye: Vector3, people: Array, fleet = null) -> void:
	var from := Time.get_ticks_usec()
	_time += dt
	_next -= dt
	_new = 1.0 if not _eye.is_finite() or _eye.distance_to(eye) > 8.0 else maxf(_new - dt, 0.0)
	_eye = eye
	var here := {}
	var close := []
	_fleet = fleet
	_people = people
	var all := people + _riders(dt)
	for one in all:
		if not one.has("id") or one.clip not in DO and not one.has("bike"): continue
		var away: float = one.at.origin.distance_to(eye)
		if away > KNOWN: continue
		if has(one): rows[one.id].one = one
		here[one.id] = away
		close.append([away, one])
	close.sort_custom(func(a, b): return a[0] < b[0])
	for id in rows.keys(): if not here.has(id) or here[id] > gone + (8.0 if rows[id].get("pause", 0.0) > 0.0 else 0.0): _leave(id)
	for id in _kept.keys():
		if here.has(id): _kept[id].away = here[id]
		else: _lets_go(id)
	for row in close: if not _kept.has(row[1].id): _knows(row[1], row[0])
	made = false
	if rows.size() <= most and (_next <= 0.0 or _new > 0.0): _come(close, here)
	if not made: made = _prepare()
	for row in rows.values(): _go(row, dt)
	# The crowd is as tall and as broad as the company, and nobody of it changes size at the change.
	for one in people:
		if _kept.has(one.get("id")): one.tall = _kept[one.id].tall
		elif not one.has("tall"): one.tall = USUAL[_sex(_person(one))]
		one.at.basis = one.at.basis.orthonormalized().scaled_local(one.tall)
	chatter.step(dt, eye, people.filter(func(one): return not has(one)))
	took = (Time.get_ticks_usec() - from) / 1000.0


# Whoever is nearest and has no figure yet gets one, if need be that of somebody farther away.
func _come(close: Array, here: Dictionary) -> void:
	for row in close:
		var one: Dictionary = row[1]
		if row[0] > near: return
		if has(one) or not _may_change(one, row[0]) or not _who(one): continue
		if one.has("bike") and rows.values().filter(func(other): return other.has("seat")).size() >= riding: continue
		if rows.size() >= most:
			var far = null
			for id in rows: if here[id] > row[0] + 4.0 and rows[id].says <= 0.0 and (far == null or here[id] > here[far]) and _may_change(rows[id].one, here[id]): far = id
			if far == null: return
			_leave(far)
		if join(one):
			made = true
			did = "came"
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
	if one.has("bike"): return _mounts(member, one)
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
	if MEALS.has(one.clip): rows[one.id].meal = Meal.new(one.clip, actor, _tables, one.id)
	return true


func _leave(id) -> void:
	var actor: Actor = rows[id].actor
	if rows[id].says > 0.0: _resume(rows[id])
	if rows[id].has("seat"): rows[id].seat.give_back()
	if rows[id].has("meal"): rows[id].meal.clear()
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
	if row.has("seat"):
		_rides(row, dt)
		return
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
		actor.talking = one.clip in ["talk", "low_talk", "sit"] and chatter.turn(one) > 0.0 or one.clip == "serve" and sin(_time * 0.5 + one.id) > 0.55
	actor.global_transform = at
	if MEALS.has(one.clip):
		_eats(row, dt)
		return
	actor.sits(sits, one.phase)
	actor.step(dt)


# The crowd eats for ever. Here a meal has pauses: the chopsticks are laid down, the hands rest, and they look at who sits with them or at the street.
func _eats(row: Dictionary, dt: float) -> void:
	var one: Dictionary = row.one
	var actor: Actor = row.actor
	var how: Array = MEALS[one.clip]
	if one.phase < row.get("phase", 0.0) - 0.5: row.round = row.get("round", 0) + 1
	row.phase = one.phase
	# They come in the middle of a meal, for whoever is far away eats. Not all at one table stop at once.
	var now: int = (hash(one.id) % int(how[0]) + int(row.get("round", 0))) % (int(how[0]) + int(how[1])) - int(how[0])
	row.pause = (now + one.phase) / how[1] if now >= 0 else 0.0
	row.meal.step(one.phase if now < 0 else 0.0, dt, main.camera)
	if now < 0:
		if actor.doing() == how[2] and row.says <= 0.0: actor.look(null)
		actor.sits(DO[one.clip], one.phase)
		actor.step(dt)
		actor.lays(Transform3D.IDENTITY, 0.0)
		return
	# Who has the bowl in the hand only stops and looks about.
	if row.meal.held:
		if row.says <= 0.0: actor.look(_sees(row))
		actor.sits(DO[one.clip], 0.0)
		actor.step(dt)
		return
	actor.sits(how[2], row.pause)
	if row.says <= 0.0: actor.look(_sees(row))
	actor.step(dt)
	var one_: Dictionary = Gestures.table()[how[2]]
	var t: float = row.pause * (one_.hold[1] - one_.hold[0])
	actor.lays(one_.lies[2], clampf(minf((t - one_.lies[0]) / 0.22, (one_.lies[1] - t) / 0.22), 0.0, 1.0))


# Where somebody looks while they pause: at whoever sits with them, for a while past them, and back. null while they mind their hands.
func _sees(row: Dictionary) -> Variant:
	if row.pause < 0.16 or row.pause > 0.84: return null
	var at: Transform3D = row.one.at.orthonormalized()
	if row.pause < 0.42 or row.pause > 0.64:
		for other in _people:
			if is_same(other, row.one) or DO.get(other.clip, "") == "": continue
			var to: Vector3 = other.at.origin - at.origin
			if to.length() < 1.7 and to.normalized().dot(-at.basis.z) > 0.1: return other.at.origin + Vector3.UP * (1.0 if other.clip.begins_with("low") else 1.18)
	var side := -1.0 if (hash(row.one.id) + int(row.round)) % 2 else 1.0
	return at * Vector3(side * (3.5 if row.pause < 0.5 else 1.5), 1.35, -6.0)


# --- on scooters

# Whoever rides past now. addons/anka_world/streets/fleet.gd makes them up for each scooter and gives them no number of their own.
func _riders(dt: float) -> Array:
	if not _fleet or not riding: return []
	if _fleet.riders.any(func(one): return not one.has("id")): _number()
	var out := []
	for one in _fleet.riders:
		if not one.has("seat"): continue
		var at: Vector3 = one.at.origin
		if at.distance_squared_to(_eye) < KNOWN * KNOWN:
			var went: float = at.distance_to(one.was) if one.has("was") else INF
			if went < 3.0 and dt > 0.0: one.pace = lerpf(one.get("pace", went / dt), went / dt, 1.0 - exp(-8.0 * dt))
			one.was = at
			out.append(one)
	return out


# Which scooter somebody sits on, and where its sheet has their hips, hands and feet. Without that they stay as the crowd draws them.
func _number() -> void:
	var sheets := {}
	for v in main.traffic.vehicles: if _fleet._crew.has(v.id): sheets[v.id] = _fleet._sorts[v.kind.model].sheet
	for bike in _fleet._crew:
		for i in _fleet._crew[bike].size():
			var one: Dictionary = _fleet._crew[bike][i]
			if one.has("id"): continue
			one.merge({"id": -1000000 - ((hash(bike) & 0xffffff) * 2 + i), "bike": bike})
			var second: bool = one.clip.begins_with("pillion")
			var sheet: Dictionary = sheets.get(bike, {})
			var seat = sheet.get("pillion" if second else "rider")
			if not seat or not seat.has("hands") or not seat.has("feet"): continue
			one.sheet = sheet
			one.seat = Transform3D.IDENTITY
			# A pose that was made for no scooter of its own is moved until the hips fit. The figure needs the scooter itself.
			if not one.clip.contains("-"): one.seat.origin = (_fleet.HIP_BEHIND if second else _fleet.HIP) - Vector3(seat.hip[0], seat.hip[1], seat.hip[2])


func _mounts(member: Member, one: Dictionary) -> bool:
	var actor := member.actor
	actor.show()
	actor.process_mode = Node.PROCESS_MODE_INHERIT
	actor.figure.id = "stranger"
	actor.global_transform = one.at * one.seat
	actor.reset()
	actor.hold(null)
	member.seat.borrow(actor, one.get("pace", 9.0) < STOPS)
	if actor.figure.swing: actor.figure.swing.still()
	rows[one.id] = {"one": one, "actor": actor, "says": 0.0, "does": one.clip, "seat": member.seat}
	return true


func _rides(row: Dictionary, dt: float) -> void:
	var one: Dictionary = row.one
	var at: Transform3D = one.at * one.seat
	row.actor.global_transform = at
	# The few that are drawn whole have springs and a bar that turns.
	var car = _fleet.cars.get(one.bike) if _fleet else null
	if car and not car.visible: car = null
	row.seat.step(dt, {"at": at, "car": car, "sheet": one.sheet, "pillion": one.clip.begins_with("pillion"), "speed": one.get("pace", 9.0),
		"helmet": Color(one.tint, 1.0).linear_to_srgb() if one.helmet else null})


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
		did = member.id + " read"
		for person: String in CLOTHES:
			var outfit: String = CLOTHES[person][0]
			if _sex(person) == member.sex and outfit not in worn: worn.append(outfit)
		if not member.actor:
			# Read beside the game, then handed to the renderer one by one.
			if not worn.map(func(outfit): return wardrobe.ready(member.id, outfit)).all(func(all): return all): return false
			for outfit in worn: if not wardrobe.laid_out(member.id, outfit): return true
			did = member.id + " dressed"
			if not member.figure:
				member.figure = wardrobe.dress(member.id, {"outfit": worn[0]})
				return member.figure != null
			var figure := member.figure
			did = member.id + " walks"
			if Actor.learns(figure.skeleton): return true
			did = member.id + " stands"
			member.actor = Actor.new()
			add_child(member.actor)
			member.actor.setup(figure, main.town.footing.floor_height_at)
			member.seat = Astride.new()
			add_child(member.seat)
			if figure.build: member.tall = Wardrobe.Stock.drawn(member.sex, figure.build)
		else:
			# Every shoe is looked at once from below.
			did = "%s wears %d" % [member.id, member.done]
			wardrobe.wear(member.actor.figure, {"outfit": worn[posmod(-1 - member.done, worn.size())]})
			member.actor.shod()
			member.done += 1
			if member.ready(): _match(member)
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
	paint.albedo_color = Color(0.40, 0.24, 0.13) if eats else Color(0.42, 0.50, 0.50, 0.24)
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
		form.cap_top = eats
		form.material = paint
		one.mesh = form
		if eats: one.transform = Transform3D(Basis(Vector3.RIGHT, 1.15) * Basis(Vector3.BACK, x * 6.0), Vector3(x, 0.045, 0.075))
		out.add_child(one)
	return out


# As crowd.gdshader dyes them.
func _dye(figure: Wardrobe.Figure, one: Dictionary) -> void:
	var clothes: Array = CLOTHES[_person(one)]
	var tint: Color = one.get("tint", Color(1, 1, 1, 0))
	var dyed := func(name: String) -> Color:
		var cloth := Color(name).srgb_to_linear()
		for i in 3: cloth[i] = minf(cloth[i] * lerpf(1.0, tint[i] * 1.6, tint.a) * LIGHTER, 1.0)
		return cloth.linear_to_srgb()
	var top: Color = dyed.call(clothes[1])
	for row in [["top", top], ["trim", top.darkened(0.25)], ["shirt", top.lightened(0.5)], ["legs", dyed.call(clothes[2])], ["shoes", dyed.call(clothes[4])], ["print", 0], ["badge", Vector2.ZERO], ["stuff_top", 1], ["sole", Color(0.85, 0.85, 0.85)], ["leather", Color(0.05, 0.045, 0.042)], ["stuff_legs", clothes[3]]]: figure.paints[0].set_shader_parameter(row[0], row[1])
	if clothes.size() > 5: for key: String in clothes[5]: figure.paints[0].set_shader_parameter(key, clothes[5][key])
	_tans(figure, _person(one))


# The crowd's own pages are more orange than whoever takes their place. So the hue of both is between them already from far off: that of the one who is most like them. And what hangs or is tied
# of their hair is where that one has it.
func _match(member: Member) -> void:
	if not main.parts.has("life") or not member.figure.shape: return
	var people: Array = main.parts.life.crowd.people
	for who in people.size():
		var person: String = people[who].person
		if not LIKE.has(person): continue
		var primary := ""
		for id: String in LIKE[person]:
			if _company.has(id):
				primary = id
				break
		if primary != member.id: continue
		var near_: Vector3 = _skin(member.figure, person)[1]
		var hair: String = member.figure.shape + "_hair"
		var goal := Color(SKIN[person]).srgb_to_linear()
		var far := Vector3(goal.r, goal.g, goal.b)
		chatter.takes_after(who, near_ / far * goal.get_luminance() / Color(near_.x, near_.y, near_.z).get_luminance(),
				Wardrobe.Stock.loose(hair) if Wardrobe.Stock.has(hair) else null)


func _tans(figure: Wardrobe.Figure, person: String) -> void:
	if not figure.shape: return
	var skin := _skin(figure, person)
	figure.paints[1].set_shader_parameter("complexion", skin[0])
	figure.paints[0].set_shader_parameter("skin", Color(skin[1].x, skin[1].y, skin[1].z).linear_to_srgb())
	for paint in figure.paints: paint.set_shader_parameter("grey", minf(Wardrobe.Stock.facts(figure.shape).grey, GREY))


# What the skin of a head is multiplied with to stand for this figure of the crowd, and how it looks then.
func _skin(figure: Wardrobe.Figure, person: String) -> Array:
	var facts := Wardrobe.Stock.facts(figure.shape)
	var own := Color8(facts.tone[0], facts.tone[1], facts.tone[2])
	var goal := Color(SKIN[person]).srgb_to_linear()
	var from := own.srgb_to_linear()
	var light := goal.get_luminance() * PALER / from.get_luminance()
	var way := 0.8 if figure.source == "studio" else 1.0
	var much := Vector3.ONE
	for i in 3: much[i] = pow(light * sqrt(goal[i] / from[i] / light), way)
	return [much, Vector3(from.r, from.g, from.b) * much]
