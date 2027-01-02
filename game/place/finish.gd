extends Node3D
# What makes Ocean Park look lived in: aged ground, fronts with rooms and shops, litter, cloud. Atum World's finish/ puts it together out of data/finish,
# which tools/dress.py makes from a pack and from what was measured here. Trees, palms, hedges and flowers are our own kinds in our own places (data/green.json,
# tools/green.py). --middle or --cheap after -- is the way for weaker hardware.

const Paving := preload("res://addons/anka_world/paving/paving.gd")
const DATA := "res://data/ground/"
const Finish := preload("res://addons/anka_world/finish/finish.gd")
const Walls := preload("walls.gd")
const Garage := preload("garage.gd")
const Turf := preload("turf.gd")
const Tufts := preload("res://addons/anka_world/planting/tufts.gd")
const Shade := preload("shade.gd")
const Pits := preload("pits.gd")
const Web := preload("res://web.gd")
const WebTraffic := preload("web_traffic.gd")
const WebTrim := preload("web_trim.gd")
const WebWalls := preload("web_walls.gd")
## Share of shops that are open, by the hour, and how strong their lamps are by day against the light in the shade outside.
const TRADING := [[0, 0.0], [6, 0.1], [7, 0.6], [8.5, 0.9], [21, 0.9], [22, 0.5], [23, 0.1], [24, 0.0]]
const SHOP_LAMP := 0.8

var main: Node
## What the lights of the towers show today, a name in data/finish.json `shows` or nothing.
var show := ""
var finish := Finish.new()
var fronts: Node3D
var turf := Turf.new()
## How dark it is between houses by day.
var shade := Shade.new()
var _wet := -1.0
## Lawns beyond the blades at one's feet. Not on the cheap level, which has no blades either.
var tufts: Tufts
## What the trees of a street stand in.
var pits := Pits.new()
## Goes where the player's camera goes. The engine asks it which camera its window looks through just now, which in a cutscene or a fight is another one. Given the camera itself, it would
## choose the walls and the mirror for that one all the time.
var seat := Node3D.new()
var _eye := Vector3.INF
var _paint_frame := -1
var _parked_size := Vector3.ZERO


