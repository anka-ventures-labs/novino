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
var rescue := 0
var road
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
	var line = host.story.line
	if args.has("--expect") and line.current_step_key().get_slice("/", 1) != option("--expect"):
		fail("expected " + option("--expect") + ", got " + line.current_step_key())
		return
	while true:
		var now: String = line.current_step_key() if line.current_stop() else "free"
		if now != step:
			if step: print("STEP ", step, " ", frames - start, " ", tries)
			step = now
			start = frames
			tries = 1
			road = null
			parked = false
			path.clear()
			still = 0
			print("BEGIN ", step, " ", host.position(), " ms ", Time.get_ticks_msec())
		if (frames - start) % 1200 == 0: report()
		if frames - start == 21600: print("LONG ", step)
		if frames - start > 43200:
			fail("timeout")
			return
		if host.street.state:
			fight()
		elif host.blocked():
			keys([])
			if host.scenes.playing() and args.has("--skip") and frames % 20 == 0: tap(KEY_ESCAPE)
			elif host.artifact.visible and frames % 120 == 0: tap(KEY_ESCAPE)
			elif host.choice.visible and frames % 36 == 0:
				var item = host.choice._now.ask
				var i := maxi(0, host.story.life.cafe_prices_vnd.keys().find(item.get("item", "")) if item is Dictionary else 0)
				tap(KEY_1 + i)
		elif step.get_slice("/", 1) == option("--stop", "go_brighton"):
			keys([])
			tap(KEY_ESCAPE)
			await wait(15)
			print("SAVE ", step, " ", frames)
			await click(host.menu.buttons.quit)
			fail("quit")
			return
		else: play(step.get_slice("/", 1))
		await wait(1)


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
	if id == "escape_scooter":
		goal = Vector3(-802, 0, 159)
	if id in ["meet_my", "escape_scooter", "go_brighton"] or (id == "chase_snitch" and host.story.counters.get("m1.snitch", 0)):
		var gap: float = host.position().distance_to(goal)
		if gap < 50: parked = true
		if not parked and goal.is_finite():
			if not ride.seated:
				keys([])
				if frames % 18 == 0: tap(KEY_F if ride.near(game.walker.body) else KEY_R)
			else: drive(Vector3(-1224, 0, 726) if id == "chase_snitch" else goal)
			return
	if ride.seated:
		keys([KEY_SPACE])
		if absf(ride.driver.speed()) < 0.5 and frames % 12 == 0: tap(KEY_F)
		return
	if offered(activity):
		keys([])
		if frames % 12 == 0: tap(KEY_E)
		return
	if goal.is_finite(): walk(goal)
	else: keys([])


func offered(activity: String) -> bool:
	for spot in host.spots.rows.values():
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
		path = plan(at, to, 0.55 if still > 50 or at.distance_to(to) < 35 else 1.65)
	while path and at.distance_to(path.back()) < 0.38: path.pop_back()
	var delta: Vector3 = (to if not path else path.back()) - at
	keys(direction(delta, game.yaw) if path or delta.length() > 0.5 else [])


func clear(a: Vector3, b: Vector3) -> bool:
	return game.town.footing.opens(a, b, 0.21, 0.2)


# Weighted A* on the same walls and furniture the walker sees. Replan
# when something moves or the next corner proves too tight.
func plan(at: Vector3, to: Vector3, scale_: float) -> Array:
	var open := [[0.0, Vector3.ZERO]]
	var via := {Vector3.ZERO: Vector3.ZERO}
	var cost := {Vector3.ZERO: 0.0}
	var best := Vector3.ZERO
	var least := at.distance_to(to)
	var order := func(a, b): return a[0] > b[0]
	while open and via.size() < 5000:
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
		if points.size() < 2:
			fail("missing road")
			return
		road.build(points, 17, 1.75, 3.2)
		print("ROAD ", road.length, " ", points.slice(0, 3), " end ", points[-1])
	var s: float = road.line.get_closest_offset(at)
	var speed: float = ride.driver.speed()
	if not step.ends_with("/ride_school") and s > road.length - 14:
		parked = true
		return
	slow = slow + 1 if absf(speed) < 1 else 0
	if slow > 110:
		print("STUCK ", at, " near ", game.town.footing.furniture_near(Vector2(at.x, at.z), 3))
		slow = 0
		rescue = frames + 100
		keys([])
		tap(KEY_R)
		road = null
		return
	var aim: Vector3 = ride.driver.pose.affine_inverse() * (road.at(s + maxf(2.8, speed * 0.48)) if s < road.length - 3 else to)
	var want := []
	var top: float = road.limit[int(s)]
	if speed < top: want.append(KEY_W)
	elif speed > top + 0.6: want.append(KEY_S)
	var car: Dictionary = ride.driver.drive.car
	var ratio: float = speed * speed * tan(car.turn) / (car.authority * car.axle)
	var steer := atan(2 * aim.x * car.axle / maxf(1, aim.length_squared())) / atan(tan(car.turn) / sqrt(1 + ratio * ratio))
	if aim.z > 0: steer = signf(aim.x)
	if absf(steer) > 0.018 and absf(steer) > ride._hand * signf(steer): want.append(KEY_D if steer > 0 else KEY_A)
	keys(want)
	if args.has("--verbose-drive") and frames % 180 == 0: print("drive ", at, " s ", s, " speed ", speed, " aim ", aim)


func fight() -> void:
	var ring = host.street
	keys([])
	if ring.state == "lost":
		if frames % 120 == 0:
			tries += 1
			print("RETRY ", step, " ", tries)
			tap(KEY_ENTER)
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
