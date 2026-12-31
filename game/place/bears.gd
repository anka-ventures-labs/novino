extends RefCounted
## One per reacting body. The host plays the surrender bark and seats the
## recovered actor at the curb. A surrender never disables physical recovery.

signal surrendered

# Gameplay estimates. A normal hit already delivers its impulse in Body.hit.
const STAGGER_J := 35.0
const FALL_J := 80.0
const SURRENDER_J := 110.0
const TRIP_MPS := 2.5
const SURRENDER_MPS := 12.0

var reaction := "rock"


func felt(body: Node, blow: Dictionary, part: String) -> void:
	var car: bool = blow.kind == "car"
	var severity: float = blow.push / maxf(body.mass(), 1.0) if car else blow.energy
	var down := severity >= (TRIP_MPS if car else FALL_J)
	var surrender := severity >= (SURRENDER_MPS if car else SURRENDER_J)
	if reaction == "surrender_curb":
		if down: body.fall()
		return
	if down:
		reaction = "surrender_curb" if surrender else "fall"
		# Car velocity is inherited from struck(). Only blasts bypass hit().
		var impulse: Vector3 = blow.way * blow.push if blow.kind == "blast" else Vector3.ZERO
		body.fall(impulse, part)
		if surrender: surrendered.emit()
	elif severity >= (0.5 if car else STAGGER_J):
		reaction = "stagger"
		body.pain(part, 0.5)
	else:
		reaction = "rock"


func new_life() -> void:
	reaction = "rock"
