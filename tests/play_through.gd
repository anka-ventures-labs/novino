extends SceneTree
## See docs/PLAYTHROUGH.md. No rendering on the test machine. The town still
## thinks on every physics tick, including the patrols, collisions and wheels.
class Quiet extends "res://main.gd":
	func light() -> void: pass
	func fill(_eye: Vector3) -> void: pass
	func seen_from(_dt: float, _eye: Camera3D) -> void: pass

const Route := preload("res://place/wheels_route.gd")
const FLAT := Vector3(1, 0, 1)
var game
var host
var ride
var view := SubViewport.new()
var args := OS.get_cmdline_user_args()
var held := []
var frames := 0
var start := 0
var step := ""
var tries := 1
var goal := Vector3.INF
var parked := false
var slow := 0
var ahead_from := Vector3.INF
var rescue := 0
var road
var rescues := 0
var cargo := 1.0
var lost := false
var watched := 0
var ending := ""
var films := 0
var watching := false
var bus := false
var finale := false
var leg := ""
var rng := RandomNumberGenerator.new()
var reacting := 0
var punch := 0
var path := []
var target := Vector3.INF
var last := Vector3.INF
var still := 0
var destination := Vector3.INF


func _initialize() -> void: run.call_deferred()


func option(name: String, otherwise := "") -> String:
	return args[args.find(name) + 1] if args.has(name) else otherwise


func run() -> void:
	ending = option("--ending", "broadcast")
	rng.seed = 814
	view.size = Vector2i(1280, 720)
	view.handle_input_locally = true
	root.add_child(view)
	game = Quiet.new()
	game.saves = "user://test-through-" + option("--slot", "one").validate_filename()
	view.add_child(game)
	host = game.sandbox
	ride = game.ride
	await wait(30)
	if args.has("--continue"):
		await click(host.menu.buttons.continue)
	else:
		await click(host.menu.buttons.new)
		await click(host.menu.buttons.start)
	if host.menu.visible or not host.started:
		fail("title")
		return
	if args.has("--load"):
		tap(KEY_F9)
		await wait(3)
	var line = host.story.line
	if args.has("--expect") and line.current_step_key().get_slice("/", 1) != option("--expect"):
		fail("expected " + option("--expect") + ", got " + line.current_step_key())
		return
	while true:
		var now: String = line.current_step_key() if line.current_stop() else "free"
		if now != step:
			if step.ends_with("/clear_bridge") and not line.has_fact("tu_decoy" if args.has("--decoy") else "hung_tea"):
				fail("wrong bridge route")
				return
			if step: print("STEP ", step, " ", frames - start, " ", tries)
			step = now
			leg = ""
			start = frames
			tries = 1
			road = null
			rescues = 0
			parked = false
			path.clear()
			still = 0
			print("BEGIN ", step, " ", host.position(), " ms ", Time.get_ticks_msec())
		if (frames - start) % 1200 == 0: report()
		if frames - start == 21600: print("LONG ", step)
		if frames - start > 64800 or tries > 4:
			fail("timeout")
			return
		if host.scenes.playing() and not watching:
			watching = true
			films += 1
			print("FILM ", films, " ", host._token, " ", frames)
			if host._token == "scene:act4_end": finale = true
			if host._token.begins_with("epilogue:"): bus = true
		elif not host.scenes.playing(): watching = false
		if watched < films and (not host.blocked() or host.street.state or host.choice.visible or host.artifact.visible):
			print("CONTROL ", films, " ", frames)
			watched = films
		var failed: bool = host.card.showing() in ["lost", "busted"]
		if failed and not lost:
			tries += 1
			print("RETRY ", step, " ", tries, " ", host.card.showing())
			road = null
			parked = false
			rescues = 0
			slow = 0
			path.clear()
		lost = failed
		if host.street.state:
			fight()
		elif host.blocked():
			keys([])
			if host.scenes.playing() and args.has("--skip") and frames % 20 == 0: tap(KEY_ESCAPE)
			elif host.artifact.visible and frames % 120 == 0: tap(KEY_ESCAPE)
			elif host.choice.visible and frames % 36 == 0:
				var item = host.choice._now.ask
				var i := maxi(0, host.story.life.cafe_prices_vnd.keys().find(item.get("item", "")) if item is Dictionary else 0)
				if item is String and item == "finale.ask": i = ["broadcast", "pier_clean", "deal"].find(ending)
				tap(KEY_1 + i)
		elif step == "free":
			keys([])
			if not (line.has_fact("freeroam.forever") and line.has_fact("finale." + ending) and bus and finale):
				fail("missing finale or epilogue")
				return
			var from: Vector3 = host.position()
			for code in [KEY_W, KEY_A, KEY_S, KEY_D]:
				keys([KEY_SHIFT, code])
				await wait(30)
				if host.position().distance_to(from) > 0.7: break
			keys([])
			if host.blocked() or host.position().distance_to(from) < 0.7:
				fail("no control after the bus")
				return
			print("FREE ", ending, " ", frames - start, " frames, films ", films)
			quit()
			return
		elif stopping():
			keys([])
			if args.has("--mark"):
				tap(KEY_F5)
				await wait(3)
			tap(KEY_ESCAPE)
			await wait(15)
			print("SAVE ", step, " ", frames, " partial ", frames - start, " tries ", tries)
			await click(host.menu.buttons.quit)
			fail("quit")
			return
		else: play(step.get_slice("/", 1))
		await wait(1)


