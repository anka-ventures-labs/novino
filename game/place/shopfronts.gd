extends RefCounted
## What stands on the paving before each shop, so that it goes with the name above it: tables, stools, parasols and carts before those who sell food and drink, and before
## everybody else what such a shop puts out in Hanoi, or nothing. The town was dressed with an older list of names, and pharmacies had café tables.
##
## The name of a shop comes from one number of its strip in the records of the fronts, row_of() below, as the shaders have it. This asks the same number when the game
## starts, and takes the groups of things from data/shopfronts.json: `trades` says how often which group stands before a trade, `names` the same for a single name, `sets`
## what a group is. Where there is room was found beforehand (data/shopfronts.bin, tests/find_shopfronts.gd). A new name, or another order of the names, needs no new
## dressing of the town. walls.gd calls begin() when the fronts are read and fit() before the engine's finish sets the furniture. In between it is reckoned on another
## thread, so that the start takes no longer. furniture.gd calls plant() when all plants are in.

const Trade := preload("res://addons/anka_world/roadside/trade.gd")
const Threads := preload("res://addons/anka_world/threads.gd")
const Wares := preload("wares.gd")
const Named := preload("named.gd")
const Meal := preload("meal.gd")
const Web := preload("res://web.gd")
const DATA := "res://data/shopfronts"
## Squares of 0.4 m before a shop: so many along the wall and away from it. The first row begins 0.1 m from the wall.
const ACROSS := 13
const DEEP := 8
const SQUARE := 0.4
const ROW := 6
## Everything that this rule sets, and that the dressing of the town set by the old names.
const KINDS := ["table", "chair", "easel", "sunshade", "stand", "crates", "coffee_table", "stool", "cart", "low_table"]
## What others sit round. It is moved together with all who do, or somebody would sit in the table.
const TABLES := ["low_table", "coffee_table", "table"]
## The engine's coffee table for low stools is 0.44 m high, lower than the knees of whoever sits there.
const LARGER := {"coffee_table": 1.25}
## What those do who sit.
const SITS := ["sit", "sit_eat", "low", "low_eat", "low_talk"]
## What comes in the colours of plastic, one for all seats of a shop.
const PLASTIC := ["chair", "stool", "low_table"]
## Own goods, which the engine does not make.
const OWN := ["board", "rail", "flowers", "boxes", "tyres"]
const BESIDE := [0.0, 0.4, -0.4, 0.8, -0.8]

## True, and nothing is changed: to see what the dressing says.
static var idle := false
var how: Dictionary
## Who sits, sells and talks there: [clip, x, y, z, turn], as in data/finish/company.json.
var people: Array = []
## [x, y, z, turn, width along the wall, depth] of each group.
var groups: Array = []
var _plants := {}
var _things := {}
var _taken := {}
## Shops of the story by their old number, and the lights they throw (named.gd).
var _worn := {}
var _spill := []
var _task := -1


static func _short(v: float) -> float: return PackedFloat32Array([v])[0]


## The row in the list of names that a shop wears: anka_row() in front.gdshaderinc, which reckons in 32 bits.
static func row_of(seed_: float, rows: int) -> int:
	var three := _short(seed_ * 3.0)
	return int(_short(_short(_short(three - floorf(three)) * rows) * _short(0.9999)))


## Shops in the ground floor by their strips: a pane or a shutter with a deep room behind it, and a board or the word shop in the name of the kind.
static func shops(fronts) -> PackedInt32Array:
	var sells := PackedByteArray()
	for name in fronts.index.kinds:
		var kind: Dictionary = fronts._styles.kinds[name]
		sells.append(int(not kind.has("body") and float(kind.get("room", 4.5)) > 7.0 and kind.get("back", "glass") in ["glass", "shutter"] and (kind.get("hood_slot", "") == "sign" or "shop" in name or "storefront" in name)))
	var out := PackedInt32Array()
	var r: PackedFloat32Array = fronts._records
	for section in fronts.index.sections:
		for i in range(int(section.strips[0]), int(section.strips[0] + section.strips[1])):
			if sells[int(r[i * 20 + 12])] and r[i * 20 + 7] < 1.0: out.append(i)
	return out


