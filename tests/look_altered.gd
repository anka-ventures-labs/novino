extends SceneTree
## Pictures of Novino's own vehicles in the town, and of the engine's models they were made from, to compare. docs/ALTERED_VEHICLES.md.
##
##   sh tools/mac.sh draw OUT tests/look_altered.gd -- --play --middle [--only veryfast_8,veryfast_bus] [--hour 9.5] [--views front,rear]
##   ... --far      one vehicle from 12 to 70 metres through a long lens, to see whether the light copies agree with the whole car
##   ... --traffic  the street with traffic, as played
##   ... --parked   all vehicles on two sides of one street
##
## In a checkout from before the change the same command draws the unaltered ones under the same file names.
const Capture := preload("res://addons/anka_world/lab/capture.gd")
const Car := preload("res://addons/anka_world/vehicles/car.gd")
const Distant := preload("res://addons/anka_world/vehicles/distant.gd")
const WERE := {"veryfast_3": "vinfast_vf3", "veryfast_5": "vinfast_vf5", "veryfast_6": "vinfast_vf6", "veryfast_7": "vinfast_vf7", "veryfast_8": "vinfast_vf8", "veryfast_9": "vinfast_vf9",
	"veryfast_34": "vinfast_vfe34", "veryfast_herio": "vinfast_herio", "veryfast_limo": "vinfast_limo", "veryfast_minio": "vinfast_minio", "veryfast_ecvan": "vinfast_ecvan", "veryfast_bus": "vinfast_vinbus",
	"veryfast_34_taxi": "vinfast_vfe34_taxi", "veryfast_limo_taxi": "vinfast_limo_taxi", "veryfast_minio_taxi": "vinfast_minio_taxi"}
## Where the vehicle stands and which way it looks: a wide street with the town around it.
const SPOT := Vector2(-792, -9.6)
const WAY := Vector2(0.85, 0.53)
var main
var view: SubViewport


func _initialize() -> void: run.call_deferred()


func said(name: String, usual := "") -> String:
	var args := OS.get_cmdline_user_args()
	return args[args.find(name) + 1] if args.has(name) else usual


func numbers(text: String) -> Vector2: return Vector2(float(text.get_slice(",", 0)), float(text.get_slice(",", 1)))


func folder(id: String) -> String:
	for name: String in [id, WERE.get(id, "")]: if name and FileAccess.file_exists("res://assets/cars/%s/sheet.json" % name): return "res://assets/cars/" + name
	return ""


func run() -> void:
	main = load("res://main.tscn").instantiate()
	main.saves = "user://test-nobody"
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.keep = null
	main.hud.visible = false
	if main.sandbox: main.sandbox.set_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	view = Capture.attach(root)
	view.size = Vector2i(1280, 720)
	if main.sandbox:
		for child in main.sandbox.get_children(): if child is CanvasLayer: child.visible = false
	main.remove_child(main.camera)
	view.add_child(main.camera)
	main.camera.current = true
	main.hour = float(said("--hour", "9.5"))
	var ids: Array = Array(said("--only").split(",", false)) if said("--only") else WERE.keys()
	var at := numbers(said("--at")) if said("--at") else SPOT
	var way := numbers(said("--way")).normalized() if said("--way") else WAY
	if OS.get_cmdline_user_args().has("--lanes"):
		look(ground(at) + Vector3.UP * 2.0, ground(at) + Vector3(way.x, 1, way.y) * 9.0, 60)
		main.fill(ground(at))
		for i in 60: main.seen_from(1 / 30.0, main.camera)
		for v in main.traffic.vehicles:
			var pose: Transform3D = main.traffic.pose(v)
			if Vector2(pose.origin.x, pose.origin.z).distance_to(at) < 500: print("lane %.1f,%.1f way %.2f,%.2f speed %.1f" % [pose.origin.x, pose.origin.z, -pose.basis.z.x, -pose.basis.z.z, v.v])
	elif OS.get_cmdline_user_args().has("--traffic"): await traffic(at, way)
	elif OS.get_cmdline_user_args().has("--far"): await far(ids, at, way)
	else: await whole(ids, at, way)
	quit()


func ground(at: Vector2) -> Vector3:
	var y: float = main.town.footing.floor_height_at(Vector3(at.x, 2, at.y))
	return Vector3(at.x, y if is_finite(y) else 0.0, at.y)


func look(from: Vector3, to: Vector3, fov: float) -> void:
	main.camera.fov = fov
	main.camera.look_at_from_position(from, to)


func settle(frames: int) -> void:
	for i in frames:
		main.light()
		main.seen_from(1 / 60.0, main.camera)
		await Capture.draw(self)


func save(name: String) -> void:
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_jpg(OS.get_environment("OUT").path_join(name + ".jpg"), 0.92)
	print("drew ", name)


