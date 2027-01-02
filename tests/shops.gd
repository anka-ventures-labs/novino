extends SceneTree
# Whoever reads a sign looks into that shop: for every front of the town the trade on the board is the trade behind the pane, near and from afar,
# with full rooms by default and the three shelf substitutes on --cheap. The shaders draw both by one number, which this works out as the graphics card does, in 32 bits.
# And what stands on the paving goes with the name above it: nobody drinks coffee before a pharmacy. `-- --old` looks at what the dressing of the town set there.

const Shopfronts := preload("res://place/shopfronts.gd")
const Watch := preload("res://tests/test_sandbox_host.gd").Watch
const SHELVES := {"restaurant": "cafe", "salon": "pharmacy", "clinic": "pharmacy"}
const FOOD := ["cafe", "restaurant", "bakery"]
const SEATS := ["table", "chair", "stool", "coffee_table", "low_table"]
const EATING := SEATS + ["sunshade", "cart", "easel"]
## Clips of those who sit.
const SITS := ["sit", "sit_eat", "low", "low_eat", "low_talk"]


func _initialize() -> void:
	run.call_deferred()


static func short(v: float) -> float:
	return PackedFloat32Array([v])[0]


static func part(v: float) -> float:
	return short(v - floorf(v))


## The row of the picture of signs that a shop wears: anka_row() in front.gdshaderinc.
static func row_of(seed_: float, rows: int) -> int:
	return int(short(short(part(short(seed_ * 3.0)) * rows) * short(0.9999)))


## What finish.gd asks of the engine's walls is in every program of them once the engine has read its goods, with room for its rooms and our guests: words that come too late change nothing, and
## nobody says so. And the light of the front across reaches them (shade.gd).
static func programs(fronts) -> Array:
	var wrong := []
	if fronts._flat.shader != fronts._shell.shader or not fronts._flat.get_shader_parameter("anka_front_flat") or fronts._shell.get_shader_parameter("anka_front_flat"):
		wrong.append("Near reflections and far walls must use opposite sides of the same program")
	for mat: ShaderMaterial in fronts.materials():
		var of: String = ["_solid", "_panes", "_blind", "_shell", "_flat"].filter(func(name): return fronts.get(name) == mat)[0]
		for word in ["SHOPS", "WEATHERED_PAINT", "DULL_GLASS", "PANE_OCCLUSION", "LIVING_GUESTS", "CALM_STRIPS"]: if not "#define ANKA_%s\n" % word in mat.shader.code: wrong.append("%s is without %s" % [of, word])
		if mat.get_shader_parameter("anka_canyon_shade") == null: wrong.append("%s is without the light of the front across" % of)
		for name in (["anka_front_goods"] if fronts.plain else ["anka_front_rooms", "anka_front_guests"]):
			if not mat.shader.get_shader_uniform_list().any(func(one): return one.name == name) or mat.get_shader_parameter(name) == null: wrong.append("%s is without %s" % [of, name])
	return wrong


