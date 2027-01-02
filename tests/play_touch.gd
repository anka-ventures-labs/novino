extends "res://tests/play_through.gd"
## The robot of play_through.gd with two thumbs and nothing else: no key, no mouse button, no call into the game once it runs. It sees what the screen shows, holds a phone of 844 x 390
## points, steers with the stick, holds gas and brake, turns the view with the other thumb, taps prompts, buttons, cards, answers and papers, goes through cutscenes line by line and
## skips every other one with two taps. What it has over a person: it knows the streets and never misses a button. So it proves that everything can be reached, and not that it is easy.
##
##   NOVINO_LIMIT=900 sh tools/mac.sh test tests/play_touch.gd --fixed-fps 60 -- --play --parts driving --no-poses --screen --slot touch --until m2_clock_in
##   … --continue --until m3_brighton          goes on from the game that the last run saved, with the button for it
##   … --town                                    saves, rides a kilometre through traffic, fights three in the street, and loads
const Kit := preload("res://ui/kit.gd")
const Screen := preload("res://addons/anka_world/interface/screen.gd")
const GLASS := Vector2i(844, 390)
## What a finger does for a key of the other robot.
const AS := {KEY_F: {"foot": "ride", "car": "leave"}, KEY_R: {"foot": "back_to_car", "car": "rescue"}, KEY_J: {"foot": "artifacts", "car": "artifacts"}, KEY_SPACE: {"fight": "dodge"}, KEY_C: {"fight": "counter"}, KEY_E: {"foot": "use", "car": "right"}}
var touch
var table
var counted := {}
var thumbs := {}
var aimed := 0.0
var skims := false
var pedal := ""
var words_said := 0
var spied := PackedStringArray()


## Nothing but touches may come in. This sits before everything else and writes down what does.
class Guard extends Node:
	var other := []
	func _input(event: InputEvent) -> void:
		var made: bool = event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION
		if event is InputEventScreenTouch or event is InputEventScreenDrag or made or event is InputEventAction: return
		other.append(event.as_text())


var guard := Guard.new()


func run() -> void:
	rng.seed = 814
	create_timer(float(option("--limit", "880"))).timeout.connect(func(): fail("out of time"))
	root.size = GLASS
	game = Quiet.new()
	game.saves = "user://test-through-" + option("--slot", "touch").validate_filename()
	root.add_child(game)
	host = game.sandbox
	ride = game.ride
	table = game.hud.keys
	touch = host.fingers.touch
	root.add_child(guard)
	await wait(30)
	# The first finger wakes the buttons, on a part of the title where nothing is.
	at_glass(Vector2(600, 30), 3)
	await wait(20)
	if not Kit.hand.on or not table.using_touch():
		fail("a finger does not wake the controls")
		return
	if args.has("--continue"): await click(host.menu.buttons.continue)
	else:
		await click(host.menu.buttons.new)
		await click(host.menu.buttons.start)
	if host.menu.visible or not host.started:
		fail("title")
		return
	var done := false
	if args.has("--town"): done = await town()
	else: done = await story(option("--until"))
	if not done: return
	keys([])
	await wait(20)
	if guard.other:
		fail("something else than a finger played: %s" % [guard.other.slice(0, 5)])
		return
	var still: Array = table.rows.filter(func(row): return ["foot", "car", "fight"].any(func(state): return table.held(row.id, state))).map(func(row): return row.id)
	if still:
		fail("at the end a finger still holds %s" % [still])
		return
	print("FINGERS DID ", counted)
	print("PLAYED WITH FINGERS OK, %d frames, %.1f minutes of play" % [frames, frames / 3600.0])
	quit()


# --- the story