func setup(to: Node) -> void:
	main = to
	turf.setup()
	finish.fronts.free()
	finish.fronts = Walls.new()
	fronts = finish.fronts
	# The boards of schools say what the made-up firms are called (docs/PARODY_SIGNS.md).
	finish.grounds.free()
	finish.grounds = preload("grounds.gd").new()
	if Web.simple():
		finish.grove.free()
		finish.grove = WebTrim.WebGrove.new()
	# Only the cells that the eye can see go to the card. `-- --all-walls` sends every one within reach, to compare.
	main.camera.add_child(seat)
	fronts.watched = seat
	fronts.sparing = not OS.get_cmdline_user_args().has("--all-walls")
	# Walls and panes as two programs. `-- --whole-walls` leaves them in one, to compare.
	fronts.apart = not OS.get_cmdline_user_args().has("--whole-walls")
	fronts.fitted = not OS.get_cmdline_user_args().has("--cheap")
	# What people have on their balconies also past 62 m. `-- --bare-walls` leaves it out, to compare.
	fronts.lived = not (OS.get_cmdline_user_args().has("--cheap") or OS.get_cmdline_user_args().has("--bare-walls"))
	# Shops are lit rooms behind clear glass by day too, paint ages in large fields, panes mirror neither what houses hide nor lamps that stand for paving, guests move, and a strip of light is no
	# white bar for who stands before it.
	for what in ["shops", "weathered_paint", "dull_glass", "occlude_panes", "living_guests", "calm_strips"]: fronts.set(what, true)
	# Most shops here have plain white walls and an air conditioner over the shelves. Brick with pictures is for cafés and noodle shops, not for everybody.
	fronts.upper_walls = {"books": "plain", "clothes": "plain"}
	add_child(finish)
	finish.cheap = OS.get_cmdline_user_args().has("--cheap")
	finish.middle = OS.get_cmdline_user_args().has("--middle") or (Web.simple() and not finish.cheap and not OS.get_cmdline_user_args().has("--full"))
	# Without white spots before every leaf on a wet road. An engine without that draws them as before.
	# Only needed where SSR is active (off in Compatibility/WebGL 2, where it otherwise compiles a duplicate ware shader).
	finish.set("litter_last", not Web.simple() and not OS.get_cmdline_user_args().has("--litter-first"))
	# A plant that gets another's number on the card loses what MetalFX had gathered of it. Keeping the numbers costs more in every picture than it mends (docs/PLACE_LIGHT.md), so it is only there to be tried.
	finish.set("steady_plants", OS.get_cmdline_user_args().has("--plants-kept"))
	# A film of rain lies on the whole of a street, and only the full level draws the town a second time for what is mirrored in it (ground.gd).
	finish.paving.wet_film = true
	finish.paving.mirror = not finish.cheap and not finish.middle
	turf.ground(finish.paving)
	finish.still = shade.still
	if not finish.open("res://data/finish", "res://assets/finish"):
		push_error("No data/finish. Run tools/dress.py")
		return
	# Contact shade besides the light that walls throw at each other: dear, so on the full level only.
	if not finish.cheap and not finish.middle: finish.depth = "both"
	var said: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/finish.json"))
	# What this place says of the night counts at once, without dressing the whole town again.
	finish.how.night.merge(said.over.night, true)
	# So do the names of the shops. The engine takes 96 at the most (fronts/boards.gd, MOST).
	finish.how.walls.signs = said.over.walls.signs
	# So do the finishes of the ground, and how the parts of fronts are built. Which part stands where is baked.
	_over(finish.how.ground.rows, said.over.ground.rows)
	for what in ["kinds", "palettes"]: _over(finish.how.walls[what], said.over.walls[what])
	# And how old and how wet the town is. A paint that names no age takes that of `base`, and the engine's 0.15 if that has none.
	for what in ["weather", "mended"]: finish.how.walls[what] = said.over.walls[what]
	for name: String in finish.how.walls.palettes:
		var paint: Dictionary = finish.how.walls.palettes[name]
		if paint.has("age") or not paint.has("like"): paint.age = minf(paint.get("age", 0.15) + said.over.walls.years, 1.0)
	_paint(finish.how.walls.palettes, said.over.walls.paint)
	if finish.how.has("grounds"): _over(finish.how.grounds.looks, said.over.grounds.looks)
	for look: Dictionary in finish.how.get("grounds", {}).get("looks", {}).values():
		for part: Dictionary in [look, look.get("panel", {})]:
			for key in ["tone", "cap"]: if part.get(key) is String: part[key] = _white(Color(part[key]), said.over.walls.paint.white)
	# A board without a word on it looks unfinished, so each says what is sold there, in the words of data/finish.json.
	for kind: Dictionary in finish.how.walls.kinds.values(): if kind.get("hood_slot", "") == "sign": kind.signs = 1.0
	# A shop without a board is a shop too.
	for name: String in finish.how.walls.kinds: if name.contains("shop") or name.contains("storefront"): finish.how.walls.kinds[name].lit = maxf(finish.how.walls.kinds[name].get("lit", 0.0), 1.4)
	Garage.opened(finish.how.walls.kinds)
	_beside()
	if Web.simple(): WebWalls.prepare_fronts(fronts)
	finish.dress(main.town)
	if finish.middle and DisplayServer.get_name() != "headless" and not Web.in_browser(): _occlude()
	carve(1.0)
	if Web.simple(): WebWalls.trim_finish(self)
	_guests()
	turf.lay()
	# In an alley without lamps the shops are the only light there is, and its paving lies higher than their door sills.
	for row in [["reach", 2.3], ["lift", 0.05], ["strength", 0.4]]: finish._spill.set_shader_parameter("anka_spill_" + row[0], row[1])
	_put_on(said.get("shows", {}))
	mow()
	finish.sky(main.rig)
	add_child(pits)
	pits.setup(finish)
	add_child(shade)
	shade.setup(main)
	if Web.simple(): WebTraffic.setup_mirror(self)


