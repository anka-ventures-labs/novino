extends "res://tests/test_sandbox_host.gd"
## No two visible parts of the screen lie on each other, and none leaves it: walking, riding, a fight with lesson and subtitle, the race, a date and a job, in
## English and in Vietnamese, on three screens. The parts are found by walking through everything that is drawn, not by asking the HUD.
##
##   sh tools/mac.sh test tests/test_screen.gd                    [-- --only fight,race]
const Choice := preload("res://ui/choice.gd")
const OnMap := preload("res://place/marks.gd")
## As the game scales itself, and as it would look if it did not: a wide canvas has other gaps than a small one.
const SCREENS := [[Vector2i(1280, 720), "game"], [Vector2i(1920, 1080), "game"], [Vector2i(2560, 1080), "game"], [Vector2i(1920, 1080), "bare"], [Vector2i(2560, 1080), "bare"], [Vector2i(2560, 1080), "wide"]]
var parted := 0
var kept := {}
var where := ""
var ui := {}


func run() -> void:
	game = Fixture.new()
	root.add_child(game)
	host = game.sandbox
	drive = game.parts.driving
	ride = game.ride
	kept = {"mode": root.content_scale_mode, "aspect": root.content_scale_aspect, "size": root.content_scale_size}
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	host.scenes.skip()
	for one in [host, host.hud, host.street, host.activities]:
		one.set_process(false)
		one.set_physics_process(false)
	ui = host.loc._ui
	var args := OS.get_cmdline_user_args()
	var only: PackedStringArray = args[args.find("--only") + 1].split(",") if args.has("--only") else []
	notices_a_fault()
	for state in ["walking", "riding", "fight", "race", "date", "job"]:
		if only and state not in only: continue
		var before := parted
		for screen in SCREENS:
			root.size = screen[0]
			root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED if screen[1] == "bare" else kept.mode
			root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND if screen[1] == "wide" else kept.aspect
			for language in ["en", "vi"]:
				host.loc.set_language(language)
				where = "%s %s %s %s" % [state, screen[0], screen[1], language]
				await call(state)
		print("%s: %d pictures looked through" % [state, parted - before])
		check(parted - before > 20, state + " was hardly looked at")
	game.free()
	await process_frame
	OS.remove_logger(watch)
	# Our own words are errors too, and are counted already.
	failures = maxi(failures, watch.errors)
	print("SCREEN FAILED: %d" % failures if failures else "SCREEN OK")
	quit(int(failures > 0))


# --- what can be seen

## Name and place of every part that is drawn: a plate with what stands on it is one, so is a word, a picture or a mark of its own.
func parts(from: Node, out := []) -> Array:
	if from is CanvasLayer and not from.visible or from is CanvasItem and not from.visible or from is SubViewport: return out
	if from is OnMap:
		for mark in from.marks: out.append(["mark " + mark.label, from.plate_of(mark)])
	elif from is Control and from.modulate.a > 0.01:
		var at: Rect2 = from.get_global_rect()
		var whole: bool = at.size.x >= from.get_viewport_rect().size.x * 0.95
		var own: bool = from is PanelContainer or from is Label and from.text != "" or from is Button or from is ColorRect and from.color.a > 0.0 or from.get_script() != null and not whole
		if own and not whole and at.has_area():
			out.append(["%s \"%s\"" % [from.name, words(from).left(50)], at])
			return out
	for child in from.get_children(): parts(child, out)
	return out


func words(from: Node) -> String:
	var out: String = from.text if from is Label or from is Button else ""
	for child in from.get_children(): if not child is CanvasItem or child.visible: out = (out + " " + words(child)).strip_edges()
	return out


static func clashes(seen: Array, room: Rect2) -> PackedStringArray:
	var out := PackedStringArray()
	for i in seen.size():
		if not room.grow(0.5).encloses(seen[i][1]): out.append("%s leaves the screen: %s" % seen[i])
		for k in i: if seen[i][1].grow(-0.5).intersects(seen[k][1]): out.append("%s %s lies on %s %s" % [seen[i][0], seen[i][1], seen[k][0], seen[k][1]])
	return out


