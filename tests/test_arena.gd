extends SceneTree
# The playable arenas on Atum World's real fighting/, headless: a scripted 4 against 1 with every kind of blow, both languages in the middle of it, no
# deaths, the card at the end, then all four rooms played out by a simple player with every style and thing in hand. The baked clips of Novino's own books
# are measured, and broken ones have to be noticed. Any engine error or warning is a failure. docs/PLAYABLE_ARENA.md says how to put the isolated project
# together.
#   -- --only flags,court          only those parts
#   -- --play [--spar --court] [--style wing_chun] [--hold bat]     no test: opens the title, or that room, in a window
#   -- --measure                   no test: where each blow of Novino's own books lands on the skinned bodies, and the distance that would touch
#   -- --look FOLDER               no test: pictures of the rooms and the outfits, which need a window too. --only sapphire4,outfits takes a part
#   -- --look FOLDER --strips      no test: every blow of Novino's own books against somebody, from first movement to rest. --only wc_inch,jab picks some

const Arena := preload("res://place/arena.gd")
const Host := preload("res://place/fighter_host.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
const Loc := preload("res://place/loc.gd")
const Strangers := preload("res://place/strangers.gd")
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
		# With tools/mac.sh draw the folder is only known there.
		await look(OS.get_environment("OUT") if OS.has_environment("OUT") else args[args.find("--look") + 1])
		return
	arena = Arena.new()
	root.add_child(arena)
	arena.setup()
	arena.ended.connect(func(id, won): ends.append([id, won]))
	if args.has("--measure"):
		await measure()
		quit()
		return
	if args.has("--play"):
		arena.full_bar = args.has("--finish")
		arena.begin_with(args)
		arena.play(Arena.wanted(args))
		return
	root.size = Vector2i(1280, 720)
	var parts := {"flags": flags, "outfits": outfits, "books": books, "bodies1": bodies.bind(BODIES[0]), "bodies2": bodies.bind(BODIES[1]), "bodies3": bodies.bind(BODIES[2]), "bodies4": bodies.bind(THEIRS.keys(), true), "faults": faults, "court": court, "styles": styles, "props": props, "brick": brick, "edge": edge, "stops": stops, "menu": menu, "ready": ready,
		"chutam": played.bind("chutam", "wing_chun"), "vincom6": played.bind("vincom6", "boxing"), "lagoon16": played.bind("lagoon16", "muay_thai"), "lost": lost,
		"chutam_bat": played.bind("chutam", "boxing", "bat"), "vincom6_bat": played.bind("vincom6", "wing_chun", "bat"),
		"sapphire4_stick": played.bind("sapphire4", "wing_chun", "stick"), "lagoon16_stick": played.bind("lagoon16", "muay_thai", "stick")}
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
	arena.begin_with(PackedStringArray(["--spar", "--style", "wing_chun", "--hold", "bat"]))
	check(arena.style == "wing_chun" and arena.held == "bat", "--style and --hold")
	arena.begin_with(PackedStringArray(["--style", "boxing"]))
	check(arena.style == "boxing" and arena.held == "bat", "one of them alone")
	arena.held = ""
	check(Arena.ROOMS.keys().all(func(id): return arena.menu.ARENAS.has(id)) and Arena.ROOMS.size() == arena.menu.ARENAS.size(), "the rooms are those of the menu")


# --- clothes

func outfits() -> void:
	# Whoever takes somebody's place first has hair of the same kind: long and open, tied, or a bob. By the public cast, which everybody has.
	var falls := func(like: String) -> Array: return Wardrobe.Stock.falls("%s_hair" % Strangers.LIKE[like][0])
	for like in ["summer_1", "summer_3"]: check(not falls.call(like)[4] and falls.call(like)[1] > 0.15, "long hair stays long: %s %s" % [like, falls.call(like)])
	for like in ["summer_2", "summer_5", "summer_8"]: check(falls.call(like)[4], "tied hair stays tied: " + like)
	check(not falls.call("summer_4")[4] and falls.call("summer_4")[1] < 0.15, "a bob stays a bob")
	# What the street wears is there for its sex, and its prints are none of those that outfits already mean something else by.
	for like: String in Strangers.CLOTHES:
		var row: Array = Strangers.CLOTHES[like]
		var sex: String = "f" if like in ["summer_1", "summer_2", "summer_3", "summer_4"] else "m"
		check(Wardrobe.Stock.has(Wardrobe.CUTS[row[0]][sex]) and (row.size() < 6 or row[5].get("print", 99) >= Wardrobe.PRINTS.size()), "clothes of the street: " + like)
	# The crowd is drawn as broad, tall and deep as whoever takes its place, all of it by one scale. So no part of the near body may be much broader or slimmer than that.
	for id: String in Strangers.COMPANY.f + Strangers.COMPANY.m:
		var line: Dictionary = Wardrobe.Stock.Build.BUILDS.get(id, {})
		check(not line.is_empty(), "a build of their own: " + id)
		if line.is_empty(): continue
		var scale: Vector3 = Wardrobe.Stock.drawn("f" if id.begins_with("street_f") else "m", id)
		for part in ["chest", "waist", "hips", "thigh"]: check(absf(line[part] / scale.x - 1.0) < 0.025, "%s is the same near by and far off: %s" % [id, part])
		check(scale.y > 0.9 and scale.y < 1.03 and absf(line.deep / scale.z - 1.0) < 0.001, "%s: height and depth %s" % [id, scale])
	for library in ["", "relative/folder", "/nowhere/at/all"]:
		check(Wardrobe.new(library).humans == null, "no library at '%s'" % library)
	# The two stand-ins, which are what is left when assets/cast is not there.
	var wardrobe := Wardrobe.new("")
	wardrobe.stocked = false
	var plain := Wardrobe.new("")
	plain.stocked = false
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
	var public := Wardrobe.new("")
	var plain_player = wardrobe.dress("player")
	var stand_in: Skeleton3D = plain_player.skeleton
	for id in wardrobe.cast:
		var who = wardrobe.dress(id)
		check(who and who.skeleton.find_bone("Hips") >= 0 and Wardrobe.OUTFITS.has(who.outfit), "dressed: " + id)
		if who: who.free()
		# The public cast: a head of their own, clothes, hair near and far, on the bones that fights and gestures move.
		who = public.dress(id)
		check(who.source == "cast" and who.face == id and who.clothes and who.locks.size() == (1 if Wardrobe.Stock.facts(who.locks[0].get_meta("hair")).has("shown") else 2), "of the public cast: " + id)
		check(range(stand_in.get_bone_count()).all(func(i): return who.skeleton.find_bone(stand_in.get_bone_name(i)) >= 0), "every bone of the stand-in: " + id)
		check(who.skeleton.scale.is_equal_approx(Vector3.ONE), "unscaled: " + id)
		who.free()
	cast_clothes(public)
	plain_player.free()
	# A small studio can supply the boy's head without having anybody cast as a student.
	var partial := Wardrobe.new()
	if partial.studio and partial.studio.people.has("p034"):
		partial.studio.people = {"p034": true}
		var boy := partial.dress("student", {}, 1)
		check(boy != null and boy.source == "studio", "a student can borrow the only available VinUni performer")
		if boy: boy.free()


# What the menu can choose has to change the shapes, on the same person and the same bones.
func cast_clothes(wardrobe) -> void:
	var who = wardrobe.dress("player")
	var rig: Skeleton3D = who.skeleton
	var garments := {}
	var locks := {}
	for id in Wardrobe.PLAYER:
		wardrobe.wear(who, {"hair": Picture.HAIRS[Wardrobe.PLAYER.find(id)], "outfit": id})
		var paint: ShaderMaterial = who.clothes.get_active_material(0)
		check(who.skeleton == rig and paint.get_shader_parameter("top") == Picture.OUTFITS[id][0] and paint.get_shader_parameter("trim") == Picture.OUTFITS[id][1], id + " of the cast as in the portrait")
		garments[who.clothes.mesh] = true
		locks[who.locks[0].mesh] = true
	check(garments.size() == 4 and locks.size() == 4, "four garments and four heads of hair")
	wardrobe.wear(who, {"outfit": "ballgown", "hair": "mohawk"})
	check(who.outfit == "lagoon" and who.hair == "tousled", "unknown words change nothing on the cast either")
	who.free()
	var two = [wardrobe.dress("varsity_jock", {}, 0), wardrobe.dress("varsity_jock", {}, 1), wardrobe.dress("linh", {}, 1)]
	check(two[0].face != two[1].face and two[2].face == "linh", "two of a kind are not twins, and Linh is always Linh")
	for one in two: one.free()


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


# --- the clips of Novino's own books, on the body

# Clip, second, hand, which of its lines, where that should look, and the least of it.
const PALMS := [["wc_chain_l", 0.13, "Left", "up", Vector3.UP, 0.7], ["wc_chain_r", 0.13, "Right", "up", Vector3.UP, 0.7], ["wc_chain_5", 0.13, "Right", "up", Vector3.UP, 0.7],
	["wc_inch", 0.28, "Right", "up", Vector3.UP, 0.6], ["wc_pak_chop", 0.19, "Right", "palm", Vector3.DOWN, 0.6], ["wc_tan_chop", 0.19, "Right", "palm", Vector3.DOWN, 0.6],
	["wc_tan_chop", 0.19, "Left", "palm", Vector3.UP, 0.3]]
const BOOKS := ["wing_chun", "props_nonlethal"]


static func ours(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/forms/%s.json" % name))


# What the baked clips have other than the books say. Empty is well. Before Atum aa4beac8 there was no wrist roll, no 60 Hz and no blend.
func baked_wrong(who: Host.Fighter) -> PackedStringArray:
	var out := PackedStringArray()
	for name in BOOKS:
		var data := ours(name)
		for id in data.moves:
			if not who.player.has_animation("fight/" + id):
				out.append(id + " is not baked")
				continue
			var clip := who.player.get_animation("fight/" + id)
			if absf(clip.length - data.moves[id][0]) > 0.001: out.append("%s lasts %.3f" % [id, clip.length])
			var arm := clip.find_track(NodePath(str(clip.track_get_path(0)).get_slice(":", 0) + ":RightLowerArm"), Animation.TYPE_ROTATION_3D)
			if arm < 0:
				out.append(id + " does not move the arm")
				continue
			var gap := 0.0
			for k in range(1, clip.track_get_key_count(arm)): gap = maxf(gap, clip.track_get_key_time(arm, k) - clip.track_get_key_time(arm, k - 1))
			if gap > 1.0 / 60.0 + 0.001: out.append("%s has %.1f ms between two pictures" % [id, gap * 1000.0])
			if data.contact.has(id) and clip.track_find_key(arm, data.contact[id], Animation.FIND_MODE_APPROX) < 0: out.append("%s has no picture of its contact" % id)
			if absf(clip.get_meta("blend_s", -1.0) - data.blend_s.get(id, -1.0)) > 1e-4: out.append("%s is blended in %s s" % [id, clip.get_meta("blend_s", -1.0)])
	for row in PALMS:
		still(who, row[0], row[1])
		var much: float = hand(who, row[2])[row[3]].dot(row[4])
		if much < row[5]: out.append("%s: the %s hand is turned wrongly, %.2f" % [row[0], row[2].to_lower(), much])
	return out


# A room in which nobody moves by themselves.
func lab() -> Host.Fighter:
	arena.play("chutam")
	arena.set_physics_process(false)
	arena.set_process(false)
	for i in 3: await process_frame
	arena.host.set_process(false)
	for who in [arena.host.player] + arena.host.rivals: who.set_process(false)
	return arena.host.player


func leave_lab() -> void:
	arena.set_physics_process(true)
	arena.set_process(true)
	arena.clear()


func books() -> void:
	var who: Host.Fighter = await lab()
	var host := arena.host
	check(host.forms.wrong.is_empty(), "the books are whole: " + str(host.forms.wrong))
	var wc := ours("wing_chun")
	for id in ["wc_guard", "wc_chain_l", "wc_chain_r", "wc_pak_chop", "wc_tan_chop", "wc_elbow_in", "wc_elbow_across", "wc_stop_kick", "wc_inch", "chain_driven", "arm_slapped", "stopped", "blasted"]:
		check(wc.moves.has(id), "the 13 moves of the study: " + id)
	check(wc.blend_s.wc_inch <= 0.05, "the still beat of the one-inch is not blended away")
	if Host.Taught.mended(load(Host.FIGHTING + "motions.gd")):
		var found := baked_wrong(who)
		check(found.is_empty(), "baked as written: " + ", ".join(found))
	# The arm is longest when it lands.
	for row in [["wc_chain_l", "LeftHand"], ["wc_chain_r", "RightHand"], ["wc_stop_kick", ("Left" if wc.hits.wc_stop_kick.feel[2].begins_with("L") else "Right") + "Foot"]]:
		var out := []
		for t in [-0.05, 0.0, 0.1]:
			still(who, row[0], wc.contact[row[0]] + t)
			out.append(joint(who, row[1]).z)
		check(out[1] > out[0] and out[1] > out[2] - 0.02, "%s is out when it lands: %s" % [row[0], out])
	# Every blow touches, none goes deep, and none comes near a neck or a head.
	for form in host.forms.from:
		if host.forms.from[form] not in BOOKS: continue
		lands(form, "", false)
	# Both hands stay on what they hold.
	for clip in host.moves:
		if Host.Forms.tip(host.moves[clip], 0.0) == Vector3.ZERO: continue
		host.equip("bat" if clip.begins_with("bat") else "stick")
		var worst := held(who, clip)
		check(worst[0] < 0.03 and worst[1] > 0.9, "%s: the left fist is %.1f cm off, along %.2f" % [clip, worst[0] * 100.0, worst[1]])
	# To aim lower or higher takes no hand off the wood.
	for form in ["bat_swing_r", "bat_swing_l", "bat_heavy", "stick_knock", "stick_thrust"]:
		host.equip("bat" if form.begins_with("bat") else "stick")
		var off := []
		for whom in [null, host.rivals[0]]:
			host.fight.target = whom
			off.append(off_shaft(who, form, host.fight.book.contact[form], false)[0])
			if whom: check(absf(who.footwork.leaned) > 0.03, "%s is aimed at a smaller body" % form)
		print("%s shown: left fist %.1f cm off, aimed %.1f" % [form, off[0] * 100.0, off[1] * 100.0])
		check(off[1] < off[0] + 0.01, "%s aimed: the left fist goes from %.1f to %.1f cm off" % [form, off[0] * 100.0, off[1] * 100.0])
	leave_lab()


func lands(form: String, whom: String, theirs: bool) -> void:
	var got := meets(form, arena.host.fight.book.hits[form].spacing, theirs)
	var says := form + (" of " if theirs else " on " if whom else "") + whom
	check(got.neck > 0.05, "%s stays off neck and head: %.1f cm" % [says, got.neck * 100.0])
	# A sweep goes past the shin of the front leg.
	check(got.deep > -0.06 and got.deep < (0.26 if form == "stick_sweep" else 0.14), "%s touches: %.1f cm deep" % [says, got.deep * 100.0])


# The same on every body that can stand in a fight, from the smallest to the tallest and the roundest, and what the rivals do to the player. In four parts, for
# each takes most of a minute.
const BODIES := [["nam", "duc", "tu", "long", "khanh"], ["chu_tam", "chu_hung", "bql_guard", "varsity_jock"], ["haiau_rider", "vinuni_bro", "villa_prefect", "student", "adult_resident"]]
const THEIRS := {"haiau_rider": ["bat_swing_r", "bat_swing_l", "bat_heavy"], "varsity_jock": ["bat_swing_r", "bat_swing_l", "bat_heavy"], "vinuni_bro": ["bat_swing_r", "bat_swing_l", "bat_heavy"],
	"bql_guard": ["stick_thrust", "stick_knock", "stick_sweep"], "chu_tam": ["wc_chain_l", "wc_chain_r", "wc_elbow_in", "wc_elbow_across", "wc_stop_kick", "wc_inch"]}


func bodies(whom: Array, theirs := false) -> void:
	await lab()
	var host := arena.host
	for id: String in whom:
		for old in host.rivals: old.visible = false
		host.rivals.clear()
		host.enter(id, Vector3.ZERO, 0.0, 1)
		host.rivals[0].set_process(false)
		for i in 12: await process_frame
		for form in (THEIRS[id] if theirs else host.forms.from.keys().filter(func(f): return host.forms.from[f] in BOOKS)): lands(form, id, theirs)
	leave_lab()


# Whether a broken clip is noticed. The good one comes back.
func noticed(who: Host.Fighter, id: String, spoil: Callable) -> bool:
	var library := who.player.get_animation_library("fight")
	var good := library.get_animation(id)
	var bad: Animation = good.duplicate(true)
	spoil.call(bad)
	library.remove_animation(id)
	library.add_animation(id, bad)
	var found := baked_wrong(who)
	library.remove_animation(id)
	library.add_animation(id, good)
	return Array(found).any(func(line): return line.begins_with(id))


# Breaks a book, a blend, a frame rate and a palm. Each has to be seen.
func faults() -> void:
	var folder := "user://broken_forms"
	DirAccess.make_dir_recursive_absolute(folder)
	var breaks := {
		"a blow that lands after it is over": func(data): data.contact.wc_inch = 3.0,
		"a receive that nobody wrote": func(data): data.hits.wc_chain_l.receive = "nowhere",
		"a rule for no blow": func(data): data.rules[0].use = "nothing",
		"a pair that does not meet": func(data): data.contact.blasted = 0.4,
		"a clip that is missing": func(data): data.moves.erase("wc_pak_chop"),
		"no hits at all": func(data): data.erase("hits")}
	for what in breaks:
		for name in BOOKS:
			var data := ours(name)
			if name == "wing_chun": breaks[what].call(data)
			var file := FileAccess.open(folder.path_join(name + ".json"), FileAccess.WRITE)
			file.store_string(JSON.stringify(data))
			file.close()
		check(not Host.Forms.new(folder).wrong.is_empty(), "noticed: " + what)
	for name in BOOKS: DirAccess.remove_absolute(folder.path_join(name + ".json"))
	DirAccess.remove_absolute(folder)
	# Those were said on purpose.
	watch.said = watch.said.filter(func(line): return not "Forms: " in line)
	check(Host.Forms.new().wrong.is_empty(), "and the real ones are whole")
	var who: Host.Fighter = await lab()
	if Host.Taught.mended(load(Host.FIGHTING + "motions.gd")):
		var path := str(who.player.get_animation("fight/wc_tan_chop").track_get_path(0)).get_slice(":", 0)
		check(noticed(who, "wc_inch", func(clip): clip.remove_meta("blend_s")), "noticed: no blend")
		check(noticed(who, "wc_chain_l", func(clip):
			var arm: int = clip.find_track(NodePath(path + ":RightLowerArm"), Animation.TYPE_ROTATION_3D)
			for k in range(clip.track_get_key_count(arm) - 2, 0, -2): clip.track_remove_key(arm, k)), "noticed: 30 pictures a second")
		for row in [["wc_tan_chop", "Left"], ["wc_pak_chop", "Right"], ["wc_chain_r", "Right"]]:
			var ahead: Vector3 = Host.Forms.fist(who.figure.skeleton, row[1]).ahead
			check(noticed(who, row[0], func(clip):
				var wrist: int = clip.find_track(NodePath("%s:%sHand" % [path, row[1]]), Animation.TYPE_ROTATION_3D)
				for k in clip.track_get_key_count(wrist): clip.track_set_key_value(wrist, k, clip.track_get_key_value(wrist, k) * Quaternion(ahead, PI))), "noticed: a hand turned over in " + row[0])
	leave_lab()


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
		var how: Dictionary = Host.Forms.fist(rig, side)
		check(fold.dot(how.palm) > 0.5, "%s: and the host knows which side that is, %.2f" % [side, fold.dot(how.palm)])
		check(pose.call(side + "ThumbDistal", false).dot(how.palm) > 0.04, "%s: the thumb lies over the fingers, %.3f m" % [side, pose.call(side + "ThumbDistal", false).dot(how.palm)])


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
	arena.press("muay_thai")
	await tick(0.4, "grab", AHEAD)
	await tick(0.5, "heavy")
	check(forms().slice(-2) == ["clinch", "knee"] and arena.hud._style == "muay_thai", "clinch and knee: " + str(forms()))
	arena.press("language")
	check(arena.loc.language == "en" and arena.hud.style_text.text == "Muay Thai", "and back to English")
	arena.press("boxing")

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
	# Slow motion runs on the real clock, and frames without a window are short: count time, not frames.
	var since := Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < 4000 and not (slowest < 0.1 and Engine.time_scale == 1.0):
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
	check(arena.card.showing() == "won" and arena.card.title.text == "YARD CLEARED" and arena.card.kicker.text == arena.loc.t("arena.sapphire4"), "a card at the end: " + arena.card.title.text)
	check(arena.hud.prompt_box.get_child_count() == 2, "again, or the menu")
	arena.press("language")
	check(arena.loc.language == "vi" and arena.card.title.text == "QUÉT SẠCH SÂN" and arena.card.kicker.text == arena.loc.t("arena.sapphire4"), "the card in Vietnamese: " + arena.card.title.text)
	arena.press("language")
	arena.press("again")
	check(arena.state == "fight" and arena.card.showing() == "" and arena.host.standing().size() == 4 and arena.host != host, "Enter plays again")
	arena.press("skip")
	check(arena.state == "" and arena.host == null and arena.menu.visible and arena.menu.showing() == "practice", "Esc goes to the menu")


# The clock nearly stops where a blow lands. Whoever falls meanwhile falls on afterwards, and is not shot into the air.
func stops() -> void:
	var highest := 0.0
	var n := 0
	for first in [10, 14, 18, 22, 26]:
		arena.play("lagoon16")
		var host: Host = arena.host
		host.ai = false
		host.player.global_position = Vector3(0, 0, 6)
		for i in 8: await physics_frame
		for i in 4: host.rivals[i].drop(Vector3.RIGHT.rotated(Vector3.UP, i * 1.6) * 60.0)
		for t in 80:
			if t >= first and (t - first) % 20 == 0: host._stop = 0.07
			if t == first + 50: host._slow = 0.2
			await physics_frame
			for i in 4: highest = maxf(highest, host.rivals[i].body.ragdoll.bones.Hips.global_position.y)
		for i in 60:
			await process_frame
			if host._stop <= 0.0 and host._slow <= 0.0 and Engine.time_scale == 1.0: break
		check(not host._still and Engine.time_scale == 1.0 and host.tally.falls == 4, "the clock runs again and four fell")
		n += 4
	print("  %d fell through hit stops: hips %.2f m high at most" % [n, highest])
	check(highest < 1.15, "nobody is shot into the air by a hit stop, %.2f m" % highest)
	arena.clear()


# Whoever is flung at the edge comes to lie on this side of it, and stands up there. For a tick a fast body may be in it.
func edge() -> void:
	var sides := [Vector3.FORWARD, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT]
	var kerb := Vector3(Arena.KERB.x, 0, Arena.KERB.y)
	var deepest := -INF
	var lies := -INF
	var out := 0
	var n := 0
	var begins := -INF
	var leaps := 0.0
	var stands := -INF
	var longest := 0
	var stood := 0
	# The last is far beyond any blow of the game: some two metres a tick.
	for near in [0.5, 1.5]:
		for push in [300.0, 1600.0, 9000.0]:
			arena.play("lagoon16")
			var host: Host = arena.host
			host.ai = false
			host.player.global_position = Vector3.ZERO
			for i in 4: host.rivals[i].global_position = sides[i] * (kerb - Vector3.ONE * near)
			for i in 8: await physics_frame
			for i in 4: host.rivals[i].drop(sides[i] * push + Vector3.UP * push * 0.2)
			var far := [0.0, 0.0, 0.0, 0.0]
			for t in 70:
				await physics_frame
				for i in 4:
					far[i] = host.rivals[i].body.ragdoll.bones.Hips.global_position.dot(sides[i]) - kerb.dot(sides[i].abs())
					deepest = maxf(deepest, far[i])
			check(host.tally.falls == 4, "all four fall")
			# Right at the kerb every third loses the balance at the end of a rise and does it again, which is up to Atum's reacting/. Lying there for good is not.
			var rose := [-1, -1, -1, -1]
			var lay := [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
			for t in 600:
				await physics_frame
				for i in 4:
					var g: Host.Fighter = host.rivals[i]
					var hips: Vector3 = g.body.ragdoll.bones.Hips.global_position
					if g.body.state == g.body.RISES and lay[i].is_finite(): leaps = maxf(leaps, hips.distance_to(lay[i]))
					lay[i] = hips
					if g.body.state != g.body.RISES: continue
					if rose[i] < 0: rose[i] = t
					begins = maxf(begins, g.global_position.dot(sides[i]) - kerb.dot(sides[i].abs()))
				if host.rivals.all(func(g): return g.state == Host.Fighter.FIGHTS): break
			for i in 4:
				var g: Host.Fighter = host.rivals[i]
				check(rose[i] >= 0 and rose[i] < 350, "whoever was flung at the edge gets up: side %d, %.1f m, push %.0f, after %d ticks, hips %s" % [i, near, push, rose[i], g.body.ragdoll.bones.Hips.global_position])
				longest = maxi(longest, rose[i])
				if g.state != Host.Fighter.FIGHTS: continue
				stood += 1
				stands = maxf(stands, g.global_position.dot(sides[i]) - kerb.dot(sides[i].abs()))
			n += 4
			lies = maxf(lies, far.max())
			# The wall begins 0.4 m behind the kerb.
			out += far.filter(func(x): return x > 0.45).size()
	print("  flung at the edge %d times: hips lie %.2f m past the kerb at most, %d in or behind the wall. For a tick %.2f m" % [n, lies, out, deepest])
	print("  they begin to rise after %.1f s at the latest, %.2f m past the kerb at most. %d stand within 11 s, %.2f m past it at most" % [1.2 + longest / 60.0, begins, stood, stands])
	check(leaps < 0.3, "nobody is seen on their feet beside the place where they lie: %.2f m in a tick" % leaps)
	check(stood >= n / 2, "most stand soon, %d of %d" % [stood, n])
	check(stands < 0.4, "they stand on this side of the edge: %.2f m" % stands)
	check(out == 0, "nobody is flung into the edge or through it: %d of %d, %.2f m" % [out, n, lies])
	arena.clear()


# Somebody who can play a little: answers rings, walks up and strikes on the beat.
func play_out(id: String, longest := 240.0) -> Dictionary:
	var host: Host = arena.host
	var began := host.now()
	var next := 0.0
	var n := 0
	var worst := 0
	var all := []
	var theirs := {}
	var highest := [0.0, null]
	while arena.state == "fight" and host.now() - began < longest:
		var edge := ""
		var move := Vector2.ZERO
		var due: float = host.turns.due - host.now() if host.turns.active != null else INF
		if due < 0.25 and due > 0.05:
			edge = "dodge" if host.turns.active.actor.next_blow.get("red", false) else "counter"
		elif host.now() >= next:
			next = host.now() + 0.40
			n += 1
			# F would lay down what is held.
			edge = "finish" if host.fight.flow >= 8 else ["strike", "strike", "heavy", "strike", "strike" if host.player.prop else "grab", "heavy"][n % 6]
		if host.turns.active != null and host.turns.active.actor.next_blow.get("played", false): theirs[host.turns.active.actor.next_blow.clip] = true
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
		var took := Time.get_ticks_usec() - t
		all.append(took)
		worst = maxi(worst, took)
		for who in [host.player] + host.rivals:
			# Where whoever fell is, their body says. As they begin to rise they are put where the recording fits it, which may be past the edge, and come back from there.
			var fell: bool = who.state == Host.Fighter.DOWN and who.body
			var at: Vector3 = who.body.ragdoll.bones.Hips.global_position if fell else who.global_position
			if fell and at.y > highest[0]: highest = [at.y, host.history.filter(func(row): return row.on == who).back()]
			if not at.is_finite() or at.y < -0.5 or at.y > (2.0 if fell else 0.5) or absf(at.x) > 12.6 or absf(at.z) > 9.6:
				check(false, "%s left the ground at %s, %s" % [who.name, at, "fallen" if fell else "standing"])
				# The signal comes before the host resolves this physics tick.
				# Keep the failure, but show whether the body comes back inside.
				if fell and at.is_finite():
					for tick in 6:
						print("  edge +", tick, " hips ", who.body.ragdoll.bones.Hips.global_position,
							" root ", who.global_position, " last inside ", who._within,
							" state ", who.body.state, " influence ", who.body.ragdoll.simulator.influence, " held ", host.tally.held)
						await physics_frame
				return theirs
	if highest[1]: print("  hips fly %.2f m high at most, by %s, %.0f J" % [highest[0], highest[1].form, highest[1].energy])
	check(arena.state == "won", "%s was won: '%s', %d stand, wind %.0f" % [id, arena.state, host.standing().size(), host.player.wind])
	var used := {}
	for row in host.history: used[row.form] = used.get(row.form, 0) + 1
	print("  %s: %.0f s, %s, wind left %.0f, longest tick %.1f ms, %s" % [id, host.now() - began, host.tally, host.player.wind, worst / 1000.0, used])
	# One late tick says how busy the machine is, 1 in 100 says how heavy the fight is.
	all.sort()
	var usual: float = all[int(all.size() * 0.99) - 1] / 1000.0
	print("  %s: 99 of 100 ticks within %.1f ms, the middle %.1f" % [id, usual, all[all.size() / 2] / 1000.0])
	check(usual < 40.0, "%s: 99 of 100 ticks are short, %.1f ms" % [id, usual])
	return theirs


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


# A fight finds its people made. What is asked of them here must be just what play() asks of them, or the first picture of a fight stands still again.
func ready() -> void:
	arena.clear()
	arena.menu.open("practice")
	arena.every = 0.0
	for id: String in Arena.ROOMS:
		arena.menu.buttons[id].grab_focus()
		# Steps of it are counted, not their milliseconds: those say how busy the machine is.
		for i in 1200:
			await process_frame
			if arena.rules == Arena.ROOMS[id] and arena.soon and arena.soon.has_ready([arena._me()] + arena._roster()): break
		var rows := [arena._me()] + arena._roster()
		check(arena.soon and arena.soon.has_ready(rows), "%s: all %d wait behind its button" % [id, rows.size()])
		var those := arena.soon.get_children().filter(func(one): return one is Host.Fighter)
		check(those.all(func(one): return not one.is_visible_in_tree() and not one.can_process() and one.get_meta("key")), id + ": nobody of them is seen or moves")
		arena.play(id)
		check(arena.host.late == 0, "%s: %d were not ready when it began" % [id, arena.host.late])
		check(arena.host.player in those and arena.host.rivals.all(func(one): return one in those and one.is_visible_in_tree() and one.can_process()), id + ": those who waited are those who fight")
		check(arena.soon == null, id + ": and nobody waits for a next fight")
		arena.to_menu()
	# One set of clips for each of the two skeletons, and one program for all sparks.
	check(Host.Taught._libraries.size() == 2, "clips are baked for %d skeletons" % Host.Taught._libraries.size())
	# What was read beside the game about the shoes is what the drawn garment says.
	var wardrobe := Host.Wardrobe.new()
	for id: String in ["player", "student", "villa_prefect", "linh"]:
		var who := wardrobe.dress(id)
		if who.clothes == null: continue
		var told: Dictionary = who.clothes.mesh.get_meta("soles")
		var found: Dictionary = Host.Footwork.Feet._scan(who.clothes, Host.Wardrobe.Stock.rig(Host.Wardrobe.Stock.facts(who.face).sex))
		check(told.size() == 5 and found.size() == 5 and absf(told.low - found.low) < 1e-3 and absf(told.heel - found.heel) < 1e-3 and absf(told.tip - found.tip) < 1e-3, "%s: soles %s, and by the drawn shoe %s" % [id, [told.low, told.heel, told.tip], [found.low, found.heel, found.tip]])
		for side: String in ["Left", "Right"]: check(range(4).all(func(k): return told[side][k].size() == found[side][k].size()), id + ": as many points of the %s shoe" % side)
		who.free()
	arena.menu.close()
	for i in 5: await process_frame
	arena.every = 0.1
	check(arena.soon == null, "nobody waits once the menu is closed")


func played(id: String, style: String, hold := "") -> void:
	arena.style = style
	arena.held = hold
	check(arena.play(id), id + " opens")
	var host: Host = arena.host
	var how: Dictionary = Arena.ROOMS[id]
	var all: int = how.waves.reduce(func(sum, n): return sum + n, 0)
	check(arena.hud._style == style and host.style == style and (host.player.prop.kind if host.player.prop else "") == hold, "%s begins with %s and '%s'" % [id, style, hold])
	var later: Array = arena._roster(1)
	# By the clock, as in play: without a screen 900 pictures were over before the last of eleven had their turn.
	var asked := Time.get_ticks_msec()
	while not host.has_ready(later) and Time.get_ticks_msec() - asked < 20000: await process_frame
	if later: print("  %s: %d who come later were ready after %.1f s" % [id, later.size(), (Time.get_ticks_msec() - asked) / 1000.0])
	check(host.has_ready(later) and host.waiting() == all - how.waves[0], "%s: whoever comes later is made ready while the first wave fights, %d" % [id, host.waiting()])
	for g in host.rivals:
		check(host.bounds.has_point(Vector2(g.global_position.x, g.global_position.z)), "stands on the ground")
		check((g.prop.kind if g.prop else "") == how.get("prop", ""), "%s holds what the room gives them" % g.name)
	var lay := host.loose.size()
	host.player.full = 1000.0
	host.player.wind = 1000.0
	var theirs := await play_out(id)
	check(host.tally.surrenders == all and host.tally.deaths == 0 and host.rivals.size() == all, "%s: all %d surrender, nobody dies: %s" % [id, all, host.tally])
	check(host._ready_made.is_empty(), id + ": nobody is left behind the scenes")
	check(arena.card.showing() == "won" and arena.card.title.text == arena.loc.t("arena.won.title"), id + " ends with a card")
	check(host.rivals.all(func(g): return g.bears.reaction == "surrender_curb"), id + " through bears.gd")
	var mine := forms().filter(func(form): return form.begins_with(hold + "_" if hold else "wc_"))
	check(not mine.is_empty() if hold or style == "wing_chun" else mine.is_empty(), "%s: the blows of %s, %s" % [id, hold if hold else style, forms()])
	if how.has("prop"):
		# F picks one up when nobody is near enough to grab.
		var there: int = host.loose.size() + (1 if host.player.prop and host.player.prop.kind == how.prop and hold != how.prop else 0)
		check(host.rivals.all(func(g): return g.prop == null) and there >= lay + all, "%s: each %s falls out of the hand, %d are there" % [id, how.prop, there])
		check(theirs.keys().any(func(clip): return clip.begins_with(how.prop + "_")), "%s: they swing them, %s" % [id, theirs.keys()])
	arena.style = "boxing"
	arena.held = ""


# Whoever does nothing is sat down too, and lives.
func lost() -> void:
	arena.play("lagoon16")
	arena.hands = {"move": Vector2.ZERO, "held": {}}
	var host := arena.host
	while arena.state == "fight" and host.now() < 120.0: await physics_frame
	check(arena.state == "lost" and host.player.beaten and host.tally.deaths == 0, "the player gives up, alive: %s after %.0f s" % [arena.state, host.now()])
	check(arena.hud.prompt_box.get_child_count() == 2, "again, or the menu")
	for row in [["en", "TAPPED OUT"], ["vi", "HẾT HƠI RỒI"]]:
		if arena.loc.language != row[0]: arena.press("language")
		check(arena.card.showing() == "lost" and row[1] in arena.card.title.text and arena.card.title.text == arena.loc.t("arena.lost.title"), "lost, in %s: %s" % [row[0], arena.card.title.text])
		check(arena.card.note.visible and arena.card.note.text == arena.loc.t("arena.lost.subtitle") and arena.card.kicker.text == arena.loc.t("arena.lagoon16"), "and what to make of it: " + arena.card.note.text)
	arena.press("language")
	print("  idle on the lagoon: down after %.0f s" % host.now())
	check(ends.has(["lagoon16", false]), "ends are told: " + str(ends))
	for i in 240: await physics_frame
	arena.press("again")
	check(arena.state == "fight" and arena.host.player.wind == 100.0, "and may try again")
	arena.press("skip")


# --- styles and things

# The first rival `far` ahead, everybody else out of the way, and what was struck before forgotten.
func face_off(far: float) -> Host.Fighter:
	var host := arena.host
	await tick(1.3)
	host.player.global_position = Vector3(0, 0, 3.2)
	host.player.face(Vector3.FORWARD)
	for i in range(1, host.rivals.size()): put(host.rivals[i], Vector3(6.0, 0, i * 1.5 - 5.0))
	put(host.rivals[0], Vector3(0, 0, -far))
	return host.rivals[0]


func styles() -> void:
	arena.play("sapphire4")
	var host := arena.host
	host.ai = false
	arena.yaw = 0.0
	for g in host.rivals: g.wind = 1000.0
	for lang in ["en", "vi"]:
		if arena.loc.language != lang: arena.press("language")
		for row in [["wing_chun", "wc_chain_l", {"en": "Wing Chun", "vi": "Vịnh Xuân"}], ["muay_thai", "", {"en": "Muay Thai", "vi": "Muay Thái"}], ["boxing", "jab", {"en": "Boxing", "vi": "Boxing"}]]:
			await face_off(1.0)
			arena.press(row[0])
			check(host.style == row[0] and arena.hud._style == row[0] and arena.hud.style_text.text == row[2][lang], "%s at once, in %s: %s" % [row[0], lang, arena.hud.style_text.text])
			check(is_same(host.fight.book.rules, host.forms.rules[row[0]]) and host.player.guard == Host.GUARDS[row[0]], row[0] + " changes keys and guard")
			var n := host.history.size()
			await tick(0.45, "strike")
			check(host.history.size() == n + 1 and (row[1] == "" or forms().back() == row[1]), "%s strikes: %s" % [row[0], forms(n)])
	arena.press("language")
	check(arena.loc.language == "en", "English again")
	for id in ["muay_thai", "wing_chun", "boxing"]:
		arena.press("style")
		check(host.style == id and arena.hud._style == id, "Q goes on to " + id)
	# In the middle of a jab. It still lands, and the next blow is another's.
	await face_off(1.0)
	await tick(0.05, "strike")
	arena.press("wing_chun")
	await tick(0.3)
	check(forms().back() == "jab", "what was begun is finished: " + forms().back())
	await tick(0.4, "strike")
	check(forms().back() == "wc_chain_l", "and the next is Wing Chun: " + forms().back())

	# Three straight punches and R: five more on one spot, one stop of the clock and one push at the end.
	var foe: Host.Fighter = await face_off(0.95)
	var n := host.history.size()
	for i in 3: await tick(0.26, "strike")
	var falls: int = host.tally.falls
	var stops := 0
	var stopped := host._stop > 0.0
	var places := []
	arena.press("heavy")
	var until := host.now() + 2.2
	while host.now() < until:
		await process_frame     # hardly a physics tick falls into a stopped clock
		if host._stop > 0.0 and not stopped: stops += 1
		stopped = host._stop > 0.0
		while places.size() < host.history.size() - n: places.append(foe.global_position)
	check(forms(n).slice(-5) == ["wc_chain_r", "wc_chain_l", "wc_chain_r", "wc_chain_l", "wc_chain_5"], "the chain: " + str(forms(n)))
	if places.size() >= 5:
		var spread := 0.0
		for at in places.slice(-5, -1): spread = maxf(spread, at.distance_to(places[-5]))
		check(spread < 0.04, "nobody is pushed before the fifth: %.1f cm" % (spread * 100.0))
		var sent := foe.global_position.distance_to(places[-1])
		check(sent > 0.7 and sent < 1.7, "and then they are, %.2f m" % sent)
	check(stops == 1, "one stop of the clock for all five, not %d" % stops)
	check(foe.state == Host.Fighter.FIGHTS and host.tally.falls == falls, "they keep their feet")
	var hits: Dictionary = host.fight.book.hits
	check(hits.wc_chain_l.feel[1] < 1.45 and hits.wc_chain_r.feel[1] < 1.45 and hits.wc_chain_5.feel[1] >= 1.45, "only the fifth ripples")
	check(hits.keys().all(func(id): return host.forms.from[id] != "wing_chun" or hits[id].feel[1] <= hits.wc_inch.feel[1]), "nothing of Wing Chun is heavier than the one-inch")

	# The one-inch: there at once, still, and then out of nowhere.
	foe = await face_off(1.0)
	host.fight.combo.flow = 8
	host.fight.combo.last = host.now()
	arena.press("finish")
	var still_at := []
	until = host.now() + 2.6
	while host.now() < until:
		await physics_frame
		var t: float = host.player.player.current_animation_position if host.player.player.current_animation == "fight/wc_inch" else -1.0
		if t > 0.05 and t < 0.115: still_at.append(host.player.global_position)
	check(forms().back() == "wc_inch" and foe.beaten, "a full bar ends in the one-inch: " + forms().back())
	check(still_at.size() >= 2 and still_at.all(func(at): return at.distance_to(still_at[0]) < 0.012), "with a still beat first: " + str(still_at))
	check(host.tally.deaths == 0, "and nobody dies of it")
	arena.press("boxing")
	arena.press("skip")


func props() -> void:
	arena.play("chutam")
	var host := arena.host
	host.ai = false
	var foe := host.rivals[0]
	foe.wind = 1000.0
	foe.global_position = Vector3(-6, 0, -2)
	await tick(1.0)
	check(host.loose.map(func(body): return body.get_meta("prop")) == ["bat", "stick"], "a bat and a broom lie in the lane")
	for row in [["bat", 2, ["bat_swing_r", "bat_swing_l"], "Gậy Bóng Chày"], ["stick", 3, ["stick_thrust", "stick_knock"], "Cán Chổi"]]:
		var there: RigidBody3D = host.loose.filter(func(body): return body.get_meta("prop") == row[0])[0]
		check(there.global_position.y > 0.0 and there.global_position.y < 0.3, "it lies on the ground: %s" % there.global_position)
		host.player.global_position = there.global_position * Vector3(1, 0, 1) + Vector3(0, 0, -0.7)
		await tick(0.1)
		check(host.within_reach() == there and row[3] in str(arena.hud._prompts), "its name and its key: " + str(arena.hud._prompts))
		await tick(0.8, "grab")
		check(host.player.prop != null and host.player.prop.kind == row[0] and host.loose.size() == 1, "F picks up the " + row[0])
		check(arena.hud._slot == row[1] and is_same(host.fight.book.rules, host.forms.rules[row[0]]), "HUD and keys know it")
		host.player.global_position = Vector3(0, 0, 3.2)
		host.player.face(Vector3.FORWARD)
		await tick(1.0)
		put(foe, Vector3(0, 0, -1.5))
		var n := host.history.size()
		await tick(0.46, "strike")
		await tick(0.46, "strike")
		check(forms(n) == row[2], "%s blows: %s" % [row[0], forms(n)])
		await tick(0.9, "heavy")
		check(host.history.size() == n + 3 and forms().back().begins_with(row[0] + "_"), "and a heavy one: " + str(forms(n)))
		await tick(6.0)
		await tick(0.4, "grab")
		check(host.player.prop == null and host.loose.size() == 2 and arena.hud._slot == 1, "F lays it down again")
	# The practice key, round and back.
	for kind in ["bat", "stick", ""]:
		arena.press("hold")
		check((host.player.prop.kind if host.player.prop else "") == kind, "4 goes on to '%s'" % kind)
	# Out of wind with a bat in the hand: it falls, and nobody is hurt.
	host.equip("bat")
	foe.rounds = 1
	foe.wind = 1.0
	host.player.global_position = Vector3(0, 0, 3.2)
	host.player.face(Vector3.FORWARD)
	put(foe, Vector3(0, 0, -1.4))
	await tick(1.0, "strike")
	check(foe.beaten and foe.bears.reaction == "surrender_curb" and host.tally.deaths == 0, "a bat ends in surrender: " + str(host.tally))
	arena.press("skip")


# A brick is picked up, thrown, felt and picked up again. After Physics it hits harder, and only by that much.
func brick() -> void:
	arena.play("chutam")
	var host := arena.host
	host.ai = false
	var foe := host.rivals[0]
	arena._lay("brick", Vector3(0, 0.2, 2.0))
	var energies := []
	for lesson in [1.0, 1.3]:
		host.impact = lesson
		for far in [2.0, 5.0]:
			foe.wind = 1000.0
			foe.rounds = 3
			var body: RigidBody3D = host.loose.filter(func(b): return b.get_meta("prop") == "brick")[0]
			put(foe, Vector3(0, 0, -9.0))
			host.player.global_position = body.global_position * Vector3(1, 0, 1) + Vector3(0, 0, 0.6)
			await tick(0.3)
			check(host.within_reach() == body, "the brick is in reach: %s" % body.global_position)
			await tick(1.0, "grab")
			check(host.player.prop and host.player.prop.kind == "brick" and arena.hud._slot == 4, "F picks up the brick")
			host.player.global_position = Vector3(0, 0, 3.0)
			put(foe, Vector3(0.4, 0, -far))
			host.player.look_at_point(foe.global_position)
			await tick(0.4)
			var n := host.history.size()
			var wind := foe.wind
			await tick(0.2, "strike")
			# How fast it is just before it lands says what it should bring.
			var speed := 0.0
			for i in 80:
				if host.flying: speed = host.flying[0].body.linear_velocity.length()
				await tick(1.0 / 60)
			check(forms(n) == ["brick"] and host.player.prop == null and arena.hud._slot == 1, "it is thrown and lands once from %.0f m: %s" % [far, forms(n)])
			if host.history.size() == n: continue
			var row: Dictionary = host.history[n]
			energies.append([row.energy, 0.5 * 1.6 * speed * speed * lesson])
			check(is_equal_approx(wind - foe.wind, row.energy), "and is felt")
			check(host.tally.deaths == 0 and not foe.beaten, "nobody dies of it")
			await tick(3.0)
			var lies: Array = host.loose.filter(func(b): return b.get_meta("prop") == "brick")
			check(lies.size() == 1 and lies[0].global_position.y < 0.3 and host.flying.is_empty(), "it lies on the ground again: %s" % [lies.map(func(b): return b.global_position)])
	print("a brick brings, and should bring, %s J" % [energies])
	check(energies.size() == 4 and energies.all(func(e): return absf(e[0] / e[1] - 1.0) < 0.05), "half its mass by the square of its speed, and three tenths more after Physics: %s" % [energies])
	check(energies.all(func(e): return e[0] > 55.0 and e[0] < 130.0), "about what a heavy bat brings")
	# From one end of the ring to the other at somebody who stands still. It used to come down before their feet.
	host.impact = 1.0
	foe.wind = 1000.0
	for i in 1200: if foe.state != Host.Fighter.FIGHTS: await physics_frame
	host.equip("brick")
	host.player.global_position = Vector3(0, 0, 7.0)
	put(foe, Vector3(0, 0, -12.0))
	host.player.look_at_point(foe.global_position)
	await tick(0.4)
	var across := host.history.size()
	await tick(2.5, "strike")
	check(forms(across) == ["brick"] and host.history[across].energy < 110.0 and not foe.beaten, "it reaches the other end of the ring: %s" % [forms(across)])
	for i in 1200: if foe.state != Host.Fighter.FIGHTS: await physics_frame
	host.impact = 1.3
	# At somebody who is getting up right before the player it goes down steeply, and no harder than any other. It used to be three times as hard and ended the fight.
	foe.wind = 1000.0
	foe.drop(Vector3.ZERO)
	while foe.body.state != foe.body.RISES: await physics_frame
	host.equip("brick")
	host.player.global_position = foe.global_position * Vector3(1, 0, 1) + Vector3(0, 0, 0.9)
	host.player.look_at_point(foe.global_position)
	var thrown := host.history.size()
	await tick(1.5, "strike")
	check(forms(thrown) == ["brick"] and host.history[thrown].energy < 130.0 and not foe.beaten, "no harder at somebody who is getting up: %s J" % [host.history.slice(thrown).map(func(row): return row.energy)])
	await tick(4.0)
	# Nobody before the player: it hits the ground and nobody.
	host.equip("brick")
	host.player.global_position = Vector3(0, 0, 3.0)
	put(foe, Vector3(0, 0, 5.0))
	host.player.face(Vector3.FORWARD)
	var before := host.history.size()
	await tick(3.0, "grab")
	check(host.history.size() == before and host.player.prop == null and host.flying.is_empty(), "past everybody")
	arena.press("skip")


# --- blows on the real bodies

# Holds somebody still in a clip, as the game would show it: with place/footwork.gd, which has the feet on the ground, bends no wrist too far and aims, and with
# the thing in the hand. A player that is paused forgets which clip it shows, so its time stands still instead. `written` is the clip as it is in the book.
func still(who: Host.Fighter, clip: String, t: float, written := false) -> void:
	who.figure.rotation.y = 0.0
	who.player.play("fight/" + clip, 0.0)
	who.player.speed_scale = 0.0
	who.footwork.feet.reset()
	who.footwork.leaned = 0.0
	for i in 1 if written else 3:
		who.figure.skeleton.reset_bone_poses()
		who.player.seek(t, true)
		if not written: who.footwork.apply(0.1)
	who.figure.skeleton.force_update_all_bone_transforms()
	var tip := Host.Forms.tip(arena.host.moves[clip], t)
	if tip != Vector3.ZERO: who._aim = tip
	who._carry()


func joint(who: Host.Fighter, bone: String) -> Vector3:
	var rig := who.figure.skeleton
	return who.global_transform.affine_inverse() * rig.global_transform * rig.get_bone_global_pose(rig.find_bone(bone)).origin


# Where the palm looks and which way the line from the little finger to the first runs, of the hand as it is posed.
func hand(who: Host.Fighter, side: String) -> Dictionary:
	var rig := who.figure.skeleton
	var how: Dictionary = Host.Forms.fist(rig, side)
	var turned := (who.global_transform.affine_inverse() * rig.global_transform * rig.get_bone_global_pose(rig.find_bone(side + "Hand"))).basis.orthonormalized()
	return {"palm": (turned * how.palm).normalized(), "up": (turned * how.along).normalized(), "ahead": (turned * how.ahead).normalized()}


# How far the left fist is off what the right one holds, in metres, and by how much its knuckles are across it instead of along it.
# Of the clip as written: what is shown is a little off, for there place/wrists.gd lays the shaft aslant in the hand rather than bend a wrist too far.
func off_shaft(who: Host.Fighter, clip: String, t: float, written := true) -> Array:
	still(who, clip, t, written)
	var rig := who.figure.skeleton
	var how: Dictionary = Host.Forms.fist(rig, "Left")
	var at: Vector3 = who.prop.global_transform.affine_inverse() * rig.global_transform * rig.get_bone_global_pose(rig.find_bone("LeftHand")) * how.middle
	var line: Vector3 = hand(who, "Left").up
	return [Vector2(at.x, at.z).length(), absf(line.dot(who.global_basis.inverse() * who.prop.global_basis.y)), at.y]


# The worst of a whole clip: off, along, nearest and furthest from the right fist, and how fast the left wrist ever is.
func held(who: Host.Fighter, clip: String) -> Array:
	var worst := [0.0, 1.0, INF, -INF, 0.0]
	var last := Vector3.INF
	for i in int(arena.host.moves[clip][0] * 60.0) + 1:
		var off := off_shaft(who, clip, i / 60.0)
		var at := joint(who, "LeftHand")
		worst = [maxf(worst[0], off[0]), minf(worst[1], off[1]), minf(worst[2], off[2]), maxf(worst[3], off[2]), maxf(worst[4], at.distance_to(last) * 60.0 if last.is_finite() else 0.0)]
		last = at
	return worst


# What a mesh is made of, read once: the points of one surface with the bones that move them, and by which bone each is moved most.
static var _points := {}


static func points(mesh: Mesh, surface: int) -> Dictionary:
	var key := [mesh, surface]
	if _points.has(key): return _points[key]
	var raw := mesh.surface_get_arrays(surface)
	var at: PackedVector3Array = raw[Mesh.ARRAY_VERTEX]
	var bind: PackedInt32Array = raw[Mesh.ARRAY_BONES]
	var weight: PackedFloat32Array = raw[Mesh.ARRAY_WEIGHTS]
	@warning_ignore("integer_division")
	var each := bind.size() / at.size()
	var by := {}
	for v in at.size():
		var best := v * each
		for k in range(v * each, v * each + each): if weight[k] > weight[best]: best = k
		by.get_or_add(bind[best], []).append(v)
	_points[key] = {"at": at, "bind": bind, "weight": weight, "each": each, "by": by}
	return _points[key]


# Vertices of the body in the room of the fighter, by the bone that has most of them. Skinned here, for without a screen nothing else does it. Hair is left out:
# what hangs loose over a shoulder or a chest is neither head nor body, though it is bound to the head, and short hair lies on the skull.
func skinned(who: Host.Fighter, bones: Callable) -> PackedVector3Array:
	var out := PackedVector3Array()
	var rig := who.figure.skeleton
	var to := who.global_transform.affine_inverse() * rig.global_transform
	var hair := who.figure.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.has_meta("hair")).map(func(m): return m.mesh)
	for mesh: MeshInstance3D in who.figure.find_children("*", "MeshInstance3D", true, false):
		if not mesh.skin or mesh.mesh in hair: continue
		var poses: Array[Transform3D] = []
		var wanted := PackedByteArray()
		for i in mesh.skin.get_bind_count():
			var bone := mesh.skin.get_bind_bone(i)
			if bone < 0: bone = rig.find_bone(mesh.skin.get_bind_name(i))
			poses.append(to * rig.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(i))
			wanted.append(int(bones.call(rig.get_bone_name(bone))))
		for s in mesh.mesh.get_surface_count():
			var of := points(mesh.mesh, s)
			var each: int = of.each
			for bone: int in of.by:
				if not wanted[bone]: continue
				for v: int in of.by[bone]:
					var sum := Vector3.ZERO
					for k in range(v * each, v * each + each): if of.weight[k] > 0.0: sum += poses[of.bind[k]] * of.at[v] * of.weight[k]
					out.append(sum)
	return out


func strikes(who: Host.Fighter, form: String) -> PackedVector3Array:
	if who.prop:
		var out := PackedVector3Array()
		var to := who.global_transform.affine_inverse()
		var how: Dictionary = Host.Prop.KINDS[who.prop.kind]
		for i in 9: out.append(to * who.prop.global_transform * Vector3(0, lerpf(-how.grip if form == "bat_check" else how.hits * 0.75, how.tip, i / 8.0), 0))
		return out
	var limb: String = arena.host.fight.book.hits[form].feel[2]
	var side := "Left" if limb.begins_with("L") else "Right"
	return skinned(who, func(bone): return bone.begins_with(side) and (("Foot" in bone or "Toes" in bone) if limb.ends_with("Foot") else ("LowerArm" in bone) if limb.ends_with("Forearm") else not ("Arm" in bone or "Shoulder" in bone or "Leg" in bone or "Foot" in bone or "Toes" in bone)))


# The least distance between two clouds of points. Thousands against thousands would take a third of a second: one room of two centimetres after the other says where
# it can be, and only what lies there is looked at one by one.
static func least(some: PackedVector3Array, others: PackedVector3Array) -> float:
	const CELL := 0.02
	const WIDE := CELL * 1.7321
	var rooms := [{}, {}]
	for i in 2: for v in (others if i else some): rooms[i].get_or_add(Vector3i((v / CELL).floor()), PackedVector3Array()).append(v)
	var pairs := []
	var best := INF
	for a: Vector3i in rooms[0]:
		for b: Vector3i in rooms[1]:
			var far := Vector3(a - b).length() * CELL
			if far > best + WIDE: continue
			best = minf(best, far + WIDE)
			pairs.append([far, a, b])
	var out := INF
	pairs.sort_custom(func(x, y): return x[0] < y[0])
	for pair in pairs:
		if pair[0] - WIDE > out: break
		for v in rooms[0][pair[1]]: for w in rooms[1][pair[2]]: out = minf(out, v.distance_to(w))
	return out


# How deep a blow is in the other at the instant it lands, and where: {deep, at, reach, neck}. `apart` in metres between the two. The first rival takes the
# player's, or with `theirs` the player that rival's.
func meets(form: String, apart: float, theirs := false) -> Dictionary:
	var host := arena.host
	var hit: Dictionary = host.fight.book.hits[form]
	var one := host.rivals[0] if theirs else host.player
	var two := host.player if theirs else host.rivals[0]
	host.fight.target = host.rivals[0]
	if host.forms.from[form] == "props_nonlethal":
		var kind: String = "bat" if form.begins_with("bat") else "stick"
		if not one.prop or one.prop.kind != kind: one.hold(Host.Prop.make(kind))
	elif one.prop: one.hold(null)
	one.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0))
	two.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, apart))
	still(one, form, host.fight.book.contact[form])
	var timed: bool = host.fight.book.contact.has(hit.receive)
	still(two, hit.receive if timed else "fists", host.fight.book.contact[hit.receive] if timed else 0.0)
	var fist := strikes(one, form)
	var body := skinned(two, func(bone): return not ("LowerArm" in bone or "Hand" in bone or "Proximal" in bone or "Distal" in bone or "Intermediate" in bone or "Metacarpal" in bone))
	var cells := {}
	for v in body:
		var at := two.global_transform * v
		var key := Vector2i(floori(at.x / 0.03), floori(at.y / 0.03))
		cells[key] = minf(cells.get(key, INF), at.z)
	# The neck and the head are nobody's target.
	var out := {"deep": -INF, "at": Vector3.ZERO, "reach": -INF, "neck": INF}
	var throat := PackedVector3Array()
	for v in skinned(two, func(bone): return bone in ["Neck", "Head"]): throat.append(two.global_transform * v)
	out.neck = least(throat, fist)
	for v in fist:
		out.reach = maxf(out.reach, v.z)
		var key := Vector2i(floori(v.x / 0.03), floori(v.y / 0.03))
		for dx in [-1, 0, 1]: for dy in [-1, 0, 1]:
			var front: float = cells.get(key + Vector2i(dx, dy), INF)
			if v.z - front > out.deep: out.merge({"deep": v.z - front, "at": v}, true)
	return out


