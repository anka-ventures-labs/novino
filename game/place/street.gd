extends "res://place/arena.gd"
## A fight where the story has it, in the middle of the town. Camera, keys, wind and slow motion are the arena's. The floor is measured from the streets that
## are walked on, and nobody leaves the ring of free ground that data/novino/stages.json gives.
##
##   street.fight({"ground": [x, z, radius], "who": "varsity_jock", "waves": [3], "wind": 200.0, "barks": rows, "helpers": ["nam"]})
##   await street.over            true if the player won, false if they gave up after losing. Losing alone only asks again

signal over(won: bool)

const Ground := preload("res://addons/anka_world/walking/ground.gd")
const Actor := preload("res://place/actor.gd")
const GRID := 1.0
## Who stands at the two places of lessons, and within how many metres a place or somebody in the street counts for make_ready().
const LESSONS := {"old_village_shack": "chu_tam", "vinschool_yard": "student"}
const CLOSE := 70.0
const NEAR := 25.0
## So many people wait at most.
const MOST := 9
## For a fight that is called before its people are ready: milliseconds of a picture after which no further step toward them begins, and seconds after which it begins all the same.
const GATHERS := 5.0
const PATIENCE := 3.0
## The columns inside the ring, by their names in footing.blocks.
var _pillars := {}
var sandbox
var ground: Array
var retry := {}
var helpers := []
var _friends := {}       # id: Actor who waits to help
var _wanted := []
var _looks := 0
var _middle := Vector3.ZERO
## A narrow place adds half depth and yaw to [x, z, reach]. Its ring is a
## straight stretch between two semicircles, with this vector along it.
var _along := Vector3.ZERO
var _begins := Vector3.INF
var _barks := []
var _bark := 0.0
const DRILL_SECONDS := 30.0
const DRILL_CUES := ["jab", "cross", "hook", "well_done"]
const CUE_SECONDS := DRILL_SECONDS / 4.0
var _flow := 0
var _more := 0.0
var _tips := []
var _shown := 0.0
## Whether gather() waits for anybody. Without a screen no picture can be held, and a test that calls a fight finds it there at once.
var patient := DisplayServer.get_name() != "headless"
## Who is waited for now, in the words of Host.enter(), and for which call.
var _called := []
var _calls := 0
## Milliseconds that gather() and the beginning of the fight after it took of the last picture that they had, for tests.
var spent := 0.0


func join(owner_) -> void:
	sandbox = owner_
	keys = sandbox.main.hud.keys
	loc = sandbox.loc
	hud = sandbox.hud
	menu = sandbox.menu
	card = sandbox.card
	for lang in ["en", "vi"]: _words[lang] = JSON.parse_string(FileAccess.get_file_as_string("res://story/loc/ui_%s.json" % lang))
	menu.closed.connect(func():
		if state == "fight":
			get_tree().paused = false
			_mouse(true))
	camera.fov = 58.0
	camera.near = 0.06
	camera.far = 3000.0
	add_child(camera)
	_build_glass()
	_build_strip()


func _unhandled_input(event: InputEvent) -> void:
	if state:
		super(event)
		return
	if not (event is InputEventMouseButton or event is InputEventAction) or keys.pressed(event, "foot") != "strike": return
	if _called or sandbox.blocked() or sandbox.falling() or sandbox.main.state() != "foot": return
	if not sandbox.story.line.has_fact("sandbox.open") or sandbox.main.hud.dial.visible or sandbox.main.hud.guide.visible: return
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not Kit.hand.on: return
	var target := _before_me()
	if not target: return
	get_viewport().set_input_as_handled()
	_dares(target)


# Whoever is struck before the game has made them ready walks on until they are, and so does the player.
func _dares(target: Dictionary) -> void:
	if not await gather(_against(target)): return
	if sandbox.blocked() or sandbox.falling() or sandbox.main.state() != "foot": return
	var life = sandbox.main.parts.get("life")
	if target not in (sandbox.guards.people if target.has("post") else life.strollers.people if life else []): return
	if _challenge(target): press("strike")


