extends "res://tests/look_motion.gd"
## The people of the street from near: with faces of their own (place/strangers.gd), and as the crowd draws them.
##   sh tools/mac.sh draw OUT tests/look_strangers.gd -- --play [--middle] [--view s1-plaza]
## NAME_faces.jpg and NAME_crowd.jpg show the same corner, NAME_speaks.jpg is a row of pictures of the nearest who says a line.
##   --row     the eight of the crowd, each beside the figure that takes their place, from the front and from behind
##   --walk    the eye goes up to people and past them. NAME_walk.jpg is a picture every half second. NAME_change_N.jpg has a line for everybody who changes
##             between crowd and figure where one can see it: two pictures before, that very one and three after it, as large as they can be made
##   --beat    a walker of the crowd and their figure from the side at eight moments of one step
##   --seats   whoever sits, eats, talks and sells near the view, first as the crowd draws them and then as figures, from two sides
##   --meal    a guest who eats and one who drinks: what is before them from full to almost nothing (NAME_less.jpg), and from the last bite through a whole pause
##             to the next, a picture a second
##   --riders  the eye goes along beside people on scooters: as the crowd draws them, as figures, and from ahead. NAME_ride.jpg is one who comes past, seven pictures a second
##   --pace    times the same corner in turns with nobody, three and as many as there are now, and draws nothing
##   --stutter goes through the street and says how long the pictures take in which somebody gets a figure

const CELL := Vector2i(266, 400)
var name_ := ""
var out := ""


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
	target.size = Vector2i(1600, 900)
	target.msaa_3d = root.msaa_3d
	main.remove_child(main.camera)
	target.add_child(main.camera)
	main.camera.current = true
	name_ = said("--view", "s1-plaza")
	for view in JSON.parse_string(FileAccess.get_file_as_string("res://tests/place_views.json")).views:
		if view.id == name_: main.show_view(view.merged({"hour": float(said("--hour", str(view.hour)))}, true))
	var eye: Camera3D = main.camera
	var faces = main.sandbox.strangers
	await goes(60)
	for mode in ["row", "beat", "walk", "seats", "meal", "riders", "ride", "stutter"]:
		if OS.get_cmdline_user_args().has("--" + mode):
			await call(mode, eye, faces)
			return quit()
	await goes(90)
	await _to_company(eye)
	print("faces: ", faces.rows.keys(), " kept ", faces.waits())
	if OS.get_cmdline_user_args().has("--pace"):
		await _pace(faces)
		return quit()
	save_jpg(name_ + "_faces.jpg")
	var was: int = faces.most
	faces.most = 0
	faces.clear()
	await goes(4)
	save_jpg(name_ + "_crowd.jpg")
	faces.most = was
	await goes(60)
	var who = faces.speaker(eye.global_position)
	if who:
		who.says = load("res://place/people/words.gd").line("Hey! What kind of manners is that? Security!", "en", 3.0)
		var cells: Array[Image] = []
		for i in 8:
			for k in 6:
				who.says.at((i * 6 + k) / 60.0)
				await goes(1)
			var head: Vector3 = who.skeleton.global_transform * who.skeleton.get_bone_global_pose(who.skeleton.find_bone("Head")).origin
			var front: Vector3 = who.global_basis.z
			eye.global_position = head + front * 1.5 + Vector3(0.3, 0.1, 0)
			eye.look_at(head)
			await Capture.draw(self)
			cells.append(shot().get_region(Rect2i(500, 100, 600, 700)))
		sheet(cells, 4, name_ + "_speaks.jpg")
	quit()


# To where two or three stand or walk together.
func _to_company(eye: Camera3D) -> void:
	var life = main.parts.life
	var all: Array = life.strollers.people + life._guests.filter(func(one): return one.clip in ["talk", "serve"])
	print("%d of the street, %d guests" % [life.strollers.people.size(), life._guests.size()])
	var best: Vector3 = eye.global_position
	var most := 0
	for one in all:
		var near := all.filter(func(other): return other.at.origin.distance_to(one.at.origin) < 4.0).size()
		if near > most and one.at.origin.distance_to(eye.global_position) < 60.0:
			most = near
			best = one.at.origin
	eye.global_position = best + Vector3(2.2, 1.6, 3.4)
	eye.look_at(best + Vector3.UP * 1.1)
	main.walker.body = eye.global_position - Vector3.UP * 1.6
	await goes(120)