func stopping() -> bool:
	var stop := option("--stop")
	if stop == "banners": return step.ends_with("/swap_four") and host.story.counters.get("m5.banners", 0) == 2
	return stop != "" and step.get_slice("/", 1) == stop


func report() -> void:
	print(frames, " ", step, " ", host.position(), " -> ", goal, " ", game.state(), " ", held, " ", host.street.state, " heat ", host.heat.level(), " film ", host.scenes.playing(), " menu ", host.menu.visible, " card ", host.card.visible, " ask ", host.choice.visible)


func fail(why: String) -> void:
	report()
	push_error("PLAY FAILED " + why)
	quit(1)


func wait(n: int) -> void:
	for i in n:
		await process_frame
		frames += 1


func mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	event.global_position = at
	view.push_input(event, true)


func click(button: Button) -> void:
	if not button.is_visible_in_tree() or button.disabled:
		fail("button " + button.text)
		return
	var at := button.get_global_rect().get_center()
	mouse(at, true)
	await wait(3)
	mouse(at, false)
	await wait(18)


func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	view.push_input(event, true)


func tap(code: int) -> void:
	key(code, true)
	key(code, false)


func keys(want: Array) -> void:
	for code in held:
		if code not in want: key(code, false)
	for code in want:
		if code not in held: key(code, true)
	held = want


