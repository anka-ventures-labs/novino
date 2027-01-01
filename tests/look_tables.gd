extends "res://tests/look_strangers.gd"
## Groups of guests before shops from near, each as the crowd draws them and as figures with faces: does anybody reach into a table or a neighbour?
##   sh tools/mac.sh draw OUT tests/look_tables.gd -- --play --middle [--sets noodles,beer] [--nth 0]
## One picture for each set of data/shopfronts.json and finish.json, and for each that story_places.json has of its own (--sets haiau_cafe.0): from the street and from the side, above the crowd, below figures.
## Takes the group with the most people, or the nth after it. Prints how close people come to each other and to the middle of their table.

const SETS := "noodles,eatery,beer,cafe,coffee,stools,nook,snacks"


func run() -> void:
	out = OS.get_environment("OUT")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.keep = null
	main.sandbox.menu.close()
	main.sandbox.vista.leave()
	main.hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	target = Capture.attach(root)
	target.size = Vector2i(1280, 720)
	target.msaa_3d = root.msaa_3d
	main.remove_child(main.camera)
	target.add_child(main.camera)
	main.camera.current = true
	var eye: Camera3D = main.camera
	var faces = main.sandbox.strangers
	var before = main.parts.finish.fronts.before
	var places: Dictionary = load("res://place/shopfronts.gd").Named.said()
	# Behind a locked screen nothing is drawn by itself, and the names wait for pictures.
	while not main.parts.finish.fronts.named(): await Capture.draw(self)
	main.show_view({"id": "tables", "at": [before.groups[0][0], 1.6, before.groups[0][2]], "look": [before.groups[0][0], 1.0, before.groups[0][2] + 3.0], "hour": 16.0})
	for id: String in said("--sets", SETS).split(","):
		var one: Dictionary = {}
		var place := ""
		if id.contains("."):
			place = id.get_slice(".", 0)
			one = places[place].sets[int(id.get_slice(".", 1))]
			var at = load("res://place/shopfronts.gd").Named.frame(main.parts.finish.fronts, one)
			one = one.set if one.set is Dictionary else before.how.sets[one.set]
			at = at * Vector3(0, 0, one.size[1] * 0.5)
			for g in before.groups: if Vector2(g[0] - at.x, g[2] - at.z).length() < 0.2: await _draw([g], id, eye, faces, before)
			continue
		one = before.how.sets[id]
		var serves: bool = one.get("people", []).any(func(p): return p[0] == "serve")
		var all := []
		for g: Array in before.groups:
			if absf(g[4] - one.size[0]) > 0.01 or absf(g[5] - one.size[1]) > 0.01: continue
			var who := _who(g, before)
			if who.any(func(p): return p[0] == "serve") == serves: all.append([who.size(), g])
		all.sort_custom(func(a, b): return a[0] > b[0])
		if all: await _draw([all[mini(int(said("--nth", "0")), all.size() - 1)][1]], id, eye, faces, before)
		else: print(id, ": nowhere")
	quit()


static func _who(g: Array, before) -> Array:
	var here := Transform3D(Basis(Vector3.UP, g[3]), Vector3(g[0], g[1], g[2])).affine_inverse()
	return before.people.filter(func(p): return Vector2(p[1] - g[0], p[3] - g[2]).length() < 4.0 and absf((here * Vector3(p[1], p[2], p[3])).x) < g[4] * 0.5 + 0.2 and absf((here * Vector3(p[1], p[2], p[3])).z) < g[5] * 0.5 + 0.3)


func _draw(groups: Array, id: String, eye: Camera3D, faces, before) -> void:
	var g: Array = groups[0]
	var who := _who(g, before)
	var close := []
	for i in who.size(): for j in i: close.append(Vector2(who[i][1] - who[j][1], who[i][3] - who[j][3]).length())
	close.sort()
	print("%s at %.0f, %.0f: %d people, closest %s" % [id, g[0], g[2], who.size(), close.slice(0, 3).map(func(d): return "%.2f" % d)])
	var middle := Vector3(g[0], g[1], g[2])
	var out_ := Vector3(sin(g[3]), 0, cos(g[3]))
	var cells: Array[Image] = []
	var most: int = faces.most
	for n in [0, most]:
		for turn in [0.25, 1.15]:
			eye.global_position = middle + out_.rotated(Vector3.UP, turn) * float(said("--from", "3.0")) + Vector3.UP * 1.9
			eye.look_at(middle + Vector3.UP * 0.45)
			eye.fov = 50.0
			main.walker.body = eye.global_position - Vector3.UP * 1.6
			faces.most = n
			faces.clear()
			faces._eye = Vector3.INF
			await goes(40 if n else 20)
			cells.append(shot())
	faces.most = most
	sheet(cells, 2, id.replace(".", "_") + ".jpg")