# --- the crowd beside its figures

func row(eye: Camera3D, faces) -> void:
	faces.most = 0
	faces.clear()
	var life = main.parts.life
	life.strollers.count = 0
	life.strollers.people.clear()
	var middle: Vector3 = main.town.footing.standing(eye.global_position)
	var ahead := -eye.global_basis.z * Vector3(1, 0, 1)
	var side := eye.global_basis.x
	var shown := []
	for i in 8:
		var at: Vector3 = middle + ahead.normalized() * 5.0 + side * (i - 3.5) * 1.5
		at = main.town.footing.standing(at)
		var one := {"id": 900 + i, "who": i, "clip": "idle", "phase": 0.2, "helmet": false, "tint": life.strollers.tints[0], "at": Transform3D(Basis(Vector3.UP, atan2(-eye.global_basis.z.x, -eye.global_basis.z.z)), at)}
		shown.append(one)
	var cells: Array[Image] = []
	for from in [1.0, -1.0]:
		for one in shown:
			var twin: Dictionary = one.duplicate()
			twin.at.origin += side * 0.75 * from
			# Everybody is free, so each gets whoever is most like them.
			for id in faces._kept.keys(): faces._lets_go(id)
			while faces.waits().size() < 14:
				faces._prepare()
				await process_frame
			while not faces.join(twin): await process_frame
			if from > 0.0: print(twin.who + 1, " ", faces._kept[twin.id].id, " ", twin.tall)
			# As step() draws them from KNOWN on.
			one.at.basis = one.at.basis.orthonormalized().scaled_local(twin.tall)
			var actor: Node3D = faces.rows[twin.id].actor
			for i in 8:
				life.crowd.show_people(eye.global_position, [one])
				actor.global_transform = twin.at
				actor.step(1 / 60.0)
				await process_frame
			var there: Vector3 = (one.at.origin + twin.at.origin) * 0.5 + Vector3.UP * 0.9
			eye.global_position = there + ahead.normalized() * from * 3.6 + Vector3.UP * 0.3
			eye.look_at(there)
			eye.fov = 34.0
			for i in 3: await Capture.draw(self)
			cells.append(shot().get_region(Rect2i(400, 0, 800, 900)))
			faces.clear()
	sheet(cells, 4, "row.jpg", 0.75)


# A walker of the crowd, and the figure that takes over from them in the middle of a step.
func beat(eye: Camera3D, faces) -> void:
	faces.most = 0
	faces.clear()
	var life = main.parts.life
	life.strollers.count = 0
	life.strollers.people.clear()
	var at: Vector3 = main.town.footing.standing(eye.global_position - eye.global_basis.z * Vector3(1, 0, 1) * 6.0)
	var side := eye.global_basis.x * Vector3(1, 0, 1)
	var cells: Array[Image] = []
	for who in [1, 6]:
		for i in 8:
			var one := {"id": 950 + who, "who": who, "clip": "walk", "phase": i / 8.0, "helmet": false, "speed": 1.3, "tint": life.strollers.tints[0], "at": Transform3D(Basis(Vector3.UP, atan2(-side.x, -side.z)), at)}
			var twin: Dictionary = one.duplicate()
			twin.at.origin += side * 1.0
			while not faces.join(twin): await process_frame
			var actor: Node3D = faces.rows[950 + who].actor
			actor.global_transform.origin += side * 1.3 / 60.0
			actor.step(1 / 60.0)
			one.at.basis = one.at.basis.scaled_local(twin.tall)
			life.crowd.show_people(eye.global_position, [one])
			eye.global_position = at + side * 0.5 + side.cross(Vector3.UP) * -3.2 + Vector3.UP * 1.0
			eye.look_at(at + side * 0.5 + Vector3.UP * 0.85)
			eye.fov = 40.0
			for k in 3: await Capture.draw(self)
			cells.append(shot().get_region(Rect2i(400, 0, 800, 900)))
			faces.clear()
	sheet(cells, 8, "beat.jpg", 0.5)


# --- going up to people

