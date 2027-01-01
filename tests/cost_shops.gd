extends "res://tests/jump_place.gd"
# What the things and guests before the shops cost in a frame, as the town was dressed against place/shopfronts.gd. The machine is never quiet, and two openings of the town differ by more
# than all of this costs. So both lie ready in one opening, and blocks of 34 pictures show them by turns, there and back: dressed, new, and empty, which is new without its guests.
#   sh tools/mac.sh draw OUT tests/cost_shops.gd -- --middle [--rounds 4] [--views s1-row-day,haiau-row-day] [--file place_views.json]
# Milliseconds of the middle picture of each block without its first 14, their mean for each side, and the mean difference to dressed with its error. Plants in tubs stay, and the writing on menus is left out.

const Shopfronts := preload("res://place/shopfronts.gd")
const Wares := preload("res://place/wares.gd")
const Gather := preload("res://addons/anka_world/roadside/gather.gd")


func run() -> void:
	var views := {}
	for view in JSON.parse_string(FileAccess.get_file_as_string("res://tests/" + said("--file", "shop_views.json"))).views: views[view.id] = view
	await stage()
	var finish = main.parts.finish.finish
	var life = main.parts.life
	var guests := {"new": life._company, "empty": [], "dressed": JSON.parse_string(FileAccess.get_file_as_string("res://data/finish/company.json")).people}
	var things: Dictionary = finish._things
	var old: Dictionary = things.duplicate()
	old.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/finish/things.json")), true)
	for kind in Shopfronts.OWN: old[kind] = []
	var sides := {}
	# What is not before shops stays where it is. The rest comes out of it, and lies in squares of its own.
	var mine := {}
	for kind in Shopfronts.KINDS + Shopfronts.OWN: for pose: Transform3D in finish.poses(kind): mine[pose.origin] = true
	for node in finish.get_children(): if ["sunshades", "heaps", "menus"].any(func(title): return title in str(node.name)): node.visible = false
	finish.how.things.company.menus = []
	for side in ["dressed", "new"]:
		finish._things = {}
		for kind in Shopfronts.KINDS + Shopfronts.OWN: finish._things[kind] = (old if side == "dressed" else things).get(kind, [])
		var all = finish.near
		var it := Gather.new()
		finish.near = it
		it.look = all.look
		it.reach = all.reach
		var holder := Node3D.new()
		finish.add_child(holder)
		holder.add_child(it)
		var before: int = finish.get_child_count()
		finish._trade(it.reach / 75.0)
		for node in finish.get_children().slice(before): node.reparent(holder)
		for kind in Shopfronts.OWN: it.add(Wares.make(kind), finish.poses(kind), true, finish._tints(kind, ["ffffff"]))
		finish.near = all
		sides[side] = [holder, it]
	sides.empty = sides.new
	finish._things = things
	for key in finish.near._cells: finish.near._cells[key] = finish.near._cells[key].filter(func(row): return not mine.has(row[1].origin))
	for key in finish.near._here.keys():
		finish.near._here[key].free()
		finish.near._here.erase(key)
	finish.near._from = Vector3.INF
	for id in said("--views", "s1-row-day,haiau-row-day,village-row-day").split(","):
		main.show_view(views[id])
		for side in sides: sides[side][1].fill(main.camera.global_position)
		for i in 60: await one()
		var ms := {"dressed": [], "new": [], "empty": []}
		var note := {}
		var apart := {"new": [], "empty": []}
		for round in int(said("--rounds", "4")):
			for side: String in ["dressed", "new", "empty", "empty", "new", "dressed"]:
				for other in sides: sides[other][0].visible = sides[other] == sides[side]
				if life._company != guests[side]:
					life._company = guests[side]
					life._asked = Vector3.INF
				var times := []
				for i in 34:
					var from := Time.get_ticks_usec()
					await one()
					if i >= 14: times.append((Time.get_ticks_usec() - from) / 1000.0)
				times.sort()
				ms[side].append(times[10])
				note[side] = [life._guests.size(), [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW].map(func(kind): return RenderingServer.viewport_get_render_info(target.get_viewport_rid(), kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))]
			for side in apart: apart[side].append((ms[side][-1] + ms[side][-2] - ms.dressed[-1] - ms.dressed[-2]) * 0.5)
		var mean := func(list: Array) -> float: return list.reduce(func(a, b): return a + b, 0.0) / list.size()
		var out := "%s: dressed %.1f ms" % [id, mean.call(ms.dressed)]
		for side in apart:
			var middle: float = mean.call(apart[side])
			var error := sqrt(mean.call(apart[side].map(func(a): return pow(a - middle, 2.0))) / maxf(apart[side].size() - 1.0, 1.0))
			out += ", %s %+.2f +- %.2f" % [side, middle, error]
		print(out, "; guests within 70 m and triangles, seen and in shadows: ", note)
	quit()


func one() -> void:
	step()
	await process_frame
	RenderingServer.force_draw(false)
