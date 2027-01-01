extends SceneTree

const Heat := preload("res://place/heat.gd")
const Story := preload("res://place/story.gd")
const SCHOOL := Vector2(-1062, 78)
const VILLAGE := Vector2(-1285, 696)
const STREET := Vector2(-613, 30)
const COAT := "uniform"
const FRIEND := {"hung.friend": true}
var failures := 0


# Allows the same tests to run with neither Journey nor Pursuit in P0.
class Student:
	var trip := {"cash": 0, "hour": 0.0}
	var conduct := 100
	var heat := 0

	func perform(words: PackedStringArray) -> void:
		if words[0] == "hours":
			trip.hour += float(words[1])


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func report(heat, event: String, now := 0.0, seen := true, pos := STREET) -> int:
	return heat.report_offence(event, Vector3(pos.x, 10, pos.y), seen, COAT, now)


func _init() -> void:
	quit(1)
	var native := ResourceLoader.exists(Heat.PURSUIT)
	var probe := Heat.new()
	check((probe.search is Heat.LocalSearch) != native, "correct Pursuit binding")
	var story = Story.new() if ResourceLoader.exists(Story.TRIP) else Student.new()
	probe.search.alert(3, 119.9, COAT)
	check(probe.level() == 3, "a full fractional timer cannot create a fourth patrol level")
	report(probe, "vehicles.jack_car")
	check(probe.snapshot().peak == 3 and probe.level() == 3, "another offence cannot save a fourth star")
	ladder(story)
	chase()
	busted(story)
	if not failures:
		print("OK: %s pursuit, witnessed ladder, zones, cooling, snapshots and capture" % (
				"native" if native else "standalone"))
	quit(int(failures > 0))


func ladder(story) -> void:
	var cases := {
		"rivals.fight": [0, 0], "rivals.guard_or_boulevard": [1, 45],
		"students.prefect_or_guard": [1, 45], "adult_residents.shove": [1, 60],
		"adult_residents.strike": [2, 75], "vehicles.jack_scooter": [1, 45],
		"vehicles.jack_car": [2, 90], "vehicles.smash_car": [2, 90],
		"vehicles.ram_bql": [3, 120], "bql_guards.attack": [2, 90],
		"bql_guards.guards_down": [3, 120], "hit_pedestrian": [1, 45],
	}
	for id in cases:
		var test := Heat.new()
		var initial := test.snapshot()
		check(report(test, id, 0, false) == 0 and test.snapshot() == initial, "unwitnessed " + id)
		check(report(test, id) == cases[id][0] and test.snapshot().left == cases[id][1], id)
	var heat := Heat.new(story)
	var warnings := []
	heat.campus_warning.connect(func(id): warnings.append(id))
	report(heat, "prefect_or_guard", 0, false, SCHOOL)
	report(heat, "prefect_or_guard", 0, true, STREET)
	check(story.conduct == 100, "campus witnesses only")
	report(heat, "prefect_or_guard", 0, true, SCHOOL)
	report(heat, "shove", 0, true, SCHOOL)
	check(story.conduct == 99 and warnings == ["shove"] and story.heat == 1, "campus consequences")
	check(report(heat, "attack") == 2 and report(heat, "hit_pedestrian") == 3, "increment")
	check(report(heat, "hit_pedestrian") == 3 and heat.snapshot().left == 90, "cap and retain time")
	heat = Heat.new()
	check(report(heat, "guard_down") == 2 and report(heat, "guard_down") == 3, "second guard")
	heat = Heat.new()
	for i in 3:
		report(heat, "smash_car", i)
	check(heat.level() == 2, "three hits aren't three wrecks")
	report(heat, "wreck_car", 5)
	report(heat, "wreck_car", 6, false)
	check(report(heat, "wreck_car", 30) == 2, "two witnessed wrecks")
	heat.tick(3, false, COAT, STREET, false, {})
	var saved: Dictionary = bytes_to_var(var_to_bytes(heat.snapshot()))
	var loaded := Heat.new()
	loaded.restore(saved)
	check(loaded.snapshot() == saved and loaded.search.wanted(COAT), "restore moving chase")
	check(report(loaded, "vehicles.wreck_car", 65) == 3 and loaded.snapshot().left == 120, "inclusive window")
	check(report(heat, "wreck_car", 65.1) == 2 and heat.snapshot().wrecks.size() == 2, "expired wreck")
	check(saved.wrecks.size() == 2 and saved.left == 87, "independent snapshot")


func chase() -> void:
	var heat := Heat.new()
	check(not heat.allows_buggy(VILLAGE) and heat.zone_at(VILLAGE).alley_width_m == 2, "village")
	check(heat.allows_buggy(STREET) and heat.allows_buggy(Vector2(-1337, 680)), "outside polygon")
	check(heat.active_posts({}).size() == 6 and heat.active_posts(FRIEND).size() == 5
			and "south_gate" not in heat.active_posts(FRIEND), "post filter")
	check("south_gate" not in heat.active_posts({"tu_decoy": true}) and "south_gate" in heat.active_posts({"tu_decoy": true, "m15.escorted": true}), "temporary decoy")
	report(heat, "ram_bql")
	heat.tick(2, false, COAT, VILLAGE, true, FRIEND)
	check(heat.snapshot().left == 102, "village x6, favour x1.5 only once")
	heat.tick(2, true, COAT, VILLAGE, true, FRIEND)
	check(heat.snapshot().left == 120 and heat.recognised and heat.search.wanted(COAT), "identified")
	heat.tick(2, false, "crop", VILLAGE, false, {})
	check(heat.snapshot().left == 108 and not heat.recognised and not heat.search.wanted("crop")
			and heat.search.evaluate("crop", []).score == 0, "changed outfit, base cooling restored")
	heat.tick(2, false, COAT, STREET, true, {})
	check(heat.snapshot().left == 102 and heat.recognised, "hidden, previous description")
	heat.tick(22, false, COAT, STREET, false, {})
	check(heat.level() == 2 and heat.search.evaluate(COAT, []).reason == "wanted", "2 stars")
	heat.tick(20, false, COAT, STREET, false, {}, "unseen")
	check(heat.level() == 1 and heat.search.evaluate(COAT, []).reason == "recognised", "1 star")
	heat.tick(40, false, COAT, STREET, false, {})
	check(heat.level() == 0 and not heat.recognised, "cold")
	heat.tick(1, true, COAT, STREET, false, {})
	check(heat.level() == 0, "expired pursuit stays cold")


func busted(story) -> void:
	var heat := Heat.new(story)
	story.trip.cash = 27000
	story.trip.hour = 8.0
	report(heat, "ram_bql")
	var result := heat.bust(STREET, story)
	check(result == {"kind": "bql", "fine_vnd": 27000, "drop_anchor": "sapphire_s1_plaza"}
			and story.trip.cash == 0 and story.trip.hour == 8.5, "pocket cap")
	check(heat.level() == 0 and story.heat == 0 and not heat.recognised
			and heat.bust(STREET, story).is_empty(), "capture once")
	story.trip.cash = 250000
	report(heat, "jack_car")
	check(heat.bust(STREET, story).fine_vnd == 100000 and story.trip.cash == 150000, "table fine")
	report(heat, "attack")
	result = heat.bust(SCHOOL, story)
	check(result == {"kind": "school", "fine_vnd": 0, "drop_anchor": "vinschool_gate"}
			and story.trip.cash == 150000 and story.trip.hour == 9.5 and heat.level() == 0, "detention")
