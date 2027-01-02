extends Node3D
## The sandbox owns offence reports, identification, the grab clock and fines.
## The patrol supplies the evidence and a reachable distance in metres.
signal barked(group: String, kind: String, who: String)

const Actor := preload("actor.gd")
const Foot := preload("res://addons/anka_world/lighting/foot.gd")
const Wardrobe := preload("wardrobe.gd")
const Buggy := preload("guard_buggy.gd")
const Web := preload("res://web.gd")
const RADIUS := 0.28
const STEP := 0.2
const RUN := 3.05 # Main.RUN is 3.4
const FLAT := Vector3(1, 0, 1)
const LIMIT := 8
const CARS := 3

var host
var feet
var heat
var net
var people := []
var buggies := []
var cones: Node3D
var _manual := false
var _last := Vector3.INF
var _refresh := 0.0
var _quiet := 0.0
var _stars := 0
var _village := 0.0
var _dispatch := 0
var _away := []
var _serial := 0
var _elapsed := 0.0
var _seen := false
var _model: PackedScene
# Dressed before anybody needs them, and who still is to be.
var _spare := {}
var _due := ["bql_guard", "chu_hung"]


func setup(sandbox) -> void:
	host = sandbox
	feet = host.main.town.footing
	heat = host.heat
	net = host.main.traffic.net
	# Keep one shared body through retirement so a fresh dispatch never
	# imports a multi-megabyte vehicle mesh during a physics tick.
	if FileAccess.file_exists(Buggy.MODEL + "/body.glb.bin"): _model = Buggy.Car.kept(Buggy.MODEL)


func _add(post: String, at: Vector3, who := "bql_guard") -> Dictionary:
	var actor := Actor.new()
	add_child(actor)
	actor.setup(_dressed(who), feet.floor_height_at)
	actor.global_position = at
	actor.add_child(Foot.one(Foot.upright(0.18, 1.75)))
	_serial += 1
	var row := {"actor": actor, "at": at, "home": at, "post": post, "who": who, "role": who,
		"sure": 0.0, "chase": 0.0, "respond": false, "heard": 0.0, "lure": at,
		"beat": at, "rest": 0.0, "pause": 0.0, "stuck": 0.0, "start": at,
		"origin": at, "waypoint": at, "plan": 0.0, "side": 1 if _serial % 2 else -1,
		"animation": 0.0, "id": _serial}
	if who == "chu_hung":
		row.grip = Node3D.new()
		row.horn = Buggy.horn()
		row.grip.add_child(row.horn)
		actor.hold(row.grip)
		actor.act("megaphone")
	elif post == "brighton_gate":
		actor.act("sit_kerb", 1e9)
	elif post in ["campus", "villas", "mall"]:
		var lane: Dictionary = net.nearest(at)
		if lane: row.beat = at + net.way(lane.lane, lane.s) * 9.0
	people.append(row)
	return row


# The first of a kind has everything to read, a guard 11 to 22 ms and the chief up to 143. Here it is one small step a picture, and the files are read beside the game.
# Nobody needs the chief as long as nobody is after the player.
func _prepares() -> void:
	if _due.is_empty() or _due[0] == "chu_hung" and heat.level() == 0: return
	var who: String = _due[0]
	var wardrobe: Wardrobe = host._wardrobe
	if not _spare.has(who):
		if wardrobe.brings(who) == Wardrobe.ALL: _spare[who] = wardrobe.dress(who)
	elif not Actor.learns(_spare[who].skeleton): _due.pop_front()


func _dressed(who: String) -> Wardrobe.Figure:
	_due.erase(who)
	var out: Wardrobe.Figure = _spare.get(who)
	_spare.erase(who)
	return out if out else host._wardrobe.dress(who)


func _exit_tree() -> void:
	for one: Node in _spare.values(): one.free()
	_spare.clear()


func _drop(row: Dictionary) -> void:
	people.erase(row)
	row.actor.free()


func _remove(car: Buggy) -> void:
	buggies.erase(car)
	car.solid(false)
	car.free()


