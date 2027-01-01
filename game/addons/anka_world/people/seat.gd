extends RefCounted
## A rider or passenger sheet in metres, −Z forward. Give the machine's world
## transform AFTER suspension and the fork's turn about its pivot in machine space.
const Wrists := preload("wrists.gd")


static func pose(sheet: Dictionary, at: Transform3D, bars := Transform3D.IDENTITY) -> Dictionary:
	if sheet.is_empty(): return {}
	var body := at.basis.orthonormalized()
	var yaw := body.get_euler().y
	var lean := deg_to_rad(sheet.get("lean", 0.0)) + 0.05
	var knees: float = sheet.get("knees", 0.18)
	var hip: Array = sheet.hip
	var foot: Array = sheet.feet
	var hand: Array = sheet.get("hands", sheet.get("grips"))
	# Fitted offsets from the seated pose. The sheet gives the right side.
	var out := {"hip": at * Vector3(hip[0], hip[1] + 0.02, hip[2]), "ahead": yaw,
		"slope": Basis(Vector3.UP, -yaw) * body, "turn": 0.0, "lean": lean, "twist": 0.0,
		"nod": -lean * 0.8, "w": 1.0, "leg_bend": Vector2(-1.35, 1.2),
		"palms": [], "grips": [], "passenger": not sheet.has("grips")}
	for side: float in [-1.0, 1.0]:
		var key := "L" if side < 0 else "R"
		var wrist := Vector3(side * hand[0], hand[1], hand[2])
		out[key] = at * (wrist if out.passenger else bars * wrist)
		out[key.to_lower() + "f"] = at * Vector3(side * foot[0], foot[1], foot[2])
		# Bend directions in the +Z figure, as for any other seat.
		out[key.to_lower() + "e"] = Vector3(-side * 0.55, -1, -0.30)
		out[key.to_lower() + "k"] = Basis(Vector3.UP, -side * knees) * Vector3.BACK
		if out.passenger:
			out.grips.append(out[key])
			out.palms.append([body * Vector3(-side, -0.1, 0), body * Vector3(-side * 0.25, 0.05, -1)])
			continue
		var grip: Array = sheet.grips
		var bar: Array = sheet.get("bar", [1, 0, 0])
		var along := (bars.basis * Vector3(side * bar[0], bar[1], bar[2])).normalized()
		var palm := (bars.basis * Vector3(0, -0.8, -0.6)).slide(along).normalized()
		var fingers := Wrists.fingers_of("left" if side < 0 else "right", palm, -along)
		out.grips.append(at * (bars * Vector3(side * grip[0], grip[1], grip[2])))
		out.palms.append([body * palm, body * fingers])
	return out
