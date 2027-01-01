extends SceneTree
## One step of the story as the player has it: waiting people from the camera of the game, each shot of its talk, and its fight, played by a simple robot.
##   sh tools/mac.sh draw OUT tests/look_story_step.gd -- --play --middle --stop 9 --step brawl_vinuni [--hour 15,21] [--only wait,talk,fight] [--many 6] [--name before]
## `--gap` is how far from the goal the player waits, `--side` by how many degrees round it, both as seen from the camera side of its stage.
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const DT := 1.0 / 30.0
var game
var host
var view: SubViewport
var hour := 15.0
var _lit := -1.0


func _initialize() -> void: run.call_deferred()


func said(flag: String, other := "") -> String:
	var args := OS.get_cmdline_user_args()
	return args[args.find(flag) + 1] if args.has(flag) else other


func save(name: String, settle := 6) -> void:
	# The light of a new sky comes in over some ten pictures, and begins anew whenever the hour is set.
	var fresh := hour != _lit
	_lit = hour
	for i in settle + (16 if fresh else 0):
		if i < 3:
			game.hour = hour
			game.light()
		await Capture.draw(self)
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_png(OS.get_environment("OUT").path_join(name + ".png"))
	print("Drew ", name)


func run() -> void:
	view = Capture.attach(root)
	view.size = Vector2i(1600, 900)
	view.handle_input_locally = true
	game = load("res://main.tscn").instantiate()
	view.add_child(game)
	for one in [game, game.sandbox, game.sandbox.hud, game.sandbox.street]:
		one.set_process(false)
		one.set_physics_process(false)
	host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	for fact in ["shown.fight", "shown.styles"]: host.story.line.set_fact(fact)
	jump(int(said("--stop", "9")), said("--step"))
	for i in 400:
		settle()
		if not host.blocked(): break
	if game.state() != "foot": game.act("leave")
	var only := said("--only", "wait,talk,fight").split(",")
	var hours := said("--hour", "15").split(",")
	var name := said("--name", "step")
	game.walker.place(Vector3(0, 0, 0))
	hour = float(hours[0])
	for i in 4: tick()
	var goal: Vector3 = host.missions.goal()
	print("Goal ", goal, " step ", host.story.line.current_step_key())
	if "wait" in only:
		var way := deg_to_rad(float(said("--side", "0")))
		var from := goal + Vector3(sin(way), 0, cos(way)) * float(said("--gap", "11.5"))
		game.walker.place(game.town.footing.standing(from))
		game.yaw = atan2(-(goal - from).x, -(goal - from).z)
		game.pitch = -0.08
		game.camera.global_position = from + Vector3.UP * 2
		game.fill(from)
		for i in 40: await move()
		for h in hours:
			hour = float(h)
			game.seen_from(DT, game.camera)
			await save("%s_wait_%s" % [name, h], 10)
	# Into the talk, and through its shots at every hour.
	game.walker.place(goal + Vector3(0.0, 0, 1.0))
	for i in 20:
		if host.scenes.playing(): break
		tick()
		await process_frame
	if host.scenes.playing():
		game.fill(host.cinema.camera.global_position)
		var last := -1
		while host.scenes.playing():
			host.present(0.05)
			await process_frame
			if "talk" in only and host.scenes.playing() and host.scenes._shot != last and host.cinema._time > 1.2:
				last = host.scenes._shot
				for h in hours:
					hour = float(h)
					host.hud.visible = true
					await save("%s_talk%d_%s" % [name, last, h], 5)
			if "talk" not in only: host.scenes.skip()
	if "fight" in only:
		var until := Time.get_ticks_msec() + 20000
		while Time.get_ticks_msec() < until:
			if host.street.state == "fight": break
			if not host.street.gathers(): tick()
			await process_frame
		if host.street.state == "fight": await film(name, hours, float(said("--every", "1.6")), int(said("--many", "6")))
		else: print("No fight")
	quit()


func settle() -> void:
	host.present(DT)
	if host.scenes.playing(): host.scenes.skip()
	if host.card.showing(): host.card.dismiss()
	if host.artifact.visible: host.artifact.close()


func tick() -> void:
	settle()
	if not host.blocked(): host.tick(0.1)


func move() -> void:
	game.hands = {"move": Vector2.ZERO, "run": false}
	game.think(DT)
	game.look_out(DT)
	game.parts.shoulder._process(DT)
	host.missions.tick(DT)
	await process_frame


# Straight to one step, with everything before it done.
func jump(n: int, step: String) -> void:
	var line = host.story.line
	for i in n + 1:
		var stop: Dictionary = line.stops[i]
		line.set_fact("begun." + stop.id)
		for one in stop.steps:
			if i == n and one.id == step: break
			line.done_steps[stop.id + "/" + one.id] = true
		if i < n:
			line.done_stops[stop.id] = true
			line.apply(stop.payout)
	if step == "swap_usb":
		line.set_fact("m10.tray")
		host.story.acquired.technopark_badge = true
		host.story.inspected.technopark_badge = true
		host.story.outfit = "uniform"
	host.story.pending.clear()
	host.story._begin(line.stops[n].id)
	host.story.pending.clear()


func film(name: String, hours: PackedStringArray, every: float, many: int) -> void:
	var street = host.street
	var fight = street.host
	var next := 0.0
	var n := 0
	var shot := 0
	var shown := 0.8
	while shot < many and street.state == "fight":
		fight.player.wind = 100.0
		var edge := ""
		var go := Vector2.ZERO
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
			go = Vector2(way.x, -way.z)
		street.hands = {"move": go, "held": {}}
		if edge: street.press(edge)
		street._physics_process(1.0 / 60)
		street._process(1.0 / 60)
		host.hud._process(1.0 / 60)
		await physics_frame
		if fight.now() < shown: continue
		shown = fight.now() + every
		game.hud.show_now(0.2)
		host.layout()
		hour = float(hours[shot % hours.size()])
		for k in 4:
			host.present(0.03)
			if k < 3: await Capture.draw(self)
			else: await save("%s_fight%d_%s" % [name, shot, hours[shot % hours.size()]], 1)
		shot += 1
