extends SceneTree
const Wheels := preload("res://place/wheels.gd")
const Driving := Wheels.Driving
const Fleet := Driving.Fleet
const DT := 0.1
var game
var drive
var ride
var wheels: Wheels
var failures := 0
var events := []
var target_view: SubViewport


class Fixture extends "res://main.gd":
	func light() -> void:
		if rig: super()

	func _ready() -> void:
		set_process(false)
		set_physics_process(false)
		clock = Clock.new()
		camera = Camera3D.new()
		add_child(camera)
		town = Town.new()
		if DisplayServer.get_name() != "headless": town.block = 256
		add_child(town)
		town.open("res://data/town")
		var solids: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/furniture_solids.json"))
		town.footing.furnish(solids.boxes, solids.rounds)
		fences = Fences.new(town.footing)
		traffic.setup(town.network())
		fences.lanes(traffic.net)
		traffic.unseen = func(_at): return false
		walker.setup(town.footing)
		hud = Hud.new()
		add_child(hud)
		sandbox = Sandbox.new()
		sandbox.bind_keys(hud)
		hud.setup(self)
		keep = Keep.new("user://test-wheels")
		var d := Driving.new()
		parts.driving = d
		add_child(d)
		d.main = self
		d.data = JSON.parse_string(FileAccess.get_file_as_string("res://data/driving.json"))
		ride = d.ride
		d.add_child(ride)
		var fleet := Fleet.new()
		add_child(fleet)
		fleet.setup(traffic, [{"folder": Driving.EVO, "as": "motorcycle"}])
		ride.setup(town, {"own": Driving.EVO, "traffic": traffic, "fleet": fleet, "with": {"probe": false}})
		d._dashboard()
		d._join()
		ride.enter()
		add_child(sandbox)
		sandbox.setup(self)
		sandbox.title(false)


func _initialize() -> void: run.call_deferred()


func check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	push_error(message)


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var part := args[args.find("--only") + 1] if args.has("--only") else "all"
	if part not in ["draw", "all", "crossing", "race", "traffic", "van", "chase", "ram", "scooters", "throw", "handover"]:
		push_error("Unknown test " + part)
		quit(1)
		return
	if part != "draw": create_timer(52).timeout.connect(func(): quit(1))
	game = Fixture.new()
	root.add_child(game)
	drive = game.parts.driving
	ride = game.ride
	wheels = game.sandbox.wheels
	wheels.marked.connect(func(id, n, of): events.append([id, n, of]))
	wheels.won.connect(func(id): events.append([id, "won"]))
	wheels.lost.connect(func(id, why): events.append([id, why]))
	await process_frame
	if part in ["crossing", "all"]: crossing()
	if part in ["race", "all"]: race()
	if part in ["traffic", "all"]: traffic()
	if part in ["van", "all"]:
		van()
		vinbus()
	if part in ["chase", "all"]: chase()
	if part in ["scooters", "all"]: scooters()
	if part in ["ram", "all"]: ram()
	if part in ["throw", "all"]: await throwing()
	if part in ["handover", "all"]: handover()
	if part == "draw": await pictures()
	wheels.stop()
	game.free()
	await process_frame
	print("WHEELS ", part, " failures=", failures)
	quit(int(failures > 0))


# Pure pursuit. Feed the same pedals and handlebars as the player.
func follow(path, s: float, target: float, side := 0.0) -> void:
	var speed: float = ride.driver.speed()
	var ahead := maxf(3, speed * 0.52)
	var aim: Vector3 = ride.driver.pose.affine_inverse() * path.pose(minf(path.length, s + ahead), side).origin
	var car: Dictionary = ride.driver.drive.car
	var lock := tan(car.turn)
	var ratio: float = speed * speed * lock / (car.authority * car.axle)
	var steer := atan(2 * aim.x * car.axle / maxf(1, aim.length_squared())) / atan(lock / sqrt(1 + ratio * ratio))
	var pedal := -1.0 if speed > target + 0.4 else clampf((target - speed) * 2, 0.1, 1)
	ride.step(DT, Vector2(steer, pedal), false, 0, Vector3.INF, game.on_the_road())
	wheels.tick(DT)


