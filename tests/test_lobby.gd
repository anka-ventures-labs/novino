extends SceneTree
## The lobby of the TechnoPark (place/lobby.gd) as feet and camera know it: its walls hold, one gets in from the plaza, through the gate only after the guard's check, up the side stair to the
## projector, and out again. And the columns of VinUni hold as well.
##   sh tools/mac.sh test tests/test_lobby.gd -- --play
const Sight := preload("res://addons/anka_world/camera/sight.gd")
const DT := 1.0 / 30.0
var failures := 0
var game
var host
var lobby
## The furthest that anybody got out of the room without the door.
var _through := ""
## How far the door has been open.
var _door := 0.0


func _initialize() -> void: run.call_deferred()


func check(value: bool, label: String) -> void:
	print("  " if value else "BAD ", label)
	if not value: failures += 1


func at() -> Vector3: return lobby.inside(game.walker.body)


## Walks straight towards a place of the lobby's frame. True if they got there.
func goes(x: float, z: float, seconds := 12.0) -> bool:
	var there := Vector2(x, z)
	for i in roundi(seconds / DT):
		var here := at()
		var left := there - Vector2(here.x, here.z)
		if left.length() < 0.25: return true
		var way: Vector3 = lobby.global_basis * Vector3(left.x, 0, left.y)
		game.yaw = atan2(-way.x, -way.z)
		# The walker and the lobby alone: the streets of the town need not go on for this.
		game.walker.step(DT, Vector2(0, 1), game.yaw, 1.9)
		lobby.think(DT, game.walker.body)
		var now := at()
		_door = maxf(_door, lobby.door)
		# From within to without, and not through the door.
		if here.z < -0.1 and now.z >= -0.1 and absf(now.x) > 1.2 and absf(now.x) < 11.1 or absf(now.x) > 11.1 and now.z < 0.0 or now.z < -17.1: _through = str(now)
		if i % 60 == 0: await process_frame
	return false