# The sun already has a low-detail wall half a metre inside each front. Let Godot use it to hide what stands behind the house too.
# Leave out the sections with an open garage or the lobby. Their shadow walls would close the openings when seen from either side.
func _occlude() -> void:
	var open: Array[AABB] = []
	var kinds: Array = fronts.index.kinds
	var gaps := [kinds.find("techno shop"), kinds.find("techno foot"), kinds.find("g open"), kinds.find("g band")]
	var records: PackedFloat32Array = fronts._records
	for section in fronts.index.sections:
		for i in range(int(section.strips[0]), int(section.strips[0] + section.strips[1])):
			if int(records[i * fronts.FIELDS + 12]) in gaps:
				open.append(AABB(main.vector(section.low), Vector3.ZERO).expand(main.vector(section.high)))
				break
	for wall: MeshInstance3D in fronts._boxes:
		var arrays := wall.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for room in open:
			if not room.intersects(wall.get_aabb()): continue
			for i in range(faces.size() - 6, -1, -6):
				if room.intersects_segment(points[faces[i]], points[faces[i + 2]]) != null:
					for j in 6: faces.remove_at(i)
		if faces.is_empty(): continue
		var shape := ArrayOccluder3D.new()
		shape.set_arrays(points, faces)
		var node := OccluderInstance3D.new()
		node.occluder = shape
		wall.add_child(node)
	get_viewport().use_occlusion_culling = true


# White paint outdoors gives back six to seven tenths of the light. At the nine tenths of a colour card every sunlit front was as light as the picture goes, and neither an edge nor the next
# house could be told from it. And of the three tins that a front may be painted from, the second has greyed and the third yellowed by as much as one sees.
func _paint(palettes: Dictionary, how: Dictionary) -> void:
	for name: String in palettes:
		var paint: Dictionary = palettes[name]
		var tin: Array = how.tins.get(name.get_slice(" ", name.get_slice_count(" ") - 1), [1.0, 1.0, 1.0])
		for slot in ["wall", "trim", "accent", "base"]:
			if not paint.has(slot): continue
			paint[slot] = [_white(Color(paint[slot][0]), how.white, tin), paint[slot][1]]


static func _white(tone: Color, white: float, tin := [1.0, 1.0, 1.0]) -> String:
	var c := tone.srgb_to_linear()
	var much := lerpf(1.0, white, smoothstep(0.3, 0.6, c.get_luminance()))
	return "#" + Color(c.r * much * tin[0], c.g * much * tin[1], c.b * much * tin[2]).linear_to_srgb().to_html(false)


# How far the neighbours of each strip of wall stand out before it, tools/relief.sh. An engine without that leaves walls far off as they were.
func _beside() -> void:
	if not "beside" in fronts or finish.cheap: return
	fronts.beside = FileAccess.get_file_as_bytes("res://data/beside.bin").decompress_dynamic(4 << 20, FileAccess.COMPRESSION_GZIP)


## Thin shadows, worn edges and uneven plaster on walls, and windows that people have dressed as they like. 0 is the wall and the window as they were.
func carve(much: float, windows := much) -> void:
	if not fronts.has_method("carved") or finish.cheap: return
	fronts.carved(much, "plaster")
	fronts.homely(windows, windows)


# Our own public company behind the panes of cafés, restaurants, salons and clinics, tools/people/guests.py. An engine without that leaves its coarse crowd there.
func _guests() -> void:
	if not fronts.has_method("guests") or finish.cheap: return
	fronts.guests("res://assets/cast/guests")


static func _over(rows: Dictionary, said: Dictionary) -> void:
	for key in said:
		if said[key] is Dictionary and rows.get(key) is Dictionary: _over(rows[key], said[key])
		else: rows[key] = said[key]


