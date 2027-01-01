extends SceneTree
# A saved game is put in over several pictures behind the curtain. Nobody plays meanwhile, whoever quits in the middle keeps a whole game, and the curtain opens even if
# something never comes. The first cut from the title goes behind the same curtain. Without a screen:
#   sh tools/mac.sh test tests/test_load.gd -- --play --cheap --test-fade

const Main := preload("res://main.gd")
const Parked := preload("res://addons/anka_world/streets/parked.gd")
const SAVES := "user://test-load"
const EAST := Vector3(1206, 0, 103)
var bad := 0
var game


class Stuck extends Parked:
	func follow(_eye: Vector3, _at_once := false) -> bool:
		_new = true
		return false


func _initialize() -> void: run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1


func open() -> void:
	for i in 3000:
		if not game.load_curtain.busy: return
		await process_frame
	check(false, "the curtain opens")


func run() -> void:
	for slot in ["hand", "hand.old", "auto", "auto.old"]: DirAccess.remove_absolute(SAVES + "." + slot)
	game = Main.new()
	game.saves = SAVES
	root.add_child(game)
	check(game.load_curtain != null, "the test has a curtain")
	# From the living title, with a second click and Escape while it fades.
	for i in 3: await process_frame
	var host = game.sandbox
	check(host.menu.visible and host.vista.now == "title", "the title stands")
	var senior := {"player_name": "Phong", "outfit": "uniform", "hair": "crop"}
	host.menu.start_new_game.emit(senior)
	check(game.load_curtain.busy and not host._been, "the street waits for the dark")
	host.menu.start_new_game.emit(senior)
	host.menu.continue_game.emit()
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	root.push_input(escape)
	game.act("menu")
	check(not host.scenes.playing() and not host.menu.visible, "nothing begins before the cut")
	await open()
	check(host._been and host.vista.now == "" and not host.menu.visible and host.started, "the title is left")
	check(host.scenes.playing() and root.get_camera_3d() == host.cinema.camera, "and the curtain opens on the opening film")
	host.scenes.abort()
	game.sandbox.story.pending.clear()
	game.ride.seated = false
	var home: Vector3 = game.walker.body
	var there: Vector3 = game.town.footing.standing(EAST)
	var save: Dictionary = game.snapshot()
	save.at = there
	save.hour = 21.0
	save.novino = save.novino.duplicate(true)
	save.novino.now_s = 5000.0
	check(game.keep.write("hand", save), "a game is saved in the east")

	# The window is closed in every picture of the load.
	var reach: float = game.town.reach
	game.act("load")
	check(game.load_curtain.busy and game.sandbox.blocked(), "nobody plays behind the curtain")
	var halves := 0
	var was := 0
	var now := 0
	var ticks := 0.0
	while game.load_curtain.busy:
		game.act("load")
		game.autosave()
		var kept: Dictionary = game.keep.read("auto")
		var old_place: bool = kept.at.distance_to(home) < 2.0
		var old_story: bool = kept.novino.now_s < 4000.0
		if old_place != old_story: halves += 1
		elif old_place: was += 1
		else: now += 1
		if not old_story: ticks = maxf(ticks, game.sandbox.now_s)
		if not root.disable_3d and game.town.reach != reach: check(false, "the town stays cut short")
		await process_frame
	check(halves == 0 and was > 0 and now > 0, "quitting keeps the old game or the new one: %d, %d, half of each %d" % [was, now, halves])
	check(is_equal_approx(ticks, 5000.0), "no time passes behind the curtain: %.2f s" % (ticks - 5000.0))
	check(game.walker.body.distance_to(there) < 2.0 and not root.disable_3d and game.town.reach == reach and game._incoming.is_empty(), "the saved game is there, and drawn")
	check(game.town.complete_near(game.walker.body, game.NEAR), "so is the town round it")

	# One part never gets ready.
	var life = game.parts.life
	var real = life.parked
	var stuck := Stuck.new()
	stuck.setup(game.traffic.net, game.town.footing, 7, {}, [])
	life.parked = stuck
	game.latest = 1.0
	game.act("load")
	await open()
	var took: float = game.load_seconds
	check(took > 1.0 and took < 5.0 and not root.disable_3d and game.town.reach == reach, "the curtain opens without it after %.1f s" % took)
	check(not game.sandbox.blocked(), "and the player can go on")
	life.parked = real
	game.latest = game.LATEST
	game.act("load")
	await open()
	check(game.walker.body.distance_to(there) < 2.0, "the next load is whole again")
	print("BAD: %d" % bad if bad else "LOAD OK")
	quit(1 if bad else 0)