func race() -> void:
	# The player left the delivery van near the finish to take the Evo.
	var parked: Array = game.traffic.parked.duplicate()
	game.traffic.stand([{"pose": Transform3D(Basis(Vector3.UP, PI / 2), Vector3(1435, 0, 251.6)), "half": Vector2(0.9, 2.2)}], true)
	wheels.race()
	check(wheels.course.length > 1185 and wheels.course.at(0).distance_to(wheels.course.at(wheels.course.length)) < 1, "last two gates on a complete loop")
	wheels.stop()
	game.traffic.stand(parked)
	wheels.race()
	var path := wheels.course
	print("Loop ", path.length, " first ", path.at(0), " Vincom ", path.at(1010))
	for i in 31: wheels.tick(DT)
	for i in 1200:
		var s: float = path.line.get_closest_offset(ride.car.position)
		if s > path.length - 10 and i < 50: s = 0
		follow(path, s, minf(19.3, path.limit[int(s)] * 1.05), -0.82)
		if wheels.state().result: break
	print("Ride ", wheels.state(), events)
	check(events.size() == 10 and events.back() == ["m8", "won"], "nine gates and win")
	check(wheels.state().time >= 60 and wheels.state().time <= 100, "time")
	events.clear()
	wheels.retry()
	for i in 600:
		wheels.tick(0.25)
		if wheels.state().result: break
	print("Idle ", wheels.state())
	check(events == [["m8", "beaten"]], "rival wins")
	# Each loss makes him a little slower, up to three of them.
	var times: Array[float] = [wheels.state().time]
	for lost in 4:
		wheels.retry()
		for i in 3000:
			wheels.tick(0.05)
			if wheels.state().result: break
		times.append(wheels.state().time)
	print("Tú's times after 0 to 4 losses ", times)
	check(wheels.beaten == 5 and times[1] > times[0] * 1.02 and times[2] > times[1] * 1.02 and times[3] > times[2] * 1.02 and absf(times[4] / times[3] - 1.0) < 0.02, "he slows down for who loses")
	wheels.beaten = 0
	check(wheels.course.pose(wheels.course.length + 9).basis.is_equal_approx(wheels.course.pose(wheels.course.length).basis), "past its end the road still has a direction")
	wheels.stop()
	check(not game.town.footing.blocks.has(Wheels.RIVAL) and not drive.story_road and wheels.get_child_count() == 0, "clean grid")


func crossing() -> void:
	var life = preload("res://place/life.gd")
	var paths: Dictionary = life.footways()
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/paths.json"))
	var before := near_school(life.Strollers.new(), raw)
	var after := near_school(life.Strollers.new(), paths)
	print("School crossing peak within 9 m before ", before, " after ", after)
	check(after == 0, "no walkers spawned on the orphan crossing")


func near_school(walker, paths: Dictionary) -> int:
	var centre := Vector3(-1025, 0, 51)
	walker.count = 74
	walker.far = 100.0
	walker.avoid_furniture = true
	walker.setup(paths, game.town.footing, 7)
	var near := 0
	for i in 12:
		walker.people.clear()
		walker.fill(centre + Vector3.RIGHT.rotated(Vector3.UP, i * PI / 6) * 95)
		var here: int = walker.people.filter(func(w): return w.body.distance_to(centre) < 9).size()
		near = maxi(near, here)
	check(not walker.people.is_empty(), "school district populated")
	return near


