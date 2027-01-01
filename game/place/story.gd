extends RefCounted
## One campaign. The host supplies position, heat and successful interactions,
## then calls look(). Only finish(token) may dismiss a blocking presentation.

const LINE := "res://addons/anka_world/journey/line.gd"
const TRIP := "res://addons/anka_world/journey/trip.gd"
const Loc := preload("res://place/loc.gd")
const SCENES := {
	"act1_start": "act1_start_linh", "act1_end": "m4_duc_defeated",
	"act2_start": "act2_start_tu", "act2_end": "act2_end_tu_ally",
	"act3_start": "act3_start_long", "act3_end": "m12_long_surrender",
	"act4_start": "act4_start_council", "act4_end": "m16_khanh_pier",
	"epilogue": "epilogue_bus_east", "standoff": "m16_khanh_pier", "my.hire": "m2_my_cafe_hire",
	"chi.bat": "m6_chi_bat", "trang.card": "m9_trang_card",
}
## Where the lines of a scene only make sense at another moment than the one its mission names. The words decide: Đức hands over the flyer in "act1_end", so
## that is read afterwards. docs/CUTSCENES.md has the reasons.
const AFTER := { # step -> what plays when it is done
	"m1_first_bell/chase_snitch": ["scene m1_chu_tam_meet"],
	"m4_court_rules/meet_court": ["scene m4_duc_showdown"],
	"m4_court_rules/defeat_duc": ["scene act1_end"],
	"m12_under_the_star/wreck_vf9": ["scene act3_end"],
}
const NOT_AT_END := ["m4_court_rules", "m12_under_the_star"]
## Nam already has the wristbands of mission 13 in his bag.
const AT_START := {"m13_wristband_run": "", "m14_tea_break": "act4_start"}
const PICKUPS := {
	"ride_school": "probation_notice", "defeat_duc": "vip_lagoon_flyer",
	"wreck_vf9": "signed_invoice", "raid_saobien": "lagoon_wristband",
}

var loc
var trip
var line
var ready := false
var life: Dictionary
var anchors: Dictionary
var scenes := {}
var artifacts := {}
var moves := {}
var acts: Array

var position := Vector2.ZERO # town X,Z
var heat := 0
var outfit := "uniform"
var hair := "crop"
var conduct := 100
var counters := {}
var acquired := {}
var inspected := {}
var learned := {}
var talks := {}
var pending := []
var _once := {}
var _routes := {} # route fact -> owning step key
var _events := {} # mission-only successes cannot be banked in free roam


func _init(localization = null) -> void:
	if not ResourceLoader.exists(LINE) or not ResourceLoader.exists(TRIP):
		return # P0 has no Journey. Do not start a partial campaign.
	var campaign = _read("story/missions")
	if not campaign is Dictionary:
		push_error("Stage the Novino story before starting a campaign.")
		return
	loc = localization if localization != null else Loc.new()
	if localization == null:
		loc.player_name = campaign.default_player_name
	acts = campaign.acts
	life = _read("data/novino/life")
	anchors = _read("data/novino/anchors")
	for item in _read("story/artifacts"):
		artifacts[item.id] = item
	for move in _read("story/moves"):
		moves[move.id] = move
	for source in ["story/dialogues_act1", "story/dialogues_acts2_to_4"]:
		scenes.merge(_read(source).scenes)
	trip = load(TRIP).new({
		"currency": {"symbol": "₫", "minor_unit": 1, "decimals": 0, "suffix": true},
		"wallet": {"start": 0, "road_pay_every_m": 0},
		"clock": {"start_hour": 7.0 + 20.0 / 60.0, "use_12h": false},
		"needs": [],
	})
	line = load(LINE).new()
	line.ask = ask
	line.perform = perform
	var stops := []
	for mission in campaign.missions:
		stops.append(_stop(mission))
	ready = line.configure({"stops": stops})
	if ready:
		_begin("m0_eighteen")


func _read(path: String):
	var file := "res://%s.json" % path
	return JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else null