func run() -> void:
	# Run both with and without --cheap. A missing shader fragment in shade,
	# turf, furniture, mirrors or walls otherwise only warns and falls back.
	var watch := Watch.new()
	OS.add_logger(watch)
	Shopfronts.idle = OS.get_cmdline_user_args().has("--old")
	var main: Node3D = load("res://main.tscn").instantiate()
	main.saves = "user://test-shops"
	root.add_child(main)
	await process_frame
	OS.remove_logger(watch)
	var fronts = main.parts.finish.finish.fronts
	var words: Array = main.parts.finish.finish.how.walls.signs
	var shader: ShaderMaterial = fronts._solid
	var shown: PackedInt32Array = shader.get_shader_parameter("anka_front_trade")
	var scenes = shader.get_shader_parameter("anka_front_scene")
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/goods/shops/rooms/rooms.json"))
	var wrong := []
	if watch.errors: wrong.append("%d warnings or errors while building the town" % watch.errors)
	var cheap := OS.get_cmdline_user_args().has("--cheap")
	if fronts.plain != cheap: wrong.append("Wrong wall detail for this run")
	# Plain fronts deliberately load only shelves, never the room and guest atlases.
	for i in words.size():
		var trade: String = words[i].get("trade", "")
		var got: String = fronts._trades[shown[i]] if shown[i] >= 0 else "whatever the lot gives"
		if cheap:
			if got != SHELVES.get(trade, trade): wrong.append("%s has the wrong shelves" % words[i].say)
			continue
		if got != trade: wrong.append("%s should sell as a %s and shows %s" % [words[i].say, trade, got])
		var room: int = scenes[shown[i]] if scenes and shown[i] >= 0 else -1
		if (book.kinds[room] if room >= 0 else "") != (trade if trade in book.kinds else ""): wrong.append("%s has the wrong room" % words[i].say)
	wrong.append_array(programs(fronts))
	var kinds: Array = fronts.index.kinds
	var signed := 0
	var split := 0
	var seen := {}
	var r: PackedFloat32Array = fronts._records
	for section in fronts.index.sections:
		for i in range(int(section.strips[0]), int(section.strips[0] + section.strips[1])):
			var kind: Dictionary = main.parts.finish.finish.how.walls.get("kinds", {}).get(kinds[int(r[i * 20 + 12])], {}) if kinds[int(r[i * 20 + 12])] is String else kinds[int(r[i * 20 + 12])]
			if kind.get("hood_slot", "") != "sign" or float(kind.get("room", 4.5)) <= 7.0: continue
			for storey in int(r[i * 20 + 14]):
				# Near by fronts.gd, afar by shell.gdshader.
				var near := row_of(short(fposmod(r[i * 20 + 19] + storey * 0.61803, 1.0)), words.size())
				var afar := row_of(part(short(r[i * 20 + 19] + short(storey * short(0.61803)))), words.size())
				signed += 1
				split += int(near != afar)
				seen[near] = seen.get(near, 0) + 1
				if near != Shopfronts.row_of(short(fposmod(r[i * 20 + 19] + storey * 0.61803, 1.0)), words.size()): split += 1
	if signed == 0: wrong.append("no front has a sign")
	if split: wrong.append("%d of %d shops change their trade as one comes near" % [split, signed])
	wrong.append_array(before(main, words))
	for text in wrong.slice(0, 40): print("FAIL ", text)
	print("SHOPS %s: %d shops with %d of %d signs" % ["OK" if wrong.is_empty() else "WRONG", signed, seen.size(), words.size()])
	quit(int(not wrong.is_empty()))


## Whether a thing or somebody belongs before a shop of that name.
static func fits(kind: String, word: Dictionary) -> bool:
	var say: String = word.say
	var trade: String = word.trade
	var eats: bool = trade in FOOD and not say.begins_with("KARAOKE") or say.begins_with("ĂN VẶT")
	if kind in EATING: return eats
	match kind:
		"stand": return trade == "grocer" and not say.begins_with("HOA TƯƠI") and not eats
		"crates": return eats or trade in ["grocer", "hardware", "kitchen"] and not say.begins_with("HOA TƯƠI")
		"flowers": return say.begins_with("HOA TƯƠI")
		"rail": return trade == "clothes" and not say.begins_with("YOGA") and not say.begins_with("GYM")
		"tyres": return say.begins_with("SỬA XE") or say.begins_with("VÁ XE")
		"boxes": return trade in ["electronics", "hardware", "kitchen"] or say.begins_with("SỮA BỈM") or say.begins_with("GIÀY DÉP")
		"board": return not eats
	return kind == "tub"


