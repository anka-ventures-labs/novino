extends SceneTree
## See docs/PLAYTHROUGH.md. Headless drops drawing, but keeps think()
## on every physics tick. A picture replay uses the ordinary game instead.
class Quiet extends "res://main.gd":
	func light() -> void: pass
	func fill(eye: Vector3) -> void:
		if parts.has("life"): parts.life.fill(eye)
	func seen_from(_dt: float, _eye: Camera3D) -> void: pass

# Draw-only slot reader. Mount the list before touching the title. Each
# F9 reads the next unchanged F5 file. The timed run uses the normal Keep.
class Album extends "res://addons/anka_world/interface/keep.gd":
	var files := []

	func file(slot: String) -> String:
		if slot == "hand" and files: return files.front()
		return super(slot)

	func read(slot: String, like := {}) -> Dictionary:
		var data := super(slot, like)
		if slot == "hand" and files: files.pop_front()
		return data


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
var reversing := 0
var backed_at := Vector3.INF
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
var catching := -1
var bound := Vector3.INF
var reacting := 0
var punch := 0
var circling := 0
var swinging := 0
var strike_from := Vector3.INF
var path := []
var target := Vector3.INF
var last := Vector3.INF
var still := 0
var destination := Vector3.INF
var screen := args.has("--screen")
var travel := 0
var road_returns := 0
var foot_returns := 0
var active := 0
var exposed := 0
var fighting_frames := 0
var picture := ""
var queue := []
var fight_picture := false
var following := ""
var close_copy := false
var cut := 0
var began := false
var recorded := false
var wait_car := 0
var lane_speed := INF
var passing := 0.0
var lane_shift := 0.0
var avoid_until := 0
var last_goal := Vector3.INF
var trail := PackedVector3Array()
var last_mark := Vector3.INF
var pace := 0.0
var gate_count := 0
var delivering := false
var auto_start := Vector3.INF
var auto_wait := 0
var manual := false
var checkpoint := ""
var archive := ""
var before := {}
# Pick an input window in each mission, then a tick in that window.
const BREAKS := ["ride_school", "chase_snitch", "meet_my", "go_brighton", "meet_court",
	"swap_four", "smash_scooters", "grab_rig", "race_tu", "return_card", "swap_usb",
	"chase_vf9", "wreck_vf9", "raid_saobien", "clear_bridge", "escort_van", "confront_khanh"]


func _initialize() -> void: run.call_deferred()


func option(name: String, otherwise := "") -> String:
	return args[args.find(name) + 1] if args.has(name) else otherwise