func _stop(mission: Dictionary) -> Dictionary:
	var stop := mission.duplicate(true)
	stop.name = stop.title
	if AT_START.has(stop.id):
		stop.erase("cutscene_on_start")
		if AT_START[stop.id]:
			stop.cutscene_on_start = AT_START[stop.id]
	if stop.id in NOT_AT_END:
		stop.erase("cutscene_on_end")
	if stop.id != "m0_eighteen":
		stop.when = ["fact begun." + stop.id]
	var previous := ""
	for step in stop.steps:
		if previous != "":
			step.when = ["step %s/%s" % [stop.id, previous]]
		previous = step.id
		var conditions := []
		for condition: String in step.done:
			if condition.begins_with("any "):
				step.any = []
				for option in condition.trim_prefix("any ").split(" ", false):
					var route := option.trim_prefix("fact.")
					step.any.append(["fact " + route])
					_routes[route] = stop.id + "/" + step.id
			elif condition.get_slice(".", 0) in ["class", "job", "fight", "boss", "race"]:
				conditions.append("fact " + condition)
			else:
				conditions.append(condition)
		if step.has("any"):
			step.erase("done")
		else:
			step.done = conditions
		if step.id == "ride_school":
			step.done.append("fact m0.rode")
			step.then = ["scene open_eighteen_gate"]
		elif step.id in ["pe_class", "barista_shift"]:
			# A free shift or class before this scene is not this appointment.
			step.done.append("fact attended." + step.id)
		elif step.id == "chase_snitch":
			# A shortcut to the shack must not skip the prefect's dialogue and pursuit.
			step.done.append("count m1.snitch 1")
		elif step.id == "scrap_ringers":
			step.done.append("fact m3.bag")
		elif step.id == "meet_court":
			step.done.append("fact m4.walked")
		elif step.id == "deliver_village":
			# Nam's speakers have to come along. Being there on foot is not a delivery.
			step.done.append("fact m7.delivered")
			conditions.append("fact m7.delivered")
		elif step.id == "wear_vest":
			step.done.append("fact m10.tray")
		elif step.id == "take_bands":
			step.done.append("fact m13.crossed")
		elif step.id == "escort_van":
			step.done.append("fact m15.escorted")
		if PICKUPS.has(step.id):
			step.get_or_add("then", []).append("artifact " + PICKUPS[step.id])
		if AFTER.has(stop.id + "/" + step.id):
			step.get_or_add("then", []).append_array(AFTER[stop.id + "/" + step.id])
		for condition: String in conditions:
			if condition.begins_with("fact ") and condition.get_slice(".", 0) not in ["fact class", "fact job"]:
				_events[condition.trim_prefix("fact ")] = stop.id + "/" + step.id
	stop.then = []
	if stop.has("cutscene_on_end"):
		stop.then.append("scene " + stop.cutscene_on_end)
	stop.then.append("stinger " + stop.id)
	stop.then.append("card " + stop.id)
	var amount := int(life.initial_allowance_vnd if stop.id == "m0_eighteen" else stop.rewards.vnd)
	stop.payout = ["give cash %d" % amount]
	for result: String in stop.rewards.unlock:
		if result.begins_with("begin "):
			stop.then.append(result)
		else:
			stop.payout.append(result)
	if stop.has("epilogue"):
		stop.then.append("epilogue " + stop.epilogue)
	return stop


func _begin(id: String) -> void:
	var stop: Dictionary = line.stop_by_id(id)
	if stop.is_empty() or line.has_fact("begun." + id) or line.current_stop().get("id") != id:
		return
	line.set_fact("begun." + id)
	if stop.has("cutscene_on_start"):
		_queue("scene", stop.cutscene_on_start)
	if id == "m1_first_bell":
		acquired.gate_cam_slip = true



## What the player has on: their own clothes, and in M10 the borrowed vest over the uniform, from Trang's hands until the plaza is left.
func wears() -> String: return "courier" if line.has_fact("m10.tray") and not line.is_step_done("m10_intern", "exit_plaza") else outfit


