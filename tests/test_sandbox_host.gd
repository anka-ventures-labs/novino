extends SceneTree
## Use an isolated user directory. Run once with -- --spar --court --finish
## and once with no flags. The latter uses a one-lane street and real vehicles.
const Main := preload("res://main.gd")
const Driving := preload("res://place/driving.gd")
const Arena := preload("res://place/arena.gd")
const Fleet := preload("res://addons/anka_world/streets/fleet.gd")
const Keep := preload("res://addons/anka_world/interface/keep.gd")
const Altered := preload("res://place/altered.gd")
const CAR := "res://assets/cars/veryfast_7"
const BIKE := "res://assets/bikes/veryfast_k"
const DT := 1.0 / 60
var failures := 0
var game
var host
var drive
var ride

class Watch extends Logger:
	var errors := 0
	func _log_error(_function: String, _file: String, _line: int, _code: String, _reason: String,
			_editor: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		errors += 1


var watch := Watch.new()


class Flat extends "res://addons/anka_world/streets/footing.gd":
	func kind(_x: float, _z: float) -> int: return FLUSH
	func gets_out(_from: Vector3, _radius: float, _step: float, _known: Dictionary) -> bool: return true


class Fixture extends "res://main.gd":
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)
		clock = Clock.new()
		camera = Camera3D.new()
		add_child(camera)
		town = Town.new()
		town.plan = {"map": {"credit": "Test"}}
		town.footing = Flat.new()
		add_child(town)
		walker.setup(town.footing)
		var net := Traffic.Network.new()
		net.setup({"side": "right", "lanes": [{"name": "Test", "points": [0, 0, 100, 0, 0, -100],
			"speed": 20.0, "width": 4.0, "clear": 4.0, "leave": true, "next": []}]})
		traffic.setup(net)
		traffic.unseen = func(_at): return false
		hud = Hud.new()
		add_child(hud)
		sandbox = Sandbox.new()
		sandbox.bind_keys(hud)
		hud.setup(self)
		keep = Keep.new("user://test-sandbox")
		parts.driving = Driving.new()
		add_child(parts.driving)
		var d = parts.driving
		d.main = self
		d.data = JSON.parse_string(FileAccess.get_file_as_string("res://data/driving.json"))
		ride = d.ride
		d.add_child(ride)
		var fleet := Fleet.new()
		add_child(fleet)
		fleet.setup(traffic, [{"folder": CAR}, {"folder": BIKE, "as": "motorcycle"}, {"folder": Driving.EVO, "as": "motorcycle"}])
		ride.setup(town, {"own": Driving.EVO, "traffic": traffic, "fleet": fleet, "with": {"probe": false}})
		d._dashboard()
		d._join()
		ride.set_down(Transform3D.IDENTITY)
		ride.enter()
		add_child(sandbox)
		sandbox.setup(self)
		sandbox.title(false)

	func light() -> void: pass
	func fill(_eye: Vector3) -> void: pass
	func seen_from(_dt: float, _eye: Camera3D) -> void: pass


func _initialize() -> void:
	OS.add_logger(watch)
	run.call_deferred()


func check(ok: bool, why: String) -> void:
	if ok: return
	failures += 1
	push_error(why)


