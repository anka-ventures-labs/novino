extends SceneTree
const Guards := preload("res://place/guards.gd")
const Watch := preload("res://tests/test_sandbox_host.gd").Watch
const DT := 1.0 / 60
var watch := Watch.new()
var game
var guards := Guards.new()
var heat
var feet
var calls := []

class Host extends Node:
	var main
	var _wardrobe := preload("res://place/wardrobe.gd").new()
	var story := preload("res://place/story.gd").new()
	var heat := preload("res://place/heat.gd").new(story)
	func position() -> Vector3: return main.walker.body
	func _exit_tree() -> void: preload("res://place/wardrobe.gd").forget()


class Fixture extends "res://main.gd":
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)
		clock = Clock.new()
		hour = 12
		camera = Camera3D.new()
		add_child(camera)
		town = Town.new()
		add_child(town)
		town.open("res://data/town")
		var solids: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/furniture_solids.json"))
		town.footing.furnish(solids.boxes, solids.rounds)
		fences = Fences.new(town.footing)
		traffic.setup(town.network())
		fences.lanes(traffic.net)
		traffic.ground = town.footing
		walker.setup(town.footing)
		sandbox = Host.new()
		sandbox.main = self
		add_child(sandbox)


func _initialize() -> void:
	OS.add_logger(watch)
	run.call_deferred()


func check(ok: bool, why: String) -> void:
	if not ok: push_error(why)


func run() -> void:
	game = Fixture.new()
	root.add_child(game)
	game.sandbox.add_child(guards)
	guards.setup(game.sandbox)
	var barks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://story/barks.json"))
	guards.barked.connect(func(group, kind, who):
		check(group == "bql_security" and barks[group].has(kind) and who in ["bql_guard", "chu_hung"], "bark")
		calls.append(kind))
	heat = guards.heat
	feet = guards.feet
	var args := OS.get_cmdline_user_args()
	var only := args[args.find("--only") + 1] if args.has("--only") else ""
	if only == "draw": await pictures()
	var parts := ["grab", "parked", "stuck", "village", "lure", "sight", "scooters", "escape", "sapphire", "haiau", "ngoctrai"]
	check(not only or only == "draw" or only in parts, "unknown test " + only)
	for part in parts:
		if only and only != part: continue
		calls.clear()
		print("Guard test ", part)
		call(part)
		guards.clear()
		heat.search.capture()
		check(guards.get_child_count() == 0, "clear")
	game.free()
	await process_frame
	OS.remove_logger(watch)
	print("Guard errors ", watch.errors)
	quit(int(watch.errors > 0))


func post() -> Dictionary:
	var at: Vector3 = feet.standing(Vector3(-471, 0, 32), Guards.RADIUS)
	game.walker.place(at + Vector3.FORWARD * 6)
	game.camera.position = game.walker.body + Vector3.UP
	guards.tick(DT)
	check(guards.people.size() == 1, "one guard")
	return guards.people.front()


func grab() -> void:
	var row := post()
	var at: Vector3 = game.walker.body
	print("Post ", row.at, " player ", at)
	check(guards.sees(at) and not guards.tick(DT).seen, "open sight without heat")
	heat.report_offence("jack_scooter", at, guards.sees(at), "uniform", 0)
	check(not guards.tick(DT).seen, "identification delay")
	var held := 0.0
	for i in 360:
		var state := guards.tick(DT)
		if state.seen and state.gap < 2: held += DT
		else: held = 0
		if held >= heat.rules.grab_seconds: break
	check(held >= heat.rules.grab_seconds, "grab in reach")
	check(calls == ["star_1_spot"], "one shout")
	heat.search.capture()
	for i in 360: guards.tick(DT)
	check(row.at.distance_to(row.home) < 1 and is_inf(guards.tick(DT).gap), "back on duty")


func parked() -> void:
	var row := post()
	var at: Vector3 = row.at + Vector3.FORWARD * 3.0
	feet.blocks["test car"] = {"at": at + Vector3.UP, "size": Vector3(2, 2, 3), "rotation": 0.0}
	alert("jack_scooter")
	for i in 360:
		guards.tick(DT)
		for person in guards.people:
			if not feet.room(person.at, Guards.RADIUS):
				check(false, "walked through parked car")
				return
	feet.blocks.erase("test car")


