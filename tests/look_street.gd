extends SceneTree
## Draws a fight in the middle of the town, played by a simple robot with the player's own keys.
##
##   sh tools/mac.sh draw OUT tests/look_street.gd -- --play --middle --at sapphire_court --waves 3,2 --who varsity_jock [--hour 17.4] [--helpers nam] [--style wing_chun] [--every 1.6] [--many 9] [--lang vi] [--size 1920x1080] [--first]
##   --first: as if it were the first fight, with the lessons on the keys
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const DT := 1.0 / 60
var game
var host
var view: SubViewport


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var said := func(flag: String, other: String) -> String: return args[args.find(flag) + 1] if args.has(flag) else other
	view = Capture.attach(root)
	var size: PackedStringArray = said.call("--size", "1280x720").split("x")
	view.size = Vector2i(int(size[0]), int(size[1]))
	view.handle_input_locally = true
	game = load("res://main.tscn").instantiate()
	view.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	for one in [host, host.hud, host.street]:
		one.set_process(false)
		one.set_physics_process(false)
	host.story.pending.clear()
	host.loc.set_language(said.call("--lang", "en"))
	if not args.has("--first"): for fact in ["shown.fight", "shown.styles"]: host.story.line.set_fact(fact)
	for fact in ["training.muay_thai.open", "training.wing_chun_1.open"]: host.story.line.set_fact(fact)
	game.hour = float(said.call("--hour", "17.0"))
	for place in said.call("--at", "sapphire_court").split(","):
		var ground: Array = host.ground(place)
		game.walker.place(game.town.footing.standing(Vector3(ground[0], 0, ground[1] + 3.0)))
		var street = host.street
		street.style = said.call("--style", "boxing")
		var how := {"ground": ground, "who": said.call("--who", "varsity_jock"), "waves": Array(said.call("--waves", "3").split(",")).map(func(n): return int(n)), "wind": 420.0,
			"title": "arena.title", "helpers": Array(said.call("--helpers", "").split(",", false))}
		if not street.fight(how):
			push_error("No fight at " + place)
			continue
		host.layout()
		game.hud.show_now(0.2)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		await film(place, float(said.call("--every", "1.6")), int(said.call("--many", "9")))
		street.stop()
	quit()


func film(place: String, every: float, many: int) -> void:
	var street = host.street
	var fight = street.host
	var next := 0.0
	var n := 0
	var shot := 0
	var shown := 0.8
	while shot < many and street.state == "fight":
		fight.player.wind = 100.0
		var edge := ""
		var move := Vector2.ZERO
		var due: float = fight.turns.due - fight.now() if fight.turns.active != null else INF
		if due < 0.25 and due > 0.05: edge = "dodge" if fight.turns.active.actor.next_blow.get("red", false) else "counter"
		elif fight.now() >= next:
			next = fight.now() + 0.4
			n += 1
			edge = "finish" if fight.fight.flow >= 8 else ["strike", "strike", "heavy", "strike", "grab", "heavy"][n % 6]
		var nearest = null
		for g in fight.standing():
			if nearest == null or g.global_position.distance_to(fight.player.global_position) < nearest.global_position.distance_to(fight.player.global_position): nearest = g
		if nearest and nearest.global_position.distance_to(fight.player.global_position) > 2.2 and edge != "dodge":
			var way: Vector3 = Basis(Vector3.UP, -street.yaw) * (nearest.global_position - fight.player.global_position).normalized()
			move = Vector2(way.x, -way.z)
		street.hands = {"move": move, "held": {}}
		if edge: street.press(edge)
		street._physics_process(DT)
		street._process(DT)
		host.hud._process(DT)
		await physics_frame
		if fight.now() < shown: continue
		shown = fight.now() + every
		# What the rest of the game puts on the screen by itself.
		game.hud.show_now(0.2)
		host.layout()
		for k in 4:
			host.present(0.03)
			game.light()
			await Capture.draw(self)
		var picture := view.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		picture.save_jpg(OS.get_environment("OUT").path_join("%s_%02d.jpg" % [place, shot]), 0.86)
		shot += 1
	print("Filmed ", place, ": ", shot, " pictures, ", fight.tally, ", ", street.state)
