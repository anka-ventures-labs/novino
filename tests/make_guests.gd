extends SceneTree
## Draws who sits and stands behind the panes of cafés, restaurants, salons and clinics: sixteen pictures of 4.8 by 2.4 m, two companies for each kind, and twelve who stand at the back wall, with nothing round what stands there, as
## recipes/goods/rooms.py of the engine lays them out, but with the public company of the street in them, in the poses of place/gestures.gd. The engine puts
## them 1.5 and 3.2 m behind the pane (fronts.gd, guests). Needs the scans of furniture: tools/people/guests.py says how to get them, and packs what comes out.
##   sh tools/mac.sh draw OUT tests/make_guests.gd -- --haven FOLDER [--only cafe.near,salon.mid] [--small]

const Wardrobe := preload("res://place/wardrobe.gd")
const Strangers := preload("res://place/strangers.gd")
const Gestures := preload("res://place/gestures.gd")
const Actor := preload("res://place/actor.gd")
const Things := preload("res://place/things.gd")
const Meal := preload("res://place/meal.gd")
## What a picture shows in metres, from how far, and from how much above.
const WIDE := 4.8
const HIGH := 2.4
const AWAY := 30.0
const TILT := 6.0
## Scans in which several things lie side by side.
const EACH := ["wine_bottles_01", "multi_cleaner_bottle"]
const PICTURES := ["cafe.near", "cafe.mid", "restaurant.near", "restaurant.mid", "salon.near", "salon.mid", "clinic.near", "clinic.mid",
	"cafe.near.2", "cafe.mid.2", "restaurant.near.2", "restaurant.mid.2", "salon.near.2", "salon.mid.2", "clinic.near.2", "clinic.mid.2", "counter.0", "counter.1"]
const QUARTER := PI / 2

var haven := ""
var view := SubViewport.new()
var room: Node3D
var wardrobe := Wardrobe.new("")
var dyer := Dyer.new()
var people: Array = []
var _scans := {}


class Dyer extends Strangers:
	func _person(one: Dictionary) -> String: return one.person


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	haven = args[args.find("--haven") + 1]
	_poses()
	view.size = Vector2i(1536, 768) if args.has("--small") else Vector2i(3072, 1536)
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	# As light as the pictures of the engine: white from everywhere, and a little more from above and before.
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color.BLACK
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color.WHITE
	air.ambient_light_energy = 0.72
	# What is made of metal mirrors a pale room.
	air.sky = Sky.new()
	air.sky.sky_material = ProceduralSkyMaterial.new()
	for name in ["sky_top_color", "sky_horizon_color", "ground_horizon_color"]: air.sky.sky_material.set(name, Color(0.62, 0.60, 0.57))
	air.sky.sky_material.ground_bottom_color = Color(0.22, 0.20, 0.18)
	air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	air.ssao_enabled = true
	air.ssao_radius = 0.35
	air.ssao_intensity = 1.6
	air.ssao_light_affect = 0.2
	var shade := WorldEnvironment.new()
	shade.environment = air
	view.add_child(shade)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 24, 0)
	sun.light_energy = 0.55
	sun.light_angular_distance = 6.0
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = AWAY + 6.0
	view.add_child(sun)
	var eye := Camera3D.new()
	eye.near = AWAY - 4.0
	eye.far = AWAY + 6.0
	eye.fov = rad_to_deg(2.0 * atan(HIGH * 0.5 / AWAY))
	view.add_child(eye)
	var a := deg_to_rad(TILT)
	eye.look_at_from_position(Vector3(0, HIGH * 0.5 + AWAY * sin(a), AWAY * cos(a)), Vector3(0, HIGH * 0.5, 0))
	var only: PackedStringArray = args[args.find("--only") + 1].split(",") if args.has("--only") else PackedStringArray(PICTURES)
	for id in only:
		seed(hash(id))
		people.clear()
		room = Node3D.new()
		view.add_child(room)
		call(id.replace(".", "_"))
		for i in 40:
			for one in people:
				one.actor.sits(one.pose, one.share)
				if one.look != null: one.actor.look(one.look)
				one.actor.step(1 / 30.0)
			await process_frame
		for i in 3: await process_frame
		RenderingServer.force_draw(false)
		view.get_texture().get_image().save_png(OS.get_environment("OUT").path_join(id + ".png"))
		print("drew ", id)
		room.queue_free()
		await process_frame
	dyer.free()
	Wardrobe.forget()
	quit()