func run() -> void:
	ending = option("--ending", "broadcast")
	rng.seed = 814
	archive = "res://out/" + option("--slot", "one").validate_filename() + "-"
	if args.has("--break"):
		var dice := RandomNumberGenerator.new()
		dice.seed = 20270101 + int(option("--break"))
		cut = dice.randi_range(240, 1000)
		checkpoint = BREAKS[int(option("--break"))]
		# Quit where the school and the new walk-in lobby can exercise restore.
		if checkpoint == "chase_snitch": cut = 1
		# Trang is now a short walk from the crew, all within the same arc.
		if checkpoint == "return_card": cut = 180
		if checkpoint == "swap_usb": cut = 0
		if checkpoint in ["smash_scooters", "grab_rig", "wreck_vf9"]: cut = dice.randi_range(1, 2)
		print("CUT ", checkpoint, " ", cut)
	view.size = Vector2i(1280, 720)
	view.handle_input_locally = true
	root.add_child(view)
	game = Quiet.new() if DisplayServer.get_name() == "headless" else load("res://main.gd").new()
	var replay := option("--picture", option("--from-save"))
	if replay:
		if args.has("--picture"): view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var source := archive + replay.validate_filename()
		if not args.has("--resume") and DirAccess.copy_absolute(source, archive + "replay-" + replay.validate_filename() + ".auto") != OK:
			push_error("Missing " + source)
			quit(1)
			return
	game.saves = archive + "replay-" + replay.validate_filename() if replay else "user://test-through-" + option("--slot", "one").validate_filename()
	view.add_child(game)
	if args.has("--picture"):
		picture = option("--at")
		following = option("--after-fight")
		fight_picture = args.has("--fight")
		if args.has("--also"):
			var album := Album.new(game.saves)
			for entry in option("--also").split(","):
				var file := archive + entry.validate_filename()
				if not FileAccess.file_exists(file):
					push_error("Missing " + file)
					quit(1)
					return
				album.files.append(file)
				queue.append(entry.get_slice("-", 1))
			game.keep = album
	host = game.sandbox
	ride = game.ride
	await wait(30)
	if args.has("--resume"):
		before = game.keep.read("auto")
		if before.is_empty() or progress_of(before) != progress_of(game.snapshot()):
			fail("restored progress differs from Quit")
			return
		print("RESTORED ", host.story.line.current_step_key(), " ", hash(progress_of(before)), " at ", host.position())
		if args.has("--after"):
			var mark: String = BREAKS[int(option("--after"))]
			if mark == "chase_snitch" and host.position().distance_to(host.missions.point("vinschool_yard")) > 12:
				fail("Continue outside the PE yard")
				return
			if mark == "swap_usb" and not game.parts.lobby.within(host.position()):
				fail("Continue outside the lobby")
				return
	if args.has("--continue") or replay or args.has("--resume"):
		await click(host.menu.buttons.continue)
	else:
		await click(host.menu.buttons.new)
		await click(host.menu.buttons.start)
	if host.menu.visible or not host.started:
		fail("title")
		return
	if args.has("--rain") and replay:
		tap(KEY_Y)
		await wait(6)
		var point: Vector2 = game.hud.dial._rain.get_global_rect().get_center()
		mouse(point, true)
		await wait(3)
		mouse(point, false)
		tap(KEY_Y)
		await wait(6)
		if game.rain < 0.4:
			fail("rain control")
			return
		print("RAIN ", game.rain)
	if args.has("--load"):
		tap(KEY_F9)
		while game.load_curtain and game.load_curtain.busy: await wait(1)
		await wait(3)
	var line = host.story.line
	if args.has("--free-ride"):
		await free_ride()
		return
	if args.has("--after") and line.current_step_key().get_slice("/", 1) != BREAKS[int(option("--after"))]:
		fail("unexpected Continue at " + line.current_step_key())
		return
	if args.has("--expect") and line.current_step_key().get_slice("/", 1) != option("--expect"):
		fail("expected " + option("--expect") + ", got " + line.current_step_key())
		return
	while true:
		var now: String = line.current_step_key() if line.current_stop() else "free"
		if now != step:
			if checkpoint and step.ends_with("/" + checkpoint):
				fail("passed the planned interruption at " + checkpoint)
				return
			if step.ends_with("/clear_bridge") and not line.has_fact("tu_decoy" if args.has("--decoy") else "hung_tea"):
				fail("wrong bridge route")
				return
			if screen and not picture and step.ends_with("/race_tu") and gate_count != 9:
				fail("missed a race marker")
				return
			if step.ends_with("/chase_vf9"):
				var chase: Dictionary = host.wheels.state()
				print("CORNER ", chase)
				if chase and (chase.metres < chase.lap or (chase.close < 45 and chase.rams < 3)):
					fail("cornered before the circuit")
					return
			if step: summary("STEP")
			active = 0
			close_copy = false
			road_returns = 0
			foot_returns = 0
			travel = 0
			recorded = false
			began = false
			last_goal = Vector3.INF
			goal = Vector3.INF
			trail.clear()
			last_mark = Vector3.INF
			pace = 0.0
			gate_count = 0
			delivering = false
			manual = false
			auto_wait = 0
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
			trail.clear()
			last_mark = Vector3.INF
			pace = 0.0
			road = null
			parked = false
			rescues = 0
			slow = 0
			path.clear()
		lost = failed
		if (args.has("--record") or checkpoint or args.has("--picture")) and not host.blocked() and not host.falling() and not host.street.gathers():
			active += 1
			if not began and step != "free" and host.missions._key == step:
				began = true
				print("OBJECTIVE ", step, " ", host.hud.mission_step.text, " ", game.hud.marks.marks, " ", host.hud._prompts)
				if game.parts.has("life"):
					var life = game.parts.life
					print("TOWN ", life.around.mine.size(), " parked ", life.fleet.standing.size(), " walkers ", life.strollers.people.size(), " rain ", game.rain)
			if args.has("--record") and step != "free":
				if not recorded:
					recorded = FileAccess.file_exists(archive + step.replace("/", "-")) or remember(step)
				elif not close_copy and active > 4 and close_view():
					close_copy = remember(step + "-near")
				elif not close_copy and active > 4 and goal.is_finite() and host.position().distance_to(goal) < 22 and step.get_slice("/", 1) in ["meet_court", "brawl_crew", "brawl_vinuni", "brawl_fountain", "raid_saobien", "sand_brawl", "confront_khanh"]:
					close_copy = remember(step + "-near")
		# F9 is a normal gameplay key. Finish the current fight and its
		# dialogue before asking to load the next entry in an album.
		if queue and not picture and not host.blocked() and not host.street.gathers() and not host.falling():
			picture = queue.pop_front()
			if args.has("--objectives"): fight_picture = picture == "spar_tam"
			fighting_frames = 0
			keys([])
			tap(KEY_F9)
			while game.load_curtain and game.load_curtain.busy: await wait(1)
			await wait(3)
			if not line.current_step_key().ends_with("/" + picture):
				fail("picture load " + picture)
				return
			continue
		if picture and step.ends_with("/" + picture):
			var fighting: bool = host.street.state == "fight"
			var visible: bool = not host.blocked() and host.hud.mission_step.is_visible_in_tree() and host.hud._step and host.hud._step.id == picture
			if fighting: fighting_frames += 1
			if fighting or (visible and not fight_picture):
				exposed += 1
				if (fighting_frames if fight_picture else exposed) >= 180:
					keys([])
					await RenderingServer.frame_post_draw
					var photo := view.get_texture().get_image()
					var name := step.replace("/", "-") + ("-fight" if fight_picture else "") + ".png"
					if photo.get_size() != view.size or photo.save_png(OS.get_environment("OUT").path_join(name)) != OK:
						fail("picture " + name)
						return
					print("PHOTO ", name, " ", fighting_frames if fight_picture else exposed, " ", host.street.state)
					exposed = 0
					if queue:
						picture = ""
						await wait(1)
						continue
					if fight_picture and following:
						picture = following
						following = ""
						fight_picture = false
						fighting_frames = 0
						await wait(1)
						continue
					if not fight_picture and (following or (args.has("--then-fight") and not args.has("--after-fight"))):
						fight_picture = true
						await wait(1)
						continue
					quit()
					return
				if not fighting:
					keys([])
					await wait(1)
					continue
		if host.street.state:
			fight()
		elif host.blocked():
			keys([])
			if host.bus.screen.visible and frames % 30 == 0: tap(KEY_ENTER)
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
		elif host.bus.riding: keys([])
		elif stopping():
			keys([])
			if args.has("--mark"):
				tap(KEY_F5)
				await wait(3)
			tap(KEY_ESCAPE)
			await wait(15)
			if not host.menu.visible:
				fail("pause before Quit")
				return
			print("QUITTING ", step, " ", hash(progress_of(game.snapshot())))
			summary("PART")
			print("SAVE ", step, " ", frames, " partial ", frames - start, " tries ", tries)
			await click(host.menu.buttons.quit)
			fail("quit")
			return
		else: play(step.get_slice("/", 1))
		await wait(1)


