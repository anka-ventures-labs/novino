extends "res://tests/look_place.gd"
## sh tools/mac.sh draw OUT tests/look_pavement.gd -- --play --middle
## The small tree at S1 that the first walk of test_pavement used to pass through.


func run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.keep = null
	main.sandbox.menu.close()
	main.sandbox.vista.leave()
	main.hud.hide()
	target = Capture.attach(root)
	target.size = Vector2i(1280, 720)
	var eye: Camera3D = main.camera
	main.remove_child(eye)
	target.add_child(eye)
	eye.current = true
	var tree := Vector3(708.53, 0.125, 195.53)
	eye.look_at_from_position(tree + Vector3(-1.6, 1.5, 4.7), tree + Vector3.UP * 0.9)
	eye.fov = 35
	main.fill(eye.position)
	main.light()
	var crowd = main.parts.life.strollers
	crowd.people.clear()
	crowd.count = 1
	for i in 100:
		main.seen_from(1.0 / 60, eye)
		if i % 5 == 0: await Capture.draw(self)
	var one: Dictionary = crowd._person([2285, 89.5], -1.04)
	one.merge({"sense": 1.0, "clip": "walk", "pace": 1.3, "yaw": 1.7}, true)
	one.body = crowd._down(crowd._goal(one, one.s))
	one.at = Transform3D(Basis(Vector3.UP, one.yaw), one.body)
	crowd.people.append(one)
	main.sandbox.strangers._new = 1.0
	for frame in 300:
		crowd.step(1.0 / 60, eye.position)
		main.seen_from(1.0 / 60, eye)
		if frame < 120 or frame % 6: continue
		await Capture.draw(self)
		var image := target.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.save_jpg(OS.get_environment("OUT").path_join("step_%03d.jpg" % frame), 0.95)
		print(frame, " ", one.at.origin, " face ", main.sandbox.strangers.has(one))
	quit()
