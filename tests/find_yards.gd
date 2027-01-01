extends SceneTree
## Writes data/novino/yards.json: spots in the large fenced yards from which one surely walks out to a street. place/fences.gd says what they are for.
## To be made again when the fences or the gates of a school move; tests/test_fences.gd notices.
##   sh tools/mac.sh test tests/find_yards.gd -- --play --cheap | sed -n 's/^YARDS //p' > game/data/novino/yards.json
const OF := ["vinschool_yard", "brighton_gate", "vinuni_lawn"]
const PACE := 4
const FAR := 130
## The widest and the least nimble of those who ask, which are the guards.
const RADIUS := 0.28
const STEP := 0.2


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var game = load("res://main.gd").new()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	var began := Time.get_ticks_msec()
	var found := spots(game)
	print("%d spots in %d ms" % [found.size(), Time.get_ticks_msec() - began])
	print("YARDS ", JSON.stringify({"schema": "novino-yards/1", "spots": found}))
	quit()


## Long paces from a place that has a way out, each of them open there and back.
static func spots(game) -> Array:
	var feet = game.town.footing
	# Without the spots that are to be found.
	var known: Dictionary = feet._streets
	feet._streets = {}
	feet._find_streets()
	var out := {}
	for place: String in OF:
		var at: Vector3 = feet.standing(game.sandbox.scenes.frame(place).origin, RADIUS, STEP)
		var first := Vector3.INF
		for i in 81:
			var p := Vector3(roundf(at.x) + i % 9 - 4, at.y, roundf(at.z) + i / 9 - 4)
			if p.distance_to(at) < first.distance_to(at) and feet.room(p, RADIUS) and feet.opens(p, at, RADIUS, STEP): first = p
		if not first.is_finite() or not feet.gets_out(first, RADIUS, STEP, {}):
			push_error("No way out of " + place)
			continue
		var todo := [first]
		var seen := {Vector2i(int(first.x), int(first.z)): true}
		out.merge(seen)
		while todo:
			var here: Vector3 = todo.pop_back()
			for i in 8:
				var to := here + Vector3([1, 1, 0, -1, -1, -1, 0, 1][i], 0, [0, 1, 1, 1, 0, -1, -1, -1][i]) * PACE
				var key := Vector2i(int(to.x), int(to.z))
				if seen.has(key) or to.distance_to(first) > FAR or not feet.opens(here, to, RADIUS, STEP) or not feet.opens(to, here, RADIUS, STEP): continue
				to.y = feet.floor_height_at(to)
				if feet.below(to): continue
				seen[key] = true
				# One in four is enough to come across, and whoever asks looks through all of them.
				if posmod(key.x - int(first.x), 2 * PACE) == 0 and posmod(key.y - int(first.z), 2 * PACE) == 0: out[key] = true
				todo.append(to)
	feet._streets = known
	var rows := out.keys().map(func(k): return [k.x, k.y])
	rows.sort()
	return rows
