extends Node3D
## Hosts every step of story/missions.json: who stands at the mark, what can be done there, what is said and when it counts. Each step is one function
## named after it. It begins when the step does and waits in between, and a load, a skip or the next step ends it. What people say is Neon's,
## in story/activities.json and the dialogue files.
##
##   missions.tick(dt)      from sandbox.gd while the player is free
##   missions.goal()        where the marker stands now, or an infinite vector for the mark of the step

signal ticked

const Colonnade := preload("res://place/colonnade.gd")
const Actor := preload("res://place/actor.gd")
const Things := preload("res://place/things.gd")
const FLAT := Vector3(1, 0, 1)
const EVO := "res://assets/bikes/vinfast_evo200"
## Where a talk of the story is held.
const TALKS := {"my.hire": "haiau_cafe", "chi.bat": "haiau_2", "trang.card": "vinuni_arches", "m1_chu_tam_meet": "old_village_shack",
	"m4_duc_showdown": "sapphire_court", "chu_tam_wingchun_unlock": "old_village_shack"}
## Where somebody of a mission stands whom the script names without a place.
const MARKS := {"chu_tam": "old_village_shack", "chi": "haiau_2", "trang": "vinuni_arches", "my": "haiau_cafe", "nam": "vincom_bay"}
## Who stands up in each fight of the story, by its step, in the words of place/street.gd. They are here so that place/street.gd can make them ready before.
const FIGHTS := {
	"pe_class": {"who": "student", "waves": [1]},
	"spar_tam": {"who": "chu_tam", "waves": [1], "wind": 1e6},
	"patio_brawl": {"who": "varsity_jock", "waves": [3], "wind": 190.0, "lies": {"stick": [1.6, 1.2]}},
	"scrap_ringers": {"who": "varsity_jock", "waves": [4], "wind": 200.0, "lies": {"brick": [1.8, 1.4]}},
	"defeat_duc": {"who": "varsity_jock", "waves": [["duc", "varsity_jock", "varsity_jock", "varsity_jock"]], "wind": 210.0, "lead": "duc", "lead_wind": 300.0, "lead_rounds": 2},
	"brawl_crew": {"who": "haiau_rider", "waves": [["tu", "haiau_rider", "haiau_rider"], 3], "wind": 190.0, "lead": "tu", "lead_wind": 300.0, "lead_rounds": 2},
	"brawl_vinuni": {"who": "vinuni_bro", "waves": [3, 2], "wind": 240.0, "pillars": true},
	"brawl_fountain": {"who": "vinuni_bro", "waves": [["long", "vinuni_bro", "vinuni_bro"], 3], "wind": 240.0, "lead": "long", "lead_wind": 280.0, "lead_rounds": 2},
	"raid_saobien": {"who": "villa_prefect", "waves": [3, 3], "wind": 220.0},
	"clear_gate": {"who": "villa_prefect", "waves": [4], "wind": 240.0},
	"sand_brawl": {"who": "villa_prefect", "waves": [5, 5], "wind": 230.0, "helpers": ["tu", "chi", "chu_tam"]},
	"confront_khanh": {"who": "khanh", "waves": [1], "wind": 320.0, "lead": "khanh", "lead_wind": 320.0, "lead_rounds": 2},
}
const COACH := {"jab": "jab", "cross": "cross", "hook": "hook"}

var sandbox
var story
var words := {}
var people := {}
var things := {}
var _key := ""
var _run := 0
# The prefect must still be running when Continue returns to the school.
var snitch := {}
var _goal := Vector3.INF
var _progress := []
var _dt := 0.0
var _parked := ""
var parked_vf9 := Transform3D.IDENTITY


func setup(host) -> void:
	sandbox = host
	story = host.story
	words = JSON.parse_string(FileAccess.get_file_as_string("res://story/activities.json")).missions
	if sandbox.wheels: sandbox.wheels.parked.connect(func(id): _parked = id)


func clear() -> void:
	_run += 1
	_key = ""
	_goal = Vector3.INF
	_progress = []
	sandbox.player_holds("")
	for one in people.values(): one.queue_free()
	for one in things.values(): one.queue_free()
	people.clear()
	things.clear()
	if sandbox.spots: sandbox.spots.clear("m.")
	if sandbox.wheels and sandbox.wheels.has_method("beacon"): sandbox.wheels.beacon(null)


func goal() -> Vector3:
	# Classes have separate desks. The yard centre can offer a different class.
	var activity: String = {"pe_class": "life.pe", "barista_shift": "life.barista"}.get(_key.get_slice("/", 1), "")
	if activity and sandbox.spots.rows.has(activity): return sandbox.spots.rows[activity].at
	return _goal


func progress() -> Array: return _progress


# The projector is directly above a blind wall. Lead the existing marker
# through the wide gate and around the stair cheek, in either direction.
# Use the walker's side of each barrier so a save or a detour needs no state.
func lobby_marker(destination: Vector3) -> Vector3:
	var hall = sandbox.main.parts.lobby
	var here: Vector3 = sandbox.position()
	var p: Vector3 = hall.inside(here)
	var leaving := _key.ends_with("/exit_plaza")
	if not hall.within(here):
		return destination if leaving else hall.spot(0, -1.5)
	var gate: float = hall.data.lanes[0].x
	# The stair wraps back towards the door. The benches along the glass
	# are directly beside it, but on the public side of the return fence.
	var stair_side := p.x < -8.0 and p.z < -3.95
	if leaving:
		if p.z < hall.data.edge and p.x > -9.55: return hall.spot(-10.2, -10.9, hall.data.up)
		if p.x < -9.35 and p.z < -5.0: return hall.spot(-10.2, -4.45)
		if stair_side and p.z > -6.6: return hall.spot(-8.6, -7.2) if p.x > -9.1 else hall.spot(-8.55, -4.7)
		if p.z <= hall.data.gates and absf(p.x - gate) > 0.3: return hall.spot(gate, -7.1)
		if p.z < -4.7: return hall.spot(gate, -4.0)
		return hall.spot(0, 1.0)
	if not story.counters.has("m10.lobby"): return destination
	# The same at the top: well onto the gallery before turning to the projector.
	if p.z <= hall.data.edge: return hall.spot(-10.2, -11.1, hall.data.up) if p.x < -9.35 and p.z > -10.75 + 0.5 * (p.x + 10.2) else destination
	if stair_side and p.x < -9.35:
		# Before the cheek, first over to the stair. The line leans, so that nobody who climbs at an angle crosses it again: a straight one
		# sent them down and up again on the first step.
		if p.z > -5.2 and p.x > -9.6 - 0.5 * (p.z + 5.2): return hall.spot(-10.25, -4.7)
		return hall.spot(-10.2, -11.1, hall.data.up)
	if stair_side and (p.x <= -8.4 or p.z > hall.data.gates):
		return hall.spot(-8.7, -4.55) if p.z < -5.1 else hall.spot(-10.25, -4.7)
	if p.z > hall.data.gates and absf(p.x - gate) > 0.3: return hall.spot(gate, -4.5)
	if p.z > -6.8 and absf(p.x - gate) < 0.4: return hall.spot(gate, -7.4)
	return hall.spot(-8.9, -7.0)