func measure() -> void:
	await lab()
	var host := arena.host
	for clip in host.moves:
		if Host.Forms.tip(host.moves[clip], 0.0) == Vector3.ZERO: continue
		if not host.player.prop or not clip.begins_with(host.player.prop.kind): host.equip("bat" if clip.begins_with("bat") else "stick")
		var worst := held(host.player, clip)
		print("%-16s left fist off the shaft %.1f cm, along it %.2f, held at %.2f to %.2f m, fastest %.0f m/s" % [clip, worst[0] * 100.0, worst[1], worst[2], worst[3], worst[4]])
	print("%-16s %7s %7s %7s %7s %7s   %s" % ["blow", "spacing", "deep cm", "touches", "reach", "neck cm", "where, metres of the one who strikes"])
	for form in host.forms.from:
		if host.forms.from[form] in ["boxing", "muay_thai"] and form not in ["jab", "cross", "hook", "elbow"]: continue
		var apart: float = host.fight.book.hits[form].spacing
		var got := meets(form, apart)
		print("%-16s %7.2f %7.1f %7.2f %7.2f %7.1f   %s" % [form, apart, got.deep * 100.0, apart + got.deep - 0.02, got.reach, got.neck * 100.0, got.at])


# --- pictures

func shoot(file: String) -> void:
	for i in 3: await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(file)