# Poses that only a room needs: over a bowl at a table of common height, hands at somebody's hair, a phone in the lap.
func _poses() -> void:
	var all := Gestures.table()
	var chair: Dictionary = all.chair_eat.keys[1][1]
	var legs := {"lean": 0.16, "lf": chair.lf, "rf": chair.rf}
	var bowl: Dictionary = all.stool_eat.keys[1][1].duplicate()
	var mouth: Dictionary = all.stool_eat.keys[2][1].duplicate()
	for pose: Dictionary in [bowl, mouth]:
		pose.merge(legs, true)
		pose.L = Vector3(0.115, 0.845, 0.36)
		pose.Lp = Vector3(-0.5, -0.6, 0.3)
	bowl.R = Vector3(-0.085, 0.925, 0.36)
	mouth.R = Vector3(-0.115, 1.175, 0.33)
	var held := func(pose: Dictionary, seat: Variant) -> Dictionary:
		var out := {"to": "table" if seat else "root", "hold": [0.5, 1.5], "keys": [[0.0, {}], [0.5, pose], [1.5, pose], [2.0, {}]]}
		if seat: out.seat = seat
		return out
	all.room_bowl = held.call(bowl, 0.405)
	all.room_bite = held.call(mouth, 0.405)
	all.room_cuts = held.call({"R": Vector3(-0.05, 1.40, 0.40), "L": Vector3(0.13, 1.37, 0.36), "Rp": Vector3(0.7, -0.5, 0.2), "Lp": Vector3(-0.8, -0.4, 0.1), "Rh": "pinch", "Lh": "relaxed", "nod": 0.26, "lean": 0.08}, null)
	all.room_phone = held.call({"R": Vector3(-0.045, 0.80, 0.27), "L": Vector3(0.06, 0.76, 0.25), "Rp": Vector3(0.10, 0.85, -0.50), "Ra": Vector3(0.20, 0.50, 0.85), "Lp": Vector3(-0.3, 0.75, -0.5), "Rh": "phone", "Lh": "cup", "nod": 0.42,
		"lean": 0.10, "lf": chair.lf, "rf": chair.rf}, 0.405)
	all.room_types = held.call({"R": Vector3(-0.10, 0.83, 0.36), "L": Vector3(0.10, 0.83, 0.36), "Rp": Vector3(0.1, -1, 0.0), "Lp": Vector3(-0.1, -1, 0.0), "Ra": Vector3(0.15, 0, 1), "La": Vector3(-0.15, 0, 1), "Rh": "relaxed", "Lh": "relaxed",
		"nod": 0.20, "lean": 0.13, "lf": chair.lf, "rf": chair.rf}, 0.405)
	all.room_serves = held.call({"R": Vector3(-0.115, 1.08, 0.36), "L": Vector3(0.115, 1.08, 0.36), "Rp": Vector3(0.75, 0.55, 0.0), "Lp": Vector3(-0.75, 0.55, 0.0), "Rh": "cup", "Lh": "cup", "nod": 0.12}, null)
	# At a counter: both hands on its top, one hand there and the other busy, and both busy with something before them.
	all.room_leans = held.call({"R": Vector3(-0.27, 1.00, 0.26), "L": Vector3(0.27, 1.00, 0.26), "Rp": Vector3(0.1, -1, 0.1), "Lp": Vector3(-0.1, -1, 0.1), "Rh": "relaxed", "Lh": "relaxed", "lean": 0.10}, null)
	all.room_stirs = held.call({"R": Vector3(-0.08, 1.14, 0.34), "L": Vector3(0.24, 1.01, 0.26), "Rp": Vector3(0.5, -0.5, 0.2), "Lp": Vector3(-0.1, -1, 0.1), "Rh": "pinch", "Lh": "relaxed", "nod": 0.24, "lean": 0.07}, null)
	all.room_works = held.call({"R": Vector3(-0.10, 1.05, 0.32), "L": Vector3(0.11, 1.04, 0.30), "Rp": Vector3(0.5, -0.6, 0.2), "Lp": Vector3(-0.5, -0.6, 0.2), "Rh": "pinch", "Lh": "relaxed", "nod": 0.30, "lean": 0.09}, null)
	for id in ["room_leans", "room_stirs", "room_works", "room_serves", "room_bowl", "room_bite", "room_cuts", "room_phone", "room_types"]: Gestures._ready_to_play(all[id])