func clear() -> void:
	for row in people.duplicate(): _drop(row)
	for car in buggies.duplicate(): _remove(car)
	roadblock([], false)
	_away.clear()
	_last = Vector3.INF
	_refresh = 0.0
	_quiet = 0
	_stars = 0
	_village = 0
	_dispatch = 0
	_elapsed = 0
	_seen = false


func _hidden(at: Vector3) -> bool:
	var eye: Camera3D = host.main.camera
	return not eye.is_position_in_frustum(at + Vector3.UP) or feet.hit(eye.global_position, at, 0.02) >= 0


func _count() -> int:
	var total := people.size() + _away.size()
	for car in buggies:
		if car.crew: total += 1
	return total


func _posts(player: Vector3) -> void:
	var active: Array = heat.active_posts(host.story.line.facts)
	active.append("brighton_gate") # M03's bench is outside the school post's radius.
	for row in people.duplicate():
		if row.at.distance_to(player) > 130 or (row.post and row.post not in active): _drop(row)
	for id in active:
		var p: Array = (heat.posts[id] if heat.posts.has(id) else host.story.anchors[id]).at
		var at := Vector3(p[0], player.y, p[1])
		if at.distance_to(player) > 90 or _count() >= LIMIT: continue
		if people.any(func(r): return r.post == id) or _away.any(func(r): return r.post == id): continue
		at = host.main.stands_at(at, RADIUS, STEP)
		if at.is_finite() and at.distance_to(player) > 1.0 and _hidden(at) and _space(at): _add(id, at)


func _visible(row: Dictionary, at: Vector3) -> bool:
	return row.rest <= 0 and _sight(row.actor, at)


func _sight(observer: Node3D, at: Vector3) -> bool:
	var diff := (at - observer.global_position) * FLAT
	var facing := -observer.global_basis.z
	var reach := 28.0 if facing.dot(diff.normalized()) >= 0.5 else 4.5
	if host.main.hour < 6 or host.main.hour >= 19: reach *= 0.67
	return diff.length_squared() < reach * reach and feet.hit(observer.global_position, at, 0.02) < 0


func sees(at: Vector3) -> bool:
	for row in people:
		if _visible(row, at): return true
	for car in buggies:
		if car.crew and _sight(car, at): return true
	return false


func man(post: String) -> void:
	if people.any(func(row): return row.post == post): return
	if _count() >= LIMIT:
		# Give the bench to a guard already on duty, without moving him
		# across the street or counting a ninth member of the patrol.
		var nearest := {}
		var distance := INF
		for row in people:
			if row.who != "bql_guard" or row.rest > 0: continue
			var gap: float = row.at.distance_to(_point(post))
			if gap < distance:
				nearest = row
				distance = gap
		if nearest:
			nearest.post = post
			nearest.home = _point(post)
			nearest.beat = nearest.home
		return
	for offset in [Vector3.ZERO, Vector3.LEFT * 2, Vector3.RIGHT * 2]:
		var at := _free_near(_point(post) + offset)
		if at.is_finite() and at.distance_to(host.position()) > 1:
			_add(post, at)
			return


func lure(at: Vector3, post := "") -> bool:
	var nearest := INF if post else 32.0
	var guard := {}
	for row in people:
		var d: float = row.at.distance_to(at)
		if row.post and (not post or row.post == post) and row.rest <= 0 and d < nearest:
			nearest = d
			guard = row
	if not guard: return false
	var spot: Vector3 = feet.standing(at, RADIUS, STEP)
	if not spot.is_finite() or spot.distance_to(at) > 5: return false
	guard.heard = 12.0
	guard.lure = spot
	guard.plan = 0.0
	guard.actor.rest()
	guard.actor.look(spot)
	return true


func lured(post: String) -> bool:
	for row in people:
		if row.post == post and row.heard > 0: return true
	return false