# One frame of the game's screen, laid out as main.gd does it.
func look(what: String, must := []) -> Array:
	for i in 3:
		game.hud._since = 1.0
		game.hud.show_now(DT)
		# main.gd comes here by another way while a question is open.
		if host.choice.visible: host.present(DT)
		else: host.layout()
		if host.activities.route: host.activities._travel(0.0)
		await process_frame
	var seen := parts(root)
	for one in clashes(seen, root.get_visible_rect()): check(false, "%s, %s: %s" % [where, what, one])
	# What should be there to be looked at is there.
	for word: String in must: check(seen.any(func(p): return p[0].contains(word)), "%s, %s: nothing shows \"%s\" of %s" % [where, what, word, seen.map(func(p): return p[0])])
	parted += 1
	return seen


# The check itself: two plates on each other, one off the screen, and two that only stand side by side.
func notices_a_fault() -> void:
	var room := Rect2(0, 0, 100, 100)
	check(clashes([["a", Rect2(0, 0, 50, 20)], ["b", Rect2(40, 10, 50, 20)]], room).size() == 1, "an overlap is not noticed")
	check(clashes([["a", Rect2(60, 0, 50, 20)]], room).size() == 1, "a part off the screen is not noticed")
	check(clashes([["a", Rect2(0, 0, 50, 20)], ["b", Rect2(50, 0, 50, 20)]], room).is_empty(), "neighbours are no overlap")


# --- what the states share

func longest(rows: Array) -> Dictionary:
	return rows.reduce(func(a, b): return a if maxi(a.en.length(), a.vi.length()) > maxi(b.en.length(), b.vi.length()) else b)


# A name and two full lines: three rows, the most there are.
func speak() -> void:
	var rows := []
	for scene in Kit_story("dialogues_acts2_to_4").scenes.values(): if scene is Array: rows.append_array(scene)
	host.hud.say(longest(rows), 600.0)


func Kit_story(file: String) -> Variant: return JSON.parse_string(FileAccess.get_file_as_string("res://story/%s.json" % file))


func on(seated: bool) -> void:
	host.choice.close()
	host.street.stop()
	host.hud.hush()
	host._to_borrow = {}
	host.missions._progress = []
	host.spots.clear()
	host.activities.route = {}
	host.activities.marks.hide()
	host.hud.set_heat(3)
	host.hud.set_vnd(125500000)
	if seated and not ride.seated: ride.enter()
	if not seated and ride.seated: game.act("leave")
	check((game.state() == "car") == seated, where + ": seat")


# A mark over a place of the town, before the camera and at its edges, where the corners of the screen are.
func aim(goal: Vector3, turn: float, up: float) -> void:
	game.camera.global_transform = Transform3D(Basis.looking_at(goal - host.position() - Vector3.UP * 1.6).rotated(Vector3.UP, turn) * Basis(Vector3.RIGHT, up), host.position() + Vector3.UP * 1.6)


# --- the six states

func walking() -> void:
	on(false)
	var missions: Array = Kit_story("missions").missions
	await look("nothing to do", ["1/10"])
	speak()
	host.spots.offer("x", host.position(), 3.0, "hud.prompt.class", func(): pass, {"subject": longest(host.activities.words.classes.values().map(func(c): return c.title))})
	host._to_borrow = {"key": "hud.prompt.ride", "vars": {"vehicle": "VeryFast Vibo200 Lite"}}
	host.missions._progress = [{"key": "hud.goal.banners", "vars": {"done": 3, "of": 4}}]
	host._prompts()
	host._target = "sapphire_court"
	var goal: Vector3 = host._frame("sapphire_court").origin
	for i in missions.size():
		var steps: Array = missions[i].steps
		host.hud.set_mission(missions[i], steps[i % steps.size()].id)
		aim(goal, sin(i * 1.7) * 0.62, cos(i * 2.3) * 0.36)
		await look("mission %d" % i, [ui[host.loc.language]["hud.conduct"], "Vibo200"])
	aim(goal, PI, 0.0)
	await look("mission behind the player")
	check(game.hud.marks.marks.size() == 1 and game.hud.marks.marks[0].key in ["←", "→"], where + ": no bearing behind the player")
	var side: String = game.hud.marks.marks[0].key
	for turn in [PI - 0.01, PI + 0.01]:
		aim(goal, turn, 0.0)
		host.layout()
		check(game.hud.marks.marks[0].key == side, "steady arrow behind")
	aim(goal, PI + 0.1, 0.0)
	host.layout()
	side = game.hud.marks.marks[0].key
	aim(goal, PI - 0.1, 0.0)
	host.layout()
	check(game.hud.marks.marks[0].key != side, "arrow changes after a clear turn")
	# A goal straight ahead stays ahead for whoever looks at the ground.
	aim(goal, 0.0, -0.9)
	await look("mission above the picture")
	var ahead: Dictionary = game.hud.marks.marks[0] if game.hud.marks.marks else {}
	check(ahead.get("key") == "•" and absf(ahead.p.x - root.get_visible_rect().size.x * 0.5) < 400.0, where + ": a goal ahead is shown beside")
	# Both ways across the bridge, to the left, to the right and behind.
	var tu := Node3D.new()
	root.add_child(tu)
	tu.global_position = goal + Vector3(3, 0, 3)
	host.spots.offer("m.tu", tu, 2.8, "hud.prompt.talk", func(): pass, {"who": "Tú"})
	for turn in [1.6, -1.6, PI]:
		aim(goal, turn, 0.0)
		await look("two goals at the edge")
		check(game.hud.marks.marks.size() == 2 and game.hud.marks.marks.all(func(mark): return mark.key in ["←", "→"]), where + ": two goals at the edge")
	host.spots.drop("m.tu")
	tu.free()
	check(not game.hud.gauge.visible, where + ": a speed on foot")
	host.hud.hush()
	host._to_borrow = {}
	host.missions._progress = []
	host.spots.clear()
	host._prompts()
	game.hud.tell("place.sapphire_court")
	await look("the keys of the town")
	check(game.hud.hint.visible, where + ": the keys of the town are gone")