## Every group of things on the paving against the name of the shop behind it, and everybody who sits against the stool below them.
func before(main: Node3D, words: Array) -> Array:
	var wrong := []
	var fronts = main.parts.finish.fronts
	var things: Dictionary = main.parts.finish.finish._things
	var company: Dictionary = Shopfronts.company(main)
	var shops := {}
	for i in Shopfronts.shops(fronts):
		var shop: Transform3D = Shopfronts.place(fronts, i)
		shops.get_or_add(Vector2i(floori(shop.origin.x / 8.0), floori(shop.origin.z / 8.0)), []).append([i, shop])
	var stood := {}
	for kind: String in Shopfronts.KINDS + Shopfronts.OWN:
		for n in things.get(kind, []).size():
			var row: Array = things[kind][n]
			stood.get_or_add(Vector2i(floori(row[0] / 8.0), floori(row[2] / 8.0)), []).append([kind, Vector3(row[0], 0, row[2]), row, "%s %d" % [kind, n]])
	var around := func(all: Dictionary, p: Vector3) -> Array:
		var out := []
		for x in [-1, 0, 1]: for z in [-1, 0, 1]: out.append_array(all.get(Vector2i(floori(p.x / 8.0) + x, floori(p.z / 8.0) + z), []))
		return out
	var good := {}
	var bad := {}
	var known := {}
	var names := {}
	var free := []
	var sold := Shopfronts.shops(fronts)
	for place: Dictionary in Shopfronts.Named.said().values():
		for row: Dictionary in place.get("sets", []):
			var foot: Vector3 = Shopfronts.Named.frame(fronts, row).origin
			if int(row.get("by", -1)) not in sold: free.append(Vector2(foot.x, foot.z))
	for g: Array in company.groups:
		var here := Transform3D(Basis(Vector3.UP, g[3]), Vector3(g[0], 0, g[2]))
		var wall := here * Vector3(0, 0, -g[5] * 0.5 - 0.9)
		var best := []
		for shop: Array in around.call(shops, wall):
			if absf((shop[1].affine_inverse() * here.origin).z - g[5] * 0.5) < 1.3 and (best.is_empty() or shop[1].origin.distance_to(wall) < best[1].origin.distance_to(wall)): best = shop
		if best.is_empty():
			# Stalls and crates of the story (data/novino/story_places.json) stand by themselves, before no shop.
			if free.any(func(p): return p.distance_to(Vector2(g[0], g[2])) < 2.0):
				for one: Array in around.call(stood, here.origin):
					var by: Vector3 = here.affine_inverse() * one[1]
					if absf(by.x) < g[4] * 0.5 + 0.3 and absf(by.z) < g[5] * 0.5 + 0.3: known[one[3]] = true
			continue
		var word: Dictionary = words[row_of(fronts._records[best[0] * 20 + 19], words.size())]
		var odd := {}
		var some := 0
		for one: Array in around.call(stood, here.origin):
			var at: Vector3 = here.affine_inverse() * one[1]
			if absf(at.x) > g[4] * 0.5 + 0.3 or absf(at.z) > g[5] * 0.5 + 0.3: continue
			known[one[3]] = true
			some += 1
			if not fits(one[0], word): odd[one[0]] = true
			# A menu says what is cooked there.
			if one[0] == "easel" and fits("easel", word) and not Shopfronts.idle:
				var menu: int = one[2][9] if one[2].size() > 9 else -1
				if not (menu == 0 and word.trade == "cafe" or menu == 2 and "PHỞ" in word.say or menu == 3 and "BÁNH MÌ" in word.say): odd["menu %d" % menu] = true
		if some == 0: continue
		names[word.say] = true
		if odd:
			bad[best[0]] = true
			wrong.append("%s has %s before it, at %.0f, %.0f" % [word.say, ", ".join(odd.keys()), g[0], g[2]])
		else: good[best[0]] = true
	var lost := 0
	var where := ""
	for all: Array in stood.values():
		for one: Array in all:
			if known.has(one[3]): continue
			lost += 1
			where = "%s at %.1f, %.1f" % [one[0], one[1].x, one[1].z]
	if lost: wrong.append("%d things stand before no shop, as %s" % [lost, where])
	var up := 0
	for one: Array in company.people:
		var at := Vector3(one[1], 0, one[3])
		if one[0] in SITS and not around.call(stood, at).any(func(thing): return thing[0] in ["chair", "stool"] and thing[1].distance_to(at) < 0.45): up += 1
	if up: wrong.append("%d people sit on nothing" % up)
	if main.parts.life._company != company.people: wrong.append("others sit there than belong to these tables")
	var count := {}
	for kind: String in Shopfronts.KINDS + Shopfronts.OWN: count[kind] = things.get(kind, []).size()
	for area: Array in [["S1", -640, 20, 200], ["Hải Âu", 1050, 240, 420], ["Old Village", -1285, 730, 350], ["Sao Biển", 760, -250, 200]]:
		print("  %s: %d groups" % [area[0], company.groups.filter(func(g): return Vector2(g[0] - area[1], g[2] - area[2]).length() < area[3]).size()])
	print("before shops: %d with things that do not go with the name, %d with things that do, of %d names. %d people. %s" % [bad.size(), good.size(), names.size(), company.people.size(), count])
	return wrong