func play(id: String) -> void:
	if host.missions._key != step:
		keys([])
		return
	for condition: String in host.story.current_step().get("done", []):
		if condition.begins_with("artifact ") and id != "take_bands":
			var item := condition.get_slice(" ", 1)
			if host.story.acquired.has(item) and not host.story.inspected.has(item):
				keys([])
				if frames % 20 == 0: tap(KEY_J)
				return
	goal = host.missions.goal()
	if not goal.is_finite() and host._target:
		var p: Array = host.story.anchors[host._target].at
		goal = Vector3(p[0], 0, p[1])
	var activity: String = {"pe_class": "life.pe", "barista_shift": "life.barista"}.get(id, "")
	if activity and host.spots.rows.has(activity): goal = host.spots.rows[activity].at
	if host.falling():
		keys([])
		return
	if id == "ride_school" and ride.seated:
		drive(goal)
		return
	var now: Dictionary = host.wheels._s
	if id == "brawl_crew" and ride.seated and host.position().distance_to(goal) > 45 and not parked:
		drive(goal)
		return
	if id == "clear_bridge":
		var decoy := args.has("--decoy")
		var next := ""
		for name in (["m.tu", "m.crackers"] if decoy else ["m.hung", "m.radio"]):
			if host.spots.rows.has(name):
				var spot = host.spots.rows[name].at
				goal = spot if spot is Vector3 else spot.global_position
				next = name
		if next != leg:
			leg = next
			parked = false
			road = null
		if not next:
			keys([])
			return
	if id == "escort_van":
		var van: String = now.get("vehicle", "")
		if not van:
			keys([])
			return
		if host.wheels.driving(van):
			if now.load != cargo:
				print("LOAD ", now.load, " at ", host.position(), " speed ", ride.driver.speed())
				cargo = now.load
			drive(Vector3(820.5, 0, 193))
			return
		if host.position().distance_to(goal) < 80: parked = true
		if parked: board(van)
		elif not ride.seated: own()
		else: drive(Vector3(-1224, 0, 726))
		return
	if id == "chase_vf9":
		if now.get("id") == "m11": contest(now)
		elif not ride.seated: board("m.vf7")
		else: drive(goal)
		return
	if id == "shake_lockdown" and ride.seated:
		if host.position().distance_to(goal) > 34 and not parked: drive(goal)
		else: leave()
		return
	if id == "race_tu":
		if ride.seated and not ride.bike and host.position().distance_to(goal) < 43: parked = true
		if now.get("id") == "m8":
			contest(now)
		elif ride.seated and ride.bike and offered(""):
			keys([])
			if frames % 12 == 0: tap(KEY_E)
		elif host.missions._progress and host.missions._progress[0].key == "help.ride": board("m.evo")
		elif parked and not ride.bike:
			if ride.seated:
				if ride.driver.driving_itself(): tap(KEY_G)
				leave()
			else: walk(goal)
		elif host.position().distance_to(goal) > 14:
			if not ride.seated: own()
			elif ride.bike: drive(goal)
			else: taxi("haiau")
		elif not ride.seated or not ride.bike: board("m.evo")
		else: keys([])
		return
	if id == "getaway_vf7":
		if not ride.seated or ride.folder != host.wheels.VF7: board("m.getaway")
		else: drive(Vector3(1131, 0, 55))
		return
	if id == "deliver_village":
		if not host.wheels.driving("m.van"): board("m.van")
		elif host.position().distance_to(goal) < 13: keys([KEY_SPACE])
		else: drive(Vector3(-1224, 0, 726))
		return
	if id == "take_bands" and goal.distance_to(host.position()) > 250: parked = false
	if id == "lose_bql": goal = Vector3(772, 0, 233)
	if id == "escape_scooter":
		goal = Vector3(-802, 0, 159)
	if id in ["meet_my", "escape_scooter", "go_brighton", "grab_rig", "lose_bql", "meet_chi", "raid_saobien", "take_bands", "clear_bridge"] or (id == "chase_snitch" and host.story.counters.get("m1.snitch", 0)):
		var gap: float = host.position().distance_to(goal)
		if gap < 50: parked = true
		if not parked and goal.is_finite():
			if not ride.seated: own()
			else: drive(Vector3(-1224, 0, 726) if id == "chase_snitch" else goal)
			return
	if ride.seated:
		leave()
		return
	if offered(activity):
		keys([])
		if frames % 12 == 0:
			print("USE ", step, " ", host.position())
			tap(KEY_E)
		return
	if goal.is_finite(): walk(goal)
	else: keys([])


func board(id: String) -> void:
	if ride.seated:
		leave()
		return
	var row: Dictionary = host.wheels._rows.get(id, {})
	if not row:
		keys([])
		return
	var pose: Transform3D = host.wheels.vehicle(id)
	var reach := 0.78 if id == "m.evo" else 1.42
	var left := pose * Vector3(-reach, 0, -0.35)
	var right := pose * Vector3(reach, 0, -0.35)
	var at: Vector3 = host.position()
	if host._to_borrow and at.distance_to(pose.origin) < 2.4:
		keys([])
		if frames % 15 == 0: tap(KEY_F)
	else: walk(left if left.distance_to(at) < right.distance_to(at) else right)


func leave() -> void:
	keys([KEY_SPACE])
	if absf(ride.driver.speed()) < 0.5 and frames % 12 == 0: tap(KEY_F)


func taxi(where: String) -> void:
	keys([])
	if frames % 24: return
	var driving = game.parts.driving
	if driving.data.destinations[driving.destination].id != where: tap(KEY_T)
	elif not ride.driver.driving_itself(): tap(KEY_G)


func own() -> void:
	keys([])
	if frames % 18 == 0: tap(KEY_F if ride.near(game.walker.body) else KEY_R)


func offered(activity: String) -> bool:
	for spot in host.spots.rows.values():
		if leg and spot.id != leg: continue
		if not spot.id.begins_with("m.") and spot.id != activity: continue
		if spot.car == "only" and not ride.seated or spot.car == "no" and ride.seated: continue
		var at: Vector3 = spot.at if spot.at is Vector3 else spot.at.global_position
		if ((host.position() - at) * FLAT).length() <= spot.radius: return true
	return false