## Walled in on all sides. Nobody vanishes while the player looks, and nobody stands there for good once they do not.
func stuck() -> void:
	var row := post()
	alert("jack_scooter")
	for i in 60: guards.tick(DT)
	var walls := []
	for i in 4:
		var way := Vector3.FORWARD.rotated(Vector3.UP, i * PI / 2)
		walls.append("wall %d" % i)
		feet.blocks[walls[i]] = {"at": row.at + way * 0.75 + Vector3.UP, "size": Vector3(1.6, 0.4, 0.3), "rotation": i * PI / 2}
	game.camera.look_at_from_position(row.at + Vector3(0, 4, 5), row.at)
	check(not guards._hidden(row.at), "in plain sight")
	for i in 720:
		guards.tick(DT)
		if row not in guards.people:
			check(false, "vanished before the player's eyes after %.1f s" % (i * DT))
			break
	game.camera.rotate_y(PI)
	for i in 360: guards.tick(DT)
	check(row not in guards.people, "gone once nobody looks")
	for id in walls: feet.blocks.erase(id)


func place(at: Vector3) -> void:
	game.walker.place(at)
	game.camera.position = at + Vector3.UP
	game.camera.rotation = Vector3.ZERO


func alert(event: String) -> void:
	heat.report_offence(event, game.walker.body, true, "uniform", 0)


func village() -> void:
	var edge := Vector3(-1229.6, 0, 722)
	place(edge)
	alert("jack_car")
	var start := Vector3.INF
	var stop := Vector3.INF
	var smallest := INF
	var driving := false
	var dismounted := false
	for i in 600:
		var state := guards.tick(DT)
		if guards.buggies:
			var car = guards.buggies.front()
			if not start.is_finite():
				start = car.global_position
				print("Village start ", start, " lanes ", car.route, " stop ", car.stop)
			stop = car.global_position
			if not car.crew and not car.route and guards.nearby(stop, 4): dismounted = true
			if not Guards.Buggy.allowed(heat, car.global_transform):
				check(false, "entered village")
				break
			if car.speed > 0 and guards.in_the_way().front().velocity.length() > 0: driving = true
			smallest = minf(smallest, stop.distance_to(edge))
		if i == 60: place(Vector3(-1285.3, 0, 695.4))
		if i > 545: check(not state.seen and is_inf(state.gap), "foot pursuit gave up")
	print("Village stop ", stop, " nearest ", smallest)
	check(driving and smallest < 18 and start.distance_to(stop) > 10, "buggy reaches village edge")
	check(dismounted, "crew left vehicle")


func lure() -> void:
	place(guards._point("brighton_gate") + Vector3(4, 0, -1))
	guards.tick(DT)
	var row: Dictionary = guards.people.front()
	var at: Vector3 = row.at
	check(guards.lure(at + Vector3.FORWARD * 5) and guards.lured("brighton_gate"), "stone")
	for i in 150: guards.tick(DT)
	check(row.at.distance_to(at) > 2.5, "leaves bench")
	var near := guards.nearby(row.at, 1.0)
	check(near.size() == 1, "can fight")
	guards.take(row)
	guards.tick(DT)
	check(not guards.people, "no duplicate while fighting")
	guards.give_back(at, true)
	check(guards.people.size() == 1 and not guards.nearby(at, 1), "resting")
	guards.roadblock([at], true)
	check(guards.cones.get_child_count() >= 12 and guards.buggies.size() == 1, "cones and parked car")
	if guards.buggies:
		var net = game.traffic.net
		var lane: Dictionary = net.nearest(at)
		var pose := Guards.Buggy.pose_at(net, lane.lane, lane.s)
		var off: Vector3 = pose.affine_inverse() * guards.buggies[0].global_position
		check(feet.body_clear(pose.translated_local(Vector3(0, 0, off.z)), Vector2(1.1, 2.6)), "roadblock leaves room for the van")
	guards.roadblock([], false)
	check(not guards.cones and not guards.buggies, "dismantled")
	guards.clear()
	for i in Guards.LIMIT: guards._add("", at + Vector3.RIGHT * (40 + i))
	guards.man("brighton_gate")
	check(guards._count() == Guards.LIMIT, "an existing guard takes the bench at full strength")
	check(not guards.lure(at) and guards.lure(at, "brighton_gate") and guards.lured("brighton_gate"), "one throw reaches the assigned guard beyond 32 m")