# A blow and what it does to the other, picture by picture: from the side above, from before him below. The light is that of the court.
func strip(folder: String, form: String, times: Array, name := "") -> void:
	var host := arena.host
	var hit: Dictionary = host.fight.book.hits[form]
	var one := host.player
	var two := host.rivals[0]
	host.fight.target = two
	var kind: String = "" if host.forms.from[form] != "props_nonlethal" else "bat" if form.begins_with("bat") else "stick"
	if (one.prop.kind if one.prop else "") != kind: host.equip(kind)
	one.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, -hit.spacing * 0.5))
	two.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, hit.spacing * 0.5))
	var contact: float = host.fight.book.contact[form]
	var timed: bool = host.fight.book.contact.has(hit.receive)
	const SIZE := Vector2i(400, 480)
	var sheet := Image.create(SIZE.x * times.size(), SIZE.y * 2, false, Image.FORMAT_RGB8)
	arena.camera.fov = 30.0
	for i in times.size():
		var t: float = times[i]
		for row in 2:
			still(one, form, minf(t, host.moves[form][0]))
			var answer: float = t if timed else t - contact
			if answer >= 0.0: still(two, hit.receive, minf(answer, host.moves[hit.receive][0]))
			else: still(two, "fists", 0.0)
			arena.camera.position = Vector3(-4.2, 1.35, 0.25) if row == 0 else Vector3(2.7, 1.6, 1.7)
			arena.camera.look_at(Vector3(0, 0.98, 0.0) if row == 0 else Vector3(0, 1.12, -0.1))
			for k in 2: await process_frame
			RenderingServer.force_draw(false)
			var seen := root.get_texture().get_image()
			seen.convert(Image.FORMAT_RGB8)
			var high := seen.get_height()
			@warning_ignore("integer_division")
			var wide := high * SIZE.x / SIZE.y
			@warning_ignore("integer_division")
			var part := seen.get_region(Rect2i((seen.get_width() - wide) / 2, 0, wide, high))
			part.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(part, Rect2i(Vector2i.ZERO, SIZE), Vector2i(SIZE.x * i, SIZE.y * row))
	sheet.save_png(folder.path_join((name if name else form) + ".png"))