func walk(eye: Camera3D, faces) -> void:
	var life = main.parts.life
	var speed := float(said("--speed", "3.2"))
	# Along the footway with most people on it.
	var from := eye.global_position
	var best := []
	var most := 0
	for one in life.strollers.people:
		if one.at.origin.distance_to(from) > 60.0: continue
		var near: Array = life.strollers.people.filter(func(other): return other.at.origin.distance_to(one.at.origin) < 9.0)
		if near.size() > most:
			most = near.size()
			best = [one, near]
	if not best: return
	var goal: Dictionary = best[0]
	var way: Vector3 = goal.at.basis.z
	eye.global_position = goal.at.origin - way * -30.0 + Vector3.UP * 1.65 + way.cross(Vector3.UP) * 1.2
	if OS.get_cmdline_user_args().has("--behind"): eye.global_position = goal.at.origin - way * 26.0 + Vector3.UP * 1.65 + way.cross(Vector3.UP) * 1.2
	var look: Vector3 = goal.at.origin + Vector3.UP * 1.2
	eye.look_at(look)
	var course: Vector3 = ((goal.at.origin - eye.global_position) * Vector3(1, 0, 1)).normalized()
	await goes(30)
	var strip: Array[Image] = []
	var last: Array = []	# [picture, camera, where everybody was]
	var changes := []	# {id, cells, wait, what}
	var had: Dictionary = faces.rows.duplicate()
	var joined := 0
	var frames := int(float(said("--seconds", "13")) * 30)
	for i in frames:
		eye.global_position += course * speed / 30.0
		eye.global_position.y = lerpf(eye.global_position.y, main.town.footing.floor_height_at(eye.global_position) + 1.65, 0.2) if is_finite(main.town.footing.floor_height_at(eye.global_position)) else eye.global_position.y
		main.walker.body = eye.global_position - Vector3.UP * 1.65
		look = look.lerp(goal.at.origin + Vector3.UP * 1.2 if goal.at.origin.distance_to(eye.global_position) > 3.0 and course.dot(goal.at.origin - eye.global_position) > 0.0 else eye.global_position + course * 10.0, 0.08)
		eye.look_at(look)
		for k in 2:
			life.think(1 / 60.0, eye.global_position)
			main.seen_from(1 / 60.0, eye)
		await Capture.draw(self)
		var image := shot()
		var places := {}
		for one in life.strollers.people + life._guests: places[one.id] = one.at.origin
		var now := [image, eye.global_transform, places]
		for one in changes:
			one.wait += 1
			if one.wait in [2, 6, 15] and places.has(one.id): one.cells.append(cut(now, one.id))
		for id in had.keys() + faces.rows.keys():
			if had.has(id) == faces.rows.has(id) or not places.has(id): continue
			var away: float = places[id].distance_to(eye.global_position)
			var seen: bool = eye.is_position_in_frustum(places[id] + Vector3.UP) and away < 60.0
			joined += 1
			print("%.1f s: %d %s at %.1f m%s" % [i / 30.0, id, "gets a figure" if faces.rows.has(id) else "goes back", away, "" if seen else ", out of sight"])
			if seen and last.size() == 2: changes.append({"id": id, "wait": 0, "cells": [cut(last[0], id), cut(last[1], id), cut(now, id)]})
		had = faces.rows.duplicate()
		last.append(now)
		if last.size() > 2: last.pop_front()
		if i % 15 == 14:
			image = image.duplicate()
			image.resize(800, 450, Image.INTERPOLATE_LANCZOS)
			strip.append(image)
	print("%d changes, %d in sight" % [joined, changes.size()])
	sheet(strip, 4, name_ + "_walk.jpg")
	for k in range(0, changes.size(), 6):
		var cells: Array[Image] = []
		for one in changes.slice(k, k + 6): for n in 6: cells.append(one.cells[n] if n < one.cells.size() else Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGB8))
		sheet(cells, 6, "%s_change_%d.jpg" % [name_, k / 6])