# Take additional hand saves only for later picture review. These observations
# never contribute destinations, decisions or inputs to the driver.
# Start at Continue after the bus epilogue. Use the usual keys to call
# the vehicle, drive to Brighton, park, and walk in and back out.
func free_ride() -> void:
	if not host.story.line.has_fact("freeroam.forever") or host.story.line.current_stop():
		fail("the story is still running")
		return
	step = "free/ride"
	var gate: Vector3 = host.missions.point("brighton_gate")
	var start: Vector3 = host.position()
	print("FREE RIDE ", start, " to ", gate)
	while not ride.seated and frames < 900:
		own()
		await wait(1)
	if not ride.seated:
		fail("no vehicle")
		return
	while not parked and frames < 42000:
		drive(gate)
		await wait(1)
	while ride.seated and frames < 43000:
		leave()
		await wait(1)
	if ride.seated or host.position().distance_to(gate) > 35 or host.position().distance_to(start) < 100:
		fail("the ride did not reach Brighton")
		return
	for at in [host.scenes.frame("brighton_gate").origin, gate]:
		while host.position().distance_to(at) > 1.2 and frames < 48000:
			walk(at)
			await wait(1)
		if host.position().distance_to(at) > 1.2:
			fail("cannot walk through Brighton gate")
			return
		print("AT ", host.position())
	keys([])
	print("FREE RIDE OK ", frames, " frames, ", rescues, " rescues")
	quit()


func close_view() -> bool:
	var gap: float = host.position().distance_to(goal)
	match step.get_slice("/", 1):
		"scrap_ringers": return host.spots.rows.has("m.bag") and gap < 5
		"lose_bql": return active == 30
		"grab_rig": return gap < 6 and not ride.seated
		"deliver_village": return host.wheels.driving("m.van") and absf(ride.driver.speed()) > 3
		"swap_usb": return gap < 6 and not host.story.counters.has("m10.lobby")
		"chase_vf9": return host.wheels.state().get("phase") == "flee" and gap < 25 and ride.driver.speed() > 4
		"take_bands": return host.story.line.has_fact("m13.entered")
		"clear_bridge": return host.spots.rows.has("m.crackers") and host.position().distance_to(host.spots.rows["m.crackers"].at) < 7
		"distract_brick", "meet_court", "getaway_vf7": return gap < 12
	return false


func summary(kind: String) -> void:
	print(kind, " ", step, " ", frames - start, " ", tries, " travel ", travel, " road ", road_returns, " foot ", foot_returns)


func progress_of(save: Dictionary) -> Array:
	var s: Dictionary = save.novino.story
	return [s.line, s.counters, s.trip.cash, s.conduct, s.acquired, s.inspected, s.learned, s.talks, save.novino.van, save.ride.identity, save.novino.get("snitch", {}), save.novino.get("loan", {}), save.novino.get("chase", {})]


# Copy only the game's own F5 output. The draw pass reads a separate slot.
func remember(name: String) -> bool:
	tap(KEY_F5)
	if game.keep.trouble:
		fail(game.keep.trouble)
		return false
	var file: String = game.keep.file("hand")
	if not FileAccess.file_exists(file): return false
	var copy := archive + name.replace("/", "-")
	if DirAccess.copy_absolute(file, copy) != OK:
		fail("copying " + name)
		return false
	print("COPY ", copy)
	return true


func stopping() -> bool:
	if checkpoint and step.ends_with("/" + checkpoint) and active > 0 and not host.falling() and not host.street.gathers():
		if checkpoint == "swap_usb": return game.parts.lobby.within(host.position()) and host.story.counters.has("m10.lobby")
		var count: String = {"smash_scooters": "m6.smashed", "grab_rig": "m7.speakers", "wreck_vf9": "m12.trunk"}.get(checkpoint, "")
		if count: return host.story.counters.get(count, 0) == cut
		return active >= cut
	var stop := option("--stop")
	if stop == "banners": return step.ends_with("/swap_four") and host.story.counters.get("m5.banners", 0) == 2
	return stop != "" and step.get_slice("/", 1) == stop


