extends "res://tests/test_wheels.gd"
## A robot plays the whole campaign in the real town: it walks to the marker, does what the key offers, reads what waits, takes the first road out of a
## chase and wins its fights. It proves that every step of story/missions.json can be reached and finished, and that every line Neon wrote for the
## missions is said. How it looks and how hard it is, only a person can say.
##
##   NOVINO_LIMIT=80 sh tools/mac.sh test tests/play_missions.gd -- --from 0 --to 4 [--ending deal] [--decoy] [--release-six] [--by-bus]
## `--by-bus` takes the VinBus wherever a goal is over 600 m away and the step lets one, and every step has to go on from there.
## `--release-six` saves twice in every step as release six did, without what it did not know yet, and goes on from that save.
class Quiet extends Fixture:
	func light() -> void: pass
	func fill(_eye: Vector3) -> void: pass
	func arrive(_at: Vector3) -> void: pass
	func seen_from(_dt: float, _eye: Camera3D) -> void: pass


const BY_CAR := ["escape_scooter", "getaway_vf7", "race_tu", "chase_vf9"]
const VANS := ["deliver_village", "escort_van"]
const PATIENCE := 4000
## What release seven writes down and a save of release six has not got.
const NEW_FACTS := ["attended.", "m3.bag", "m4.walked", "m7.bus", "m10.tray", "m13.entered", "m13.crossed"]

var host
var said := {}
var ending := "broadcast"
var decoy := false
var rematch := false
var given_up := {}
var _busy := 0
var _to := Vector3.INF
var _there := 0
var drilled := 0.0
var drill_saved := false
var orders := 0
var restored := {}
var by_bus := false
var rode := {}


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var number := func(flag: String, other: int) -> int: return int(args[args.find(flag) + 1]) if args.has(flag) else other
	var first: int = number.call("--from", 0)
	var last: int = number.call("--to", 16)
	if args.has("--ending"): ending = args[args.find("--ending") + 1]
	decoy = args.has("--decoy")
	by_bus = args.has("--by-bus")
	create_timer(60).timeout.connect(func():
		quit(1)
		push_error("Out of time at " + str(host.story.line.current_step_key() if host else "the start")))
	game = Quiet.new()
	root.add_child(game)
	host = game.sandbox
	# turn() advances street physics explicitly, including the drill clock.
	host.street.set_physics_process(false)
	drive = game.parts.driving
	ride = game.ride
	wheels = host.wheels
	host.main.hands = {"move": Vector2.ZERO}
	await process_frame
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	jump(first)
	var key := ""
	var waited := 0
	var began := Time.get_ticks_msec()
	while true:
		var stop: Dictionary = host.story.line.current_stop()
		if stop.is_empty() or host.story.line.stops.find(stop) > last: break
		var now: String = host.story.line.current_step_key()
		if now != key:
			if key: print("  ", key, "  ", waited, " turns")
			key = now
			waited = 0
			_to = Vector3.INF
		waited += 1
		# The forced loss sends the driver back across town. Give the second
		# attempt its own limit without repeating the release-six save points.
		var retry_at := int(given_up.get("chase_vf9", 0)) if key.ends_with("/chase_vf9") else 0
		if waited - retry_at > PATIENCE:
			check(false, "%.1f m away, %s, stuck in %s: goal %s, spots %s, progress %s, heat %d, pending %s" % [host.missions.gap(host.missions.goal()), game.state(), key, host.missions.goal(), host.spots.rows.keys(), host.missions.progress(), host.heat.level(), host.story.pending])
			break
		if args.has("--release-six") and waited in [4, 70] and not host.blocked() and not host.street.state and not host.falling(): from_release_six(key)
		turn(key.get_slice("/", 1), waited)
		if waited % 40 == 0: await process_frame
	if first <= 2 and last >= 2: check(orders == 5, "four drinks served after correcting one miss")
	if first <= 12 and last >= 12: check(restored.has("wreck_vf9"), "restored after two hits on the VF 9")
	if last == 16 and not failures:
		for i in PATIENCE:
			if not host.story.pending: break
			turn("", i)
		check(not host.blocked() and host.story.line.has_fact("freeroam.forever"), "epilogue returns control")
		if args.has("--save-free"):
			var slot: String = args[args.find("--save-free") + 1].validate_filename()
			check(game.Keep.new("user://test-through-" + slot).write("auto", game.snapshot()), "save for a free ride")
		for row in host.story.scenes["m16_finale_" + ending] + host.story.scenes.epilogue_bus_east:
			check(said.has(row.en), "missing finale or bus line: " + row.en)
	var missing := []
	for i in range(maxi(first, 1), last + 1):
		var dialogue: Dictionary = host.missions.words.get("m%d" % i, {}).duplicate()
		# The projector shows these six strings. Nobody speaks them (test_lobby_load).
		if i == 10: dialogue.erase("slides")
		for line in lines_of(dialogue):
			if not said.has(line.en) and not skipped(line, i): missing.append("m%d %s: %s" % [i, line.who, line.en.left(60)])
	for one in missing: print("  not said  ", one)
	# Loading cuts off whoever is shouting at that moment, and nobody shouts twice.
	check(missing.is_empty() or args.has("--release-six"), "missing mission lines")
	print("PLAYED %d to %d in %.1f s, failures=%d, lines not said=%d" % [first, last, (Time.get_ticks_msec() - began) / 1000.0, failures, missing.size()])
	quit(int(failures > 0))


