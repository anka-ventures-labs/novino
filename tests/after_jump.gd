extends "res://tests/look_first.gd"
# After a jump across the town nobody waits for the rest of it to come in, and nobody stands in an unfinished place.
#   sh tools/mac.sh draw OUT tests/after_jump.gd -- --middle      with a clock on our own steps. Without a screen (test) only what is there is looked at, since reading back a mesh costs nothing there
#   --fast: a ride through the town at 36 m/s as well.  --pictures: only saves pictures of the first second after a jump that nothing hides, at four places

const LOOKS := {"s1": Vector3(0, 0, 60), "villas": Vector3(780, 0, 246), "west": Vector3(-640, 0, 44), "east": Vector3(1206, 0, 103)}
const TO := [Vector3(780, 0, 246), Vector3(-640, 0, 44), Vector3(1206, 0, 103)]
## Milliseconds that a picture in which something comes in may be longer than one in which nothing does.
const LONGER := 12.0
## Seconds that a jump may hold which has no card to hide behind.
const HOLDS := 1.0

var failed := 0
# [took in all, the town's part, blocks that came] of each picture.
var _rows := []
var _steps := {}
var _at := 0


class Kept:
	extends "res://addons/anka_world/interface/keep.gd"
	var save := {}
	func _init() -> void: pass
	func read(_name: String, _or := {}) -> Dictionary: return save
	func write(_name: String, _what: Dictionary) -> bool: return true


func check(good: bool, what: String) -> void:
	if good: return
	failed += 1
	print("FAIL ", what)


func run() -> void:
	create_timer(100.0).timeout.connect(func(): print("FAIL too long"); quit(1))
	var drawn := DisplayServer.get_name() != "headless"
	main = load("res://main.tscn").instantiate()
	main.tree_entered.connect(func(): current_scene = main)
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.keep = null
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in 60:
		main.sandbox.present(1 / 30.0)
		await one()
	main.sandbox.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	main.sandbox.story.pending.clear()
	main.hour = 9.0
	if main.ride.seated: main.parts.driving.act("leave")
	var hulls = main.parts.driving.hulls
	for i in 240:
		whole()
		await one()
		if i > 30 and (not hulls.has_method("prepared") or hulls.prepared()): break
	check(hulls.has_method("prepared") and hulls.prepared(), "the cars' bodies are not ready")
	if "--pictures" in OS.get_cmdline_user_args():
		await looks()
		quit()
		return
	# To a place, as a mission or a scene does it: one picture is the jump, and the town comes in behind it.
	for to: Vector3 in TO.slice(0, 2):
		main.walker.place(main.town.footing.standing(to))
		_rows = []
		for i in 150:
			whole()
			await one()
			if i == 30: check(_body_under(), "%s: nothing to fall on after a second" % to)
			if i > 20 and main.town.complete(main.camera.global_position): break
		check(main.town.complete(main.camera.global_position), "%s: the town never comes to an end" % to)
		if drawn: judge(str(to))
	print("memory %.0f MB, on the card %.0f MB" % [OS.get_static_memory_usage() / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6])
	# A saved game far away.
	var save: Dictionary = main.snapshot()
	save.at = main.town.footing.standing(TO[2])
	main.walker.facing = save.yaw + 1.0
	var kept := Kept.new()
	kept.save = save
	main.keep = kept
	var before := Time.get_ticks_usec()
	main.act("load")
	var held := (Time.get_ticks_usec() - before) / 1e6
	if main.load_curtain:
		check(main.load_curtain.busy, "curtain closes before restore")
		var covered := false
		var last := before
		var peak := 0.0
		var frames := 0
		while main.load_curtain.busy:
			if main.load_curtain.color.a >= 0.999: covered = true
			await process_frame
			var now := Time.get_ticks_usec()
			peak = maxf(peak, (now - last) / 1000.0)
			frames += 1
			last = now
		print("Loading with both fades took %d frames, longest %.2f ms" % [frames, peak])
		if drawn: check(peak <= 100.0, "load held a picture for %.2f ms" % peak)
		check(covered and not main.load_curtain.visible, "opaque frame and return to play")
		held = main.load_seconds
	main.keep = null
	check(is_zero_approx(angle_difference(main.parts.shoulder.who.rotation.y, save.yaw)), "the body faces the saved direction")
	check(main.walker.body.distance_to(save.at) < 2.0, "the saved game is somewhere else")
	check(main.town.complete_near(main.walker.body, 300.0), "a saved game begins in an unfinished place")
	if drawn:
		print("preparing the save took %.2f s" % held)
		check(held < HOLDS, "loading takes %.2f s" % held)
	var near := {}
	for id: String in main.town.shown: if main.town.distance(id, main.walker.body) < 300.0: near[id] = true
	_rows = []
	for i in 90:
		whole()
		await one()
		for id: String in main.town.shown: if not near.has(id) and main.town.distance(id, main.walker.body) < 290.0: check(false, "%s comes in near by" % id)
	if drawn: judge("the saved game")
	if "--fast" in OS.get_cmdline_user_args():
		var at := Vector3(-640, 0, 44)
		main.walker.place(main.town.footing.standing(at))
		main.fill(at)
		_rows = []
		for i in 400:
			at += Vector3(1.2, 0, 0.12)
			var y: float = main.town.footing.floor_height_at(at)
			main.walker.place(Vector3(at.x, 0.0 if is_nan(y) else y, at.z))
			whole()
			await one()
		if drawn: judge("a fast ride")
	if failed == 0: print("AFTER JUMP OK, after %d s" % (Time.get_ticks_msec() / 1000))
	quit(mini(failed, 1))