func report() -> void:
	if ride.seated and game.parts.has("life"):
		var at: Vector3 = host.position()
		var near := {}
		for key_ in game.town.footing.blocks:
			var block = game.town.footing.blocks[key_]
			if at.distance_to(block.at) < 12: near[key_] = block.at
		print("NEAR ", near, " auto ", ride.driver.driving_itself(), " ", game.hud.said)
	if host.street.state == "fight":
		var fighters = host.street.host
		print("RING ", host.street.wave, " ", fighters.now(), " player ", fighters.player.state, " rivals ", fighters.standing().map(func(who): return [who.role, who.state, who.global_position, who.body.state if who.body else -1]), " strikes ", fighters.history.size(), " cue ", host.hud.dodge.visible or host.hud.counter.visible)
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
	if code == KEY_R:
		if ride.seated: road_returns += 1
		else: foot_returns += 1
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
	if screen:
		from_hud()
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
	if by_bus(): return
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
	travel += 1
	keys([])
	if frames % 24: return
	var driving = game.parts.driving
	if driving.data.destinations[driving.destination].id != where: tap(KEY_T)
	elif not ride.driver.driving_itself(): tap(KEY_G)


func own() -> void:
	keys([])
	if frames % 18: return
	if screen:
		var offer: bool = host.hud.prompt_box.is_visible_in_tree() and host.hud._prompts.any(func(row): return row.key is String and row.key == "hud.prompt.ride")
		tap(KEY_F if offer else KEY_R)
	else: tap(KEY_F if ride.near(game.walker.body) else KEY_R)


# --bus: the VinBus for every trip over 600 m on which the game lets one ride and the stops help. To the stop on the own ride if it is some way off.
func by_bus() -> bool:
	if not args.has("--bus") or not goal.is_finite() or host.bus.stops.is_empty() or host.bus.refusal(): return false
	var at: Vector3 = host.position()
	var gap: float = ((at - goal) * FLAT).length()
	if bound.distance_to(goal) > 25: catching = -1
	# Whoever is on the way to a stop goes on to it.
	var from: int = catching if catching >= 0 else stop_by_road(at) if gap >= 600 else host.bus.nearest_to(at)
	var to: int = host.bus.nearest_to(goal, from)
	var stop: Vector3 = host.bus.stand(from)
	var walks: float = ((at - stop) * FLAT).length()
	if gap < 600 or catching < 0 and walks + ((host.bus.stops[to].at - goal) * FLAT).length() > gap * 0.6:
		catching = -1
		return false
	if catching != from:
		catching = from
		bound = goal
		parked = walks < 90
		road = null
		print("TO THE BUS ", host.bus.stops[from].id, " ", roundi(walks), " m, then ", host.bus.stops[to].id, " at ", frames - start)
	if not parked:
		if not ride.seated: own()
		else: drive(stop)
		if walks < 40: parked = true
	elif ride.seated: leave()
	elif host.hud._prompts.any(func(row): return row.key is String and row.key == "hud.prompt.bus"):
		keys([])
		if frames % 20 == 0: tap(KEY_E)
		parked = true
	else: walk(stop)
	return true


# The nearest stop, or the one with the shortest way among the eight nearest if it is too far to walk.
func stop_by_road(at: Vector3) -> int:
	var all := range(host.bus.stops.size())
	all.sort_custom(func(a, b): return at.distance_to(host.bus.stops[a].at) < at.distance_to(host.bus.stops[b].at))
	if at.distance_to(host.bus.stops[all[0]].at) < 90: return all[0]
	var best: int = all[0]
	var least := INF
	for i in all.slice(0, 8):
		var points = Route.between(game.traffic.net, at, host.bus.stops[i].at)
		var metres := 0.0
		for n in range(1, points.size()): metres += points[n].distance_to(points[n - 1])
		if points.size() > 1 and metres < least:
			least = metres
			best = i
	return best


func offered(activity: String) -> bool:
	for spot in host.spots.rows.values():
		if leg and spot.id != leg: continue
		if not spot.id.begins_with("m.") and spot.id != activity: continue
		if spot.car == "only" and not ride.seated or spot.car == "no" and ride.seated: continue
		var at: Vector3 = spot.at if spot.at is Vector3 else spot.at.global_position
		if ((host.position() - at) * FLAT).length() <= spot.radius: return true
	return false