# The tea and decoy exclude each other. Only one ending has a duel.
func skipped(line: Dictionary, i: int) -> bool:
	if i == 16 and ending != "pier_clean": return line in host.missions.words.m16.duel
	if i != 14: return false
	return line.en in lines_of(host.missions.words["m%d" % i].tea if decoy else host.missions.words["m%d" % i].decoy).map(func(l): return l.en)


func lines_of(of) -> Array:
	var out := []
	if of is Array: for one in of: out.append_array(lines_of(one))
	elif of is Dictionary:
		if of.has("en"): return [of]
		for one in of.values(): out.append_array(lines_of(one))
	return out


# Straight to a mission, with everything before it done.
func jump(n: int) -> void:
	var story = host.story
	if n == 0: return
	var line = story.line
	for i in n:
		var stop: Dictionary = line.stops[i]
		line.set_fact("begun." + stop.id)
		line.done_stops[stop.id] = true
		for step in stop.steps: line.done_steps[stop.id + "/" + step.id] = true
		line.apply(stop.payout)
	story.pending.clear()
	story._begin(line.stops[n].id)


func hear() -> void:
	for row in host.hud._lines: said[row.line.en] = true
	if host.scenes.playing():
		for shot in host.cinema._scene.shots: for row in shot.get("says", []): said[row[1].en] = true


func turn(step: String, waited: int) -> void:
	hear()
	host.hud._process(1.0 / 60 if host.street.state else 0.1)
	if host.scenes.playing():
		_busy += 1
		host.present(0.1)
		if _busy > 6:
			_busy = 0
			host.scenes.skip()
	elif host._orbit: host.present(1.0)
	elif host.card.visible: host.card.dismiss()
	elif host.artifact.visible: host.artifact.close()
	elif host.choice.visible and host.activities.busy:
		var item = host.choice._now.ask
		var right := maxi(0, host.story.life.cafe_prices_vnd.keys().find(item.get("item", "")) if item is Dictionary else 0)
		if step == "barista_shift":
			orders += 1
			if orders == 1: right = (right + 1) % 4
		host.choice.answer(right)
	elif host.choice.visible and step == "distract_brick": host.choice.answer(int(OS.get_cmdline_user_args().has("--bottle")))
	elif host.choice.visible and step == "grab_rig": host.choice.answer(int(OS.get_cmdline_user_args().has("--bus")))
	elif host.choice.visible: host.choice.answer(["broadcast", "pier_clean", "deal"].find(ending))
	elif host.street.state:
		_busy += 1
		# Long enough to hear everybody, and nobody can be beaten by a robot that stands still.
		var fight = host.street
		if step in ["patio_brawl", "defeat_duc", "brawl_vinuni"]: check(not ride.seated, "off the vehicle before " + step)
		if fight.state == "fight": fight.host.player.wind = 100.0
		if fight.retry.has("drill"):
			drilled += 1.0 / 60
			if is_equal_approx(drilled, 24.0):
				check(host.hud._lines and host.hud._lines[0].line == fight.retry.drill.well_done, "praise is visible before the stinger")
			if not drill_saved and drilled >= 15:
				drill_saved = true
				var snapshot: Dictionary = game.snapshot()
				game.restore(snapshot)
				check(is_equal_approx(host.story.counters["m1.training"], drilled - 1.0 / 60), "training time survives Continue")
				drilled -= 1.0 / 60
				return
		fight._physics_process(1.0 / 60)
		if not fight.state:
			if step == "spar_tam": check(is_equal_approx(drilled, 30.0), "thirty playable seconds")
			return
		var lesson = host.activities.lesson
		if lesson:
			lesson._physics_process(1.0 / 60)
			if is_finite(lesson.contact) and lesson.contact > fight.host.now() and lesson.contact - fight.host.now() < 0.2: fight.press("dodge" if lesson.passed % 2 == 0 else "counter")
			return
		if fight.retry.has("drill"):
			if not drill_saved and not OS.get_cmdline_user_args().has("--idle") and _busy % 40 == 0: fight.host.history.append({})
		elif not given_up.has(step_of(fight)):
			# Every fight is given up once. The second try has to be where the marker leads.
			given_up[step_of(fight)] = true
			fight._lost()
			fight.press("skip")
			check(host.street.state == "", "a fight that was given up goes on")
		elif _busy > 30 + 60.0 * (1.5 + 7.0 * (fight.retry.get("barks", [0]).size() - 1)): fight._won()
		if not fight.state: _busy = 0
	elif host.story.pending: host.present(0.1)
	else: play(step, waited)


