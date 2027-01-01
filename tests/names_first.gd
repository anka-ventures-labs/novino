extends SceneTree
# How long the first pictures of the game take while the names of the shops are made, behind the title as a player has it.
#   sh tools/mac.sh draw OUT tests/names_first.gd -- --play --middle --tight
# --pictures N: so many pictures in place of 140. --nameless: no name is made, to see what the title takes by itself. --tight: without waiting for the screen, as behind a locked one.
# Says each picture in ms, the longest and the middle one while names are made, and after which picture and how many seconds they hang.

var took := PackedFloat32Array()
# What this computer's own side had to do in it, without waiting for the card or for other programs on it: scripts, and what the engine sends.
var own := PackedFloat32Array()


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var tight := args.has("--tight")
	if args.has("--nameless"): load("res://addons/anka_world/fronts/boards.gd").set("MOST", 0)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# One step here is one picture, as in the game. Else the engine draws by itself as well.
	RenderingServer.render_loop_enabled = not tight
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	var fronts = main.parts.finish.fronts
	if args.has("--nameless"): for one in fronts.find_children("*", "SubViewport", false, false): one.free()
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var hung := -1
	var until := 0.0
	var began := Time.get_ticks_usec()
	var from := began
	for i in int(args[args.find("--pictures") + 1]) if args.has("--pictures") else 140:
		await process_frame
		var mine := Time.get_ticks_usec() - from
		if tight: RenderingServer.force_draw(false)
		else: await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		took.append((now - from) / 1000.0)
		own.append(mine / 1000.0 + RenderingServer.get_frame_setup_time_cpu() + RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()))
		from = now
		if hung < 0 and fronts.named():
			hung = i + 1
			until = (now - began) / 1e6
	print("each picture, ms: ", " ".join(Array(took).map(func(t): return "%.0f" % t)))
	print("this computer's side of each, ms: ", " ".join(Array(own).map(func(t): return "%.1f" % t)))
	print("names hung after picture %d, %.2f s after the first could be drawn" % [hung, until])
	# The first three are those of a start: everything that stands at the title goes to the card with them.
	for part in [["while they are made", 3, hung if hung > 0 else 60], ["after that", hung if hung > 0 else 60, took.size()]]:
		var some := took.slice(part[1], part[2])
		some.sort()
		if some: print("%s: %d pictures, middle %.1f, one in ten over %.1f, longest %.1f ms" % [part[0], some.size(), some[some.size() / 2], some[some.size() * 9 / 10], some[-1]])
	quit()
