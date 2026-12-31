extends SceneTree

const Host := preload("res://tests/test_sandbox_host.gd")
var failures := 0


func _initialize() -> void: run.call_deferred()


func check(ok: bool, why: String) -> void:
	if ok: return
	failures += 1
	push_error(why)


func run() -> void:
	var game := Host.Fixture.new()
	root.add_child(game)
	var host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	host.story.line.set_fact("class.civic.1")
	var lawn := StaticBody3D.new()
	var patch := CollisionShape3D.new()
	patch.shape = BoxShape3D.new()
	patch.shape.size = Vector3(3, 0.1, 3)
	lawn.set_meta("surfaces", ["grass"])
	lawn.add_child(patch)
	game.add_child(lawn)
	lawn.position = game.ride.car.position - Vector3.UP * 0.05
	await physics_frame
	await physics_frame
	var words: Dictionary = host._guard_lines.bql_security
	var last := -1
	for reason in [1, 1, 3, 3, -1, -1]:
		host.heat.search.alert(1, 30, "", 0)
		lawn.position.x = 0 if reason == 1 else 10
		await physics_frame
		game.ride.driver.drive.speed = 23.0 if reason == 3 else 0.0
		host._look_round()
		check(host._excuse == reason, "grass or speed remembered from the seat")
		game.ride.driver.drive.stop()
		if game.ride.seated: game.walker.place(game.ride.leave())
		var guard: Dictionary = host.guards._add("", host.position() + Vector3.FORWARD * 2)
		guard.chase = 1.0
		host._warning(2.0)
		host.act("use")
		var n: int = host._last_pair
		check(n != last and n in [0,1,2,3], "fresh answer")
		if reason >= 0 and reason != last: check(n == reason, "matches offence")
		else: check(n in [0, 2], "general apology")
		var lines: Array = host.hud._lines
		check(lines.size() == 2 and lines[0].line == words.talked_over_player[n].merged({"who": "player"})
			and lines[1].line == words.talked_over_guard[n].merged({"who": "bql_guard"}), "paired in both languages")
		last = n
		host.restore(host.snapshot())
		check(host._last_pair == n and host.heat.level() == 0, "resolved warning survives load")
		game.ride.enter()
	game.free()
	print("Guard pairs failures=", failures)
	quit(int(failures > 0))
