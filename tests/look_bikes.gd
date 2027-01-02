extends SceneTree
## Draws scooters on a plain floor, the same views of each, by day, by night with their lamps on, and with a rider.
##   sh tools/mac.sh draw OUT tests/look_bikes.gd -- --bikes veryfast_e200,veryfast_grand,veryfast_k,veryfast_t,veryfast_v [--only front,rear,left,badge,tail,dash,ride,hands,night,night_rear,brake] [--paint 1]
## `--bikes` takes any folder of assets/bikes, so a design can be laid beside the one before.
const Astride := preload("res://place/astride.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
const Ride := preload("res://addons/anka_world/streets/ride.gd")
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
var world: Node3D
var sun := DirectionalLight3D.new()
var air := Environment.new()
var camera := Camera3D.new()
var view: SubViewport


func _initialize() -> void: run.call_deferred()


func said(name: String, usual: String) -> String:
	var args := OS.get_cmdline_user_args()
	return args[args.find(name) + 1] if args.has(name) else usual


func hour(night: bool) -> void:
	sun.light_energy = 0.03 if night else 1.0
	air.background_color = Color("0b0f18") if night else Color("aebcc6")
	air.ambient_light_energy = 0.05 if night else 0.7


func run() -> void:
	view = Capture.attach(root)
	view.size = Vector2i(960, 720)
	view.msaa_3d = Viewport.MSAA_4X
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
	world.add_child(camera)
	camera.make_current()
	var closet := Wardrobe.new()
	for id in said("--bikes", "veryfast_e200").split(","):
		var folder := "res://assets/bikes/" + id
		var car = Ride.Car.new()
		world.add_child(car)
		var paints: Array = Ride.Car.sheet_of(folder).get("paints", {}).values()
		var with := {"probe": false}
		if paints: with.paint = paints[int(said("--paint", "0")) % paints.size()]
		car.open(folder, with)
		var rider := Astride.new()
		world.add_child(rider)
		rider.dress(closet.dress("player"))
		for look in said("--only", ",".join(VIEWS.keys())).split(","):
			var night: bool = look.begins_with("night") or look == "brake"
			rider.visible = look in ["ride", "hands", "feet", "night", "night_rear", "brake"]
			hour(night)
			for i in 30:
				car.move(1.0 / 60, 0.0, 0.0)
				car.lights.sync(car.body, 1.0 / 60, night or rider.visible, look == "brake", 0, 0.0 if night else 1.0, 0.0)
				if rider.visible: rider.step(1.0 / 60, {"how": "astride", "at": car.global_transform, "car": car, "pillion": false, "speed": 6.0, "helmet": Color("e0b93c")})
			var shot: Array = VIEWS[look]
			camera.fov = shot[2]
			camera.look_at_from_position(shot[0], shot[1])
			for i in 3: await Capture.draw(self)
			var picture := view.get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			picture.save_jpg(OS.get_environment("OUT").path_join("%s_%s.jpg" % [id, look]), 0.92)
		print("drew ", id)
		car.free()
		rider.free()
	quit()