func walk(to: Vector3) -> void:
	travel += 1
	var at: Vector3 = game.walker.body * FLAT
	to *= FLAT
	var indoors: bool = step.get_slice("/", 1) in ["swap_usb", "exit_plaza"] and game.parts.lobby.within(game.walker.body)
	if at.distance_to(last) > 0.5:
		last = at
		still = 0
	still += 1
	if target.distance_to(to) > (0.3 if indoors else 5.0) or still == 55 or (not path.is_empty() and at.distance_to(path.back()) > 8):
		path.clear()
		target = to
	if still > 480:
		fail("no way on foot")
		return
	if not path and (still == 1 or still == 60) and at.distance_to(to) > 1.2 and not clear(at, to):
		path = plan(at, to, 0.55 if at.distance_to(to) < 35 else (1.25 if still > 50 else 2.25))
	while path and at.distance_to(path.back()) < 0.38: path.pop_back()
	var delta: Vector3 = (to if not path else path.back()) - at
	var turn_after := 48 if indoors else 24
	if still > turn_after and delta.length() > 0.1:
		# The grid can fit along a kerb at an angle that the eight WASD
		# directions cannot match. Try the closest unobstructed key chord.
		var best := -INF
		var aim := Vector3.ZERO
		for i in 8:
			var way := Vector3.FORWARD.rotated(Vector3.UP, game.yaw + i * PI / 4)
			var score := way.dot(delta.normalized())
			if score > best and clear(game.walker.body, game.walker.body + way * 0.32):
				aim = way
				best = score
		if still == turn_after + 1:
			print("FOOT TURN ", at, " toward ", delta, " via ", aim, " room ", game.town.footing.room(game.walker.body))
		if aim.length_squared() > 0:
			keys(direction(aim, game.yaw))
			return
	keys(direction(delta, game.yaw) if path or delta.length() > (0.12 if indoors else 0.5) else [])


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
	var want := [] if step.ends_with("/swap_usb") and game.walker.body.distance_to(goal) < 8 else [KEY_SHIFT]
	if absf(local.x) > 0.38: want.append(KEY_D if local.x > 0 else KEY_A)
	if absf(local.z) > 0.38: want.append(KEY_S if local.z > 0 else KEY_W)
	return want


func drive(to: Vector3) -> void:
	travel += 1
	var at: Vector3 = ride.driver.pose.origin
	if frames < rescue: return
	if frames < reversing:
		keys([KEY_S] if frames < reversing - 18 else [KEY_SPACE])
		return
	var van: bool = delivering if screen else step.ends_with("/escort_van") and to.x > 0
	if not road or destination.distance_to(to) > 10:
		destination = to
		road = Route.new()
		var points := Route.between(game.traffic.net, at, to)
		if van and not screen:
			points = host.wheels.route("old_village_edge", "lagoon_gate")
		if screen and points.size() < 2:
			# Recovery can put us on an isolated slip road. Look for a
			# connected lane nearby and steer to it from where R left us.
			for d in [3, 6, 9, 12, 18, 24, 32, 42]:
				for i in 8:
					var near: Vector3 = at + Vector3.RIGHT.rotated(Vector3.UP, i * PI / 4.0) * d
					if not clear(at, near): continue
					points = Route.between(game.traffic.net, near, to)
					if points.size() >= 2:
						print("REJOIN ", at, " via ", points[0])
						break
				if points.size() >= 2: break
		if screen and points.size() < 2:
			# A returned or newly parked car can also close the destination
			# lane. Find a reachable approach and cover the last part by hand.
			for d in [4, 8, 14, 24, 38]:
				for i in 8:
					var end: Vector3 = to + Vector3.RIGHT.rotated(Vector3.UP, i * PI / 4.0) * d
					points = Route.between(game.traffic.net, at, end)
					if points.size() >= 2:
						print("APPROACH ", points[-1], " for ", to)
						break
				if points.size() >= 2: break
		if points.size() < 2:
			fail("missing road")
			return
		if van: road.build(points, 15, 2.6, 3.5)
		else: road.build(points, 17, 1.75, 3.2)
		if road.length < 0.1:
			keys([KEY_SPACE])
			road = null
			return
		print("ROAD ", road.length, " ", points.slice(0, 3), " end ", points[-1])
	var s: float = road.line.get_closest_offset(at)
	var speed: float = ride.driver.speed()
	if (not screen or goal.is_finite()) and step.get_slice("/", 1) not in ["ride_school", "deliver_village", "getaway_vf7", "race_tu", "escort_van"] and s > road.length - 14:
		parked = true
		return
	if ahead_from.distance_to(at) > 2:
		ahead_from = at
		slow = 0
	slow += 1
	if slow > 110 and not (lane_speed < 1.0 and wait_car < 480):
		# Separate from a bumper once before returning to the road. Allow
		# steering room while stopped and check the reverse path first.
		if screen and backed_at.distance_to(at) > 12 and absf(speed) < 0.5:
			var behind: Transform3D = ride.driver.pose.translated_local(Vector3(0, 0, 2.5))
			if game.town.footing.body_clear(behind, ride._half) and game.traffic.touched(behind, ride._half).is_empty():
				backed_at = at
				reversing = frames + (155 if ride.bike else 112 if van else 82)
				passing = 0.0
				wait_car = 0
				slow = 0
				print("BACK ", at)
				keys([KEY_S])
				return
		rescues += 1
		if rescues == 3: print("REPEATED ROAD RECOVERY ", step)
		if rescues > 4:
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
	if van:
		# The right wall projects into the bend. The van's rear axle cuts
		# the corner even though the centre of the lane is clear.
		var corner := Vector3(-992, 0, 917)
		var clearance := 1.0 - smoothstep(7, 24, at.distance_to(corner))
		if clearance > 0.0:
			aim -= road.pose(s).basis.x * (1.1 * clearance)
			top = minf(top, 5.0)
	if van or (screen and step.ends_with("/shake_lockdown")):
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
	if game.parts.has("life"):
		watch_traffic(road, s)
		top = minf(top, lane_speed)
		aim += road.pose(s).basis.x * lane_shift
	steer_towards(aim, top)
	if args.has("--verbose-drive") and frames % 180 == 0: print("drive ", at, " s ", s, " speed ", speed, " aim ", aim)


