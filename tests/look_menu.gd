extends SceneTree
## The title, the page of the senior in all clothes, and the key list, as pictures.
##   sh tools/mac.sh draw OUT tests/look_menu.gd -- --play --middle [--only title,custom,outfits,pause,keys]
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Keep := preload("res://addons/anka_world/interface/keep.gd")
var view: SubViewport
var game
var host


func _initialize() -> void: run.call_deferred()


func shot(name: String, seconds := 0.6) -> void:
	for i in roundi(seconds * 30.0):
		game.advance(1 / 30.0) if not host.blocked() else host.present(1 / 30.0)
		if i % 3 == 0: await Capture.draw(self)
	for i in 3: await Capture.draw(self)
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_jpg(OS.get_environment("OUT").path_join(name + ".jpg"), 0.9)


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var only := args[args.find("--only") + 1].split(",") if args.has("--only") else PackedStringArray(["title", "custom", "outfits", "pause", "keys"])
	view = Capture.attach(root)
	view.size = Vector2i(1280, 720)
	var began := Time.get_ticks_msec()
	game = load("res://main.tscn").instantiate()
	view.add_child(game)
	host = game.sandbox
	game.keep = Keep.new("user://test-menu")
	game.set_process(false)
	game.set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("open after %d ms" % (Time.get_ticks_msec() - began))
	began = Time.get_ticks_msec()
	host.present(0.0)
	print("vista after %d ms" % (Time.get_ticks_msec() - began))
	if "title" in only:
		await shot("1title", 1.0)
		host.vista._t = 48.0
		await shot("1title_far")
	host.menu.show_panel("custom")
	if "custom" in only: await shot("2custom", 1.5)
	if "outfits" in only:
		for i in 3:
			host.menu._wear(load("res://ui/picture.gd").HAIRS[i + 1], host.menu.OUTFITS[i + 1])
			await shot("3outfit%d" % i)
	host.menu.buttons.start.pressed.emit()
	host.story.fast_forward() if host.story.has_method("fast_forward") else null
	await shot("4start")
	quit()