func nearby(at: Vector3, radius: float) -> Array:
	var out := []
	for row in people:
		if row.rest <= 0 and row.at.distance_to(at) <= radius and feet.hit(row.at, at, 0.02) < 0:
			out.append(row)
	out.sort_custom(func(a, b): return a.at.distance_squared_to(at) < b.at.distance_squared_to(at))
	return out


func take(row: Dictionary) -> void:
	if row not in people: return
	_away.append({"who": row.who, "home": row.home, "post": row.post})
	_drop(row)


func give_back(at: Vector3, beaten: bool) -> void:
	if not _away: return
	var old: Dictionary = _away.pop_front()
	var spot := _free_near(at)
	if not spot.is_finite(): spot = _free_near(old.home)
	if not spot.is_finite(): return
	var row := _add(old.post, spot, old.who)
	row.home = old.home
	if beaten:
		row.rest = 10.0
		row.actor.act("slump", row.rest)
	_refresh = 0


func _space(at: Vector3, except := 0) -> bool:
	# Test horizontal clearance before a step changes height at a kerb.
	for other in people:
		if other.id != except and ((at - other.at) * FLAT).length_squared() < 0.49: return false
	for car in buggies:
		var local: Vector3 = car.to_local(at)
		if absf(local.x) < car.half.x + RADIUS and absf(local.z) < car.half.y + RADIUS: return false
	return true


func _free_near(at: Vector3) -> Vector3:
	for i in 17:
		var spot := at + Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * sqrt(i) * 0.85
		if feet.room(spot, RADIUS) and _space(spot):
			spot.y = feet.floor_height_at(spot)
			return spot
	return Vector3.INF


func can_park(pose: Transform3D, except = null) -> bool:
	if not Buggy.allowed(heat, pose) or not feet.body_clear(pose, except.half if except else Buggy.HALF): return false
	for car in buggies:
		if car != except and pose.origin.distance_squared_to(car.global_position) < 14: return false
	for row in people:
		var local: Vector3 = pose.inverse() * row.at
		if absf(local.x) < 1.25 and absf(local.z) < 2.0: return false
	return true


func _park(pose: Transform3D, scooter := false) -> Buggy:
	# A pursuit can start before background downloads finish. Dispatch the
	# patrol scooter from the initial pack until the buggy body arrives.
	if not scooter and Web.in_browser() and not _model:
		Web.want_volume(Web.volume_for_vehicle(Buggy.MODEL), true)
		scooter = true
	var buggy := Buggy.new()
	_serial += 1
	buggy.name = "Buggy%d" % _serial
	add_child(buggy)
	buggy.setup(self, pose, scooter)
	buggies.append(buggy)
	return buggy


func _point(value) -> Vector3:
	if value is Vector3: return value
	if value is String: value = host.story.anchors[value].at
	return Vector3(value[0], 0, value[1])


func roadblock(points: Array, on: bool, bus := false) -> void:
	if cones: cones.free()
	cones = null
	for car in buggies.duplicate():
		if car.block: _remove(car)
	_manual = on
	if not on: return
	cones = Node3D.new()
	add_child(cones)
	var parked := false
	for p in points:
		var nearest: Dictionary = net.nearest(_point(p))
		if not nearest: continue
		var pose := Buggy.pose_at(net, nearest.lane, nearest.s)
		if not Buggy.allowed(heat, pose): continue
		for i in range(-2, 3):
			var at := pose * Vector3(i * 1.05, 0, 0)
			if not feet.room(at): continue
			at.y = feet.floor_height_at(at)
			Buggy.cone(cones, at)
		if parked or buggies.size() >= CARS: continue
		# Keep the cones across the lane, but leave a car-width way past
		# the stationary buggy. At the lake a queue pinned both drivers.
		for side in [2.3, -2.3]:
			for offset in [3.5, -3.5, 6.0, -6.0]:
				var through := pose.translated_local(Vector3(0, 0, offset))
				var bay := pose.translated_local(Vector3(side, 0, offset))
				if not feet.body_clear(through, Vector2(1.35, 5.5) if bus else Vector2(1.1, 2.6)) or not can_park(bay): continue
				if host.main.traffic.touched(bay, Buggy.HALF): continue
				if host.main.ride and host.main.ride.driver.pose.origin.distance_to(bay.origin) < 5: continue
				_park(bay).block = true
				parked = true
				break
			if parked: break