# The nearest visible guard or walker in front of the player.
func _before_me() -> Dictionary:
	var at: Vector3 = sandbox.position()
	var front := Vector3.FORWARD.rotated(Vector3.UP, sandbox.main.yaw)
	var life = sandbox.main.parts.get("life")
	var target := {}
	var reach := 2.8
	for row in sandbox.guards.nearby(at, reach) + (life.strollers.people if life else []):
		var there: Vector3 = row.body if row.has("body") else row.at
		var gap := at.distance_to(there)
		if gap > reach or front.dot(there - at) < 0.3 * gap: continue
		if sandbox.main.town.footing.hit(at + Vector3.UP, there + Vector3.UP, 0.02) >= 0: continue
		target = row
		reach = gap
	return target


# The same fight as a mission, with one of them. The town is paused, so the original can wait offstage.
func _challenge(target: Dictionary) -> bool:
	var at: Vector3 = sandbox.position()
	var life = sandbox.main.parts.get("life")
	var guard := target.has("post")
	var there: Vector3 = target.at if guard else target.body
	var how := _against(target)
	var role: String = how.who
	var offence: String = "bql_guards.attack" if guard else {"adult_resident": "adult_residents.strike", "student": "students.prefect_or_guard"}.get(role, "rivals.guard_or_boulevard")
	# The last taunt counts three of them, and here is only one.
	if not guard: how.barks = [sandbox.shout("combat_barks", {"student": "student_react", "adult_resident": "adult_resident_react"}.get(role, "rival_taunt"), role, 3)]
	if not fight(how): return false
	if guard: sandbox.guards.take(target)
	else: life.hush(there, 0.8)
	var seen: bool = guard or role == "adult_resident" or sandbox.guards.sees(at)
	sandbox.heat.report_offence(offence, at, seen, sandbox.story.outfit, sandbox.now_s)
	hud.set_heat(sandbox.heat.level())
	return true


func _against(target: Dictionary) -> Dictionary:
	var guard := target.has("post")
	var there: Vector3 = target.at if guard else target.body
	var middle: Vector3 = sandbox.position().lerp(there, 0.5)
	return {"ground": [middle.x, middle.z, 6.0], "waves": [1], "who": target.who if guard else sandbox.role_of(target), "challenged": there, "guard": guard, "lies": {"brick": [2.2, 1.6]}}


## To be awaited before fight(): makes everybody ready who stands up in its first wave, a few milliseconds in each picture, while the town goes on. It is done at once if they are, as nearly
## always. Before, a fight in the first seconds of a game or right after another one made them on the spot, and one picture took up to two seconds. False if stop() came between.
func gather(how: Dictionary) -> bool:
	spent = 0.0
	if not patient or not Host.ready_to_fight(): return true
	_plays(how)
	var rows: Array = [_me()] + _roster().slice(0, rules.waves[0])
	var friends: Array = how.get("helpers", [])
	_calls += 1
	var call := _calls
	_called = rows
	var until := Time.get_ticks_msec() + int(PATIENCE * 1000.0)
	while not _gathered(rows, friends) and Time.get_ticks_msec() < until:
		await get_tree().process_frame
		if call != _calls or not is_inside_tree(): return false
		var from := Time.get_ticks_usec()
		while make_ready(rows) and Time.get_ticks_usec() - from < GATHERS * 1000.0: pass
		if soon and soon.has_ready(rows): _befriends(friends)
		spent = (Time.get_ticks_usec() - from) / 1000.0
	_called = []
	return true


## Whether a fight is called and waits for its people.
func gathers() -> bool: return not _called.is_empty()


func _gathered(rows: Array, friends: Array) -> bool:
	return soon != null and soon.has_ready(rows) and friends.all(func(id: String) -> bool: return _friends.has(id))


