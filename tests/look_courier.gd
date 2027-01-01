extends SceneTree
## The player with the borrowed vest, the lanyard and four iced Americanos before TechnoPark (M10): from all sides, in a walk and in the talk with the guard.
##   sh tools/mac.sh draw OUT tests/look_courier.gd -- --play --middle [--hour 15,20] [--hair crop,quiff] [--outfit uniform,haiau] [--only stand,walk,game,talk] [--before]
## `--before` draws the basketball kit and the tray with the badge on it, as the game had them until the review of release seven.
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Things := preload("res://place/things.gd")
const DT := 1.0 / 30.0
## Where the eye is in the frame of the player, where it looks, and the lens.
const EYES := {"front": [Vector3(0.0, 1.5, 1.9), Vector3(0, 1.22, 0.1), 38.0], "slant": [Vector3(1.15, 1.55, 1.45), Vector3(0, 1.2, 0.1), 38.0], "side": [Vector3(-1.9, 1.35, 0.15), Vector3(0, 1.2, 0.12), 38.0],
	"back": [Vector3(0.35, 1.6, -1.9), Vector3(0, 1.2, 0), 38.0], "chest": [Vector3(0.16, 1.56, 0.95), Vector3(0, 1.3, 0.1), 32.0], "above": [Vector3(-0.5, 2.2, 1.1), Vector3(0, 1.15, 0.2), 34.0], "whole": [Vector3(0.9, 1.2, 3.1), Vector3(0, 0.95, 0), 36.0]}
var game
var host
var view: SubViewport
var before := "--before" in OS.get_cmdline_user_args()


func _initialize() -> void: run.call_deferred()


func said(flag: String, other: String) -> PackedStringArray:
	var args := OS.get_cmdline_user_args()
	return (args[args.find(flag) + 1] if args.has(flag) else other).split(",")


func save(name: String) -> void:
	for i in 4: await Capture.draw(self)
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_png(OS.get_environment("OUT").path_join(name + ".png"))
	print("Drew ", name)


func go(seconds: float, move := Vector2.ZERO) -> void:
	game.hands = {"move": move, "run": false}
	for i in roundi(seconds / DT):
		game.think(DT)
		if before and host.story.outfit == "varsity_orange" and game.parts.shoulder.who and not game.parts.shoulder.who.has_meta("old"):
			game.parts.shoulder.who.set_meta("old", true)
			game.parts.shoulder.who.serve(Things.delivery(host.artifact))
		game.look_out(DT)
		game.parts.shoulder._process(DT)
		await process_frame


func eye(name: String) -> void:
	var at: Transform3D = Transform3D(Basis(Vector3.UP, game.walker.facing + PI), game.walker.body)
	game.camera.look_at_from_position(at * EYES[name][0], at * EYES[name][1])
	game.camera.fov = EYES[name][2]
	# The body is hidden for an eye in its back, and this one is none.
	for mesh: MeshInstance3D in game.parts.shoulder.who.figure.find_children("*", "MeshInstance3D", true, false): mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	game.seen_from(DT, game.camera)


func run() -> void:
	view = Capture.attach(root)
	view.size = Vector2i(1280, 960)
	view.handle_input_locally = true
	game = load("res://main.tscn").instantiate()
	view.add_child(game)
	for one in [game, game.sandbox, game.sandbox.hud]:
		one.set_process(false)
		one.set_physics_process(false)
	host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	for i in 60:
		host.present(DT)
		if host.cinema.playing(): host.cinema.skip()
		if host.card.showing(): host.card.dismiss()
		if not host.blocked(): break
	if game.state() != "foot": game.act("leave")
	game.hud.visible = false
	host.hud.visible = false
	var only := said("--only", "stand,walk,game,talk")
	var spot: Transform3D = host.scenes.frame("technopark_lobby")
	if not before:
		host.story.line.set_fact("m10.tray")
		host.story.acquired.technopark_badge = true
		host.story.inspected.technopark_badge = true
	for hour: String in said("--hour", "15"):
		for outfit: String in said("--outfit", "uniform"):
			for hair: String in said("--hair", "crop"):
				var name := "%s_%s_%sh" % [hair, outfit, hour] + ("_before" if before else "")
				game.hour = float(hour)
				host.story.trip.hour = float(hour)
				host.story.hair = hair
				host.story.outfit = "varsity_orange" if before else outfit
				host.player_holds("tray")
				game.light()
				game.walker.place(spot.origin)
				game.yaw = spot.basis.get_euler().y + PI
				game.pitch = -0.05
				game.camera.global_position = spot.origin + Vector3.UP * 2
				game.fill(spot.origin)
				await go(2.0)
				if "stand" in only:
					for side: String in EYES:
						eye(side)
						await save("%s_%s" % [name, side])
				if "game" in only:
					await go(1.0, Vector2(0, 1))
					game.seen_from(DT, game.camera)
					await save(name + "_game")
				if "walk" in only:
					# Steps in a walk and in a turn, for cloth that comes through other cloth.
					for i in 6:
						game.yaw += 0.35 if i > 2 else 0.0
						await go(0.2 if i else 0.8, Vector2(0, 1))
						eye(["side", "slant", "back", "front", "side", "back"][i])
						await save("%s_walk%d" % [name, i])
				if "talk" in only:
					view.size = Vector2i(1600, 900)
					host.hud.visible = true
					if host.scenes.talk(host.missions.says("m10/lobby"), host._where("technopark_lobby"), {}):
						host._filmed()
						Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
						game.fill(host.cinema.camera.global_position)
						var last := -1
						while host.scenes.playing():
							host.present(0.05)
							await process_frame
							if host.scenes.playing() and host.scenes._shot != last and host.cinema._time > 1.2:
								last = host.scenes._shot
								game.hour = float(hour)
								game.light()
								await save("%s_talk%d" % [name, last])
						host.scenes.abort()
					host.hud.visible = false
					view.size = Vector2i(1280, 960)
	quit()