func looks() -> void:
	var names := LOOKS.keys()
	# From far away each time, as by a saved game.
	names.reverse()
	for name: String in names:
		main.walker.place(main.town.footing.standing(LOOKS[name]))
		main.arrive(main.walker.body)
		for i in 40:
			whole()
			await picture()
			if i in [1, 8, 20, 39]: root.get_texture().get_image().save_jpg(OS.get_environment("OUT").path_join("%s_%02d.jpg" % [name, i]), 0.9)


func one() -> void:
	if DisplayServer.get_name() == "headless": await process_frame
	else: await picture()


func _body_under() -> bool:
	var solid = main.town.solid_roads
	for id: String in main.town.shown:
		if main.town.distance(id, main.walker.body) > 1.0: continue
		if not is_instance_valid(solid.bodies.get(id)) or not solid.bodies[id].is_inside_tree(): return false
	return true


# One picture of the game as main.gd makes it, with a clock.
func whole() -> void:
	var from := Time.get_ticks_usec()
	_at = from
	_steps = {}
	for name: String in main.parts:
		if main.parts[name].has_method("think"): main.parts[name].think(1 / 30.0, main.camera.position)
	clock("who walks")
	main.ride.step(1 / 30.0, Vector2.ZERO, false, main.rain, main.walker.body, main.on_the_road())
	clock("who drives")
	main.parts.driving.after_motion(1 / 30.0)
	clock("bodies of cars")
	if main.state() == "foot": main.walker.step(1 / 30.0, Vector2.ZERO, main.yaw, 1.35)
	main.parts.shoulder.walk(1 / 30.0)
	clock("the player")
	main.sandbox.tick(1 / 30.0)
	clock("the game")
	main.look_out(1 / 30.0)
	var had: int = main.town.shown.size()
	main.town.follow(main.camera.global_position)
	clock("the town")
	var more: int = main.town.shown.size() - had
	for name: String in main.parts:
		if main.parts[name].has_method("step"): main.parts[name].step(1 / 30.0, main.camera.global_position)
		clock(name)
	main.seen_from(0.0, main.camera)
	main.hud.show_now(1 / 30.0)
	main.sandbox.layout()
	clock("the rest")
	_rows.append([(Time.get_ticks_usec() - from) / 1000.0, _steps["the town"], more, _steps])


func clock(what: String) -> void:
	var now := Time.get_ticks_usec()
	_steps[what] = (now - _at) / 1000.0
	_at = now


# Without the jump itself, which is one picture, and without the two worst: other programs run on that machine.
func judge(what: String) -> void:
	var with := PackedFloat32Array()
	var none := PackedFloat32Array()
	var all := PackedFloat32Array()
	for row: Array in _rows.slice(1):
		all.append(row[0])
		if row[2] > 0: with.append(row[1])
		else: none.append(row[0])
	for list: PackedFloat32Array in [with, none, all]: list.sort()
	if with.is_empty():
		print("%s: nothing came in" % what)
		return
	print("%s: %d blocks in %d pictures. What the town takes of a picture with one: middle %.1f, third worst %.1f, worst %.1f ms. All our steps: middle %.1f, worst %.1f"
		% [what, with.size(), _rows.size(), with[with.size() / 2], with[maxi(with.size() - 3, 0)], with[-1], all[all.size() / 2], all[-1]])
	var worst := _rows.slice(1)
	worst.sort_custom(func(a, b): return a[0] > b[0])
	for row: Array in worst.slice(0, 4): print("    %.0f ms: %s" % [row[0], ", ".join(row[3].keys().filter(func(k): return row[3][k] > 3.0).map(func(k): return "%s %.0f" % [k, row[3][k]]))])
	check(with[maxi(with.size() - 3, 0)] <= LONGER, "%s: a block holds its picture for %.0f ms" % [what, with[maxi(with.size() - 3, 0)]])
