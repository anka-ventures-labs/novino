extends Node
## The street owns movement, input and the ring. Announce real Freeflow wind-ups
## without ever dealing damage. Only a timed slip or a deflection earns credit.
signal finished(won: bool)
var street
var cues := {}
var next := 0.0
var contact := INF
var passed := 0
var swung := false
var pe := false
var target := ""
var _left := false


func begin(host, rows: Dictionary, move := {}) -> bool:
	street = host.street
	pe = move.is_empty()
	cues = rows
	var place := "vinschool_yard" if pe else "old_village_shack"
	var how := {"ground": host.ground(place), "who": "student" if pe else "chu_tam",
		"waves": [1], "wind": 1e6, "hold": ""}
	if not pe:
		how.drill = {"jab": move.line, "cross": move.coach_tip, "hook": move.line}
	if not await street.gather(how) or _left or not street.fight(how): return false
	street.over.connect(_end, CONNECT_ONE_SHOT)
	street.host.ai = false
	street.host.set_style("boxing" if pe else move.discipline)
	if not pe:
		# Preview only. Story charges the lesson on completion.
		street.host.teach(host.story.learned.keys() + [move.id])
		target = {"wc_one_inch": "wc_inch", "wc_chain_punches": "wc_chain_5",
			"wc_short_elbows": "wc_elbow_across"}.get(move.move, move.move)
	process_mode = PROCESS_MODE_PAUSABLE
	process_physics_priority = -1
	set_physics_process(true)
	next = 0.7
	return await finished


func _end(won: bool) -> void:
	_left = true
	set_physics_process(false)
	finished.emit(won and (not pe or passed == 6))


func _input(event: InputEvent) -> void:
	if not is_physics_processing() or street.state != "fight" or not (event.is_action_pressed("ui_cancel") or street.keys.pressed(event, "fight") == "skip"): return
	get_viewport().set_input_as_handled()
	street._end(false)


func _physics_process(dt: float) -> void:
	if not street or street.state != "fight": return
	var host = street.host
	var fight = host.fight
	if pe:
		for key in ["strike", "heavy", "grab", "finish"]: street._pressed.erase(key)
	else:
		if host.history and host.history.back().form == target:
			street._next = minf(street._next, host.now() + 0.8)
			return
		if target == "wc_inch":
			fight.combo.flow = fight.FULL
			fight.combo.last = host.now()
		if target not in ["parry", "wc_pak_chop"]: return
	if passed == 6: return
	var now: float = host.now()
	var slip := pe and passed % 2 == 0
	var partner = host.rivals[0]
	if not is_finite(contact):
		if now < next or not host.eligible(partner): return
		var delta: Vector3 = (host.player.global_position - partner.global_position) * Vector3(1, 0, 1)
		partner.look_at_point(host.player.global_position)
		if delta.length() > 1.6:
			host.walk(partner, delta.normalized() * 3.0, dt)
			return
		host._wind_seconds = 0.9
		fight.warn(partner, "cross" if slip else "jab", host._wind_seconds, slip)
		contact = now + host._wind_seconds
		swung = false
		if pe: street.hud.say(cues.slip if slip else cues.counter, 1.5)
		return
	if not swung and now >= contact - 0.25:
		partner.act("cross" if slip else "jab")
		swung = true
	if now < contact: return
	# Freeflow opens a riposte on a timed dodge, and consumes the due
	# time on a successful counter. A held guard does neither.
	var success: bool = fight._reply > now if slip else fight._due == -INF
	host._calm()
	contact = INF
	next = now + 1.6
	if not pe: return
	street.hud.say(cues.good if success else cues.miss, 1.5)
	if success: passed += 1
	if passed == 6: street._next = now + 1.2