func tick(dt: float) -> void:
	_dt = dt
	var step: Dictionary = story.current_step()
	var key: String = story.line.current_step_key() if step else ""
	if key != _key:
		clear()
		_key = key
		if step:
			var mark: Dictionary = step.get("mark", {})
			if mark.has("who"): _goal = point(MARKS[mark.who])
			if has_method("_" + step.id): call("_" + step.id)
	var eye: Vector3 = sandbox.position() + Vector3.UP * 1.55
	for id in people:
		var who: Actor = people[id]
		if id == "chi" and step.get("id") == "getaway_vf7":
			var vehicle = sandbox.main.ride.car
			var seats: Array = vehicle.sheet.get("cabin", {}).get("seats", [])
			if seated() and seats.size() > 1 and (sandbox.main.ride.folder == sandbox.wheels.VF7 or who.has_meta("getaway")):
				var seat: Array = seats[1]
				who.global_transform = vehicle.global_transform.translated_local(Vector3(seat[0], 0.2, seat[2]))
				who.sits("chair")
				who.step(dt)
				continue
			if who.doing() == "chair":
				var beside: Vector3 = sandbox.main.town.footing.standing(who.global_transform * Vector3(1.4, 0, 0))
				who.rest()
				if beside.is_finite(): who.global_position = beside
		who.look(eye if who.global_position.distance_to(eye) < 7.0 else null)
		who.step(dt)
	ticked.emit()


# --- small words the steps are written in. Those that wait say false when the step is over meanwhile

func point(place) -> Vector3:
	if place is Vector3: return place
	return sandbox._frame(place).origin


## A place's stage: x to its right, z towards its camera side.
func at(place: String, x: float, z: float) -> Vector3: return sandbox.scenes._ground(sandbox.scenes.frame(place) * Vector3(x, 0, z))


func gap(to: Vector3) -> float: return ((sandbox.position() - to) * FLAT).length()


func seated() -> bool: return sandbox.main.state() == "car"


## Off the scooter or out of the car, beside it. Whoever arrives at speed stops first, or they would have to stay in the seat.
func on_foot() -> void:
	if not seated() or sandbox.main.ride.in_flight(): return
	sandbox.main.ride.driver.drive.stop()
	var beside: Vector3 = sandbox.main.ride.leave()
	if beside.is_finite(): sandbox.main.walker.place(beside)


func person(id: String, spot: Vector3, faces: Vector3, role := "", gesture := "") -> Actor:
	if people.has(id): return people[id]
	var who := Actor.new()
	add_child(who)
	who.setup(sandbox._wardrobe.dress(role if role else id, {}, people.size()), sandbox.main.town.footing.floor_height_at)
	var free: Vector3 = sandbox.main.stands_at(spot)
	who.global_position = free if free.is_finite() and free.distance_to(spot) < 3.0 else spot
	var way := (faces - who.global_position) * FLAT
	if way.length() > 0.01: who.global_basis = Basis.looking_at(way)
	if gesture: who.act(gesture, 1e6)
	people[id] = who
	return who


func thing(id: String, kind: String, spot: Vector3, yaw := 0.0, more := {}) -> Node3D:
	var out := Things.make(kind, more)
	if not out: return null
	add_child(out)
	out.global_transform = Transform3D(Basis(Vector3.UP, yaw), spot)
	if things.has(id): things[id].queue_free()
	things[id] = out
	return out


func later(run: int) -> bool:
	await ticked
	return run == _run


func rest(run: int, seconds: float) -> bool:
	while seconds > 0.0:
		await ticked
		if run != _run: return false
		seconds -= _dt
	return true


func near(run: int, place, r: float) -> bool:
	var spot := point(place)
	while gap(spot) > r:
		await ticked
		if run != _run: return false
	return true


## Waits until the player has done something at a place.
func press(run: int, id: String, spot, r: float, label, vars := {}, more := {}) -> bool:
	var did := [false]
	sandbox.spots.offer("m." + id, spot, r, label, func(): did[0] = true, vars, {"first": true}.merged(more, true))
	while not did[0]:
		await ticked
		if run != _run: return false
	sandbox.spots.drop("m." + id)
	return true


func talk(run: int, rows: Array, where = "", stands := {}) -> bool:
	await sandbox.converse(rows, where, stands)
	await ticked
	return run == _run


## Said while the game goes on, one after the other.
func barks(run: int, rows: Array, pause := 1.5) -> void:
	for row in rows:
		# The story's own line waits for a guard's shout, where another shout would be dropped.
		while sandbox.hud._lines.size() >= sandbox.hud.QUEUE:
			await ticked
			if run != _run: return
		sandbox.hud.bark(row)
		if not await rest(run, sandbox.scenes.reading(row) + pause): return


## The row of FIGHTS that the story comes to next, the one that is fought now included, or an empty one.
func next_fight() -> Dictionary:
	var line = story.line
	var from: int = line.stops.find(line.current_stop())
	for stop: Dictionary in line.stops.slice(from) if from >= 0 else []:
		for step: Dictionary in stop.steps: if FIGHTS.has(step.id) and not line.is_step_done(stop.id, step.id): return FIGHTS[step.id]
	return {}


## Fights until it is won. Whoever gives up finds everybody there again: those whom the step has hidden for the fight stand at their place until the next try.
func fight(run: int, how: Dictionary) -> bool:
	how.title = story.line.current_stop().title
	if how.has("lead"):
		for act in story.acts:
			var boss: Dictionary = act.boss
			if boss.mission == story.line.current_stop().id: how.boss = {"who": "", "en": boss.name + " · " + boss.what.en, "vi": boss.name + " · " + boss.what.vi}
	var gone := people.values().filter(func(who): return not who.visible)
	while true:
		# A seated retry is allowed. Finish leaving before the ring owns input.
		while seated():
			on_foot()
			if seated() and not await later(run): return false
		# They stand there until those who fight in their place are ready.
		for who in gone: who.show()
		if not await sandbox.street.gather(how) or run != _run: return false
		for who in gone: who.hide()
		if not sandbox.street.fight(how):
			for who in gone: who.show()
			return false
		var won: bool = await sandbox.street.over
		await ticked
		if run != _run: return false
		if won: return true
		for who in gone: who.show()
		# The ring can be thirty metres from the place that the marker led to before.
		_goal = sandbox.scenes._ground(Vector3(how.ground[0], 0, how.ground[1]))
		if not await press(run, "again", _goal, how.ground[2] + 4.0, "hud.prompt.retry", {}, {"car": "also"}): return false
	return false


