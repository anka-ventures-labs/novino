extends SceneTree
## The VinBus from stop to stop as pictures: the stop, the list, the bus at the kerb and the arrival.
##   sh tools/mac.sh draw OUT tests/look_bus.gd -- --play --middle [--on desk,phone] [--lang en,vi] [--only day,night,list,goalless,refused,ride] [--from 0] [--to 24]
const Screen := preload("res://addons/anka_world/interface/screen.gd")
const DT := 1.0 / 60.0
const PHONE := Vector2i(874, 402)
var game
var host
var bus
var out := OS.get_environment("OUT")
var on := "desk"


class Nowhere extends "res://addons/anka_world/interface/keep.gd":
	func write(_slot: String, _data: Dictionary) -> bool: return true


func _initialize() -> void: run.call_deferred()


func said(name: String, usual: String) -> PackedStringArray:
	var args := OS.get_cmdline_user_args()
	return (args[args.find(name) + 1] if args.has(name) else usual).split(",", false)


func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.borderless = true
	root.position = Vector2i.ZERO
	size_to(Vector2i(1280, 720))
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	host = game.sandbox
	bus = host.bus
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	game.keep = Nowhere.new("user://look-bus")
	host.scenes.skip()
	var line = host.story.line
	# The café of M2 is the goal.
	for stop in line.stops.slice(0, 2):
		line.set_fact("begun." + stop.id)
		line.done_stops[stop.id] = true
		for step in stop.steps: line.done_steps[stop.id + "/" + step.id] = true
	host.story._begin(line.stops[2].id)
	host.story.pending.clear()
	for i in 3:
		host.tick(DT)
		while host.card.showing(): host.card.dismiss()
	host.hud.hush()
	if game.state() == "car": game.act("leave")
	game.hud.keys._set_device("keys")
	var from := int(said("--from", "0")[0])
	var to := int(said("--to", "24")[0])
	var only := said("--only", "day,night,list,goalless,refused,ride")
	for glass in said("--on", "desk,phone"):
		on = glass
		if glass == "phone":
			host.fingers.density = 2.0
			size_to(PHONE * 2)
			game.hud.keys._set_device("touch")
			host.fingers._fit()
		for part in only:
			for lang in said("--lang", "en,vi") if part in ["list", "goalless"] else said("--lang", "en,vi").slice(0, 1):
				host.loc.set_language(lang)
				if glass == "phone" and part in ["night", "ride"] : continue
				clock(21.3 if part == "night" else 9.5)
				if bus.nearest != from or bus.gap > 20.0 or part in ["day", "night"]: await stands(from)
				await call(part, to, lang)
	print("BUS PICTURES")
	quit()


func size_to(size: Vector2i) -> void:
	root.size = size
	DisplayServer.window_set_size(size)


func clock(hour: float) -> void:
	game.hour = hour
	host.story.trip.hour = hour
	game.light()


func stands(i: int) -> void:
	game.walker.place(bus.stand(i))
	bus._look = 0.0
	bus._faces_out(i)
	game.parts.shoulder.resume()
	game.fill(game.walker.body)
	await beat(30)


func beat(many: int) -> void:
	for i in many:
		if game.load_curtain.busy or bus.riding:
			if not game.load_curtain.busy: bus.present(DT)
		else:
			if not host.blocked():
				game.think(DT)
				host.tick(DT)
			host.present(DT)
			game.look_out(DT)
			host.layout()
			game.seen_from(DT, game.camera)
			game.hud._since = 1.0
			game.hud.show_now(DT)
		await process_frame


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_jpg(out.path_join("%s_%s.jpg" % [on, name]), 0.86)


func day(_to: int, _lang: String) -> void:
	await shot("stop_day")
	# From some steps away, with the plate and no prompt.
	game.walker.place(bus._beside(bus.stops[bus.nearest], -13.0, bus.kerb(bus.nearest) + 1.6))
	await beat(40)
	await shot("stop_day_far")
	await stands(bus.nearest)


func night(_to: int, _lang: String) -> void: await shot("stop_night")


func list(_to: int, lang: String) -> void:
	bus.open()
	await beat(20)
	await shot("list_" + lang)
	if lang == "en":
		bus.screen._show(bus.screen._now.rows[6].stop)
		bus.screen._roll.scroll_vertical = 260
		await beat(5)
		await shot("list_other_" + lang)
	bus.screen._since = 1.0
	bus.screen._choose(-1)
	await beat(3)


# Between two missions: no goal.
func goalless(_to: int, lang: String) -> void:
	if lang != "en": return
	bus.screen.ask(bus.nearest, bus.choices(bus.nearest, Vector3.INF), Vector3.INF, func(_i): pass)
	host._ui(true)
	await beat(10)
	await shot("list_free")
	bus.screen._since = 1.0
	bus.screen._choose(-1)


func refused(_to: int, _lang: String) -> void:
	host.missions.stars(1)
	bus.open()
	await beat(20)
	await shot("refused")
	host.heat.search.capture()
	host.heat._sync("")
	host.guards.clear()
	await beat(3)


func ride(to: int, _lang: String) -> void:
	var began := Time.get_ticks_msec()
	bus.ride_to(to)
	while game.load_curtain.busy: await process_frame
	await beat(14)
	await shot("ride_1")
	await beat(45)
	await shot("ride_2")
	while bus.riding: await beat(1)
	print("at the other end after %.1f s, %.1f of them seen" % [(Time.get_ticks_msec() - began) / 1000.0, bus.took])
	await beat(2)
	await shot("ride_3_arrives")
	await beat(100)
	await shot("ride_4")
	await beat(130)
	await shot("ride_5")
	await beat(200)
	await shot("ride_6")