# Hands from near by, at the instant that shows them: from the side, from the other and from ahead. Each row is a name, a clip, seconds and a side.
const BARE := [["guard_boxing", "fists", 0.0, "Left"], ["jab", "jab", 0.16, "Left"], ["chain_left", "wc_chain_l", 0.13, "Left"], ["chain_right", "wc_chain_r", 0.13, "Right"],
	["pak", "wc_pak_chop", 0.165, "Left"], ["chop", "wc_pak_chop", 0.19, "Right"], ["tan", "wc_tan_chop", 0.19, "Left"], ["guard_wing_chun", "wc_guard", 0.0, "Left"], ["inch", "wc_inch", 0.28, "Right"]]
const HELD := [["bat_guard", "bat_guard", 0.0, "Right"], ["bat_swing", "bat_swing_r", 0.22, "Right"], ["bat_through", "bat_swing_r", 0.42, "Left"], ["bat_check", "bat_check", 0.17, "Left"],
	["stick_guard", "stick_guard", 0.0, "Left"], ["stick_guard_right", "stick_guard", 0.0, "Right"], ["stick_thrust", "stick_thrust", 0.2, "Left"], ["stick_sweep", "stick_sweep", 0.36, "Left"]]


func hands_close(folder: String, name: String, rows: Array) -> void:
	var host := arena.host
	var one := host.player
	host.rivals[0].visible = false
	one.global_transform = Transform3D.IDENTITY
	const SIZE := Vector2i(380, 340)
	var sheet := Image.create(SIZE.x * rows.size(), SIZE.y * 3, false, Image.FORMAT_RGB8)
	arena.camera.fov = 26.0
	for i in rows.size():
		if Host.Forms.tip(host.moves[rows[i][1]], 0.0) != Vector3.ZERO: host.equip("bat" if rows[i][1].begins_with("bat") else "stick")
		else: host.equip("")
		for v in 3:
			still(one, rows[i][1], rows[i][2])
			var at := joint(one, rows[i][3] + "MiddleProximal")
			arena.camera.position = at + [Vector3(-0.95, 0.1, 0.12), Vector3(0.95, 0.1, 0.12), Vector3(0.12, 0.16, 0.95)][v]
			arena.camera.look_at(at)
			for k in 2: await process_frame
			RenderingServer.force_draw(false)
			var seen := root.get_texture().get_image()
			seen.convert(Image.FORMAT_RGB8)
			@warning_ignore("integer_division")
			var wide := seen.get_height() * SIZE.x / SIZE.y
			@warning_ignore("integer_division")
			var part := seen.get_region(Rect2i((seen.get_width() - wide) / 2, 0, wide, seen.get_height()))
			part.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(part, Rect2i(Vector2i.ZERO, SIZE), Vector2i(SIZE.x * i, SIZE.y * v))
	sheet.save_png(folder.path_join(name + ".png"))
	host.rivals[0].visible = true