func riding() -> void:
	on(true)
	speak()
	host._target = "sapphire_court"
	var goal: Vector3 = host._frame("sapphire_court").origin
	for key in ["hud.goal.too_far", "hud.goal.load", "hud.goal.lose_heat", "hud.goal.gates"]:
		host.missions._progress = [{"key": key, "vars": {"seconds": 12, "percent": 100, "done": 11, "of": 12}}]
		host._prompts()
		aim(goal, sin(parted * 1.7) * 0.62, cos(parted * 2.3) * 0.3)
		await look(key, ["km/h"])
	host.hud.hush()
	host.missions._progress = []
	host._prompts()
	await look("the keys of the seat", ["km/h"])


func fight() -> void:
	on(false)
	var street = host.street
	host._target = "sapphire_court"
	host.layout()
	check(not game.hud.marks.marks.is_empty(), where + ": missing pre-fight mark")
	check(street.fight({"ground": [host.position().x, host.position().z, 9.0], "who": "varsity_jock", "waves": [3, 2], "wind": 210.0}), where + ": no fight")
	check(game.hud.marks.marks.is_empty(), where + ": walking mark during fight")
	street.set_process(false)
	street.set_physics_process(false)
	host.story.line.facts.erase("shown.fight")
	street._tips = street._new_keys()
	check(street._tips.size() == 5, where + ": the lessons")
	# Whoever rode a moment ago may still have the words for it.
	host._to_borrow = {"key": "hud.prompt.ride", "vars": {"vehicle": "Vibo200"}}
	speak()
	var fighters = street.host
	for i in 5:
		street._shown = i * 3.0 + 0.1
		if i % 2:
			for old in fighters.loose: old.queue_free()
			fighters.loose.clear()
			street._lay(["bat", "brick"][i / 2 % 2], fighters.player.global_position + Vector3.UP * 0.1)
			await physics_frame
		else:
			for old in fighters.loose: old.queue_free()
			fighters.loose.clear()
		street._show_reach()
		# The one who strikes is before the player, at either side, near and far, and once behind the camera.
		for k in 6:
			var rival = fighters.rivals[k % 3]
			var turn: float = street.yaw + [0.0, 0.7, -0.7, 1.4, -1.4, PI][k]
			rival.global_position = fighters.player.global_position - Vector3(sin(turn), 0, cos(turn)) * [1.0, 1.4, 2.6, 1.1, 3.4, 4.6][(k + i) % 6]
			fighters.fight.target = rival
			if k % 2: host.hud.show_dodge(60.0)
			else: host.hud.show_counter(60.0)
			street._look(0.2)
			street._process(DT)
			var seen: Array = await look("lesson %d, rival %d" % [i, k], [ui[host.loc.language]["hud.goal.standing"].get_slice(":", 0)])
			# Whoever strikes went on moving in the pictures just looked at, 11 pixels on the tablet, while the street above does not run. In the game it places the ring for every picture.
			street._place_cues()
			var him: Rect2 = street.seen(rival)
			var ring: Rect2 = (host.hud.dodge if k % 2 else host.hud.counter).get_global_rect()
			check(not him.has_area() or not ring.intersects(him), "%s: the ring %s lies on the one who strikes %s" % [where, ring, him])
			check(not seen.any(func(p): return p[0].contains("Vibo200") or p[0].contains("km/h")), where + ": riding in a fight")
			host.hud.hide_counter()
			host.hud.hide_dodge()
	check(host.hud.prompt_box.get_child_count() <= 2 and not game.hud.hint.visible and not game.hud.gauge.visible, where + ": more than a lesson")
	street._lost()
	await look("lost", [ui[host.loc.language]["fail.fight.title"]])
	street.stop()