func traffic() -> void:
	wheels.race()
	var car: Dictionary = game.traffic.add_loose({"as": "car", "width": 1.84, "length": 4.42, "axles": 2.7}, wheels.course.pose(55))
	for i in 180: wheels.tick(DT)
	check(wheels.state().metres > 45 and wheels.state().metres < 52 and wheels.state().speed == 0, "stops for car")
	wheels.retry()
	wheels.stop()
	check(game.traffic.vehicles.has(car) and not car.has("gone") and not car.away, "ambient car survives")
	game.traffic.remove(car)


func road(a, b):
	var path := Wheels.Route.new()
	path.build(wheels.route(a, b), 17.0, 3.5, 4.5)
	return path


func deliver(path, goal: String) -> void:
	var best := 0.0
	var stuck := 0
	for i in 5000:
		var s: float = path.line.get_closest_offset(ride.car.position)
		stuck = stuck + 1 if s <= best + 0.1 else 0
		if stuck == 0: best = s
		if stuck > 65: break
		var gap: float = ride.car.position.distance_to(wheels.point(goal))
		if gap < 14: break
		follow(path, s, minf(path.limit[int(s)], sqrt(gap * 6)))
	for i in 35:
		if absf(ride.driver.speed()) < 0.4: break
		ride.step(DT, Vector2.ZERO, true)
		wheels.tick(DT)
	check(absf(ride.driver.speed()) < 0.4, "parked " + goal)
	print(goal, " metres ", best, "/", path.length, " at ", ride.car.position, " gap ", ride.car.position.distance_to(wheels.point(goal)))
	check(ride.car.position.distance_to(wheels.point(goal)) < 15, "delivery " + goal)


func van() -> void:
	wheels.stop()
	ride.seated = false
	ride.set_down(Transform3D(Basis(), wheels.point("haiau_start")))
	var path = road("vincom_bay", "old_village_edge")
	var id := wheels.stand(Wheels.VAN, "vincom_bay", path.pose(0).basis.get_euler().y)
	check(not id.is_empty() and wheels.load(id) and wheels.loaded(id), "load two speakers")
	if not id: return
	var at := wheels.vehicle(id) * Vector3(-1.42, 0, 0)
	game.walker.place(at)
	drive.after_motion(DT)
	check(drive.borrow(at) and wheels.driving(id) and ride.folder == Wheels.VAN, "borrow EC Van")
	if not ride.seated: return
	deliver(path, "old_village_edge")
	check(wheels._cargo[id].position.distance_to(ride.car.position) < 0.1, "load follows the van")
	wheels.escort()
	var start: Transform3D = ride.driver.pose
	follow(road("old_village_edge", "lagoon_gate"), 0, 5.0)
	var before: Vector3 = ride.driver.pose.origin
	wheels._impact({"closing": 8.0})
	var remaining: float = wheels.state().load
	check(remaining < 1.0 and remaining > 0.0, "damaged load")
	var mid: Dictionary = game.snapshot()
	game.restore(mid)
	wheels.escort()
	check(wheels.driving(id) and wheels.loaded(id) and wheels.state().load == remaining and ride.driver.pose.origin.distance_to(before) < 0.1, "same van, speakers and damage after Continue")
	game.town.footing.blocks.test_wall = {"at": start * Vector3(0, 0.8, -6), "size": Vector3(5, 1.6, 1), "rotation": start.basis.get_euler().y}
	for i in 3:
		ride.set_down(start)
		ride.driver.drive.speed = 11
		for j in 7:
			ride.step(DT, Vector2.ZERO)
			wheels.tick(DT)
	game.town.footing.blocks.erase("test_wall")
	check(wheels.state().load == 0 and wheels.state().result == "load", "cargo lost")
	wheels.retry()
	deliver(road("old_village_edge", "lagoon_gate"), "lagoon_gate")
	check(wheels.state().result == "won" and wheels.state().load > 0, "escort")
	wheels.stop()
	check(not wheels.loaded(id) and not drive.story_road and not ride.fleet.claimed.has(id), "release cargo")
	# A fresh mission after M7 was torn down needs its own loaded van.
	wheels.escort()
	var fresh: String = wheels.state().vehicle
	check(wheels.loaded(fresh) and wheels.vehicle(fresh).origin.distance_to(wheels.point("old_village_edge")) < 15, "fresh M15")
	wheels.stop()
	check(not game.town.footing.blocks.has(fresh) and not ride.fleet.standing.any(func(row): return row.get("story_vehicle", false)), "clean village")
	reload_van(path.pose(0).basis.get_euler().y)
	parked_load()