func fails(kind: String) -> void:
	sandbox.card.show_bout(false, story.line.current_stop().title, "fail.%s.title" % kind, "fail.%s.text" % kind, 5.0)


func says(path: String) -> Variant:
	var out: Variant = words
	for part in path.split("/"): out = out[part]
	return out


func stars(level: int, seconds := 60.0) -> void:
	if sandbox.heat.level() < level:
		sandbox.heat.search.alert(level, seconds, story.outfit, 0)
		sandbox.heat._sync(story.outfit)


# Losing whoever is after the player, with what the story wants of it shown.
func escape(run: int, fact: String, by_car := false) -> void:
	var rode := not by_car
	while run == _run:
		rode = rode or seated()
		if by_car and sandbox.main.ride:
			_goal = Vector3.INF if rode else sandbox.main.ride.car.global_position
		_progress = [{"key": "hud.goal.lose_heat"}] if sandbox.heat.level() else []
		if rode and sandbox.heat.level() == 0:
			_progress = []
			story.set_fact(fact)
			return
		await ticked


## A vehicle of the story beside a place, or "" where Wheels is missing.
func stand(folder: String, spot: Vector3, yaw: float, more := {}) -> String:
	return sandbox.wheels.stand(folder, spot, yaw, more) if sandbox.wheels else ""


# --- Act One

func _pe_class() -> void:
	if sandbox.activities: sandbox.activities.due("class", "pe")


# The snitch runs down the road towards the village and has no breath for more than a hundred metres.
func _chase_snitch() -> void:
	var run := _run
	if story.counters.get("m1.snitch", 0) == 0:
		var spot := at("vinschool_gate", 2.5, -1.0)
		var kid := person("snitch", spot, point("vinschool_yard"), "villa_prefect", "hold_phone")
		if snitch:
			kid.global_transform = snitch.pose
		_goal = kid.global_position
		if not snitch:
			if not await near(run, spot, 9.0): return
			barks(run, says("m1/snitch/run"), 0.6)
		var path: PackedVector3Array = sandbox.wheels.route("vinschool_gate", "old_village_edge") if sandbox.wheels else PackedVector3Array([spot, spot + Vector3(-60, 0, 0)])
		var ran: float = snitch.get("ran", 0.0)
		var i: int = mini(snitch.get("next", 0), path.size() - 1)
		while gap(kid.global_position) > 1.9:
			await ticked
			if run != _run: return
			_goal = kid.global_position
			while i < path.size() - 1 and ((path[i] - kid.global_position) * FLAT).length() < 2.5: i += 1
			var way := (path[i] - kid.global_position) * FLAT
			var speed := 3.15 if ran < 95.0 else 1.2
			if ran > 125.0 or way.length() < 0.1:
				kid.act("slump")
				continue
			var step := way.normalized() * speed * _dt
			ran += step.length()
			kid.global_transform = Transform3D(Basis.looking_at(way), sandbox.scenes._ground(kid.global_position + step))
			snitch = {"pose": kid.global_transform, "ran": ran, "next": i}
		on_foot()
		if not await talk(run, says("m1/snitch/cornered"), Transform3D(Basis(Vector3.UP, sandbox.main.yaw), kid.global_position)): return
		snitch = {}
		story.increment("m1.snitch")
		stars(1, 45.0)
	_goal = point("old_village_shack")
	while run == _run:
		_progress = [{"key": "hud.goal.lose_heat"}] if sandbox.heat.level() else []
		await ticked


func _spar_tam() -> void:
	var run := _run
	var ground: Array = sandbox.ground("old_village_shack")
	var mat: Vector3 = sandbox.scenes._ground(Vector3(ground[0], 0, ground[1]))
	thing("mat", "mat", mat).scale = Vector3(1.55, 1, 1.55)
	person("chu_tam", mat, at("old_village_shack", 0, 4), "", "arms_crossed")
	_goal = mat
	while run == _run:
		if not await press(run, "spar", mat, 3.0, "hud.prompt.spar"): return
		var how: Dictionary = FIGHTS.spar_tam.merged({"ground": [mat.x, mat.z, 2.3], "timed": true, "drill": says("m1/drill"), "title": story.line.current_stop().title})
		if not await sandbox.street.gather(how) or run != _run: return
		people.chu_tam.hide()
		var began: bool = sandbox.street.fight(how)
		if not began: return
		var won: bool = await sandbox.street.over
		await ticked
		if run != _run: return
		people.chu_tam.show()
		if won:
			story.learn_move("boxing_12hook")
			return


func _meet_my() -> void:
	var run := _run
	var spot := at("haiau_cafe", 0.7, -0.3)
	var my := person("my", spot, at("haiau_cafe", 0, 4))
	_goal = my.global_position
	if await press(run, "my", my, 2.6, "hud.prompt.talk", {"who": "My"}): story.start_talk("my.hire")


func _barista_shift() -> void:
	person("my", at("haiau_cafe", 1.6, -0.6), at("haiau_cafe", 0, 4))
	_goal = point("haiau_cafe")
	if sandbox.activities: sandbox.activities.due("job", "barista")


func _patio_brawl() -> void:
	var run := _run
	var stage := at("haiau_cafe", 0, 1.0)
	# Beside the tables, outside the ring.
	person("my", at("haiau_cafe", 4.5, 1.0), stage)
	for i in 3: person("jock%d" % i, at("haiau_cafe", -1.0 + i * 0.9, 1.75 + 0.35 * (i % 2)), stage, "varsity_jock", "arms_crossed" if i == 1 else "")
	_goal = stage
	if not await near(run, stage, 9.0): return
	if not await talk(run, says("m2/patio/arrive"), "haiau_cafe"): return
	for i in 3: people["jock%d" % i].hide()
	if not await fight(run, FIGHTS.patio_brawl.merged({"ground": sandbox.ground("haiau_cafe"),
		"barks": [sandbox._guard_lines.combat_barks.rival_taunt[3].merged({"who": "varsity_jock"})]})): return
	if not await talk(run, says("m2/patio/after"), "haiau_cafe"): return
	stars(1, 60.0)
	story.set_fact("fight.m2_patio.won")


func _escape_scooter() -> void:
	var run := _run
	stars(1, 50.0)
	barks(run, says("m2/escape"))
	escape(run, "m2.escaped", true)


