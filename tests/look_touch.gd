extends SceneTree
## Every state of the game under fingers, drawn as it stands on the glass: a phone, a phone with a notch and a tablet, by day and at night, in English and Vietnamese.
## Nobody touches anything here: tests/test_touch.gd does. What the pictures are for is looking at them.
##
##   sh tools/mac.sh draw OUT tests/look_touch.gd -- --play --cheap [--on phone,notch,tablet] [--lang en,vi] [--hour 9.5,21.5] [--only foot,fight]
const Screen := preload("res://addons/anka_world/interface/screen.gd")
const Kit := preload("res://ui/kit.gd")
const DT := 1.0 / 60.0
## Points, what is cut off, and how many pixels of a point are drawn.
const GLASS := {"phone": [Vector2i(844, 390), Vector4.ZERO, 2.0], "notch": [Vector2i(932, 430), Vector4(59, 0, 59, 21), 2.0], "tablet": [Vector2i(1180, 820), Vector4(0, 24, 0, 20), 1.0], "small": [Vector2i(667, 375), Vector4.ZERO, 2.0]}
const WORLD := ["foot", "near", "car", "fight", "scene", "talk", "card"]
const SCREENS := ["title", "menu", "settings", "custom", "practice", "paper", "chat", "table", "question", "answers", "workshop", "lost", "busted", "upright"]
var game
var host
var on := ""
var out := OS.get_environment("OUT")
var drawn := 0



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
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	host = game.sandbox
	host.set_process(false)
	game.hud.keys._set_device("touch")
	var only := said("--only", "")
	# The title as it stands before anybody has played.
	if not only or "title" in only: await everywhere("title", said("--hour", "9.5,21.5").slice(0, 1))
	host.menu.start_new_game.emit({"player_name": "Nguyễn Hoàng Phong", "outfit": "uniform", "hair": "crop"})
	# Nothing of this is saved.
	game.keep = Nowhere.new("user://look-touch")
	if not only or "scene" in only: await everywhere("scene", said("--hour", "9.5,21.5"))
	host.scenes.skip()
	host.story.pending.clear()
	for fact in ["sandbox.open", "shown.styles", "training.muay_thai.open", "training.wing_chun_1.open", "village.unlocked", "garage.custom_paint"]: host.story.line.set_fact(fact)
	for id in ["probation_notice", "gate_cam_slip", "group_chat_leak"]: host.story.acquired[id] = true
	if game.state() == "car": game.act("leave")
	if game.state() == "car": game.parts.driving.view({})
	var ground: Array = host.ground("sapphire_court")
	game.walker.place(game.town.footing.standing(Vector3(ground[0], 0, ground[1] + 3.0)))
	game.pitch = -0.05
	game.fill(game.walker.body)
	for state in WORLD + SCREENS:
		if state in ["scene", "title"] or only and state not in only: continue
		await everywhere(state, said("--hour", "9.5,21.5") if state in WORLD else said("--hour", "9.5,21.5").slice(0, 1))
	print("TOUCH PICTURES: %d" % drawn)
	quit()


func everywhere(state: String, hours: PackedStringArray) -> void:
	for hour in hours:
		game.hour = float(hour)
		if state not in ["title", "scene"]: host.story.trip.hour = float(hour)
		game.light()
		begin(state)
		await beat({"fight": 70, "scene": 150, "talk": 150}.get(state, 20), true)
		for name in said("--on", "phone,notch,tablet"):
			on = name
			fit(GLASS[name], state == "upright")
			for language in said("--lang", "en,vi"):
				host.loc.set_language(language)
				await beat(6)
				await shot("%s_%s_%s_%s" % [state, name, "day" if float(hour) < 18.0 else "night", language])
		end(state)


func fit(glass: Array, stands := false) -> void:
	var size := Vector2i(Vector2(glass[0]) * glass[2])
	if stands: size = Vector2i(size.y, size.x)
	host.fingers.density = glass[2]
	Screen.insets = glass[1]
	root.size = size
	DisplayServer.window_set_size(size)
	host.fingers.touch.refresh()
	host.fingers._fit()


