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
var before_ground


func compare(with: bool) -> void:
	game.parts.shoulder.fences = game.fences if with else null
	game.walker.ground = game.town.footing if with else before_ground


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
	before_ground = Main.Town.read("res://data/town").footing
	var solids: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/furniture_solids.json"))
	before_ground.furnish(solids.boxes, solids.rounds)
	check(fences._rows.size() == 1003, "%d fences are known" % fences._rows.size())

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
		compare(false)
		stand(at, atan2(-ahead.x, -ahead.y))
		var before: Vector3 = view.eye(0.0).origin
		compare(true)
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
			compare(false)
			view.view.reset()
			if side(view.eye(0.0).origin, a, b) * side(at, a, b) < 0.0: wrong_before += 1
			compare(true)
	check(asked > 700 and wrong == 0, "%d places beside fences: %d with the eye behind one, %d before" % [asked, wrong, wrong_before])

	# What it costs: one look round every tenth of a second, at the fence and in a street of gardens.
	for with in [false, true]:
		compare(with)
		stand(spot.call(0.62, 1.2), 0.0)
		var took := Time.get_ticks_usec()
		for i in 3000: view.eye(DT)
		print("     %s: %.1f microseconds a picture" % ["with the fences" if with else "without", (Time.get_ticks_usec() - took) / 3000.0])
	compare(true)
	gates()
	traffic(spot.call(0.62, 0.0), Vector3(out_.x, 0, out_.y))
	yards()
	access()
	await fight_at(spot.call(0.62, 0.0), Vector3(out_.x, 0, out_.y))
	closed_save()
	print("BAD: %d" % bad if bad else "All good")
	quit(1 if bad else 0)


# A full-speed walker, the two vehicle sizes and the same movement queries
# on the unfenced town. The drivers use their normal pedals and wall response.
func traffic(at: Vector3, normal: Vector3) -> void:
	var feet = game.town.footing
	var net = game.traffic.net
	for s in [-1.0, 1.0]:
		var start: Vector3 = at + normal * s * 1.5
		stand(start, Basis.looking_at(-normal * s).get_euler().y)
		walk(1.0, Vector2(0, 1), true)
		check(side(game.walker.body, A, B) * s > 0.17 and game.walker.body.distance_to(at) < 0.4, "running into Brighton from side %d" % s)
		check(not feet.opens(start, at - normal * s, 0.28, 0.2), "the patrol cannot walk through")
	var pose := Transform3D(Basis.looking_at(-normal), at + normal * 3.5)
	for half in [Vector2(0.36, 0.95), Vector2(0.95, 2.35)]:
		var driver := preload("res://addons/anka_world/streets/driver.gd").new()
		var road := Main.Traffic.new()
		road.setup(net)
		driver.setup(feet, road, {}, {"width": 2 * half.x, "length": 2 * half.y, "two_wheels": half.x < 0.5})
		driver.hard = true # Wrecks sets this for the player's vehicle.
		driver.place(pose.origin, pose.basis.get_euler().y)
		driver.drive.speed = 5.0
		var least := INF
		var struck := false
		for i in 90:
			driver.step(DT, 0.0 if struck else 1.0, 0.0, struck)
			if driver.speed() <= 0.0: struck = true
			least = minf(least, side(driver.pose.origin, A, B))
		check(struck and least >= half.y - 0.02 and least < half.y + 0.15 and absf(driver.speed()) < 0.5, "half length %.2f, closest centre %.3f m, speed %.2f" % [half.y, least, driver.speed()])
		for i in 120: driver.step(DT, -1.0)
		check(side(driver.pose.origin, A, B) > least + 0.5, "reverses clear")
	for with in [false, true]:
		var g = before_ground
		if with:
			var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(Main.Fences.BOOK)).walls
			var start := Time.get_ticks_usec()
			g.add_walls(rows)
			var added := Time.get_ticks_usec()
			game.fences.lanes(net)
			print("Index walls %.2f ms, measure lanes %.2f ms" % [(added - start) / 1000.0, (Time.get_ticks_usec() - added) / 1000.0])
		var began := Time.get_ticks_usec()
		for i in 3000:
			g.opens(pose.origin, pose.origin - normal * 0.2, 0.184, 0.2)
			g.body_clear(pose, Vector2(0.95, 2.35))
		print("Walk and drive at Brighton, fenced=", with, " microseconds per pair ", (Time.get_ticks_usec() - began) / 3000.0)


