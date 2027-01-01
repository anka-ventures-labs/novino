extends RefCounted
## One search. Feed the same sighting to the timer and to the display.
var _rules: Dictionary
var _peak := 0
var _duration := 0.0
var _left := 0.0
var _described := {}
var _outfit := ""
var _wanted := 0.0


func _init(rules: Dictionary) -> void:
	_rules = rules


func level() -> int:
	return ceili(_peak * _left / _duration) if _left > 0.0 else 0


func alert(stars: int, seconds: float, outfit := "", chapter := 0) -> void:
	if stars <= 0 or seconds <= 0.0: return
	_peak = maxi(stars, level())
	_duration = maxf(seconds, _left)
	_left = _duration
	if outfit == "": return
	_described[outfit] = float(_rules.get("remember_seconds", 0))
	if chapter >= int(_rules.get("wanted_from", 0)):
		_outfit = outfit
		_wanted = float(_rules.get("wanted_seconds", 0))


func wanted(outfit: String) -> bool:
	return _wanted > 0 and outfit == _outfit and level() >= int(_rules.get("wanted_level", 2))


func tick(dt: float, seen: bool, outfit := "", cover := "") -> void:
	if dt <= 0.0: return
	var elapsed := dt
	if seen:
		_left = _duration
	else:
		elapsed *= maxf(0, float(_rules.get("cooling", {}).get(cover, 1)))
		_left = maxf(0, _left - elapsed)
	if level() < int(_rules.get("wanted_level", 2)):
		_wanted = 0
	elif seen and outfit == _outfit and _wanted > 0:
		_wanted = float(_rules.wanted_seconds)
	else:
		_wanted = maxf(0, _wanted - elapsed)
	if _described.is_empty(): return
	for id: String in _described.keys():
		if seen and id == outfit:
			_described[id] = float(_rules.get("remember_seconds", 0))
		else:
			_described[id] -= elapsed
		if _described[id] <= 0: _described.erase(id)


## Rule ids are supplied by the caller. Combine independent signs and return
## the strongest reason for the same observer who makes the decision.
func evaluate(outfit: String, signs: Array, blend := 0.0) -> Dictionary:
	var active := {}
	for id: String in signs: active[id] = true
	if _described.get(outfit, 0) > 0: active["recognised"] = true
	if wanted(outfit): active["wanted"] = true
	var clear := 1.0
	var worst := 0.0
	var reason := ""
	for id: String in active:
		var weight := clampf(float(_rules.weights.get(id, 0)), 0, 1)
		clear *= 1.0 - weight
		if weight > worst:
			worst = weight
			reason = id
	var score := 1.0 - clear
	if worst < float(_rules.get("unmistakable", 0.9)):
		score *= 1.0 - clampf(blend, 0, 1)
	return {"score": score, "reason": reason}


func state() -> Dictionary:
	return {"peak": _peak, "duration": _duration, "left": _left,
		"described": _described.duplicate(), "outfit": _outfit, "wanted": _wanted}


func restore(data: Dictionary) -> void:
	capture()
	_peak = maxi(0, int(data.get("peak", 0)))
	_duration = maxf(0, float(data.get("duration", 0)))
	_left = clampf(float(data.get("left", 0)), 0, _duration)
	_outfit = str(data.get("outfit", ""))
	if _outfit != "": _wanted = maxf(0, float(data.get("wanted", 0)))
	var timers: Dictionary = data.get("described", {})
	for id: String in timers:
		_described[id] = maxf(0, float(timers[id]))


func capture() -> void:
	_left = 0
	_duration = 0
	_peak = 0
	_described.clear()
	_outfit = ""
	_wanted = 0