## The foot of the wall under the middle of its pane. X runs along the wall, Z to the street.
static func place(fronts, i: int) -> Transform3D:
	var r: PackedFloat32Array = fronts._records
	var k: int = i * fronts.FIELDS
	var kind: Dictionary = fronts._styles.kinds[fronts.index.kinds[int(r[k + 12])]]
	var middle: float = (float(kind.get("left", 0.0)) + r[k + 16] - float(kind.get("right", 0.0))) * 0.5
	return Transform3D(Basis(Vector3.UP, atan2(r[k + 2], r[k + 10])), Vector3(r[k + 3] + r[k] * middle, 0.0, r[k + 11] + r[k + 8] * middle))


static func square(k: int) -> Vector3: return Vector3((k % ACROSS - (ACROSS - 1) / 2) * SQUARE, 0.0, 0.3 + k / ACROSS * SQUARE)


## The squares under so much ground, as four numbers of 32 bits. Nothing if it reaches further than the squares do.
static func _under(middle: float, from: float, size: Vector2) -> PackedInt64Array:
	var out := PackedInt64Array([0, 0, 0, 0])
	if absf(middle) + size.x * 0.5 > (ACROSS * 0.5 + 0.25) * SQUARE or from + size.y > DEEP * SQUARE + 0.35: return PackedInt64Array()
	for k in ACROSS * DEEP:
		var at := square(k)
		if absf(at.x - middle) < size.x * 0.5 and at.z > from - 0.1 and at.z < from + size.y: out[k >> 5] |= 1 << (k & 31)
	return out


## Who sits and sells before the shops, and the ground that each group takes: by the names if this has put them there, or else as the town was dressed.
static func company(main) -> Dictionary:
	var fronts = main.parts.finish.fronts if main.parts.has("finish") else null
	if fronts and "before" in fronts and fronts.before.how: return {"people": fronts.before.people, "groups": fronts.before.groups}
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/finish/company.json"))


## Finds out what goes with the names. `finish` is the engine's, open and not yet furnished, `fronts` know their records.
func begin(finish, fronts, words: Array) -> void:
	if idle: return
	how = JSON.parse_string(FileAccess.get_file_as_string(DATA + ".json"))
	how.sets = finish.how.things.company.kinds.merged(how.sets, true)
	finish.how.things.low_table = {"style": {"wide": Meal.TABLE.x, "high": Meal.TABLE.y, "deep": Meal.TABLE.z}}
	_worn = Named.wear(fronts, words)
	_spill = finish._things.get("spill", [])
	if Web.threaded(): _task = WorkerThreadPool.add_task(_reckon.bind(fronts, words))
	else: _reckon(fronts, words)


## Puts it out, in place of what the town was dressed with.
func fit(finish) -> void:
	if _task >= 0:
		Threads.finish(_task)
		_task = -1
	elif Web.threaded(): return
	if _things.is_empty() and people.is_empty() and groups.is_empty(): return
	for kind in KINDS + OWN: finish._things[kind] = _things.get(kind, [])
	for kind in _things: if kind not in KINDS + OWN: finish._things[kind] = finish._things.get(kind, []) + _things[kind]
	for kind in OWN: finish.near.add(Wares.make(kind), finish.poses(kind), true, finish._tints(kind, ["ffffff"]))


func _notification(what: int) -> void: if what == NOTIFICATION_PREDELETE and _task >= 0: Threads.finish(_task)