# Somebody out of a picture, 2.4 m of height round them.
func cut(from: Array, id) -> Image:
	var out_ := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGB8)
	if not from[2].has(id): return out_
	var eye: Camera3D = main.camera
	var now := eye.global_transform
	eye.global_transform = from[1]
	var at: Vector3 = from[2][id]
	if not eye.is_position_behind(at + Vector3.UP):
		var a := eye.unproject_position(at + Vector3.DOWN * 0.25)
		var b := eye.unproject_position(at + Vector3.UP * 2.1)
		var high := maxf(absf(a.y - b.y), 20.0)
		var wide := high * CELL.x / CELL.y
		var part: Image = from[0].get_region(Rect2i(Vector2i(int(a.x - wide * 0.5), int(b.y)), Vector2i(int(wide), int(high))))
		if part.get_width() > 4:
			part.resize(CELL.x, CELL.y, Image.INTERPOLATE_CUBIC)
			out_.blit_rect(part, Rect2i(Vector2i.ZERO, CELL), Vector2i.ZERO)
	eye.global_transform = now
	return out_


# --- whoever sits

func seats(eye: Camera3D, faces) -> void:
	var life = main.parts.life
	var all: Array = life._guests.filter(func(one): return said("--clip", one.clip) == one.clip)
	all.sort_custom(func(a, b): return a.at.origin.distance_to(eye.global_position) < b.at.origin.distance_to(eye.global_position))
	print(all.map(func(one): return [one.clip, one.who]))
	var most: int = faces.most
	var cells: Array[Image] = []
	var done := []
	for one in all:
		if done.any(func(at): return at.distance_to(one.at.origin) < 3.0): continue
		done.append(one.at.origin)
		if done.size() > int(said("--tables", "2")): break
		var near: Array = all.filter(func(other): return other.at.origin.distance_to(one.at.origin) < 3.0)
		var middle: Vector3 = near.reduce(func(sum, other): return sum + other.at.origin, Vector3.ZERO) / near.size()
		for turn in 2:
			var out_: Vector3 = (Vector3(one.at.basis.z.x, 0, one.at.basis.z.z) * -1.0).rotated(Vector3.UP, 0.7 + turn * 1.9)
			eye.global_position = middle + out_ * float(said("--from", "3.2")) + Vector3.UP * 1.45
			eye.look_at(middle + Vector3.UP * 0.6)
			main.walker.body = eye.global_position - Vector3.UP * 1.6
			for n in [0, most]:
				faces.most = n
				faces.clear()
				# As if one had just come here.
				faces._eye = Vector3.INF
				await goes(24)
				var image := shot()
				cells.append(image)
				if n: print(near.map(func(other): return [other.clip, other.who, faces.has(other)]))
	sheet(cells, 2, name_ + "_seats%s.jpg" % said("--clip", ""), 0.75)


func meal(eye: Camera3D, faces) -> void:
	for clip in ["low_eat", "sit_eat"]:
		var all: Array = main.parts.life._guests.filter(func(one): return one.clip == clip)
		if all.is_empty():
			# Nobody of this kind sits near this view. Then to the nearest one of the town.
			var far: Array = main.parts.life._company.filter(func(row): return row[0] == clip)
			if far.is_empty(): continue
			var from := eye.global_position
			far.sort_custom(func(a, b): return Vector3(a[1], a[2], a[3]).distance_to(from) < Vector3(b[1], b[2], b[3]).distance_to(from))
			eye.global_position = Vector3(far[0][1], far[0][2] + 1.6, far[0][3] + 1.0)
			main.walker.body = eye.global_position - Vector3.UP * 1.6
			await goes(90)
			all = main.parts.life._guests.filter(func(one): return one.clip == clip)
		all.sort_custom(func(a, b): return a.at.origin.distance_to(eye.global_position) < b.at.origin.distance_to(eye.global_position))
		print(clip, " ", all.size(), " near, ", faces._tables.size() if "_tables" in faces else 0, " low tables")
		if not all: continue
		var one: Dictionary = all[int(said("--which", "0")) % all.size()]
		eye.global_position = one.at.origin + one.at.basis.orthonormalized() * Vector3(1.15, 1.25, -1.75)
		eye.look_at(one.at.origin + one.at.basis.orthonormalized() * Vector3(0, 0.72 if clip == "low_eat" else 0.92, -0.2))
		main.walker.body = eye.global_position - Vector3.UP * 1.6
		faces.clear()
		faces._eye = Vector3.INF
		await goes(90)
		if not faces.has(one):
			print("no figure: ", faces.rows.keys(), " waits ", faces.waits().size())
			continue
		var how: Array = faces.MEALS[clip]
		var row: Dictionary = faces.rows[one.id]
		# What is before them, full and ever less.
		var was := eye.global_transform
		var face: Transform3D = one.at.orthonormalized()
		var high := 0.53 if clip == "low_eat" else 0.84
		eye.global_position = face * Vector3(0.50, high + 0.50, -0.95)
		eye.look_at(face * Vector3(0.03, high, -0.40))
		var less: Array[Image] = []
		for left: float in [1.0, 0.75, 0.5, 0.25, 0.1]:
			if row.has("meal"):
				row.meal.left = left
				row.meal.shows = left
				row.meal.step(row.meal._was, 0.0, null)
				row.meal._look.set_shader_parameter("left", left)
			row.round = -hash(one.id) % int(how[0])
			one.phase = 0.9
			row.phase = 0.9
			await goes(4)
			await Capture.draw(self)
			less.append(shot().get_region(Rect2i(300, 50, 1000, 800)))
		sheet(less, 3, "%s_%s_less.jpg" % [name_, clip], 0.8)
		eye.global_transform = was
		# The last bite before the pause.
		row.round = int(how[0]) - 1 - hash(one.id) % int(how[0])
		one.phase = 0.25
		row.phase = 0.25
		var cells: Array[Image] = []
		for i in 21:
			await Capture.draw(self)
			cells.append(shot().get_region(Rect2i(400, 50, 800, 850)))
			print("%.2f %s" % [row.get("pause", 0.0), row.actor.doing()])
			for k in 5: await goes(12)
		sheet(cells, 7, "%s_%s_meal.jpg" % [name_, clip], 0.5)


