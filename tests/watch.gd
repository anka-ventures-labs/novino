extends RefCounted
## What a viewer can see of the people of a cutscene in one picture, read from the bodies as they are drawn: whose face is in the frame, how large, which way
## it looks, who or what stands before it, and what the hands do. tests/look_scenes.gd writes it beside each picture of a strip, and tests/test_scenes.gd
## asks for the faults without drawing anything.

const BAR := 0.115
const HEAD := 0.125	# metres round the middle of a head that hide what is behind
const TRUNK := 0.17

var host


func _init(sandbox) -> void: host = sandbox


static func bone(actor, name: String) -> Transform3D:
	var rig: Skeleton3D = actor.skeleton
	var i := rig.find_bone(name)
	return rig.global_transform * rig.get_bone_global_pose(i) * Transform3D(rig.get_bone_global_rest(i).basis.inverse(), Vector3.ZERO) if i >= 0 else actor.global_transform


## The middle of a face, between the eyes, and the way it looks.
static func face(actor) -> Array:
	var head := bone(actor, "Head")
	var front := (head.basis * Vector3.BACK).normalized()
	return [head.origin + (head.basis * Vector3.UP).normalized() * 0.085 + front * 0.085, front]


## One row for each actor who is in the scene now.
func look() -> Array:
	var cinema = host.cinema
	var camera: Camera3D = cinema.camera
	var out := []
	for tag in cinema.cast:
		var actor = cinema.cast[tag]
		if not actor.visible: continue
		var at: Array = face(actor)
		var eye := camera.global_position
		var ahead: bool = not camera.is_position_behind(at[0])
		var size := camera.get_viewport().get_visible_rect().size
		var p := camera.unproject_position(at[0]) / size if ahead else Vector2(-9, -9)
		var top := camera.unproject_position(at[0] + Vector3.UP * 0.12) / size if ahead else p
		var row := {"who": tag, "x": snappedf(p.x, 0.001), "y": snappedf(p.y, 0.001), "tall": snappedf(absf(top.y - p.y) * 2.0, 0.001), "away": snappedf(eye.distance_to(at[0]), 0.01),
			"in": p.x > 0.0 and p.x < 1.0 and p.y > BAR and p.y < 1.0 - BAR, "turned": roundi(rad_to_deg((eye - at[0]).angle_to(at[1]))),
			"does": actor.doing(), "goes": snappedf(actor.speed, 0.01), "talks": actor.talking, "mood": actor.figure.life.feels() if actor.figure.life else ""}
		row.behind = _before(tag, eye, at[0])
		out.append(row)
	return out


# Who stands between the lens and a face.
func _before(tag: String, eye: Vector3, at: Vector3) -> String:
	var cinema = host.cinema
	for other in cinema.cast:
		var actor = cinema.cast[other]
		if other == tag or not actor.visible: continue
		var head: Vector3 = face(actor)[0]
		if _gap(eye, at, head, head) < HEAD: return other
		if _gap(eye, at, bone(actor, "Hips").origin, bone(actor, "Neck").origin) < TRUNK: return other
	return ""


static func _gap(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> float:
	# What is closer to the face than 20 cm is beside it and not before it.
	b = b + (a - b).normalized() * 0.2
	var pair := Geometry3D.get_closest_points_between_segments(a, b, c, d) if not c.is_equal_approx(d) else PackedVector3Array([Geometry3D.get_closest_point_to_segment(c, a, b), c])
	return pair[0].distance_to(pair[1])


## Everything about this picture that a strip has to show beside it.
func now() -> Dictionary:
	var scenes = host.scenes
	var cinema = host.cinema
	var says: Array = cinema._shot.get("says", [])
	var line: int = cinema._line
	return {"shot": scenes._shots[scenes._shot].id, "t": snappedf(cinema._time, 0.01), "line": line, "who": says[line][0] if line >= 0 and line < says.size() else "", "words": cinema.words,
		"insert": scenes._done.get("hidden", false), "fov": snappedf(cinema.camera.fov, 0.1), "people": look()}