# --- what stands there. Places as the recipe has them: x to the right, y into the room, z up

static func at_(x: float, y: float, z := 0.0) -> Vector3: return Vector3(x, z, -y)


# Sets a scan down with the middle of its foot there, and says how large it is.
func put(name: String, x: float, y: float, z := 0.0, turn := 0.0, size := 1.0, which := 0) -> Vector3:
	if not _scans.has(name):
		var state := GLTFState.new()
		var book := GLTFDocument.new()
		if book.append_from_file(haven.path_join(name + ".glb"), state) != OK: push_error("no scan of " + name)
		var all := book.generate_scene(state)
		var parts := []
		for mesh: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
			var place := Transform3D.IDENTITY
			var up: Node = mesh
			while up != all:
				place = up.transform * place
				up = up.get_parent()
			parts.append([mesh.mesh, place])
		all.free()
		_scans[name] = parts.map(func(part): return [part]) if name in EACH else [parts]
	var some: Array = _scans[name][which % _scans[name].size()]
	var box: AABB = some[0][1] * some[0][0].get_aabb()
	for part in some: box = box.merge(part[1] * part[0].get_aabb())
	var middle := box.get_center()
	var at := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at_(x, y, z))
	for part in some:
		var one := MeshInstance3D.new()
		one.mesh = part[0]
		one.transform = at * Transform3D(Basis.IDENTITY, -Vector3(middle.x, box.position.y, middle.z)) * part[1]
		room.add_child(one)
	return box.size * size


func block(low: Vector3, size: Vector3, colour: Color) -> void:
	var one := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size.x, size.z, size.y)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 0.5
	box.material = paint
	one.mesh = box
	one.position = at_(low.x + size.x * 0.5, low.y + size.y * 0.5, low.z + size.z * 0.5)
	room.add_child(one)


# Somebody of the company in the clothes of a figure of the crowd. Turned 0 they look at the pane.
func person(id: String, like: String, pose: String, x: float, y: float, z := 0.0, turn := 0.0, how := {}) -> Actor:
	var figure := wardrobe.dress(id, {"outfit": Strangers.CLOTHES[like][0]})
	var actor := Actor.new()
	room.add_child(actor)
	actor.setup(figure)
	dyer._dye(figure, {"person": like, "tint": how.get("tint", Color(1, 1, 1, 0))})
	if figure.life: figure.life.set_process(false)
	actor.global_transform = Transform3D(Basis(Vector3.UP, PI + turn), at_(x, y, z))
	if how.has("holds"): actor.hold(how.holds)
	people.append({"actor": actor, "pose": pose, "share": how.get("share", 0.0), "look": at_(how.look[0], how.look[1], how.look[2]) if how.has("look") else null})
	return actor


func soup(x: float, y: float, z: float, left: float, dice: int) -> void:
	var one := Meal.make("low_eat", dice)
	one.material_override.set_shader_parameter("left", left)
	one.visibility_range_end = 0.0
	one.position = at_(x, y, z)
	room.add_child(one)


func cup(x: float, y: float, z: float, drink: String) -> void:
	var one := Things.make("cup", {"drink": Color(drink)})
	room.add_child(one)
	one.position = at_(x, y, z + 0.02)


