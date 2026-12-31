extends SceneTree
## Through the real sandbox and Ride on a flat street.
const Host := preload("res://tests/test_sandbox_host.gd")
const Scooter := preload("res://place/scooter.gd")
var failures := 0
var watch := Host.Watch.new()


func _initialize() -> void:
	OS.add_logger(watch)
	run.call_deferred()


func check(ok: bool, why: String) -> void:
	if ok: return
	failures += 1
	push_error(why)


func press(code: int, joy := false) -> void:
	for down in [true, false]:
		var event = InputEventJoypadButton.new() if joy else InputEventKey.new()
		if joy: event.button_index = code
		else:
			event.keycode = code
			event.physical_keycode = code
		event.pressed = down
		if event is InputEventJoypadButton:
			event.pressure = 1.0 if down else 0.0
		root.push_input(event, true)
		await process_frame


func click(button: Button) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_rect().get_center()
		event.global_position = event.position
		event.pressed = down
		root.push_input(event, true)
		await process_frame


func run() -> void:
	var game := Host.Fixture.new()
	root.add_child(game)
	game.keep = Host.Keep.new("user://test-tam")
	var host = game.sandbox
	var ride = game.ride
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	host.loc.language = "en"
	host.story.trip.hour = 11
	var line = host.story.line
	var shop = host.workshop
	var screen = shop.screen
	var old: Dictionary = game.snapshot().duplicate(true)
	old.novino.erase("scooter")
	shop.tick(1.0 / 60)
	check(not host.spots.rows.has("workshop"), "village still locked")
	line.set_fact("village.unlocked")
	shop.tick(1.0 / 60)
	ride.set_down(Transform3D(Basis(), shop._at))
	host.act("right")
	check(screen.visible and host.blocked(), "mounted E")
	check(shop.locks().size() == 12 and screen.buttons.paint.matte_black.disabled and screen.buttons.decal.bell.disabled, "locked choices visible")
	await press(JOY_BUTTON_B, true)
	check(not screen.visible, "B leaves")
	host.hud.hush()
	host.story.complete_activity("class", "english_art")
	shop.tick(1.0 / 60)
	check(host.hud.spoken_text.text == host.loc.t("custom.decal.unlocked"), "first class announces decals")
	host.hud.hush()
	shop.tick(1.0 / 60)
	check(not host.hud.spoken.visible and shop.locks().size() == 7, "no repeat, crew waits")
	line.set_fact("race.m8.won")
	check(not shop.locks().has("haiau_crew") and shop.locks().size() == 6, "race before reward")
	line.set_fact("garage.custom_paint")
	shop.tick(1.0 / 60)
	check(host.hud.spoken_text.text == host.loc.t("custom.paint.unlocked") and shop.locks().is_empty(), "M8 reward")
	host.hud.hush()
	ride.seated = false
	game.walker.place(shop._at)
	shop.tick(1.0 / 60)
	host.act("use")
	check(screen.visible, "E on foot")
	await process_frame
	await process_frame
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	check(screen.decal == "bell", "keyboard navigates and selects")
	await click(screen.buttons.paint.lagoon_teal)
	check(screen.paint == "lagoon_teal", "click selects paint")
	await press(JOY_BUTTON_DPAD_DOWN, true)
	await press(JOY_BUTTON_A, true)
	check(screen.paint == "graduation_red", "pad navigates and selects")
	await press(KEY_F8)
	check(screen.buttons.decal.bell.text == host.loc._ui.vi["custom.decal.bell"], "live language change")
	await press(KEY_F8)
	for id in Scooter.ART:
		screen.buttons.decal[id].pressed.emit()
		check(screen.decal == id and screen._bike.body.node("body", "paint").material_overlay != null, "preview " + id)
	for id in Scooter.PAINT:
		screen.buttons.paint[id].pressed.emit()
		check(screen._bike.sheet.finishes.paint.pigment == Scooter.PAINT[id], "paint " + id)
	await press(KEY_ESCAPE)
	check(not screen.visible and not host.menu.visible, "Escape closes only the workshop")
	check(shop.saved.paint == "" and not host.hud.spoken.visible, "back discards preview")
	host.act("use")
	screen.buttons.decal.class_12a1.pressed.emit()
	screen.buttons.paint.matte_black.pressed.emit()
	screen.close(true)
	check(host.hud._lines[0].line.who == "chu_tam", "Chú Tám at work")
	check(ride.car.body.finishes.paint.get_shader_parameter("coat_roughness") == 1.0, "matte topcoat")
	ride.set_down(Transform3D.IDENTITY)
	ride.enter()
	check(game.keep.write("workshop", game.snapshot()), "save seated")
	game.restore(old)
	check(shop.saved.decal == "" and shop.saved.paint == "" and ride.car.sheet.finishes.paint.pigment == Scooter.PAINT[""], "old save is original")
	game.restore(game.keep.read("workshop"))
	check(shop.saved.decal == "class_12a1" and shop.saved.paint == "matte_black" and ride.car.body.finishes.has("sticker"), "restore seated")
	host.hud.hush()
	shop.tick(1.0 / 60)
	check(not host.hud.spoken.visible, "no unlock replay on loading")
	game.walker.place(ride.leave())
	var donor := {"id": "other", "at": Transform3D(Basis(), Vector3(0, 0, -12)), "model": 2, "folder": Scooter.EVO, "paint": {"pigment": "#ff0000"}}
	ride.fleet.standing.append(donor)
	check(ride.take(donor), "park own and take another Evo")
	ride.enter()
	shop.tick(1.0 / 60)
	check(not host.spots.rows.has("workshop") and not ride.car.body.finishes.has("sticker"), "no prompt or sticker on another Evo")
	ride.seated = false
	game.walker.place(shop._at)
	shop.tick(1.0 / 60)
	host.act("use")
	screen.buttons.paint.lagoon_teal.pressed.emit()
	screen.close(true)
	check(ride.car.sheet.finishes.paint.pigment == "#ff0000", "other Evo stays red")
	check(game.keep.write("workshop", game.snapshot()), "parked save")
	game.restore(game.keep.read("workshop"))
	var parked: Dictionary = ride._returned[Scooter.OWN]
	check(parked.paint.pigment == Scooter.PAINT.lagoon_teal, "parked paint saved")
	var shown = ride.fleet._car(Scooter.OWN, parked.model, parked.livery)
	shop.sync()
	check(shown.body.finishes.has("sticker") and shown.sheet.finishes.paint.pigment == Scooter.PAINT.lagoon_teal, "standing in fleet")
	check(ride.take(parked), "take own back")
	shop.sync()
	check(ride.car.body.finishes.has("sticker") and ride.car.sheet.finishes.paint.pigment == Scooter.PAINT.lagoon_teal, "sticker and paint back")
	var film = host.scenes
	film._set = Node3D.new()
	film.add_child(film._set)
	film._stand(film.staging["open_eighteen/plaza_evo_handoff"].sets[0], Transform3D.IDENTITY)
	check(film._things.evo.body.finishes.has("sticker") and film._things.evo.sheet.finishes.paint.pigment == Scooter.PAINT.lagoon_teal, "filmed Evo")
	host.story.trip.hour = 22
	host.hud.hush()
	game.walker.place(shop._at)
	shop.tick(1.0 / 60)
	host.act("use")
	screen.buttons.decal[""].pressed.emit()
	screen.buttons.paint[""].pressed.emit()
	screen.close(true)
	check(not host.hud.spoken.visible and shop._tam == null and not ride.car.body.finishes.has("sticker"), "after hours, original again in silence")
	game.free()
	await process_frame
	OS.remove_logger(watch)
	check(watch.errors == 0, "no engine errors")
	print("Workshop failures=", failures)
	quit(int(failures > 0))
