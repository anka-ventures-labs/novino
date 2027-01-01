extends SceneTree
## Where before each shop of the town there is room for tables, crates or plants. The names decide what is put there, when the game starts (place/shopfronts.gd). This
## finds only the room, which takes too long for a start, and has to run again when the town was dressed anew:
##   sh tools/mac.sh test tests/find_shopfronts.gd > out/room.txt && python3 tools/shopfronts.py out/room.txt
##
## A row for each shop: its strip in the records of the fronts, how high the pavement lies in millimetres, and 13 by 8 squares of 0.4 m, a bit for each that is free.
## They begin at the wall and lie on both sides of the middle of the pane. Free is paving where nobody else is: no house, road, lawn or water, no lamp, trunk, plant,
## bench or bay with a car or scooter, no line on which people walk, no ground of a cutscene or a fight and no place where somebody of the story stands.

const Shopfronts := preload("res://place/shopfronts.gd")
const Paving := preload("res://addons/anka_world/paving/paving.gd")
const PAVED := ["pavement", "path", "ground"]
const SIDE := 4.0
var main: Node3D
var foot
var taken := {}
var lies: PackedByteArray
var across := 0
var frame: Array


func _initialize() -> void: run.call_deferred()


func take(x: float, z: float, room: float) -> void:
	for i in range(floori((x - room) / SIDE), floori((x + room) / SIDE) + 1):
		for j in range(floori((z - room) / SIDE), floori((z + room) / SIDE) + 1): taken.get_or_add(Vector2i(i, j), []).append(Vector3(x, z, room))


func lies_at(p: Vector2) -> String:
	var q := Vector2i(((p - Vector2(frame[0], frame[1])) / Vector2(frame[2], frame[3]) * Vector2(across, lies.size() / across)).floor())
	return Paving.LIES[lies[q.y * across + q.x]] if q.x >= 0 and q.y >= 0 and q.x < across and q.y * across < lies.size() else ""


func open(p: Vector2, y: float, near_wall: bool) -> bool:
	var there := lies_at(p)
	# The squares of that map are half a metre wide and take the foot of a wall for the house.
	if there not in PAVED and not (near_wall and there == "house"): return false
	for one: Vector3 in taken.get(Vector2i((p / SIDE).floor()), []):
		if Vector2(one.x, one.y).distance_to(p) < one.z: return false
	return foot.room(Vector3(p.x, y, p.y), 0.2)


func run() -> void:
	# Not before what the rule has put there itself.
	Shopfronts.idle = true
	main = load("res://main.tscn").instantiate()
	main.saves = "user://test-shopfronts"
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	foot = main.town.footing
	foot.blocks.clear()
	foot.sort_blocks()
	var finish = main.parts.finish.finish
	var map: Image = Paving.lies("res://data/finish").get_image()
	lies = map.get_data()
	across = map.get_width()
	frame = finish.book.maps.town
	var life = main.parts.life
	for row in life._stands: for u in [-0.65, 0.0, 0.65]: take(row[0] + sin(row[3]) * u, row[2] + cos(row[3]) * u, 0.55)
	for car in life._lot: for u in [-1.9, -0.9, 0.0, 0.9, 1.9]: take(car.at.origin.x + car.at.basis.z.x * u, car.at.origin.z + car.at.basis.z.z * u, 1.25)
	for pair in [["gate", 1.4], ["tub", 0.5], ["stakes", 0.5], ["rack", 1.0], ["bench", 1.0], ["porch", 1.5], ["flagpole", 0.6], ["bollard", 0.4]]:
		for row in finish._things.get(pair[0], []): take(row[0], row[2], pair[1])
	for part in finish.grove._cells.values(): for at in part[0]: take(at.x, at.z, 0.55)
	for one in life.strollers.lines:
		for i in range(1, one.p.size()):
			var steps := maxi(1, ceili(one.p[i].distance_to(one.p[i - 1]) / 0.5))
			for k in steps + 1: take(lerpf(one.p[i - 1].x, one.p[i].x, float(k) / steps), lerpf(one.p[i - 1].y, one.p[i].y, float(k) / steps), 0.6)
	var read := func(file): return JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))
	for row in read.call("novino/stages.json").values():
		take(row.stage[0], row.stage[1], 5.0)
		take(row.fight[0], row.fight[1], row.fight[2])
	for row in read.call("novino/posts.json").values(): take(row.at[0], row.at[1], 2.5)
	for row in read.call("novino/anchors.json").values(): take(row.at[0], row.at[1], 3.0)
	for row in read.call("people.json").rows: take(row.at[0], row.at[1], 1.0)
	for row in read.call("stops.json").stops: take(row.at[0], row.at[1], 3.0)
	var fronts = main.parts.finish.fronts
	var shops: Array = Shopfronts.shops(fronts)
	var out := PackedInt32Array([fronts._records.size() / fronts.FIELDS])
	var some := 0
	for i: int in shops:
		var shop: Transform3D = Shopfronts.place(fronts, i)
		var before := shop * Vector3(0, 0, 1.1)
		var y: float = foot.floor_height_at(before)
		if is_nan(y): continue
		var bits := PackedInt32Array([0, 0, 0, 0])
		var count := 0
		for k in Shopfronts.ACROSS * Shopfronts.DEEP:
			var at := shop * Shopfronts.square(k)
			if not open(Vector2(at.x, at.z), y, k < Shopfronts.ACROSS * 2): continue
			bits[k >> 5] |= 1 << (k & 31)
			count += 1
		if count < 6: continue
		some += 1
		out.append_array(PackedInt32Array([i, roundi(y * 1000.0)]) + bits)
	print("%d shops, %d of them with some room" % [shops.size(), some])
	var text := Marshalls.raw_to_base64(out.to_byte_array())
	for i in range(0, text.length(), 4000): print("ROOM ", text.substr(i, 4000))
	quit()