func sight() -> void:
	var row := post()
	var far: Vector3 = row.at + Vector3(18, 0, 11)
	row.actor.look_at(far)
	check(guards.sees(far) and not guards.sees(row.at + Vector3.FORWARD * 8), "daylight cone")
	game.hour = 22
	check(not guards.sees(far), "night")
	game.hour = 12
	# Find two free points across a real wall with a house between them.
	for i in 120:
		var start := Vector3(760 + i % 12 * 3, 0, 245 + floori(i / 12.0) * 3)
		if not feet.room(start, Guards.RADIUS): continue
		for direction in [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]:
			for d in range(4, 28, 2):
				var end: Vector3 = start + direction * d
				var mid := start.lerp(end, 0.5)
				if feet.kind(mid.x, mid.z) != feet.HOUSE or not feet.room(end) or feet.hit(start, end, 0.02) < 0: continue
				row.at = start
				row.actor.look_at_from_position(start, end)
				check(not guards.sees(end), "through a house")
				print("Sight blocked between ", start, " and ", end)
				return
	check(false, "no house crossing found")


func scooters() -> void:
	var story = game.sandbox.story
	var save: Dictionary = story.snapshot()
	for stop in story.line.stops.slice(0, 5): story.line.done_stops[stop.id] = true
	story.line.set_fact("begun.m5_banner_swap")
	place(Vector3(1199.2, 0, 84.6))
	heat.search.alert(2, 60.0, "uniform", 0)
	for i in 120:
		guards.tick(DT)
		if guards.buggies: break
	check(not guards.buggies.is_empty(), "Vincom dispatch")
	if guards.buggies:
		var patrol = guards.buggies[0]
		check(patrol.rider and patrol.crew and patrol.car.sheet.id == "vinfast_evo200", "guard rides an Evo")
		check(patrol.obstacle().half.x < Guards.Buggy.HALF.x, "scooter collision width")
		for i in 600:
			guards.tick(DT)
			if not patrol.crew: break
		check(not patrol.crew and not patrol.rider.visible, "off the scooter on arrival")
	story.restore(save)


func escape() -> void:
	# A 3.4 m/s run down the long Hải Âu carriageway.
	var net = game.traffic.net
	var lane: int = net.nearest(Vector3(763.7, 0, 237.4)).lane
	var start: Vector3 = net.point(lane, 12)
	var row := guards._add("", start)
	row.actor.look_at(net.point(lane, 23))
	place(net.point(lane, 23))
	alert("jack_scooter")
	var spotted := false
	var last := 0.0
	for i in 1800:
		var at: Vector3 = net.point(lane, 23 + game.RUN * i / 20.0)
		place(at)
		var state := guards.tick(0.05)
		if state.seen:
			spotted = true
			last = i / 20.0
		if state.gap < 2:
			check(false, "caught a running player")
			break
		heat.tick(0.05, state.seen, "uniform", Vector2(at.x, at.z), false, {}, "unseen")
		if not heat.level(): break
	print("Last seen ", last, " heat ", heat.level())
	check(spotted and heat.level() == 0, "running escape")


func sapphire() -> void: chase(Vector3(-471, 0, 32))
func haiau() -> void: chase(Vector3(763.7, 0, 237.4))
func ngoctrai() -> void: chase(Vector3(50.8, 0, -129.6))