func contest(now: Dictionary) -> void:
	travel += 1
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
	if game.parts.has("life"):
		watch_traffic(course, s)
		top = minf(top, lane_speed)
		aim += course.pose(s).basis.x * lane_shift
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
	if screen:
		# At the edge of reach, change angle rather than swinging forever.
		if from.distance_to(strike_from) > 0.45:
			strike_from = from
			swinging = 0
		if frames < circling:
			keys(direction(closest.rotated(Vector3.UP, PI * 0.5), ring.yaw))
			return
		if swinging >= 8:
			var hit: Dictionary = ring.host.ray(from + Vector3.UP, from + Vector3.UP + closest)
			print("CIRCLE ", step, " from ", from, " gap ", closest.length(), " blocked ", hit.get("collider").get_path() if hit else "no")
			swinging = 0
			circling = frames + 19
			return
	if closest.length() > 2.0: keys(direction(closest, ring.yaw))
	if closest.length() < 3.2 and frames >= punch:
		swinging += 1
		punch = frames + rng.randi_range(18, 25)
		mouse(Vector2(640, 360), true)
		mouse(Vector2(640, 360), false)

# Use only the displayed objective, plates and markers to decide where to go.
# The movement routines still have street geometry and collision sensing.
func from_hud() -> void:
	if host.falling() or not host.hud.mission_step.is_visible_in_tree() or not host.hud._step:
		keys([])
		return
	var id: String = host.hud._step.id
	var prompts := []
	if host.hud.prompt_box.is_visible_in_tree():
		for row in host.hud._prompts: prompts.append(row.key)
	var marks: Array = game.hud.marks.marks if game.hud.marks.is_visible_in_tree() else []
	# The plate over a stop is no goal.
	marks = marks.filter(func(mark): return mark.get("key", "") != "B")
	goal = Vector3.INF
	if marks:
		var mark: Dictionary = marks[-1] if args.has("--decoy") else marks[0]
		goal = mark.at - Vector3.UP * 2
	if id in ["read_probation", "check_cam", "inspect_flyer", "read_invoice"]:
		keys([])
		if prompts and frames % 20 == 0:
			if "hud.prompt.artifact" in prompts: tap(KEY_E)
			elif prompts.any(func(k): return k is Dictionary and k.en.begins_with("[J]")): tap(KEY_J)
		return
	if id in ["escape_scooter", "lose_bql"] or (id == "getaway_vf7" and ride.seated):
		if id == "getaway_vf7" and goal.is_finite():
			if host.position().distance_to(goal) > 4 or not ride.folder.ends_with("vinfast_vf7"): leave()
			else: keys([])
			return
		if not ride.seated: own()
		else: flee()
		return
	if not goal.is_finite():
		keys([])
		return
	var gap: float = ((host.position() - goal) * FLAT).length()
	if goal.distance_to(last_goal) > 25 and not ("hud.goal.stay_close" in prompts or "hud.goal.too_far" in prompts):
		last_goal = goal
		parked = false
		road = null
	if by_bus(): return
	var use: String = {
		"pe_class": "class", "spar_tam": "spar", "meet_my": "talk", "barista_shift": "job",
		"distract_brick": "throw", "scrap_ringers": "take_bag", "swap_four": "swap_banner",
		"meet_chi": "talk", "smash_scooters": "smash", "grab_rig": "load_speakers",
		"race_tu": "race", "return_card": "talk", "wear_vest": "artifact", "wreck_vf9": "hit_trunk", "take_bands": "take_wristbands"
	}.get(id, "")
	var first: String = prompts[0].trim_prefix("hud.prompt.") if prompts and prompts[0] is String else ""
	if id == "clear_bridge" and first in ["ask_favor", "radio", "give_radio", "talk", "firecracker"] and gap < 3: use = first
	if id == "swap_usb" and first == "plug_usb": use = first
	if first in ["class", "job"] and first == use:
		var subject = host.hud._prompts[0].vars["subject" if first == "class" else "job"]
		if not marks[0].label.begins_with(host.loc.pick(subject)): use = ""
	if use and first == use and (gap < 3 or use in ["throw", "hit_trunk", "race"]):
		keys([])
		if frames % 12 == 0:
			print("USE ", step, " ", host.position(), " ", first)
			tap(KEY_E)
		return
	if id == "ride_school":
		if ride.seated: drive(goal)
		else: own()
		return
	if id == "race_tu":
		if first.begins_with("race.count.") or first == "race.lost":
			road = null
			last_mark = Vector3.INF
			gate_count = 0
			keys([])
			return
		if "race.go" in prompts or "hud.goal.gates" in prompts:
			race_to_mark()
			return
	if id == "chase_vf9" and ("hud.goal.stay_close" in prompts or "hud.goal.too_far" in prompts):
		follow_car()
		return
	delivering = id == "escort_van" and "hud.goal.load" in prompts
	if delivering:
		var left: float = host.hud._prompts[prompts.find("hud.goal.load")].vars.percent * 0.01
		if not is_equal_approx(left, cargo) or frames == 51:
			print("CARGO ", left, " ", host.position())
			cargo = left
	if id in ["getaway_vf7", "deliver_village", "escort_van", "chase_vf9", "race_tu"]:
		if id == "race_tu" and not "help.ride" in prompts:
			if ride.seated and not ride.bike and gap < 43: parked = true
			if parked:
				if ride.seated:
					if ride.driver.driving_itself(): tap(KEY_G)
					leave()
				else: walk(goal)
			elif not ride.seated: own()
			elif ride.bike: drive(goal)
			else: named_trip(marks[0].label, "place.haiau")
			return
		if id == "escort_van" and "help.ride" in prompts and gap > 80 and not parked:
			if ride.seated: drive(goal)
			else: own()
			return
		if not ride.seated:
			if "hud.prompt.ride" in prompts and gap < 2.55:
				keys([])
				if frames % 15 == 0: tap(KEY_F)
			else: walk(goal)
		elif "help.ride" in prompts: leave()
		elif id == "deliver_village" and gap < 13: keys([KEY_SPACE])
		else: drive(goal)
		return
	if id == "shake_lockdown" and ride.seated:
		# The road behind the blockade loops away from the fountain.
		# Ask for the tower in the same district and run the last block.
		# Leave the car only within walking distance. A road return can put
		# us on the far shore, over a kilometre from the fountain.
		if gap < 85 or (rescues > 1 and gap < 180): parked = true
		if parked:
			if ride.driver.driving_itself(): tap(KEY_G)
			leave()
		elif manual: drive(goal)
		else: named_trip(marks[0].label, "place.technopark")
		return
	if id in ["meet_my", "go_brighton", "grab_rig", "meet_chi", "raid_saobien", "take_bands", "clear_bridge", "chase_snitch"]:
		# At a blocked junction, finish the short approach to the person on foot.
		if gap < 50 or (gap < 120 and rescues and id == "clear_bridge"): parked = true
		if not parked and gap > 50:
			if not ride.seated: own()
			else: drive(goal)
			return
	if ride.seated: leave()
	else: walk(goal)


