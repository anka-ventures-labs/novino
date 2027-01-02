extends "res://tests/play_missions.gd"
## The VinBus from stop to stop, in the real town without a picture: where one stands, the list, the ride, the own scooter, the hour, when it is refused,
## a save at the stop, both languages, and steps of the story that begin when one comes by bus.
##
##   NOVINO_LIMIT=200 sh tools/mac.sh test tests/test_bus_ride.gd [-- --only stops|list|rides|refused|saved|words|steps]

## A step of every act and those that begin when one comes near: mission, step.
const STEPS := [[2, "meet_my"], [3, "go_brighton"], [4, "meet_court"], [6, "meet_chi"], [7, "grab_rig"], [8, "race_tu"], [9, "brawl_vinuni"], [12, "brawl_fountain"],
	[13, "raid_saobien"], [14, "clear_bridge"], [16, "sand_brawl"]]
var bus
var fresh := {}


class Town_ extends Quiet:
	func _ready() -> void:
		super()
		# The parts may run at the same time.
		var args := OS.get_cmdline_user_args()
		keep = Keep.new("user://test-bus-" + (args[args.find("--only") + 1] if args.has("--only") else "all"))


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var only: String = args[args.find("--only") + 1] if args.has("--only") else ""
	create_timer(170).timeout.connect(func():
		push_error("Out of time")
		quit(1))
	game = Town_.new()
	root.add_child(game)
	host = game.sandbox
	host.street.set_physics_process(false)
	drive = game.parts.driving
	ride = game.ride
	wheels = host.wheels
	bus = host.bus
	host.main.hands = {"move": Vector2.ZERO}
	await process_frame
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	fresh = game.snapshot().duplicate(true)
	for part in ["stops", "list", "rides", "refused", "saved", "words", "hands", "steps"]:
		if only and part != only: continue
		var before := failures
		var began := Time.get_ticks_msec()
		await call(part)
		print("  ", part, "  ", "ok" if failures == before else "FAILED", "  ", Time.get_ticks_msec() - began, " ms")
	print("BUS RIDE failures=", failures)
	quit(int(failures > 0))


# A mission as if everything before it were done, standing where nothing else is offered.
func at_mission(n: int) -> void:
	game.restore(fresh.duplicate(true))
	jump(n)
	for i in 40:
		if not host.blocked(): break
		turn("", i)
	host.tick(0.1)
	while host.blocked(): turn("", 1)


func at_stop(i: int) -> void:
	if ride.seated: ride.leave()
	game.walker.place(bus.stand(i))
	bus._look = 0.0
	host.tick(0.1)


func stops() -> void:
	check(bus.stops.size() == 39, "39 stops")
	var ground = game.town.footing
	var size: Array = ride.Car.sheet_of(ride.folder).size
	var half := Vector2(size[1], size[0]) * 0.5
	for i in bus.stops.size():
		var id: String = bus.stops[i].id
		var at: Vector3 = bus.stand(i)
		check(ground.kind(at.x, at.z) == ground.RAISED and ground.room(at, 0.35), "pavement to stand on at " + id)
		check(is_finite(ground.floor_height_at(at)) and ground.gets_out(at, 0.184, 0.2, {}), "a way from there at " + id)
		check(bus._between(at, bus.stops[i].at) < 9.0, "beside the lane at " + id)
		var spot: Transform3D = bus._parking(i, half, at)
		check(spot.origin.is_finite() and bus._between(spot.origin, at) < 9.0, "room for the scooter at " + id)
		var wide: Transform3D = bus._parking(i, Vector2(0.95, 2.4), at)
		if not wide.origin.is_finite(): print("    no room for a car at ", id)


func list() -> void:
	at_mission(2)
	at_stop(0)
	var goal: Vector3 = host.goal_now()
	check(bus._between(goal, host.missions.point("haiau_cafe")) < 15.0, "the goal is the café")
	var rows: Array = bus.choices(0, goal)
	check(rows.size() == 38 and rows.all(func(row): return row.stop != 0), "every other stop once")
	check(rows[0].goal and bus.stops[rows[0].stop].id == "hai_au_2_139", "the café's own stop first")
	check(rows.filter(func(row): return row.goal).size() == 1, "one is marked")
	for i in range(1, rows.size()): check(rows[i].metres >= rows[i - 1].metres, "nearer to the goal first")
	var there: int = rows[0].stop
	check(not bus.choices(there, goal)[0].goal, "nobody is sent away from the nearest one")
	var free: Array = bus.choices(0, Vector3.INF)
	check(not free[0].goal and is_equal_approx(free[0].metres, bus._between(bus.stand_at(free[0].stop), bus.stops[0].at)), "from here without a goal")
	for i in range(1, free.size()): check(free[i].metres >= free[i - 1].metres, "nearer to here first")
	# The screen: keys go through it, and a pointer looks first and rides second.
	check(host.spots.near(host.position()).get("id") == "bus", "offered at the stop")
	host.spots.use(host.position())
	var screen = bus.screen
	check(screen.visible and host.blocked() and screen.buttons.size() == 38, "the list is open and the town waits")
	screen._choose(there)
	check(screen.visible, "the press that opened it chooses nothing")
	screen._since = 1.0
	var second: int = rows[1].stop
	screen._by_pointer = true
	screen._look(second)
	screen._press(second)
	check(screen.visible and screen.picked == second, "the first click only looks")
	var out := InputEventAction.new()
	out.action = "ui_cancel"
	out.pressed = true
	root.push_input(out)
	check(not screen.visible and not host.blocked() and bus._between(host.position(), bus.stops[0].at) < 9.0, "Esc stays here")