func _distract_brick() -> void:
	var run := _run
	var bench := point("brighton_gate")
	sandbox.guards.man("brighton_gate")
	thing("bag", "bag", at("brighton_gate", 1.4, 3.2))
	_goal = bench
	while run == _run:
		var from: Vector3 = sandbox.position()
		if gap(bench) < 26.0:
			if not await press(run, "throw", bench, 26.0, "hud.prompt.throw"): return
			var pick := [-1]
			sandbox._ui(true)
			sandbox.choice.ask(story.current_step().text, [{"text": "hud.choice.stone"}, {"text": "hud.choice.bottle"}], func(n): pick[0] = n)
			while pick[0] < 0:
				if not await later(run): return
			from = sandbox.position()
			sandbox.guards.man("brighton_gate")
			var aim := at("brighton_gate", 5, 9)
			if sandbox.wheels:
				var way: Vector3 = (aim - from) * FLAT
				sandbox.wheels.throw(from + Vector3.UP * 1.5, way.normalized() * clampf(way.length() * 0.72, 5.0, 14.0) + Vector3.UP * 5.5, "stone" if pick[0] == 0 else "bottle")
			if not await rest(run, 1.3): return
			sandbox.sound("serve", aim)
			while not sandbox.guards.lure(aim, "brighton_gate"):
				if not await later(run): return
				sandbox.guards.man("brighton_gate")
			sandbox.hud.say(says("m3/bench")[0])
			if not await rest(run, 3.4): return
			sandbox.hud.say(says("m3/bench")[1])
			story.set_fact("m3.guard_lured")
			return
		await ticked


func _scrap_ringers() -> void:
	var run := _run
	var spot := at("brighton_gate", 1.4, 3.2)
	thing("bag", "bag", spot)
	_goal = spot
	if not story.line.has_fact("fight.m3_brighton.won"):
		var ground: Array = sandbox.ground("brighton_gate")
		var yard := Vector3(ground[0], 0, ground[1])
		var ringers := []
		for i in 4:
			ringers.append(person("ringer%d" % i, yard + Vector3(3, 0, i * 1.4 - 2), spot, "varsity_jock"))
		while gap(yard) > ground[2] and (gap(spot) > 5.0 or sandbox.main.town.footing.hit(sandbox.position(), spot, 0.1) >= 0):
			if not await later(run): return
		on_foot()
		if not await talk(run, says("m3/ringers/before"), "brighton_gate"): return
		for one in ringers: one.hide()
		if not await fight(run, FIGHTS.scrap_ringers.merged({"ground": ground})): return
		if not await talk(run, says("m3/ringers/after"), "brighton_gate"): return
		story.set_fact("fight.m3_brighton.won")
	_goal = spot
	if not await press(run, "bag", spot, 2.4, "hud.prompt.take_bag"): return
	things.bag.hide()
	story.set_fact("m3.bag")


func _meet_court() -> void:
	var run := _run
	while seated() or gap(point("sapphire_court")) > 10:
		if not await later(run): return
	story.set_fact("m4.walked")


func _defeat_duc() -> void:
	var run := _run
	if not await later(run): return
	if not await fight(run, FIGHTS.defeat_duc.merged({"ground": sandbox.ground("sapphire_court"), "barks": says("m4/duc_fight")})): return
	story.set_fact("boss.duc.beaten")


# --- Act Two

# A count alone loses which of several simultaneous prompts was taken.
# Older saves offered the first n as done. Keep that once on upgrade.
func completed(key: String, count: int) -> Array:
	var ids := []
	for i in count:
		if story.line.has_fact("%s.%d" % [key, i]): ids.append(i)
	if not ids:
		for i in int(story.counters.get(key, 0)):
			story.set_fact("%s.%d" % [key, i])
			ids.append(i)
	return ids


func _swap_four() -> void:
	var run := _run
	var row: Array = says("m5/banner")
	# Keep the first two roadside posters on the paving, clear of the parked VF 9.
	var spots := [at("vincom_plaza", -3, -3), at("vincom_plaza", 8, -4), at("vincom_plaza", 14, 7), at("vincom_plaza", -12, -6)]
	var swapped := completed("m5.banners", 4)
	var done := [swapped.size()]
	for i in 4:
		var mine: bool = i in swapped
		var spot: Vector3 = sandbox.main.town.footing.standing(spots[i])
		if not spot.is_finite(): spot = spots[i]
		var yaw := atan2(point("vincom_plaza").x - spot.x, point("vincom_plaza").z - spot.z)
		thing("banner%d" % i, "standee", spot, yaw, {"nam": mine})
		if mine: continue
		sandbox.spots.offer("m.banner%d" % i, spot, 2.4, "hud.prompt.swap_banner", func():
			sandbox.spots.drop("m.banner%d" % i)
			thing("banner%d" % i, "standee", spot, yaw, {"nam": true})
			sandbox.sound("load", spot)
			done[0] += 1
			sandbox.hud.say(row[done[0] - 1])
			if done[0] >= 2: stars(1 if done[0] < 4 else 2, 60.0)
			story.set_fact("m5.banners.%d" % i)
			story.increment("m5.banners"), {}, {"first": true})
	while run == _run:
		_progress = [{"key": "hud.goal.banners", "vars": {"done": done[0], "of": 4}}]
		_goal = Vector3.INF
		for i in 4:
			if not sandbox.spots.rows.has("m.banner%d" % i): continue
			if not _goal.is_finite() or gap(things["banner%d" % i].global_position) < gap(_goal): _goal = things["banner%d" % i].global_position
		await ticked


func _lose_bql() -> void: escape(_run, "")


func _meet_chi() -> void:
	var run := _run
	var chi := person("chi", at("haiau_2", 0.6, -0.3), at("haiau_2", 0, 4), "", "lean")
	_goal = chi.global_position
	if await press(run, "chi", chi, 2.6, "hud.prompt.talk", {"who": "Chi"}): story.start_talk("chi.bat")


func _smash_scooters() -> void:
	var run := _run
	person("chi", at("haiau_2", 3.2, 1.5), at("haiau_2", 0, 0), "", "laugh")
	for i in 3: person("rider%d" % i, at("haiau_2", -5.0 + i * 4.5, -3.5), at("haiau_2", 0, 0), "haiau_rider", "hands_up")
	sandbox.player_holds("bat")
	var row: Array = says("m6/crew/panic")
	var ids: Array = sandbox.wheels.showcase() if sandbox.wheels else []
	var smashed := completed("m6.smashed", 5)
	var done := [smashed.size()]
	for i in 5:
		if i >= ids.size() or not ids[i]: continue
		if i in smashed:
			sandbox.wheels._struck(ids[i])
			continue
		var id: String = ids[i]
		sandbox.spots.offer("m.smash%d" % i, sandbox.wheels.vehicle(id).origin, 2.1, "hud.prompt.smash", func():
			if not sandbox.main.parts.driving.strike(sandbox.main.walker.body, id): sandbox.wheels._struck(id)
			sandbox.spots.drop("m.smash%d" % i)
			sandbox.sound("smash", sandbox.position())
			done[0] += 1
			if done[0] <= row.size(): sandbox.hud.say(row[done[0] - 1])
			if done[0] == 5: stars(2, 70.0)
			story.set_fact("m6.smashed.%d" % i)
			story.increment("m6.smashed"), {}, {"first": true})
	while run == _run:
		_progress = [{"key": "hud.goal.scooters", "vars": {"done": done[0], "of": 5}}]
		_goal = Vector3.INF
		for i in 5:
			var spot = sandbox.spots.rows.get("m.smash%d" % i)
			if spot and (not _goal.is_finite() or gap(spot.at) < gap(_goal)): _goal = spot.at
		await ticked