func cafe_near() -> void:
	var top := put("round_wooden_table_02", -1.35, -0.1).y
	put("dining_chair_02", -1.95, -0.05, 0, QUARTER)
	put("dining_chair_02", -0.75, 0.0, 0, -QUARTER)
	person("street_f2", "summer_2", "chair_eat", -1.90, -0.05, 0, QUARTER, {"share": 0.0, "look": [-0.8, 0.0, 1.25], "holds": Things.make("cup", {"drink": Color("6f4526")})})
	person("street_m1", "summer_5", "chair", -0.80, 0.0, 0, -QUARTER, {"look": [-1.9, -0.05, 1.2]})
	cup(-1.14, -0.02, top, "2b1409")
	put("tea_set_01", -1.42, 0.10, top, 0.4, 0.8)
	top = put("round_wooden_table_02", 1.0, 0.1).y
	put("dining_chair_02", 0.42, 0.1, 0, QUARTER + 0.3)
	put("dining_chair_02", 1.62, 0.15, 0, -QUARTER + 0.4)
	put("potted_plant_04", 1.0, 0.1, top)
	put("potted_plant_02", 2.1, 0.3, 0, 0.4)


func cafe_mid() -> void:
	var top := put("WoodenTable_01", -1.0, 0.0).y
	put("bar_chair_round_01", -1.75, -0.45, 0, PI + 0.2, 0.72)
	put("bar_chair_round_01", -1.0, -0.45, 0, PI - 0.3, 0.72)
	put("classic_laptop", -0.5, 0.0, top, PI, 0.55)
	cup(-0.95, 0.0, top, "6f4526")
	put("dining_chair_02", -0.5, 0.45)
	person("street_f4", "summer_4", "room_types", -0.5, 0.42, 0, 0.0, {"look": [-0.45, -0.5, 0.95]})
	put("sofa_02", 1.35, 0.25)
	put("coffee_table_round_01", 1.3, -0.65, 0, 0.3, 0.8)
	person("street_m6", "summer_6", "hold_phone", 0.30, 0.3, 0, -0.5, {"holds": Things.make("phone", {"screen": Color("5f7286")}), "share": 0.5})


func restaurant_near() -> void:
	for row in [[-1.25, [["street_f1", "summer_1", -0.80, QUARTER, "room_bowl"], ["street_m5", "summer_6", 0.80, -QUARTER, "room_bite"]]], [1.2, [["street_f3", "summer_3", 0.82, -QUARTER, "room_bowl"]]]]:
		var x: float = row[0]
		var top := put("wooden_table_02", x, 0.0).y
		put("plastic_monobloc_chair_01", x - 0.85, 0.0, 0, QUARTER)
		put("plastic_monobloc_chair_01", x + 0.85, 0.05, 0, -QUARTER)
		for one: Array in row[1]:
			person(one[0], one[1], one[4], x + one[2], 0.0, 0, one[3], {"holds": Strangers._thing("low_eat")})
			soup(x + one[2] * 0.48, -0.02, top, 0.8 if one[2] < 0 else 0.5, 11 * people.size())
		put("wine_bottles_01", x, 0.12, top, 0.3, 0.7, 2)


func restaurant_mid() -> void:
	var top := put("painted_wooden_table", -1.1, 0.0).y
	for x: float in [-1.75, -1.1, -0.45]: put("folding_wooden_stool", x, -0.55, 0, 0.15 * sin(x * 7.0))
	person("street_f5", "summer_4", "room_bowl", -1.5, 0.44, top - 0.75, 0.0, {"tint": Color(0.75, 0.42, 0.28, 0.75), "holds": Strangers._thing("low_eat")})
	person("street_m4", "summer_8", "room_bite", -0.75, 0.44, top - 0.75, 0.0, {"holds": Strangers._thing("low_eat")})
	soup(-1.5, 0.08, top, 0.7, 31)
	soup(-0.75, 0.08, top, 0.4, 47)
	person("street_m7", "summer_7", "room_serves", 0.5, 0.0, 0, 0.5)
	soup(0.5 + 0.36 * sin(0.5), -0.36 * cos(0.5), 1.055, 1.0, 5)
	top = put("painted_wooden_table", 1.75, 0.2, 0, 0, 0.75).y
	put("folding_wooden_stool", 1.5, -0.4, 0, 0.1)
	put("folding_wooden_stool", 2.0, -0.38, 0, -0.2)


