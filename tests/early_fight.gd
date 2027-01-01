extends SceneTree
# A fight that is called before its people are ready: in the first second after the title, and right after another fight. No picture may be held for it, nobody is made late or seen half made,
# and it begins soon. Ends with EARLY FIGHT OK.
#   sh tools/mac.sh test tests/early_fight.gd [-- --at-once]
#   sh tools/mac.sh draw OUT tests/early_fight.gd -- --middle [--at-once]        also says how long the pictures took
# --at-once: as it was before street.gather(): everybody is made in the picture in which the fight begins. Fails.

## Milliseconds that the game itself may spend on the fight in one picture. A machine that does something else as well takes up to twice as long as it should.
const MOST := 60.0
const SOON := 3.0
var main
var host
var street
var wrong := 0
var _pictures := []
var _last := 0
var _drawn := DisplayServer.get_name() != "headless"


func _initialize() -> void: run.call_deferred()


func check(ok: bool, what: String) -> void:
	if ok: return
	wrong += 1
	print("FAIL ", what)


func picture() -> void:
	if _drawn: await RenderingServer.frame_post_draw
	else: await process_frame
	var now := Time.get_ticks_usec()
	if _last: _pictures.append((now - _last) / 1000.0)
	_last = now


func run() -> void:
	create_timer(100.0).timeout.connect(func(): print("FAIL it takes too long"); quit(1))
	main = load("res://main.tscn").instantiate()
	main.saves = "user://test-early-fight"
	main.tree_entered.connect(func(): current_scene = main)
	root.add_child(main)
	main.keep = null
	if _drawn: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	host = main.sandbox
	street = host.street
	street.patient = not OS.get_cmdline_user_args().has("--at-once")
	main.set_process(false)
	main.set_physics_process(false)
	# The title is clicked away at once.
	for i in 6:
		host.present(1 / 30.0)
		await picture()
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	main.hour = 9.0
	var line = host.story.line
	for fact in ["sandbox.open", "shown.fight", "shown.styles"]: line.set_fact(fact)
	var ground: Array = host.ground("sapphire_court")
	main.walker.place(main.town.footing.standing(Vector3(ground[0], 0, ground[1] + 3.0)))
	main.look_out(0.0)
	main.fill(main.camera.global_position)
	await picture()
	await goes(4)
	# The story's way in, with people who stand there and are hidden when the fight has them.
	await fight("in the first second", {"ground": ground, "who": "varsity_jock", "waves": [3], "wind": 420.0})
	await fight("right after another", {"ground": ground, "waves": [["bql_guard", "bql_guard", "haiau_rider", "villa_prefect"]], "wind": 420.0})
	await challenge()
	if wrong == 0: print("EARLY FIGHT OK")
	quit(0 if wrong == 0 else 1)


# The game as it runs.
func goes(n: int) -> void:
	for i in n:
		one()
		await picture()


func one() -> void:
	if host.blocked(): host.present(1 / 30.0)
	else:
		main.think(1 / 30.0)
		host.tick(1 / 30.0)
		main.advance(1 / 30.0)


func fight(what: String, how: Dictionary) -> void:
	var missions = host.missions
	# The step that the story is at sets up its people with the first tick, and clears away whatever was there.
	one()
	var stand_in = missions.person("trang", host.position() + Vector3(4, 0, 0), host.position())
	stand_in.hide()
	await begins(what, func(): missions.fight(missions._run, how), func(): return stand_in.visible)
	check(not stand_in.visible, what + ": whoever stood there is still there")
	# The step is over, and with it the fight.
	missions.clear()
	street._end(false)
	host.card.dismiss()
	await goes(2)
	_last = 0


# The player strikes at somebody who walks by, as with the mouse.
func challenge() -> void:
	host.missions.on_foot()
	var there: Vector3 = host.position() + Vector3.FORWARD.rotated(Vector3.UP, main.yaw) * 1.8
	host.guards._add("", there)
	var target = host.guards.people[-1]
	target.who = "vinuni_bro"
	check(not host.blocked() and not host.falling() and main.state() == "foot", "the street is not free: blocked %s, %s" % [host.blocked(), main.state()])
	await begins("a blow in the street", func(): street._dares(target), func(): return target in host.guards.people)
	check(street.host and street.host.rivals.size() == 1, "one rival")
	street._end(false)


func begins(what: String, calls: Callable, stands: Callable) -> void:
	_pictures = []
	_last = 0
	await goes(3)
	_pictures = []
	var from := Time.get_ticks_usec()
	calls.call()
	var longest := (Time.get_ticks_usec() - from) / 1000.0
	var steps := 0
	while not street.state and Time.get_ticks_usec() - from < 6e6:
		check(stands.call(), what + ": nobody stands there and there is no fight yet")
		if street.soon: check(not street.soon.visible, what + ": they are seen before the fight")
		one()
		await picture()
		steps += 1
		longest = maxf(longest, street.spent)
	var after := (Time.get_ticks_usec() - from) / 1e6
	check(street.state == "fight", what + ": no fight")
	if street.state != "fight": return
	check(street.host.late == 0, "%s: %d were made late" % [what, street.host.late])
	check(after < SOON, "%s: it began after %.1f s" % [what, after])
	check(longest < MOST, "%s: it took %.0f ms of one picture" % [what, longest])
	for who in [street.host.player] + street.host.rivals: check(who.visible and who.player and who.footwork, what + ": half made")
	var until := _pictures.size()
	await goes(20)
	print("%s: began after %.2f s and %d pictures, at most %.0f ms of the game's own in one%s" % [what, after, steps, longest,
		". Longest pictures until then %s, after it %s" % [worst(_pictures.slice(0, until)), worst(_pictures.slice(until))] if _drawn else ""])


func worst(all: Array) -> String:
	all.sort()
	all.reverse()
	return "%s (middle %.0f)" % [", ".join(all.slice(0, 4).map(func(ms): return "%.0f" % ms)), all[all.size() / 2] if all else 0.0]
