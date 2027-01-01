extends SceneTree
# How long the first pictures of the game take while the names of the shops are made, behind the title as a player has it.
#   sh tools/mac.sh draw OUT tests/names_first.gd -- --play --middle --tight
# --pictures N: so many pictures in place of 140. --nameless: no name is made, to see what the title takes by itself. --tight: without waiting for the screen, as behind a locked one.
# --again N: once the town stands still, the names are made N times more with letters that nobody has cut yet, by turns with none. Said of each picture, without names and with them: the least it ever
# took, which leaves out what other programs on the computer do, and the middle and the longest of the rounds, for the least also hides a wait that comes only now and then.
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
	# Every start here is the first. With a save of an earlier run the town went on with a ride, and each run left one for the next.
	main.saves = "user://test-names"
	root.add_child(main)
	main.keep = null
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
	if args.has("--again"): await again(int(args[args.find("--again") + 1]), main.parts.finish, tight)
	quit()


func again(times: int, finish: Node, tight: bool) -> void:
	const Boards := preload("res://addons/anka_world/fronts/boards.gd")
	const LONG := 52
	# For each of the four kinds and each picture, what it took in each round.
	var all := [[], [], [], []]
	for k in 4: for i in LONG: all[k].append([])
	var made := 0
	for t in times * 2:
		var named := t % 2
		var boards: SubViewport = null
		var faces := Boards.fonts("res://assets/finish/common/fonts") if named else {}
		for i in 8 + LONG:
			if i == 8 and named:
				boards = Boards.new()
				finish.fronts.add_child(boards)
				var words: Array = finish.finish.how.walls.signs.slice(0, Boards.MOST)
				made = words.size()
				boards.draw(words, faces)
			var from := Time.get_ticks_usec()
			await process_frame
			var mine := Time.get_ticks_usec() - from
			if tight: RenderingServer.force_draw(false)
			else: await RenderingServer.frame_post_draw
			if i < 8: continue
			all[named][i - 8].append((Time.get_ticks_usec() - from) / 1000.0)
			all[named + 2][i - 8].append(mine / 1000.0 + RenderingServer.get_frame_setup_time_cpu())
		if boards: boards.queue_free()
	for k in 4: for rounds: Array in all[k]: rounds.sort()
	for how in [["least", 0], ["middle", times / 2], ["longest", times - 1]]:
		for k in 4:
			var line: Array = all[k].map(func(rounds): return rounds[how[1]])
			print("%s, %s, %s of %d, ms: %s" % [["without names", "%d names" % made][k % 2], ["whole picture", "scripts and what the engine gets ready"][k / 2], how[0], times, " ".join(line.map(func(x): return "%.1f" % x))])
			if k == 1: print("longest picture by the %s: %.1f ms without names, %.1f ms with them" % [how[0], all[0].map(func(rounds): return rounds[how[1]]).max(), line.max()])