func _getaway_vf7() -> void:
	var run := _run
	stars(2, 60.0)
	sandbox.player_holds("")
	var car: String = sandbox.wheels.getaway()
	var chi := person("chi", at("haiau_2", 3.2, 1.5), point("haiau_2"))
	while run == _run and not (seated() and sandbox.main.ride.folder == sandbox.wheels.VF7):
		if not car:
			if not await rest(run, 1.0): return
			car = sandbox.wheels.getaway()
			continue
		var pose: Transform3D = sandbox.wheels.vehicle(car)
		# Only where the car has moved: looking in every tick took longer than the tick.
		if _goal.distance_to(pose.origin) > 0.05:
			var beside: Vector3 = sandbox.main.town.footing.standing(pose * Vector3(1.8, 0, 0.3))
			if beside.is_finite(): chi.global_position = beside
		_goal = pose.origin
		await ticked
	if run != _run: return
	chi.set_meta("getaway", true)
	_goal = Vector3.INF
	barks(run, says("m6/crew/car"), 3.0)
	escape(run, "m6.escaped", true)


func _grab_rig() -> void:
	var run := _run
	var bay := point("vincom_bay")
	person("nam", at("vincom_bay", 2.2, 0.4), bay)
	var rows: Array = says("m7/bay/loading")
	for i in 3:
		var spot := at("vincom_bay", -2.4 + 0.9 * i, 1.4 + 0.3 * i)
		thing("speaker%d" % i, "speaker", spot, 0.4 * i)
	for i in 3:
		if i < story.counters.get("m7.speakers", 0):
			things["speaker%d" % i].hide()
			continue
		var spot: Vector3 = things["speaker%d" % i].global_position
		_goal = spot
		if not await press(run, "load", spot, 2.4, "hud.prompt.load_speakers"): return
		if i == 2:
			var pick := [-1]
			sandbox._ui(true)
			sandbox.choice.ask(story.current_step().text, [{"text": "hud.choice.van"}, {"text": "hud.choice.bus"}], func(n): pick[0] = n)
			while pick[0] < 0:
				if not await later(run): return
			if pick[0] == 1: story.set_fact("m7.bus")
		things["speaker%d" % i].hide()
		story.increment("m7.speakers")
		sandbox.sound("load", spot)
		sandbox.hud.say(rows[i])
		if i < 2 and not await rest(run, sandbox.scenes.reading(rows[i])): return
	while not _van("vincom_bay"):
		if not await rest(run, 1.0): return
	stars(2, 60.0)
	story.set_fact("m7.loaded")


func _deliver_village() -> void:
	var run := _run
	var edge := point("old_village_edge")
	var van := _van("vincom_bay")
	while not van:
		if not await rest(run, 1.0): return
		van = _van("vincom_bay")
	var blocks := _blocks(["vincom_bay", "old_village_edge"], [0.22, 0.59, 0.82])
	sandbox.guards.roadblock(blocks, true, story.line.has_fact("m7.bus"))
	while run == _run:
		if not sandbox.guards.cones: sandbox.guards.roadblock(blocks, true, story.line.has_fact("m7.bus"))
		if not sandbox.wheels.driving(van): _goal = sandbox.wheels.vehicle(van).origin
		else: _goal = edge
		_progress = [{"key": "hud.goal.lose_heat"}] if sandbox.heat.level() else []
		if gap(edge) < 15.0 and sandbox.wheels.driving(van) and sandbox.heat.level() == 0 and absf(sandbox.main.ride.driver.speed()) < 0.5:
			sandbox.guards.roadblock([], false)
			_progress = []
			if not await talk(run, says("m7/bay/arrival"), "old_village_edge"): return
			story.set_fact("m7.delivered")
			return
		await ticked


# The loaded van, where it was left. After a load of the game it stands at `place` again.
func _van(place: String) -> String:
	if not sandbox.wheels: return ""
	var carried: String = sandbox.wheels.resume_van()
	if carried: return carried
	var folder: String = sandbox.wheels.BUS if story.line.has_fact("m7.bus") else sandbox.wheels.VAN
	var id := stand(folder, at(place, 0, -3), sandbox.scenes.frame(place).basis.get_euler().y + PI / 2, {"id": "m.van"})
	if id: sandbox.wheels.load(id)
	return id


func _race_tu() -> void:
	var run := _run
	var line := point("haiau_start")
	person("tu", at("haiau_start", 1.2, 0), at("haiau_start", 0, 4), "", "arms_crossed")
	var evo := stand(EVO, at("haiau_start", -3.0, 1.0), 0.0, {"id": "m.evo", "locked": false})
	if not await near(run, line, 14.0): return
	_until(23.8)
	if not await talk(run, says("m8/start/line"), "haiau_start"): return
	while run == _run:
		while not (seated() and sandbox.main.ride.bike):
			_progress = [{"key": "help.ride"}]
			# The race has taken the scooter away again: here is another.
			if evo and not sandbox.wheels._rows.has(evo): evo = stand(EVO, at("haiau_start", -3.0, 1.0), 0.0, {"id": "m.evo", "locked": false})
			if evo: _goal = sandbox.wheels.vehicle(evo).origin
			await ticked
			if run != _run: return
		_progress = []
		_goal = line
		if not await press(run, "race", line, 22.0, "hud.prompt.race", {}, {"car": "only"}): return
		if not seated() or not sandbox.main.ride.bike: continue
		people.tu.hide()
		var won: bool = await _race(run)
		if run != _run: return
		people.tu.show()
		if won:
			# Or Tú would stand frozen on the road until the next chase, and once more at the plaza.
			sandbox.wheels.stop()
			var beaten: Dictionary = says("m8/start/win")[0]
			sandbox.hud.clear_prompts()
			# Long enough to be read when the card is gone.
			sandbox.hud.say(beaten, 4.0 + sandbox.scenes.reading(beaten))
			sandbox.card.show_bout(true, story.line.current_stop().title, "race.won", null, 4.0)
			story.set_fact("race.m8.won")
			return
		_progress = [{"key": "race.lost"}]
		sandbox.hud.say(says("m8/start/loss")[0])
		if not await rest(run, 4.0): return
		_progress = []
		fails("race")
		sandbox.wheels.stop()


