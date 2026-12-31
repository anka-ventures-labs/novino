extends SceneTree
## The game as it starts for a player, running by itself, played with nothing but key presses and clicks. Finds what only shows when everything runs.
##   sh tools/mac.sh draw OUT tests/live.gd --fixed-fps 60 -- --play --middle
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Keep := preload("res://addons/anka_world/interface/keep.gd")
var view: SubViewport
var game
var host
var shots := 0
var bad := 0


func _initialize() -> void: run.call_deferred()


func check(ok: bool, what: String) -> void:
	if ok: return
	bad += 1
	push_error("LIVE " + what)


func wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await process_frame
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	# One for whoever asks what is held, one for whoever waits for an event.
	Input.parse_input_event(event)
	view.push_input(event, true)


func press(code: int, seconds := 0.05) -> void:
	key(code, true)
	await wait(seconds)
	key(code, false)
	await wait(0.1)


func click(button: Control) -> void:
	var at := button.get_global_rect().get_center()
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		view.push_input(event, true)
		await wait(0.05)


func shot(name: String) -> void:
	for i in 3: await Capture.draw(self)
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_jpg(OS.get_environment("OUT").path_join("%02d_%s.jpg" % [shots, name]), 0.88)
	shots += 1


func run() -> void:
	view = Capture.attach(root)
	view.size = Vector2i(1280, 720)
	view.handle_input_locally = true
	game = load("res://main.tscn").instantiate()
	view.add_child(game)
	host = game.sandbox
	game.keep = Keep.new("user://test-live")
	await wait(1.0)
	await shot("title")
	check(host.menu.visible and not host.started and host.vista.now == "title", "opens with the title over the town")
	await click(host.menu.buttons.new)
	await wait(0.3)
	await shot("who")
	await click(host.menu.buttons.start)
	await wait(2.5)
	check(host.scenes.playing() and host.vista.now == "" and absf(game.hour - 7.33) < 0.2, "the first scene begins, at its own hour: %.2f" % game.hour)
	await shot("scene")
	var scenes := 0
	for i in 40:
		if not host.scenes.playing(): break
		await press(KEY_ESCAPE)
		await wait(0.25)
		scenes += 1
	check(not host.scenes.playing(), "Esc skips the scene, twice pressed at most: %d" % scenes)
	await wait(1.0)
	await shot("rides")
	check(game.state() == "car", "on the scooter")
	var from: Vector3 = host.position()
	await press(KEY_W, 4.0)
	await shot("drove")
	check(host.position().distance_to(from) > 12.0, "W drives: %.1f m" % host.position().distance_to(from))
	await press(KEY_S, 2.5)
	await wait(1.0)
	await press(KEY_F)
	await wait(1.0)
	check(game.state() == "foot", "F gets off")
	await shot("off")
	check(game.parts.driving.waiting != null and game.parts.driving.waiting.visible, "Nam waits beside the scooter")
	from = host.position()
	key(KEY_SHIFT, true)
	await press(KEY_W, 2.0)
	await shot("runs")
	key(KEY_SHIFT, false)
	check(host.position().distance_to(from) > 2.0, "Shift and W run: %.1f m" % host.position().distance_to(from))
	await press(KEY_F8)
	check(host.loc.language == "vi", "F8 changes the language")
	await wait(0.4)
	await shot("vietnamese")
	await press(KEY_SLASH)
	await wait(0.3)
	await shot("keys")
	check(not host.hud.visible and game.hud.credit.get_global_rect().end.y <= 720.0 and not game.hud.credit.get_global_rect().intersects(game.hud.guide.get_global_rect()), "the key list, with the licences under it: %s" % game.hud.credit.get_global_rect())
	await press(KEY_SLASH)
	await press(KEY_F8)
	await press(KEY_ESCAPE)
	await wait(0.3)
	check(host.menu.visible, "Esc opens the menu")
	await shot("menu")
	await click(host.menu.buttons.continue)
	await wait(0.4)
	check(not host.menu.visible, "Continue goes on")
	await shot("goes_on")
	print("LIVE OK" if not bad else "LIVE FAILED: %d" % bad)
	quit(int(bad > 0))
