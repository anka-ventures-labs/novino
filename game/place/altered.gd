extends RefCounted
## The vehicles of the engine bear real names. Novino drives altered ones of its own, under new ids (OR-23, docs/ALTERED_VEHICLES.md). data/novino/vehicles.json is
## the one table from old to new. Pinned data of the place (life.json, driving.json) and games saved before the change still say the old ids: whoever reads them asks here.
##
##   data = Altered.all(JSON.parse_string(...))           # every id and every path to a folder in it
##   Altered.ours(folder.get_file())                      # one of VeryFast's, not another maker's

const TABLE := "res://data/novino/vehicles.json"
const NAMES := "res://data/novino/names.json"
const MAKER := "veryfast_"

static var _ids := {}
static var _names := {}


static func ids() -> Dictionary:
	if _ids.is_empty():
		var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
		_ids = table.cars.merged(table.bikes).merged(table.signs)
	return _ids


## The new id of an old one, or a path whose last folder is one. Everything else comes back as it is.
static func id(old: String) -> String:
	var last := old.get_file()
	return old if not ids().has(last) else old.trim_suffix(last) + _ids[last]


## A copy of whatever data, with the new ids in the place of the old ones, as keys too. What holds none is given back itself.
static func all(what: Variant) -> Variant:
	if what is String: return id(what)
	if what is Array and not what.is_typed():
		var out: Array = what.map(func(one): return all(one))
		for i in out.size(): if not is_same(out[i], what[i]): return out
		return what
	if what is Dictionary:
		var out := {}
		var same := true
		for key in what:
			var new_key = id(key) if key is String else key
			out[new_key] = all(what[key])
			same = same and is_same(new_key, key) and is_same(out[new_key], what[key])
		return what if same else out
	return what


static func ours(name: String) -> bool: return name.begins_with(MAKER)


## What its maker calls it, from Neon's table, or nothing. The same in every language.
static func called(folder: String) -> String:
	if _names.is_empty():
		var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(NAMES)).vehicles_by_id
		for old: String in ids():
			var row = rows.get(old.trim_prefix("vinfast_").trim_suffix("_taxi"))
			if row: _names[_ids[old]] = row.en
	return _names.get(folder.get_file(), "")