func walk(to: Vector3) -> void:
	var at: Vector3 = game.walker.body * FLAT
	to *= FLAT
	if at.distance_to(last) > 0.5:
		last = at
		still = 0
	still += 1
	if target.distance_to(to) > 5 or still == 55 or (not path.is_empty() and at.distance_to(path.back()) > 8):
		path.clear()
		target = to
	if still > 480:
		fail("no way on foot")
		return
	if not path and (still == 1 or still == 60) and at.distance_to(to) > 1.2 and not clear(at, to):
		path = plan(at, to, 0.55 if at.distance_to(to) < 35 else (1.25 if still > 50 else 2.25))
	while path and at.distance_to(path.back()) < 0.38: path.pop_back()
	var delta: Vector3 = (to if not path else path.back()) - at
	keys(direction(delta, game.yaw) if path or delta.length() > 0.5 else [])


func clear(a: Vector3, b: Vector3) -> bool:
	return game.town.footing.opens(a, b, 0.184, 0.2)


# Weighted A* on the same walls and furniture the walker sees. Replan
# when something moves or the next corner proves too tight.
func plan(at: Vector3, to: Vector3, scale_: float) -> Array:
	var open := [[0.0, Vector3.ZERO]]
	var via := {Vector3.ZERO: Vector3.ZERO}
	var cost := {Vector3.ZERO: 0.0}
	var best := Vector3.ZERO
	var least := at.distance_to(to)
	var order := func(a, b): return a[0] > b[0]
	while open and via.size() < 28000:
		var cell: Vector3 = open.pop_back()[1]
		var here := at + cell * scale_
		if here.distance_to(to) < least:
			best = cell
			least = here.distance_to(to)
			if least < maxf(1.0, scale_) or (least < 4 and clear(here, to)): break
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var next := cell + Vector3(dx, 0, dz)
				if via.has(next): continue
				var p := at + next * scale_
				if not clear(here, p): continue
				via[next] = cell
				cost[next] = cost[cell] + p.distance_to(here)
				var row := [cost[next] + 1.5 * p.distance_to(to), next]
				open.insert(open.bsearch_custom(row, order), row)
	var out := []
	while best != Vector3.ZERO:
		out.append(at + best * scale_)
		best = via[best]
	print("WALK ", at, " -> ", to, " via ", out.size(), " left ", least)
	return out


func direction(delta: Vector3, yaw: float) -> Array:
	var local := delta.normalized().rotated(Vector3.UP, -yaw)
	var want := [KEY_SHIFT]
	if absf(local.x) > 0.38: want.append(KEY_D if local.x > 0 else KEY_A)
	if absf(local.z) > 0.38: want.append(KEY_S if local.z > 0 else KEY_W)
	return want


func drive(to: Vector3) -> void:
	var at: Vector3 = ride.driver.pose.origin
	if frames < rescue: return
	if not road or destination.distance_to(to) > 10:
		destination = to
		road = Route.new()
		var points := Route.between(game.traffic.net, at, to)
		if step.ends_with("/escort_van") and to.x > 0:
			points = host.wheels.route("old_village_edge", "lagoon_gate")
		if points.size() < 2:
			fail("missing road")
			return
		if step.ends_with("/escort_van") and to.x > 0: road.build(points, 12, 1.6, 2.6)
		else: road.build(points, 17, 1.75, 3.2)
		print("ROAD ", road.length, " ", points.slice(0, 3), " end ", points[-1])
	var s: float = road.line.get_closest_offset(at)
	var speed: float = ride.driver.speed()
	if step.get_slice("/", 1) not in ["ride_school", "deliver_village", "getaway_vf7", "race_tu", "escort_van"] and s > road.length - 14:
		parked = true
		return
	if ahead_from.distance_to(at) > 2:
		ahead_from = at
		slow = 0
	slow += 1
	if slow > 110:
		rescues += 1
		if rescues > 2:
			fail("road blocked")
			return
		print("STUCK ", at, " near ", game.town.footing.furniture_near(Vector2(at.x, at.z), 3))
		slow = 0
		rescue = frames + 100
		keys([])
		tap(KEY_R)
		road = null
		return
	var aim: Vector3 = road.at(s + maxf(2.8 if ride.bike else 4.2, speed * 0.48)) if s < road.length - 3 else to
	var top: float = road.limit[int(s)]
	if step.ends_with("/escort_van") and to.x > 0:
		# Ease around a barricade, or the car we left at the village.
		for block in game.town.footing.blocks.values():
			if at.distance_to(block.at) > 36: continue
			var place: float = road.line.get_closest_offset(block.at)
			var gap := place - s
			if gap < -6 or gap > 32: continue
			var side: Vector3 = road.pose(place).basis.x
			var off: float = (block.at - road.at(place)).dot(side)
			if absf(off) > 2.5: continue
			top = minf(top, 4.2 + maxf(0, gap - 12) * 0.4)
			var passing := 1.0 - smoothstep(4, 18, absf(gap - maxf(4.2, speed * 0.48)))
			aim += side * (-1 if off > -0.2 else 1) * 3.1 * passing
			if frames % 90 == 0: print("BARRIER ", block.at, " ", off, " ", gap)
			break
	steer_towards(aim, top)
	if args.has("--verbose-drive") and frames % 180 == 0: print("drive ", at, " s ", s, " speed ", speed, " aim ", aim)