func from_release_six(key: String) -> void:
	hear()
	var save: Dictionary = game.snapshot()
	save.erase("fenced")
	save.novino.erase("chase")
	# Releases six and seven predate Line's own queue and stop-entry state.
	# Keep the game's pending presentations and once tokens outside that line.
	for field in save.novino.story.line.keys():
		if field not in ["facts", "done_stops", "left_open", "revisit", "done_steps", "known_lessons", "lessons_enabled"]:
			save.novino.story.line.erase(field)
	save.novino.erase("parked_vf9")
	for fact: String in save.novino.story.line.facts.keys():
		if NEW_FACTS.any(func(one): return fact.begins_with(one)): save.novino.story.line.facts.erase(fact)
	game.restore(save)
	check(not host.blocked() or host.scenes.playing() or host.story.pending, "input is free after a save of release six in " + key)
	check(host.story.line.current_step_key() == key or host.story.pending, "%s goes on, not %s" % [key, host.story.line.current_step_key()])


func resume_once(label: String) -> bool:
	if restored.has(label): return false
	hear()
	restored[label] = true
	var save: Dictionary = game.snapshot()
	game.restore(save)
	check(host.story.snapshot() == save.novino.story, "story restored during " + label)
	return true


func step_of(fight) -> String: return host.story.line.current_step_key() if not fight.retry.has("drill") else "drill"