# On another thread: it reads what nobody changes, and writes only what is its own.
func _reckon(fronts, words: Array) -> void:
	var room := FileAccess.get_file_as_bytes(DATA + ".bin").to_int32_array()
	var records: PackedFloat32Array = fronts._records
	if room.is_empty() or room[0] != records.size() / fronts.FIELDS:
		push_warning("The town was dressed anew: run tests/find_shopfronts.gd. Until then nothing stands before its shops.")
		return
	var ways := {}
	for id in how.sets:
		var one: Dictionary = how.sets[id]
		ways[id] = BESIDE.map(func(u): return _under(u, one.get("wall", how.wall), Vector2(one.size[0], one.size[1])))
	var dice := RandomNumberGenerator.new()
	_story(fronts, words, dice)
	var names := words.map(func(word): return how.names.get(word.say, {}).merged({"menu": how.menus.get(word.trade, -1), "sets": how.trades.get(word.trade, {}), "share": how.share.get(word.trade, how.share.other)}))
	for at in range(1, room.size(), ROW):
		var i := room[at]
		# A front that a hall of its own has taken the place of (named.gd, _hollow).
		if records[i * fronts.FIELDS + 16] == 0.0: continue
		var said: Dictionary = names[row_of(records[i * 20 + 19], words.size())]
		dice.seed = i * 7919 + 13
		if dice.randf() > said.share: continue
		var wide := records[i * 20 + 16] * 0.5 + 0.4
		var id := _pick(said.sets, dice, func(set_): return _beside(ways[set_], room, at, how.sets[set_].size[0], wide) >= 0)
		if id == "": continue
		var one: Dictionary = how.sets[id]
		var n := _beside(ways[id], room, at, one.size[0], wide)
		var shop := place(fronts, i)
		shop.origin.y = room[at + 1] / 1000.0
		_put(shop * Transform3D(Basis.IDENTITY, Vector3(BESIDE[n], 0, one.get("wall", how.wall))), one, said, dice)


# What stands at the places of the story, before anything else takes the ground, and the light of their shops on the paving.
func _story(fronts, words: Array, dice: RandomNumberGenerator) -> void:
	for row: Array in _spill:
		var worn: Dictionary = _worn.get(roundi(row[8] * 10000.0), {})
		if worn and worn.at.distance_to(Vector2(row[0], row[2])) < 3.0:
			row[8] = worn.seed
			row[9] = worn.kind
			worn.thrown = true
	for id: String in Named.said():
		var place_: Dictionary = Named.said()[id]
		dice.seed = id.hash()
		for shop: Dictionary in place_.get("shops", []):
			for worn: Dictionary in _worn.values():
				if worn.at != Vector2(shop.at[0], shop.at[1]) or worn.has("thrown") or not shop.has("light"): continue
				var foot := place(fronts, int(shop.strip))
				_things.get_or_add("spill", []).append([foot.origin.x, place_.base, foot.origin.z, foot.basis.get_euler().y, 1.0, shop.light, 1.0, 3.2, worn.seed, worn.kind, worn.palette, 1])
		for row: Dictionary in place_.get("sets", []):
			var one: Dictionary = how.sets[row.set] if row.set is String else row.set
			var said_ := {"menu": row.get("menu", -1), "busy": row.get("busy", how.busy), "there": row.get("there", how.there)}
			_put(Named.frame(fronts, row, row.get("base", place_.get("base", 0.0))), one, said_, dice)


# One of them by lot, among those that have room there. "nothing" always has.
static func _pick(sets: Dictionary, dice: RandomNumberGenerator, fits: Callable) -> String:
	var left := sets.duplicate()
	while left:
		var sum := 0.0
		for id in left: sum += left[id]
		var lot := dice.randf() * sum
		for id: String in left:
			lot -= left[id]
			if lot > 0.0: continue
			if id == "nothing": return ""
			if fits.call(id): return id
			left.erase(id)
			break
		if lot > 0.0: break
	return ""


static func _fits(need: PackedInt64Array, room: PackedInt32Array, at: int) -> bool:
	if need.is_empty(): return false
	for k in 4: if need[k] & room[at + 2 + k] != need[k]: return false
	return true