func current_step() -> Dictionary:
	if not ready or not pending.is_empty():
		return {}
	var stop: Dictionary = line.current_stop()
	if stop.is_empty() or not line.holds(stop.get("when", [])):
		return {}
	return line.current_step(stop.id)


func look() -> void:
	if ready and pending.is_empty():
		line.look()


func ask(words: PackedStringArray) -> bool:
	if words.size() < 2:
		return false
	var id := words[1]
	match words[0]:
		"near":
			if not anchors.has(id) or words.size() < 3:
				return false
			var at: Array = anchors[id].at
			return position.distance_to(Vector2(at[0], at[1])) <= float(words[2])
		"heat": return heat == int(id)
		"count": return words.size() > 2 and counters.get(id, 0) >= int(words[2])
		"artifact": return inspected.has(id)
		"move": return learned.has(id)
		"talk": return talks.has(id)
		"hour":
			var bounds := id.split("-")
			if bounds.size() == 1:
				return floori(trip.hour) == int(id)
			var start := float(bounds[0])
			var end := float(bounds[1])
			if start > end:
				return trip.hour >= start or trip.hour < end
			return trip.hour >= start and trip.hour < end
		"day": return trip.day == int(id)
		"has": return words.size() > 2 and id == "cash" and trip.cash >= int(words[2])
		"conduct": return conduct >= int(id)
	return false


func perform(words: PackedStringArray) -> void:
	if words.size() < 2:
		return
	var id := words[1]
	match words[0]:
		"give", "take":
			if id == "cash" and words.size() > 2:
				var amount := maxi(0, int(words[2]))
				trip.cash += amount if words[0] == "give" else -mini(amount, trip.cash)
		"artifact":
			if artifacts.has(id):
				acquired[id] = true
		"fact", "unlock":
			set_fact(id)
		"conduct": conduct += int(id)
		"hours": trip._advance_hour(float(id))
		"begin":
			if line.current_stop().get("id") != id:
				return # An early request must not consume a later begin token.
			if pending.is_empty():
				_begin(id)
			else:
				_queue("begin", id)
		"scene", "stinger", "card", "epilogue":
			_queue(words[0], id)


## Use this entry point for host facts. Line.apply handles native facts itself
## and is reserved for the trusted results in the staged story.
func set_fact(id: String) -> bool:
	if id.begins_with("begun."):
		return false
	if _events.has(id):
		var current := current_step()
		if current.is_empty() or line.current_step_key() != _events[id]:
			return false
		# Validate the destination on the vehicle callback itself. A ride
		# elsewhere followed by arriving on foot must not satisfy either.
		if id in ["m0.rode", "m15.escorted"] and not line.holds([current.done[0]]):
			return false
	if _routes.has(id):
		var step := current_step()
		if step.is_empty() or line.current_step_key() != _routes[id]:
			return false
		for way in step.any:
			if line.holds(way):
				return false
		if id == "hung_tea":
			line.set_fact("hung.friend")
	line.set_fact(id)
	return true


func inspect_artifact(id: String) -> bool:
	if not pending.is_empty() or not acquired.has(id) or inspected.has(id):
		return false
	inspected[id] = true
	line.apply(artifacts[id].gives)
	return true


func learn_move(id: String) -> bool:
	if not pending.is_empty() or learned.has(id) or not moves.has(id):
		return false
	var move: Dictionary = moves[id]
	if move.unlock != "intro":
		var index := int(move.unlock.trim_prefix("after_m"))
		if not line.is_stop_done(line.stops[index].id):
			return false
	if trip.cash < int(move.cost_vnd):
		return false
	trip.cash -= int(move.cost_vnd)
	learned[id] = true
	return true


func increment(id: String) -> int:
	counters[id] = int(counters.get(id, 0)) + 1
	return counters[id]


func available(kind: String, id: String) -> bool:
	var table: Dictionary = life.classes if kind == "class" else life.jobs
	if kind not in ["class", "job"] or not table.has(id) or not pending.is_empty():
		return false
	# A lesson or shift that the story asks for now waits for the player.
	if ("fact %s.%s.1" % [kind, id]) in current_step().get("done", []):
		return true
	var activity: Dictionary = table[id]
	return trip.hour >= activity.from and trip.hour < activity.to