# The list with a finger on a phone, with a gamepad and with keys, by real events.
func hands() -> void:
	at_mission(2)
	var send := func(event: InputEvent) -> void:
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		for i in 3: await process_frame
	var tap := func(at: Vector2) -> void:
		for down in [true, false]:
			var event := InputEventScreenTouch.new()
			event.position = at
			event.pressed = down
			await send.call(event)
	var press := func(button: int) -> void:
		for down in [true, false]:
			var event := InputEventJoypadButton.new()
			event.button_index = button
			event.pressed = down
			await send.call(event)
	var key := func(code: int) -> void:
		for down in [true, false]:
			var event := InputEventKey.new()
			event.keycode = code
			event.physical_keycode = code
			event.pressed = down
			await send.call(event)
	var opens := func(i: int) -> void:
		at_stop(i)
		host.spots.use(host.position())
		bus.screen._since = 1.0
		for n in 3: await process_frame
	for glass in [Vector2i(1280, 720), Vector2i(874, 402)]:
		root.size = glass
		var phone: bool = glass.x == 874
		if phone: host.fingers.density = 1.0
		for hand in (["touch"] if phone else ["pad", "keyboard"]):
			game.hud.keys._set_device(hand)
			host.fingers._fit()
			for language in ["en", "vi"]:
				host.loc.set_language(language)
				await opens.call(3)
				var room := Rect2(Vector2.ZERO, root.get_visible_rect().size)
				var plate: Rect2 = bus.screen._plate.get_global_rect()
				check(room.encloses(plate), "the list is inside %s in %s: %s" % [room, language, plate])
				for button in [bus.screen.hop, bus.screen.stay]: check(plate.encloses(button.get_global_rect()) and button.size.y >= 44.0 and button.get_minimum_size().x <= button.size.x + 0.5, "a whole button")
				for stop in bus.screen.buttons: check(bus.screen.buttons[stop].size.y >= 44.0, "a row high enough for a finger")
				check(plate.encloses(bus.screen.map.get_global_rect()) and bus.screen.map.size.y > 120.0, "the map is inside")
				var rows: Array = bus.screen._now.rows
				var second: int = rows[1].stop
				var middle := func(button) -> Vector2: return button.get_global_rect().get_center()
				match hand:
					"touch":
						await tap.call(middle.call(bus.screen.buttons[second]))
						check(bus.screen.visible and bus.screen.picked == second, "a finger looks first")
						await tap.call(middle.call(bus.screen.stay))
						check(not bus.screen.visible and bus.nearest == 3, "a finger stays")
						await opens.call(3)
						await tap.call(middle.call(bus.screen.buttons[second]))
						await tap.call(middle.call(bus.screen.hop))
					"pad":
						await press.call(JOY_BUTTON_B)
						check(not bus.screen.visible and not host.blocked(), "B stays")
						await opens.call(3)
						await press.call(JOY_BUTTON_DPAD_DOWN)
						check(bus.screen.picked == second, "the cross goes down the list")
						await press.call(JOY_BUTTON_A)
					"keyboard":
						await opens.call(3)
						await key.call(KEY_DOWN)
						check(bus.screen.picked == second, "a key goes down the list")
						await key.call(KEY_ENTER)
				check(not bus.busy() and bus._between(host.position(), bus.stops[second].at) < 14.0, "by %s in %s to the second of the list" % [hand, language])
	host.loc.set_language("en")


# What is said now, whole and not as the page that is shown.
func says(key: String) -> bool: return host.hud.speaks().get("line", {}).get("line", {}).get("en", "") == host.loc._ui.en[key]