func _race(run: int) -> bool:
	var end := [""]
	var won := func(_id): end[0] = "won"
	var lost := func(_id, _why): end[0] = "lost"
	sandbox.wheels.won.connect(won, CONNECT_ONE_SHOT)
	sandbox.wheels.lost.connect(lost, CONNECT_ONE_SHOT)
	sandbox.wheels.race("m8")
	var rows: Array = says("m8/start/race").duplicate()
	var last := 4
	while run == _run and not end[0]:
		var now: Dictionary = sandbox.wheels.state()
		if not now: break
		if now.countdown > 0.0: last = ceili(now.countdown)
		_progress = [{"key": "race.count.%d" % clampi(last, 1, 3)}] if now.countdown > 0.0 else [{"key": "race.go"}] if now.time < 1.5 else [
			{"key": "race.ahead" if now.progress > now.metres else "race.behind", "vars": {"who": "Tú"}}, {"key": "hud.goal.gates", "vars": {"done": now.n, "of": now.of}}]
		_goal = now.get("next", _goal)
		if rows and now.time > 6.0 + 25.0 * (3 - rows.size()): sandbox.hud.say(rows.pop_front())
		await ticked
	if run == _run: _progress = []
	for pair in [[sandbox.wheels.won, won], [sandbox.wheels.lost, lost]]: if pair[0].is_connected(pair[1]): pair[0].disconnect(pair[1])
	return end[0] == "won"


# The story wants it that late, and waits for nobody who is later still.
func _until(hour: float) -> void:
	var ahead := fposmod(hour - story.trip.hour, 24.0)
	if ahead < 20.0: story.perform(PackedStringArray(["hours", str(ahead)]))


func _brawl_crew() -> void:
	var run := _run
	var spot := point("vincom_plaza")
	person("tu", at("vincom_plaza", 0, -1), at("vincom_plaza", 0, 4), "", "arms_crossed")
	for i in 5: person("rider%d" % i, at("vincom_plaza", -3.0 + 1.5 * i, -2.4), at("vincom_plaza", 0, 4), "haiau_rider")
	_goal = spot
	if not await near(run, spot, 11.0): return
	on_foot()
	if not await talk(run, says("m8/brawl"), "vincom_plaza"): return
	for who in people.values(): who.hide()
	if not await fight(run, FIGHTS.brawl_crew.merged({"ground": sandbox.ground("vincom_plaza")})): return
	story.set_fact("boss.tu.beaten")


# --- Act Three

func _brawl_vinuni() -> void:
	var run := _run
	# The story has them in the colonnade. Its mark is the lawn, 350 m away, and the anchor nearest to the columns is that of the arches (stages.json: "crew").
	var here: Transform3D = sandbox.scenes._framed(sandbox.scenes.stages.vinuni_arches.crew)
	var spot := here.origin
	var gym := Colonnade.gym(sandbox)
	add_child(gym)
	things.gym = gym
	Colonnade.lay(gym, here)
	for i in 4: person("bro%d" % i, here * Vector3(-1.3 + 0.87 * i, 0, -1.0 if i % 2 else -1.6), here * Vector3(0, 0, 6), "vinuni_bro", "arms_crossed" if i % 2 else "")
	_goal = spot
	if not await near(run, spot, 8.0): return
	if not await talk(run, says("m9/bros/before"), here): return
	for who in people.values(): who.hide()
	if not await fight(run, FIGHTS.brawl_vinuni.merged({"ground": sandbox.ground("vinuni_arches")})): return
	if not await talk(run, says("m9/bros/after"), here): return
	story.set_fact("fight.m9_vinuni.won")


func _return_card() -> void:
	var run := _run
	var trang := person("trang", at("vinuni_arches", 0.6, -0.3), at("vinuni_arches", 0, 4))
	_goal = trang.global_position
	if await press(run, "trang", trang, 2.6, "hud.prompt.talk", {"who": "Trang"}): story.start_talk("trang.card")


func _wear_vest() -> void:
	var run := _run
	var trang := person("trang", at("vinuni_arches", 0.6, -0.3), at("vinuni_arches", 0, 4))
	# What he is about to put on is read beside the game.
	sandbox._wardrobe.ready("player", "courier")
	trang.serve(Things.delivery(sandbox.artifact))
	_goal = trang.global_position
	if not await press(run, "badge", trang, 2.6, "hud.prompt.artifact", {"item": story.artifacts.technopark_badge.title}): return
	story.set_fact("m10.tray")
	story.acquired.technopark_badge = true
	sandbox._read(true, true)


func _swap_usb() -> void:
	var run := _run
	var guard := person("guard", at("technopark_lobby", 0.5, -0.4), at("technopark_lobby", 0, 4), "bql_guard", "arms_crossed")
	# The projector stands on the gallery. lobby.gd opens the gate to the stair as soon as the guard has seen the badge.
	var lobby: Node3D = sandbox.main.parts.lobby
	var hall: Vector3 = lobby.spot(-3.9, -11.36, lobby.data.up)
	if story.line.has_fact("m10.tray"): sandbox.player_holds("tray")
	if not story.counters.get("m10.lobby", 0):
		_goal = guard.global_position
		barks(run, says("m10/vest"))
		while run == _run:
			if not await near(run, _goal, 2.8): return
			var main = sandbox.main
			var running: bool = main.hands.get("run", false) if main.hands else main.hud.keys.held("run", "foot")
			if not seated() and not running and not sandbox.heat.level() and sandbox.carrying == "tray" and story.inspected.has("technopark_badge"): break
			fails("sneak")
			while run == _run and (sandbox.heat.level() or gap(_goal) < 3.2):
				_progress = [{"key": "hud.goal.lose_heat"}] if sandbox.heat.level() else []
				await ticked
			if run != _run: return
			if story.line.has_fact("m10.tray"): sandbox.player_holds("tray")
			_progress = []
		if run != _run or not await talk(run, says("m10/lobby"), "technopark_lobby"): return
		story.increment("m10.lobby")
	_goal = hall
	# The wall below is 1.36 m from the projector in plan. Keep the prompt upstairs.
	if not await press(run, "usb", hall, 1.35, "hud.prompt.plug_usb"): return
	sandbox.sound("plug", hall)
	story.set_fact("m10.deck_swapped")


func _exit_plaza() -> void:
	_goal = point("technopark_fountain")
	# All three at once into the queue: they are heard on the way out, and after it if the player runs.
	for row in says("m10/reel"): sandbox.hud.bark(row)


