extends SceneTree
## The round pier: it can be walked onto from the beach, nobody falls off it, and there is room to fight on it.
##   sh tools/mac.sh test tests/test_pier.gd
const Town := preload("res://addons/anka_world/streets/town.gd")
const Pier := preload("res://place/pier.gd")


class Place extends Node3D:
	var town


func _initialize() -> void:
	var game := Place.new()
	root.add_child(game)
	game.town = Town.new()
	game.add_child(game.town)
	game.town.open("res://data/town")
	var foot = game.town.footing
	var solids: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/furniture_solids.json"))
	foot.furnish(solids.boxes, solids.rounds)
	var pier := Pier.new()
	game.add_child(pier)
	pier.setup(game)
	var bad := 0
	var expect := func(ok: bool, what: String) -> int:
		if not ok: push_error(what)
		return int(not ok)
	var middle := Pier.MIDDLE
	var beach := Vector3(middle.x, foot.floor_height_at(Vector3(middle.x, 0, 143.5)), 143.5)
	print("Beach ", beach, " deck ", foot.floor_height_at(middle))
	bad += expect.call(foot.opens(beach, middle, 0.25, 0.3), "walk from the beach to the middle")
	bad += expect.call(foot.standing(beach).distance_to(beach) < 0.5, "stand on the beach")
	bad += expect.call(foot.standing(middle).distance_to(middle) < 0.5, "stand in the middle, got " + str(foot.standing(middle)))
	for i in 16:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		bad += expect.call(foot.room(middle + way * 6.8, 0.25), "room to fight at %d" % i)
		var out: Vector3 = foot.floor_height_at(middle + way * 9.6) * Vector3.UP
		if way.z < 0.9: bad += expect.call(is_nan(out.y), "nothing to stand on beyond the rail at %d" % i)
	print("PIER ", "OK" if bad == 0 else "failures=%d" % bad)
	quit(int(bad > 0))
