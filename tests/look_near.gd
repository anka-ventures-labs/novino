extends "res://tests/look_actor.gd"
## Somebody of the crowd beside the figure that takes their place, and the shoes of whoever wears heels, on a plain ground without the town: that needs little memory.
##   sh tools/mac.sh draw OUT tests/look_near.gd                         all sheets with the women of the crowd
##   ... -- --only pairs,neck,come,feet,sit,ride                         some of them
##   ... -- --who 2                                                      one of the crowd, counted from 0: 0 to 3 are women, 4 to 7 men. `all` is everybody
##   ... -- --evening                                                    a low sun and a lamp
## pairs: far on the left and near on the right, from the front, aside, the side and behind, for each of the three who are most like them, at the same size
## neck:  head, collar and shoulders of each of those figures from four sides, standing and with the head turned
## come:  the same person from 30 m to 2 m through the real change of place/strangers.gd, always drawn at the same size
## talk:  what the crowd does by itself (place/chatter.gd): a head from near while it talks, ten pictures a second, a pair that stands, two a second, and a pair at a table of whom one drinks
## feet:  standing, walking, a kerb, a stair up and down. sit: a stool, a chair, a kerb. ride: on a scooter
const Strangers := preload("res://place/strangers.gd")
const Crowd := preload("res://addons/anka_world/people/crowd.gd")
const Astride := preload("res://place/astride.gd")
const Measure := preload("res://tests/measure.gd")


class Footing:
	var ground := Callable()
	func floor_height_at(p: Vector3) -> float: return ground.call(p)
	func hit(_a: Vector3, _b: Vector3, _wide := 0.0) -> int: return -1


class Town:
	var footing := Footing.new()


class Life:
	var crowd: Node3D


class Place:
	var parts := {}
	var town := Town.new()
	var camera: Camera3D


class Host:
	var main := Place.new()
	var _wardrobe: Wardrobe
	func role_of(_one: Dictionary) -> String: return ""
	func position() -> Vector3: return Vector3(0, 0, 90)


var host := Host.new()
var crowd: Node3D
var faces: Node3D
var look := ""


func said(what: String, usual: String) -> String:
	var args := OS.get_cmdline_user_args()
	return args[args.find(what) + 1] if args.has(what) else usual


func run() -> void:
	# The lights of the other sheets. It draws nothing with an id that nobody has asked for.
	if not out: out = "user://"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(64, 64)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	root.add_child(view)
	view.add_child(camera)
	camera.fov = 30
	view.add_child(ground)
	wardrobe = Wardrobe.new()
	lights(OS.get_cmdline_user_args().has("--evening"))
	crowd = Crowd.new()
	view.add_child(crowd)
	if not crowd.open("res://assets/people"): push_error("No crowd")
	var life := Life.new()
	life.crowd = crowd
	host._wardrobe = wardrobe
	host.main.parts.life = life
	host.main.camera = camera
	host.main.town.footing.ground = level
	faces = Strangers.new()
	view.add_child(faces)
	faces.setup(host)
	while faces.waits().size() < 14:
		faces._prepare()
		await process_frame
	print("source ", faces._company.street_f1.figure.source)
	var who := said("--who", "women")
	var ids: Array = range(8) if who == "all" else range(4) if who == "women" else range(4, 8) if who == "men" else [int(who)]
	for part in ["pairs", "neck", "come", "talk"]: if wants(part): for i in ids: await call("draw_" + part, i)
	# Whoever wears heels, unless somebody is named.
	for part in ["feet", "sit", "ride"]: if wants(part): await call("draw_" + part, int(who) if who.is_valid_int() else 2)
	faces.free()
	Wardrobe.forget()
	quit()


func lights(evening: bool) -> void:
	look = "_evening" if evening else ""
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.28, 2.3, 0) if evening else Vector3(-0.9, 2.5, 0)
	sun.light_color = Color("ffb070") if evening else Color.WHITE
	sun.light_energy = 0.35 if evening else 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	view.add_child(sun)
	if evening:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(1.6, 3.6, -2.2)
		lamp.omni_range = 9.0
		lamp.light_color = Color("ffd9a8")
		lamp.light_energy = 2.2
		view.add_child(lamp)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("3c4658") if evening else Color("9fb0bd")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("8894ad") if evening else Color("c9d4dd")
	world.environment.ambient_light_energy = 0.45 if evening else 0.7
	view.add_child(world)


func one_of(who: int, at: Vector3, clip := "idle", turn := 0.0) -> Dictionary:
	return {"id": 500 + who, "who": who, "clip": clip, "phase": 0.2, "helmet": false, "speed": 1.35 if clip == "walk" else 0.0, "tint": Color(1, 1, 1, 0), "at": Transform3D(Basis(Vector3.UP, turn), at)}


func frees() -> void:
	faces.clear()
	for id in faces._kept.keys(): faces._lets_go(id)