func gates() -> void:
	var feet = game.town.footing
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Main.Fences.BOOK))
	var shut := 0
	var drive := 0
	for gate in book.gates:
		var p := Transform3D(Basis(Vector3.UP, gate.turn), Main.vector(gate.at))
		if feet.hit(p * Vector3.FORWARD, p * Vector3.BACK, 0.28) >= 0 and before_ground.hit(p * Vector3.FORWARD, p * Vector3.BACK, 0.28) < 0: shut += 1
		if int(gate.plot) in [5, 9] and gate.main:
			check(feet.opens(p * Vector3.FORWARD, p * Vector3.BACK, 0.28, 0.2), "school gate %d is open on foot" % gate.plot)
			for i in range(-4, 5):
				if not feet.body_clear(p.translated_local(Vector3(0, 0, i * 0.25)), Vector2(0.94, 2.25)): break
				if i == 4: drive += 1
	check(drive == 2 and shut == 0, "%d gates, %d new obstructions, %d school gates clear for cars" % [book.gates.size(), shut, drive])
	var missed := 0
	for row in book.walls:
		var middle := Vector3((row[0] + row[2]) / 2, 0, (row[1] + row[3]) / 2)
		if feet.hit(middle, middle, 0.05) < 0 or feet.body_clear(Transform3D(Basis(), middle), Vector2(0.35, 0.8)): missed += 1
	check(missed == 0, "%d walls missed at their centres" % missed)


func fight_at(at: Vector3, normal: Vector3) -> void:
	var ring = game.sandbox.street
	ring.set_physics_process(false)
	game.ride.seated = false
	game.walker.place(at + normal)
	var centre := at + normal * 2
	check(ring.fight({"ground": [centre.x, centre.z, 6.0], "waves": [1], "who": "student"}), "fight beside Brighton")
	await physics_frame
	for i in 20: ring.host.move_fighter(ring.host.player, -normal * 18.0, DT)
	var away := side(ring.host.player.global_position, A, B)
	check(away > 0.15 and away < 0.9, "a pushed fighter stopped %.2f m from the fence" % away)
	ring.stop()
	await flung(ring, at, normal)


# A fence is thin: whoever is flung through it would lie behind it, where neither side reaches the other and the fight never ends.
func flung(ring, at: Vector3, normal: Vector3) -> void:
	var centre := at + normal * 2
	for push in [300.0, 1600.0, 9000.0]:
		for near in [0.4, 1.5]:
			game.walker.place(at + normal * 3)
			ring.fight({"ground": [centre.x, centre.z, 6.0], "waves": [1], "who": "student"})
			ring.host.ai = false
			var foe = ring.host.rivals[0]
			foe.global_position = at + normal * near
			for i in 5: await physics_frame
			foe.drop(-normal * push + Vector3.UP * push * 0.1)
			var ticks := 0
			while foe.state != foe.FIGHTS and ticks < 1500:
				ring.host.step(DT)
				await physics_frame
				ticks += 1
			var lies: Vector3 = foe.body.ragdoll.bones.Hips.global_position
			check(foe.state == foe.FIGHTS and side(foe.global_position, A, B) > 0.15, "flung at the fence from %.1f m with %.0f Ns: %s after %.1f s, %.2f m before it, hips %.2f m" % [near, push, "stands" if foe.state == foe.FIGHTS else "lies", ticks * DT, side(foe.global_position, A, B), side(lies, A, B)])
			ring.stop()
	# Somebody who loses their balance at the end of every rise, as one in thirty did after the hardest of these throws and never stood again.
	ring.fight({"ground": [centre.x, centre.z, 6.0], "waves": [1], "who": "student"})
	ring.host.ai = false
	var foe = ring.host.rivals[0]
	for i in 5: await physics_frame
	foe.drop(normal * 200.0)
	var falls := 0
	var ticks := 0
	while foe.state != foe.FIGHTS and ticks < 1500:
		ring.host.step(DT)
		if foe.body.state == foe.body.RISES and foe.body._rise_left < 0.1 and foe.body.ragdoll.is_puppet():
			foe.body.fall()
			falls += 1
		await physics_frame
		ticks += 1
	check(foe.state == foe.FIGHTS and falls == 1, "whoever falls again over getting up stands the next time: %d falls, %.1f s" % [falls, ticks * DT])
	ring.stop()