func in_the_way() -> Array:
	var out := []
	for car in buggies: out.append(car.obstacle())
	return out


func _bark(kind: String, who := "bql_guard") -> void:
	if _quiet > 0: return
	_quiet = 6.0
	barked.emit("bql_security", kind, who)


func _reinforce(who: String) -> void:
	if _count() >= LIMIT: return
	for i in 12:
		var near := _last + Vector3.RIGHT.rotated(Vector3.UP, (i + _serial) * 2.4) * (19 + i)
		var lane: Dictionary = net.nearest(near, Vector3.ZERO, 18)
		if not lane: continue
		var at: Vector3 = net.beside(lane.lane, lane.s, 2.2)
		if at.distance_to(_last) < 14 or at.distance_to(host.position()) > 90 or not _hidden(at): continue
		var spot := _free_near(at)
		if not spot.is_finite() or not _hidden(spot): continue
		var row := _add("", spot, who)
		row.actor.look_at(_last)
		return


func _send(stars: int) -> void:
	if _seen:
		for car in buggies:
			if car.crew: car.follow(_last)
	if stars == 3 and not cones:
		var ahead: Dictionary = net.nearest(_last)
		if ahead:
			var direction: Vector3 = net.way(ahead.lane, ahead.s)
			for side in [1, -1]:
				var mark: Vector3 = _last + direction * 36 * side
				if not _hidden(mark): continue
				roadblock([mark], true)
				_manual = false
				break
	if stars >= 2 and buggies.size() < (CARS if stars == 3 else 1) and _count() < LIMIT:
		var trip := Buggy.approach(self, _last, _dispatch)
		_dispatch += 1
		if trip:
			var scooter: bool = stars == 2 and host.story.line.current_stop().get("id") == "m5_banner_swap"
			var buggy := _park(trip.pose, scooter)
			buggy.route = trip.path
			buggy.metres = trip.s
			buggy.stop = trip.stop
			buggy.crew = true
			if stars == 2: _bark("star_2_buggy_chase")
	if stars == 3 and not (people + _away).any(func(r): return r.who == "chu_hung"):
		_reinforce("chu_hung")
	var wanted: int = [0, 2, 3, 8][stars]
	if _count() < wanted: _reinforce("bql_guard")
	people.sort_custom(func(a, b): return a.at.distance_squared_to(_last) < b.at.distance_squared_to(_last))
	for row in people:
		row.respond = wanted > 0 and row.rest <= 0 and row.heard <= 0
		if row.respond: wanted -= 1


func _traffic(dt: float, player: Vector3, stars: int) -> void:
	for car in buggies.duplicate():
		var done: bool = stars < 2 or (not car.crew and car.global_position.distance_to(player) > 70)
		if not car.block and (car.global_position.distance_to(player) > 130 or (done and _hidden(car.global_position))):
			_remove(car)
			continue
		if stars < 2:
			car.route.clear()
			car.speed = 0
		car.drive(dt, self)
		if car.crew and not car.route:
			var spot := _free_near(car.global_transform * Vector3(-1.42, 0, 0))
			if spot.is_finite():
				car.crew = false
				if car.rider: car.rider.hide()
				_add("", spot).respond = stars > 0


## Follow the street round a blind corner. Reconsider periodically so
## somebody on foot can cut across the pavement as soon as it opens.
func _plan(row: Dictionary, goal: Vector3) -> void:
	row.waypoint = goal
	row.plan = 0.65
	var start: Vector3 = row.at
	if start.distance_to(goal) < 5 or feet.opens(start, goal, RADIUS, STEP): return
	var lane: Dictionary = net.nearest(start)
	if not lane: return
	var along: Vector3 = net.way(lane.lane, lane.s)
	var sign_ := 1 if along.dot(goal - start) >= 0 else -1
	var probe: Vector3 = net.point(lane.lane, lane.s + sign_ * 8.0)
	if probe.distance_to(start) > 1.0: row.waypoint = probe