func play(step: String, waited: int) -> void:
	_busy = 0
	host.tick(0.1)
	if host.blocked(): return
	var story = host.story
	if step in ["patio_brawl", "defeat_duc", "brawl_vinuni"] and host.spots.rows.has("m.again") and not restored.has("seated." + step):
		restored["seated." + step] = true
		ride.set_down(Transform3D(Basis(), host.missions.goal()))
		ride.enter()
		check(ride.seated and host.spots.use(host.position(), true), "seated retry " + step)
		return
	if step == "clear_bridge" and story.counters.get("m14.planned" if decoy else "m14.asked", 0):
		if decoy and host.spots.rows.has("m.crackers"):
			var spot: Vector3 = host.spots.rows["m.crackers"].at
			check(spot.distance_to(wheels.point("ngoc_trai_lake_walk")) < 65 and host._goal_name(spot).contains("San Hô"), "decoy on San Hô by the bridge")
		if resume_once(step): return
	if step == "take_bands" and story.line.has_fact("m13.entered") and resume_once(step): return
	if step == "wear_vest":
		check(not story.acquired.has("technopark_badge"), "no pass before handoff")
		if resume_once(step): return
	if step == "swap_usb":
		check(not host.spots.rows.has("m.guard") and host.carrying == "tray", "walk through with tray, no guard key")
		if host.main.parts.lobby._there: check(host.main.parts.lobby.opened == story.counters.has("m10.lobby") or waited < 30, "the gate opens after passing security")
		if not restored.has("sneak") and not ride.seated:
			restored.sneak = true
			var guard: Vector3 = host.missions.goal()
			var from: Vector3 = game.walker.body
			for cause in ["run", "heat", "empty"]:
				game.walker.place(guard)
				game.hands.run = cause == "run"
				if cause == "heat": host.missions.stars(1)
				if cause == "empty": host.player_holds("")
				host.tick(0.1)
				check(host.card.showing() == "lost" and not story.counters.has("m10.lobby"), "sneak refused for " + cause)
				host.card.dismiss()
				game.hands.run = false
				host.heat.search.capture()
				host.heat._sync("")
				game.walker.place(from)
				host.tick(0.1)
		if story.counters.get("m10.lobby", 0) and resume_once(step): return
	if step == "grab_rig" and story.counters.get("m7.speakers", 0) == 2 and resume_once(step): return
	if step == "wreck_vf9" and story.counters.get("m12.trunk", 0) == 2 and host.spots.rows.has("m.trunk"):
		if not restored.has(step):
			restored.trunk_at = host.missions.goal()
			if resume_once(step): return
		check(host.missions.goal().distance_to(restored.trunk_at) < 0.1, "Long's VF 9 stays put for the last hit")
	if step == "deliver_village" and waited >= 5:
		check(host.guards.cones and host.guards.cones.get_child_count() >= 12, "delivery roadblocks")
		if wheels.driving("m.van"):
			check(wheels.loaded("m.van") and ride.folder == (Wheels.BUS if OS.get_cmdline_user_args().has("--bus") else Wheels.VAN), "driving chosen vehicle with speakers")
			if resume_once(step): return
	if step == "lose_bql" and waited == 6:
		check(host.heat.level() == 2, "two stars at the mall")
		check(host.hud.heat_text.text == host.loc.t("speaker.bql_guard"), "two-star scooter patrol has no buggy label")
		if resume_once(step): return
	if step == "scrap_ringers":
		var beaten: bool = story.line.has_fact("fight.m3_brighton.won")
		check(host.spots.rows.has("m.bag") == beaten, "bag offered only after victory")
		if beaten and resume_once(step): return
	for condition: String in story.current_step().get("done", []):
		if condition.begins_with("artifact ") and story.acquired.has(condition.get_slice(" ", 1)) and not story.inspected.has(condition.get_slice(" ", 1)) and waited % 30 == 0:
			host._read(true)
			return
		if condition in ["fact class.pe.1", "fact job.barista.1"] and host.spots.rows.has("life." + condition.get_slice(".", 1)):
			if ride.seated: ride.leave()
			var spot: Dictionary = host.spots.rows["life." + condition.get_slice(".", 1)]
			game.walker.place(spot.at)
			check(host.spots.near(spot.at).id == spot.id, "%s offered first, not %s" % [spot.id, host.spots.near(spot.at).id])
			host.spots.use(spot.at)
			return
	if host.heat.level() and waited % 260 == 0: host.heat.search.capture(); host.heat._sync("")
	var goal: Vector3 = host.missions.goal()
	if not goal.is_finite() and host._target: goal = host._frame(host._target).origin
	if decoy and step == "clear_bridge":
		for id in ["m.tu", "m.crackers"]: if host.spots.rows.has(id):
			var row = host.spots.rows[id].at
			goal = row.global_position if row is Node3D else row
	if by_bus and goes_by_bus(step, goal): return
	# Nobody arrives sooner than they could: at a run nearby, at town speed further off. That leaves everybody the time to say what they have to say.
	if goal.is_finite() and (not _to.is_finite() or _to.distance_to(goal) > 12.0):
		var far: float = host.position().distance_to(goal)
		_there = waited + int(10.0 * far / (5.0 if far < 60.0 else 13.0))
	_to = goal
	if step == "ride_school":
		ride.set_down(Transform3D(Basis(), goal))
		return
	if step in VANS:
		var van: String = wheels.state().get("vehicle", "m.van") if step == "escort_van" else "m.van"
		if not wheels.driving(van): board(van, waited)
		elif goal.is_finite() and waited >= _there: ride.set_down(Transform3D(Basis(), goal + Vector3(5, 0, 0)))
		return
	if step == "getaway_vf7" and ride.seated and ride.folder == Wheels.VF7 and waited > 3:
		check(host.missions.people.chi.doing() == "chair", "Chi rides in the VF 7")
		if resume_once(step): return
	if step == "getaway_vf7" and not (ride.seated and ride.folder == Wheels.VF7):
		if wheels._rows.has("m.getaway"): board("m.getaway", waited)
		return
	if step == "race_tu" and not (ride.seated and ride.bike):
		if wheels._rows.has("m.evo"): board("m.evo", waited)
		if not ride.seated: return
	if step in BY_CAR and not ride.seated: ride.enter()
	if step == "race_tu" and wheels.state().get("id") == "m8":
		if not rematch and wheels.state().time > 5.0:
			rematch = true
			wheels.lost.emit("m8", "beaten")
		elif wheels.state().time > 90.0: wheels.won.emit("m8")
	if step == "chase_vf9" and wheels.state().get("id") == "m11":
		var now := wheels.state()
		if not given_up.has(step) and now.time > 1:
			given_up[step] = waited
			ride.set_down(Transform3D(Basis(), wheels.point("haiau_start")))
			wheels._finish("escaped")
			host.missions.tick(DT)
			check(wheels._rows.has("m.vf7") and wheels.vehicle("m.vf7").origin.is_finite(), "a VF 7 is available for the second chase")
			return
		if now.time > 55 and resume_once(step): return
		if now.phase == "flee":
			ride.driver.place(wheels.course.at(now.metres - 14), 0.0)
			ride.driver.drive.speed = now.speed
			ride.car.transform = ride.driver.stand(0.0)
			return
		check(now.metres >= now.lap and now.close >= 45, "lake crossed under moving pursuit")
	if not goal.is_finite() or waited % 5 or waited < _there: return
	if ride.seated and step in BY_CAR: ride.driver.place(goal, 0.0); ride.car.transform = ride.driver.stand(0.0)
	else:
		if ride.seated: ride.leave()
		game.walker.place(goal)
	if waited % 15 == 0:
		# Exercise the real E binding. In a vehicle it normally signals right.
		var use := InputEventKey.new()
		use.keycode = KEY_E
		use.physical_keycode = KEY_E
		use.pressed = true
		root.push_input(use)