# The game goes on as it is played, and the fingers lie still. A cutscene goes on with `films` only, and then waits for its pictures.
func beat(many: int, films := false) -> void:
	for i in many:
		if not paused:
			if not host.blocked() or host.street.state: game.think(DT)
			if not host.blocked(): host.tick(DT)
			host.present(DT if films or not host.scenes.playing() or i < 2 else 0.0)
			if not host.street.state and not host.scenes.playing(): game.look_out(DT)
			if not host.blocked() or host.street.state: host.layout()
			game.hud._since = 1.0
			game.hud.show_now(DT)
		await process_frame


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	# The part that nobody sees, dark.
	var glass: Array = GLASS[on]
	if glass[1].x > 0.0 and not name.begins_with("upright"):
		var px: float = glass[2]
		for side in [0, 1]: image.fill_rect(Rect2i(0 if side == 0 else image.get_width() - int(34 * px), int(image.get_height() * 0.5 - 62 * px), int(34 * px), int(124 * px)), Color.BLACK)
		image.fill_rect(Rect2i(int(image.get_width() * 0.5 - 70 * px), image.get_height() - int(8 * px), int(140 * px), int(5 * px)), Color(0.85, 0.85, 0.85))
	image.save_jpg(out.path_join(name + ".jpg"), 0.88)
	drawn += 1


# --- the states

func begin(state: String) -> void:
	var at: Vector3 = host.position()
	match state:
		"near":
			host.spots.offer("x", at + Vector3(0, 0, -2), 4.0, "hud.prompt.talk", func(): pass, {"who": "Linh"})
			host.hud.say(line(), 900.0)
		"car":
			var road: Dictionary = game.traffic.net.nearest(at)
			if road: game.ride.set_down(Transform3D(Basis.IDENTITY, road.at if road.has("at") else at))
			game.ride.enter()
		"fight":
			host.street.style = "boxing"
			if not host.street.fight({"ground": host.ground("sapphire_court"), "who": "varsity_jock", "waves": [3], "wind": 420.0, "title": "arena.title"}): push_error("no fight")
		"talk": host.converse([line()], "", {}, {})
		"card": host.card.show_mission_complete(JSON.parse_string(FileAccess.get_file_as_string("res://story/missions.json")).missions[1], {"vnd": 250000, "flow": 3}, 900.0)
		"title", "menu":
			if state == "menu": host.title(true)
		"settings", "custom", "practice":
			host.title(true)
			host.menu.show_panel(state)
		"paper": host.artifact.open("probation_notice")
		"chat": host.artifact.open("group_chat_leak")
		"table": host.artifact.open("gate_cam_slip")
		"question": host.choice.ask("hud.prompt.date", two(3), func(_i): pass, {"vars": {"who": "Linh"}, "over": "train.title", "leave": "hud.prompt.leave"})
		"answers": host.choice.ask("hud.prompt.date", two(6), func(_i): pass, {"vars": {"who": "Linh"}, "over": "train.title", "leave": "hud.prompt.leave", "seconds": 900.0})
		"workshop": host.workshop.open()
		"lost":
			host.card.show_bout(false, "arena.title", "fail.fight.title", "fail.fight.text", 3600.0)
			host.card.offers([["fail.retry", func(): pass], ["hud.prompt.leave", func(): pass]])
		"busted": host.card.show_busted("bql", 100000, 900.0)


func end(state: String) -> void:
	host.spots.drop("x")
	host.hud.hush()
	match state:
		"car":
			game.act("leave")
			if game.state() == "car": push_error("does not get off")
		"fight": host.street.stop()
		"talk": host.scenes.skip()
		"card", "lost", "busted": while host.card.showing(): host.card.dismiss()
		"menu", "settings", "custom", "practice":
			host.menu.close()
			host._ui(false)
		"paper", "chat", "table": host.artifact.close()
		"question", "answers": host.choice.close()
		"workshop": host.workshop.screen.close()
		"upright": paused = false
	host.story.pending.clear()
	if host.scenes.playing() and state != "scene": host.scenes.skip()


func two(many: int) -> Array:
	var out_ := []
	for item in ["milk_tea", "vinyl_record", "polaroid", "sketchbook", "photo_book", "lucky_charm"].slice(0, many):
		out_.append({"text": "hud.prompt.gift", "vars": {"item": "item." + item if host.loc._ui.en.has("item." + item) else "prop.stick", "who": "Linh"}})
	return out_


func line() -> Dictionary:
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://story/dialogues_act1.json")).scenes.values().filter(func(s): return s is Array)[0] if FileAccess.file_exists("res://story/dialogues_act1.json") else []
	return rows[0] if rows else {"who": "linh", "en": "", "vi": ""}