func rides() -> void:
	at_mission(2)
	var seen := {}
	var from := 0
	for to in bus.stops.size():
		var at: Vector3 = bus.stops[to].at
		var zone: String = host.heat.zone_at(Vector2(at.x, at.z)).get("id", "none")
		if seen.has(zone) or to == from: continue
		seen[zone] = bus.stops[to].id
		at_stop(from)
		var hour: float = game.hour
		var metres: float = bus.road(from, to)
		check(metres > bus._between(bus.stops[from].at, at) * 0.9 and metres < 9000.0, "a way by road to " + zone)
		bus.ride_to(to)
		check(not bus.busy() and not host.blocked() and game.state() == "foot", "on foot in " + zone)
		check(host.hud._lines.size() == 2 and says("hud.bus.arrived") and host.hud.speaks().line.vars.stop == "stop." + bus.stops[to].id, "the stop is named, and the scooter in " + zone)
		check(bus._between(host.position(), at) < 10.0 and game.town.footing.room(game.walker.body, 0.3), "beside the stop in " + zone)
		check(absf(fposmod(game.hour - hour, 24.0) - metres / 25000.0) < 0.01, "%.3f h by road and not %.3f to %s" % [metres / 25000.0, fposmod(game.hour - hour, 24.0), zone])
		check(ride.bike and ride._identity == bus.Scooter.OWN and ride.away(host.position()) < 8.0, "the own scooter stands there in " + zone)
		check(game.town.footing.body_clear(ride._centre(ride.driver.pose, ride.car.sheet), ride._half), "and stands free in " + zone)
		drive.act("back_to_car")
		check(ride.near(host.position()), "R leads to it in " + zone)
		drive.act("ride")
		check(ride.seated, "F rides it in " + zone)
		from = to
	print("    ", seen)
	check(seen.size() >= 6, "a ride to every district with a stop")
	# What a mission lent stays, and the own one comes.
	at_stop(3)
	var van: String = wheels.stand(Wheels.VAN, bus._parking(3, Vector2(1.0, 2.4), game.walker.body).origin, 0.0, {"id": "m.van"})
	if ride.seated: ride.leave()
	game.walker.place(wheels.vehicle(van) * Vector3(1.45, 0, -0.4))
	drive.borrow(game.walker.body)
	check(wheels.driving("m.van"), "in the lent van")
	var stood: Vector3 = wheels.vehicle("m.van").origin
	at_stop(3)
	bus.ride_to(25)
	check(wheels.vehicle("m.van").origin.distance_to(stood) < 0.5, "a lent van stays where it was")
	check(ride._identity == bus.Scooter.OWN and ride.away(host.position()) < 12.0, "and the own scooter comes")
	# The clock of a mission.
	jump(8)
	while host.blocked(): turn("", 1)
	host.tick(0.1)
	var held: float = game.hour
	at_stop(25)
	bus.ride_to(1)
	check(absf(game.hour - held) < 0.01, "the hour of M8 stays")


func refused() -> void:
	var all := {}
	for stop in host.story.line.stops: for step in stop.steps: all[stop.id + "/" + step.id] = true
	check(all.size() == 42 and bus.data.steps.size() == 42, "all 42 steps are decided")
	for row in bus.data.steps: check(all.has(row.step) and row.bus in ["yes", "no", "until"] and row.why != "", "a decision for " + row.step)
	var said_ := {}
	var why := func(n: int, step: String) -> String:
		at_mission(n)
		var line = host.story.line
		for one in line.stops[n].steps:
			if one.id == step: break
			line.done_steps[line.stops[n].id + "/" + one.id] = true
		check(host.story.current_step().get("id") == step, "at " + step)
		said_[step] = bus.refusal()
		return said_[step]
	check(why.call(0, "ride_school") == "hud.bus.no_company", "Nam waits for his ride")
	for row in [[1, "chase_snitch"], [2, "escape_scooter"], [5, "lose_bql"], [6, "getaway_vf7"], [7, "deliver_village"], [11, "chase_vf9"], [15, "escort_van"]]:
		check(why.call(row[0], row[1]) in ["hud.bus.no_task", "hud.bus.no_chase"], "refused in " + row[1])
	check(why.call(3, "go_brighton") == "", "allowed in go_brighton")
	# A refusal is said, and nothing opens.
	host.missions.stars(1)
	at_stop(5)
	check(bus.refusal() == "hud.bus.no_chase", "not while guards are after one")
	bus.open()
	check(not bus.screen.visible and says("hud.bus.no_chase"), "and that is said")
	bus.ride_to(1)
	check(bus._between(host.position(), bus.stops[5].at) < 9.0, "nobody rides away from guards")
	host.heat.search.capture()
	host.heat._sync("")
	check(bus.refusal() == "", "free again")
	host.activities.dates.meeting = {"id": "my", "place": "haiau_cafe", "at": Vector3.ZERO}
	check(bus.refusal() == "hud.bus.no_company", "not on a date")
	host.activities.dates.meeting = {}
	host.activities.busy = true
	check(bus.refusal() == "hud.bus.no_task", "not at work")
	host.activities.busy = false
	check(why.call(8, "race_tu") == "", "to Tú by bus")
	wheels._s = {"id": "m8"}
	check(bus.refusal() == "hud.bus.no_task", "but not out of the race")
	wheels._s = {}