func _walk(row: Dictionary, goal: Vector3, dt: float, speed: float) -> void:
	var start: Vector3 = row.at
	if start.distance_to(goal) < 0.85:
		row.stuck = 0
		row.plan = 0
		return
	row.plan -= dt
	if row.plan <= 0 or row.waypoint.distance_to(start) < 0.6: _plan(row, goal)
	var delta: Vector3 = (row.waypoint - start) * FLAT
	var change := delta.normalized() * minf(dt * speed, 0.35)
	var end := start + change
	if not feet.opens(start, end, RADIUS, STEP): end = feet.slide(start, change, RADIUS, STEP)
	if end.distance_to(start) < change.length() * 0.25 or not _space(end, row.id):
		end = start
		for turn in [0.85, -0.85, 1.65, -1.65]:
			var side := start + change.rotated(Vector3.UP, turn * row.side)
			if _space(side, row.id) and feet.opens(start, side, RADIUS, STEP):
				end = side
				break
	row.stuck += dt
	if end.distance_to(row.start) > 1:
		row.start = end
		row.stuck = 0
	if row.stuck >= 4:
		if _hidden(row.at):
			_drop(row)
			_refresh = 0
		else: _turn_round(row)
		return
	if end == start: return
	end.y = feet.floor_height_at(end)
	row.actor.global_basis = Basis.looking_at((end - start) * FLAT)
	row.at = end


# Nobody vanishes before the player's eyes. Whoever gets no further turns round and goes where there is most room, and tries again from there. On a round
# they give it up and stay where they are.
func _turn_round(row: Dictionary) -> void:
	row.stuck = 0.0
	row.side = -row.side
	row.heard = 0.0
	row.actor.look(null)
	if row.chase <= 0:
		row.home = row.at
		row.beat = row.at
	var back: Vector3 = row.actor.global_basis.z * FLAT
	for turn in [0.0, 0.7, -0.7, 1.4, -1.4, 2.1, -2.1]:
		for far in [4.0, 2.0]:
			var spot: Vector3 = row.at + back.normalized().rotated(Vector3.UP, turn * row.side) * far
			if not _space(spot, row.id) or not feet.opens(row.at, spot, RADIUS, STEP): continue
			row.waypoint = spot
			row.plan = far / 1.35
			if row.chase <= 0:
				spot.y = feet.floor_height_at(spot)
				row.home = spot
				row.beat = spot
			return
	row.actor.rotate_y(PI)


## The nearest of those who are after the player, or null.
func after() -> Node3D:
	var best: Dictionary = {}
	for row in people:
		if row.chase > 0 and row.heard <= 0 and row.rest <= 0 and (not best or row.at.distance_squared_to(host.position()) < best.at.distance_squared_to(host.position())): best = row
	return best.actor if best else null


## It has been talked over. Nobody calls after the player that they have lost them.
func calm() -> void: _quiet = 8.0


func _move(row: Dictionary, hot: bool, dt: float) -> void:
	row.chase = row.chase + dt if hot and row.respond else 0.0
	if row.heard > 0 or row.chase > 0: row.pause = 0.0
	if row.rest > 0:
		row.rest -= dt
	elif row.heard > 0:
		row.heard -= dt
		_walk(row, row.lure, dt, 1.8)
		if row.heard <= 0 and is_instance_valid(row.actor): row.actor.look(null)
	elif row.chase > 0:
		# Hold the perimeter instead of shoving through another guard
		# already within grabbing distance.
		var gap: float = row.at.distance_to(_last)
		if gap < 1.65 and feet.opens(row.at, _last, 0.05, STEP):
			row.stuck = 0.0
			row.plan = 0.0
			var facing: Vector3 = (_last - row.at) * FLAT
			if facing.length() > 0.1 and row.sure > 0: row.actor.global_basis = Basis.looking_at(facing)
		else:
			_walk(row, _last, dt, RUN if row.chase > 1.2 else 2.0)
		if is_instance_valid(row.actor) and row.at.distance_to(_last) < 1 and row.sure == 0:
			row.actor.rotate_y(dt * 1.6)
	elif row.at.distance_to(row.home) > 0.85:
		_walk(row, row.home, dt, 1.35)
	elif not row.post and _hidden(row.at):
		_drop(row)
	elif row.post == "brighton_gate":
		if row.pause <= 0: row.actor.act("sit_kerb", 1e9)
		row.pause = 1
	elif row.beat != row.home:
		row.pause -= dt
		if row.pause <= 0:
			var dest: Vector3 = row.beat
			row.beat = row.home
			row.home = dest
			row.pause = 3.0


