extends RefCounted
## What can be done where the player stands: one key, one label, one thing at a time. Missions, lessons, jobs, dates and shops all offer theirs here.
##
##   spots.offer("m3.bag", at, 1.8, "hud.prompt.take_bag", _take_bag)
##   spots.offer("linh.date", actor, 2.2, "hud.prompt.sit_with", _sit, {"who": "Linh"})      a node is followed
##   spots.drop("m3.bag")          spots.clear("m3.")

const FLAT := Vector3(1, 0, 1)
var rows := {}


## `more.car` is "only" for what is done from the seat, or "also". Otherwise the player has to be on foot. `more.first` puts it before others in reach.
func offer(id: String, at, radius: float, label, does: Callable, vars := {}, more := {}) -> void:
	rows[id] = {"id": id, "at": at, "radius": radius, "label": label, "does": does, "vars": vars, "car": more.get("car", "no"), "first": more.get("first", false)}


func drop(id: String) -> void: rows.erase(id)


func clear(prefix := "") -> void:
	for id in rows.keys(): if prefix == "" or id.begins_with(prefix): rows.erase(id)


func near(at: Vector3, seated := false) -> Dictionary:
	var best := {}
	var least := INF
	for id in rows.keys():
		var row: Dictionary = rows[id]
		if not row.at is Vector3 and not is_instance_valid(row.at):
			rows.erase(id)
			continue
		if row.car == "no" and seated or row.car == "only" and not seated: continue
		var there: Vector3 = row.at if row.at is Vector3 else row.at.global_position
		var gap := ((there - at) * FLAT).length()
		if gap > row.radius: continue
		if row.first: gap -= 100.0
		if gap < least:
			least = gap
			best = row
	return best


## Does what is nearest. False if there is nothing.
func use(at: Vector3, seated := false) -> bool:
	var row := near(at, seated)
	if not row: return false
	row.does.call()
	return true