## `waves` are counts of `who`, or lists of ids for a mixed one. `lead` stands in the first wave with more wind and gets up `lead_rounds` times.
func fight(how: Dictionary) -> bool:
	var began := Time.get_ticks_usec()
	clear()
	var new := _opened()
	if not new: return false
	host = new
	room = "street"
	_plays(how)
	ground = how.ground
	wave = 0
	_cut = Node3D.new()
	add_child(_cut)
	_middle = _down(Vector3(ground[0], 0, ground[1]))
	_along = Vector3.RIGHT.rotated(Vector3.UP, ground[4]) if ground.size() == 5 else Vector3.ZERO
	if sandbox.strangers: sandbox.strangers.clear()
	_floor()
	host.camera = camera
	host.voices = _sounds()
	host.settings.merge(menu.settings, true)
	host.teach(sandbox.story.learned.keys())
	var from: Vector3 = _begins if _begins.is_finite() else sandbox.position()
	_begins = from
	var out := (from - _middle) * Vector3(1, 0, 1)
	if _along:
		# Square up along the paving, on the side from which the player came.
		out = _along * (1.65 if out.dot(_along) >= 0.0 else -1.65)
	var at := _beside(_down(_middle + out.limit_length(maxf(ground[2] - 2.0, 1.0))))
	var way := (_middle - at) * Vector3(1, 0, 1)
	var facing := atan2(way.x, way.z) if way.length() > 0.5 else 0.0
	# What the lessons in the yard are good for: more breath, a combo that fills sooner and a heavier bat.
	host.enter("player", at, facing, 0, {"config": _me()[1].config, "wind": Host.PLAYER_WIND * sandbox.story.trained("pe", "wind_multiplier")})
	host.impact = sandbox.story.trained("physics", "impact_multiplier")
	host.beaten.connect(func(_who): _count())
	host.player_down.connect(_lost)
	hud.mode("fight")
	hud.aside(true)
	hud.visible = true
	hud.set_slot(1)
	hud.set_flow(0)
	host.set_style(style if sandbox.knows_style(style) else "boxing")
	host.equip(how.get("hold", held))
	for kind in how.get("lies", {}):
		var there: Array = how.lies[kind]
		_lay(kind, _down(_middle + Vector3(there[0], 0, there[1])) + Vector3.UP * 0.1)
	_next_wave()
	_allies(how.get("helpers", []))
	_barks = how.get("barks", []).duplicate()
	_bark = 1.2
	_flow = 0
	_more = 0.0
	_shown = 0.0
	_tips = [] if how.has("drill") else _new_keys()
	if how.has("boss"): hud.say(how.boss, 4.0)
	if how.has("drill"):
		host.ai = false
		if how.has("timed"): _shown = sandbox.story.counters.get("m1.training", 0.0)
		_coach()
	# In the drill and pier duel the opponent was directly behind the player’s head.
	yaw = facing + PI + (0.58 if how.has("drill") or (how.has("lead") and rules.waves == [1]) else 0.0)
	pitch = -0.14
	_focus = host.player.global_position + Vector3.UP * 1.4
	_boom.reset()
	# The town is drawn from there before the next _process(). Where the camera was left is anywhere, and the town let go of its sections here and hung them in again, for 50 ms in each of the next 18 pictures.
	_look(0.0)
	state = "fight"
	# The regular walk layout stops while this camera is current. Clear its last plates now.
	sandbox.layout()
	camera.make_current()
	_mouse(true)
	spent += (Time.get_ticks_usec() - began) / 1000.0
	return true


func _plays(how: Dictionary) -> void:
	retry = how
	rules = {"role": how.get("who", "varsity_jock"), "waves": how.waves.map(func(w): return w.size() if w is Array else int(w)), "wind": how.get("wind", 210.0)}


func _me() -> Array: return ["player", {"config": sandbox.senior()}]


# One small step in a picture while nobody fights, from the title on. Strangers have their own, and no picture has both.
func _readies() -> void:
	if _called: return
	if state:
		super()
		return
	if Web.simple() and not sandbox.started: return
	if sandbox.strangers.made:
		_rests = 0.0
		return
	if _looks % 5 == 0: _wanted = _expected()
	_looks += 1
	if make_ready(_wanted): return
	if soon and soon.has_ready(_wanted): _befriends(sandbox.missions.next_fight().get("helpers", []))