func parked_load() -> void:
	ride.seated = false
	ride.set_down(Transform3D(Basis(), wheels.point("haiau_start")))
	var id := wheels.stand(Wheels.VAN, "vincom_bay", 0.0, {"id": "m.van"})
	var at := wheels.vehicle(id) * Vector3(-1.42, 0, 0)
	game.walker.place(at)
	drive.after_motion(DT)
	check(wheels.load(id) and drive.borrow(at) and wheels.driving(id), "start with the rig")
	ride.set_down(Transform3D(Basis(), wheels.point("sapphire_court")))
	ride.seated = false
	var old := wheels.vehicle(id)
	var other := wheels.stand(Wheels.VF7, "vincom_plaza", 0.0)
	at = wheels.vehicle(other) * Vector3(-1.6, 0, 0)
	game.walker.place(at)
	drive.after_motion(DT)
	check(drive.borrow(at) and ride.folder == Wheels.VF7, "switch cars away from the bay")
	var mid: Dictionary = game.snapshot()
	game.restore(mid)
	check(wheels.resume_van() == id and not wheels.driving(id) and wheels.loaded(id), "loaded van remains parked")
	if wheels.loaded(id):
		check(wheels.vehicle(id).origin.distance_to(old.origin) < 0.1, "van stays where parked")
		ride.seated = false
		at = old * Vector3(-1.42, 0, 0)
		game.walker.place(at)
		drive.after_motion(DT)
		check(drive.borrow(at) and wheels.driving(id), "return and drive the same van")
	wheels.stop()


func vinbus() -> void:
	wheels.stop()
	ride.seated = false
	ride.set_down(Transform3D(Basis(), wheels.point("haiau_start")))
	var path = road("vincom_bay", "old_village_edge")
	var id := wheels.stand(Wheels.BUS, "vincom_bay", path.pose(0).basis.get_euler().y, {"id": "m.van"})
	check(id != "" and wheels.load(id), "load VinBus")
	if not id: return
	var at := wheels.vehicle(id) * Vector3(-1.65, 0, 0)
	game.walker.place(at)
	drive.after_motion(DT)
	check(drive.borrow(at) and wheels.driving(id) and ride.folder == Wheels.BUS, "borrow empty VinBus")
	if not ride.seated: return
	var from: Vector3 = ride.driver.pose.origin
	for i in 25: follow(path, path.line.get_closest_offset(ride.driver.pose.origin), 5.0)
	check(from.distance_to(ride.driver.pose.origin) > 3, "bus moves under power")
	game.restore(game.snapshot())
	check(wheels.resume_van() == id and wheels.loaded(id) and wheels.driving(id) and ride.folder == Wheels.BUS, "same loaded bus after Continue")
	deliver(path, "old_village_edge")
	check(wheels.driving(id) and wheels.loaded(id), "VinBus arrives with the rig")
	wheels.stop()


func reload_van(yaw: float) -> void:
	ride.seated = false
	var id := wheels.stand(Wheels.VAN, "vincom_bay", yaw, {"id": "m.van"})
	var at := wheels.vehicle(id) * Vector3(-1.42, 0, 0)
	game.walker.place(at)
	drive.after_motion(DT)
	check(drive.borrow(at) and wheels.driving(id), "borrow before save")
	ride.set_down(Transform3D(Basis(), wheels.point("haiau_start")))
	check(game.keep.write("van", game.snapshot()), "save borrowed van")
	wheels.stop() # A fresh process has no mission rows.
	game.restore(game.keep.read("van"))
	ride.seated = false
	id = wheels.stand(Wheels.VAN, "vincom_bay", yaw, {"id": "m.van"})
	at = wheels.vehicle(id) * Vector3(-1.42, 0, 0)
	game.walker.place(at)
	drive.after_motion(DT)
	check(drive.borrow(at) and wheels.driving(id), "borrow the restaged mission van after load")
	wheels.stop()