func _chase_vf9() -> void:
	var run := _run
	var spot := point("ngoc_trai_lake_walk")
	while run == _run:
		var car := stand("res://assets/cars/vinfast_vf7", at("technopark_fountain", 6, 5), 0.0, {"id": "m.vf7", "locked": false})
		_goal = spot
		while not sandbox.wheels.saved_chase and (gap(spot) > 45.0 or not seated()):
			_goal = sandbox.wheels.vehicle(car).origin if sandbox.wheels._rows.has(car) and not seated() else spot
			_progress = [{"key": "help.ride"}] if not seated() else []
			await ticked
			if run != _run: return
		_progress = []
		if not sandbox.wheels: return
		var end := [""]
		var corner := func(_id): end[0] = "won"
		var lost := func(_id, _why): end[0] = "lost"
		sandbox.wheels.cornered.connect(corner, CONNECT_ONE_SHOT)
		sandbox.wheels.lost.connect(lost, CONNECT_ONE_SHOT)
		var resumed: bool = not sandbox.wheels.saved_chase.is_empty()
		sandbox.wheels.chase("m11")
		if not resumed: stars(3, 120.0)
		var chase: Dictionary = says("m11/chase")
		barks(run, [chase.nam[0], chase.long[0], chase.chu_hung[0], chase.long[1], chase.chu_hung[1]], 0.3)
		while run == _run and not end[0]:
			var now: Dictionary = sandbox.wheels.state()
			_goal = now.get("at", _goal)
			_progress = [{"key": "hud.goal.too_far", "vars": {"seconds": ceili(12.0 - now.away)}}] if now.get("away", 0.0) > 0.0 else [{"key": "hud.goal.stay_close"}]
			await ticked
		for pair in [[sandbox.wheels.cornered, corner], [sandbox.wheels.lost, lost]]: if pair[0].is_connected(pair[1]): pair[0].disconnect(pair[1])
		if run != _run: return
		_progress = []
		if end[0] == "won":
			sandbox.hud.bark(chase.long[2])
			story.set_fact("m11.cornered")
			return
		fails("chase")
		var loan: Dictionary = sandbox.wheels.loan_state()
		sandbox.wheels.stop()
		sandbox.wheels.saved_loan = loan


func _shake_lockdown() -> void:
	var run := _run
	var spot := point("technopark_fountain")
	stars(3, 90.0)
	sandbox.guards.roadblock(_blocks(["ngoc_trai_lake_walk", "technopark_fountain"], [0.35, 0.7]), true)
	_goal = spot
	barks(run, says("m11/chase/nam").slice(1), 0.0)
	if not await near(run, spot, 26.0): return
	sandbox.guards.roadblock([], false)
	sandbox.heat.search.capture()
	sandbox.heat._sync(story.outfit)
	story.set_fact("m11.plaza_reached")


# Points along the way between two places where cones may stand.
func _blocks(ends: Array, shares: Array) -> Array:
	if not sandbox.wheels: return []
	var path: PackedVector3Array = sandbox.wheels.route(ends[0], ends[1])
	if path.is_empty(): return []
	return shares.map(func(k): return path[int(k * (path.size() - 1))])


func _brawl_fountain() -> void:
	var run := _run
	var spot := point("technopark_fountain")
	_star_car()
	person("long", at("technopark_fountain", 0, -1), at("technopark_fountain", 0, 4), "", "arms_crossed")
	for i in 4: person("bro%d" % i, at("technopark_fountain", -2.4 + 1.6 * i, -2.2), at("technopark_fountain", 0, 4), "vinuni_bro")
	_goal = spot
	if not await near(run, spot, 12.0): return
	on_foot()
	if not await later(run): return
	for who in people.values(): who.hide()
	if not await fight(run, FIGHTS.brawl_fountain.merged({"ground": sandbox.ground("technopark_fountain"), "barks": says("m12/long_fight")})): return
	story.set_fact("boss.long.beaten")


# Long's car stands where the chase ended. Whoever loads the game later finds it there too.
func _star_car() -> String:
	if not sandbox.wheels: return ""
	sandbox.wheels.arrive()
	if not sandbox.wheels._rows.has(_parked):
		# An older save does not know where Long parked. Use its old fallback.
		var spot := parked_vf9.origin
		var yaw := parked_vf9.basis.get_euler().y
		if parked_vf9 == Transform3D.IDENTITY:
			spot = at("technopark_fountain", 5.0, 3.0)
			yaw = sandbox.scenes.frame("technopark_fountain").basis.get_euler().y + PI / 2
		_parked = stand(sandbox.wheels.VF9, spot, yaw, {"id": "m.vf9", "locked": true})
	# Store the body pose used by stand(), not the offset axle transform used by the marker.
	if _parked: parked_vf9 = sandbox.wheels._rows[_parked].at
	return _parked


func _wreck_vf9() -> void:
	var run := _run
	var car := _star_car()
	var spot: Vector3 = sandbox.wheels.vehicle(car).origin if car else at("technopark_fountain", 5, 3)
	person("long", at("technopark_fountain", 2.0, 1.0), spot, "", "hands_up")
	_goal = spot
	var rows: Array = says("m12/trunk")
	var hits: int = story.counters.get("m12.trunk", 0)
	if car:
		for i in hits: sandbox.wheels._struck(car)
	for i in range(hits, 3):
		if not await press(run, "trunk", spot, 4.2, "hud.prompt.hit_trunk"): return
		if car and not sandbox.main.parts.driving.strike(sandbox.main.walker.body, car): sandbox.wheels._struck(car)
		story.increment("m12.trunk")
		sandbox.sound("smash", spot)
		if i < rows.size(): sandbox.hud.say(rows[i])
		if not await rest(run, 0.9): return
	if not await rest(run, 1.2): return
	story.set_fact("m12.trunk_open")


# --- Act Four

func _raid_saobien() -> void:
	var run := _run
	var spot := point("saobien_shop")
	thing("box", "crate", at("saobien_shop", 1.6, -1.4))
	for i in 3: person("prefect%d" % i, at("saobien_shop", -1.4 + 1.3 * i, -0.6), at("saobien_shop", 0, 4), "villa_prefect", "arms_crossed" if i == 1 else "")
	_goal = spot
	if not await near(run, spot, 10.0): return
	if not await talk(run, says("m13/prefects/before"), "saobien_shop"): return
	for who in people.values(): who.hide()
	if not await fight(run, FIGHTS.raid_saobien.merged({"ground": sandbox.ground("saobien_shop")})): return
	if not await talk(run, says("m13/prefects/after"), "saobien_shop"): return
	story.set_fact("fight.m13_saobien.won")


func _take_bands() -> void:
	var run := _run
	var spot := at("saobien_shop", 1.6, -1.4)
	if not story.inspected.has("lagoon_wristband"):
		thing("box", "crate", spot)
		_goal = spot
		if not await press(run, "bands", spot, 2.6, "hud.prompt.take_wristbands"): return
		stars(2, 60.0)
		sandbox._read(true, true)
		if not await later(run): return
	# Enter from Sao Biển and leave by the west side of the pool deck.
	for leg in ["m13.entered", "m13.crossed"]:
		if story.line.has_fact(leg): continue
		_goal = at("ngoc_trai_pool", 10, 0) if leg == "m13.entered" else at("ngoc_trai_pool", -8, -4)
		while gap(_goal) > 4.0:
			_progress = [{"key": "hud.goal.lose_heat"}] if sandbox.heat.level() else []
			if not await later(run): return
		story.set_fact(leg)
	_goal = Vector3.INF
	_progress = [{"key": "hud.goal.lose_heat"}] if sandbox.heat.level() else []


# Two ways across the bridge. Whichever is finished first is the one that happened.
func _clear_bridge() -> void:
	_tea(_run)
	_decoy(_run)