# The whole way of a player: to the nearest stop, E, the first of the list, and off at the other end.
func goes_by_bus(step: String, goal: Vector3) -> bool:
	var bus = host.bus
	if not goal.is_finite() or host.position().distance_to(goal) < 600.0 or bus.refusal() != "": return false
	var trip := "%s %s" % [step, goal.snapped(Vector3.ONE * 50)]
	if rode.has(trip): return false
	var from: int = bus.nearest_to(host.position())
	if bus.nearest_to(goal) == from: return false
	if ride.seated: ride.leave()
	game.walker.place(bus.stand(from))
	bus._look = 0.0
	host.tick(0.1)
	if host.blocked(): return true
	rode[trip] = bus.nearest_to(goal)
	if host.spots.near(host.position()).get("id") != "bus": print("    at ", bus.stops[from].id, " there is ", host.spots.near(host.position()), " ", game.state(), " gap ", bus.gap, " ", bus.nearest, " of ", from, " blocked ", host.blocked(), " at ", host.position(), " ", bus.stand(from))
	check(host.spots.near(host.position()).get("id") == "bus" and host.spots.use(host.position()), "the bus is offered in " + step)
	# In M14 two people wait at once, and the list begins with the first of them. Whoever wants to go to the other one looks for the stop.
	if host.goal_now().distance_to(goal) < 30.0: check(bus.screen.visible and bus.screen._now.rows[0].goal and bus.screen.picked == rode[trip], "the stop nearest to the goal is first in " + step)
	bus.screen._since = 1.0
	bus.screen._choose(rode[trip])
	check(not bus.busy() and bus._between(host.position(), bus.stops[rode[trip]].at) < 14.0, "at the other stop in " + step)
	print("    by bus to ", bus.stops[rode[trip]].id, " in ", step, ", ", roundi(host.position().distance_to(goal)), " m left")
	return true


# Up to a parked vehicle, on one side and then the other, and into it.
func board(id: String, waited: int) -> void:
	if ride.seated: ride.leave()
	game.walker.place(wheels.vehicle(id) * Vector3(1.4 if waited % 2 else -1.42, 0, -0.4))
	drive.after_motion(1.0 / 60)
	drive.borrow(game.walker.body)
	if not ride.seated and waited % 300 == 299:
		print("    cannot board ", id, " at ", wheels.vehicle(id).origin, ": own ", ride.away(game.walker.body), " donors ", drive.donors(game.walker.body).map(func(r): return [r.gap, r.v.get("id"), r.v.get("locked")]))