func story(until: String) -> bool:
	var line = host.story.line
	while true:
		var now: String = line.current_step_key() if line.current_stop() else "free"
		if now != step:
			if step: summary("STEP")
			for what in [["road", null], ["parked", false], ["goal", Vector3.INF], ["last_goal", Vector3.INF], ["last_mark", Vector3.INF], ["rescues", 0], ["still", 0], ["travel", 0], ["tries", 1], ["leg", ""]]: set(what[0], what[1])
			path.clear()
			trail.clear()
			step = now
			start = frames
			print("BEGIN ", step, " ", host.position(), " ms ", Time.get_ticks_msec())
			if step.get_slice("/", 0) == until: return await saves()
		if (frames - start) % 1800 == 0: report()
		if frames - start > 36000 or tries > 4:
			fail("timeout in " + step)
			return false
		if host.card.showing() in ["lost", "busted"] and not lost:
			tries += 1
			print("RETRY ", step, " ", tries, " ", host.card.showing())
			road = null
			parked = false
			path.clear()
		lost = host.card.showing() in ["lost", "busted"]
		if host.street.state: fight()
		elif host.blocked(): over()
		else: play(step.get_slice("/", 1))
		await wait(1)
	return false


# Cutscenes, cards, papers and questions, each as a thumb gets through it.
func over() -> void:
	keys([])
	if host.scenes.playing():
		if touch.state != "scene":
			words_said = 0
			return
		if frames % 45: return
		words_said += 1
		# Every other one is skipped after two lines: once asks, twice does it.
		if skims and words_said > 2: press("skip")
		else: on_air("go_on")
		if words_said == 1: skims = not skims
	elif host.card.visible:
		if touch.state == "card" and frames % 30 == 0: on_air("dismiss")
	elif host.artifact.visible:
		if frames % 60 == 0: tapped(first(host.artifact, "BaseButton"), "paper closed")
	elif host.choice.visible:
		if frames % 40 == 0: tap(KEY_1 + right_answer())


func right_answer() -> int:
	var item = host.choice._now.ask
	return maxi(0, host.story.life.cafe_prices_vnd.keys().find(item.get("item", "")) if item is Dictionary else 0)


# --- the town: save, ride, fight, load

func town() -> bool:
	while host.blocked():
		over()
		await wait(1)
	step = "town/ride"
	if not await saves(): return false
	var from: Vector3 = host.position()
	var far := 0.0
	var was := from
	var to: Vector3 = host.missions.point(option("--to", "haiau_start"))
	var met := 0
	var fastest := 0.0
	print("RIDE ", from, " to ", to)
	while far < 1000.0 and not parked:
		if not ride.seated: own()
		else: drive(to)
		await wait(1)
		var at: Vector3 = host.position()
		if at.distance_to(was) < 5.0: far += at.distance_to(was)
		was = at
		fastest = maxf(fastest, ride.driver.speed())
		if frames % 30 == 0: met += game.traffic.vehicles.filter(func(v): return game.traffic.pose(v).origin.distance_to(at) < 25.0).size()
		if frames % 1200 == 0: print("  ", game.traffic.vehicles.size(), " in the streets, ", roundi(far), " m, ", roundi(ride.driver.speed() * 3.6), " km/h, others near ", met)
		if frames > 60000:
			fail("the ride takes too long after %d m" % far)
			return false
	print("RODE %d m with fingers, up to %d km/h, %d rescues, %d others within 25 m" % [far, fastest * 3.6, rescues, met])
	if met < 20:
		fail("that was no traffic")
		return false
	if far < 1000.0:
		fail("only %d m" % far)
		return false
	while ride.seated:
		leave()
		await wait(1)
	keys([])
	await wait(30)
	step = "town/fight"
	# Three of them come up to the player. That is the town's own beginning of such a fight, and the only thing here that no finger does.
	var at: Vector3 = game.walker.body
	if not host.street.fight({"ground": [at.x, at.z, 9.0], "who": "varsity_jock", "waves": [3], "wind": 210.0, "title": "arena.title"}):
		fail("no fight")
		return false
	var began := frames
	while host.street.state:
		fight()
		await wait(1)
		if frames - began > 14400:
			fail("the fight takes too long")
			return false
	print("FOUGHT three in %.0f s: %s" % [(frames - began) / 60.0, counted])
	while host.blocked():
		over()
		await wait(1)
	# Back to where the ride began, by the button for it.
	await menu()
	await click(host.menu.buttons.load)
	while game.load_curtain and game.load_curtain.busy: await wait(1)
	await wait(20)
	if host.position().distance_to(from) > 3.0:
		fail("loaded at %s and not at %s" % [host.position(), from])
		return false
	print("LOADED at ", host.position())
	return true