# --- whoever rides

func riders(eye: Camera3D, faces) -> void:
	var from := eye.global_position
	var most: int = faces.most
	var cells: Array[Image] = []
	var seen := []
	# The first two are on their way, the others wait at a light.
	for n in int(said("--tables", "4")):
		var one := await _rider(eye, from, n >= 2, seen)
		if not one: continue
		seen.append(one.id)
		for shot_ in [[0, Vector3(-2.6, 1.35, -1.5)], [most, Vector3(-2.6, 1.35, -1.5)], [most, Vector3(-0.9, 1.75, -1.5)], [most, Vector3(1.9, 1.5, 1.7)]]:
			faces.most = shot_[0]
			faces.clear()
			faces._eye = Vector3.INF
			for i in 24:
				rolls(1)
				eye.global_position = one.at.origin + one.at.basis * shot_[1]
				eye.look_at(one.at.origin + Vector3.UP * (1.42 if shot_[1].x == -0.9 else 0.95))
				main.seen_from(1 / 60.0, eye)
				await process_frame
			await Capture.draw(self)
			cells.append(shot())
			print(one.clip, " ", snappedf(one.get("pace", -1.0), 0.1), " m/s, a figure: ", faces.has(one))
	sheet(cells, 4, name_ + "_riders.jpg", 0.5)


# Beside the road, and somebody comes past.
func ride(eye: Camera3D, faces) -> void:
	var from := eye.global_position
	faces.clear()
	var one := await _rider(eye, from, false, [])
	if not one: return
	var ahead: Vector3 = -one.at.basis.z
	eye.global_position = one.at.origin + ahead * 27.0 + ahead.cross(Vector3.UP).normalized() * 3.0 + Vector3.UP * 1.6
	var strip: Array[Image] = []
	for k in 400:
		# Whoever stops at a light first is waited for.
		var near: bool = one.at.origin.distance_to(eye.global_position) < 24.0
		for i in 8:
			rolls(1)
			eye.look_at(one.at.origin + Vector3.UP * 1.1)
			main.seen_from(1 / 60.0, eye)
			if near: await process_frame
		if not near: continue
		await Capture.draw(self)
		strip.append(cut([shot(), eye.global_transform, {0: one.at.origin}], 0))
		if strip.size() == 28: break
	sheet(strip, 14, name_ + "_ride.jpg")