## Blades at one's feet, wherever tools/green.py says lawn or weeds.
func mow() -> void:
	if finish.cheap: return
	var at: Array = JSON.parse_string(FileAccess.get_file_as_string(DATA + "plants.json")).town.near
	var tones: Dictionary = finish.how.ground.rows.grass
	add_child(finish.lawn)
	var budget := Web.outdoor_budget()
	var lawn_cfg := {"ground": main.town.plan.kerb, "low": Finish.colour(tones.low), "high": Finish.colour(tones.high), "turf": "res://assets/plants/street", "drift": Paving.drift_of(tones), "radius": 9.0 if finish.middle else 12.0, "lush": true}.merged(finish.drifting())
	if not budget.is_empty():
		lawn_cfg.radius = float(budget.get("lawn_radius", lawn_cfg.radius))
		lawn_cfg.spacing = float(budget.get("lawn_spacing", 0.08))
	finish.lawn.setup(_without_courts(Paving.map(DATA + "lawn.bin"), at), Vector4(at[0], at[1], at[2], at[3]), lawn_cfg)
	tufts = Tufts.new()
	add_child(tufts)
	# A little higher and broader than the engine has them: with those, no blade could be told from the next from some five metres on.
	var rings: Array = budget.get("tuft_rings", []) if not budget.is_empty() else []
	if rings.is_empty():
		rings = Tufts.DEFAULT_RINGS.map(func(ring): return ring.merged({"tall": ring.tall * 1.4, "blade": ring.blade * 1.4}, true))
	tufts.setup(finish.lawn.material, rings)
	for look in tufts.looks:
		if finish.still: finish.still.bind(look)
	turf.tufts = tufts
	turf.hedges(finish.grove)


## Nothing grows on a playing field, whatever the map under it says.
func _without_courts(map: ImageTexture, town: Array) -> ImageTexture:
	var image := map.get_image()
	turf.clear(image)
	var metres := Vector2(town[2], town[3]) / Vector2(image.get_size())
	var whole := Rect2i(Vector2i.ZERO, image.get_size())
	var bare := Color(0, 0, 0, 1)
	for row: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(DATA + "set.json")).courts:
		var middle := Vector2(row.at[0], row.at[2])
		var half := Vector2(row.size[0], row.size[1]) * 0.5 + metres * 0.5
		var reach := Vector2.ONE * half.length()
		var from := Vector2i((middle - reach - Vector2(town[0], town[1])) / metres)
		var box := Rect2i(from, Vector2i(reach * 2.0 / metres) + Vector2i.ONE).intersection(whole)
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var p := (Vector2(town[0], town[1]) + (Vector2(x, y) + Vector2.ONE * 0.5) * metres - middle).rotated(row.turn).abs()
				if p.x < half.x and p.y < half.y: image.set_pixel(x, y, bare)
	# Nor under the stone between the columns of VinUni.
	preload("colonnade.gd").bare(image, town)
	return ImageTexture.create_from_image(image)


## Holidays have colours of their own: `-- --show NAME`, or by the date.
func _put_on(shows: Dictionary) -> void:
	var args := OS.get_cmdline_user_args()
	var today := Time.get_date_string_from_system().substr(5)
	for name in shows:
		if not shows[name] is Dictionary: continue
		if args.has("--show") and args[args.find("--show") + 1] == name or not args.has("--show") and shows[name].days.has(today): show = name
	if not show: return
	var paint: ImageTexture = fronts._solid.get_shader_parameter("anka_front_paint")
	var image := paint.get_image()
	for style in shows[show].palettes:
		# A paint comes in several tins, "techno", "techno/1" and so on.
		for row in fronts.index.palettes.size():
			var tin: String = fronts.index.palettes[row]
			if tin != style and not (tin.begins_with(style) and tin.trim_prefix(style).strip_edges().trim_prefix("/").trim_prefix("~").trim_prefix("#").is_valid_int()): continue
			for slot in shows[show].palettes[style]:
				var said: Array = shows[show].palettes[style][slot]
				var c := Color(said[0]).srgb_to_linear()
				c.a = said[1]
				image.set_pixel(fronts.Cells.SLOTS[slot], row, c)
	fronts.tell("anka_front_paint", ImageTexture.create_from_image(image))


