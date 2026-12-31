extends "res://tests/look_place.gd"
# Does anything that comes into the picture for the first time make the game compile a pipeline while it draws? That would be a hitch, and it shows on a busy machine as well.
#   sh tools/mac.sh draw OUT tests/look_first.gd -- --middle
# Walks through places one after the other and prints what was compiled in each, and for what reason: "draw" and "surface" are the ones that make a picture wait.

const PLACES := [
	{"id": "dry street", "at": [780, 1.65, 246], "look": [820, 1.5, 252], "hour": 16.5, "fov": 58},
	{"id": "rain begins, no spray", "at": [780, 1.65, 246], "look": [820, 1.5, 252], "hour": 16.5, "rain": 0.7, "fov": 58, "without": true},
	{"id": "first spray", "at": [780, 1.65, 246], "look": [820, 1.5, 252], "hour": 16.5, "rain": 0.7, "fov": 58},
	{"id": "lawn", "at": [-764, 1.65, 55], "look": [-745, 2.0, 30], "hour": 9.0, "fov": 62},
	{"id": "night street", "at": [780, 1.65, 246], "look": [820, 1.5, 252], "hour": 21.5, "fov": 58},
	{"id": "canopy, unlit", "at": [1206, 1.65, 103], "look": [1219, 2.8, 82], "hour": 21.5, "fov": 62, "dark": true},
	{"id": "canopy", "at": [1206, 1.65, 103], "look": [1219, 2.8, 82], "hour": 21.5, "fov": 62},
]
const WHY := {"mesh": Performance.PIPELINE_COMPILATIONS_MESH, "surface": Performance.PIPELINE_COMPILATIONS_SURFACE, "draw": Performance.PIPELINE_COMPILATIONS_DRAW,
	"better form": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION}


func run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.keep = null
	var spray: Node3D = main.parts.ground.get("spray")
	for place: Dictionary in PLACES:
		var before := counts()
		main.show_view(place)
		var most := 0
		for i in 90:
			main.traffic.step(1 / 30.0, [])
			main.seen_from(1 / 30.0, main.camera)
			if place.has("without") and spray: spray.visible = false
			if spray and spray.visible and place.get("rain", 0.0) > 0.0: most = maxi(most, spray.multimesh.visible_instance_count)
			if place.has("dark") and main.parts.landmarks.get("porch"): main.parts.landmarks.porch.visible = false
			await process_frame
			if main.parts.landmarks.get("porch"): main.parts.landmarks.porch.visible = true
		var after := counts()
		print("first %-24s %s | wheels with spray %d" % [place.id, ", ".join(WHY.keys().map(func(k): return "%s %d" % [k, after[k] - before[k]])), most])
	quit()


func counts() -> Dictionary:
	var out := {}
	for k in WHY: out[k] = int(Performance.get_monitor(WHY[k]))
	return out