## From the gate to the projector behind the marker, with the view held still at `yaw`. No marker may come back more than once.
func follows(yaw: float) -> void:
	game.walker.place(lobby.spot(-2.45, -7.3))
	var end: Vector3 = lobby.spot(-3.9, -11.36, lobby.data.up)
	var was := Vector3.INF
	var changes := 0
	for i in roundi(40.0 / DT):
		var aim: Vector3 = host.missions.lobby_marker(end)
		if aim != was: changes += 1
		was = aim
		var way: Vector3 = (aim - game.walker.body) * Vector3(1, 0, 1)
		if aim == end and way.length() < 1.2: break
		var local := way.normalized().rotated(Vector3.UP, -yaw)
		game.walker.step(DT, Vector2(signf(local.x) if absf(local.x) > 0.38 else 0.0, -signf(local.z) if absf(local.z) > 0.38 else 0.0), yaw, 1.9)
		lobby.think(DT, game.walker.body)
		if i % 60 == 0: await process_frame
	check(game.walker.body.distance_to(end) < 1.3 and changes <= 9, "behind the marker with the view at %.0f degrees: %.1f m from the projector, the marker moved %d times, at %s" % [rad_to_deg(yaw), game.walker.body.distance_to(end), changes, at()])


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for one in [game, game.sandbox, game.sandbox.hud]:
		one.set_process(false)
		one.set_physics_process(false)
	host = game.sandbox
	lobby = game.parts.lobby
	host.menu.start_new_game.emit({"player_name": "Phong", "outfit": "uniform", "hair": "crop"})
	host.story.pending.clear()
	for i in 60:
		host.present(DT)
		if host.cinema.playing(): host.cinema.skip()
		if host.card.showing(): host.card.dismiss()
		if not host.blocked(): break
	if game.state() != "foot": game.act("leave")
	var foot = game.town.footing
	# Whoever is sent there from afar is sent to a floor.
	check(absf(foot.floor_height_at(lobby.spot(0, -5)) - lobby.data.floor) < 0.01 and absf(foot.floor_height_at(lobby.spot(-3.9, -11.4)) - lobby.data.up) < 0.01, "hall and gallery have a floor from afar")
	var many: int = foot.blocks.size()
	check(not foot.blocks.keys().any(func(id): return str(id).begins_with("lobby")), "from afar nobody is asked for its walls")
	game.walker.place(foot.standing(lobby.spot(0, 6, 0)))
	lobby.think(DT, game.walker.body)
	check(foot.blocks.size() > many + 50, "near by they count, %d of them" % (foot.blocks.size() - many))
	check(at().z > 4.0, "somebody can stand on the plaza before the door")
	# The light fins of the tower end over the roof of the entrance (`instead` in porches.json).
	var fins: MeshInstance3D = game.parts.landmarks.made["techno fins fold west"]
	var hang := 0
	for one: Vector3 in fins.mesh.get_faces():
		var p: Vector3 = lobby.inside(fins.global_transform * one)
		if absf(p.x) < 11.1 and p.z < 0.0 and p.z > -17.1 and p.y < 7.0: hang += 1
	check(hang == 0, "nothing of the tower's light fins hangs in the hall")
	# In, and no further than the gates.
	check(await goes(0, -3.2) and absf(game.walker.body.y - lobby.data.floor) < 0.02, "in through the door")
	check(_door > 0.9, "it opens by itself")
	check(not await goes(-2.45, -8.0, 7.0), "the gate is shut before the guard has seen the badge")
	for x in [-1.27, -0.26, 1.6, -5.5]:
		await goes(x, -4.4, 6.0)
		if await goes(x, -7.5, 4.0): check(false, "through the barrier at %.1f" % x)
	check(at().z > lobby.data.gates, "nor does anybody get round it")
	await goes(-8.9, -2.9)
	check(not await goes(-10.2, -6.5, 5.0), "nor to the stair")
	# The walls: from seven places in every direction.
	var held := true
	for from in [[0, -3.0], [-9.6, -2.6], [4.5, -3.8], [9.3, -5.4], [-4.5, -4.4]]:
		for k in 12:
			game.walker.place(lobby.spot(from[0], from[1]))
			var way := Vector2.from_angle(TAU * k / 12.0) * 30.0
			_through = ""
			await goes(from[0] + way.x, from[1] + way.y, 5.0)
			var p := at()
			if _through or p.z < lobby.data.gates: 
				held = false
				print("      from ", from, " at ", p, " through ", _through)
	check(held, "the walls of the hall hold")
	# The camera: wherever somebody stands, no eye behind them is outside of the room.
	var bad := 0
	for spot in [[0, -3.5, 0.14], [-9.0, -2.6, 0.14], [10.3, -4.0, 0.14], [-3.0, -8.5, 0.14], [5.0, -8.7, 0.14], [-10.3, -16.0, 3.03], [10.4, -12.0, 3.03], [-3.9, -11.4, 3.03]]:
		var body: Vector3 = lobby.spot(spot[0], spot[1], spot[2])
		var head := body + Vector3.UP * 1.45
		var sight = Sight.about(foot, head, 4.0)
		for k in 32:
			for up in [-0.15, 0.1, 0.4]:
				var ray := Vector3(sin(TAU * k / 32.0), up, cos(TAU * k / 32.0)).normalized()
				var eye: Vector3 = lobby.inside(head + ray * sight.reach(head, ray, 3.3))
				var out: bool = absf(eye.x) > 11.06 or eye.z < -16.95 or eye.y > 6.36 or eye.y < 0.14 or eye.z > -0.05 and absf(eye.x) > 1.2 or eye.y < 3.0 and eye.z < -10.0
				if out:
					bad += 1
					if bad < 6: print("      from ", spot, " the eye is at ", eye)
	check(bad == 0, "the camera stays in the room")
	# With the guard's leave: the gate, the stair, the projector, and the way back.
	host.story.counters["m10.lobby"] = 1
	game.walker.place(lobby.spot(-9.7, -2.6))
	var turn: Vector3 = lobby.inside(host.missions.lobby_marker(lobby.spot(-3.9, -11.36, lobby.data.up)))
	check(absf(turn.x - lobby.data.lanes[0].x) < 0.1 and turn.z > lobby.data.gates, "from the benches the marker leads to the gate, not through the fence")
	game.walker.place(lobby.spot(-2.45, -4.2))
	for i in 30: lobby.think(DT, game.walker.body)
	check(lobby.opened, "the guard's word opens the gate")
	check(await goes(-2.45, -7.2), "through the gate")
	check(lobby.gate < 0.5 or await goes(-4.0, -7.4), "and on")
	check(await goes(-8.65, -6.4) and await goes(-8.7, -4.75) and await goes(-10.2, -4.75), "round to the foot of the stair")
	check(await goes(-10.2, -10.6) and absf(at().y - lobby.data.up) < 0.02, "up the stair, to %.2f m" % at().y)
	check(await goes(-3.9, -11.36), "to the projector")
	# Whoever follows the marker with keys walks in eight directions of the view, up to 22 degrees beside the way.
	for turned in range(0, 45, 5): await follows(deg_to_rad(turned))
	game.walker.place(lobby.spot(-3.9, -11.36, lobby.data.up))
	host.story.counters.erase("m10.lobby")
	for i in 20: lobby.think(DT, game.walker.body)
	check(await goes(-10.2, -10.8) and await goes(-10.2, -4.75) and await goes(-8.7, -4.75) and await goes(-8.65, -6.5) and await goes(-2.45, -7.2), "down again")
	check(await goes(-2.45, -4.4), "the gate lets everybody out")
	check(await goes(0, -2.0) and await goes(0, 4.0), "and out to the plaza")
	# Far away it is forgotten again.
	game.walker.place(foot.standing(lobby.spot(0, 120, 0)))
	game.camera.position = game.walker.body
	for i in 5: lobby.think(DT, game.walker.body)
	check(not foot.blocks.keys().any(func(id): return str(id).begins_with("lobby")), "its walls are forgotten from afar")
	# The columns: nobody walks through one of those round the crew.
	var here: Transform3D = host.scenes._framed(host.scenes.stages.vinuni_arches.crew)
	var into := 0
	for k in 48:
		var p: Vector3 = here.origin + Vector3(sin(TAU * k / 48.0), 0, cos(TAU * k / 48.0)) * 0.3
		for i in 30:
			var step := Vector3(sin(TAU * k / 48.0), 0, cos(TAU * k / 48.0)) * 0.2
			if not foot.opens(p, p + step, 0.184, 0.2): break
			p += step
		if foot.blocks.keys().any(func(id): return str(id).begins_with("landmark vinuni colonnade") and foot.inside(foot.blocks[id], p, 0.0) > 0.0): into += 1
	check(into == 0, "the columns of VinUni hold")
	check(foot.blocks.keys().filter(func(id): return str(id).begins_with("landmark vinuni colonnade")).size() == 44, "all 44 of them")
	# Put the player's back against the columns and look away from each one.
	var ring = host.street
	ring.set_physics_process(false)
	game.walker.place(here.origin)
	game.parts.colonnade.think(DT, here.origin)
	check(ring.fight(host.missions.FIGHTS.brawl_vinuni.merged({"ground": host.ground("vinuni_arches")})), "the crew comes on")
	await physics_frame
	check(absf(ring._middle.y - foot.kerb - game.parts.colonnade.PROUD) < 0.001, "the fight floor is level with the visible slabs")
	check_ring(ring, false)
	var tried := 0
	var clipped := 0
	for b: Dictionary in ring._pillars.values():
		if b.size.y < 3.0: continue
		for k in 24:
			var way := Vector3.BACK.rotated(Vector3.UP, TAU * k / 24.0)
			var p: Vector3 = ring._down(b.at + way * 0.75)
			if p.distance_to(ring._middle) > 6.9 or not foot.room(p, 0.16): continue
			ring.host.player.global_position = p
			ring._focus = p + Vector3.UP * 1.38
			ring.yaw = atan2(-way.x, -way.z)
			ring._boom.reset()
			ring._look(0.0)
			var eye: Vector3 = ring.camera.position
			tried += 1
			if Vector2(eye.x - b.at.x, eye.z - b.at.z).length() < 0.5 or eye.y < p.y + 1.8: clipped += 1
	check(tried > 0 and not clipped, "the eye stays clear of the column and above the fighter in %d views" % tried)
	ring.stop()
	game.walker.place(host.scenes.frame("haiau_cafe").origin)
	game.parts.colonnade.think(DT, game.walker.body)
	check(not foot.floors.any(func(f): return f in game.parts.colonnade._bays), "the slabs leave the floor index from afar")
	check(ring.fight(host.missions.FIGHTS.patio_brawl.merged({"ground": host.ground("haiau_cafe")})), "the jocks come on")
	await physics_frame
	check_ring(ring, true)
	ring.stop()
	print("PASS" if not failures else "FAILED %d" % failures)
	quit(1 if failures else 0)