# The first place beside the middle where it has room and does not reach out before the neighbour, or -1.
static func _beside(ways: Array, room: PackedInt32Array, at: int, size: float, wide: float) -> int:
	for n in BESIDE.size(): if absf(BESIDE[n]) + size * 0.5 <= wide and _fits(ways[n], room, at): return n
	return -1


# A group with its middle at the wall at `foot`, unless that of a neighbour is in the way, as at a corner.
func _put(foot: Transform3D, one: Dictionary, said: Dictionary, dice: RandomNumberGenerator) -> void:
	var ground := {}
	for u in ceili(one.size[0] / 0.5) + 1:
		for v in ceili(one.size[1] / 0.5) + 1:
			var p := foot * Vector3((float(u) / ceili(one.size[0] / 0.5) - 0.5) * one.size[0], 0, float(v) / ceili(one.size[1] / 0.5) * one.size[1])
			ground[Vector2i(roundi(p.x * 2.0), roundi(p.z * 2.0))] = true
	for key in ground: if _taken.has(key): return
	_taken.merge(ground)
	var turn := foot.basis.get_euler().y
	var plastic: String = Trade.TONES[dice.randi() % Trade.TONES.size()]
	# Nothing stands in a line, but a table moves with all who sit round it.
	var tables: Array = one.things.filter(func(row): return row[0] in TABLES).map(func(row): return [Vector2(row[1], row[2]), Vector2(dice.randfn(0.0, 0.04), dice.randfn(0.0, 0.04))])
	var moved := func(row: Array, by: float) -> Vector3:
		var at := Vector2(row[1], row[2])
		for table: Array in tables: if table[0].distance_to(at) < 0.9 and tables.all(func(other): return other[0].distance_to(at) >= table[0].distance_to(at)): return Vector3(at.x + table[1].x, 0, at.y + table[1].y)
		return Vector3(at.x + dice.randfn(0.0, by), 0, at.y + dice.randfn(0.0, by))
	for row: Array in one.things:
		var kind: String = row[0]
		if kind == "easel" and said.menu < 0: continue
		var p: Vector3 = foot * moved.call(row, 0.04)
		var out := [p.x, p.y, p.z, turn + deg_to_rad(row[3] if row.size() > 3 else 0.0) + dice.randfn(0.0, 0.03 if kind in TABLES else 0.09), LARGER.get(kind, 1.0)]
		if kind == "plant":
			# In a tub, as the dressing has them.
			out[4] = dice.randf_range(0.62, 0.85)
			_things.get_or_add("tub", []).append(out)
			_plants.get_or_add(how.plant, PackedFloat32Array()).append_array(PackedFloat32Array([p.x, p.y + 0.42 * out[4], p.z, out[3], out[4]]))
			continue
		if kind in PLASTIC: out.append_array([1.0, 1.0, 1.0, plastic])
		elif kind == "easel": out.append_array([1.0, 1.0, 1.0, "ffffff", said.menu])
		elif how.tones.has(kind): out.append_array([1.0, 1.0, 1.0, how.tones[kind][dice.randi() % how.tones[kind].size()]])
		_things.get_or_add(kind, []).append(out)
	# Every other shop has guests, and the tables of the rest are free. Whoever sells is always there.
	var busy: bool = dice.randf() < said.get("busy", how.busy)
	for row: Array in one.get("people", []):
		var stays: bool = dice.randf() < said.get("there", how.there)
		if row[0] != "serve" and not (busy and stays): continue
		var p: Vector3 = foot * moved.call(row, 0.03)
		people.append([row[0], p.x, p.y, p.z, turn + PI + deg_to_rad(row[3]) + dice.randfn(0.0, 0.06 if row[0] in SITS else 0.12)])
	var middle := foot * Vector3(0, 0, one.size[1] * 0.5)
	groups.append([middle.x, middle.y, middle.z, turn, one.size[0], one.size[1]])


## What grows in the tubs. After the grove has all others, and before anybody looks at it.
func plant(grove) -> void:
	for kind in _plants: grove.plant(kind, _plants[kind])
	_plants.clear()
