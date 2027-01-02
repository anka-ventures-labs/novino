extends "res://tests/look_first.gd"
# sh tools/mac.sh draw OUT tests/ride_frames.gd -- --middle
# Each leg starts from rest after a fill. Frame numbers start at zero. No forced draws.
# Slow rows in microseconds: frame, total, scripts, to pre-draw, draw, after draw, script breakdown,
# events, net allocation and pipeline changes, shadow draws. Strangers is included in Life.
# Buffer and texture deltas are net live bytes, not upload bandwidth. Node exits include queued frees.
# --strip N saves every Nth frame instead of timing. --only s1 selects one leg.
const LEGS := {
	"haiau": [[2262], 16.0],
	"s1": [[1559, 5867, 1561], 7.33],
	"vincom": [[2610], 16.0],
	"lagoon": [[1767], 16.0],
}
const DT := 1.0 / 30.0
const SPEED := 8.0
const FRAMES := 585
var _pre := 0
var _post := 0
var _events := []
var _cost := {}
var _stamp := 0
var _refresh := -100
var _made := 0
var _gone := 0


func run() -> void:
	main = load("res://main.tscn").instantiate()
	main.saves = "user://test-nobody"
	main.tree_entered.connect(func(): current_scene = main)
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.keep = null
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in 60:
		main.sandbox.present(DT)
		await process_frame
	main.sandbox.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	main.sandbox.story.pending.clear()
	main.parts.driving.start()
	main.parts.driving.sit("behind")
	main.yaw = 0.0
	main.pitch = 0.0
	main.clock.held = true
	if not main.ride.bike or not main.ride.seated:
		push_error("No scooter")
		quit(1)
		return
	RenderingServer.frame_pre_draw.connect(func(): _pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func(): _post = Time.get_ticks_usec())
	main.town.came.connect(func(id, _node): _events.append(id))
	main.parts.driving.hulls.made.connect(func(_id): _events.append("hull"))
	node_added.connect(func(node):
		if node is GeometryInstance3D: _made += 1)
	node_removed.connect(func(_node): _gone += 1)
	print("ride pid ", OS.get_process_id(), " window ", root.size, " scale ", root.scaling_3d_scale, " culling ", root.use_occlusion_culling)
	var all := []
	var last_leg := []
	var parked := Vector3.ZERO
	var probe: ReflectionProbe = main.parts.finish.finish.mirror
	var check_paint: bool = probe != null and main.parts.finish.finish.middle
	var outside := 0
	if check_paint: parked = probe.size
	var strip := int(said("--strip", "0"))
	for leg in LEGS:
		if said("--only") and leg != said("--only"): continue
		var lanes: Array = LEGS[leg][0]
		main.hour = LEGS[leg][1]
		main.sandbox.story.trip.hour = main.hour
		main.light()
		main.ride.set_down(pose(lanes, 0.0))
		main.look_out(DT)
		main.fill(main.camera.position)
		for i in 60:
			step(lanes, 0, 0.0)
			await process_frame
		var life = main.parts.life
		print(leg, " vehicles ", main.traffic.vehicles.size(), " walkers ", life.strollers.people.size(), " video MB ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6)
		var frames := []
		var updates := []
		last_leg = lanes
		_refresh = -100
		var slow := []
		var last := Time.get_ticks_usec()
		for i in FRAMES:
			_events.clear()
			_made = 0
			_gone = 0
			var distance := probe.max_distance if probe else 0.0
			var before := counters()
			step(lanes, (i + 1) * SPEED * DT, SPEED)
			# Atum toggles max_distance even when the new picture is from the same position.
			if probe and probe.max_distance != distance:
				_refresh = i
				updates.append(i)
				if check_paint and probe.global_position.y < main.ride.car.global_position.y + 1.9:
					push_error("Reflection taken at rider height on " + leg)
					quit(1)
					return
			if check_paint and not AABB(-probe.size * 0.5, probe.size).grow(-probe.blend_distance).has_point(probe.to_local(main.ride.car.global_position)):
				outside += 1
			var done := Time.get_ticks_usec()
			await process_frame
			var now := Time.get_ticks_usec()
			var took := (now - last) * 0.001
			if strip:
				if i % strip == 0:
					var image := root.get_texture().get_image()
					image.resize(768, 432, Image.INTERPOLATE_LANCZOS)
					image.save_png(OS.get_environment("OUT").path_join("%s-%04d.png" % [leg, i]))
			else:
				frames.append(took)
				if took > 35:
					var changes := counters()
					for key in before:
						changes[key] -= before[key]
						if not changes[key]: changes.erase(key)
					if _made: changes.geometry = _made
					if _gone: changes.removed = _gone
					if _refresh >= 0: changes.since_probe = i - _refresh
					if main.town._task >= 0: _events.append("reading town")
					if main.parts.finish.fronts._task >= 0: _events.append("making fronts")
					if life.fleet._tasks: _events.append("reading fleet")
					if main.sandbox.strangers.made: _events.append("dressing")
					slow.append([i, now - last, done - last, _pre - done, _post - _pre, now - _post,
						_cost, _events.duplicate(), changes, shadows()])
			last = now
		print("paint ", leg, " ", updates)
		if check_paint and (updates.is_empty() or updates.size() * 100 >= FRAMES or outside):
			push_error("Unexpected paint refresh rate or scooter outside reflection area on " + leg)
			quit(1)
			return
		if not strip:
			for row in slow: print("slow ", leg, " ", JSON.stringify(row))
			report(leg, frames)
			all.append_array(frames)
	if all: report("all", all)
	if not all and not strip:
		push_error("No legs selected")
		quit(1)
		return
	if check_paint:
		# None of the following frames count in the ride.
		for event in ["cut", "jump", "slow"]:
			var before := probe.max_distance
			if event == "cut": main.ride._cut = true
			step(last_leg, FRAMES * SPEED * DT if event == "cut" else 0.0, 2.0 if event == "slow" else SPEED)
			await process_frame
			if probe.max_distance == before or (event == "slow" and probe.size != parked):
				push_error("Paint did not catch up after " + event)
				quit(1)
				return
		print("PAINT OK")
	quit()


func pose(lanes: Array, metres: float) -> Transform3D:
	var net = main.traffic.net
	for lane in lanes:
		if metres <= net.length(lane):
			return Transform3D(Basis.looking_at(net.way(lane, metres)), net.point(lane, metres))
		metres -= net.length(lane)
	assert(false, "Ride past end of lane")
	return Transform3D()


func mark(key: String) -> void:
	var now := Time.get_ticks_usec()
	_cost[key] = now - _stamp
	_stamp = now


# Follow the exact lane on every replay. Run the traffic, bodies, rider, game and chase camera at play speed.
func step(lanes: Array, distance_m: float, speed: float) -> void:
	_stamp = Time.get_ticks_usec()
	_cost = {}
	var ride = main.ride
	ride.driver.pose = pose(lanes, distance_m)
	ride.driver.drive.heading = ride.driver.pose.basis.get_euler().y
	ride.driver.drive.speed = speed
	for part in main.parts.values():
		if part.has_method("think"): part.think(DT, main.camera.position)
	ride.car.transform = ride.driver.stand(DT)
	ride.car.move(DT, speed, 0.0, main.rain)
	main.traffic.step(DT, main.on_the_road() + ride.driver.seen())
	mark("traffic")
	main.parts.driving.after_motion(DT)
	main.parts.shoulder.walk(DT)
	mark("bodies")
	main.sandbox.tick(DT)
	main._sky += DT
	main.wet.step(DT, main.rain)
	if main._sky > 0.25:
		main._sky = 0.0
		main.light()
	main.look_out(DT)
	main.draw_in(DT)
	main.rig.toward = -main.camera.global_basis.z
	main.rig.update_light()
	mark("game")
	var at: Vector3 = main.camera.global_position
	main.town.follow(at)
	mark("town")
	for key in main.parts:
		var part = main.parts[key]
		if part.has_method("step"):
			part.step(DT, at)
			mark(key)
	main.drops.sync(DT, at, main.rain, maxf(main.rig.day, 0.5))
	main.hud.show_now(DT)
	main.sandbox.layout()
	mark("hud")
	_cost.strangers = roundi(main.sandbox.strangers.took * 1000.0)


func counters() -> Dictionary:
	var out := counts()
	out.nodes = get_node_count()
	out.objects = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	out.resources = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	out.textures = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
	out.buffers = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)
	out.fronts = main.parts.finish.fronts.shown.size()
	out.cars = main.parts.life.fleet.cars.size()
	out.people = main.sandbox.strangers.rows.size()
	return out


func shadows() -> int:
	return RenderingServer.viewport_get_render_info(root.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)


func report(leg: String, times: Array) -> void:
	if leg != "all": print("intervals ", leg, " ", JSON.stringify(times))
	var sorted := times.duplicate()
	sorted.sort()
	var n := sorted.size()
	print("ride %s n %d seconds %.2f median %.2f p95 %.2f p99 %.2f max %.2f above40 %d" % [leg, n, sorted.reduce(func(a, b): return a + b) / 1000, sorted[ceili(n * 0.5) - 1], sorted[ceili(n * 0.95) - 1], sorted[ceili(n * 0.99) - 1], sorted[-1], sorted.filter(func(t): return t > 40).size()])