func salon_near() -> void:
	put("BarberShopChair_01", -1.4, 0.0, 0, 0.7)
	put("BarberShopChair_01", 0.75, 0.0, 0, 0.9)
	person("street_m2", "summer_8", "chair", -1.6, 0.22, 0.13, 0.7)
	person("street_f6", "summer_2", "room_cuts", -2.05, 0.50, 0, 1.15, {"tint": Color(0.9, 0.55, 0.55, 0.5)})
	block(Vector3(1.75, -0.15, 0), Vector3(0.45, 0.35, 0.86), Color(0.2, 0.15, 0.12))
	for k in 3: put("multi_cleaner_bottle", 1.85 + k * 0.12, 0.0, 0.86, 0.2 * k, 0.7)


func salon_mid() -> void:
	put("sofa_02", -1.0, 0.1)
	person("street_f7", "summer_3", "room_phone", -1.4, -0.1, 0, 0.1, {"holds": Things.make("phone", {"screen": Color("5f7286")})})
	put("coffee_table_round_01", 0.45, -0.2, 0, 0.0, 0.7)
	put("potted_plant_01", 1.05, 0.3)
	put("modern_arm_chair_01", 1.85, 0.1, 0, -0.35)


func clinic_near() -> void:
	for k in 4: put("plastic_monobloc_chair_01", -1.95 + k * 0.62, 0.1, 0, 0.05 * sin(k * 5.0))
	person("street_m3", "summer_7", "chair", -1.95, 0.02)
	person("street_f3", "summer_1", "room_phone", -0.71, 0.02, 0, 0.15, {"holds": Things.make("phone", {"screen": Color("5f7286")})})
	put("potted_plant_01", 0.85, 0.2)
	put("small_wooden_table_01", 1.65, 0.1, 0, 0.0, 0.9)


func clinic_mid() -> void:
	var top := put("metal_office_desk", -0.6, 0.0).y
	put("classic_laptop", -0.9, -0.05, top, PI, 0.55)
	put("medical_box", -0.05, -0.1, top, 0.2, 0.8)
	person("street_f6", "summer_2", "room_types", -0.80, 0.52, top - 0.75)
	person("street_m6", "summer_5", "stand_easy", 1.35, 0.2, 0, 0.5, {"share": 0.3})


# --- the second company: whoever has a shop next door to the first. Other people, other furniture, and other numbers of both

func cafe_near_2() -> void:
	var phone := {"holds": Things.make("phone", {"screen": Color("5f7286")})}
	put("small_wooden_table_01", -1.55, -0.15, 0, 0.0, 0.9)
	put("modern_arm_chair_01", -1.55, 0.55)
	person("street_m4", "summer_8", "room_phone", -1.55, 0.42, 0, 0.1, phone.merged({"tint": Color(0.42, 0.40, 0.34, 0.8)}))
	var top := put("coffee_table_round_01", 0.95, -0.25, 0, 0.5, 0.85).y
	put("modern_arm_chair_01", 0.25, 0.1, 0, 0.95)
	put("modern_arm_chair_01", 1.75, 0.1, 0, -0.95)
	person("street_f5", "summer_4", "chair", 0.33, 0.04, 0, 0.95, {"tint": Color(0.30, 0.42, 0.62, 0.8), "look": [1.7, 0.0, 1.15]})
	person("street_f7", "summer_1", "chair_eat", 1.67, 0.04, 0, -0.95, {"tint": Color(0.85, 0.72, 0.35, 0.75), "look": [0.35, 0.0, 1.15], "holds": Things.make("cup", {"drink": Color("7c3a10")})})
	cup(0.82, -0.25, top, "6f4526")
	put("potted_plant_04", -0.55, 0.45, 0, 0.6, 1.9)


func cafe_mid_2() -> void:
	put("sofa_02", -1.15, 0.25)
	person("street_m2", "summer_7", "chair", -1.5, 0.0, 0, -0.15, {"tint": Color(0.75, 0.74, 0.70, 0.8), "look": [-0.8, -0.1, 1.2]})
	person("street_f1", "summer_3", "room_phone", -0.78, 0.0, 0, 0.1, {"tint": Color(0.80, 0.32, 0.26, 0.7), "holds": Things.make("phone", {"screen": Color("5f7286")})})
	var top := put("coffee_table_round_01", -1.1, -0.7, 0, 0.3, 0.8).y
	cup(-1.3, -0.72, top, "2b1409")
	cup(-0.95, -0.66, top, "6f4526")
	top = put("round_wooden_table_02", 1.45, 0.0).y
	put("dining_chair_02", 0.85, 0.05, 0, QUARTER)
	put("dining_chair_02", 2.05, 0.05, 0, -QUARTER)
	put("classic_laptop", 1.55, 0.0, top, -QUARTER, 0.5)
	person("street_m3", "summer_6", "room_types", 2.0, 0.05, 0, -QUARTER)
	put("potted_plant_02", 0.2, 0.3, 0, 1.4)