## Who may fight next, the likeliest first, in the words of Host.enter(): the player, whom the story has next, a teacher who is close, and whoever could be struck in the
## street from here.
func _expected() -> Array:
	var out := [_me()]
	var later := []
	var next: Dictionary = sandbox.missions.next_fight()
	if next:
		_plays(next)
		later = _roster()
		out += later.slice(0, rules.waves[0])
		later = later.slice(rules.waves[0])
	if not sandbox.started: return out
	var at: Vector3 = sandbox.position()
	for place: String in LESSONS: if sandbox._frame(place).origin.distance_to(at) < CLOSE: out.append([LESSONS[place], {}])
	if sandbox.story.line.has_fact("sandbox.open"):
		var near := []
		for row: Dictionary in sandbox.guards.people: if row.rest <= 0: near.append([row.at.distance_to(at), row.who])
		if sandbox.main.parts.has("life"): for one: Dictionary in sandbox.main.parts.life.strollers.people: near.append([one.at.origin.distance_to(at), one])
		near = near.filter(func(row: Array) -> bool: return row[0] < NEAR)
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var roles := {}
		for row: Array in near: if roles.size() < 2: roles[row[1] if row[1] is String else sandbox.role_of(row[1])] = true
		for role: String in roles: out.append([role, {}])
	return (out + later).slice(0, 3 if Web.simple() else MOST)


# The friends of a fight are actors, for they only help.
func _befriends(ids: Array) -> void:
	for id: String in ids:
		if _friends.has(id): continue
		var has: int = sandbox._wardrobe.brings(id)
		if has == Host.Wardrobe.ALL: _friends[id] = _friend(id)
		return
	for id: String in _friends.keys():
		if id in ids: continue
		_friends[id].queue_free()
		_friends.erase(id)


func _friend(id: String) -> Actor:
	var who := Actor.new()
	add_child(who)
	who.setup(sandbox._wardrobe.dress(id), sandbox.main.town.footing.floor_height_at)
	who.hide()
	who.process_mode = PROCESS_MODE_DISABLED
	return who


func clear() -> void:
	for one in helpers: if is_instance_valid(one.who): one.who.queue_free()
	helpers.clear()
	var was: bool = hud.visible
	super()
	hud.visible = was


func stop() -> void:
	_calls += 1
	_called = []
	clear()
	_begins = Vector3.INF


## Where the player stands, for the map, the streets and the end.
func stands() -> Vector3: return host.player.global_position if host and host.player else sandbox.main.walker.body


func _down(at: Vector3) -> Vector3:
	var y: float = sandbox.main.town.footing.floor_height_at(at)
	return Vector3(at.x, y if is_finite(y) else 0.0, at.z)


# What feet, bodies and thrown bats rest on: the streets' own heights, metre by metre, and a ring that only feet notice.
func _floor() -> void:
	var r := ceili(float(ground[2])) + 3
	var faces := PackedVector3Array()
	var high := {}
	for x in range(-r, r + 1): for z in range(-r, r + 1): high[Vector2i(x, z)] = _down(_middle + Vector3(x, 0, z) * GRID)
	for x in range(-r, r): for z in range(-r, r):
		var a: Vector3 = high[Vector2i(x, z)]
		var b: Vector3 = high[Vector2i(x + 1, z)]
		var c: Vector3 = high[Vector2i(x + 1, z + 1)]
		var d: Vector3 = high[Vector2i(x, z + 1)]
		faces.append_array([a, b, c, a, c, d])
	var body := StaticBody3D.new()
	body.collision_layer = Host.SCENERY
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = ConcavePolygonShape3D.new()
	shape.shape.backface_collision = true
	shape.shape.set_faces(faces)
	body.add_child(shape)
	_cut.add_child(body)
	var reach: float = ground[2]
	# The street ring has its own physics world. Include the same walls for
	# ordinary footwork and for bodies carried by the force of a blow.
	if sandbox.main.get("fences"):
		sandbox.main.fences.boxes(_middle, reach + 1.0, func(at: Vector3, size: Vector3, yaw: float):
			_solid(size, at, Host.EDGE)
			_cut.get_child(-1).rotation.y = yaw)
	var radius := reach
	if _along:
		radius = ground[3]
		host.breadth = radius
		host.spine_a = _middle * Vector3(1, 0, 1) - _along * (reach - radius)
		host.spine_b = host.spine_a + _along * (2.0 * (reach - radius))
	for i in 20:
		var turn := TAU * i / 20.0
		var centre := _middle
		var width := TAU * (radius + Host.THICK) / 20.0 + 0.4
		if _along:
			if i % 10 == 0: width += 2.0 * (reach - radius)
			else: centre += _along * (reach - radius) * signf(sin(turn))
			turn += ground[4]
		_solid(Vector3(width, 5, Host.THICK), centre + Vector3(sin(turn), 0, cos(turn)) * (radius + Host.THICK * 0.5) + Vector3.UP * 1.5, Host.EDGE)
		_cut.get_child(-1).rotation.y = turn
	_columns()