func chase(at: Vector3) -> void:
	var net = game.traffic.net
	var road: Dictionary = net.nearest(at)
	place(net.point(road.lane, road.s))
	alert("ram_bql")
	var cost := 0
	var full := 0
	var samples := 0
	var stretches: Array[float] = []
	var part := 0
	var peak := Vector2i.ZERO
	var met := false
	for i in 3600:
		var s: float = road.s + sin(i / 340.0) * 19.0
		place(net.point(road.lane, s))
		var before := Time.get_ticks_usec()
		var result := guards.tick(DT)
		var elapsed := Time.get_ticks_usec() - before
		cost += elapsed
		part += elapsed
		if i % 300 == 299:
			stretches.append(part / 300000.0)
			part = 0
		if result.gap < 5: met = true
		var n := guards.people.size()
		var cars := guards.buggies.size()
		peak = Vector2i(maxi(n, peak.x), maxi(cars, peak.y))
		if n == 8 and cars == 3:
			full += elapsed
			samples += 1
		if guards._count() > 8 or cars > 3:
			check(false, "population cap")
			break
		for row in guards.people:
			if not feet.room(row.at, Guards.RADIUS) or not guards._space(row.at, row.id):
				print("Guard ", row.id, " tick ", i, " room ", feet.room(row.at, Guards.RADIUS), " space ", guards._space(row.at, row.id))
				for other in guards.people:
					if row.id != other.id and row.at.distance_to(other.at) < 1.0: print("Neighbour ", other.id, " ", other.at, " gap ", row.at.distance_to(other.at))
				for car in guards.buggies:
					if row.at.distance_to(car.global_position) < 3.0: print("Buggy ", car.to_local(row.at))
				check(false, "wall, water or overlap at " + str(row.at))
				return
	print("Peak ", peak, " mean ms ", cost / 3600000.0, " full ticks ", samples, " full mean ms ", full / maxf(1, samples * 1000))
	check(peak.x == 8 and peak.y == 3 and met and guards.cones and guards.people.any(func(r): return r.who == "chu_hung"), "full response")
	# Other work on a shared machine makes some stretches of five seconds slow. What the guards themselves cost shows in the quieter quarter of them.
	stretches.sort()
	print("Quiet stretch %.2f ms, slowest %.2f ms" % [stretches[2], stretches[-1]])
	check(samples > 600 and stretches[2] < 1.0, "cost budget")


func picture(id: String, eye: Vector3, focus: Vector3, fov: float) -> void:
	game.camera.look_at_from_position(eye, focus)
	game.camera.fov = fov
	for i in 5: await RenderingServer.frame_post_draw
	var out := OS.get_environment("OUT").path_join(id + ".png")
	check(root.get_texture().get_image().save_png(out) == OK, "save " + id)


func pictures() -> void:
	var sun := DirectionalLight3D.new()
	game.add_child(sun)
	sun.rotation_degrees = Vector3(-62, -148, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.25
	var world := WorldEnvironment.new()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("b5d8f4")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("e7edff")
	sky.ambient_light_energy = 0.63
	sky.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	sky.tonemap_exposure = 1.25
	world.environment = sky
	game.add_child(world)
	var guard := post()
	var at: Vector3 = guard.at
	game.town.reach = 165
	game.town.fill(at)
	for i in 60: guards.tick(DT)
	await picture("post", at + Vector3(-1.15, 1.42, -3.45), at + Vector3.UP * 0.97, 36)
	var runner := Guards.Actor.new()
	game.add_child(runner)
	runner.add_child(Guards.Foot.one(Guards.Foot.upright(0.18, 1.75)))
	runner.setup(game.sandbox._wardrobe.dress("player"), feet.floor_height_at)
	alert("jack_scooter")
	for i in 145:
		var p: Vector3 = at + Vector3.FORWARD * (2.8 + i * DT * game.RUN)
		game.walker.place(p)
		runner.global_position = game.walker.body
		runner.step(DT)
		guards.tick(DT)
	var centre: Vector3 = guard.actor.global_position.lerp(runner.global_position, 0.53)
	await picture("chase", centre + Vector3(5.6, 1.4, -4.5), centre + Vector3.UP + Vector3.FORWARD * 0.45, 32)
	runner.free()
	guards.clear()
	guards.roadblock([at + Vector3(10, 0, 6)], true)
	var car = guards.buggies.front()
	var pose: Transform3D = car.global_transform
	var hung := guards._add("", pose * Vector3(-1.9, 0, -0.5), "chu_hung")
	hung.actor.global_basis = pose.basis
	for i in 24:
		guards._animate(hung, DT)
		car.drive(DT, guards)
	await picture("roadblock", pose * Vector3(-5, 2.35, -8), pose * Vector3(0, 0.75, -1.5), 38)
	guards.clear()
