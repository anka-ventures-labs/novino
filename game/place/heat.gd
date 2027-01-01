extends RefCounted
## BQL rules for a single player. Witnessing and identification happen in
## the host, which must also check allows_buggy in routing AND steering.

signal conduct_changed(delta: int)
signal campus_warning(event_id: String)

const PURSUIT := "res://addons/anka_world/stealth/pursuit.gd"

var search
var rules: Dictionary
var offences: Dictionary
var zones: Dictionary
var posts: Dictionary
var life: Dictionary
var recognised := false
var _story
var _polygons := {}
var _base_cooling: Dictionary
var _multiplier := 1.0
var _wrecks := []
var _guards_down := 0


func _init(story_adapter = null) -> void:
	_story = story_adapter
	rules = _read("heat")
	_base_cooling = rules.cooling.duplicate()
	offences = _read("offence")
	zones = _read("zones")
	posts = _read("posts")
	life = _read("life")
	for id in zones:
		var polygon := PackedVector2Array()
		for point in zones[id].polygon:
			polygon.append(Vector2(point[0], point[1]))
		_polygons[id] = polygon
		zones[id].id = id
	search = load(PURSUIT).new(rules) if ResourceLoader.exists(PURSUIT) else LocalSearch.new(rules)


func _read(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/novino/%s.json" % id))


func zone_at(pos: Vector2) -> Dictionary:
	for id in _polygons:
		if Geometry2D.is_point_in_polygon(pos, _polygons[id]):
			return zones[id]
	return {}


func allows_buggy(pos: Vector2) -> bool:
	return zone_at(pos).get("allow_buggy", true)


func _cooling(facts: Dictionary) -> void:
	var multiplier := 1.0
	for fact in rules.cooling_multiplier_by_fact:
		if facts.get(fact, false):
			multiplier *= float(rules.cooling_multiplier_by_fact[fact])
	if multiplier == _multiplier:
		return
	_multiplier = multiplier
	for key in _base_cooling:
		rules.cooling[key] = _base_cooling[key] * multiplier


func active_posts(facts: Dictionary) -> Array:
	_cooling(facts)
	var active := []
	for id in posts:
		# The diversion lasts through the crossing. It grants no friendship perk.
		if id == "south_gate" and facts.get("tu_decoy", false) and not facts.get("m15.escorted", false): continue
		if not facts.get(posts[id].get("remove_if", ""), false):
			active.append(id)
	return active


func level() -> int:
	# With a fractional timer, ceil(3 * 119.9 / 119.9) can yield four.
	# Neither the patrol roster nor the fines have a fourth level.
	return mini(3, search.level())


func _sync(outfit: String) -> void:
	# A second offence can inherit that rounded level as the next peak.
	if search._peak > 3: search._peak = 3
	recognised = search._described.get(outfit, 0.0) > 0.0
	if _story != null:
		_story.heat = level()


## Use the table's group.event (or an unambiguous event name). A smash
## is a damaging hit. Only report wreck_car on transition to a total loss.
func report_offence(event_id: String, at: Vector3, witnessed: bool, outfit: String, now_s: float) -> int:
	if not witnessed:
		return level()
	var event := event_id.get_slice(".", event_id.get_slice_count(".") - 1)
	var group := event_id.get_slice(".", 0) if event_id.contains(".") else ""
	if event == "wreck_car" and group in ["", "vehicles"]:
		var spree: Dictionary = offences.vehicles.wreck_spree
		while not _wrecks.is_empty() and now_s - _wrecks.front() > spree.window_seconds:
			_wrecks.pop_front()
		_wrecks.append(now_s)
		if _wrecks.size() > int(spree.count):
			_wrecks.pop_front()
		event = "wreck_spree" if _wrecks.size() >= int(spree.count) else "smash_car"
	elif event == "guard_down" and group in ["", "bql_guards"]:
		_guards_down += 1
		event = "guards_down" if _guards_down >= int(offences.bql_guards.guards_down.count) else "attack"

	var stars := 0
	var seconds := 0.0
	for key in offences:
		if group != "" and group != key:
			continue
		var category: Dictionary = offences[key]
		var rule = category.get(event)
		if not rule is Dictionary or not rule.has("seconds"):
			continue
		var severity := mini(3, int(rule.get("stars", level() + int(rule.get("add_stars", 0)))))
		if severity > stars or (severity == stars and rule.seconds > seconds):
			stars = severity
			seconds = rule.seconds
		if zone_at(Vector2(at.x, at.z)).get("id") == "vinschool":
			if category.has("campus_conduct_delta"):
				var delta := int(category.campus_conduct_delta)
				if _story != null:
					_story.conduct += delta
				conduct_changed.emit(delta)
			if category.get("campus_warning", false):
				campus_warning.emit(event_id)
	if stars > 0:
		search.alert(stars, seconds, outfit, 0)
	_sync(outfit)
	return level()


func tick(dt: float, seen_and_identified: bool, outfit: String, pos: Vector2,
		hidden_cover: bool, facts: Dictionary, exposure := "open") -> void:
	_cooling(facts)
	var cover: String = zone_at(pos).get("cover", "hidden" if hidden_cover else exposure)
	# Native tick(seen) can reset a fully expired timer. A new alert must
	# come from a witnessed offence, never a passing sighting after escape.
	search.tick(dt, seen_and_identified and level() > 0, outfit, cover)
	if level() == 0:
		_guards_down = 0
	_sync(outfit)


func bust(pos: Vector2, story_adapter) -> Dictionary:
	var stars := level()
	if stars == 0:
		return {} # duplicate grab callback
	var school: bool = zone_at(pos).get("id") == "vinschool"
	var fine := 0
	if not school:
		fine = mini(int(life.bql_fines_vnd[str(stars)]), story_adapter.trip.cash)
		story_adapter.trip.cash -= fine
	story_adapter.perform(("hours " + str(life.busted_hours)).split(" "))
	search.capture()
	_guards_down = 0
	_wrecks.clear()
	_sync("")
	story_adapter.heat = 0
	return {"kind": "school" if school else "bql", "fine_vnd": fine,
		"drop_anchor": "vinschool_gate" if school else "sapphire_s1_plaza"}


## Native Pursuit and the older standalone search use the same save shape.
func snapshot() -> Dictionary:
	var data: Dictionary = search.state() if search.has_method("state") else {
		"peak": search._peak, "duration": search._duration, "left": search._left,
		"described": search._described.duplicate(), "outfit": search._outfit, "wanted": search._wanted,
	}
	return data.merged({"recognised": recognised, "wrecks": _wrecks.duplicate(), "guards_down": _guards_down})


func restore(data: Dictionary) -> void:
	if data.is_empty(): return
	if search.has_method("restore"):
		search.restore(data)
	else:
		search._peak = int(data.peak)
		search._duration = data.duration
		search._left = data.left
		search._described = data.described.duplicate()
		search._outfit = data.outfit
		search._wanted = data.wanted
	search._peak = mini(3, search._peak)
	recognised = data.recognised
	_wrecks = data.wrecks.duplicate()
	_guards_down = int(data.guards_down)
	if _story != null:
		_story.heat = level()


## Standalone P0 only. Match the Pursuit calls and save fields above so a
## standalone save can resume under the engine. Retire with the P2 pin.
class LocalSearch:
	var _rules: Dictionary
	var _peak := 0
	var _duration := 0.0
	var _left := 0.0
	var _described := {}
	var _outfit := ""
	var _wanted := 0.0

	func _init(config: Dictionary) -> void:
		_rules = config

	func level() -> int:
		return ceili(_peak * (_left / _duration)) if _left > 0.0 else 0

	func alert(stars: int, seconds: float, outfit := "", chapter := 0) -> void:
		if stars <= 0 or seconds <= 0:
			return
		_peak = maxi(level(), stars)
		_duration = maxf(_left, seconds)
		_left = _duration
		if outfit != "":
			_described[outfit] = _rules.remember_seconds
			if chapter >= _rules.wanted_from:
				_outfit = outfit
				_wanted = _rules.wanted_seconds

	func wanted(outfit: String) -> bool:
		return outfit == _outfit and _wanted > 0 and level() >= _rules.wanted_level

	func tick(dt: float, seen: bool, outfit := "", cover := "") -> void:
		if dt <= 0:
			return
		var elapsed := dt if seen else dt * maxf(0, _rules.cooling.get(cover, 1))
		_left = _duration if seen else maxf(0, _left - elapsed)
		if level() < _rules.wanted_level:
			_wanted = 0
		elif seen and wanted(outfit):
			_wanted = _rules.wanted_seconds
		else:
			_wanted = maxf(0, _wanted - elapsed)
		for id in _described.keys():
			_described[id] = _rules.remember_seconds if seen and id == outfit else _described[id] - elapsed
			if _described[id] <= 0:
				_described.erase(id)

	func evaluate(outfit: String, signs: Array, blend := 0.0) -> Dictionary:
		var active := {}
		for sign_id in signs:
			active[sign_id] = true
		if _described.has(outfit):
			active.recognised = true
		if wanted(outfit):
			active.wanted = true
		var clear := 1.0
		var reason := ""
		var strongest := 0.0
		for id in active:
			var weight := clampf(_rules.weights.get(id, 0), 0, 1)
			clear *= 1 - weight
			if weight > strongest:
				strongest = weight
				reason = id
		var score := 1 - clear
		if strongest < _rules.unmistakable:
			score *= 1 - clampf(blend, 0, 1)
		return {"score": score, "reason": reason}

	func capture() -> void:
		_peak = 0
		_duration = 0
		_left = 0
		_wanted = 0
		_outfit = ""
		_described.clear()
