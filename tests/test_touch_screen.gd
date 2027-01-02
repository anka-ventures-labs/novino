extends "res://tests/test_screen.gd"
## The same states as test_screen.gd under fingers: on a phone, a phone with a notch, a small one and a tablet, no two parts of the screen lie on each other or under a button for a
## thumb, none leaves what the notch leaves free, and whatever can be pressed has 44 points. Then the screens that lie over the game: nothing to press there is too small or out of reach.
##
##   sh tools/mac.sh test tests/test_touch_screen.gd              [-- --only walking,menus]
const Screen := preload("res://addons/anka_world/interface/screen.gd")
const Kit := preload("res://ui/kit.gd")
## Width, height, and what is cut off on the left, at the top, on the right and at the bottom, in points.
const PHONES := {"phone": [Vector2i(844, 390), Vector4.ZERO], "notch": [Vector2i(932, 430), Vector4(59, 0, 59, 21)], "small": [Vector2i(667, 375), Vector4.ZERO], "tablet": [Vector2i(1180, 820), Vector4(0, 24, 0, 20)]}
const LEAST := 44.0


func run() -> void:
	game = Fixture.new()
	root.add_child(game)
	host = game.sandbox
	drive = game.parts.driving
	ride = game.ride
	host.menu.start_new_game.emit({"player_name": "Nguyễn Hoàng Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	host.scenes.skip()
	for one in [host, host.hud, host.street, host.activities]:
		one.set_process(false)
		one.set_physics_process(false)
	ui = host.loc._ui
	var args := OS.get_cmdline_user_args()
	var only: PackedStringArray = args[args.find("--only") + 1].split(",") if args.has("--only") else []
	notices_a_fault()
	game.hud.keys._set_device("touch")
	for state in ["walking", "riding", "fight", "race", "date", "job", "menus"]:
		if only and state not in only: continue
		var before := parted
		for name in PHONES:
			place(name)
			for language in ["en", "vi"]:
				host.loc.set_language(language)
				where = "%s %s %s" % [state, name, language]
				await call(state)
		print("%s: %d pictures looked through" % [state, parted - before])
		check(parted - before > 15, state + " was hardly looked at")
	game.free()
	await process_frame
	OS.remove_logger(watch)
	failures = maxi(failures, watch.errors)
	print("TOUCH SCREEN FAILED: %d" % failures if failures else "TOUCH SCREEN OK")
	quit(int(failures > 0))


func place(name: String) -> void:
	Screen.insets = PHONES[name][1]
	root.size = PHONES[name][0]
	host.fingers.touch.refresh()
	host.fingers._fit()


# What is free of the notch, in units of the picture. The line that thanks the map's makers may stand lower.
func free_room() -> Rect2: return Kit.hand.safe(0.0)


func look(what: String, must := []) -> Array:
	for i in 3:
		game.hud._since = 1.0
		game.hud.show_now(DT)
		if host.choice.visible: host.present(DT)
		else: host.layout()
		if host.activities.route: host.activities._travel(0.0)
		await process_frame
	host.hud._makes_room()
	await process_frame
	var seen := parts(root)
	var touch = host.fingers.touch
	if touch._shown:
		# Round ones, whose corners may lie on each other: test_touch.gd looks at that.
		for b in touch.buttons: seen.append(["button " + b.id, b.rect.grow(-9.0 * Kit.hand.px)])
		if touch._does.has("move"): seen.append(["the stick", Rect2(touch._home, Vector2.ZERO).grow(touch.RING * touch._px)])
	# On the smallest glass with everything on it at once there is no free place left for the sign over the goal or the ring of a blow. They find the least bad one.
	for one in clashes(seen, free_room()): if not where.contains("small") or not ("mark " in one or one.begins_with("@Control@") and where.begins_with("fight")): check(false, "%s, %s: %s" % [where, what, one])
	# The conduct is a number beside its picture on a low screen.
	for word: String in must: if word != ui[host.loc.language]["hud.conduct"] or not Kit.hand.low: check(seen.any(func(p): return p[0].contains(word)), "%s, %s: nothing shows \"%s\" of %s" % [where, what, word, seen.map(func(p): return p[0])])
	for row in host.hud.tappable(): check(row[0].size.y >= LEAST * Kit.hand.px - 0.5, "%s, %s: a prompt of %s" % [where, what, row[0].size])
	parted += 1
	return seen


# --- the screens over the game

func menus() -> void:
	on(false)
	for panel in ["title", "settings", "custom", "practice"]:
		host.menu.open(panel)
		await pressed_well("menu " + panel, host.menu)
	host.menu.close()
	host.story.acquired = {}
	for id in host.story.artifacts:
		host.artifact.open(id)
		await pressed_well("paper " + id, host.artifact)
		host.artifact.close()
	host.choice.ask("hud.prompt.date", [{"text": "hud.prompt.gift", "vars": {"item": "prop.stick", "who": "Linh"}}, {"text": "hud.prompt.gift", "vars": {"item": "prop.bat", "who": "Linh"}}], func(_i): pass, {"vars": {"who": "Linh"}, "leave": "hud.prompt.leave"})
	await pressed_well("question", host.choice)
	host.choice.close()
	host.workshop.open()
	await pressed_well("workshop", host.workshop.screen)
	host.workshop.screen.close()
	host.card.show_bout(false, "arena.title", "fail.fight.title", "fail.fight.text", 3600.0)
	host.card.offers([["fail.retry", func(): pass], ["hud.prompt.leave", func(): pass]])
	await pressed_well("lost", host.card)
	host.card.dismiss()


## Everything that can be pressed on a screen: 44 points, not under the notch, not on each other, and what is off the picture lies in a list that a finger pulls.
func pressed_well(what: String, screen: Node) -> void:
	for i in 4: await process_frame
	var all := []
	for one in screen.find_children("*", "Control", true, false):
		if not (one is BaseButton or one is Range or one is LineEdit) or not one.is_visible_in_tree() or one is ScrollBar: continue
		if one is BaseButton and one.disabled and one.focus_mode == Control.FOCUS_NONE: continue
		var at: Rect2 = one.get_global_rect()
		var said: String = one.text if one is Button and one.text else str(one.name)
		var px: float = Kit.hand.px
		check(at.size.x >= LEAST * px - 0.5 and at.size.y >= LEAST * px - 0.5, "%s, %s: \"%s\" is only %s" % [where, what, said, at.size])
		var rolls: ScrollContainer = null
		var up: Node = one.get_parent()
		while up and up != screen:
			if up is ScrollContainer: rolls = up
			up = up.get_parent()
		var seen: Rect2 = at if not rolls else rolls.get_global_rect()
		check(free_room().grow(0.5).encloses(seen), "%s, %s: \"%s\" leaves the screen: %s of %s" % [where, what, said, seen, free_room()])
		if rolls: check(at.size.x <= seen.size.x + 0.5, "%s, %s: \"%s\" is wider than its list: %s in %s" % [where, what, said, at, seen])
		# Of what lies in a list only the part that can be seen now.
		at = at.intersection(seen)
		for other in all: if other[1].grow(-0.5).intersects(at): check(false, "%s, %s: \"%s\" lies on \"%s\"" % [where, what, said, other[0]])
		if at.has_area(): all.append([said, at])
	check(not all.is_empty(), "%s, %s: nothing to press" % [where, what])
	# Words that nobody can read, or that are cut off.
	for one in screen.find_children("*", "Label", true, false):
		if not one.is_visible_in_tree() or not one.text or one.get_script(): continue
		check(one.get_theme_font_size("font_size") >= 11, "%s, %s: \"%s\" has letters of %d" % [where, what, one.text.left(30), one.get_theme_font_size("font_size")])
	parted += 1
