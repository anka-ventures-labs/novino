extends SceneTree
## Draws place/actor.gd so that somebody can judge it. Several pictures go on one sheet.
##   sh tools/mac.sh draw build/look tests/look_actor.gd                          all sheets
##   sh tools/mac.sh draw build/look tests/look_actor.gd -- --only walk,hands     some of: stand walk run turn kerb slope shoes gestures hands fight (with faces)
##   ... -- --rig linh                                                            one rig, nam (m01) or linh (f01)
const Actor := preload("res://place/actor.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
const Gestures := preload("res://place/gestures.gd")
const Prop := preload("res://place/prop.gd")
const DT := 1.0 / 60.0

var view := SubViewport.new()
var camera := Camera3D.new()
var ground := Node3D.new()
var wardrobe: Wardrobe
var out := OS.get_environment("OUT")
var cells: Array[Image] = []
var size := Vector2i(300, 400)


func _initialize() -> void: run.call_deferred()


func wants(what: String) -> bool:
	var args := OS.get_cmdline_user_args()
	return not args.has("--only") or what in args[args.find("--only") + 1].split(",")


func run() -> void:
	if not out: out = "user://"
	# The window itself shows nothing, so nothing waits for a screen.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(64, 64)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	wardrobe = Wardrobe.new("")
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	root.add_child(view)
	view.add_child(camera)
	camera.fov = 30
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	sun.directional_shadow_max_distance = 12.0
	view.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("9fb0bd")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("c9d4dd")
	world.environment.ambient_light_energy = 0.7
	view.add_child(world)
	view.add_child(ground)
	var args := OS.get_cmdline_user_args()
	for id in [args[args.find("--rig") + 1]] if args.has("--rig") else ["nam", "linh"]:
		for part in ["stand", "walk", "run", "turn", "kerb", "slope", "shoes", "gestures", "hands"]:
			if wants(part): await call("draw_" + part, id)
	if wants("fight") and has_method("draw_fight"): await call("draw_fight")
	Wardrobe.forget()
	quit()


# --- grounds

func block(at: Vector3, how: Vector3, turn := Vector3.ZERO) -> void:
	var one := MeshInstance3D.new()
	one.mesh = BoxMesh.new()
	one.mesh.size = how
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("8f8b84")
	paint.uv1_triplanar = true
	paint.uv1_world_triplanar = true
	paint.uv1_scale = Vector3.ONE * 2.0
	var squares := GradientTexture2D.new()
	squares.width = 32
	squares.height = 32
	squares.fill = GradientTexture2D.FILL_SQUARE
	squares.fill_from = Vector2(0.5, 0.5)
	squares.fill_to = Vector2(1, 0.5)
	squares.gradient = Gradient.new()
	squares.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	squares.gradient.offsets = PackedFloat32Array([0, 0.93])
	squares.gradient.colors = PackedColorArray([Color.WHITE, Color(0.6, 0.6, 0.6)])
	paint.albedo_texture = squares
	one.material_override = paint
	one.position = at
	one.rotation = turn
	ground.add_child(one)


func clear() -> void: for one in ground.get_children(): one.free()


func level(_p: Vector3) -> float: return 0.0
func up(p: Vector3) -> float: return clampf(floorf(-p.z / 0.32), 0.0, 12.0) * 0.16
func down(p: Vector3) -> float: return -up(p)
func kerb(p: Vector3) -> float: return 0.15 if p.z < 0.0 else 0.0
func slope(p: Vector3) -> float: return -p.z * 0.2


func made(id: String, floor_at: Callable) -> Actor:
	var who := Actor.new()
	view.add_child(who)
	who.setup(wardrobe.dress(id), floor_at)
	return who


func go(who: Actor, metres_a_second: float, seconds: float) -> void:
	for i in roundi(seconds / DT):
		var to: Vector3 = who.position - who.basis.z * metres_a_second * DT
		if metres_a_second > 0.0:
			var y: float = who.floor_at.call(to)
			to.y = y
		who.position = to
		who.step(DT)


func shot(from: Vector3, at: Vector3) -> void:
	view.size = size
	camera.look_at_from_position(from, at)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	cells.append(image)


func sheet(name: String, across: int) -> void:
	var rows := ceili(float(cells.size()) / across)
	var all := Image.create(size.x * across, size.y * rows, false, Image.FORMAT_RGB8)
	for i in cells.size(): all.blit_rect(cells[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % across, i / across) * size)
	all.save_jpg(out.path_join(name + ".jpg"), 0.86)
	cells.clear()
	print("sheet ", name)


# --- sheets

func draw_stand(id: String) -> void:
	clear()
	block(Vector3(0, -0.05, 0), Vector3(12, 0.1, 12))
	var who := made(id, level)
	go(who, 0.0, 1.0)
	for from in [Vector3(0, 1.1, -4), Vector3(2.8, 1.1, -2.8), Vector3(4, 1.1, 0), Vector3(0.6, 1.1, 4)]: await shot(from, Vector3(0, 0.92, 0))
	who.free()
	sheet("stand_" + id, 4)


func gait(id: String, name: String, fast: float, floor_at: Callable, start: Vector3, every: float, count := 8, close := false) -> void:
	var who := made(id, floor_at)
	who.position = start
	go(who, fast, 1.2 if name != "kerb" else 0.3)
	for i in count:
		go(who, fast, every)
		var at := who.position
		if close: await shot(at + Vector3(2.0, 0.35, -0.35), at + Vector3(0, 0.28, 0))
		else: await shot(at + Vector3(4.0, 0.9, -0.6), at + Vector3(0, 0.88, 0))
	who.free()


func draw_walk(id: String) -> void:
	clear()
	block(Vector3(0, -0.05, 0), Vector3(12, 0.1, 30))
	await gait(id, "walk", 1.35, level, Vector3(0, 0, 3), 0.133)
	await gait(id, "walk", 1.35, level, Vector3(0, 0, 3), 0.133, 8, true)
	sheet("walk_" + id, 8)


func draw_run(id: String) -> void:
	clear()
	block(Vector3(0, -0.05, 0), Vector3(12, 0.1, 30))
	await gait(id, "run", 3.4, level, Vector3(0, 0, 6), 0.092)
	sheet("run_" + id, 8)


# A run, stairs both ways and a side slope from the side, with the lens at the height of the shoes.
func draw_shoes(id: String) -> void:
	var usual := size
	size = Vector2i(480, 360)
	for row in [["run", level, 3.4, 0.055], ["up", up, 0.9, 0.13], ["down", down, 0.9, 0.13], ["across", func(p: Vector3) -> float: return p.x * 0.15, 1.35, 0.1]]:
		clear()
		if row[0] in ["up", "down"]: for n in range(-6, 13): block(Vector3(0, row[1].call(Vector3(0, 0, -n * 0.32 - 0.16)) - 0.5, -n * 0.32 - 0.16), Vector3(3.0, 1.0, 0.32))
		elif row[0] == "run": block(Vector3(0, -0.05, 0), Vector3(3, 0.1, 30))
		else: block(Vector3(0, -0.05, 0), Vector3(3, 0.1, 30), Vector3(0, 0, atan(0.15)))
		var who := made(id, row[1])
		who.position = Vector3(0, 0, 0.5)
		go(who, row[2], 1.3 if row[0] != "run" else 1.8)
		for i in 8:
			go(who, row[2], row[3])
			var at := who.position
			await shot(at + Vector3(-2.1 if row[0] == "across" else 2.1, 0.22, -0.1), at + Vector3(0, 0.20, -0.05))
		who.free()
	sheet("shoes_" + id, 4)
	size = usual


func draw_turn(id: String) -> void:
	clear()
	block(Vector3(0, -0.05, 0), Vector3(12, 0.1, 12))
	var who := made(id, level)
	go(who, 0.0, 0.5)
	for i in 8:
		for k in 9:
			who.rotation.y += deg_to_rad(120.0) * DT
			who.step(DT)
		await shot(Vector3(2.0, 1.4, -3.4), Vector3(0, 0.85, 0))
	who.free()
	sheet("turn_" + id, 8)


func draw_kerb(id: String) -> void:
	clear()
	block(Vector3(0, -0.05, 5), Vector3(12, 0.1, 10))
	block(Vector3(0, 0.05, -5), Vector3(12, 0.2, 10))
	await gait(id, "kerb", 1.35, kerb, Vector3(0, 0, 0.75), 0.11)
	await gait(id, "kerb", 1.35, kerb, Vector3(0, 0, 0.75), 0.11, 8, true)
	var who := made(id, kerb)
	who.position = Vector3(0, 0.15, -0.02)
	who.rotation.y = 0.3
	go(who, 0.0, 1.0)
	await shot(Vector3(2.4, 0.7, -0.6), Vector3(0, 0.55, 0))
	who.position = Vector3(0, 0, 0.30)
	who.rotation.y = PI
	go(who, 0.0, 0.5)
	who.act("sit_kerb", 1e9)
	go(who, 0.0, 2.0)
	await shot(Vector3(2.6, 0.9, 1.6), Vector3(0, 0.5, 0.1))
	await shot(Vector3(0.2, 0.9, 3.2), Vector3(0, 0.5, 0.1))
	who.free()
	sheet("kerb_" + id, 8)


func draw_slope(id: String) -> void:
	clear()
	block(Vector3(0, -0.05 / cos(atan(0.2)), 0), Vector3(12, 0.1, 30), Vector3(atan(0.2), 0, 0))
	await gait(id, "slope", 1.35, slope, Vector3(0, -0.6, 3), 0.133, 4)
	await gait(id, "slope", 1.35, slope, Vector3(0, -0.6, 3), 0.133, 4, true)
	var who := made(id, slope)
	for turn in [0.0, PI * 0.5, PI]:
		who.rotation.y = turn
		go(who, 0.0, 1.2)
		await shot(Vector3(2.6, 0.7, -1.2), Vector3(0, 0.55, 0))
	who.free()
	sheet("slope_" + id, 8)


## What somebody holds in a gesture, as the script has it. Plain boxes: the real things belong to the scenes.
func thing(id: String) -> Array:
	match id:
		"hold_phone", "phone_call", "photo": return [slab(Vector3(0.072, 0.148, 0.009), "17191d"), "right", "phone"]
		"hold_slip", "give", "rip": return [slab(Vector3(0.11, 0.17, 0.002), "f0e27a"), "right", "pinch"]
		"megaphone":
			var horn := Node3D.new()
			var cone := MeshInstance3D.new()
			cone.mesh = CylinderMesh.new()
			cone.mesh.top_radius = 0.10
			cone.mesh.bottom_radius = 0.03
			cone.mesh.height = 0.26
			cone.rotation.z = PI * 0.5
			cone.position = Vector3(-0.02, 0.10, 0.0)
			horn.add_child(cone)
			return [horn, "right", "grip"]
		"raise_bat": return [Prop.make("bat"), "right", "grip"]
		"blow_candle": return [slab(Vector3(0.06, 0.06, 0.05), "d9a066"), "left", "cup"]
		"serve": return [slab(Vector3(0.07, 0.11, 0.07), "ffffff"), "right", "wide"]
		"stamp": return [slab(Vector3(0.035, 0.12, 0.035), "a3262a"), "right", "grip"]
		"wipe_board": return [slab(Vector3(0.13, 0.05, 0.03), "2c3e50"), "right", "flat"]
		"strum": return [guitar(), "", ""]
	return []


func guitar() -> Node3D: return null


func slab(how: Vector3, color: String) -> Node3D:
	var one := MeshInstance3D.new()
	one.mesh = BoxMesh.new()
	one.mesh.size = how
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(color)
	one.material_override = paint
	return one


func posed(who: Actor, id: String) -> float:
	var row := thing(id)
	if row and row[0]:
		row[0].set_meta("fingers", row[2])
		who.hold(row[0], row[1])
	who.act(id, 1e9)
	var one: Dictionary = Gestures.table()[id]
	var keys: Array = one.keys
	# The moment that says most: held, or the key in the middle.
	return one.hold[0] + 0.2 if one.has("hold") else keys[(keys.size() - 1) / 2][0]


func draw_gestures(id: String) -> void:
	clear()
	block(Vector3(0, -0.05, 0), Vector3(12, 0.1, 12))
	size = Vector2i(230, 330)
	var names: Array = Gestures.table().keys()
	var n := 0
	for name in names:
		var who := made(id, level)
		go(who, 0.0, 0.3)
		var t := posed(who, name)
		go(who, 0.0, t)
		var high := 1.15 if name == "pull_up" else 0.95
		await shot(Vector3(0.9, high + 0.2, -3.9), Vector3(0, high, 0))
		await shot(Vector3(-3.4, high + 0.2, -2.0), Vector3(0, high, 0))
		who.free()
		n += 1
		if n % 12 == 0 or n == names.size(): sheet("gestures_%s_%d" % [id, ceili(n / 12.0)], 8)
	size = Vector2i(300, 400)


func draw_hands(id: String) -> void:
	clear()
	block(Vector3(0, -0.05, 0), Vector3(12, 0.1, 12))
	size = Vector2i(260, 260)
	var args := OS.get_cmdline_user_args()
	var names: Array = args[args.find("--hands") + 1].split(",") if args.has("--hands") else ["", "hold_phone", "phone_call", "arms_crossed", "point", "fist_bump", "handshake", "raise_bat", "whistle", "photo", "wrap_hands", "stamp"]
	for name in names:
		var who := made(id, level)
		go(who, 0.0, 0.3)
		if name: go(who, 0.0, posed(who, name))
		var at := who.palm()
		await shot(at + Vector3(-0.35, 0.15, -0.95), at)
		await shot(at + Vector3(-1.0, 0.1, 0.1), at)
		await shot(at + Vector3(0.9, 0.35, 0.2), at)
		who.free()
	sheet("hands_" + id, 9)
	size = Vector2i(300, 400)


# Fighters in the arena of Chú Tám. Each clip at one moment: as it was baked, and with place/footwork.gd, from two sides.
func draw_fight() -> void:
	size = Vector2i(250, 330)
	var arena: Node3D = load("res://place/arena.gd").new()
	view.add_child(arena)
	arena.setup()
	arena.play("chutam")
	arena.set_physics_process(false)
	arena.set_process(false)
	for i in 3: await process_frame
	for one in arena.find_children("*", "CanvasLayer", true, false) + arena.find_children("*", "Control", true, false): one.visible = false
	var host = arena.host
	host.set_process(false)
	for who in [host.player] + host.rivals:
		who.set_process(false)
		who.footwork.active = false
		if who != host.player: who.visible = false
	camera.make_current()
	var who = host.player
	var at: Transform3D = who.global_transform
	for row in [["", "fists", 0.2], ["", "wc_guard", 0.2], ["", "jab", 0.12], ["", "kick", 0.3], ["bat", "bat_guard", 0.2], ["bat", "bat_swing_r", 0.16], ["bat", "bat_swing_r", 0.4], ["bat", "bat_swing_l", 0.4], ["bat", "bat_heavy", 0.3], ["stick", "stick_sweep", 0.3]]:
		var clip: String = "fight/" + row[1]
		if not who.player.has_animation(clip): continue
		if row[0] != (who.prop.kind if who.prop else ""): host.equip(row[0])
		for mends in [false, true]:
			who.footwork.feet.reset()
			who.player.speed_scale = 1.0
			who.player.play(clip, 0.0)
			who.player.seek(0.0)
			for i in roundi(row[2] / DT):
				who.figure.skeleton.reset_bone_poses()
				who.player.advance(DT)
				if mends: who.footwork.apply(DT)
				who._carry()
			who.player.pause()
			await shot(at * Vector3(1.8, 1.3, 3.4), at * Vector3(0, 0.86, 0))
			await shot(at * Vector3(-3.6, 1.3, 1.1), at * Vector3(0, 0.86, 0))
	sheet("fight", 8)
	# Faces in a fight from near by: on guard, in a blow, hit and beaten.
	size = Vector2i(720, 720)
	camera.fov = 22
	for one in [host.player, host.rivals[0]]:
		one.visible = true
		var there: Transform3D = one.global_transform
		for row in [["fists", 0.2, "angry"], ["jab", 0.12, "angry"], ["fists", 0.4, "hurt"], ["fists", 0.6, "tired"]]:
			one.figure.life.mood(row[2])
			one.figure.life.at_once = true
			one.player.play("fight/" + row[0], 0.0)
			one.player.seek(0.0)
			one.figure.skeleton.reset_bone_poses()
			one.player.advance(row[1])
			one._carry()
			one.player.pause()
			for i in 2: await process_frame
			var head: Vector3 = one.figure.skeleton.global_transform * one.figure.skeleton.get_bone_global_pose(one.figure.skeleton.find_bone("Head")).origin
			await shot(head + there.basis * Vector3(0.45, 0.08, 1.25), head + Vector3.UP * 0.07)
		one.visible = one == host.player
	sheet("fight_faces", 4)
	camera.fov = 30
	size = Vector2i(250, 330)
	# A jog across the yard, eight pictures on.
	host.equip("")
	who.footwork.feet.reset()
	for n in 8:
		for i in 6:
			who.global_position += at.basis.z * 3.0 * DT
			who.moved(3.0)
			who.busy_until = -INF
			who._stand()
			who.footwork.went(DT)
			who.figure.skeleton.reset_bone_poses()
			who.player.advance(DT)
			who.footwork.apply(DT)
		await shot(who.global_transform * Vector3(-3.7, 1.0, 0.3), who.global_transform * Vector3(0, 0.86, 0))
	sheet("jog", 8)
	size = Vector2i(300, 400)
	arena.free()
