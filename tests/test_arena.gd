extends SceneTree
# The playable arenas on Atum World's real fighting/, headless: a scripted 4 against 1 with every kind of blow, both languages in the middle of it, no
# deaths, the card at the end, then all four rooms played out by a simple player. Any engine error or warning is a failure. docs/PLAYABLE_ARENA.md says how
# to put the isolated project together.
#   -- --only flags,court          only those parts
#   -- --play [--spar --court]     no test: opens the title, or that room, in a window
#   -- --look FOLDER               no test: pictures of the rooms and the outfits, which need a window too. --only sapphire4,outfits takes a part

const Arena := preload("res://place/arena.gd")
const Host := preload("res://place/fighter_host.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
const Loc := preload("res://place/loc.gd")
const Picture := preload("res://ui/picture.gd")


class Watch extends Logger:
	var said := []
	var lock := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		lock.lock()
		said.append("%s:%d %s %s" % [file, line, code, rationale])
		lock.unlock()


const AHEAD := Vector2(0, 1)     # as hands are held: x to the right, y forward
var watch := Watch.new()
var wrong := 0
var arena: Arena
var ends := []


func _initialize() -> void:
	OS.add_logger(watch)
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	if ok: return
	wrong += 1
	print("FAIL ", what)


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--look"):
		await look(args[args.find("--look") + 1])
		return
	arena = Arena.new()
	root.add_child(arena)
	arena.setup()
	arena.ended.connect(func(id, won): ends.append([id, won]))
	if args.has("--play"):
		arena.full_bar = args.has("--finish")
		arena.play(Arena.wanted(args))
		return
	root.size = Vector2i(1280, 720)
	var parts := {"flags": flags, "outfits": outfits, "court": court, "menu": menu, "chutam": played.bind("chutam"), "vincom6": played.bind("vincom6"),
		"lagoon16": played.bind("lagoon16"), "lost": lost}
	var only: PackedStringArray = args[args.find("--only") + 1].split(",") if args.has("--only") else PackedStringArray(parts.keys())
	for id in only:
		var began := Time.get_ticks_msec()
		await parts[id].call()
		print("%s: %.1f s" % [id, (Time.get_ticks_msec() - began) / 1000.0])
	arena.free()
	await process_frame
	OS.remove_logger(watch)
	for line in watch.said: check(false, "the engine said " + line)
	print("ARENA FAILED: %d" % wrong if wrong else "ARENA OK")
	quit(int(wrong > 0))


func flags() -> void:
	for row in [[["--spar", "--duel"], "chutam"], [["--spar", "--court"], "sapphire4"], [["--spar", "--plaza"], "vincom6"], [["--spar", "--pressure"], "lagoon16"], [["--court"], ""], [["--spar"], "sapphire4"]]:
		check(Arena.wanted(PackedStringArray(row[0])) == row[1], "flags " + str(row))
	var used := {}
	for id in Arena.BINDINGS:
		check(not used.has(Arena.BINDINGS[id]), "%s and %s share a key" % [id, used.get(Arena.BINDINGS[id])])
		used[Arena.BINDINGS[id]] = id
	check(Arena.cap("counter") == "C" and Arena.cap("dodge") == "Space" and Arena.cap("skip") == "Esc" and Arena.cap("use") == "", "key caps")
	check(Arena.ROOMS.keys().all(func(id): return arena.menu.ARENAS.has(id)) and Arena.ROOMS.size() == arena.menu.ARENAS.size(), "the rooms are those of the menu")


# --- clothes

func outfits() -> void:
	for library in ["", "relative/folder", "/nowhere/at/all"]:
		check(Wardrobe.new(library).humans == null, "no library at '%s'" % library)
	var wardrobe := Wardrobe.new("")
	var plain := Wardrobe.new("")
	plain.walkers = "res://no/such/pack"
	for from in [wardrobe, plain]:
		var who = from.dress("player")
		check(who.source == ("walker" if from == wardrobe else "mannequin"), "stand-in: " + who.source)
		var mesh: MeshInstance3D = who.find_children("*", "MeshInstance3D", true, false)[0]
		var seen := {}
		for id in Wardrobe.PLAYER:
			from.wear(who, {"player_name": "Phong", "hair": Picture.HAIRS[Wardrobe.PLAYER.find(id)], "outfit": id})
			var paint: ShaderMaterial = mesh.get_active_material(0)
			check(who.outfit == id and paint.get_shader_parameter("top") == Picture.OUTFITS[id][0] and paint.get_shader_parameter("trim") == Picture.OUTFITS[id][1], id + " as in the portrait")
			check(paint.get_shader_parameter("style") == Wardrobe.PLAYER.find(id), "hair changes with it")
			seen[[paint.get_shader_parameter("top"), paint.get_shader_parameter("legs"), paint.get_shader_parameter("print")]] = true
		check(seen.size() == 4, "four different outfits")
		from.wear(who, {"outfit": "ballgown", "hair": "mohawk"})
		check(who.outfit == "lagoon" and who.hair == "tousled", "unknown words change nothing")
		# Every slot is really there to be dyed, and only where it belongs.
		var slots := {}
		for s in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(s)
			for v in arrays[Mesh.ARRAY_COLOR].size():
				var c: Color = arrays[Mesh.ARRAY_COLOR][v]
				var high: float = arrays[Mesh.ARRAY_CUSTOM0][v * 4 + 1]
				var slot := "top" if c.r > 0.5 else "legs" if c.g > 0.5 else "shoes" if c.b > 0.5 else "arms" if c.a > 0.5 else "skin"
				var was: Array = slots.get_or_add(slot, [0, INF, -INF])
				slots[slot] = [was[0] + 1, minf(was[1], high), maxf(was[2], high)]
		print("  %s slots [vertices, from m, to m] " % who.source, slots)
		check(slots.size() == 5 and slots.top[1] > 0.7 and slots.legs[2] < 1.2 and slots.shoes[2] < 0.32 and slots.arms[1] > 0.8, "slots lie where garments do")
		who.free()
	for id in wardrobe.cast:
		var who = wardrobe.dress(id)
		check(who and who.skeleton.find_bone("Hips") >= 0 and Wardrobe.OUTFITS.has(who.outfit), "dressed: " + id)
		if who: who.free()


# --- the court

func tick(seconds: float, edge := "", move := Vector2.ZERO, held := {}) -> void:
	arena.hands = {"move": move, "held": held}
	if edge: arena.press(edge)
	var until: float = arena.host.now() + seconds - 0.001
	while arena.host and arena.host.now() < until: await physics_frame


func forms(from := 0) -> Array:
	return arena.host.history.slice(from).map(func(row): return row.form)


# As far from the player as given, straight ahead or to a side, and looking at them.
func put(who: Host.Fighter, by: Vector3) -> void:
	who.global_position = arena.host.player.global_position + by
	who.look_at_point(arena.host.player.global_position)
	arena.host.fight.record(who).position = who.global_position


# In a fist the fingers fold over the palm. The palm is the side the thumb rests on.
func fists(who: Host.Fighter) -> void:
	var rig := who.figure.skeleton
	var pose := func(bone: String, rest: bool) -> Vector3:
		var i := rig.find_bone(bone)
		var hand := rig.find_bone(("Left" if bone.begins_with("Left") else "Right") + "Hand")
		return (rig.get_bone_global_rest(hand).affine_inverse() * rig.get_bone_global_rest(i) if rest else rig.get_bone_global_pose(hand).affine_inverse() * rig.get_bone_global_pose(i)).origin
	who.player.play("fight/fists")
	who.player.seek(0.0, true)
	for side in ["Left", "Right"]:
		var along: Vector3 = pose.call(side + "MiddleProximal", true).normalized()
		var thumb: Vector3 = pose.call(side + "ThumbDistal", true)
		var across: Vector3 = pose.call(side + "LittleProximal", true) - pose.call(side + "IndexProximal", true)
		var palm := along.cross(across).normalized()
		if palm.dot(thumb) < 0.0: palm = -palm
		var fold: Vector3 = (pose.call(side + "MiddleDistal", false) - pose.call(side + "MiddleProximal", false)).normalized()
		check(fold.dot(palm) > 0.5, "%s: the %s fist closes over the palm, %.2f" % [who.role, side.to_lower(), fold.dot(palm)])


func court() -> void:
	arena.senior = {"player_name": "Phong", "hair": "quiff", "outfit": "haiau"}
	var before := Time.get_ticks_msec()
	check(arena.play("sapphire4"), "the court opens")
	print("  court ready in %d ms" % (Time.get_ticks_msec() - before))
	var host: Host = arena.host
	var phong := host.player
	check(phong.role == "player" and phong.figure.outfit == "haiau" and phong.figure.hair == "quiff", "the senior of the menu")
	check(host.rivals.size() == 4 and host.rivals.all(func(g): return g.role == "varsity_jock" and g.figure.outfit == "varsity_orange"), "four jocks")
	check(arena.hud.visible and not arena.menu.visible and arena.hud.spoken.visible, "HUD, no menu, somebody taunts")
	check(phong.body != null, "the public figure falls as a body")
	for id in ["hook", "knee", "sweep_low", "elbow", "muay_clinch_knee", "wc_pak_chop", "wingchun_one_inch"]: check(host.knows(id), "knows " + id)
	for who: Host.Fighter in [phong, host.rivals[0]]: fists(who)
	check(not host.knows("spin") and not host.knows("nonsense"), "and not what nobody taught")
	host.ai = false
	arena.yaw = 0.0     # W is -Z
	await tick(0.3)
	var foe := host.rivals
	for g in foe: g.wind = 1000.0
	phong.global_position = Vector3(0, 0, 3.2)
	phong.face(Vector3.FORWARD)
	put(foe[0], Vector3(0, 0, -1.0))
	put(foe[1], Vector3(1.3, 0, 0))
	put(foe[2], Vector3(0, 0, 4.0))
	put(foe[3], Vector3(4.6, 0, -1.0))
	await tick(0.05)

	# Jab, cross, and the hook goes to the next man.
	await tick(0.28, "strike")
	await tick(0.38, "strike")
	await tick(0.45, "strike", Vector2.RIGHT)
	check(forms() == ["jab", "cross", "hook"], "one two hook: " + str(forms()))
	check(host.history[1].on == foe[0] and host.history[2].on == foe[1], "the hook changes target")
	check(arena.hud._flow == host.fight.flow and host.fight.flow >= 4 and arena.hud._style == "boxing", "flow bar %d" % host.fight.flow)

	# In Vietnamese from here on, without a pause.
	var line: Dictionary = arena.hud._lines[0].line
	var said: float = arena.hud._said
	arena.press("language")
	check(arena.loc.language == "vi" and arena.hud.style_text.text == arena.loc.t("hud.style.boxing") and arena.hud._lines[0].line == line and arena.hud._said == said, "Vietnamese in the middle of it")
	check(arena.hud.pages_of(arena.loc.pick(line)).has(arena.hud.spoken_text.text), "and the subtitle too: " + arena.hud.spoken_text.text)

	# A gold ring and C.
	host._wind_seconds = 0.6
	host.fight.warn(foe[1], "jab", 0.6)
	await tick(0.35)
	check(arena.hud.counter.visible and not arena.hud.dodge.visible, "a gold ring")
	await tick(0.27, "counter")
	check(forms().back() == "parry" and host.fight.takes(foe[1]) == 0.0 and not arena.hud.counter.visible, "countered: " + str(forms()))

	# A red one: only out of the way, and an answer.
	await tick(0.5)
	phong.global_position = Vector3(0, 0, 3.2)
	put(foe[1], Vector3(1.3, 0, 0))
	phong.face(Vector3.RIGHT)
	host._wind_seconds = 0.6
	host.fight.warn(foe[1], "shoulder", 0.6, true)
	await tick(0.35)
	check(arena.hud.dodge.visible and not arena.hud.counter.visible, "a red diamond")
	await tick(0.25, "dodge")
	check(host.fight.takes(foe[1], true) == 0.0, "dodged")
	await tick(0.2)
	await tick(0.5, "strike")
	check(forms().back() == "rising" and host.history.back().on == foe[1], "and answered: " + str(forms()))

	# Clinch and knee: Muay Thai.
	phong.global_position = Vector3(0, 0, 3.2)
	phong.face(Vector3.FORWARD)
	put(foe[0], Vector3(0, 0, -1.0))
	put(foe[1], Vector3(-3.0, 0, 3.0))
	await tick(0.4, "grab", AHEAD)
	await tick(0.5, "heavy")
	check(forms().slice(-2) == ["clinch", "knee"] and arena.hud._style == "muay_thai", "clinch and knee: " + str(forms()))
	arena.press("language")
	check(arena.loc.language == "en" and arena.hud.style_text.text == "Muay Thai", "and back to English")

	# Thrown at his friend.
	phong.global_position = Vector3(0, 0, 3.2)
	phong.face(Vector3.FORWARD)
	put(foe[0], Vector3(0, 0, -1.0))
	put(foe[3], Vector3(2.4, 0, -1.0))
	await tick(0.4, "grab", AHEAD)
	await tick(1.4, "grab", Vector2.RIGHT)
	check(forms().slice(-2) == ["hip_throw", "collision"] and host.history.back().on == foe[3], "an aimed throw: " + str(forms()))
	check(foe[0].state != Host.Fighter.FIGHTS and not foe[0].beaten, "thrown down, not beaten")
	await tick(8.0)
	check(foe[0].state == Host.Fighter.FIGHTS and host.eligible(foe[0]), "and up again to go on")
	check(not foe[0].body.ragdoll.is_puppet() and foe[0].collision_layer == Host.PEOPLE, "with nothing left of the fall")

	# A full bar and a Finisher: slow motion, surrender, a bark, a seat.
	phong.global_position = Vector3(0, 0, 3.2)
	phong.face(Vector3.FORWARD)
	put(foe[0], Vector3(0, 0, -1.0))
	put(foe[1], Vector3(-6.0, 0, 3.0))
	put(foe[2], Vector3(6.0, 0, 3.0))
	host.fight.combo.flow = 8
	host.fight.combo.last = host.now()
	arena.hud.hush()
	await tick(0.28, "finish", AHEAD)
	var slowest := 1.0
	for i in 60:
		slowest = minf(slowest, Engine.time_scale)
		await process_frame
	check(slowest < 0.1 and Engine.time_scale == 1.0, "time stops and goes on: %.2f, %.2f" % [slowest, Engine.time_scale])
	check(foe[0].beaten and foe[0].bears.reaction == "surrender_curb" and host.fight.flow == 0, "a Finisher ends in surrender")
	check(arena.hud._lines.size() > 0 and arena.hud._lines[0].line.en in arena.Kit.story("barks").combat_barks.rival_knockout.map(func(l): return l.en), "he says so")
	await tick(14.0)
	check(foe[0].state == Host.Fighter.SITS and foe[0].seat >= 0 and foe[0].global_position.distance_to(host.seats[foe[0].seat].origin) < 0.05, "and sits on the kerb")
	var rig: Skeleton3D = foe[0].figure.skeleton
	var at := func(bone: String) -> Vector3: return foe[0].global_transform.affine_inverse() * rig.global_transform * rig.get_bone_global_pose(rig.find_bone(bone)).origin
	await rig.skeleton_updated     # as drawn, with whatever the falling body still does to it
	var hips: Vector3 = at.call("Hips")
	check(hips.distance_to(Vector3(0, 0.45, -0.40)) < 0.06 and at.call("LeftFoot").y < 0.16, "hips on the kerb, feet on the floor: %s, %s" % [hips, at.call("LeftFoot")])
	for side in ["Left", "Right"]: check(at.call(side + "Hand").distance_to(at.call(side + "LowerLeg")) < 0.25, "a hand on the %s knee" % side.to_lower())
	print("  scripted: ", forms())

	# The rest is played out.
	for g in foe: g.wind = minf(g.wind, 170.0)
	host.ai = true
	await play_out("sapphire4")
	host = arena.host
	check(host.tally.surrenders == 4 and host.tally.deaths == 0, "four surrender, nobody dies: " + str(host.tally))
	check(arena.card.showing() == "mission" and arena.card.title.text == arena.loc.t("arena.sapphire4"), "a card at the end")
	check(arena.hud.prompt_box.get_child_count() == 2, "again, or the menu")
	arena.press("language")
	check(arena.card.title.text == "Sân Bóng Sapphire 4 chọi 1 (Đội Bóng Rổ)" or arena.card.title.text == arena.loc.t("arena.sapphire4") and arena.loc.language == "vi", "the card in Vietnamese")
	arena.press("language")
	arena.press("again")
	check(arena.state == "fight" and arena.card.showing() == "" and arena.host.standing().size() == 4 and arena.host != host, "Enter plays again")
	arena.press("skip")
	check(arena.state == "" and arena.host == null and arena.menu.visible and arena.menu.showing() == "practice", "Esc goes to the menu")


# Somebody who can play a little: answers rings, walks up and strikes on the beat.
func play_out(id: String, longest := 240.0) -> void:
	var host: Host = arena.host
	var began := host.now()
	var next := 0.0
	var n := 0
	var worst := 0
	while arena.state == "fight" and host.now() - began < longest:
		var edge := ""
		var move := Vector2.ZERO
		var due: float = host.turns.due - host.now() if host.turns.active != null else INF
		if due < 0.25 and due > 0.05:
			edge = "dodge" if host.turns.active.actor.next_blow.get("red", false) else "counter"
		elif host.now() >= next:
			next = host.now() + 0.40
			n += 1
			edge = "finish" if host.fight.flow >= 8 else ["strike", "strike", "heavy", "strike", "grab", "heavy"][n % 6]
		var nearest: Host.Fighter = null
		for g in host.standing():
			if host.eligible(g) and (nearest == null or g.global_position.distance_to(host.player.global_position) < nearest.global_position.distance_to(host.player.global_position)): nearest = g
		if nearest and nearest.global_position.distance_to(host.player.global_position) > 2.2 and edge != "dodge":
			var way := Basis(Vector3.UP, -arena.yaw) * (nearest.global_position - host.player.global_position).normalized()
			move = Vector2(way.x, -way.z)
		arena.hands = {"move": move, "held": {}}
		if edge: arena.press(edge)
		var t := Time.get_ticks_usec()
		await physics_frame
		worst = maxi(worst, Time.get_ticks_usec() - t)
		for who in [host.player] + host.rivals:
			if not who.global_position.is_finite() or absf(who.global_position.y) > 0.5 or absf(who.global_position.x) > 12.6 or absf(who.global_position.z) > 9.6:
				check(false, "%s left the ground at %s" % [who.name, who.global_position])
				return
	check(arena.state == "won", "%s was won: '%s', %d stand, wind %.0f" % [id, arena.state, host.standing().size(), host.player.wind])
	var used := {}
	for row in host.history: used[row.form] = used.get(row.form, 0) + 1
	print("  %s: %.0f s, %s, wind left %.0f, longest tick %.1f ms, %s" % [id, host.now() - began, host.tally, host.player.wind, worst / 1000.0, used])


func menu() -> void:
	var saves := DirAccess.get_files_at("user://")
	arena.menu.open()
	arena.menu.buttons.vincom6.pressed.emit()
	check(arena.state == "fight" and arena.room == "vincom6" and arena.host.rivals.size() == 6 and not arena.menu.visible, "the menu starts a fight")
	arena.press("settings")
	check(paused and arena.menu.showing() == "settings", "Tab holds it for the settings")
	arena.menu.sliders.shockwave.value = 0
	arena.menu.sliders.camera_shake.value = 0
	check(arena.host.settings.shockwave == 0.0 and arena.host.setting("camera_shake") == 0.0, "settings arrive")
	arena.host.kick(Vector3.UP, Vector3.RIGHT, 2.0, true)
	var felt := arena.host.feel(0.03)
	check(felt.shock.y == 0.0 and felt.turn.is_zero_approx(), "no wave and no shake")
	arena.menu.back()
	check(not paused and arena.state == "fight", "and lets go again")
	arena.menu.start_new_game.emit({"player_name": "Phong", "hair": "fringe", "outfit": "sapphire"})
	check(arena.host.player.figure.outfit == "sapphire" and arena.host.player.figure.hair == "fringe", "dressed where he stands")
	arena.press("skip")
	check(DirAccess.get_files_at("user://") == saves, "nothing was saved")


func played(id: String) -> void:
	check(arena.play(id), id + " opens")
	for g in arena.host.rivals: check(arena.host.bounds.has_point(Vector2(g.global_position.x, g.global_position.z)), "stands on the ground")
	arena.host.player.full = 1000.0
	arena.host.player.wind = 1000.0
	await play_out(id)
	var all: int = Arena.ROOMS[id].waves.reduce(func(sum, n): return sum + n, 0)
	check(arena.host.tally.surrenders == all and arena.host.tally.deaths == 0 and arena.host.rivals.size() == all, "%s: all %d surrender, nobody dies: %s" % [id, all, arena.host.tally])
	check(arena.card.showing() == "mission", id + " ends with a card")
	check(arena.host.rivals.all(func(g): return g.bears.reaction == "surrender_curb"), id + " through bears.gd")


# Whoever does nothing is sat down too, and lives.
func lost() -> void:
	arena.play("lagoon16")
	arena.hands = {"move": Vector2.ZERO, "held": {}}
	var host := arena.host
	while arena.state == "fight" and host.now() < 120.0: await physics_frame
	check(arena.state == "lost" and host.player.beaten and host.tally.deaths == 0, "the player gives up, alive: %s after %.0f s" % [arena.state, host.now()])
	check(arena.card.showing() == "busted", "caught by the guards")
	print("  idle on the lagoon: down after %.0f s" % host.now())
	check(ends.has(["lagoon16", false]), "ends are told: " + str(ends))
	for i in 240: await physics_frame
	arena.press("again")
	check(arena.state == "fight" and arena.host.player.wind == 100.0, "and may try again")
	arena.press("skip")


# --- pictures

func shoot(file: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(file)


func look(folder: String) -> void:
	arena = Arena.new()
	root.add_child(arena)
	arena.setup()
	var args := OS.get_cmdline_user_args()
	var only: PackedStringArray = args[args.find("--only") + 1].split(",") if args.has("--only") else PackedStringArray(Arena.ROOMS.keys() + ["outfits"])
	for id in Arena.ROOMS:
		if not id in only: continue
		arena.play(id)
		arena.hands = {"move": Vector2.ZERO, "held": {}}
		arena.host.player.wind = 1e6
		for i in 170:
			if i in [70, 96, 120, 145]: arena.press("strike")
			await physics_frame
		await shoot(folder.path_join(id + ".png"))
		if id == "chutam":
			var guard: Host.Fighter = arena.host.rivals[0]
			for i in 60: await physics_frame
			arena.set_process(false)
			arena.set_physics_process(false)
			guard.player.play("fight/fists")
			arena.camera.position = guard.global_position + guard.global_basis * Vector3(0.5, 1.5, 1.25)
			arena.camera.look_at(guard.global_position + Vector3.UP * 1.35)
			for i in 20: await process_frame
			await shoot(folder.path_join("hands.png"))
			arena.set_process(true)
			arena.set_physics_process(true)
		if id == "sapphire4":
			arena.host.fight.combo.flow = 8
			arena.host.fight.combo.last = arena.host.now()
			arena.press("finish")
			for i in 300:
				if i >= 24 and arena.host.rivals.any(func(g): return g.beaten): break
				await physics_frame
			await shoot(folder.path_join("finish.png"))
			var sat: Host.Fighter = arena.host.rivals.filter(func(g): return g.beaten)[0]
			for i in 900:
				if sat.state == Host.Fighter.SITS: break
				await physics_frame
			for i in 60: await physics_frame
			arena.set_process(false)
			arena.camera.position = sat.global_position + sat.global_basis * Vector3(1.3, 1.3, 2.2)
			arena.camera.look_at(sat.global_position + Vector3.UP * 0.6)
			await shoot(folder.path_join("kerb.png"))
			arena.set_process(true)
	if not "outfits" in only:
		quit()
		return
	# The clothes in a row, from near by, before and behind.
	arena.play("sapphire4")
	arena.set_process(false)
	arena.set_physics_process(false)
	arena.hud.visible = false
	arena._strip.visible = false
	for who in [arena.host.player] + arena.host.rivals: who.visible = false
	var rows: Array = Wardrobe.OUTFITS.keys()
	var wardrobe := Wardrobe.new()
	for i in rows.size():
		var who := wardrobe.dress("player", {"outfit": rows[i], "hair": Picture.HAIRS[i % 4]}, i)
		arena.add_child(who)
		who.position = Vector3((i - 4) * 0.8, 0, 0)
	arena.camera.fov = 40.0
	for row in [["front", 1.0], ["back", -1.0]]:
		arena.camera.position = Vector3(0, 1.3, 6.0 * row[1])
		arena.camera.look_at(Vector3(0, 0.95, 0))
		await shoot(folder.path_join("outfits_%s.png" % row[0]))
	arena.camera.position = Vector3(-2.0, 1.72, 1.5)
	arena.camera.look_at(Vector3(-2.0, 1.55, 0))
	await shoot(folder.path_join("heads.png"))
	quit()