func chase() -> void:
	# As in --only chase, start with a fresh Evo. The bus delivery can
	# otherwise leave a ten-metre bus in the chase fixture.
	game.restore(game.sandbox._initial.duplicate(true))
	check(ride.folder == Driving.EVO and ride.seated, "fresh chase vehicle")
	events.clear()
	wheels.cornered.connect(func(id): events.append([id, "cornered"]))
	ride.set_down(Transform3D(Basis(), wheels.point("haiau_start")))
	wheels.chase()
	for i in 50: wheels.tick(0.25)
	check(events == [["m11", "gap"]], "lost sight for over 12 s")
	events.clear()
	wheels.retry()
	# Block both passing lanes and park the player's own vehicle across
	# the nose of the VF 9. Leaving it here must not freeze the pursuit.
	var start: float = wheels.state().metres
	ride.set_down(wheels.course.pose(start + wheels._half.y + ride._half.y + 0.15))
	for side in [-1, 1]:
		var pose := wheels.course.pose(start, side * 2.4)
		game.town.footing.blocks[side] = {"at": pose.origin + Vector3.UP, "size": Vector3(1, 2, 9), "rotation": pose.basis.get_euler().y}
	for i in 140: wheels.tick(DT)
	for side in [-1, 1]: game.town.footing.blocks.erase(side)
	check(events == [["m11", "escaped"]], "a stationary blockade ends the chase")
	events.clear()
	wheels.retry()
	var path := wheels.course
	check(wheels.rival.sheet.finishes.paint.pigment == "#f6f5f1", "white VF 9")
	check(wheels.state().lap > 3000 and path.line.get_closest_point(Vector3(693, 0, 192)).distance_to(Vector3(693, 0, 192)) < 5, "around the east shore")
	ride.set_down(path.pose(0))
	var car: Dictionary = game.traffic.add_loose({"as": "car", "width": 1.84, "length": 4.42, "axles": 2.7}, path.pose(45))
	for i in 150: wheels.tick(DT)
	check(wheels.state().close == 0 and wheels.state().metres > 50 and not car.away, "passes queue without awarding idle follower")
	game.traffic.remove(car)
	wheels.retry()
	path = wheels.course
	for i in 3200:
		if wheels.state().metres >= wheels.state().lap - 50 or events: break
		var s := path.line.get_closest_offset(ride.car.position)
		var target: float = wheels.state().speed + (wheels.state().gap - 13) * 0.4
		follow(path, s, minf(path.limit[int(s)], maxf(0, target)))
		if i == 550:
			var saved := wheels.state()
			game.restore(game.snapshot())
			wheels.chase()
			path = wheels.course
			check(wheels.state().metres == saved.metres and wheels.state().close == saved.close, "moving pursuit restored")
	check(not events and wheels.state().metres >= wheels.state().lap - 50, "stays in pursuit to the far bend")
	for i in 800:
		var s := path.line.get_closest_offset(ride.car.position)
		var target: float = wheels.state().speed + (wheels.state().gap - 13) * 0.4
		follow(path, s, minf(path.limit[int(s)], maxf(0, target)))
		if events: break
	print("Pursuit ", wheels.state())
	check(events == [["m11", "cornered"]] and wheels.state().speed == 0, "caught after 45 s, stopped")
	for i in 850:
		wheels.tick(0.25)
		if wheels.state().phase == "parked": break
	print("Fountain ", wheels.state())
	check(wheels.state().phase == "parked" and wheels.state().vehicle != "", "reached fountain")
	wheels.stop()


