extends SceneTree
# The places of the story look like what the story calls them, and what makes them so stands in nobody's way (data/novino/story_places.json, place/named.gd):
# every shop there wears its name and is open when nine in ten are, boards say what the game calls the place, and no table, pillar or basin stands in a ring, on a
# stage, between a stage and its camera, or on ground that is not paved.
#   sh tools/mac.sh test tests/story_places.gd        -- --list prints each place with what stands there

const Shopfronts := preload("res://place/shopfronts.gd")
const Named := preload("res://place/named.gd")


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var main: Node3D = load("res://main.tscn").instantiate()
	main.saves = "user://test-story-places"
	# The playable town installs the floors behind the TechnoPark doors.
	main.tree_entered.connect(func(): current_scene = main)
	root.add_child(main)
	await process_frame
	var wrong := []
	var fronts = main.parts.finish.fronts
	var foot = main.town.footing
	var words: Array = main.parts.finish.finish.how.walls.signs
	var say := words.map(func(word): return word.say)
	var texts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://story/loc/ui_vi.json"))
	# A firm may sign under the name of its place: docs/NAMES.md.
	var firms := {}
	for firm: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/names.json")).entries.values(): firms[str(firm.vi).to_upper()] = true
	var stages: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/stages.json"))
	var anchors: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/anchors.json"))
	var marks: Node3D = main.parts.landmarks
	# Where somebody fights: a ring that nobody uses is only what tests/find_stages.gd found free.
	var fought := {"old_village_shack": true, "vinschool_yard": true}
	var word := RegEx.create_from_string("ground\\(\"(\\w+)\"\\)")
	for found in word.search_all(FileAccess.get_file_as_string("res://place/missions.gd")): fought[found.get_string(1)] = true
	var shops := 0
	var things := 0
	var said := Named.said()
	# What stands somewhere: [place, its middle, half its width, half its depth, which way it looks, height of the ground].
	var ground := []
	for id: String in said:
		if not anchors.has(id): wrong.append("%s is no place of the story" % id)
		for shop: Dictionary in said[id].get("shops", []):
			shops += 1
			var k := int(shop.strip) * 20
			var here: Transform3D = Shopfronts.place(fronts, int(shop.strip))
			if Vector2(here.origin.x, here.origin.z).distance_to(Vector2(shop.at[0], shop.at[1])) > 1.0: wrong.append("%s: strip %d is another wall" % [id, shop.strip])
			var seed_: float = fronts._records[k + 19]
			if say[Shopfronts.row_of(seed_, words.size())] != shop.name: wrong.append("%s: strip %d says %s and not %s" % [id, shop.strip, say[Shopfronts.row_of(seed_, words.size())], shop.name])
			if Named.dice(seed_ * 613.0, seed_ * 271.0 + 1.0) > 0.5: wrong.append("%s: %s is among the first to close" % [id, shop.name])
			if int(shop.strip) not in Shopfronts.shops(fronts): wrong.append("%s: strip %d is no shop" % [id, shop.strip])
		for row: Dictionary in said[id].get("made", []):
			for line: Array in row.get("lines", []):
				# The words of a board are in the name of the place, in this order.
				if not str(texts["place." + id]).to_upper().replace("(", "").contains(line[0]) and not firms.has(line[0]): wrong.append("%s: no text of the game calls it %s" % [id, line[0]])
			if row.make in ["basin", "pier", "seat"]:
				var at := Named.frame(fronts, row)
				var half: float = {"basin": row.get("reach", 0.0), "pier": row.get("wide", 0.0) * 0.5, "seat": 0.7}[row.make]
				ground.append([id, at.origin, half, 0.25 if row.make == "seat" else half, at.basis, said[id].base])
		for row: Array in said[id].get("lamps", []): ground.append([id, Vector3(row[1], 0, row[2]), 0.18, 0.18, Basis(), said[id].base])
		for row: Dictionary in said[id].get("sets", []):
			var one: Dictionary = marks.main.parts.finish.fronts.before.how.sets[row.set] if row.set is String else row.set
			var at := Named.frame(fronts, row)
			things += one.things.size()
			ground.append([id, at * Vector3(0, 0, one.size[1] * 0.5), one.size[0] * 0.5, one.size[1] * 0.5, at.basis, row.get("base", said[id].base)])
			# Who is in the way of somebody else gets nothing at all.
			if not fronts.before.groups.any(func(g): return Vector2(g[0] - ground[-1][1].x, g[2] - ground[-1][1].z).length() < 0.1): wrong.append("%s: a group at %.1f, %.1f was left out" % [id, ground[-1][1].x, ground[-1][1].z])
	for one: Array in ground:
		var bad := {}
		for u in [-1.0, 0.0, 1.0]: for v in [-1.0, 0.0, 1.0]:
			var p: Vector3 = one[1] + one[4] * Vector3(u * one[2], 0, v * one[3])
			var y: float = foot.floor_height_at(p)
			if is_nan(y) or absf(y - one[5]) > 0.06: bad["where the ground lies at %.2f" % y] = true
			for place: String in stages:
				var ring: Array = stages[place].fight
				if fought.has(place) and Vector2(p.x - ring[0], p.z - ring[1]).length() < ring[2]: bad["in the ring of " + place] = true
				var row: Array = stages[place].stage
				var local := Basis(Vector3.UP, row[2]).inverse() * (p - Vector3(row[0], 0, row[1]))
				# The ground of those who talk, and from there to the camera (scenes.gd: 0.9 to the left, 3.3 before them).
				if absf(local.x) < 1.6 and local.z > -0.9 and local.z < 3.6: bad["on the stage of " + place] = true
		if bad: wrong.append("%s: something at %.1f, %.1f stands %s" % [one[0], one[1].x, one[1].z, " and ".join(bad.keys())])
	# Who waits at a place, and the cameras, stand where there is room. Piers lie over water, of which room() knows nothing.
	# Passers-by who stand and look give way to a talk: life.gd hides them while one is filmed.
	var looking: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json")).rows
	for place: String in stages:
		if stages[place].get("by", "") != "hand" or anchors[place].zone == "lagoon": continue
		var row: Array = stages[place].stage
		var at := Transform3D(Basis(Vector3.UP, row[2]), Vector3(row[0], 0, row[1]))
		for p in [[0, 0], [-0.6, 0], [0.6, 0], [-0.9, 3.3], stages[place].get("friend", [0, 0])]:
			var q: Vector3 = at * Vector3(p[0], 0, p[1])
			q.y = foot.floor_height_at(q)
			if looking.any(func(one): return Vector2(one.at[0] - q.x, one.at[1] - q.z).length() < 0.8): continue
			if is_nan(q.y) or not foot.room(q, 0.25): wrong.append("%s has no room at %.1f, %.1f" % [place, p[0], p[1]])
		var off := Vector2(row[0] - anchors[place].at[0], row[1] - anchors[place].at[1]).length()
		if off > 15.0: wrong.append("%s: its mark is %.0f m from its stage" % [place, off])
	# No car parks in the ring before the café.
	var ring: Array = stages.haiau_cafe.fight
	main.parts.life.parked.follow(Vector3(ring[0], 0, ring[1]), true)
	for car in main.parts.life.parked.cars:
		if Vector2(car.at.origin.x - ring[0], car.at.origin.z - ring[1]).length() < ring[2] + 1.5: wrong.append("a car is parked in the ring of the café, at %.1f, %.1f" % [car.at.origin.x, car.at.origin.z])
	if OS.get_cmdline_user_args().has("--list"):
		for id: String in said: print("%s: %s" % [id, ", ".join(said[id].get("shops", []).map(func(s): return s.name) + said[id].get("made", []).map(func(m): return m.make))])
	for text in wrong: print("FAIL ", text)
	print("STORY PLACES %s: %d places, %d shops, %d things" % ["OK" if wrong.is_empty() else "WRONG", said.size(), shops, things])
	quit(int(not wrong.is_empty()))