## The figure of that one of the company for somebody of the crowd, whoever would come by themselves.
func gives(one: Dictionary, member: String) -> Node3D:
	frees()
	faces._company[member].whose = one.id
	faces._kept[one.id] = faces._company[member]
	return faces.rows[one.id].actor if faces.join(one) else null


func draw_pairs(i: int) -> void:
	clear()
	block(Vector3(0, -0.05, 0), Vector3(12, 0.1, 12))
	size = Vector2i(460, 620)
	var person := "summer_%d" % (i + 1)
	var members: Array = Strangers.LIKE[person] if not OS.get_cmdline_user_args().has("--first") else [Strangers.LIKE[person][0]]
	for member: String in members:
		for turn: float in [0.0, 0.7, PI * 0.5, PI]:
			var near := one_of(i, Vector3(-0.46, 0, 0), "idle", turn)
			var actor := gives(near, member)
			var far := one_of(i, Vector3(0.46, 0, 0), "idle", turn)
			far.at.basis = far.at.basis.scaled_local(near.tall)
			for k in 30: actor.step(DT)
			crowd.show_people(camera.position, [far])
			await shot(Vector3(0, 1.0, -4.0), Vector3(0, 0.88, 0))
		print(person, " ", member, " ", faces._company[member].tall)
	frees()
	crowd.show_people(Vector3.ZERO, [])
	sheet("pairs_%d%s" % [i + 1, look], 4)


func draw_neck(i: int) -> void:
	clear()
	size = Vector2i(460, 460)
	var person := "summer_%d" % (i + 1)
	for member: String in Strangers.LIKE[person]:
		var actor := gives(one_of(i, Vector3.ZERO, "idle", PI), member)
		for turn: float in [0.0, 0.9, 2.3, PI]:
			for k in 30: actor.step(DT)
			var head: Vector3 = (actor.skeleton.global_transform * actor.skeleton.get_bone_global_pose(actor.skeleton.find_bone("Neck"))).origin
			await shot(head + Basis(Vector3.UP, turn) * Vector3(0, 0.12, 1.35), head)
	frees()
	sheet("neck_%d%s" % [i + 1, look], 4)


# From 30 m to 2 m. The lens stays as large on them as it can be, so only what changes can be seen.
func draw_come(i: int) -> void:
	clear()
	block(Vector3(0, -0.05, -12), Vector3(6, 0.1, 50))
	size = Vector2i(330, 620)
	frees()
	var one := one_of(i, Vector3(0, 0, -30), "walk", PI)
	var eye := Vector3(0.5, 1.6, 2.0)
	var next := 30.0
	while one.at.origin.z < 0.0:
		one.at.origin.z += 1.35 * DT
		one.phase = fposmod(one.phase + 1.35 * DT / crowd.travel("walk", i), 1.0)
		camera.look_at_from_position(eye, one.at.origin + Vector3.UP * 0.9)
		faces.step(DT, eye, [one])
		var away: float = -one.at.origin.z + 2.0
		if away > next: continue
		next -= 4.0 if next > 24.0 else 1.0 if next > 18.0 else 4.0 if next > 8.0 else 2.0
		crowd.show_people(eye, [] if faces.has(one) else [one])
		camera.fov = rad_to_deg(2.0 * atan(1.05 / eye.distance_to(one.at.origin + Vector3.UP * 0.9)))
		print("%.0f m %s" % [away, "near figure " + faces._kept[one.id].id if faces.has(one) else "crowd"])
		await shot(eye, one.at.origin + Vector3.UP * 0.9)
	camera.fov = 30
	frees()
	sheet("come_%d%s" % [i + 1, look], cells.size())


func draw_talk(i: int) -> void:
	clear()
	block(Vector3(0, -0.05, 0), Vector3(12, 0.1, 12))
	size = Vector2i(330, 330)
	frees()
	var was: int = faces.most
	faces.most = 0
	var other: int = (i + 1) % 4 + i / 4 * 4
	for row in [["talk", "talk", 0.55, 1.5, 6], ["talk", "talk", 0.55, 1.15, 30], ["sit_eat", "sit", 0.62, 0.9, 36]]:
		var pair := [one_of(i, Vector3(-row[2], 0, 0), row[0], -PI * 0.5), one_of(other, Vector3(row[2], 0, 0), row[1], PI * 0.5)]
		if row[0] == "sit_eat":
			block(Vector3(0, 0.37, 0), Vector3(0.6, 0.74, 0.6))
			for side in [-0.65, 0.65]: block(Vector3(side, 0.22, 0), Vector3(0.4, 0.44, 0.4))
		var look_at := Vector3(0, row[3], 0) if row[4] > 6 else Vector3(-0.5, 1.5, 0)
		camera.fov = 30 if row[4] > 6 else 8
		var n := 0
		while n < 16 * row[4]:
			for one: Dictionary in pair: one.phase = fposmod(one.phase + DT / crowd.seconds(one.clip, one.who), 1.0)
			faces.step(DT, camera.position, pair)
			crowd.show_people(camera.position, pair)
			if n % int(row[4]) == 0 and n >= 8 * row[4]: await shot(Vector3(1.6, 1.6, -3.6), look_at)
			n += 1
	faces.most = was
	camera.fov = 30
	frees()
	crowd.show_people(Vector3.ZERO, [])
	sheet("talk_%d%s" % [i + 1, look], 8)