func ram() -> void:
	events.clear()
	ride.seated = true
	wheels.chase()
	for i in 3:
		var back: float = wheels.state().metres - 2.6 - ride._half.y - 0.4
		ride.set_down(wheels.course.pose(back))
		ride.driver.drive.speed = 5
		for j in 10:
			ride.step(DT, Vector2.ZERO)
			wheels.tick(DT)
	for i in 15: wheels.tick(DT)
	check(wheels.state().rams == 3 and wheels.state().phase == "flee", "three impacts before the bend do not skip the lake")
	for i in 1600:
		if wheels.state().phase != "flee": break
		ride.set_down(wheels.course.pose(wheels.state().metres - 15))
		wheels.tick(0.25)
	for i in 15: wheels.tick(0.25)
	check(wheels.state().rams == 3 and wheels.state().phase in ["hold", "plaza"], "three separate collisions")
	print("Ram ", wheels.state())
	wheels.stop()


func scooters() -> void:
	events.clear()
	ride.seated = false
	ride.set_down(Transform3D(Basis(), wheels.point("sapphire_s1")))
	var ids := wheels.showcase()
	var life := preload("res://place/life.gd").new()
	game.add_child(life)
	life.add_child(life.crowd)
	life.add_child(life.visitors)
	life.fleet.free()
	life.fleet = ride.fleet
	life.main = game
	life._park(wheels.point("haiau_2"))
	for id in ids.slice(0, 5):
		check(not id.is_empty(), "show bike fits")
		if not id: continue
		var at := wheels.vehicle(id) * Vector3(0, 0, 1.45)
		game.walker.place(at)
		drive.after_motion(DT)
		check(drive.strike(at), "bat " + id)
		check(drive.wrecks.all.has(id) and wheels._rows[id].get("fallen", false), "smashed " + id)
	check(events.size() == 5 and events.back() == ["m6", 5, 5], "five unique marks")
	var probe := wheels.stand(Driving.EVO, "sapphire_court", 0.0)
	var edge := wheels.vehicle(probe) * Vector3(-0.65, 0, 0)
	game.walker.place(edge)
	wheels._struck(probe)
	check(game.town.footing.room(game.walker.body) and game.walker.body.distance_to(edge) < 3, "room to step away from a fallen scooter")
	var beside := wheels.vehicle(ids[5]) * Vector3(-1.55, 0, 0)
	check(drive.borrow(beside) and ride.folder == Wheels.VF7, "getaway")
	var borrowed: Dictionary = game.snapshot()
	game.restore(borrowed)
	var again: String = wheels.getaway()
	check(wheels.driving(again) and not game.town.footing.blocks.has(again), "Continue cannot spawn a second getaway car")
	wheels.stop()
	ride.seated = false
	var car := wheels.stand(Wheels.VF9, "technopark_fountain", 0.75)
	var rear := wheels.vehicle(car) * Vector3(0, 0, 3.2)
	game.walker.place(rear)
	drive.after_motion(DT)
	wheels.opened.connect(func(id): events.append([id, "boot"]))
	for hit in 3: check(drive.strike(rear), "strike boot")
	wheels.tick(0.7)
	check(events.back() == [car, "boot"], "opened")
	wheels.stop()
	check(not drive.hulls.bodies.has(car) and not drive.wrecks.all.has(car), "remove story wrecks")