# Probe the actual physics walls. A round ring at either of these centres
# reaches outside the paving even when the initial formation fits.
func check_ring(ring, patio: bool) -> void:
	var place := "patio" if patio else "colonnade"
	var origin: Vector3 = ring._middle + Vector3.UP
	var span := 0.0
	var bad := 0
	var row := preload("res://place/colonnade.gd").row()
	var centre := Vector2(row.at[0], row.at[1])
	for i in 120:
		var end := origin + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 120) * 12.0
		var hit: Dictionary = ring.host.ray(origin, end, ring.host.EDGE)
		if not hit:
			bad += 1
			continue
		var p: Vector3 = hit.position
		span = maxf(span, p.distance_to(origin))
		if patio:
			if p.z < 258.2 or p.z > 262.7: bad += 1
		elif absf(Vector2(p.x, p.z).distance_to(centre) - row.radius) > 3.3: bad += 1
	check(not bad and span >= 4.0, "%s stays clear of the road or lawn and gives at least eight metres to fight" % place)
	var clear := true
	var group: Array = [ring.host.player] + ring.host.rivals
	for actor in group:
		var p: Vector3 = actor.global_position
		if not ring.host.clear(p, 0.3): clear = false
		for other in group:
			if actor != other and p.distance_to(other.global_position) < 0.9: clear = false
	check(clear, "space for everyone at the " + place)