func restaurant_near_2() -> void:
	var top := put("painted_wooden_table", 0.75, 0.0, 0, 0, 0.88).y
	var foot := top - 0.75
	for x: float in [0.1, 0.75, 1.4]: put("folding_wooden_stool", x, -0.5, 0, 0.2 * sin(x * 9.0), 0.9)
	for row in [["street_m2", "summer_5", 0.10, "room_bowl", 0.7], ["street_f6", "summer_2", 0.78, "room_bite", 0.4], ["street_m3", "summer_7", 1.42, "room_bowl", 0.9]]:
		person(row[0], row[1], row[3], row[2], 0.42, foot, 0.0, {"holds": Strangers._thing("low_eat"), "tint": {"street_m2": Color(0.62, 0.16, 0.13, 0.8), "street_f6": Color(0.9, 0.85, 0.7, 0.6), "street_m3": Color(0.25, 0.34, 0.50, 0.7)}[row[0]]})
		soup(row[2], 0.06, top, row[4], 13 * people.size())
	put("wine_bottles_01", 0.45, 0.1, top, 0.3, 0.7, 2)
	put("painted_wooden_table", -1.75, 0.1, 0, QUARTER, 0.7)
	put("folding_wooden_stool", -1.15, 0.1, 0, QUARTER, 0.9)


func restaurant_mid_2() -> void:
	for row in [[-1.22, [["street_f4", "summer_4", -0.80, QUARTER, "room_bite", Color(0.35, 0.45, 0.62, 0.8)]]], [1.22, [["street_m1", "summer_8", -0.80, QUARTER, "room_bowl", Color(0.85, 0.82, 0.74, 0.8)], ["street_f2", "summer_3", 0.80, -QUARTER, "room_bowl", Color(0.72, 0.36, 0.42, 0.7)]]]]:
		var x: float = row[0]
		var top := put("wooden_table_02", x, 0.0).y
		put("plastic_monobloc_chair_01", x - 0.85, 0.0, 0, QUARTER)
		put("plastic_monobloc_chair_01", x + 0.85, 0.05, 0, -QUARTER)
		for one: Array in row[1]:
			person(one[0], one[1], one[4], x + one[2], 0.0, 0, one[3], {"holds": Strangers._thing("low_eat"), "tint": one[5]})
			soup(x + one[2] * 0.48, -0.02, top, 0.6, 7 * people.size())
	person("street_f7", "summer_2", "room_serves", 0.05, 0.1, 0, -0.5)
	soup(0.05 - 0.36 * sin(0.5), 0.1 - 0.36 * cos(0.5), 1.055, 1.0, 5)


func salon_near_2() -> void:
	block(Vector3(-2.3, -0.15, 0), Vector3(0.45, 0.35, 0.86), Color(0.45, 0.42, 0.38))
	for k in 2: put("multi_cleaner_bottle", -2.15 + k * 0.14, 0.0, 0.86, 0.3 * k, 0.7, k)
	put("BarberShopChair_01", -0.85, 0.0, 0, -0.7)
	put("BarberShopChair_01", 1.35, 0.0, 0, -0.6)
	person("street_f5", "summer_1", "chair", 1.52, 0.22, 0.13, -0.6, {"tint": Color(0.30, 0.50, 0.48, 0.8)})
	person("street_m7", "summer_7", "room_cuts", 2.02, 0.50, 0, -1.1)