# Somebody who rides near there, or waits, once the street has gone on for a while.
func _rider(eye: Camera3D, from: Vector3, waits: bool, seen: Array) -> Dictionary:
	eye.global_position = from
	for i in 60:
		rolls(12)
		main.seen_from(1 / 60.0, eye)
		await process_frame
		var near: Array = main.parts.life.fleet.riders.filter(func(who): return who.has("seat") and who.clip.begins_with("ride") and who.id not in seen and who.at.origin.distance_to(from) < 90.0)
		# From two looks at them.
		var fit := near.filter(func(who): return who.has("then") and (who.then.distance_to(who.at.origin) < 0.02 if waits else who.then.distance_to(who.at.origin) > 0.8))
		for who in near: who.then = who.at.origin
		fit.sort_custom(func(a, b): return a.at.origin.distance_to(from) < b.at.origin.distance_to(from))
		if fit: return fit[0]
	print("nobody ", "waits" if waits else "rides")
	return {}


# The street goes on, with all that drives in it.
func rolls(n: int) -> void:
	for i in n:
		main.traffic.step(1 / 60.0, main.on_the_road())
		main.parts.life.think(1 / 60.0, main.camera.global_position)


# --- what it costs

func stutter(eye: Camera3D, faces) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	target.size = root.size
	target.scaling_3d_mode = root.scaling_3d_mode
	target.scaling_3d_scale = root.scaling_3d_scale
	var life = main.parts.life
	# By what strangers.gd did in that picture: [pictures, step() alone].
	var sorts := {"nothing": [[], []], "gives or takes a figure": [[], []], "makes somebody ahead": [[], []]}
	var course := -(eye.global_basis.z * Vector3(1, 0, 1)).normalized()
	for turn in 2:
		faces.most = faces.MOST
		faces.clear()
		for i in 700:
			eye.global_position += course * 0.09 * (1.0 if turn == 0 else -1.0)
			var had: Array = faces.rows.keys()
			var t := Time.get_ticks_usec()
			life.think(1 / 60.0, eye.global_position)
			main.seen_from(1 / 60.0, eye)
			await Capture.draw(self)
			var took := (Time.get_ticks_usec() - t) / 1000.0
			if i < 20: continue
			var sort: Array = sorts["gives or takes a figure" if faces.rows.keys() != had else "makes somebody ahead" if faces.made else "nothing"]
			sort[0].append(took)
			sort[1].append(faces.took)
	for what: String in sorts:
		for k in 2:
			var all: Array = sorts[what][k]
			if all.is_empty(): continue
			all.sort()
			print("%s, %s: %d, median %.1f ms, 95 in 100 below %.1f, worst %s" % [what, ["the whole picture", "step() alone"][k], all.size(), all[all.size() / 2], all[int(all.size() * 0.95)], all.slice(-4).map(func(t): return snappedf(t, 0.1))])


func goes(n: int) -> void:
	for i in n:
		main.parts.life.think(1 / 60.0, main.camera.global_position)
		main.seen_from(1 / 60.0, main.camera)
		if i % 3 == 0: await Capture.draw(self)


func shot() -> Image:
	var image := target.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image


func save_jpg(name: String) -> void: shot().save_jpg(out.path_join(name), 0.92)


func sheet(cells: Array[Image], wide: int, name: String, scale := 1.0) -> void:
	if cells.is_empty(): return
	var size := Vector2i(Vector2(cells[0].get_size()) * scale)
	var all := Image.create(size.x * wide, size.y * ceili(cells.size() / float(wide)), false, Image.FORMAT_RGB8)
	for i in cells.size():
		if scale != 1.0: cells[i].resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		all.blit_rect(cells[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % wide, i / wide) * size)
	all.save_jpg(out.path_join(name), 0.92)


func _pace(faces) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	target.size = root.size
	target.scaling_3d_mode = root.scaling_3d_mode
	target.scaling_3d_scale = root.scaling_3d_scale
	var took := {0: [], 3: [], faces.MOST: []}
	for turn in 7:
		for n: int in took:
			faces.most = n
			faces.clear()
			# As if one had just come here: then everybody near changes at once.
			faces._eye = Vector3.INF
			await goes(40)
			var t: Dictionary = await preload("res://addons/anka_world/lab/pace.gd").measure(self, func(): main.seen_from(1 / 60.0, main.camera), 40, 5)
			# The first turn warms up.
			if turn: took[n].append(t.median)
			if turn == 1: print("%d wanted, %d there" % [n, faces.rows.size()])
	for n: int in took:
		took[n].sort()
		print("%d strangers: median %.1f ms, turns %s" % [n, (took[n][2] + took[n][3]) / 2.0, took[n].map(func(t): return snappedf(t, 0.1))])