func saved() -> void:
	at_mission(3)
	at_stop(0)
	bus.ride_to(25)
	var save: Dictionary = game.keep.read("auto", {})
	check(not save.is_empty() and save.at.distance_to(game.walker.body) < 0.01, "saved at the other stop")
	var at: Vector3 = game.walker.body
	var scooter: Vector3 = ride.driver.pose.origin
	var hour: float = game.hour
	at_stop(3)
	game.restore(save)
	check(game.walker.body.distance_to(at) < 0.1 and ride.driver.pose.origin.distance_to(scooter) < 0.1, "both are there again")
	check(absf(game.hour - hour) < 0.02 and not bus.busy() and not host.blocked(), "at the same hour, and free")


func words() -> void:
	at_mission(3)
	at_stop(25)
	# The hint comes once in a game, on the way past a stop.
	game.walker.place(bus._beside(bus.stops[25], -30.0, bus.kerb(25) + 1.5))
	host.story.line.facts.erase(bus.SHOWN)
	host.hud.hush()
	host.hud.hush()
	for i in 20:
		bus._look = 0.0
		bus.tick(0.1)
	check(host.story.line.has_fact(bus.SHOWN) and host.hud.speaks().line.vars.metres == roundi(bus.gap) and bus.gap > 15.0, "the hint was said")
	host.hud.hush()
	for i in 20:
		bus._look = 0.0
		bus.tick(0.1)
	check(not host.hud.speaks(), "once")
	var heard := {}
	for lang in ["en", "vi"]:
		host.loc.language = lang
		bus.open()
		var screen = bus.screen
		var all: Array = screen.find_children("*", "Label", true, false).map(func(l): return l.text) + [screen.hop.text, screen.stay.text]
		for text: String in all: check(text != "" and not text.contains("{") and not text.contains("hud.") and not text.contains("stop."), "words in %s: %s" % [lang, text])
		heard[lang] = [screen._title.text, screen.hop.text, screen._here.text]
		host.loc.language = "vi" if lang == "en" else "en"
		check(screen._title.text == host.loc.t("hud.bus.title"), "the open list changes its language")
		host.loc.language = lang
		screen._since = 1.0
		screen._choose(-1)
		for key in ["no_chase", "no_task", "no_company", "scooter", "plate"]: check(not host.loc.t("hud.bus." + key).begins_with("hud."), key + " in " + lang)
	for i in 3: check(heard.en[i] != heard.vi[i], "two languages")
	host.loc.language = "en"


# Each step is reached by bus and then played by the robot until it is done.
func steps() -> void:
	by_bus = true
	rode.clear()
	for row in STEPS:
		jump(row[0])
		var key := ""
		for i in range(1, PATIENCE):
			if key and host.story.line.current_step_key() != key: break
			if not key and host.story.current_step().get("id") == row[1] and not host.blocked():
				key = host.story.line.current_step_key()
				_to = Vector3.INF
				# Far from it, wherever the one before ended.
				if ride.seated: ride.leave()
				var goal: Vector3 = host.goal_now()
				var from := 3
				for n in bus.stops.size(): if goal.is_finite() and bus._between(bus.stops[n].at, goal) > bus._between(bus.stops[from].at, goal): from = n
				game.walker.place(bus.stand(from))
				if row[1] == "race_tu": break
			turn(host.story.current_step().get("id", ""), i)
			if i % 60 == 0: await process_frame
			if i == PATIENCE - 1: check(false, "stuck in " + row[1])
		if row[1] == "race_tu":
			# The race is played elsewhere. Here Tú has to speak.
			host.heat.search.capture()
			host.heat._sync("")
			host.tick(0.1)
			check(goes_by_bus("race_tu", host.goal_now()), "to the line by bus")
			game.walker.place(host.missions.point("haiau_start"))
			for i in 6: host.tick(0.1)
			check(host.scenes.playing() and absf(game.hour - 23.8) < 0.1, "Tú speaks at the line, at his hour")
			while host.blocked(): turn("race_tu", 1)
		check(rode.keys().any(func(one): return one.begins_with(row[1])), "came by bus to " + row[1])
