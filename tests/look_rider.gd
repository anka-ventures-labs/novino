extends SceneTree
## Draws people of the cast on scooters, close up on a plain floor.
##   sh tools/mac.sh draw OUT tests/look_rider.gd -- --play
const Astride := preload("res://place/astride.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
const Ride := preload("res://addons/anka_world/streets/ride.gd")
const Capture := preload("res://addons/anka_world/lab/capture.gd")


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var view := Capture.attach(root)
	view.size = Vector2i(960, 720)
	var world := Node3D.new()
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.7, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("aebcc6")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("b8c4cf")
	air.environment.ambient_light_energy = 0.7
	air.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	world.add_child(air)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(20, 20)
	world.add_child(floor_)
	var camera := Camera3D.new()
	camera.fov = 34
	world.add_child(camera)
	camera.make_current()
	var closet := Wardrobe.new()
	for row in [["vinfast_evo200", "player", 0.0, 0.0], ["vinfast_evo200", "nam", 9.0, 0.35], ["vinfast_theon_s", "tu", 9.0, -0.2], ["vinfast_evo200", "player", 0.0, 0.0, "linh"]]:
		var car = Ride.Car.new()
		world.add_child(car)
		car.open("res://assets/bikes/" + row[0], {"probe": false, "pigment": "#d9a21e"})
		var riders := []
		for id in [row[1]] + ([row[4] if row.size() > 4 else "nam"] if row[1] == "player" else []):
			var one := Astride.new()
			world.add_child(one)
			one.dress(closet.dress(id))
			riders.append(one)
		for i in 60:
			car.move(1.0 / 60, row[2], row[3])
			for k in riders.size(): riders[k].step(1.0 / 60, {"how": "astride", "at": car.global_transform, "car": car, "pillion": k == 1, "speed": row[2], "helmet": Color("e0b93c") if row[1] != "tu" else Color("202126")})
		for shot in [["side", Vector3(-3.4, 1.2, -0.6), Vector3(0, 0.85, 0.1)], ["front", Vector3(-1.5, 1.6, -2.9), Vector3(0, 0.95, 0)], ["head", Vector3(-0.75, 1.62, -1.0), Vector3(0, 1.42, 0.05)], ["hands", Vector3(-0.75, 1.55, -0.95), Vector3(0, 1.05, -0.12)], ["back", Vector3(1.8, 1.7, 2.6), Vector3(0, 0.9, 0)]]:
			camera.look_at_from_position(shot[1], shot[2])
			await Capture.draw(self)
			await Capture.draw(self)
			var picture := view.get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			picture.save_jpg(OS.get_environment("OUT").path_join("%s_%s%s_%s.jpg" % [row[1], row[0], "_" + row[4] if row.size() > 4 else "", shot[0]]), 0.88)
		car.free()
		for one in riders: one.free()
	quit()