# What stands inside the ring, where a place has columns. Elsewhere nothing does (tests/find_stages.gd). A column is round, so whoever runs into one slides past it.
func _columns() -> void:
	_pillars.clear()
	if not retry.get("pillars", false): return
	var blocks: Dictionary = sandbox.main.town.footing.blocks
	for id in blocks:
		var b: Dictionary = blocks[id]
		if ((b.at - _middle) * Vector3(1, 0, 1)).length() > float(ground[2]) + 1.0: continue
		_pillars[id] = b
		_solid(b.size, b.at, Host.SCENERY)
		var body: Node3D = _cut.get_child(-1)
		body.rotation.y = b.get("rotation", 0.0)
		if b.size.y < 3.0 or absf(b.size.x - b.size.z) > 0.05: continue
		var shape: CollisionShape3D = body.get_child(0)
		shape.shape = CylinderShape3D.new()
		shape.shape.radius = b.size.x * 0.5 - 0.02
		shape.shape.height = b.size.y


# A place beside the columns for somebody who would come on in one: a little nearer to the middle.
func _beside(spot: Vector3) -> Vector3:
	for i in 12:
		if _pillars.values().all(func(b): return Ground.inside(b, spot, 0.45) <= 0.0): break
		spot = _down(spot.move_toward(_middle, 0.3))
	return spot


func _role(of_wave: int, i: int) -> String:
	var row = retry.waves[of_wave]
	return row[i] if row is Array else rules.role


func _who(of_wave: int, i: int) -> Dictionary:
	var out := super(of_wave, i)
	if of_wave == int(retry.get("lead_wave", 0)) and i == 0 and retry.has("lead"):
		out.merge({"wind": retry.get("lead_wind", rules.wind * 1.5), "rounds": retry.get("lead_rounds", 2)}, true)
	if retry.has("prop"): out.prop = retry.prop
	return out


func _next_wave() -> void:
	var many: int = rules.waves[wave]
	var at := host.player.global_position
	var out := (_middle - at) * Vector3(1, 0, 1)
	var ahead := out.normalized() if out.length() > 0.5 else Vector3.FORWARD
	for i in many:
		var turn := (float(i) - (many - 1) * 0.5) * (0.62 if many < 6 else 0.5)
		var way := ahead.rotated(Vector3.UP, turn)
		var spot := at + way * (2.8 if many == 1 else 3.6)
		if retry.has("challenged"): spot = retry.challenged
		if wave: spot = _middle + (_middle + way * float(ground[2]) * 0.8 - _middle)
		if _along:
			# Fan out through the open bay. The flanks stay short of both rows
			# of pillars and the second wave enters opposite the player.
			var side := 1.0 if out.dot(_along) >= 0.0 else -1.0
			var rank := float(i) - (many - 1) * 0.5
			spot = _middle + _along * side * (1.95 - absf(rank) * 0.98) + _along.cross(Vector3.UP) * rank * 1.1
		var from := (spot - _middle) * Vector3(1, 0, 1)
		spot = _beside(_down(_middle + from.limit_length(float(ground[2]) - 0.8)))
		var to := at - spot
		host.enter(_role(wave, i), spot, atan2(to.x, to.z), 1, _who(wave, i))
	_count()