func menu() -> void:
	while absf(ride.driver.speed()) > 0.5 and ride.seated:
		keys([KEY_SPACE])
		await wait(1)
	keys([])
	await wait(10)
	press("menu")
	await wait(10)
	if not host.menu.visible: fail("the menu does not open")


func saves() -> bool:
	while host.blocked():
		over()
		await wait(1)
	await menu()
	await click(host.menu.buttons.save)
	await wait(5)
	if game.keep.trouble or not FileAccess.file_exists(game.keep.file("hand")):
		fail("not saved: " + game.keep.trouble)
		return false
	print("SAVED with a finger at ", host.position())
	game.autosave()
	return true


func report() -> void:
	super()
	print("FINGERS ", touch.state, " prompts ", touch.prompts, " away ", touch._away if touch.get("_away") != null else "", " buttons ", touch.buttons.map(func(b): return b.id), " thumbs ", thumbs, " falling ", host.falling(), " did ", counted)


# --- two thumbs

func finger(index: int, at: Vector2, down := true) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	if down: thumbs[index] = at
	else: thumbs.erase(index)


func drag(index: int, at: Vector2) -> void:
	if thumbs.get(index, Vector2.INF).distance_to(at) < 0.5: return
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	event.relative = at - thumbs.get(index, at)
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	thumbs[index] = at


func at_glass(at: Vector2, index := 2) -> void:
	finger(index, at)
	finger(index, at, false)


func there(id: String) -> bool: return touch._shown and touch.buttons.any(func(b): return b.id == id)


func middle(id: String) -> Vector2:
	for b in touch.buttons: if b.id == id: return b.rect.get_center()
	return Vector2.INF


func press(id: String) -> bool:
	if not there(id): return false
	at_glass(middle(id))
	count(id)
	return true


# The free picture, above the thumbs.
func on_air(id: String) -> void:
	at_glass(Vector2(GLASS.x * 0.5, GLASS.y * 0.35))
	count(id)


func count(id: String) -> void: counted[id] = counted.get(id, 0) + 1


func first(screen_: Node, kind: String) -> Control:
	for one in screen_.find_children("*", kind, true, false): if one.is_visible_in_tree() and not one.disabled: return one
	return null


func tapped(on: Control, what: String) -> void:
	if not on: return
	at_glass(on.get_global_rect().get_center())
	count(what)


func click(button: Button) -> void:
	if not button.is_visible_in_tree() or button.disabled:
		fail("button " + button.text)
		return
	finger(2, button.get_global_rect().get_center())
	await wait(3)
	finger(2, button.get_global_rect().get_center(), false)
	count("button of a screen")
	await wait(18)


func mouse(_at: Vector2, down: bool) -> void:
	if down and host.street.state == "fight": press("strike")


func key(code: int, _down: bool) -> void: fail("a key: " + OS.get_keycode_string(code))


func tap(code: int) -> void:
	if code == KEY_R and not ride.seated: foot_returns += 1
	elif code == KEY_R: road_returns += 1
	if host.choice.visible and code >= KEY_1 and code <= KEY_6:
		var ways: Array = host.choice.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())
		if code - KEY_1 < ways.size(): tapped(ways[code - KEY_1], "answer")
		return
	if code == KEY_ENTER:
		tapped(first(host.card, "Button"), "once more")
		return
	var at: String = touch.state
	var id: String = AS.get(code, {}).get(at, "")
	if not id: return
	# By its words, or by its button: both have to work.
	var rows: Array = touch.prompts.filter(func(row): return row[1] == id)
	if rows and frames % 2 == 0:
		at_glass(rows[0][0].get_center())
		count(id + " by its prompt")
	elif not press(id) and rows:
		at_glass(rows[0][0].get_center())
		count(id + " by its prompt")
	# The way back to the road is only offered to whoever has given gas for a while and stands.
	elif id == "rescue" and not there("rescue"): hold("gas", 170)


