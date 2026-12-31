extends SceneTree
const Guards := preload("res://place/guards.gd")
const Watch := preload("res://tests/test_sandbox_host.gd").Watch
const DT := 1.0 / 60
var watch := Watch.new()
var game
var guards := Guards.new()
var heat
var feet

class Host extends Node:
	var main
	var _wardrobe := preload("res://place/wardrobe.gd").new()
	var story := preload("res://place/story.gd").new()
	var heat := preload("res://place/heat.gd").new(story)
	func position() -> Vector3: return main.walker.body
	func _exit_tree() -> void: preload("res://place/wardrobe.gd").forget()


class Fixture extends "res://main.gd":
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)
		clock = Clock.new()
		hour = 12
		camera = Camera3D.new()
		add_child(camera)
		town = Town.new()
		add_child(town)
		town.open("res://data/town")
		var solids: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/furniture_solids.json"))
		town.footing.furnish(solids.boxes, solids.rounds)
		traffic.setup(town.network())
		traffic.ground = town.footing
		walker.setup(town.footing)
		sandbox = Host.new()
		sandbox.main = self
		add_child(sandbox)


func _initialize() -> void:
	OS.add_logger(watch)
	run.call_deferred()


func check(ok: bool, why: String) -> void:
	if not ok: push_error(why)


func run() -> void:
	game = Fixture.new()
	root.add_child(game)
	game.sandbox.add_child(guards)
	guards.setup(game.sandbox)
	heat = guards.heat
	feet = guards.feet
	var args := OS.get_cmdline_user_args()
	var only := args[args.find("--only") + 1] if args.has("--only") else ""
	for part in ["grab"]:
		if only and only != part: continue
		print("Guard test ", part)
		call(part)
		guards.clear()
		heat.search.capture()
		check(guards.get_child_count() == 0, "clear")
	game.free()
	await process_frame
	OS.remove_logger(watch)
	print("Guard errors ", watch.errors)
	quit(int(watch.errors > 0))


func post() -> Dictionary:
	var at: Vector3 = feet.standing(Vector3(-471, 0, 32), Guards.RADIUS)
	game.walker.place(at + Vector3.FORWARD * 6)
	game.camera.position = game.walker.body + Vector3.UP
	guards.tick(DT)
	check(guards.people.size() == 1, "one guard")
	return guards.people.front()


func grab() -> void:
	var row := post()
	var at: Vector3 = game.walker.body
	print("Post ", row.at, " player ", at)
	check(guards.sees(at) and not guards.tick(DT).seen, "open sight without heat")
	heat.report_offence("jack_scooter", at, guards.sees(at), "uniform", 0)
	check(not guards.tick(DT).seen, "identification delay")
	var held := 0.0
	for i in 360:
		var state := guards.tick(DT)
		if state.seen and state.gap < 2: held += DT
		else: held = 0
		if held >= heat.rules.grab_seconds: break
	check(held >= heat.rules.grab_seconds, "grab in reach")
