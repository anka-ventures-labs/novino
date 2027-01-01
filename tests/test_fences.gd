extends SceneTree
## The camera behind the player stays on the player's side of school fences and garden walls, calmly, and for next to nothing: place/fences.gd.
##   NOVINO_LIMIT=300 sh tools/mac.sh test tests/test_fences.gd -- --play --cheap
const Main := preload("res://main.gd")
const DT := 1.0 / 60.0
## The fence of Brighton College, which stood between the player and the camera in M3 and M4.
const A := Vector2(-832.206, 196.633)
const B := Vector2(-790.364, 129.971)
var game
var bad := 0


func _initialize() -> void: run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "BAD  ", what)
	if not ok: bad += 1


static func side(p: Vector3, a: Vector2, b: Vector2) -> float: return (b - a).normalized().cross(Vector2(p.x, p.z) - a)


func stand(at: Vector3, yaw: float) -> void:
	game.walker.place(at)
	game.yaw = yaw
	game.pitch = 0.0
	game.parts.shoulder.view.reset()


# Every step of the eye beside the body's own, the largest, and the eye's largest change of pace.
func walk(seconds: float, move: Vector2, run_ := false) -> Dictionary:
	game.hands = {"move": move, "run": run_}
	var out := {"jump": 0.0, "jerk": 0.0, "crossed": 0, "short": INF, "long": 0.0}
	var eye: Vector3 = game.parts.shoulder.eye(DT).origin
	var body: Vector3 = game.walker.body
	var last := 0.0
	for i in roundi(seconds / DT):
		game.walker.step(DT, move, game.yaw, 5.0 if run_ else 1.6)
		var now: Vector3 = game.parts.shoulder.eye(DT).origin
		var gap: float = ((now - game.walker.body) - (eye - body)).length()
		if i > 20:
			out.jump = maxf(out.jump, gap)
			out.jerk = maxf(out.jerk, absf(gap - last))
			out.short = minf(out.short, game.parts.shoulder.view.boom.length)
			out.long = maxf(out.long, game.parts.shoulder.view.boom.length)
		if side(now, A, B) * side(game.walker.body, A, B) < 0.0: out.crossed += 1
		last = gap
		eye = now
		body = game.walker.body
	return out


func run() -> void:
	game = Main.new()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.sandbox.start_new_game({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	var view = game.parts.shoulder
	var fences = view.fences
	var footing = game.town.footing
	check(fences._rows.size() > 900, "%d fences are known" % fences._rows.size())

	var way := (B - A).normalized()
	var out_ := Vector2(-way.y, way.x)
	var spot := func(along: float, off: float) -> Vector3:
		var p := A.lerp(B, along) + out_ * off
		return Vector3(p.x, footing.floor_height_at(Vector3(p.x, 0, p.y)), p.y)
	for off: float in [-1.4, 1.4]:
		var at: Vector3 = spot.call(0.62, off)
		# The back to the fence: `yaw` looks along -Z.
		var ahead := out_ * signf(off)
		stand(at, atan2(-ahead.x, -ahead.y))
		var kept: Vector3 = view.eye(0.0).origin
		var long: float = view.view.boom.length
		view.fences = null
		stand(at, atan2(-ahead.x, -ahead.y))
		var before: Vector3 = view.eye(0.0).origin
		view.fences = fences
		check(side(before, A, B) * side(at, A, B) < 0.0, "without the fences the eye stood on the other side, %.2f m from the player" % before.distance_to(at))
		check(side(kept, A, B) * side(at, A, B) > 0.0, "with them it stays on this side, %.2f m behind" % long)
		check(not fences.between(at + Vector3.UP, at + Vector3.UP + Vector3(ahead.x, 0, ahead.y) * 3.0), "nothing stands the other way")
		check(fences.between(at + Vector3.UP, at + Vector3.UP - Vector3(ahead.x, 0, ahead.y) * 3.0), "a fight's camera is stopped as well")
		check(not fences.between(at + Vector3.UP * 3.0, at + Vector3.UP * 3.0 - Vector3(ahead.x, 0, ahead.y) * 3.0), "but not over the top")

	# Along it, near and a little further off, at a walk and at a run, straight and at a slant.
	for off: float in [0.5, 1.0, 1.8, 3.0]:
		for turn: float in [0.0, 0.25, -0.25]:
			var at: Vector3 = spot.call(0.25, off)
			stand(at, atan2(-way.x, -way.y) + turn)
			var seen := walk(5.0, Vector2(0, 1).rotated(-turn), off > 1.5)
			check(seen.crossed == 0 and seen.jump < 0.09 and seen.jerk < 0.035, "%.1f m beside it, looking %+.2f: steps %.3f m, changes %.3f m, arm %.2f to %.2f m, %d pictures through it" % [off, turn, seen.jump, seen.jerk, seen.short, seen.long, seen.crossed])
	# Turning round on the spot.
	stand(spot.call(0.62, 1.2), 0.0)
	var most := 0.0
	var eye: Vector3 = view.eye(DT).origin
	var through := 0
	for i in 360:
		game.yaw += TAU / 360.0 * 2.0
		var now: Vector3 = view.eye(DT).origin
		most = maxf(most, now.distance_to(eye))
		eye = now
		if side(now, A, B) < 0.0 and i > 2: through += 1
	check(through == 0 and most < 0.25, "twice round at 120 degrees a second: steps of %.3f m at most, %d pictures through it" % [most, through])

	# Everywhere else in the town, on both sides of each fence.
	var asked := 0
	var wrong := 0
	var wrong_before := 0
	for row in fences._rows:
		var a := Vector2(row[0], row[1])
		var b := Vector2(row[2], row[3])
		if a.distance_to(b) < 3.0: continue
		var over := (b - a).normalized().orthogonal()
		for s: float in [-1.0, 1.0]:
			var p := (a + b) * 0.5 + over * s * 1.2
			var at := Vector3(p.x, 0, p.y)
			at.y = footing.floor_height_at(at)
			if is_nan(at.y) or not footing.room(at): continue
			asked += 1
			stand(at, atan2(-over.x * s, -over.y * s))
			if side(view.eye(0.0).origin, a, b) * side(at, a, b) < 0.0: wrong += 1
			view.fences = null
			view.view.reset()
			if side(view.eye(0.0).origin, a, b) * side(at, a, b) < 0.0: wrong_before += 1
			view.fences = fences
	check(asked > 700 and wrong == 0, "%d places beside fences: %d with the eye behind one, %d before" % [asked, wrong, wrong_before])

	# What it costs: one look round every tenth of a second, at the fence and in a street of gardens.
	for with in [false, true]:
		view.fences = fences if with else null
		stand(spot.call(0.62, 1.2), 0.0)
		var took := Time.get_ticks_usec()
		for i in 3000: view.eye(DT)
		print("     %s: %.1f microseconds a picture" % ["with the fences" if with else "without", (Time.get_ticks_usec() - took) / 3000.0])
	view.fences = fences
	print("BAD: %d" % bad if bad else "All good")
	quit(1 if bad else 0)
