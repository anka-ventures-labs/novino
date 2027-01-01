extends SceneTree
## The contract of game/place/actor.gd, and what the feet and wrists of all twenty people measure: docs/MOTION.md has the numbers.
##   sh tools/mac.sh test tests/test_actor.gd -- --part 1/4      a quarter of the cast, about a minute. 2/4, 3/4 and 4/4 are the rest
##   sh tools/mac.sh test tests/test_actor.gd                    all four at once, three minutes and more
##   ... -- --rig nam --only stairs,pull_up                      some rows of one figure or several, or of `all`
##   ... -- --rig street_f5:street_knit                          in other clothes than their own: these are the heels of the street
##   sh tools/mac.sh test tests/test_actor.gd -- --fight         every clip of the fight, frame by frame, and fighters that move
const Actor := preload("res://place/actor.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
const Gestures := preload("res://place/gestures.gd")
const Feet := preload("res://place/feet.gd")
const Measure := preload("res://tests/measure.gd")
const DT := 1.0 / 60.0
const FLEX := 75.0
const SIDE := 35.0
const TWIST := 60.0
var bad := 0
## Rows that were really measured. A script that breaks off leaves some out, and that is a failure too.
var measured := 0
var only: PackedStringArray = []


func check(ok: bool, what: String) -> void:
	if ok: return
	bad += 1
	print("FAIL ", what)


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--only" in args: only = args[args.find("--only") + 1].split(",")
	if "--fight" in args:
		await fight()
		print("FIGHT FAILED: %d" % bad if bad else "FIGHT OK")
		quit(1 if bad else 0)
		return
	# Whoever is new in the cast is in it without being named here. Neighbours in the list wear different shoes, so every part sees most of them.
	# The last one wears the heels of the street, which are on nobody else.
	var ids: Array = Wardrobe.new().cast.keys() + ["street_f5:street_knit"]
	var part := [1, 1]
	if "--part" in args: part = Array(args[args.find("--part") + 1].split("/")).map(func(n): return int(n))
	if "--rig" in args and args[args.find("--rig") + 1] != "all": ids = Array(args[args.find("--rig") + 1].split(","))
	ids = range(ids.size()).filter(func(i): return i % part[1] == part[0] - 1).map(func(i): return ids[i])
	check(not ids.is_empty(), "somebody is in part %s" % [part])
	if part[0] == 1:
		contract()
		soles()
	for id: String in ids:
		feet(id)
		hands(id)
	Wardrobe.forget()
	check(only or measured == ids.size() * (14 + 3 + Gestures.table().size()), "everything was measured, not %d" % measured)
	print("%s: " % ", ".join(ids), "ACTOR FAILED: %d" % bad if bad else "ACTOR OK")
	quit(1 if bad else 0)


func contract() -> void:
	var one := Actor.new()
	root.add_child(one)
	one.setup(Wardrobe.new().dress("nam"), func(_p): return 0.0)
	one.step(DT)
	check(one.player.current_animation == "Idle", "stands")
	for i in 40:
		one.position.z -= 1.4 / 60
		one.step(DT)
	check(one.player.current_animation == "Walk", "walks when moved at 1.4 m/s")
	for i in 40:
		one.position.z -= 3.2 / 60
		one.step(DT)
	check(one.player.current_animation == "Run", "runs when moved at 3.2 m/s")
	for i in 40: one.step(DT)
	check(one.player.current_animation == "Idle", "stands again")
	var hips := one.skeleton.get_bone_pose_rotation(one.skeleton.find_bone("LeftUpperLeg"))
	for i in 10:
		one.position.z -= 1.4 / 60
		one.step(DT)
	check(hips.angle_to(one.skeleton.get_bone_pose_rotation(one.skeleton.find_bone("LeftUpperLeg"))) > 0.02, "the legs really move")
	check(not one.act("no such thing"), "an unknown gesture is refused")
	var toe := one.skeleton.global_transform * one.skeleton.get_bone_global_pose(one.skeleton.find_bone("LeftToes")).origin
	var heel := one.skeleton.global_transform * one.skeleton.get_bone_global_pose(one.skeleton.find_bone("LeftFoot")).origin
	check(toe.z < heel.z, "the front is -Z")
	for i in 30: one.step(DT)
	# Everything that docs/HOST_CONTRACTS.md promises.
	for id in ["talk_a", "talk_b", "talk_c", "nod", "shake_head", "shrug", "point", "arms_crossed", "hands_up", "laugh", "slump", "fist_bump", "handshake", "toss", "catch", "hold_phone",
			"phone_call", "hold_slip", "give", "take", "blow_candle", "wipe_board", "whistle", "megaphone", "wrap_hands", "stamp", "photo", "rip", "pluck_glasses", "sit_kerb", "lean", "wave",
			"strum", "raise_bat", "serve", "pull_up"]: check(one.act(id), "can " + id)
	for i in 60: one.step(DT)
	one.act("arms_crossed", 1e9)
	for i in 600: one.step(DT)
	check(one.doing() == "arms_crossed", "a held gesture stays")
	for i in 30:
		one.position.z -= 1.4 / 60
		one.step(DT)
	check(one.doing() == "", "a step away ends it")
	var thing := Node3D.new()
	one.hold(thing)
	check(one.held.has("right") and thing.is_inside_tree(), "holds")
	one.hold(null)
	check(not one.held.has("right"), "lets go")
	# The head goes to somebody at the side and no farther than a neck does.
	for i in 60: one.step(DT)
	for way in [Vector3(-3, 1.6, -3), Vector3(4, 1.6, 0.6)]:
		one.look(one.global_position + way)
		for i in 90: one.step(DT)
		var head: Basis = one.skeleton.global_basis * one.skeleton.get_bone_global_pose(one.skeleton.find_bone("Head")).basis
		var to := rad_to_deg((head.z * Vector3(1, 0, 1)).angle_to(way * Vector3(1, 0, 1)))
		check(to < (12.0 if way.z < 0.0 else 40.0) and rad_to_deg(head.z.angle_to(Vector3.FORWARD)) < 80.0, "looks there: %d degrees off" % to)
	one.free()


# Only a heel as thin as a finger adds places to what feet.gd knows of a shoe. Everybody in flat shoes walks exactly as if there were no heels in the town.
func soles() -> void:
	var thin := []
	for row: Dictionary in Wardrobe.CUTS.values():
		for garment: String in [row.m, row.f]:
			var known: Dictionary = Wardrobe.Stock.mesh(garment).get_meta("soles")
			check(known.has("Left") and known.has("Right"), "the soles of " + garment)
			# The rim of a thin heel is in the list a second time.
			var once := {}
			for p: Vector3 in known.Right[2]: once[p] = true
			if once.size() < known.Right[2].size() and garment not in thin: thin.append(garment)
	check(thin.size() == 2 and "f_belt" in thin and "f_blazer" in thin, "thin heels: %s" % [thin])
	var tip := PackedVector3Array([Vector3(0, 0, 0), Vector3(0.015, 0, 0), Vector3(0, 0, 0.015), Vector3(0, 0.05, 0.1), Vector3(0.05, 0.05, 0.1), Vector3(0, 0.05, 0.2)])
	check(Feet._thin_heel(tip).size() == 3, "the rim of a thin heel")
	tip[2].z = 0.03
	check(Feet._thin_heel(tip).is_empty(), "a broad heel needs none")


func level(_p: Vector3) -> float: return 0.0
func kerb(p: Vector3) -> float: return 0.15 if p.z < -2.0 and p.z > -5.0 else 0.0
func stairs_down(p: Vector3) -> float: return 2.0 - clampf(floorf(-p.z / 0.32), 0.0, 12.0) * 0.16
func stairs(p: Vector3) -> float: return clampf(floorf(-p.z / 0.32), 0.0, 12.0) * 0.16
func slope(p: Vector3) -> float: return -p.z * 0.2
func side_slope(p: Vector3) -> float: return p.x * 0.15


# "linh", or "linh:formal" for somebody in other clothes.
func dressed(id: String) -> Wardrobe.Figure:
	var said := id.split(":")
	return Wardrobe.new().dress(said[0], {"outfit": said[1]} if said.size() > 1 else {})


func feet(id: String) -> void:
	var who := Actor.new()
	root.add_child(who)
	who.setup(dressed(id), level)
	var m := Measure.new(who.skeleton)
	# name, ground, speed, seconds, whether it flies between steps
	for row in [["stand", level, 0.0, 3.0], ["walk", level, 1.35, 5.0], ["stroll", level, 0.6, 4.0], ["haste", level, 2.0, 4.0], ["run", level, 3.4, 4.0], ["kerb", kerb, 1.35, 6.0],
			["stairs", stairs, 0.9, 5.0], ["stairs down", stairs_down, 0.9, 5.0], ["slope", slope, 1.35, 4.0], ["across a slope", side_slope, 1.35, 4.0]]:
		if only and row[0] not in only: continue
		who.reset()
		who.floor_at = row[1]
		who.position = Vector3.ZERO
		who.rotation = Vector3.ZERO
		for i in 30: who.step(DT)
		m.begin()
		var fast: float = row[2]
		var began := 0.0
		for i in roundi(row[3] / DT):
			# Nobody is at full speed at once. walker.gd takes a fifth of a second.
			began = lerpf(began, fast, 1.0 - exp(-14.0 * DT))
			who.position.z -= began * DT
			who.position.y = row[1].call(who.position)
			who.step(DT)
			m.frame(row[1])
		told(id, row[0], m, fast > 3.0)
		if fast == 0.0 or row[0] not in ["walk", "run"]: continue
		m.begin()
		for i in 60:
			began = lerpf(began, 0.0, 1.0 - exp(-57.0 * DT))
			who.position.z -= began * DT
			who.step(DT)
			m.frame(row[1])
		told(id, "stop from a " + row[0], m, false)
	if only:
		who.free()
		return
	who.reset()
	who.floor_at = level
	who.position = Vector3.ZERO
	for i in 30: who.step(DT)
	for row in [["turn on the spot", 120.0, 180], ["turn at once", 0.0, 90]]:
		m.begin()
		if row[1] == 0.0: who.rotation.y += PI * 0.6
		for i in row[2]:
			who.rotation.y += deg_to_rad(row[1]) * DT
			who.step(DT)
			m.frame(level)
		told(id, row[0], m, false)
	who.free()


func told(id: String, what: String, m: Measure, flies: bool, slides := 0.020) -> void:
	measured += 1
	print("%-5s %-20s lower sole at most %5.1f mm over, any at most %5.1f mm under, slid %4.1f mm, %d steps" % [id, what, m.low * 1000.0, m.deep * 1000.0, m.slid * 1000.0, m.steps])
	# A shoe that lies on the edge of a stair may be a little higher.
	check(flies or m.low < (0.013 if what.begins_with("stairs") else 0.010), "%s %s floats" % [id, what])
	check(m.deep < 0.010, "%s %s sinks: %s" % [id, what, m.deepest])
	check(m.slid < slides, "%s %s skates" % [id, what])


func hands(id: String) -> void:
	var worst := []
	var all := {"flex": 0.0, "side": 0.0, "twist": 0.0}
	for row in [["Idle", 0.0], ["Walk", 1.35], ["Run", 3.4]] + Gestures.table().keys():
		if only and (row[0] if row is Array else String(row)) not in only: continue
		var who := Actor.new()
		root.add_child(who)
		who.setup(dressed(id), level)
		var m := Measure.new(who.skeleton)
		who.step(DT)
		var name: String = row[0] if row is Array else String(row)
		if not row is Array: who.act(name)
		var most := 0.0
		var hand := {}
		for i in roundi((Gestures.length(name) + 0.6 if not row is Array else 2.5) / DT):
			if row is Array: who.position.z -= row[1] * DT
			who.step(DT)
			m.wrists(who.wrists)
			# No hand jumps from one picture to the next.
			for side in ["left", "right"]:
				var at: Vector3 = who.figure.global_transform.affine_inverse() * who.palm(side)
				if hand.has(side): most = maxf(most, at.distance_to(hand[side]) / DT)
				hand[side] = at
		for key in all: all[key] = maxf(all[key], m.wrist[key])
		measured += 1
		worst.append([m.wrist.flex / FLEX + m.wrist.side / SIDE, "%s flex %d side %d twist %d, hand %.1f m/s" % [name, m.wrist.flex, m.wrist.side, m.wrist.twist, most]])
		check(m.wrist.flex < FLEX and m.wrist.side < SIDE and m.wrist.twist < TWIST, "%s wrists of %s: %s" % [id, name, m.wrist])
		check(most < 9.0, "%s a hand jumps in %s: %.1f m/s" % [id, name, most])
		who.free()
	worst.sort_custom(func(a, b): return a[0] > b[0])
	print(id, " wrists at most ", all, ". Nearest to the limit: ", worst.slice(0, 6).map(func(w): return w[1]))


# --- the fight: place/footwork.gd on a real fighter, with the clock of the test and not that of the screen

func fight() -> void:
	var arena: Node3D = load("res://place/arena.gd").new()
	root.add_child(arena)
	arena.setup()
	arena.play("chutam")
	arena.set_physics_process(false)
	arena.set_process(false)
	for i in 3: await process_frame
	var host = arena.host
	host.set_process(false)
	for who in [host.player] + host.rivals: who.set_process(false)
	# Each aims at the other, who is not as tall: place/footwork.gd leans for it.
	host.fight.target = host.rivals[0]
	var done := 0
	for who in [host.player] + host.rivals.slice(0, 1):
		var m := Measure.new(who.figure.skeleton)
		var at: Transform3D = who.global_transform
		var ground := func(_p: Vector3) -> float: return at.origin.y
		var id: String = who.role
		var worst := []
		var mended := []
		var costs := []
		for clip in who.player.get_animation_list():
			if not clip.begins_with("fight/") or clip.ends_with("_walk") or only and clip.trim_prefix("fight/") not in only: continue
			who.global_transform = at
			who.footwork.feet.reset()
			who.player.speed_scale = 1.0
			who.player.play(clip, 0.0)
			who.player.seek(0.0)
			m.begin()
			var raw := {"flex": 0.0, "side": 0.0, "twist": 0.0}
			var kept := raw.duplicate()
			var high := 0.0
			for i in maxi(2, floori(who.player.get_animation(clip).length / DT)):
				frame(who)
				var now := m.wrists(who.footwork.wrists)
				for key in raw: raw[key] = maxf(raw[key], now[key])
				var hand := palm(who)
				var from := Time.get_ticks_usec()
				who.footwork.apply(DT)
				costs.append(Time.get_ticks_usec() - from)
				now = m.wrists(who.footwork.wrists)
				for key in kept: kept[key] = maxf(kept[key], now[key])
				high = maxf(high, hand.distance_to(palm(who)))
				m.frame(ground)
			var what: String = clip.trim_prefix("fight/")
			done += 1
			if raw.flex > FLEX or raw.side > SIDE or raw.twist > TWIST: mended.append("%s %d/%d/%d to %d/%d/%d" % [what, raw.flex, raw.side, raw.twist, kept.flex, kept.side, kept.twist])
			worst.append([maxf(m.deep, m.slid * 0.5), "%s under %.1f slid %.1f mm, palm moved %.1f cm" % [what, m.deep * 1000.0, m.slid * 1000.0, high * 100.0]])
			check(kept.flex < FLEX and kept.side < SIDE and kept.twist < TWIST, "%s wrists of %s: %s" % [id, what, kept])
			check(m.deep < 0.010, "%s %s sinks %.1f mm: %s" % [id, what, m.deep * 1000.0, m.deepest])
			# A whole turn on one foot goes over from heel to ball on the way.
			check(m.slid < (0.035 if what == "spin" else 0.020), "%s %s skates %.1f mm" % [id, what, m.slid * 1000.0])
		worst.sort_custom(func(a, b): return a[0] > b[0])
		print("fight %s: beyond a wrist before place/wrists.gd, as palm/side/twist: %s" % [id, mended])
		print("fight %s: worst feet: %s" % [id, worst.slice(0, 8).map(func(w): return w[1])])
		costs.sort()
		print("fight %s: feet and wrists take %d microseconds a picture, one in a hundred over %d" % [id, costs[costs.size() / 2], costs[costs.size() * 99 / 100]])
		# name, way seen from the front, metres a second
		for row in [["closes in", Vector3(0, 0, 1), 1.9], ["circles", Vector3(1, 0, 0), 1.9], ["circles fast", Vector3(-1, 0, 0), 2.56], ["backs off", Vector3(0, 0, -1), 1.9], ["jogs", Vector3(0, 0, 1), 3.0], ["sprints", Vector3(0, 0, 1), 4.6]]:
			if only and row[0] not in only: continue
			who.global_transform = at
			who.footwork.feet.reset()
			who.busy_until = -INF
			var pace := 0.0
			for i in 200:
				if i == 20: m.begin()
				pace = lerpf(pace, row[2], 0.2) if i < 150 else pace * 0.7
				who.global_position += at.basis * row[1] * pace * DT
				who._pace = pace
				who._stand()
				who.footwork.went(DT)
				frame(who)
				who.footwork.apply(DT)
				m.wrists(who.footwork.wrists)
				m.frame(ground)
			done += 1
			told(id, row[0], m, row[2] > 2.6, 0.035 if row[2] > 4.0 else 0.020)
			check(m.wrist.flex < FLEX and m.wrist.side < SIDE and m.wrist.twist < TWIST, "%s wrists while it %s: %s" % [id, row[0], m.wrist])
		who.global_transform = at
	check(only or done > 100, "every clip was measured, not %d" % done)
	arena.queue_free()


func frame(who) -> void:
	who.figure.skeleton.reset_bone_poses()
	who.player.advance(DT)


func palm(who) -> Vector3:
	var rig: Skeleton3D = who.figure.skeleton
	return rig.global_transform * rig.get_bone_global_pose(rig.find_bone("RightHand")).origin