# A brick on its way, as it is played: eight pictures from the hand to the ground.
func throws(folder: String) -> void:
	var host := arena.host
	host.ai = false
	host.equip("brick")
	# Those who are hidden would be hit all the same.
	for i in range(1, host.rivals.size()): host.rivals[i].global_position = Vector3(6.0 + i, 0, -7)
	host.player.global_position = Vector3(0, 0, -1.6)
	host.rivals[0].global_position = Vector3(0, 0, 1.8)
	host.player.look_at_point(host.rivals[0].global_position)
	for who in [host.player, host.rivals[0]]: who.set_process(true)
	arena.camera.fov = 40.0
	arena.camera.position = Vector3(-4.6, 1.5, 0.0)
	arena.camera.look_at(Vector3(0, 1.0, 0.1))
	var sheet := Image.create(1920, 720, false, Image.FORMAT_RGB8)
	for i in 8:
		for k in 5:
			host.step(1.0 / 60, {"strike": true} if i == 0 and k == 0 else {}, {})
			await physics_frame
		await process_frame
		RenderingServer.force_draw(false)
		var seen := root.get_texture().get_image()
		seen.convert(Image.FORMAT_RGB8)
		seen.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(seen, Rect2i(80, 0, 480, 360), Vector2i(480 * (i % 4), 360 * (i / 4)))
	sheet.save_png(folder.path_join("throw.png"))