## What the missions leave behind when they are done with a vehicle.
func handover() -> void:
	# In a combined run the previous test leaves a getaway car in Ride.
	# Start this mission sequence with the same Evo as --only handover.
	game.restore(game.sandbox._initial.duplicate(true))
	var host = game.sandbox
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	var missions = host.missions
	missions.tick(DT) # The step stays the first one, so nothing below is cut short.
	# Caught from the saddle, far from where the player got on.
	ride.seated = false
	game.walker.place(wheels.point("sapphire_s1"))
	missions._chase_snitch()
	var kid = missions.people.snitch
	for i in 6:
		if host.scenes.playing(): break
		ride.set_down(Transform3D(Basis(), kid.global_position))
		ride.seated = true
		ride.driver.drive.speed = 9.0
		missions.tick(DT)
	check(host.scenes.playing(), "snitch cornered")
	host.scenes.skip()
	missions.tick(DT)
	check(not ride.seated and game.walker.body.distance_to(kid.global_position) < 6.0, "get off where the snitch was caught, not %.0f m away" % game.walker.body.distance_to(kid.global_position))
	missions.clear()
	missions.tick(DT)
	# Tú must not stay frozen on the road after losing the race.
	ride.set_down(Transform3D(Basis(), wheels.point("haiau_start")))
	ride.seated = true
	missions._race_tu()
	missions.tick(DT)
	host.scenes.skip()
	for i in 3: missions.tick(DT)
	check(host.spots.rows.has("m.race"), "seated scooter offers the race")
	host.spots.rows["m.race"].does.call()
	missions.tick(DT)
	check(wheels.rival != null, "race began")
	wheels._finish()
	for i in 2: missions.tick(DT)
	check(wheels.rival == null and wheels.rider == null and not drive.story_road and not game.town.footing.blocks.has(Wheels.RIVAL) and ride.seated, "the race is cleared after a win")
	# A picture of the town without the scooter has nobody sitting on air either.
	drive._pose_riders(0.0)
	check(ride.bike and drive.rider.visible, "Phong sits on the scooter")
	drive.view({})
	check(not ride.car.visible and not drive.rider.visible and not drive.passenger.visible, "whoever sat on a hidden scooter is hidden too")
	ride.seated = true
	ride.car.show()
	drive._pose_riders(0.0)
	missions.clear()
	missions.tick(DT)
	# At the fountain before Long: there is still only one white VF 9.
	wheels.chase()
	wheels._s.phase = "plaza"
	var car: String = missions._star_car()
	for i in 1500:
		wheels.tick(0.25)
		if wheels.state().phase == "parked": break
	var standing: Array = ride.fleet.standing.filter(func(row): return row.folder == Wheels.VF9)
	check(standing.size() == 1 and wheels.rival == null and missions._star_car() == car, "%d cars of Long at the fountain" % standing.size())
	missions.clear()
	wheels.stop()


func throwing() -> void:
	events.clear()
	wheels.landed.connect(func(at, kind, on): events.append([at, kind, on]))
	var here := wheels.point("haiau_start")
	game.town.reach = 35
	game.town.fill(here)
	await physics_frame
	await physics_frame
	for kind in ["stone", "bottle", "cone"]:
		var item := wheels.throw(here + Vector3.UP * 1.6, Vector3(8, 4, 0), kind)
		for i in 40: wheels.tick(0.1)
		check(item.touched > 1 and item.at.x > here.x + 8, kind + " bounced on street")
	check(events.size() == 3 and events[0][1] == "stone", "report first impact only")
	wheels.stop()


