extends Node3D
## The sandbox owns offence reports, identification, the grab clock and fines.
## The patrol supplies the evidence and a reachable distance in metres.
signal barked(group: String, kind: String, who: String)

const Actor := preload("actor.gd")
const RADIUS := 0.28
const STEP := 0.2
const RUN := 3.05
const FLAT := Vector3(1, 0, 1)

var host
var feet
var heat
var people := []
var _last := Vector3.INF
var _refresh := 0.0


func setup(sandbox) -> void:
	host = sandbox
	feet = host.main.town.footing
	heat = host.heat


func _add(post: String, at: Vector3, who := "bql_guard") -> Dictionary:
	var actor := Actor.new()
	add_child(actor)
	actor.setup(host._wardrobe.dress(who), feet.floor_height_at)
	actor.global_position = at
	var row := {"actor": actor, "at": at, "home": at, "post": post, "who": who,
		"sure": 0.0, "chase": 0.0}
	people.append(row)
	return row


func _drop(row: Dictionary) -> void:
	people.erase(row)
	row.actor.free()


func clear() -> void:
	for row in people.duplicate(): _drop(row)
	_last = Vector3.INF
	_refresh = 0.0


func _hidden(at: Vector3) -> bool:
	var eye: Camera3D = host.main.camera
	return not eye.is_position_in_frustum(at + Vector3.UP) or feet.hit(eye.global_position, at, 0.02) >= 0


func _posts(player: Vector3) -> void:
	var active: Array = heat.active_posts(host.story.line.facts)
	for row in people.duplicate():
		if row.at.distance_to(player) > 130 or row.post not in active: _drop(row)
	for id in active:
		var p: Array = heat.posts[id].at
		var at := Vector3(p[0], player.y, p[1])
		if at.distance_to(player) > 90 or people.any(func(r): return r.post == id): continue
		at = feet.standing(at, RADIUS, STEP)
		if at.is_finite() and _hidden(at): _add(id, at)


func _visible(row: Dictionary, at: Vector3) -> bool:
	var diff: Vector3 = (at - row.at) * FLAT
	var facing: Vector3 = -row.actor.global_basis.z
	var reach := 28.0 if facing.dot(diff.normalized()) >= 0.5 else 4.5
	if host.main.hour < 6 or host.main.hour >= 19: reach *= 0.67
	return diff.length_squared() < reach * reach and feet.hit(row.at, at, 0.02) < 0


func sees(at: Vector3) -> bool:
	for row in people:
		if _visible(row, at): return true
	return false


func _walk(row: Dictionary, goal: Vector3, distance: float) -> void:
	var start: Vector3 = row.at
	var delta := (goal - start) * FLAT
	if delta.length() < 0.85: return
	var change := delta.limit_length(distance)
	var end := start + change
	if not feet.opens(start, end, RADIUS, STEP): end = feet.slide(start, change, RADIUS, STEP)
	if end == start: return
	end.y = feet.floor_height_at(end)
	row.actor.global_transform = Transform3D(Basis.looking_at((end - start) * FLAT), end)
	row.at = end


func tick(dt: float) -> Dictionary:
	var player: Vector3 = host.position()
	_refresh -= dt
	if _refresh <= 0:
		_posts(player)
		_refresh = 0.4
	var hot: bool = heat.level() > 0
	var seen := false
	var gap := INF
	for row in people:
		row.sure = row.sure + dt if hot and _visible(row, player) else 0.0
		if row.sure >= 0.28: seen = true
	if hot and (seen or not _last.is_finite()): _last = player
	if not hot: _last = Vector3.INF
	for row in people:
		row.chase = row.chase + dt if hot else 0.0
		var speed := (RUN if row.chase > 1.2 else 2.0) if hot else 1.35
		_walk(row, _last if hot else row.home, speed * dt)
		row.actor.step(dt)
		if hot and feet.hit(row.at, player, 0.02) < 0: gap = minf(gap, row.at.distance_to(player))
	return {"seen": seen, "gap": gap}
