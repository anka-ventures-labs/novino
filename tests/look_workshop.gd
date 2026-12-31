extends SceneTree
## sh tools/mac.sh draw OUT tests/look_workshop.gd -- --play --cheap
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Fixture := preload("res://tests/test_wheels.gd").Fixture
var view: SubViewport
var game
var host


func _initialize() -> void: run.call_deferred()


func shot(label: String) -> void:
	for i in 5: await Capture.draw(self)
	var frame := view.get_texture().get_image()
	frame.convert(Image.FORMAT_RGB8)
	frame.save_jpg(OS.get_environment("OUT").path_join(label + ".jpg"), .96)
	print(label, " ", frame.get_size())


func run() -> void:
	view = Capture.attach(root)
	game = Fixture.new()
	view.add_child(game)
	print("Town ready")
	host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	var shop = host.workshop
	var screen = shop.screen
	var line = host.story.line
	line.set_fact("village.unlocked")
	shop.tick(1.0 / 60)
	shop.open()
	await shot("locked")
	screen.close()
	for fact in ["class.english_art.1", "race.m8.won", "garage.custom_paint"]: line.set_fact(fact)
	shop.open()
	screen.buttons.decal.class_12a1.button_pressed = true
	screen.buttons.decal.class_12a1.pressed.emit()
	screen.buttons.paint.graduation_red.button_pressed = true
	screen.buttons.paint.graduation_red.pressed.emit()
	for size in [Vector2i(1280, 720), Vector2i(2560, 1080)]:
		view.size = size
		view.size_2d_override = Vector2i(size.x * 720. / size.y, 720)
		view.size_2d_override_stretch = true
		for language in ["en", "vi"]:
			host.loc.language = language
			await shot(language + str(size.x))
	screen.close(true)
	view.size = Vector2i(1280, 720)
	view.size_2d_override = view.size
	host.hud.hide()
	game.hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.place = JSON.parse_string(FileAccess.get_file_as_string("res://data/place.json"))
	game.clock = Fixture.Clock.new(game.place.latitude.value, game.place.declination.value, 0)
	game.rig = preload("res://place/rig.gd").new()
	game.add_child(game.rig)
	game.rig.setup(game.air())
	game.rig.sun.shadow_enabled = true
	game.rig.sun.directional_shadow_max_distance = 100
	var world := WorldEnvironment.new()
	world.environment = game.rig.environment
	game.add_child(world)
	game.town.reach = 180
	for key in ["finish", "ground", "furniture"]:
		var part = load("res://place/" + key + ".gd").new()
		game.add_child(part)
		game.parts[key] = part
		part.setup(game)
		print("Dressed ", key)
	game.hour = 14
	var ride = game.ride
	var drive = game.parts.driving
	var at: Vector3 = host.wheels.point("haiau_start")
	drive.put(at, Vector3.FORWARD)
	ride.seated = false
	drive.rider.hide()
	drive.passenger.hide()
	game.light()
	game.fill(ride.car.position)
	game.camera.make_current()
	game.camera.fov = 33
	for look in [["class_12a1", "matte_black"], ["lagoon_wave", "graduation_red"], ["haiau_crew", "lagoon_teal"]]:
		shop.saved = {"decal": look[0], "paint": look[1]}
		shop.dress(ride.car)
		for side in [-1, 1]:
			for distance in [1.2, 5.0]:
				var pose: Transform3D = ride.car.transform
				var aim := Vector3(0, .51, .32) if distance < 2 else Vector3(0, .62, .02)
				var eye: Vector3 = pose * (aim + Vector3(side, .17, .24) * distance)
				game.camera.look_at_from_position(eye, pose * aim)
				for i in 3:
					game.light()
					drive.step(.04, eye)
					await Capture.draw(self)
				await shot("%s_%s_%s" % [look[0], "left" if side < 0 else "right", "near" if distance < 2 else "far"])
	quit()