## The host checks place, schedule at entry and mini-game success. A shift
## started just before closing can still pay after the window ends.
func complete_activity(kind: String, id: String, tips := 0) -> bool:
	if not pending.is_empty():
		return false
	if kind == "class" and life.classes.has(id):
		if increment("attendance") >= int(life.probation_classes):
			line.set_fact("probation.attended")
	elif kind == "job" and life.jobs.has(id):
		var pay := int(life.jobs[id].pay_vnd) + roundi(maxi(0, tips) * trained("english_art", "tip_multiplier"))
		line.apply(["give cash %d" % pay])
	else:
		return false
	var key := kind + "." + id
	var step := current_step()
	if "fact " + key + ".1" in step.get("done", []): set_fact("attended." + step.id)
	line.set_fact("%s.%d" % [key, increment(key)])
	return true


## What a finished lesson changes for good: a number of data/novino/life.json, or `plain` for whoever has not sat through it yet. The fact that
## complete_activity() leaves is all that is saved.
func trained(id: String, what: String, plain := 1.0) -> float:
	return float(life.classes[id][what]) if line.has_fact("class.%s.1" % id) else plain


func _queue(kind: String, id: String) -> void:
	var token := kind + ":" + id
	if _once.has(token):
		return
	_once[token] = true
	pending.append({"kind": kind, "id": id, "token": token})


## A scene that belongs between two steps, once in a campaign. False if it has been seen.
func show(id: String) -> bool:
	if _once.has("scene:" + id):
		return false
	_queue("scene", id)
	return true


func start_talk(id: String) -> bool:
	if talks.has(id) or dialogue(id).is_empty() or "talk " + id not in current_step().get("done", []):
		return false
	_queue("talk", id)
	return true


func presentation() -> Dictionary:
	return {} if pending.is_empty() else pending.front().duplicate()


func dialogue(id: String) -> Array:
	if id == "open_eighteen":
		return scenes.open_eighteen.slice(0, 4)
	if id == "open_eighteen_gate":
		return scenes.open_eighteen.slice(4)
	var rows = scenes.get(SCENES.get(id, id), [])
	return rows if rows is Array else []


## Bind normal finish and confirmed skip to the same captured token.
func finish(token: String) -> bool:
	if pending.is_empty() or pending.front().token != token:
		return false
	var event: Dictionary = pending.pop_front()
	if event.kind == "talk":
		talks[event.id] = true
	elif event.kind == "stinger":
		# The reward commits as its card becomes visible, after the end scene.
		line.apply(line.stop_by_id(event.id).payout)
	while not pending.is_empty() and pending.front().kind == "begin":
		_begin(pending.pop_front().id)
	return true


func snapshot() -> Dictionary:
	return {
		"trip": trip.snapshot(), "line": line.snapshot(), "position": position, "heat": heat,
		"player_name": loc.player_name, "outfit": outfit, "hair": hair, "conduct": conduct,
		"counters": counters, "acquired": acquired, "inspected": inspected,
		"learned": learned, "talks": talks, "pending": pending, "once": _once,
	}.duplicate(true)


func restore(data: Dictionary) -> void:
	if not ready or data.is_empty():
		return
	trip.restore(data.trip)
	line.restore(data.line)
	position = data.position
	heat = int(data.heat)
	loc.player_name = data.player_name
	outfit = data.outfit
	hair = data.hair
	conduct = data.conduct
	counters = data.counters.duplicate()
	acquired = data.acquired.duplicate()
	inspected = data.inspected.duplicate()
	# Before the handoff existed, inspecting the badge was the whole pickup.
	if line.is_step_done("m10_intern", "wear_vest") and inspected.has("technopark_badge"):
		line.set_fact("m10.tray")
	elif not line.has_fact("m10.tray"):
		acquired.erase("technopark_badge")
	learned = data.learned.duplicate()
	talks = data.talks.duplicate()
	pending = data.pending.duplicate(true)
	_once = data.once.duplicate()