# Friends who fight along: each takes on whoever is furthest from the player, one after the other.
func _allies(ids: Array) -> void:
	for i in ids.size():
		var who: Actor = _friends[ids[i]] if _friends.has(ids[i]) else _friend(ids[i])
		_friends.erase(ids[i])
		who.show()
		who.process_mode = PROCESS_MODE_INHERIT
		var turn := TAU * (i + 0.5) / ids.size()
		who.global_position = _beside(_down(_middle + Vector3(sin(turn), 0, cos(turn)) * (float(ground[2]) - 1.2)))
		if ids[i] == "chi": who.hold(Host.Prop.make("bat"), "right")
		helpers.append({"who": who, "id": ids[i], "on": null, "rest": 3.0 + 2.5 * i})


func _assist(dt: float) -> void:
	for one in helpers:
		var who: Actor = one.who
		one.rest -= dt
		var foe = one.on
		if foe == null or not is_instance_valid(foe) or foe.beaten:
			one.on = null
			if one.rest <= 0.0 and host.standing().size() > 2:
				var far := 0.0
				for g in host.standing():
					if helpers.any(func(h): return h.on == g) or g.wind > rules.wind * 1.2: continue
					var gap: float = g.global_position.distance_to(host.player.global_position)
					if gap > far:
						far = gap
						one.on = g
		else:
			var way: Vector3 = (foe.global_position - who.global_position) * Vector3(1, 0, 1)
			if way.length() > 1.15:
				var to := _down(who.global_position + way.normalized() * minf(3.4 * dt, way.length() - 1.1))
				who.global_transform = Transform3D(Basis.looking_at(way), to)
			elif one.rest <= 0.0:
				who.act("raise_bat" if one.id == "chi" else "punch")
				host.knocked(foe, way.normalized() * 90.0, true)
				one.on = null
				one.rest = 9.0
		who.look(host.player.global_position + Vector3.UP * 1.5)
		who.step(dt)


# Combos count the engine's points. PE adds its share on top, in whole points.
func _count_flow() -> void:
	var combo = host.fight.combo
	if combo.flow > _flow:
		_more += (combo.flow - _flow) * (sandbox.story.trained("pe", "flow_multiplier") - 1.0)
		combo.flow = mini(host.fight.FULL, combo.flow + int(_more))
		_more -= int(_more)
		if combo.flow != hud._flow: hud.set_flow(combo.flow)
	elif combo.flow < _flow: _more = 0.0
	_flow = combo.flow


# The keys of a first fight, and that of the styles once there is a second one. Each is shown for one fight only.
func _new_keys() -> Array:
	var line = sandbox.story.line
	var ids := []
	if not line.has_fact("shown.fight"):
		line.set_fact("shown.fight")
		ids = ["strike", "counter", "dodge", "heavy", "prop"]
	elif not line.has_fact("shown.styles") and STYLES.filter(sandbox.knows_style).size() > 1:
		line.set_fact("shown.styles")
		ids = ["styles"]
	var of := {"styles": "style", "prop": "grab"}
	return ids.map(func(id): return {"key": _pair("help." + id, "[%s] " % cap(of.get(id, id))), "id": of.get(id, id)})


# What lies in reach, and one lesson. How the fight stands is said at the top.
func _show_reach() -> void:
	var there = host.within_reach()
	var rows := [{"key": _pair("prop." + there.get_meta("prop"), "[%s] " % cap("grab")), "id": "grab"}] if there else []
	if host.player.prop and host.player.prop.kind == "brick":
		hud.show_prompts([{"key": _pair("help.prop", "[%s] " % cap("grab")), "id": "grab"}])
		return
	# One key at a time, or they would hide the fight.
	hud.show_prompts(rows + _tips.slice(int(_shown / 3.0), int(_shown / 3.0) + 1))


func _standing() -> String:
	if retry.has("timed"): return "0:%02d" % ceili(DRILL_SECONDS - _shown)
	return "" if retry.has("drill") else super()


func _won() -> void:
	state = "won"
	host.finish()
	hud.hush()
	_end(true)