func strips(folder: String, only: PackedStringArray) -> void:
	arena.play("sapphire4")
	arena.set_physics_process(false)
	arena.set_process(false)
	arena.hud.visible = false
	arena._strip.visible = false
	var host := arena.host
	host.set_process(false)
	for i in range(1, host.rivals.size()): host.rivals[i].visible = false
	for who in [host.player, host.rivals[0]]: who.set_process(false)
	if only.is_empty() or "hands" in only:
		await hands_close(folder, "hands_close", BARE)
		await hands_close(folder, "hands_held", HELD)
	if "throw" in only: await throws(folder)
	for form in host.forms.from:
		if host.forms.from[form] in ["boxing", "muay_thai"] and form not in only: continue
		if not only.is_empty() and form not in only: continue
		var c: float = host.fight.book.contact[form]
		await strip(folder, form, [0.0, c * 0.45, c * 0.8, c, c + 0.06, host.fight.book.hits[form].next, host.moves[form][0] * 0.95])


func look(folder: String) -> void:
	arena = Arena.new()
	root.add_child(arena)
	arena.setup()
	var args := OS.get_cmdline_user_args()
	if args.has("--strips"):
		await strips(folder, args[args.find("--only") + 1].split(",") if args.has("--only") else PackedStringArray())
		quit()
		return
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
		if id == "vincom6":
			# A rider in the middle of a swing, from beside them.
			var by: Host.Fighter
			for i in 1800:
				await physics_frame
				var one = arena.host.turns.active.actor if arena.host.turns.active != null else null
				if one and one.next_blow.get("played", false) and one.player.current_animation.begins_with("fight/bat_"):
					if one.player.current_animation_position >= arena.host.fight.book.contact[one.next_blow.clip] - 0.02:
						by = one
						break
			if by:
				arena.set_process(false)
				arena.set_physics_process(false)
				await shoot(folder.path_join("rider_swing_seen.png"))
				var between := by.global_position.lerp(arena.host.player.global_position, 0.5) + Vector3.UP * 1.1
				arena.camera.position = between + by.global_basis.x * 2.4 + Vector3.UP * 0.35
				arena.camera.look_at(between)
				arena.hud.visible = false
				await shoot(folder.path_join("rider_swing.png"))
				arena.hud.visible = true
				arena.set_process(true)
				arena.set_physics_process(true)
			else: print("no rider swung in 30 s")
		if id == "lagoon16":
			for won in [true, false]:
				if not won: arena.play(id)
				if won: arena._won()
				else: arena._lost()
				for lang in ["en", "vi"]:
					if arena.loc.language != lang: arena.press("language")
					for i in 30: await process_frame
					await shoot(folder.path_join("card_%s_%s.png" % ["won" if won else "lost", lang]))
				arena.press("language")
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