func race() -> void:
	on(true)
	host.hud.set_mission(Kit_story("missions").missions[8], 2)
	speak()
	var ways := [[{"key": "race.count.3"}], [{"key": "race.go"}], [{"key": "race.lost"}],
		[{"key": "race.ahead", "vars": {"who": "Tú"}}, {"key": "hud.goal.gates", "vars": {"done": 10, "of": 12}}], [{"key": "race.behind", "vars": {"who": "Tú"}}, {"key": "hud.goal.gates", "vars": {"done": 1, "of": 12}}]]
	for rows in ways:
		host.missions._progress = rows
		host._prompts()
		await look(rows[0].key, ["km/h"])


func date() -> void:
	on(false)
	var life = host.activities
	host.hud.set_mission(Kit_story("missions").missions[5], 1)
	host._to_borrow = {"key": "hud.prompt.ride", "vars": {"vehicle": "Vibo200"}}
	host._prompts()
	speak()
	for friend in host.story.regards if host.story.get("regards") else Kit_story("regards"):
		if not life.words.dates.has(friend.id): continue
		var rows: Dictionary = life.words.dates[friend.id]
		for place in rows.spots:
			var lines: Array = rows.spots[place]
			host.choice.ask(lines[-2], lines.back().choice, func(_i): pass, {"leave": "hud.prompt.leave_date"})
			await look("%s at %s" % [friend.id, place])
	# The longest list there is: six answers and the way out.
	var choices := []
	for item in ["milk_tea", "vinyl_record", "polaroid", "sketchbook", "photo_book", "lucky_charm"]:
		choices.append({"text": "hud.prompt.gift", "vars": {"item": "item." + item if ui.en.has("item." + item) else "prop.stick", "who": "Linh"}})
	host.choice.ask("hud.prompt.date", choices, func(_i): pass, {"vars": {"who": "Linh"}, "over": "train.title", "leave": "hud.prompt.leave"})
	var seen: Array = await look("six answers")
	check(not seen.any(func(p): return p[0].contains("Vibo200")), where + ": riding before a question")
	var said: float = host.hud._said
	host.hud._process(5.0)
	check(host.hud._said == said, where + ": words run out behind a question")
	host.choice.close()
	await trip("on the way", "hud.prompt.sit_with", {"who": "Linh"}, INF, "lagoon_cafe")


func job() -> void:
	on(false)
	host.hud.set_mission(Kit_story("missions").missions[5], 1)
	speak()
	for seconds in [95.0, 3.0]: await trip("parcel", "hud.prompt.deliver", {}, seconds, "sapphire_s1")
	var orders: Array = host.activities.words.jobs.values().filter(func(row): return row.has("orders"))[0].orders
	for order in orders:
		host.choice.ask(order, ["milk_tea", "coffee", "x", "y"].map(func(_i): return {"text": "hud.prompt.gift", "vars": {"item": "prop.stick", "who": "Linh"}}), func(_i): pass,
			{"over": "hud.goal.orders", "vars": {"done": 1, "of": 5}, "seconds": 12.0, "leave": "hud.prompt.leave"})
		await look("an order")
	host.choice.close()


# On the way to a place with a mark over it, in every corner of the screen.
func trip(what: String, label: String, vars: Dictionary, seconds: float, place: String) -> void:
	var life = host.activities
	var to: Vector3 = host.position() + Vector3(0, 0, -30)
	life.travel(to, label, vars, 160.0, seconds, 1, place)
	life._travel(0.0)
	life.marks.show()
	host._target = "sapphire_court"
	for i in 8:
		aim(to, sin(i * 1.7) * 0.62, cos(i * 2.3) * 0.36)
		await look(what, ["%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]] if is_finite(seconds) else [])
	life.answered.emit(-1)
	life.marks.hide()