func _lost() -> void:
	if state != "fight": return
	state = "lost"
	host.finish()
	hud.hush()
	card.show_bout(false, retry.get("title", "arena.title"), "fail.fight.title", "fail.fight.text", 3600.0)
	hud.aside(false)
	_offers([{"key": "fail.retry", "id": "again"}, {"key": {"en": "[Esc] " + _words.en["hud.prompt.leave"].trim_prefix("[E] "), "vi": "[Esc] " + _words.vi["hud.prompt.leave"].trim_prefix("[E] ")}, "id": "skip"}])


func _end(won: bool) -> void:
	var at := stands()
	if retry.has("challenged"):
		if retry.guard:
			sandbox.guards.give_back(retry.challenged, won)
			if won: sandbox.heat.report_offence("bql_guards.guard_down", at, true, sandbox.story.outfit, sandbox.now_s)
		else: sandbox.main.parts.life.hush()
	stop()
	sandbox.fought(at)
	over.emit(won)


func press(id: String) -> void:
	match id:
		"again":
			if state == "lost" and not _called:
				if not await gather(retry) or state != "lost": return
				card.dismiss()
				hud.clear_prompts()
				fight(retry)
		"skip":
			if state == "lost" and not _called:
				card.dismiss()
				hud.clear_prompts()
				_end(false)
			elif state == "fight": press("settings")
		"boxing", "muay_thai", "wing_chun": if sandbox.knows_style(id): super(id)
		"style":
			for i in range(1, STYLES.size()):
				var next: String = STYLES[(STYLES.find(host.style) + i) % STYLES.size()]
				if not sandbox.knows_style(next): continue
				super(next)
				break
		"hold": pass
		_: super(id)


# The pausable street clock counts play, including time spent finding the rhythm.
func _coach() -> void:
	# Praise gets a full turn before the mission stinger replaces the HUD.
	hud.say(retry.drill[DRILL_CUES[int(_shown / CUE_SECONDS)]])


func _physics_process(dt: float) -> void:
	if not host: return
	super(dt)
	if state != "fight": return
	var before := _shown
	_shown += dt
	_count_flow()
	if retry.has("timed"):
		if _shown + 0.000001 >= DRILL_SECONDS:
			sandbox.story.counters.erase("m1.training")
			_won()
			return
		sandbox.story.counters["m1.training"] = _shown
		if int(before / CUE_SECONDS) != int(_shown / CUE_SECONDS): _coach()
	_assist(dt)
	_bark -= dt
	# The story's own line waits while others are still shouting: a full queue would drop it.
	if _bark <= 0.0 and _barks and hud._lines.size() < hud.QUEUE:
		hud.bark(_barks.pop_front())
		_bark = 7.0


# The arm normally keeps at least 48 cm behind its focus, even if that puts
# the eye inside a column. Clip the final offset from the fighter as well
# and look over their head when there is no room behind their shoulder.
func _look(real: float) -> void:
	super(real)
	if not _pillars: return
	var head: Vector3 = host.player.global_position + Vector3.UP * 1.38
	var start := Vector2(head.x, head.z)
	var end := Vector2(camera.position.x, camera.position.z)
	var reach := 1.0
	for b: Dictionary in _pillars.values():
		if b.size.y < 3.0: continue
		var cut := Geometry2D.segment_intersects_circle(start, end, Vector2(b.at.x, b.at.z), b.size.x * 0.5 + 0.1)
		if cut >= 0.0: reach = minf(reach, cut)
	camera.position = head.lerp(camera.position, reach)
	var lift := 1.0 - smoothstep(0.45, 1.6, start.distance_to(end) * reach)
	camera.position.y += lift
	camera.rotate_object_local(Vector3.RIGHT, -0.55 * lift)


# The arena asks its boxes. Here the walls of the town answer, and the fences round its schools and gardens.
func _open(at: Vector3) -> bool:
	if at.y <= _middle.y - 0.6 or sandbox.main.town.footing.hit(_focus, at, 0.12) >= 0: return false
	# Nor into a column or behind one.
	for b: Dictionary in _pillars.values(): if b.at.y + b.size.y * 0.5 > 1.3 + _middle.y and Ground.crosses(b, _focus, at, 0.14): return false
	var on_foot = sandbox.main.parts.get("shoulder")
	return not (on_foot and on_foot.fences and on_foot.fences.between(_focus, at))