func shod(i: int, floor_at: Callable) -> Node3D:
	host.main.town.footing.ground = floor_at
	var one := one_of(i, Vector3.ZERO)
	var actor := gives(one, Strangers.LIKE["summer_%d" % (i + 1)][0])
	actor.reset()
	actor.floor_at = floor_at
	return actor


func stairs_of(ground_: Callable) -> void: for n in range(-6, 13): block(Vector3(0, ground_.call(Vector3(0, 0, -n * 0.32 - 0.16)) - 0.5, -n * 0.32 - 0.16), Vector3(3.0, 1.0, 0.32))


func draw_feet(i: int) -> void:
	size = Vector2i(560, 400)
	for row in [["stand", level, 0.0, 0.3], ["walk", level, 1.35, 0.133], ["kerb", kerb, 1.0, 0.13], ["up", up, 0.9, 0.16], ["down", down, 0.9, 0.16]]:
		clear()
		if row[0] in ["up", "down"]: stairs_of(row[1])
		elif row[0] == "kerb":
			block(Vector3(0, -0.05, 5), Vector3(6, 0.1, 10))
			block(Vector3(0, 0.05, -5), Vector3(6, 0.2, 10))
		else: block(Vector3(0, -0.05, 0), Vector3(6, 0.1, 30))
		var who := shod(i, row[1])
		who.position = Vector3(0, 0, 0.5 if row[0] != "walk" else 3.0)
		go(who, row[2], 0.35 if row[0] == "kerb" else 1.3)
		for k in 8 if row[2] > 0.0 else 4:
			go(who, row[2], row[3])
			var at := who.position
			var from: Vector3 = Vector3(1.5, 0.22, -0.1) if row[2] > 0.0 else [Vector3(1.3, 0.16, -0.05), Vector3(0.8, 0.5, -1.0), Vector3(0.1, 0.2, 1.3), Vector3(0.0, 0.2, -1.3)][k]
			await shot(at + from, at + Vector3(0, 0.14, -0.05))
		sheet("feet_%d_%s%s" % [i + 1, row[0], look], 4)


func draw_sit(i: int) -> void:
	size = Vector2i(560, 560)
	clear()
	block(Vector3(0, -0.05, 0), Vector3(12, 0.1, 12))
	for clip in ["low", "sit"]:
		var who := shod(i, level)
		var high := 0.27 if clip == "low" else 0.43
		block(Vector3(0, high * 0.5, 0.08), Vector3(0.32, high, 0.32))
		who.sits(Strangers.DO[clip], 0.3)
		for k in 40: who.step(DT)
		await shot(Vector3(2.2, 0.9, -1.8), Vector3(0, 0.55, -0.1))
		await shot(Vector3(1.3, 0.2, -0.6), Vector3(0, 0.16, -0.35))
		clear()
		block(Vector3(0, -0.05, 0), Vector3(12, 0.1, 12))
	sheet("sit_%d%s" % [i + 1, look], 4)


func draw_ride(i: int) -> void:
	size = Vector2i(560, 560)
	clear()
	block(Vector3(0, -0.05, 0), Vector3(12, 0.1, 12))
	var sheet_: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/bikes/vinfast_evo200/sheet.json"))
	# The board as the sheet has it: as far under the ankles as an ankle is over a flat sole.
	var feet_: Array = sheet_.rider.feet
	block(Vector3(0, feet_[1] - 0.1 - 0.02, feet_[2]), Vector3(0.42, 0.04, 0.34))
	var who := shod(i, level)
	var seat := Astride.new()
	view.add_child(seat)
	for speed: float in [8.0, 0.0]:
		seat.borrow(who, speed < 1.0)
		for k in 30: seat.step(DT, {"at": Transform3D.IDENTITY, "sheet": sheet_, "speed": speed, "helmet": Color("3a6ea5")})
		await shot(Vector3(-2.3, 1.0, -1.9), Vector3(0, 0.85, 0))
		await shot(Vector3(-1.3, 0.4, -0.5), Vector3(0, 0.22, -0.12))
		for side in 2:
			var low := INF
			var shoe: Dictionary = Measure.new(who.skeleton).shoes[side]
			for bone: int in shoe: for p: Vector3 in shoe[bone]: low = minf(low, (who.skeleton.global_transform * who.skeleton.get_bone_global_pose(bone) * p).y)
			print("rides at %.0f m/s: lowest point of the %s shoe at %.3f m, the board at %.3f" % [speed, ["left", "right"][side], low, feet_[1] - 0.1])
		seat.give_back()
	seat.free()
	sheet("ride_%d%s" % [i + 1, look], 4)