func _animate(row: Dictionary, dt: float) -> void:
	row.animation += dt
	if row.animation < 0.09999 and not host.main.camera.is_position_in_frustum(row.at + Vector3.UP): return
	row.actor.step(row.animation)
	row.animation = 0.0
	if row.has("horn"):
		# The attachment is at the wrist. Centre the handle in the palm
		# and keep the mouth of the horn clear of his sleeve.
		var facing: Basis = row.actor.global_basis
		var grip: Vector3 = row.grip.global_position
		var raised: bool = grip.y > row.actor.global_position.y + 1.1
		var offset := Vector3(0, 0, -0.07) if raised else Vector3(0.05, -0.08, -0.04)
		var tilt := 0.0 if raised else -0.9
		row.horn.global_transform = Transform3D(facing * Basis(Vector3.RIGHT, tilt), grip + facing * offset)


func tick(dt: float) -> Dictionary:
	_prepares()
	var player: Vector3 = host.position()
	var stars: int = heat.level()
	_quiet -= dt
	var zone: Dictionary = heat.zone_at(Vector2(player.x, player.z))
	_village = _village + dt if stars and zone.has("foot_give_up_seconds") else 0.0
	if _village >= zone.get("foot_give_up_seconds", INF): stars = 0
	if stars != _stars:
		_refresh = 0
		if stars == 0:
			_bark("cooldown_lost")
			_last = Vector3.INF
		elif _stars == 0:
			_seen = false
			_last = player
		_stars = stars
	_refresh -= dt
	if _refresh <= 0:
		_posts(player)
		if stars < 3 and cones and not _manual: roadblock([], false)
		if stars: _send(stars)
		_refresh = 0.5
	_traffic(dt, player, stars)
	# Sweep a whole tenth of a second at once. Interpolate only over the
	# segment that passed footing.opens, then animate at presentation rate.
	_elapsed += dt
	if _elapsed >= 0.09999:
		_sweep(player, stars, _elapsed)
		_elapsed = 0
	var gap := INF
	for row in people:
		row.actor.global_position = row.origin.lerp(row.at, _elapsed * 10)
		_animate(row, dt)
		if stars and row.chase > 0 and row.heard <= 0 and row.rest <= 0:
			var d: float = row.actor.global_position.distance_to(player)
			if d < gap and (d >= 2.0 or feet.opens(row.actor.global_position, player, 0.05, STEP)): gap = d
	return {"seen": stars > 0 and _seen, "gap": gap}


func _sweep(player: Vector3, stars: int, dt: float) -> void:
	_seen = false
	for car in buggies:
		car.sure = car.sure + dt if stars and car.crew and _sight(car, player) else 0.0
		if car.sure >= 0.28: _seen = true
	for row in people:
		row.sure = row.sure + dt if stars and _visible(row, player) else 0.0
		if row.sure >= 0.28:
			_seen = true
			if stars == 1: _bark("star_1_spot")
			if stars == 3 and row.who == "chu_hung" and _quiet <= 0:
				row.actor.act("megaphone")
				_bark("star_3_chu_hung_megaphone", row.who)
	if _seen: _last = player
	for row in people.duplicate():
		row.origin = row.at
		_move(row, stars > 0, dt)
