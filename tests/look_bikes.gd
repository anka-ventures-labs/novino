extends SceneTree
## Draws scooters on a plain floor, the same views of each, by day, by night with their lamps on, and with a rider.
##   sh tools/mac.sh draw OUT tests/look_bikes.gd -- --bikes veryfast_e200,veryfast_grand,veryfast_k,veryfast_t,veryfast_v [--only front,rear,left,badge,tail,dash,ride,hands,night,night_rear,brake] [--paint 1]
##   ... -- --street --bikes ... [--only street,street_rear,street_night,street_night_rear]   the same in the street of the game, dressed as it is played
##   ... -- --street --steps --bikes ...   the copies that traffic draws from afar, each before and after the distance at which it changes, by day and by night
## `--bikes` takes any folder of assets/bikes, so a design can be laid beside the one before.
const Astride := preload("res://place/astride.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
const Ride := preload("res://addons/anka_world/streets/ride.gd")
const Fleet := preload("res://addons/anka_world/streets/fleet.gd")
const Capture := preload("res://addons/anka_world/lab/capture.gd")
## Where the camera stands, where it looks, and how wide.
const VIEWS := {
	"front": [Vector3(-1.55, 1.35, -2.75), Vector3(0, 0.62, -0.02), 30.0], "rear": [Vector3(1.75, 1.35, 2.75), Vector3(0, 0.60, 0.02), 30.0],
	"left": [Vector3(-3.6, 0.85, 0), Vector3(0, 0.62, 0), 30.0], "badge": [Vector3(-0.35, 1.02, -1.75), Vector3(0, 0.84, -0.4), 24.0],
	"tail": [Vector3(0.45, 0.95, 2.1), Vector3(0, 0.64, 0.8), 20.0], "flank": [Vector3(1.6, 0.75, 0.95), Vector3(0.15, 0.56, 0.5), 24.0],
	"dash": [Vector3(0, 1.62, 0.25), Vector3(0, 1.06, -0.25), 26.0],
	"ride": [Vector3(-2.2, 1.5, -3.2), Vector3(0, 0.82, 0), 32.0], "hands": [Vector3(-0.75, 1.55, -0.95), Vector3(0, 1.05, -0.12), 34.0], "feet": [Vector3(-1.5, 0.75, -0.35), Vector3(0, 0.42, -0.1), 30.0],
	"night": [Vector3(-1.1, 1.2, -3.1), Vector3(0, 0.66, 0), 30.0], "night_rear": [Vector3(0.9, 1.15, 3.1), Vector3(0, 0.66, 0), 30.0], "brake": [Vector3(0.9, 1.15, 3.1), Vector3(0, 0.66, 0), 30.0],
}
## The same in the street.
const STREET := {
	"street": [Vector3(-1.9, 1.35, -3.0), Vector3(0, 0.80, 0), 36.0], "street_rear": [Vector3(2.0, 1.45, 3.1), Vector3(0, 0.80, 0), 36.0],
	"street_night": [Vector3(-1.5, 1.25, -3.3), Vector3(0, 0.80, 0), 36.0], "street_night_rear": [Vector3(1.6, 1.35, 3.3), Vector3(0, 0.80, 0), 36.0],
}
var world: Node3D
var game
var pose := Transform3D.IDENTITY
var sun := DirectionalLight3D.new()
var air := Environment.new()
var camera := Camera3D.new()
var view: SubViewport


func _initialize() -> void: run.call_deferred()


func said(name: String, usual: String) -> String:
	var args := OS.get_cmdline_user_args()
	return args[args.find(name) + 1] if args.has(name) else usual


func hour(night: bool) -> void:
	if game:
		game.hour = 20.5 if night else 14.0
		game.light()
		return
	sun.light_energy = 0.03 if night else 1.0
	air.background_color = Color("0b0f18") if night else Color("aebcc6")
	air.ambient_light_energy = 0.05 if night else 0.7


func run() -> void:
	view = Capture.attach(root)
	view.size = Vector2i(960, 720)
	view.msaa_3d = Viewport.MSAA_4X
	if OS.get_cmdline_user_args().has("--street"): street()
	else: floor_only()
	world.add_child(camera)
	camera.make_current()
	var closet := Wardrobe.new()
	if OS.get_cmdline_user_args().has("--steps"):
		await steps()
		quit()
		return
	var views: Dictionary = STREET if game else VIEWS
	var was := true
	for id in said("--bikes", "veryfast_e200").split(","):
		var folder := "res://assets/bikes/" + id
		var car = Ride.Car.new()
		world.add_child(car)
		var paints: Array = Ride.Car.sheet_of(folder).get("paints", {}).values()
		var with := {"probe": false}
		if paints: with.paint = paints[int(said("--paint", "0")) % paints.size()]
		car.open(folder, with)
		car.transform = pose
		var rider := Astride.new()
		world.add_child(rider)
		rider.dress(closet.dress("player"))
		for look in said("--only", ",".join(views.keys())).split(","):
			var night: bool = look.contains("night") or look == "brake"
			rider.visible = look in ["ride", "hands", "feet", "night", "night_rear", "brake"] or look.begins_with("street")
			hour(night)
			for i in 30:
				car.move(1.0 / 60, 0.0, 0.0)
				car.lights.sync(car.body, 1.0 / 60, night or rider.visible, look == "brake", 0, 0.0 if night else 1.0, 0.0)
				if rider.visible: rider.step(1.0 / 60, {"how": "astride", "at": car.global_transform, "car": car, "pillion": false, "speed": 6.0, "helmet": Color("e0b93c")})
			var shot: Array = views[look]
			camera.fov = shot[2]
			camera.look_at_from_position(pose * shot[0], pose * shot[1])
			# The eye gets used to another hour slowly.
			for i in 45 if game and night != was else 3: await Capture.draw(self)
			was = night
			var picture := view.get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			picture.save_jpg(OS.get_environment("OUT").path_join("%s_%s.jpg" % [id, look]), 0.92)
		print("drew ", id)
		car.free()
		rider.free()
	quit()


func floor_only() -> void:
	world = Node3D.new()
	view.add_child(world)
	sun.rotation = Vector3(-0.8, 2.5, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var around := WorldEnvironment.new()
	air.background_mode = Environment.BG_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("b8c4cf")
	air.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.glow_enabled = true
	around.environment = air
	world.add_child(around)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(30, 30)
	ground.material_override = StandardMaterial3D.new()
	ground.material_override.albedo_color = Color("8c8f92")
	ground.material_override.roughness = 0.9
	world.add_child(ground)


## The street before the school of Hai Au, with its ground, its trees and its light.
func street() -> void:
	game = load("res://tests/test_wheels.gd").Fixture.new()
	world = game
	view.add_child(game)
	var host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	host.hud.hide()
	game.hud.hide()
	game.place = JSON.parse_string(FileAccess.get_file_as_string("res://data/place.json"))
	game.clock = load("res://tests/test_wheels.gd").Fixture.Clock.new(game.place.latitude.value, game.place.declination.value, 0)
	game.rig = preload("res://place/rig.gd").new()
	game.add_child(game.rig)
	game.rig.setup(game.air())
	game.rig.sun.shadow_enabled = true
	game.rig.sun.directional_shadow_max_distance = 100
	var around := WorldEnvironment.new()
	around.environment = game.rig.environment
	game.add_child(around)
	game.town.reach = 180
	for key in ["finish", "ground", "furniture"]:
		var part = load("res://place/" + key + ".gd").new()
		game.add_child(part)
		game.parts[key] = part
		part.setup(game)
	game.hour = 14
	# Where the game itself would set a scooter down; then its own one goes out of the picture.
	var drive = game.parts.driving
	drive.put(host.wheels.point("haiau_start"), Vector3.FORWARD)
	game.ride.seated = false
	pose = game.ride.car.transform
	for one in [game.ride.car, drive.rider, drive.passenger]: one.hide()
	game.light()
	game.fill(pose.origin)
	print("Street ready")


## Whole, richer copy, light copy: the same scooter from the same place, through a long lens.
func steps() -> void:
	for id in said("--bikes", "veryfast_e200").split(","):
		for night in [false, true]:
			hour(night)
			for one in [["whole", INF, 0.0, 14.0], ["mid", 0.01, 999.0, 14.0], ["mid", 0.01, 999.0, 40.0], ["far", 0.01, 0.0, 40.0]]:
				var fleet := Fleet.new()
				world.add_child(fleet)
				fleet.near = one[1]
				fleet.most = 0
				fleet.mid_reach = one[2]
				fleet.dress([{"folder": "res://assets/bikes/" + id, "as": "motorcycle"}])
				var away: float = one[3]
				camera.fov = rad_to_deg(2 * atan(0.95 / away))
				var way := Vector3(-0.28, 0, -0.96) if OS.get_cmdline_user_args().find("--behind") < 0 else Vector3(-0.28, 0, 0.96)
				camera.look_at_from_position(pose * (way.normalized() * away + Vector3(0, 1.6, 0)), pose * Vector3(0, 0.62, 0))
				for i in 30:
					fleet.show_rows([{"id": 1, "model": 0, "at": pose, "v": 0.0, "turn": 0, "empty": true, "steer": 0.0, "awake": true}], 0.02, 0.02, camera, {"daylight": 0.0 if night else 1.0, "lamps": 1 if night else 2})
					await Capture.draw(self)
				var picture := view.get_texture().get_image()
				picture.convert(Image.FORMAT_RGB8)
				picture.save_jpg(OS.get_environment("OUT").path_join("%s_%s_%d%s.jpg" % [id, one[0], one[3], "_night" if night else ""]), 0.92)
				fleet.free()
		print("stepped ", id)