func salon_mid_2() -> void:
	put("modern_arm_chair_01", -1.75, 0.1, 0, 0.25)
	put("modern_arm_chair_01", -0.85, 0.15, 0, -0.1)
	person("street_m5", "summer_6", "room_phone", -0.85, 0.02, 0, -0.1, {"holds": Things.make("phone", {"screen": Color("5f7286")})})
	put("small_wooden_table_01", 0.05, 0.1, 0, 0.0, 0.85)
	put("potted_plant_04", 0.05, 0.1, 0.42)
	person("street_f3", "summer_2", "stand_easy", 1.3, 0.0, 0, -0.3, {"tint": Color(0.62, 0.42, 0.58, 0.7), "share": 0.4})
	put("potted_plant_02", 2.0, 0.3, 0, 0.9)


func clinic_near_2() -> void:
	for x: float in [-1.85, -1.23, 1.05, 1.67]: put("plastic_monobloc_chair_01", x, 0.1, 0, 0.05 * sin(x * 7.0))
	person("street_f7", "summer_4", "chair", -1.23, 0.02, 0, 0.12, {"tint": Color(0.86, 0.80, 0.66, 0.8)})
	person("street_m1", "summer_6", "room_phone", 1.05, 0.02, 0, -0.1, {"holds": Things.make("phone", {"screen": Color("5f7286")})})
	person("street_f1", "summer_3", "chair", 1.67, 0.02, 0, 0.1, {"tint": Color(0.30, 0.38, 0.56, 0.7)})
	put("small_wooden_table_01", -0.1, 0.1, 0, 0.0, 0.9)
	put("potted_plant_04", -0.1, 0.1, 0.45)


func clinic_mid_2() -> void:
	var top := put("metal_office_desk", 0.9, 0.0).y
	put("medical_box", 0.35, -0.1, top, -0.2, 0.8)
	put("classic_laptop", 1.15, -0.05, top, PI, 0.55)
	person("street_m4", "summer_8", "room_types", 1.20, 0.52, top - 0.75, 0.0, {"tint": Color(0.88, 0.88, 0.86, 0.85)})
	person("street_f4", "summer_1", "hold_phone", -1.3, 0.2, 0, 0.35, {"holds": Things.make("phone", {"screen": Color("5f7286")}), "share": 0.5})
	put("potted_plant_01", -2.05, 0.3)


# --- who stands at the back wall, four for each kind that has a counter. Six in a picture, with the edge of the counter 1.2 m above the lower edge of it

const COUNTER := [
	["street_f3", "summer_3", "room_leans", 0.2, 0.10, Color(1, 1, 1, 0)], ["street_m6", "summer_5", "room_works", 0.0, -0.15, Color(1, 1, 1, 0)],
	["street_f6", "summer_4", "room_stirs", 0.3, 0.20, Color(0.28, 0.24, 0.20, 0.8)], ["street_m3", "summer_6", "stand_easy", 0.7, -0.10, Color(1, 1, 1, 0)],
	["street_m7", "summer_7", "room_stirs", 0.3, 0.05, Color(1, 1, 1, 0)], ["street_f2", "summer_2", "room_works", 0.6, -0.10, Color(0.80, 0.35, 0.28, 0.6)],
	["street_m5", "summer_8", "room_leans", 0.4, 0.15, Color(0.88, 0.86, 0.80, 0.8)], ["street_f1", "summer_1", "room_stirs", 0.1, 0.10, Color(0.35, 0.45, 0.35, 0.7)],
	["street_f5", "summer_2", "room_leans", 0.2, 0.05, Color(0.86, 0.88, 0.88, 0.8)], ["street_m2", "summer_7", "stand_easy", 0.6, -0.10, Color(0.85, 0.87, 0.88, 0.85)],
	["street_f4", "summer_3", "room_works", 0.2, 0.15, Color(0.55, 0.70, 0.72, 0.7)], ["street_m1", "summer_6", "room_stirs", 0.5, 0.0, Color(0.60, 0.72, 0.78, 0.8)]]
## How high the edge of each kind's counter lies in the picture of its back wall: recipes/goods/rooms.py of the engine.
const EDGE := [1.000, 0.881, 1.0125]


func _counter(from: int) -> void:
	for k in 6:
		var row: Array = COUNTER[from + k]
		person(row[0], row[1], row[2], -2.0 + k * 0.8, 0.6, 1.2 - EDGE[(from + k) / 4] - 0.06, row[4], {"share": row[3], "tint": row[5]})


func counter_0() -> void: _counter(0)
func counter_1() -> void: _counter(6)
