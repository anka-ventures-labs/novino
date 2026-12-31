extends SceneTree
## Whether what hangs on people lags behind, comes to rest and stays out of the body. It works out in script what the shaders do with what people/swing.gd says.
##   sh tools/mac.sh test tests/test_swing.gd [-- --ids linh,my]

const Wardrobe := preload("res://place/wardrobe.gd")
const Actor := preload("res://place/actor.gd")
const DT := 1.0 / 60.0

var failures := 0
var spent := 0
var steps := 0


func _initialize() -> void: run.call_deferred()


func check(good: bool, what: String) -> void:
	if good: return
	failures += 1
	push_error("SWING: " + what)


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var wardrobe := Wardrobe.new()
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	camera.position = Vector3(3, 1.5, 0)
	for id: String in args[args.find("--ids") + 1].split(",") if args.has("--ids") else ["linh", "my", "linh:formal", "nam", "khanh"]:
		var who := Actor.new()
		root.add_child(who)
		who.setup(wardrobe.dress(id.get_slice(":", 0), {"outfit": id.get_slice(":", 1)} if ":" in id else {}), func(_at): return 0.0)
		var swing = who.figure.swing
		swing.rig.skeleton_updated.disconnect(swing._drawn)
		var worst := {}
		var now := func(speed: float, spin: float, seconds: float) -> void:
			for i in roundi(seconds / DT):
				who.rotation.y += spin * DT
				who.position -= who.basis.z * speed * DT
				camera.position = who.position + Vector3(3, 1.5, 0)
				who.step(DT)
				var began := Time.get_ticks_usec()
				swing.step(DT)
				spent += Time.get_ticks_usec() - began
				steps += 1
				var hem := Vector3(swing._in_cloth[0].x, swing._in_cloth[0].y, swing._in_cloth[0].z)
				var up := Vector3(swing._in_cloth[1].x, swing._in_cloth[1].y, swing._in_cloth[1].z)
				worst.hem = maxf(worst.get("hem", 0.0), hem.length())
				worst.lift = maxf(worst.get("lift", -1.0), hem.dot(up))
				worst.twist = maxf(worst.get("twist", 0.0), absf(swing._in_cloth[0].w))
				worst.back = minf(worst.get("back", 0.0), tip(swing).z)
				worst.tip = maxf(worst.get("tip", 0.0), tip(swing).length())
		now.call(0.0, 0.0, 2.0)
		var rest := tip(swing)
		worst.clear()
		now.call(3.6, 0.0, 0.25)
		# The figure looks along +Z of its own skeleton.
		# Short hair stays behind for a moment only, so the farthest counts.
		var sets_off: float = worst.back - rest.z
		now.call(3.6, 0.0, 1.5)
		var runs := tip(swing) - rest
		worst.clear()
		now.call(0.0, 0.0, 0.35)
		var stops: float = worst.tip
		now.call(9.0, 0.0, 1.5)
		var rides := tip(swing) - rest
		now.call(0.0, 0.0, 2.5)
		var after := tip(swing) - rest
		var ends: Vector3 = swing._tip
		now.call(0.0, 0.0, 0.5)
		var moves: float = swing._tip.distance_to(ends)
		now.call(0.0, 5.0, 0.6)
		print("%s hangs %.2f m, back when setting off %.3f, running %.3f, at 9 m/s %.3f, after stopping %.3f and left over %.3f and moving %.3f in half a second. Hem %.3f, lifted %.4f, twist %.2f" % [id, swing._hangs, sets_off, runs.z, rides.z, stops, after.length(), moves, worst.hem, worst.lift, worst.twist])
		if swing._hangs:
			check(sets_off < -0.01, id + ": hair stays behind when somebody sets off")
			check(runs.z < -0.005, id + ": hair trails in a run")
			check(rides.z < -0.25 * swing._hangs, id + ": and more on a scooter")
			# Where it rests depends a little on how somebody stands: their head and back move while they breathe.
			check(after.length() < 0.025 and moves < 0.012, id + ": and comes to rest")
		if swing._hem:
			check(worst.hem < 0.056 and worst.lift < 0.001, id + ": a hem goes neither far nor up")
			check(worst.twist > 0.02 or swing._hem == 0.0, id + ": a hem turns after the hips")
		# Out of sight nothing hangs crooked, and back in sight it begins at rest.
		camera.position = who.position + Vector3(30, 1.5, 0)
		swing.step(DT)
		check(swing._in_hair[0] == Vector4.ZERO and swing._in_cloth[1] == Vector4.ZERO, id + ": far away it sleeps")
		who.free()
	print("%.1f us a step" % (float(spent) / maxi(steps, 1)))
	Wardrobe.forget()
	if not failures: print("SWING OK")
	quit(int(failures > 0))


# Where the ends of the hair are beside where they were combed.
func tip(swing) -> Vector3:
	var both: Vector4 = swing._in_hair[0] + swing._in_hair[1]
	return Vector3(both.x, both.y, both.z)