# T announces the selection. Match it to the district on the marker.
func named_trip(label: String, key_name: String) -> void:
	travel += 1
	keys([])
	if host.position().distance_to(auto_start) > 3:
		auto_wait = 0
		auto_start = host.position()
	auto_wait += 1
	if auto_wait > 360 and key_name == "place.technopark":
		if ride.driver.driving_itself(): tap(KEY_G)
		print("TAKE OVER ", host.position(), " ", game.hud.said)
		manual = true
		tap(KEY_R)
		rescue = frames + 100
		return
	if frames % 24 or ride.driver.driving_itself(): return
	var place: String = host.loc.t(key_name)
	var district := place.get_slice(" ", 0)
	if label.contains(district) and game.hud.said.contains(place) and game.hud._left > 0:
		tap(KEY_G)
	else: tap(KEY_T)


# Trace each gate separately, without the opponent's route or race state.
func race_to_mark() -> void:
	travel += 1
	var at: Vector3 = ride.driver.pose.origin
	if goal != last_mark:
		last_mark = goal
		gate_count += 1
		var points := Route.between(game.traffic.net, at, goal)
		if points.size() < 2:
			fail("no road to gate")
			return
		road = Route.new()
		road.build(points, 18.1, 5.4, 5.5)
		print("GATE ", gate_count, " ", goal, " lane ", road.length)
	var s: float = road.line.get_closest_offset(at)
	var ahead := maxf(3.0, ride.driver.speed() * 0.52)
	var aim: Vector3 = road.pose(minf(road.length, s + ahead), -0.82).origin
	watch_traffic(road, s)
	steer_towards(aim + road.pose(s).basis.x * lane_shift, minf(road.limit[int(s)] * 1.05, lane_speed))


# The chase plate follows Long. Follow the trail of its last few readings.
func follow_car() -> void:
	travel += 1
	var at: Vector3 = ride.driver.pose.origin
	if frames < rescue: return
	if not trail:
		# The car may already be around the bend when it comes into view.
		trail = Route.between(game.traffic.net, at, goal)
		if trail.size() < 2 or at.distance_to(goal) < 5: trail = PackedVector3Array([at, goal])
		road = null
	if last_mark.is_finite(): pace = lerpf(pace, last_mark.distance_to(goal) * 60.0, 0.15)
	last_mark = goal
	if trail[-1].distance_to(goal) > 1.0: trail.append(goal)
	while trail.size() > 2 and at.distance_to(trail[1]) <= at.distance_to(trail[0]): trail.remove_at(0)
	if not road or frames % 12 == 0:
		road = Route.new()
		road.build(trail, 18.5, 5.4, 5.5)
	if road.length < 1:
		keys([KEY_SPACE])
		return
	var s: float = road.line.get_closest_offset(at)
	var speed: float = ride.driver.speed()
	var gap := at.distance_to(goal)
	var top := clampf(pace + (gap - 13.0) * 0.4, 0, road.limit[int(s)] * 1.06)
	var aim: Vector3 = road.at(s + maxf(3, speed * 0.52))
	watch_traffic(road, s)
	top = minf(top, lane_speed)
	if frames % 300 == 0: print("FOLLOW ", gap, " speed ", speed, " leader ", pace, " limit ", top, " aim ", aim)
	if gap > 24 and absf(speed) < 0.4:
		slow += 1
		if slow > 150:
			keys([])
			tap(KEY_R)
			rescue = frames + 100
			slow = 0
			trail.clear()
			return
	else: slow = 0
	if top < 0.5: keys([KEY_SPACE])
	else: steer_towards(aim + road.pose(s).basis.x * lane_shift, top)