## How far the lights on the outside of towers are up, by the hour.
func show_now() -> float: return Finish.between(finish.how.night.show, main.hour) if finish.how else 0.0


## The share of shops that are open.
func trading() -> float: return Finish.between(TRADING, main.hour)


func step(dt: float, eye: Vector3) -> void:
	if finish.how.is_empty(): return
	if dt > 0.0: turf.rides(eye.distance_to(_eye) / dt)
	if Web.simple(): WebTraffic.step_mirror(self, eye)
	elif finish.middle and finish.mirror: _paint_at_speed(eye)
	_eye = eye
	_soak()
	finish.follow(eye)
	if tufts: tufts.update(eye)


# Moving a ReflectionProbe, even without asking for an update, makes Godot draw all six faces.
# Keep the rider inside the blend boundary until the next picture. Rear-view cameras run independently.
func _paint_at_speed(eye: Vector3) -> void:
	var probe = finish.mirror
	var ride = main.ride
	var riding := _paint_frame >= 0
	var driven: bool = ride and ride.seated and main.camera.current and not main.capturing
	var fast: bool = driven and absf(ride.driver.speed()) > (3.5 if riding else 4.0)
	if not fast and not riding: return
	var frame := Engine.get_frames_drawn()
	# A whole roof shows a change of street clearly. Refresh sooner there, especially at a sun boundary.
	var roof: bool = fast and not ride.bike and ride.outside
	var limit := 8.0 if roof else 40.0
	var cut: bool = driven and (ride._cut or eye.distance_to(_eye) >= 8.0)
	# ground._shaded marks the light stale in the shade of buildings.
	if roof and probe._light < 0.0: cut = true
	if fast and riding and not cut and frame - _paint_frame < 150 and ride.car.global_position.distance_to(probe.global_position) < limit:
		# about() still consumes the offers. It decrements _rest before checking it.
		probe._rest = maxi(probe._rest, 2)
		return
	if fast and not riding: _parked_size = probe.size
	var area := Vector3(96.0, 16.0, 96.0) if fast and not roof else _parked_size
	if probe.size != area:
		probe.size = area
		probe._there.aabb = AABB(-probe.size * 0.5, probe.size)
	_paint_frame = frame if fast else -1
	# The offers belong to the preceding frame, possibly on the other side of town.
	probe._spots.clear()
	if driven:
		# A scooter’s roof height puts the capture inside the rider. Clear the helmet as well.
		var height: float = 2.1 if ride.bike else ride.car.sheet.size[2] + 0.15
		probe.offer(ride.car.global_position + Vector3.UP * height)
	probe._rest = 0
	probe._at = Vector3.INF


func _soak() -> void:
	finish.weather(main.wet)
	if _wet == main.wet.amount: return
	_wet = main.wet.amount
	# What lies and stands on a pavement gets wet with it. Dry leaves and paper were the brightest spots of a wet street at night.
	for look in [finish.ware, finish.fallen]: look.set_shader_parameter("wet", _wet)


func fill(eye: Vector3) -> void:
	if finish.how.is_empty(): return
	_soak()
	finish.fill(eye)
	if tufts: tufts.update(eye)


func lit(sun: float) -> void:
	if finish.how.is_empty(): return
	if Web.simple(): WebWalls.trim_late(main)
	finish.light(main.rig, main.hour)
	# Under a warm lamp all grass turned to mustard. As furniture.gd turns the lamps on, it keeps its green.
	var lamps := smoothstep(0.03, -0.06, sun)
	finish.paving.set_lamplit(lamps)
	finish.lawn.set_lamplit(lamps)
	if tufts: tufts.set_lamplit(lamps)
	shade.lit()
	# Shops burn their lamps while they are open. By day the camera stands less open than at night, and so they look a good deal weaker than the street.
	var outside: Vector3 = main.rig.sky_light() + main.rig.sun_light() * 0.15 * maxf(main.rig.sun_direction.y, 0.0)
	fronts.trading(trading(), SHOP_LAMP * outside.y * main.rig.day)