func key(code: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func bound(keys) -> bool:
	for row in [["foot", KEY_F, "ride"], ["car", KEY_F, "leave"], ["car", KEY_B, "lamps"],
			["foot", KEY_B, "arena"], ["scene", KEY_ESCAPE, "skip"], ["foot", KEY_ESCAPE, "menu"],
			["foot", KEY_E, "use"], ["car", KEY_E, "right"], ["foot", KEY_J, "artifacts"],
			["scene", KEY_F8, "lang"], ["fight", KEY_C, "counter"], ["fight", KEY_SPACE, "dodge"],
			["car", KEY_C, "view"], ["car", KEY_SPACE, "brake"]]:
		if keys.pressed(key(row[1]), row[0]) != row[2]: return false
	return keys.clashes().is_empty()


func run() -> void:
	create_timer(30.0).timeout.connect(func(): push_error("Sandbox timeout"); quit(1))
	for flag in Arena.FLAGS:
		check(Main.practice(["--spar", flag]) == Arena.FLAGS[flag], flag)
	check(Main.practice(["--spar"]) == "sapphire4" and not Main.practice(["--court"]), "arena opt-in")
	check(not Main.practice(["--capture", "here", "--spar"]), "capture takes priority")
	var args := OS.get_cmdline_user_args()
	if args.has("--spar"):
		game = Main.new()
		root.add_child(game)
		var arena = game.get_child(0)
		check(arena is Arena and arena.room == Arena.wanted(args) and arena.host != null, "arena boot")
		check(arena.full_bar == args.has("--finish") and game.town == null and not game.keep, "no town or save")
	else:
		game = Fixture.new()
		root.add_child(game)
		host = game.sandbox
		drive = game.parts.driving
		ride = game.ride
		await process_frame
		if args.has("--expected"):
			await expected()
			game.free()
			await process_frame
			OS.remove_logger(watch)
			failures += watch.errors
			if not failures: print("EXPECTED OK")
			quit(int(failures > 0))
			return
		check(host.menu.visible and not host.started and game.hud.trip.visible == false, "title")
		check(bound(game.hud.keys), "bindings")
		for id in ["lang", "ride", "arena", "skip"]:
			var broken = Main.Hud.Keys.new(game.hud.keys.rows)
			for row in broken.rows:
				if row.id == id: row["keys"] = [KEY_F12]
			check(not bound(broken), "undetected broken key " + id)
		campaign()
		await process_frame
		check(game.hud.gauge.position.y > host.hud.tongues.en.get_global_rect().end.y, "gauge below HUD")
		vehicles()
		pursuit()
		interruptions()
		photos()
		challenges()
		lessons()
		knocks()
		await giving_up()
		host.title(true)
		host.menu.launch_arena.emit("sapphire4")
		check(host.arena.room == "sapphire4" and host.blocked() and not host.menu.visible, "embedded practice")
		root.push_input(key(KEY_ESCAPE))
		check(host.arena.state == "" and host.menu.visible, "arena Esc")
		host.menu.continue_game.emit()
		check(not host.blocked() and game.camera.current and host.hud.visible, "return to town")
	game.free()
	await process_frame
	OS.remove_logger(watch)
	failures += watch.errors
	if not failures: print("SANDBOX HOST OK")
	quit(int(failures > 0))


func campaign() -> void:
	host.loc.language = "en"
	host.menu.start_new_game.emit({"player_name": "Minh Đức", "outfit": "haiau", "hair": "quiff"})
	var story = host.story
	check(host.started and not host.menu.visible and story.hair == "quiff" and story.outfit == "haiau", "new game")
	check(story.loc == host.loc and story.loc.player_name == "Minh Đức", "shared name")
	check(story.trip.format_money(500000) == "500.000 ₫", "grouped VND")
	host.present(DT)
	check(host.scenes.playing() and host.scenes._shots.size() == 2, "opening before the ride")
	for i in 400:
		host.present(0.1)
		if "Minh Đức" in host.cinema.words: break
	var english: String = host.cinema.words
	check("Minh Đức" in english, "cinema resolves player")
	root.push_input(key(KEY_F8))
	check(host.loc.language == "vi" and host.cinema.words != english and "Minh Đức" in host.cinema.words, "live F8")
	root.push_input(key(KEY_ESCAPE))
	check(host.cinema.asks(), "first Esc")
	root.push_input(key(KEY_ESCAPE))
	host.cinema.skip()
	check(story.current_step().id == "ride_school" and not host.cinema.playing(), "single finish")
	game.think(DT)
	check(drive.rider.visible and drive.passenger.visible and drive.with_nam(), "astride and pillion")
	game.hud.show_now(DT)
	host.layout()
	ride.set_down(Transform3D(Basis(), host._frame("vinschool_gate").origin))
	host.tick(DT)
	host.present(DT)
	host.cinema.skip()
	game.act("artifacts")
	check(host.artifact.showing() == "probation_notice" and story.inspected.has("probation_notice"), "read probation")
	root.push_input(key(KEY_F8))
	check(host.loc.language == "en" and host.artifact.loc == host.loc, "reader F8")
	host.artifact.close()
	host.tick(DT)
	host.present(DT)
	for i in 120: if host._orbit: host.present(0.1)
	host.present(DT)
	check(host.card.showing() == "mission" and story.trip.cash == 1000000, "one allowance")
	host.card.dismiss()
	host.present(DT)
	host.cinema.skip()
	check(story.current_step().id == "check_cam" and story.line.current_stop().id == "m1_first_bell", "M00 to M01")
	host.tick(DT)
	check(host.card.showing() == "act" and host.card._cards[0].note == story.acts[0].line, "the first act opens")
	host.card.dismiss()
	host.tick(DT)
	check(not host.card.showing(), "and only once")
	host.converse([{"who": "nam", "en": "One {price}", "vi": "Một {price}"}], "", {}, {"price": 5000})
	for i in 9: host.present(0.1)
	check(host.cinema.words == "One 5,000" and host.blocked(), "a talk with a price")
	host.cinema.skip()
	check(not host.blocked(), "after the talk")
	# A hand save can have a side reward waiting before the objective.
	var before: Dictionary = game.snapshot()
	story.acquired = {"group_chat_leak": true, "gate_cam_slip": true}
	game.act("artifacts")
	check(host.artifact.showing() == "gate_cam_slip" and not story.inspected.has("group_chat_leak"), "J opens the item on the prompt")
	host.artifact.close()
	game.restore(before)


func vehicles() -> void:
	ride.set_down(Transform3D.IDENTITY)
	game.act("leave")
	var parked := {"id": "parked scooter 77", "model": 1, "at": Transform3D(Basis(), Vector3(0, 0, 10)), "empty": true, "awake": false}
	ride.fleet.standing.append(parked)
	game.walker.place(Vector3(0.8, 0, 10))
	game.act("ride")
	check(ride.folder == BIKE and ride.seated and ride.fleet.claimed.has(parked.id), "standing scooter")
	check(host.heat.level() == 0, "no witness")
	ride.unseat(Vector3(4, 0, 0))
	game.think(DT)
	check(host.falling() and host._body.bears.reaction == "fall", "nonlethal handoff")
	host.tick(7.1)
	check(not host.falling() and not ride.seated, "recover to foot")
	var kinds := Fleet.kinds(ride.models)
	var donor: Dictionary = game.traffic.add_loose(kinds[0], Transform3D(Basis(), Vector3(0, 0, 22)))
	game.walker.place(Vector3(1.45, 0, 22))
	donor.v = 2.0
	check(not drive.borrow(game.walker.body) and not donor.has("gone"), "refuse moving donor")
	donor.v = 0.2
	game.act("ride")
	check(ride.folder == CAR and ride.seated and donor.has("gone") and host.heat.level() == 2, "witnessed car")
	check(host.hud._lines.any(func(row): return row.line.en.begins_with("Get out of my Very 7!")), "the owner shouts")
	if ride.folder != CAR: return
	var wrecks = drive.wrecks
	check(wrecks.living and wrecks.blunt_stall_joules == 450, "living wrecks")
	game.act("leave")
	game.think(DT)
	for i in 3: check(drive.strike(game.walker.body), "hit %d" % i)
	game.think(DT)
	check(wrecks.all.own.stalled and not wrecks.all.own.mortal and wrecks.cooling.own.failed == "blunt", "450 J stall")
	check(wrecks.steam.has("own"), "steam")
	if wrecks.steam.has("own"):
		var puff = wrecks.steam.own
		check(puff.emitting and not puff.mesh.material.emission_enabled and not puff.one_shot and puff.get_child_count() == 0, "no fire or explosion")
		for color in puff.color_ramp.colors: check(color.r == 1 and color.g == 1 and color.b == 1, "white")
	var wanted: Dictionary = host.heat.search.state()
	var saved: bool = game.keep.write("roundtrip", game.snapshot())
	check(saved, "Keep write")
	wrecks.heal("own")
	host.heat.search.capture()
	game.restore(game.keep.read("roundtrip"))
	check(host.heat.search.state() == wanted and wrecks.all.own.stalled and ride.folder == CAR, "Ride then Wrecks and pursuit")
	# tests/before_altered.save is the same round trip, written by the game of a475f52, when the vehicles still had the names of the engine.
	var file := FileAccess.open(game.keep.file("old"), FileAccess.WRITE)
	file.store_buffer(FileAccess.get_file_as_bytes("res://tests/before_altered.save"))
	file.close()
	var old: Dictionary = game.keep.read("old")
	check(old.ride.folder == "res://assets/cars/vinfast_vf7" and "vinfast_" in var_to_str(old), "a save with the old names")
	wrecks.heal("own")
	game.restore(old)
	check(ride.folder == CAR and wrecks.all.own.stalled, "the car of an old save")
	check(not "vinfast_" in var_to_str(game.snapshot()) and not "vinfast_" in var_to_str(Altered.all(old)), "no old name is saved again")
	check("veryfast_k" in var_to_str(game.snapshot()) and "veryfast_e200" in var_to_str(game.snapshot()), "the scooters that were left standing")


func pursuit() -> void:
	var heat = host.heat
	var used := [false]
	var before: float = heat.search.state().left
	game.walker.place(Vector3(-1285, 0, 696))
	host.tick(1.0)
	check(not heat.allows_buggy(host.story.position) and heat.zone_at(host.story.position).alley_width_m == 2, "2 m blind alley")
	check(is_equal_approx(before - heat.search.state().left, 6.0), "village cooling")
	game.walker.place(Vector3(-471, 0, 32))
	host.spots.offer("m.retry", Vector3.ZERO, 2.0, "hud.prompt.retry", func(): used[0] = true)
	var cash: int = host.story.trip.cash
	host.bust()
	check(host.scenes.playing(), "the desk before the fine")
	host.cinema.skip()
	check(host.card.showing() == "busted" and heat.level() == 0 and host.story.trip.cash == cash - 100000, "BQL fine")
	host.card.dismiss()
	game.walker.place(Vector3(-1077, 0, 93.1))
	host.offence("jack_scooter", game.walker.body, true)
	host.tick(DT)
	host.bust()
	host.cinema.skip()
	check(host.card.showing() == "busted" and host.card._left == 15 and host.story.trip.cash == cash - 100000, "school detention")
	host.card.dismiss()
	check(host.spots.use(Vector3.ZERO) and used[0], "detention keeps the step's waiting prompt")


func interruptions() -> void:
	var save: Dictionary = game.snapshot()
	host.offence("jack_scooter", host.position(), true)
	host.bust()
	check(host.scenes.playing(), "detention started")
	game.restore(save)
	check(game.hour == save.hour and not host.blocked() and game.camera.current, "restore the saved hour and camera")
	host.converse(host.story.dialogue("my.hire"))
	host.cinema.skip()
	check(not host.card.visible, "cancelled detention cannot fine the next talk")


func photos() -> void:
	for variant in ["solo", "linh", "my", "chi", "trang", "multi_jealous"]:
		for id in ["linh", "my", "chi", "trang"]:
			host.story.counters["regard." + id] = 3 if variant == id or variant == "multi_jealous" else 0
		check(host.scenes.play({"id": "epilogue"}), "photo " + variant)
		for i in 8: host.present(0.1)
		for lang in ["en", "vi"]:
			host.loc.language = lang
			var pair: Dictionary = host.story.scenes.epilogue_photo_variants[variant]
			check(host.cinema.words == host.loc.pick(pair) and not host.hud.spoken_name.visible, "verbatim " + variant + " " + lang)
		host.scenes.skip()


## What the lessons leave behind, where it is felt.
func lessons() -> void:
	var line = host.story.line
	for id in ["pe", "civic", "physics"]: line.facts.erase("class.%s.1" % id)
	var how := {"ground": [game.walker.body.x, game.walker.body.z, 6.0], "who": "varsity_jock", "waves": [2]}
	ride.set_down(Transform3D(Basis(), Vector3(0, 0, 40)))
	ride.enter()
	drive.after_motion(DT)
	var felt := []
	for learned in [false, true]:
		if learned: for id in ["pe", "civic", "physics"]: line.set_fact("class.%s.1" % id)
		drive.after_motion(DT)
		drive.after_motion(DT)
		check(host.street.fight(how), "a fight")
		var street = host.street
		street.host.fight.combo.flow += 2
		street._count_flow()
		street.host.fight.combo.flow += 2
		street._count_flow()
		host.heat.search.alert(1, 30.0, "", 0)
		felt.append({"wind": street.host.player.full, "flow": street.host.fight.combo.flow, "bat": street.host.impact, "grip": ride.driver.drive.car.authority, "stop": ride.driver.drive.car.brake,
			"patience": host._patience()})
		host.heat.search.capture()
		street._end(false)
	print("Lessons ", felt)
	check(is_equal_approx(felt[1].wind, felt[0].wind * 1.25) and felt[0].flow == 4 and felt[1].flow == 6, "PE")
	check(is_equal_approx(felt[1].bat, 1.3) and is_equal_approx(felt[1].grip, felt[0].grip * 1.12) and is_equal_approx(felt[1].stop, felt[0].stop * 1.12), "Physics, once per vehicle")
	check(felt[1].patience > felt[0].patience, "Civic Ed")
	# A warning can be talked over, a chase cannot.
	game.walker.place(ride.leave())
	host.guards._add("", host.position() + Vector3.FORWARD * 3.0)
	var row: Dictionary = host.guards.people.back()
	host.heat.search.alert(1, 30.0, "", 0)
	row.chase = 1.0
	host._warning(3.0)
	check(host.spots.near(host.position()).get("id") == "talk.bql", "a guard who listens")
	host.spots.use(host.position())
	check(host.heat.level() == 0 and not host.spots.rows.has("talk.bql"), "talked over")
	host.heat.search.alert(2, 30.0, "", 0)
	host._warning(3.0)
	check(not host.spots.rows.has("talk.bql"), "too late for talking")
	host.heat.search.capture()
	host.guards.clear()


## One knock is one offence, however long it lasts, and whoever is hit gets up again.
func knocks() -> void:
	var life := preload("res://place/life.gd").new()
	game.add_child(life)
	life.main = game
	for child in [life.crowd, life.visitors, life.fleet]: life.add_child(child)
	game.parts.life = life
	life.crowd.people = [{"person": host._wardrobe.cast.adult_resident.crowd}]
	var start := Transform3D(Basis(), Vector3(0, 0, 60))
	life.strollers.people.assign([{"id": 5, "who": 0, "body": Vector3(0, 0, 50), "yaw": 0.0, "phase": 0.0}])
	ride.set_down(start)
	ride.enter()
	for i in 240:
		ride.driver.drive.speed = 8.0
		ride.step(DT, Vector2.ZERO)
		host.knocks.tick(DT)
	# Every report adds a star.
	check(host.heat.level() == 1, "one walker, one report: %d" % host.heat.level())
	if host.knocks.down: check(host.knocks.down[0].body.state != host.knocks.down[0].body.STANDS or host.knocks.down[0].up, "knocked over")
	ride.driver.drive.speed = 0.0
	for i in 600: host.knocks.tick(DT)
	check(host.knocks.down.is_empty() and life.strollers.people.size() == 1, "up again and walking")
	life.strollers.people.clear()
	host.heat.search.capture()
	# A guards' buggy in the way. It is solid: whoever drives into it stands there and pushes.
	var buggy = host.guards._park(Transform3D(Basis(), Vector3(0, 0, 40)))
	buggy.crew = true
	ride.set_down(start)
	var rams := {}
	for i in 120:
		host.now_s += DT
		if is_finite(buggy.rammed): rams[buggy.rammed] = true
		if i < 90: ride.driver.drive.speed = maxf(ride.driver.speed(), 9.0 if i < 60 else 1.0)
		ride.step(DT, Vector2(0, 1))
	check(rams.size() == 1 and host.heat.level() == 3, "one ram, one report: %d" % rams.size())
	check(ride.car.position.z > 41.0, "the buggy is solid: %.1f" % ride.car.position.z)
	check(game.town.footing.blocks.has(buggy.name), "a block for the buggy")
	var block = buggy.name
	host.guards.clear()
	check(not game.town.footing.blocks.has(block), "nothing left on the road")
	host.heat.search.capture()
	ride.driver.drive.speed = 0.0
	game.walker.place(ride.leave())
	game.parts.erase("life")
	life.free()


## Whoever gives a mission's fight up sees the rivals stand there, and not an empty yard.
func giving_up() -> void:
	var missions = host.missions
	var jock := Node3D.new()
	missions.add_child(jock)
	missions.people = {"jock0": jock}
	jock.hide()
	var how := {"ground": [game.walker.body.x, game.walker.body.z, 6.0], "who": "varsity_jock", "waves": [1]}
	missions.fight(missions._run, how)
	check(host.street.state == "fight" and not jock.visible, "the fight has them")
	host.street._end(false)
	missions.ticked.emit()
	check(jock.visible, "there again before any key")
	host.spots.use(host.position())
	missions.ticked.emit()
	check(host.street.state == "fight" and not jock.visible, "and in the fight again")
	host.street._end(true)
	missions.ticked.emit()
	await process_frame
	missions.people = {}
	jock.free()


## Whoever the story has next waits before the fight begins, in the very words in which the fight asks for them.
func expected() -> void:
	var line = host.story.line
	host.street.every = 0.0
	game.walker.place(Vector3(0, 0, -60))
	var steps := {}
	for stop in line.stops: for step in stop.steps: steps[step.id] = stop.id
	var was: Dictionary = line.done_steps.duplicate(true)
	var stops: Dictionary = line.done_stops.duplicate(true)
	for id: String in host.missions.FIGHTS:
		check(steps.has(id), "a step of the story called " + id)
		var how: Dictionary = host.missions.FIGHTS[id]
		line.done_stops.clear()
		for stop in line.stops:
			if stop.id == steps[id]: break
			line.done_stops[stop.id] = true
		for step in line.stop_by_id(steps[id]).steps:
			if step.id == id: break
			if host.missions.FIGHTS.has(step.id): line.done_steps[steps[id] + "/" + step.id] = true
		check(host.missions.next_fight() == how, "%s is what the story has next, not %s" % [id, host.missions.next_fight()])
		var street = host.street
		street._looks = 0
		var all: int = how.waves[0].size() if how.waves[0] is Array else how.waves[0]
		for i in 1500:
			await process_frame
			if street.soon and street._looks > 1 and street.soon.has_ready(street._wanted.slice(0, all + 1)) and how.get("helpers", []).all(func(one): return street._friends.has(one)): break
		check(street.fight(how.merged({"ground": [game.walker.body.x, game.walker.body.z, 6.0]})), id + " begins")
		check(street.host.late == 0, "%s: %d were not ready when it began" % [id, street.host.late])
		# The town is drawn from there in the very next moment, and would let go of whatever is far from it.
		check(street.camera.global_position.distance_to(street.stands()) < 7.0, "%s: the camera is %.0f m from the player in the first picture" % [id, street.camera.global_position.distance_to(street.stands())])
		street._end(false)
	line.done_steps = was
	line.done_stops = stops


func challenges() -> void:
	game.walker.place(Vector3(0, 0, -30))
	game.yaw = 0
	var there: Vector3 = host.position() + Vector3.FORWARD * 1.8
	host.guards._add("", there)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click)
	check(not host.street.state, "no free challenge before the sandbox opens")
	host.story.line.set_fact("sandbox.open")
	root.push_input(click)
	check(host.street.state == "fight" and host.guards._away.size() == 1 and host.heat.level() == 2, "challenge a guard")
	if not host.street.state: return
	host.street._won()
	check(not host.guards._away and host.guards.people[0].rest > 0 and host.heat._guards_down == 1, "return beaten guard")
	host.guards.clear()
	var life := preload("res://place/life.gd").new()
	game.add_child(life)
	life.main = game
	for child in [life.crowd, life.visitors, life.fleet]: life.add_child(child)
	game.parts.life = life
	for role in ["student", "haiau_rider", "adult_resident"]:
		host.heat.search.capture()
		life.crowd.people = [{"person": host._wardrobe.cast[role].crowd}]
		life.strollers.people.assign([{"who": 0, "body": there}])
		root.push_input(click)
		check(host.street.state == "fight" and host.street.host.rivals[0].role == role, "challenge " + role)
		if not host.street.state: break
		check(host.heat.level() == (2 if role == "adult_resident" else 0), "unseen offence " + role)
		var kind: String = {"student": "student_react", "adult_resident": "adult_resident_react"}.get(role, "rival_taunt")
		check(host.street._barks.size() == 1 and host._guard_lines.combat_barks[kind].any(func(row): return row.en == host.street._barks[0].en), "answer of " + role)
		while host.hud._lines.size() < host.hud.QUEUE: host.hud.bark(host.shout("combat_barks", "rival_knockout", role))
		host.street._bark = 0.0
		host.street._physics_process(DT)
		check(host.street._barks.size() == 1, "a line of the fight waits for the shouts before it")
		host.street._end(false)
		check(not life._set, "return passer-by")
	game.parts.erase("life")
	life.free()