# An escape has no destination. Follow the road ahead through the next junctions.
func flee() -> void:
	if not road or road.line.get_closest_offset(ride.driver.pose.origin) > road.length - minf(35, road.length * 0.25):
		var net = game.traffic.net
		var at: Dictionary = net.nearest(ride.driver.pose.origin, -ride.driver.pose.basis.z, 100)
		if not at:
			fail("no road for escape")
			return
		var lane: int = at.lane
		var points := PackedVector3Array([net.point(lane, at.s)])
		var length := 0.0
		var visited := {}
		for i in 100:
			visited[lane] = true
			for j in net.at[lane].size():
				if i == 0 and net.along[lane][j] <= at.s: continue
				length += points[-1].distance_to(net.at[lane][j])
				points.append(net.at[lane][j])
			if length > 600: break
			var next := -1
			var forward: Vector3 = net.way(lane, net.length(lane))
			var best := -INF
			for choice in net.lanes[lane].next:
				if visited.has(choice): continue
				var straight := forward.dot(net.way(choice, net.length(choice)))
				if straight > best:
					next = choice
					best = straight
			if next < 0: break
			lane = next
		if length < 5:
			keys([KEY_SPACE])
			return
		destination = points[-1]
		road = Route.new()
		road.build(points, 17, 1.75, 3.2)
		print("ESCAPE ", length, " ", destination)
	drive(destination)


# Brake behind a queue. If it does not clear, ease out into a free lane.
func watch_traffic(route, s: float) -> void:
	if frames % 6 == 0 or lane_speed == INF:
		lane_speed = 100.0
		var at: Vector3 = ride.driver.pose.origin
		var nearest := 42.0
		var offset := 0.0
		var to_lane: Transform3D = route.pose(s).affine_inverse()
		for walker in game.parts.life.strollers.people:
			var local: Vector3 = to_lane * walker.body
			if local.z >= 0 or local.z < -28 or absf(local.x - passing) > ride._half.x + 0.85: continue
			lane_speed = minf(lane_speed, sqrt(8.0 * maxf(0, -local.z - ride._half.y - 2.3)))
			if -local.z < nearest:
				nearest = -local.z
				offset = local.x
		for car in game.traffic.vehicles:
			if car.away: continue
			var pose: Transform3D = game.traffic.pose(car)
			var gap := pose.origin.distance_to(at)
			if gap > 42 or (ride.driver.pose.affine_inverse() * pose.origin).z >= 0: continue
			var ahead: Transform3D = route.pose(minf(s + gap, route.length))
			var side := ahead.basis.x.dot(pose.origin - ahead.origin)
			var along := ahead.basis.z.dot(pose.basis.z)
			var width: float = car.kind.width * absf(along) + car.kind.length * absf(ahead.basis.x.dot(pose.basis.z))
			if absf(side - passing) > ride._half.x + width * 0.5 + 0.28: continue
			var v: float = maxf(0, car.v * along)
			var left: float = maxf(0, gap - ride._half.y - car.kind.length * 0.5 - (5.0 if v < 2.0 else 2.7))
			lane_speed = minf(lane_speed, sqrt(v * v + 8.0 * left))
			if gap < nearest:
				nearest = gap
				offset = side
		if frames >= avoid_until: passing = 0.0
		if lane_speed < 1.5 and absf(ride.driver.speed()) < 1.8:
			wait_car += 6
			if wait_car == 6: print("WAIT ", step, " ", at, " ahead ", nearest, " side ", offset)
			if wait_car > 90 and not passing:
				for side in ([-1, 1] if offset >= -0.2 else [1, -1]):
					var shift: float = side * (2.15 if ride.bike else 3.0)
					var free := true
					for m in range(2, 17, 2):
						var point: Transform3D = route.pose(minf(s + m, route.length), shift)
						for walker in game.parts.life.strollers.people:
							var local: Vector3 = point.affine_inverse() * walker.body
							if absf(local.x) < ride._half.x + 0.85 and absf(local.z) < ride._half.y + 0.65:
								free = false
								break
						if not free: break
						if not game.town.footing.body_clear(point, ride._half) or game.traffic.touched(point, ride._half):
							free = false
							break
					if not free: continue
					passing = shift
					slow = 0
					avoid_until = frames + 220
					print("PASS ", step, " ", at, " shift ", shift)
					break
		else:
			if wait_car > 0: slow = 0
			wait_car = 0
	lane_shift = move_toward(lane_shift, passing, 0.055)
	if passing: lane_speed = minf(lane_speed, 6.0)