func pictures() -> void:
	target_view = Fixture.Capture.attach(root)
	target_view.size = Vector2i(960, 540)
	game.remove_child(game.camera)
	target_view.add_child(game.camera)
	print("Capture ready")
	for node in game.find_children("*", "CanvasLayer", true, false): node.hide()
	game.place = JSON.parse_string(FileAccess.get_file_as_string("res://data/place.json"))
	game.clock = Fixture.Clock.new(game.place.latitude.value, game.place.declination.value, 0)
	game.rig = preload("res://place/rig.gd").new()
	game.add_child(game.rig)
	game.rig.setup(game.air())
	game.rig.sun.shadow_enabled = true
	game.rig.sun.directional_shadow_max_distance = 105
	var world := WorldEnvironment.new()
	world.environment = game.rig.environment
	world.environment.glow_enabled = true
	world.environment.glow_intensity = 0.45
	world.environment.glow_hdr_threshold = 1.1
	world.environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	game.add_child(world)
	game.camera.make_current()
	game.camera.fov = 48
	game.town.reach = 235
	for key in ["finish", "ground", "furniture"]:
		var part = load("res://place/" + key + ".gd").new()
		game.add_child(part)
		game.parts[key] = part
		part.setup(game)
		print("Dressed ", key)
	game.light()
	wheels.race()
	drive.passenger.hide()
	var start := wheels.course.pose(0)
	await shot("race", start * Vector3(-1.65, 1.95, 4.4), start * Vector3(0, 0.73, -0.55), 0)
	for i in 180:
		wheels.tick(0.1)
		if wheels.state().metres >= 105: break
	var bend := wheels.course.pose(wheels.state().metres, 0.82)
	await shot("bend", bend * Vector3(2.94, 1.02, -3.34), bend.origin + Vector3.UP * 0.8, 0)
	wheels.stop()
	ride.car.hide()
	drive.rider.hide()
	drive.passenger.hide()
	wheels.chase()
	var car := wheels.rival.transform
	await shot("lake", car * Vector3(2.3, 2.35, 9), car.origin + Vector3.UP * 1.2, 16)
	wheels.stop()
	var van_id := wheels.stand(Wheels.VAN, "vincom_bay", 1.1)
	wheels.load(van_id)
	var van_pose := wheels.vehicle(van_id)
	await shot("van", van_pose * Vector3(2.7, 1.72, 5.93), van_pose * Vector3(0, 0.98, 0.9), 14)
	wheels.stop()
	ride.seated = false
	var ids := wheels.showcase()
	var centre := wheels.point("haiau_2")
	game.walker.place(centre + Vector3.BACK * 2)
	drive.after_motion(DT)
	for id in ids.slice(0, 5): drive.strike(wheels.vehicle(id) * Vector3(0, 0, 1.45))
	await shot("scooters", centre + Vector3(2.4, 3.9, 6.8), centre + Vector3(0, 0.1, 0), 15)
	wheels.stop()
	var vf9 := wheels.stand(Wheels.VF9, "technopark_fountain", 0.16)
	var boot := wheels.vehicle(vf9)
	var rear := boot * Vector3(0, 0, 3.2)
	game.walker.place(rear)
	drive.after_motion(DT)
	for i in 3: check(drive.strike(rear), "boot")
	wheels.tick(0.7)
	await shot("boot", boot * Vector3(2.67, 1.75, 6.5), boot * Vector3(0, 1.3, 1.92), 11)
	wheels.stop()
	var mark := wheels.point("haiau_start")
	wheels.beacon(mark)
	for hour in [13, 0]:
		await shot("day" if hour else "night", mark + Vector3(-150, 2.7, -1.6), mark + Vector3.UP * 2, hour)


func shot(label: String, eye: Vector3, target: Vector3, hour: float) -> void:
	game.hour = hour
	game.camera.look_at_from_position(eye, target)
	game.light()
	game.fill(eye)
	print("Filled ", label)
	ride.fleet.complete(game.camera, {"daylight": game.rig.day})
	for i in 9:
		game.light()
		ride.fleet.show_at(0.04, game.camera, {"daylight": game.rig.day})
		for car in ride.fleet.cars.values(): car.light(game.rig)
		if ride.car.visible: drive.step(0.04, eye)
		if wheels.rival:
			wheels.rival.show_at(0.04, game.camera, {"awake": true, "daylight": game.rig.day})
			wheels.rival.light(game.rig)
		await Fixture.Capture.draw(self)
	var frame := target_view.get_texture().get_image()
	frame.convert(Image.FORMAT_RGB8)
	check(frame.save_png(OS.get_environment("OUT").path_join(label + ".png")) == OK, label)
	print("Drew ", label)