func whole(ids: Array, at: Vector2, way: Vector2) -> void:
	var stand := ground(at)
	look(stand + Vector3(4, 1.6, 4), stand, 40)
	main.fill(stand)
	main.parts.life.visible = false
	var night: bool = main.hour > 18.2 or main.hour < 5.5
	for id: String in ids:
		if not folder(id): continue
		var car := Car.new()
		root.add_child(car)
		car.open(folder(id), {})
		car.global_transform = Transform3D(Basis.looking_at(Vector3(way.x, 0, way.y)), stand)
		car.move(0.016, 0.0, 0.0)
		var long: float = car.sheet.size[0]
		for name: String in said("--views", "front,rear").split(","):
			var turn: float = {"front": 32.0, "rear": 148.0, "nose": 0.0, "tail": 180.0, "side": 90.0}[name]
			var seen := Basis.looking_at(Vector3(way.x, 0, way.y)) * Vector3(sin(deg_to_rad(turn)), 0, -cos(deg_to_rad(turn)))
			look(stand + seen * (long * 0.9 + 1.4) + Vector3.UP * (1.45 if long < 7 else 2.2), stand + Vector3.UP * car.sheet.size[2] * 0.42, 38)
			for i in 12:
				main.light()
				main.seen_from(1 / 60.0, main.camera)
				car.show_at(1 / 60.0, main.camera, {"awake": true, "daylight": 0.0 if night else 1.0, "lamps": 1 if night else 0, "slowing": false})
				await Capture.draw(self)
			save("%s_%s" % [id, name])
		car.queue_free()
		await process_frame


func far(ids: Array, at: Vector2, way: Vector2) -> void:
	var stand := ground(at)
	look(stand + Vector3(4, 1.6, 4), stand, 40)
	main.fill(stand)
	var life = main.parts.life
	life.fleet.cars.values().map(func(car): car.visible = false)
	var turned := Transform3D(Basis.looking_at(Vector3(way.x, 0, way.y)), stand)
	for id: String in ids:
		if not folder(id): continue
		var distant := Distant.new()
		root.add_child(distant)
		if not distant.add(folder(id)): continue
		var car := Car.new()
		root.add_child(car)
		car.open(folder(id), {})
		car.global_transform = turned
		car.move(0.016, 0.0, 0.0)
		for copy: String in ["whole", "mid", "far"]:
			for side: String in ["front", "rear"]:
				car.visible = copy == "whole"
				look(stand + turned.basis * Vector3(0.6, 0, -0.8 if side == "front" else 0.8) * 26.0 + Vector3.UP * 1.7, stand + Vector3.UP * car.sheet.size[2] * 0.45, 17 if car.sheet.size[0] < 7 else 30)
				for i in 10:
					main.light()
					main.seen_from(1 / 60.0, main.camera)
					car.show_at(1 / 60.0, main.camera, {"awake": true, "daylight": 1.0})
					distant.begin()
					if copy != "whole": distant.put(folder(id), turned, Color(car.sheet.finishes.paint.pigment), 0, {}, true, false, copy == "mid")
					distant.finish()
					await Capture.draw(self)
				save("%s_%s_%s" % [id, copy, side])
		car.queue_free()
		distant.queue_free()
		await process_frame


## Traffic as it comes: the eye stands beside the road ahead of a bus or a taxi until it is near, one after the other.
func traffic(at: Vector2, way: Vector2) -> void:
	var eye := ground(at) + Vector3.UP * 1.65
	look(eye, eye + Vector3(way.x, 0, way.y) * 20, 55)
	main.fill(eye)
	var folders: Array = main.parts.life.fleet._models.map(func(m): return m.folder.get_file())
	var left: Array = Array(said("--only", "veryfast_bus,veryfast_limo_taxi,veryfast_34_taxi,veryfast_herio,veryfast_8,veryfast_9,veryfast_minio_taxi").split(","))
	var shot := 0
	for i in int(said("--steps", "9000")):
		run_traffic(1 / 30.0)
		if i % 15: continue
		if i % 300 == 0: await process_frame
		for v in main.traffic.vehicles:
			if v.v < 3.0: continue
			var id: String = folders[v.kind.model]
			if not left.has(id) and not left.has(WERE.find_key(id)): continue
			var pose: Transform3D = main.traffic.pose(v)
			if pose.origin.distance_to(eye) > 220: continue
			left.erase(id)
			left.erase(WERE.find_key(id))
			var stand := ground(Vector2(pose.origin.x, pose.origin.z) + Vector2(-pose.basis.z.x, -pose.basis.z.z) * 26 + Vector2(pose.basis.x.x, pose.basis.x.z) * 3.4) + Vector3.UP * 1.65
			look(stand, pose.origin + Vector3.UP, 50)
			main.fill(stand)
			main.camera.global_position = stand
			for k in 150:
				run_traffic(1 / 30.0)
				if k % 5 == 0: await Capture.draw(self)
				var now: Transform3D = main.traffic.pose(v)
				if now.origin.distance_to(stand) > 15 and k < 140: continue
				look(stand, now.origin + Vector3.UP * 1.1, 50)
				for w in 200:
					if main.parts.life.fleet.waits == 0 and w > 12: break
					main.light()
					main.seen_from(1 / 60.0, main.camera)
					await Capture.draw(self)
				print("traffic ", id, " at %.0f m" % now.origin.distance_to(stand))
				save("traffic_%02d" % shot)
				shot += 1
				break
			break
		if left.is_empty() or shot >= int(said("--many", "8")): break
	print("not met ", left)


func run_traffic(dt: float) -> void:
	main.traffic.step(dt, main.on_the_road())
	main.parts.life.think(dt, main.camera.global_position)
	main.seen_from(dt, main.camera)