func _tea(run: int) -> void:
	var post := at("ngoc_trai_lake_walk", 0, 0)
	var hung := person("chu_hung", post, at("ngoc_trai_lake_walk", 0, 4), "", "hold_phone")
	_goal = hung.global_position
	if story.counters.get("m14.asked", 0) == 0:
		if not await press(run, "hung", hung, 2.8, "hud.prompt.ask_favor", {"who": "Chú Hùng"}): return
		if not await talk(run, says("m14/tea/ask"), "ngoc_trai_lake_walk"): return
		story.increment("m14.asked")
	var lies := at("saobien_promenade", 0.5, 0)
	if story.counters.get("m14.radio", 0) == 0:
		thing("radio", "radio", lies)
		_goal = lies
		if not await press(run, "radio", lies, 2.4, "hud.prompt.radio"): return
		things.radio.hide()
		story.increment("m14.radio")
	_goal = hung.global_position
	if not await press(run, "hung", hung, 2.8, "hud.prompt.give_radio"): return
	if not await talk(run, says("m14/tea/back"), "ngoc_trai_lake_walk"): return
	story.set_fact("hung_tea")


func _decoy(run: int) -> void:
	var tu := person("tu", at("haiau_start", 0.6, 0), at("haiau_start", 0, 4))
	if not story.counters.get("m14.planned", 0):
		if not await press(run, "tu", tu, 2.8, "hud.prompt.talk", {"who": "Tú"}): return
		if not await talk(run, says("m14/decoy/plan"), "haiau_start"): return
		story.increment("m14.planned")
	var decoy: Transform3D = sandbox.scenes._framed(sandbox.scenes.stages.ngoc_trai_lake_walk.san_ho)
	var spot := decoy.origin
	thing("crackers", "firecrackers", spot)
	_goal = spot
	if not await press(run, "crackers", spot, 2.6, "hud.prompt.firecracker"): return
	for i in 4:
		sandbox.sound("pop", spot)
		var paper := Things.burst(Color("ff5257") if i % 2 else Color("ffc83d"), 90, 6.0, 1.6, 0.05)
		add_child(paper)
		paper.global_position = spot + Vector3.UP * 0.6
		things["paper%d" % i] = paper
		if not await rest(run, 0.35): return
	if not await talk(run, says("m14/decoy/go"), decoy): return
	story.set_fact("tu_decoy")


func _escort_van() -> void:
	var run := _run
	var end := point("lagoon_gate")
	while run == _run:
		if not sandbox.wheels: return
		if not sandbox.wheels.escort("m15"):
			if not await rest(run, 1.0): return
			continue
		var van: String = sandbox.wheels.state().get("vehicle", "")
		var over := [""]
		var won := func(_id): over[0] = "won"
		var lost := func(_id, _why): over[0] = "lost"
		sandbox.wheels.won.connect(won, CONNECT_ONE_SHOT)
		sandbox.wheels.lost.connect(lost, CONNECT_ONE_SHOT)
		var off := false
		while run == _run and not over[0]:
			var drives: bool = sandbox.wheels.driving(van)
			_goal = end if drives else sandbox.wheels.vehicle(van).origin
			_progress = [{"key": "hud.goal.load", "vars": {"percent": roundi(sandbox.wheels.state().get("load", 1.0) * 100.0)}}] if drives else [{"key": "help.ride"}]
			if drives and not off:
				off = true
				stars(3, 150.0)
				sandbox.guards.roadblock(_blocks(["old_village_edge", "lagoon_gate"], [0.4, 0.62, 0.82]), true)
				barks(run, says("m15/drive"), 6.0)
			await ticked
		for pair in [[sandbox.wheels.won, won], [sandbox.wheels.lost, lost]]: if pair[0].is_connected(pair[1]): pair[0].disconnect(pair[1])
		if run != _run: return
		_progress = []
		sandbox.guards.roadblock([], false)
		if over[0] == "won":
			sandbox.heat.search.capture()
			sandbox.heat._sync(story.outfit)
			story.set_fact("m15.escorted")
			return
		fails("escort")


func _clear_gate() -> void:
	var run := _run
	var spot := point("lagoon_gate")
	for i in 4: person("bouncer%d" % i, at("lagoon_gate", -1.8 + 1.2 * i, -0.8), at("lagoon_gate", 0, 4), "villa_prefect", "arms_crossed" if i % 2 else "")
	_goal = spot
	if not await near(run, spot, 20.0): return
	on_foot()
	if not await talk(run, says("m15/gate/bouncers") + says("m15/gate/player"), "lagoon_gate"): return
	for who in people.values(): who.hide()
	if not await fight(run, FIGHTS.clear_gate.merged({"ground": sandbox.ground("lagoon_gate")})): return
	story.set_fact("fight.m15_gate.won")


func _sand_brawl() -> void:
	var run := _run
	# The beach landmark is the road crossing. Stand on the sand with
	# the ring, leaving the landmark and the film's own frame alone.
	var ground: Array = sandbox.ground("lagoon_beach")
	var spot: Vector3 = sandbox.scenes._ground(Vector3(ground[0], 0, ground[1]))
	for i in 4: person("clique%d" % i, spot + Vector3(-2.4 + 1.6 * i, 0, -1.5), spot + Vector3.BACK * 4, "villa_prefect")
	_goal = spot
	if not await near(run, spot, 12.0): return
	on_foot()
	if not await later(run): return
	for who in people.values(): who.hide()
	var friends: Dictionary = says("m16/sand/allies")
	var clique: Array = says("m16/sand/clique")
	if not await fight(run, FIGHTS.sand_brawl.merged({"ground": ground,
		"barks": [clique[0], friends.tu, friends.chi, friends.chu_tam, clique[1], friends.nam]})): return
	story.set_fact("fight.m16_sand.won")


func _confront_khanh() -> void:
	var run := _run
	var spot := point("lagoon_pier")
	person("khanh", at("lagoon_pier", 0.4, -0.8), at("lagoon_pier", 0, 4), "", "hold_phone")
	_goal = spot
	if not await near(run, spot, 9.0): return
	if story.show("standoff"):
		# Already at the pier on entry? The first ticked signal can be emitted
		# in this same tick, before the host has even started the film.
		while story.pending:
			if not await later(run): return
	while run == _run:
		var picked := [-2]
		sandbox._ui(true)
		sandbox.choice.ask("finale.ask", ["broadcast", "pier_clean", "deal"].map(func(id): return {"text": "finale." + id, "note": "finale.%s.hint" % id}), func(i): picked[0] = i)
		while picked[0] == -2:
			await ticked
			if run != _run: return
		if picked[0] == 1:
			people.khanh.hide()
			if not await fight(run, FIGHTS.confront_khanh.merged({"ground": sandbox.ground("lagoon_pier"), "barks": says("m16/duel")})): return
		if picked[0] >= 0:
			story.set_fact("finale." + ["broadcast", "pier_clean", "deal"][picked[0]])
			return