# Spots in the school yards that stand for the way out of them, and what the first tick after a start or a load takes with them: it was 4 s.
func yards() -> void:
	var book: Array = JSON.parse_string(FileAccess.get_file_as_string(Main.Fences.YARDS)).spots.map(func(p): return Vector2i(p[0], p[1]))
	var now: Array = preload("res://tests/find_yards.gd").spots(game).map(func(p): return Vector2i(p[0], p[1]))
	check(book.size() > 1000 and book.size() == now.size() and book.all(func(p): return p in now), "%d spots in the yards have a way out, and the book has %d. If not: tests/find_yards.gd" % [now.size(), book.size()])
	check(book.all(func(p): return game.town.footing._streets.has(p)), "who looks for a place to stand knows them")
	var began := Time.get_ticks_msec()
	game.sandbox.activities._offers()
	for place in ["vinschool_yard", "vinschool_bench", "brighton_gate"]: game.town.footing.standing(game.sandbox.scenes.frame(place).origin)
	var took := Time.get_ticks_msec() - began
	check(took < 1000, "work, classes and shops find their places in %d ms" % took)


func access() -> void:
	var host = game.sandbox
	var feet = game.town.footing
	var places := {}
	for id in host.scenes.stages:
		var stage: Dictionary = host.scenes.stages[id]
		for p in [stage.stage, stage.fight, host.story.anchors[id].at]:
			places[Vector3(p[0], 0, p[1])] = id
	for id in host.heat.posts:
		var p: Array = host.heat.posts[id].at
		places[Vector3(p[0], 0, p[1])] = id
	host.activities._offers()
	for row in host.spots.rows.values():
		if row.at is Vector3: places[row.at] = row.id
	var dates = host.activities.dates
	for i in dates.friends.size():
		var friend: Dictionary = dates.friends[i]
		for shift in friend.schedule: places[dates._waits(shift.place, i)] = friend.id
		for place in friend.date_spots: places[host.activities._at(place)] = place
	for at: Vector3 in places:
		var to: Vector3 = feet.standing(at)
		if not to.is_finite() or ((at - to) * Vector3(1, 0, 1)).length() > 1.5:
			check(false, "no street access for %s at %s" % [places[at], at])
	print("Checked ", places.size(), " approaches to story, work, patrol and meeting places")
	for path in [host.wheels._loop, host.wheels._delivery, host.wheels._pursuit]:
		check(path.size() > 1, "route with %d points" % path.size())
		for i in range(1, path.size()):
			if game.fences.between(path[i-1], path[i]): check(false, "route crosses fence at %s" % path[i])
	if not game.parts.has("life"): return
	var life = game.parts.life
	var parked := {}
	for row in life._lot: parked[row.at] = Vector2(row.kind.width, row.kind.length) * 0.5
	for pose in life._depot: parked[pose] = Vector2(1.25, 5)
	for row in life._stands: parked[Transform3D(Basis(Vector3.UP, row[3]), Vector3(row[0], row[1], row[2]))] = Vector2(0.36, 0.95)
	var near := 0
	for pose: Transform3D in parked:
		var half: Vector2 = parked[pose]
		var here := Vector2(pose.origin.x, pose.origin.z)
		var reach := Vector2.ONE * (half.length() + 2)
		for i in game.fences._around(here - reach, here + reach):
			var wall: PackedFloat32Array = game.fences._rows[i]
			if pose.origin.y < wall[4] - 2.5: continue
			var away: float = game.traffic.net._from_box(Vector2(wall[0], wall[1]), Vector2(wall[2], wall[3]), pose, half)
			if away > 2: continue
			near += 1
			if away <= 0.001 or feet.standing(pose.origin).distance_to(pose.origin) > half.length() + 2:
				check(false, "parked vehicle at %s, fence %.2f m away" % [pose.origin, away])
			break
	print("Checked ", parked.size(), " fixed parking places, ", near, " near a fence")


func closed_save() -> void:
	var feet = game.town.footing
	var at := Vector3(-824.1, 0, 148)
	var rows := []
	for i in 4:
		var a := at + Vector3(4, 0, 4).rotated(Vector3.UP, PI * i / 2)
		var b := at + Vector3(4, 0, 4).rotated(Vector3.UP, PI * (i + 1) / 2)
		rows.append([a.x, a.z, b.x, b.z, 2.0])
	feet.add_walls(rows)
	# The spots of data/novino/yards.json were found without these walls.
	for spot: Vector2i in feet._streets.keys(): if maxf(absf(spot.x - at.x), absf(spot.y - at.z)) < 4.5: feet._streets.erase(spot)
	var save: Dictionary = game.snapshot()
	save.erase("fenced")
	save.at = at
	save.ride.seated = false
	game.restore(save)
	check(game.walker.body.distance_to(at) >= 4 and feet.gets_out(game.walker.body, 0.184, 0.2, {}), "walk out of a sealed old save")
	save.ride.seated = true
	save.ride.pose = Transform3D(Basis(), at)
	game.restore(save)
	check(game.ride.seated and game.ride.car.position.distance_to(at) >= 4 and feet.body_clear(game.ride.driver.pose, game.ride._half), "ride out of a sealed old save")