# The button for the way back is only there from a dozen metres on. Nearer one walks.
func own() -> void:
	if ride.seated or there("back_to_car") or ride.near(game.walker.body) or not ride.folder: super()
	else: walk(ride.car.global_position)


# A button under the right thumb, until something else is wanted of it.
var _holds_until := 0

func hold(id: String, many: int) -> void:
	right(id)
	_holds_until = frames + many


func right(id: String) -> void:
	if id == pedal and (not id or thumbs.has(1)): return
	if thumbs.has(1): finger(1, thumbs[1], false)
	pedal = ""
	if id and there(id):
		finger(1, middle(id))
		pedal = id
		count(id)


func left(to: Vector2) -> void:
	var home: Vector2 = touch._home
	if to == Vector2.ZERO:
		if thumbs.has(0): finger(0, thumbs[0], false)
		return
	if not touch._shown: return
	if not thumbs.has(0):
		finger(0, home)
		count("stick")
	drag(0, home + Vector2(to.x, -to.y) * touch.RING * touch._px)


# The keys that the other robot would hold, as two thumbs.
func keys(want: Array) -> void:
	held = want
	var way := Vector2(int(KEY_D in want) - int(KEY_A in want), int(KEY_W in want) - int(KEY_S in want))
	if touch.state == "car":
		if frames < _holds_until: return
		right("brake" if KEY_SPACE in want else "gas" if way.y > 0 else "slow" if way.y < 0 else "")
		if way.x == 0.0 and not want: left(Vector2.ZERO)
		elif way.x != 0.0: left(Vector2(way.x, 0))
		return
	right("")
	# Past the ring runs.
	left(way.limit_length() * (1.3 if KEY_SHIFT in want else 0.95))
	if way.y <= 0.0 and way != Vector2.ZERO: turn_view(-signf(way.x if way.x else 1.0) * 0.06)
	elif thumbs.has(2): finger(2, thumbs[2], false)


# Whoever walks sideways turns the view there with the other thumb. Walking and looking at once is what two thumbs are for.
func turn_view(by: float) -> void:
	if not touch._shown or frames % 2: return
	var from := Vector2(560, 150)
	if not thumbs.has(2):
		finger(2, from)
		count("look")
	var to: Vector2 = thumbs[2] - Vector2(by / host.fingers.TURNS.x, 0)
	if to.x < 430 or to.x > 690:
		finger(2, thumbs[2], false)
		return
	drag(2, to)


# The thumb moves ten times a second, and the stick says how far.
func steer_towards(point: Vector3, top: float) -> void:
	var aim: Vector3 = ride.driver.pose.affine_inverse() * point
	var speed: float = ride.driver.speed()
	if frames >= _holds_until: right("gas" if speed < top else "slow" if speed > top + 0.6 else "")
	if frames % 6: return
	var car: Dictionary = ride.driver.drive.car
	var ratio: float = speed * speed * tan(car.turn) / (car.authority * car.axle)
	var steer := clampf(atan(2 * aim.x * car.axle / maxf(1, aim.length_squared())) / atan(tan(car.turn) / sqrt(1 + ratio * ratio)), -1.0, 1.0)
	if aim.z > 0: steer = signf(aim.x)
	aimed = steer
	left(Vector2(signf(steer) * (absf(steer) * (1.0 - touch.DEAD) + touch.DEAD) if absf(steer) > 0.02 else 0.001, 0))
