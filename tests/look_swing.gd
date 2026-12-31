extends "res://tests/look_people.gd"
## Rows of pictures of people on the move, to see whether hair and cloth go with them. It runs in the time of the game, so give it a steady clock:
##   sh tools/mac.sh draw OUT tests/look_swing.gd --fixed-fps 60 -- [--ids linh,my:lagoon] [--only walk,turn,run,sit,ride,fall,blow] [--every 6] [--public] [--from rear] [--near 2.6]
## Each sheet has twelve pictures, --every so many sixtieths of a second apart, from the left to the right and down.

const Actor := preload("res://place/actor.gd")
const Astride := preload("res://place/astride.gd")
const Knocks := preload("res://place/knocks.gd")
const Ride := preload("res://addons/anka_world/streets/ride.gd")
const DT := 1.0 / 60.0
const COUNT := 12
const ACROSS := 4

var cells: Array[Image] = []


func run() -> void:
	stage()
	view.size = Vector2i(480, 600)
	var block := StaticBody3D.new()
	var plane := CollisionShape3D.new()
	plane.shape = WorldBoundaryShape3D.new()
	block.add_child(plane)
	world.add_child(block)
	light(said("at", "day"))
	for id: String in said("ids", "linh").split(","):
		for what in said("only", "walk,turn,run,sit,ride,fall").split(","):
			await call("show_" + what, id)
			_sheet("%s_%s%s" % [id.replace(":", "-"), what, said("tag", "")])
	Wardrobe.forget()
	main.free()
	quit()


func somebody(id: String) -> Wardrobe.Figure:
	var part := id.split(":")
	return wardrobe.dress(part[0], {"outfit": part[1]} if part.size() > 1 and part[1] else {}, int(part[3]) if part.size() > 3 else 0)


func made(id: String) -> Actor:
	var who := Actor.new()
	world.add_child(who)
	who.setup(somebody(id), func(_at): return 0.0)
	return who


# From behind and beside, where hair and hems are. --from front, side or rear.
func eye(at: Vector3, high := float(said("high", "1.15"))) -> void:
	var far := float(said("near", "2.7"))
	var way: Vector3 = {"rear": Vector3(0.75, 0.18, 0.95), "side": Vector3(1.0, 0.12, 0.05), "front": Vector3(0.65, 0.15, -1.0)}[said("from", "rear")]
	_aim(camera, at + Vector3.UP * high + way.normalized() * far, at + Vector3.UP * high, 34.0)


func picture() -> void:
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	cells.append(image)


func _sheet(name: String) -> void:
	if cells.is_empty(): return
	var size := cells[0].get_size()
	var all := Image.create(size.x * ACROSS, size.y * ceili(float(cells.size()) / ACROSS), false, Image.FORMAT_RGB8)
	for i in cells.size(): all.blit_rect(cells[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % ACROSS, i / ACROSS) * size)
	all.save_jpg(OS.get_environment("OUT").path_join(name + ".jpg"), 0.9)
	cells.clear()
	print("sheet ", name)


# `goes` is told how many seconds have gone by and says how fast to walk ahead and to turn.
func _film(id: String, goes: Callable, before: float, high := float(said("high", "1.15"))) -> void:
	var who := made(id)
	who.position = Vector3(0, 0, 4)
	var every := int(said("every", "6"))
	var t := -before
	for i in roundi(before / DT) + COUNT * every:
		var how: Vector2 = goes.call(t)
		who.rotation.y += how.y * DT
		who.position -= who.basis.z * how.x * DT
		who.step(DT)
		t += DT
		eye(who.position, high)
		await process_frame
		if t > 0.0 and roundi(t / DT) % every == 0 and cells.size() < COUNT: await picture()
	who.free()


func show_walk(id: String) -> void: await _film(id, func(t): return Vector2(1.4 if t < 0.55 else 0.0, 0.0), 1.5)
func show_run(id: String) -> void: await _film(id, func(t): return Vector2(3.6 if t < 0.65 else 0.0, 0.0), 1.2)
func show_turn(id: String) -> void: await _film(id, func(t): return Vector2(0.0, 5.0 if t > 0.0 and t < 0.63 else 0.0), 1.0)


func show_sit(id: String) -> void:
	for from in 2:
		var who := made(id)
		who.act("sit_kerb", 1e9)
		for i in 130:
			who.step(DT)
			await process_frame
		for turn in [-0.6, 0.4, 1.5]:
			_aim(camera, Vector3(sin(turn) * 1.8, 0.95 + from * 0.7, -cos(turn) * 1.8), Vector3(0, 0.42, 0), 34.0)
			for i in 2: await process_frame
			await picture()
		who.free()


func show_ride(id: String) -> void:
	var car = Ride.Car.new()
	world.add_child(car)
	car.open("res://assets/bikes/vinfast_evo200", {"probe": false, "pigment": "#d9a21e"})
	var riders := []
	for one in ["player", id] if not args.has("--alone") else [id]:
		var rider := Astride.new()
		world.add_child(rider)
		rider.dress(somebody(one))
		riders.append(rider)
	var speed := 0.0
	car.position = Vector3(8, 0, 0)
	car.rotation.y = 1.2
	for i in 60 * 5:
		# Stands, drives off, goes round a bend and brakes.
		speed = move_toward(speed, 0.0 if i < 60 or i > 230 else 9.0, DT * (9.0 if i > 230 else 6.0))
		car.rotation.y += (0.6 if i > 150 and i < 220 else 0.0) * DT
		car.position -= car.basis.z * speed * DT
		car.move(DT, speed, 0.12 if i > 150 and i < 220 else 0.0)
		for k in riders.size(): riders[k].step(DT, {"how": "astride", "at": car.global_transform, "car": car, "pillion": k == 1, "speed": speed, "helmet": null if args.has("--bare") else Color("e0b93c")})
		_aim(camera, car.global_transform * (Vector3(-2.1, 1.35, 1.7) if said("from", "rear") == "rear" else Vector3(-1.9, 1.5, -1.6)), car.global_transform * Vector3(0, 0.98, 0.25), 34.0)
		await process_frame
		if i >= 50 and (i - 50) % 20 == 0 and cells.size() < COUNT: await picture()
	car.free()
	for one in riders: one.free()


func show_fall(id: String) -> void: await _hit(id, true)
func show_blow(id: String) -> void: await _hit(id, false)


func _hit(id: String, falls: bool) -> void:
	var row := Knocks.fallen(world, somebody(id), Vector3.ZERO, PI)
	# Where the hips are drawn: whoever falls does not take their node along.
	var hips := BoneAttachment3D.new()
	hips.bone_name = "Hips"
	row.who.find_children("*", "Skeleton3D", true, false)[0].add_child(hips)
	for i in 40 + COUNT * (10 if falls else 5):
		await physics_frame
		row.body.go(Vector3.ZERO, 1.0 / Engine.physics_ticks_per_second)
		if i == 30:
			if falls: Knocks.strike(row.body, Vector3(0, 0.9, 0), Vector3(2.0, 0, -2.4))
			else: row.body.hit(row.who.global_position + Vector3(0, 1.55, 0), Vector3(1, 0.1, -0.3).normalized(), 28.0)
		eye(hips.global_position * Vector3(1, 0, 1), 0.4 if falls else 1.15)
		if i > 30 and (i - 31) % (10 if falls else 5) == 0 and cells.size() < COUNT: await picture()
	row.who.free()
