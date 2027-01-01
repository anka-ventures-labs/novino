extends "res://addons/anka_world/interface/marks.gd"
## Atum World's marks, which stay off everything else that stands on the screen: a mark whose place is taken moves beside it, by the shortest way.

## What is taken, in pixels of the screen. Whoever shows the marks sets it before.
var taken: Array = []


func show_marks(camera: Camera3D, next: Array) -> void:
	var previous := marks.duplicate()
	super(camera, next)
	# Keep a bearing when the goal leaves the frame. Preserve the order of
	# the two bridge options, even when only the second is in front.
	if marks.size() < next.size():
		var seen := marks
		marks = []
		var frame := get_viewport_rect().size
		var full := camera.get_viewport().get_visible_rect().size
		for row in next:
			if seen and seen[0].at == row.at:
				marks.append(seen.pop_front())
				continue
			var local: Vector3 = camera.global_transform.affine_inverse() * row.at
			# Straight ahead, but the player looks at the ground or the sky.
			if local.z < -0.1:
				var p := camera.unproject_position(row.at) * frame / full
				if p.x >= 24.0 and p.x <= frame.x - 24.0:
					marks.append(row.merged({"p": Vector2(p.x, clampf(p.y, 24.0, frame.y - 24.0))}))
					continue
			var right := local.x >= 0
			# Behind the camera, a small turn can change the sign on every
			# frame. Keep the last bearing through a two-degree dead band.
			if local.z > 0.0 and absf(local.x) < local.z * tan(deg_to_rad(2.0)) and marks.size() < previous.size():
				var last: Dictionary = previous[marks.size()]
				if last.at.distance_to(row.at) < 10 and last.key in ["←", "→"]: right = last.key == "→"
			var edge := Vector2(frame.x if right else 0.0, frame.y * 0.5)
			marks.append(row.merged({"p": edge, "key": "→" if right else "←"}, true))
	for i in marks.size():
		var plate_at := plate_of(marks[i])
		var others := taken + marks.slice(0, i).map(plate_of)
		var moved := beside(plate_at, others, get_viewport_rect().grow(-8.0))
		marks[i].p += moved - plate_at.position
	if marks: queue_redraw()


## The plate that _draw() makes for a mark.
func plate_of(mark: Dictionary) -> Rect2:
	if mark.near < 1.0: return Rect2(mark.p - Vector2(7, 7), Vector2(14, 14))
	var tall := text_size * 1.7
	return Rect2(mark.p - Vector2(tall, tall) * 0.5, Vector2(tall + 21.0 + ThemeDB.fallback_font.get_string_size(mark.label, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x, tall))


## The place nearest to where `one` is at which it touches none of `others` and is inside of `room`.
static func beside(one: Rect2, others: Array, room: Rect2) -> Vector2:
	const GAP := 6.0
	var most := (room.end - one.size).max(room.position)
	var start := one.position.clamp(room.position, most)
	# Beside an edge of what is in the way, or where it was.
	var across := [start.x]
	var down := [start.y]
	for other: Rect2 in others:
		across.append_array([other.position.x - one.size.x - GAP, other.end.x + GAP])
		down.append_array([other.position.y - one.size.y - GAP, other.end.y + GAP])
	var best := start
	var least := INF
	for x: float in across: for y: float in down:
		var at := Vector2(x, y)
		if at != at.clamp(room.position, most) or at.distance_squared_to(start) >= least: continue
		if others.any(func(other): return Rect2(at, one.size).grow(GAP * 0.5).intersects(other)): continue
		least = at.distance_squared_to(start)
		best = at
	return best
