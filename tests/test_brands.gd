extends SceneTree
# The signs of the made-up firms stand where the real ones stood (docs/PARODY_SIGNS.md): letters on their walls and canopies, every board of a school renamed, our own plates on the
# posts. It measures what tests/ocean_landmarks.gd and tests/technopark.gd measure, which are pinned with the town and still look for the old names.
#   sh tools/mac.sh test tests/test_brands.gd

const Brands := preload("res://place/brands.gd")

var wrong := []


func _initialize() -> void: run.call_deferred()


func check(ok: bool, why: String) -> void:
	if not ok: wrong.append(why)


func run() -> void:
	var main: Node3D = load("res://main.tscn").instantiate()
	main.saves = "user://test-brands"
	main.tree_entered.connect(func(): current_scene = main)
	root.add_child(main)
	await process_frame
	var sights = main.parts.landmarks
	var rows := {}
	for row: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/landmarks.json")).rows: rows[row.id] = row
	for id: String in Brands.book().instead: check(rows.has(id), "nothing in the town is called %s any more" % id)
	for text: String in ["VERYGOOD", "SCHOOL", "B1", "02", "GIZMOPARK TOWER", "VERYCOMMERCIAL", "MEGA MALL"]: check(sights.said.has(text), "no letters say " + text)
	for text: String in ["VIN", "S1", "TECHNOPARK TOWER", "VINFAST\n\nTRẠM SẠC"]: check(not sights.said.has(text), "letters still say " + text)
	if wrong.is_empty():
		# The front of the school: both words on the roof over its entrance, as far along as before, and no wider than the wall.
		var court: Dictionary = rows["vinschool court"]
		var wall: Array = sights.wall(court.traces[0])
		var name_: AABB = box("VERYGOOD", sights, wall[0]).merge(box("SCHOOL", sights, wall[0]))
		check(name_.position.x > 0.0 and name_.end.x < wall[1], "the name of the school is wider than its wall")
		check(absf(name_.position.y - court.head - 0.02) < 0.01, "the name of the school stands %.3f m over its roof" % (name_.position.y - court.head))
		# The letters share the mesh of the roof. Its own surface is the first one.
		var top := -INF
		for p: Vector3 in sights.made["vinschool court"].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: top = maxf(top, p.y)
		check(absf(top - court.head) < 0.02, "the roof over the entrance ends at %.2f m and not at %.2f" % [top, court.head])
		for trace: Dictionary in rows["sapphire S1.02"].traces:
			if not trace.has("number"): continue
			var mark: Dictionary = trace.number
			wall = sights.wall(trace)
			for text: String in ["B1", "02"]:
				var number: AABB = box(text, sights, wall[0])
				check(absf(number.size.x - mark.width) < 0.002 and absf(number.size.y - mark.high) < 0.002, "%s has another size" % text)
				check(absf(number.get_center().x - mark.along) < 0.02 and number.position.z > 0.0, "%s floats off its wall" % text)
				check(number.get_center().y > mark.level if text == "B1" else number.get_center().y < mark.level, "%s stands on the wrong side of the line" % text)
		var roof: Dictionary = rows["techno canopy entry"]
		wall = sights.wall(roof)
		var tower: AABB = box("GIZMOPARK TOWER", sights, wall[0])
		check(tower.size.x > 8.0 and tower.position.x > 0.0 and tower.end.x < wall[1], "the name of the tower hangs over its canopy")
		check(absf(tower.position.y - roof.at - roof.thick * 0.5) < 0.001, "the name of the tower floats")
		check(tower.position.z > 0.0 and tower.end.z < roof.deep, "the name of the tower stands beside its canopy")
	var gates := 0
	var grounds = main.parts.finish.finish.grounds
	for row: Dictionary in grounds.book.gates + grounds.book.get("boards", []):
		# The schools and the pagoda of the villages around belong to no firm and keep their names.
		if row.name.contains("Very"): gates += 1
		for old: String in ["Vinschool", "Brighton", "VinUni", "Ocean Park"]: check(not row.name.contains(old), "a gate is still called " + row.name)
		for line: Array in row.get("own", {}).get("lines", []):
			for part: Array in line: check(not part[0].contains("VINSCHOOL") and not part[0].contains("BRIGHTON"), "a board still says " + part[0])
	check(gates == 6, "%d of the 6 schools have their new name" % gates)
	var plates: Texture2D = main.parts.furniture.plates.get_shader_parameter("map")
	check(plates != null and plates.get_size() == Vector2(1024, 2368), "the plates of streets and stops are not ours")
	for why: String in wrong: print("FAIL ", why)
	print("%d names of schools, plates %s" % [gates, plates.get_size() if plates else "none"])
	if wrong.is_empty(): print("TEST BRANDS OK")
	quit(1 if wrong else 0)


func box(text: String, sights, wall: Transform3D) -> AABB:
	var found: Array = sights.said[text]
	return (wall.affine_inverse() * found[0]) * found[1]