func contest(now: Dictionary) -> void:
	if now.result:
		keys([KEY_SPACE] if ride.seated else [])
		return
	if now.countdown > 0:
		keys([])
		return
	var course = host.wheels.course
	var at: Vector3 = ride.driver.pose.origin
	var s: float = course.line.get_closest_offset(at)
	var race: bool = now.id == "m8"
	if race and (course.length < 1200 or course.at(0).distance_to(course.at(course.length)) > 2):
		fail("incomplete loop")
		return
	if race and now.n == 0 and s > course.length - 10: s = 0
	var speed: float = ride.driver.speed()
	var top: float = course.limit[int(s)]
	if race: top = minf(19.3, top * 1.05)
	else: top = minf(top * 1.06, maxf(0.0, now.speed + (now.gap - 13) * 0.4))
	var ahead := maxf(3, speed * 0.52)
	var aim: Vector3 = course.pose(minf(course.length, s + ahead), -0.82 if race else 0.0).origin
	steer_towards(aim, top)
	if frames % 600 == 0: print("CONTEST ", at, " ", s, " ", now)


func steer_towards(point: Vector3, top: float) -> void:
	var aim: Vector3 = ride.driver.pose.affine_inverse() * point
	var speed: float = ride.driver.speed()
	var want := []
	if speed < top: want.append(KEY_W)
	elif speed > top + 0.6: want.append(KEY_S)
	var car: Dictionary = ride.driver.drive.car
	var ratio: float = speed * speed * tan(car.turn) / (car.authority * car.axle)
	var steer := atan(2 * aim.x * car.axle / maxf(1, aim.length_squared())) / atan(tan(car.turn) / sqrt(1 + ratio * ratio))
	if aim.z > 0: steer = signf(aim.x)
	if absf(steer) > 0.018 and absf(steer) > ride._hand * signf(steer): want.append(KEY_D if steer > 0 else KEY_A)
	keys(want)


func fight() -> void:
	var ring = host.street
	keys([])
	if ring.state == "lost":
		if frames % 120 == 0: tap(KEY_ENTER)
		return
	if ring.state != "fight": return
	var cue = host.hud.dodge if host.hud.dodge.visible else host.hud.counter
	if not cue.visible: reacting = 0
	elif not reacting:
		# Watch the ring shrink to the last half second, then react.
		if cue.amount * cue.get_meta("seconds") < 0.51:
			reacting = -1 if rng.randf() < 0.25 else frames + rng.randi_range(15, 18)
	if reacting == frames:
		tap(KEY_SPACE if cue == host.hud.dodge else KEY_C)
		punch = frames + 22
	if host.activities.lesson or cue.visible: return
	var from: Vector3 = ring.host.player.global_position
	var closest := Vector3.INF
	for who in ring.host.rivals:
		if who.beaten: continue
		var d: Vector3 = (who.global_position - from) * FLAT
		if d.length() < closest.length(): closest = d
	if not closest.is_finite(): return
	if closest.length() > 2.0: keys(direction(closest, ring.yaw))
	if closest.length() < 3.2 and frames >= punch:
		punch = frames + rng.randi_range(18, 25)
		mouse(Vector2(640, 360), true)
		mouse(Vector2(640, 360), false)
