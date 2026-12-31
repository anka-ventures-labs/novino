extends RefCounted
## What a drawn body really does, for test_actor.gd: read from the skinned shoes and from where the knuckles are, not from what place/feet.gd and
## place/wrists.gd believe.
##
##   var m := Measure.new(skeleton)
##   m.frame(floor_at)            after each frame that is drawn
##   m.low, m.deep, m.slid        metres

var rig: Skeleton3D
## Each shoe: bone -> its vertices as that bone sees them.
var shoes := [{}, {}]
## The highest that the lower shoe ever was over the ground, the deepest that any was under it, and the farthest that a shoe slid while it touched.
var low := -INF
var deep := -INF
var deepest := ""
var slid := 0.0
var steps := 0
## Most degrees that a wrist had: to the palm or back, to the side, about its length.
var wrist := {"flex": 0.0, "side": 0.0, "twist": 0.0}
var _was := [{}, {}]
var _drift := [Vector3.ZERO, Vector3.ZERO]
var _touching := [false, false]


func _init(of: Skeleton3D) -> void:
	rig = of
	for who: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if not who.mesh or not who.skin: continue
		for s in who.mesh.get_surface_count():
			var arrays := who.mesh.surface_get_arrays(s)
			var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			@warning_ignore("integer_division")
			var each := bones.size() / places.size()
			# In the clothes of the public cast a trouser hem hangs as low as a sole. It may brush the ground, a shoe may not.
			var parts: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if who.has_meta("garment") else PackedColorArray()
			for v in places.size():
				if parts and roundi(parts[v].b * 10.0) not in [2, 7]: continue
				var best := v * each
				for k in range(v * each, v * each + each): if weights[k] > weights[best]: best = k
				var bone := who.skin.get_bind_bone(bones[best])
				if bone < 0: bone = rig.find_bone(who.skin.get_bind_name(bones[best]))
				var name := rig.get_bone_name(bone)
				var rest := rig.get_bone_global_rest(bone) * who.skin.get_bind_pose(bones[best]) * places[v]
				# Only what is on or near the sole.
				if not (name.ends_with("Foot") or name.ends_with("Toes")) or rest.y > 0.03: continue
				shoes[0 if name.begins_with("Left") else 1].get_or_add(bone, []).append(who.skin.get_bind_pose(bones[best]) * places[v])


func frame(floor_at: Callable) -> void:
	var lows: Array[float] = [INF, INF]
	for i in 2:
		var now := {}
		for bone in shoes[i]:
			var at := rig.global_transform * rig.get_bone_global_pose(bone)
			var n := 0
			for p in shoes[i][bone]:
				var there: Vector3 = at * p
				var high: float = there.y - floor_at.call(there)
				lows[i] = minf(lows[i], high)
				if -high > deep and -high > 0.0:
					deep = -high
					deepest = "%s at %.3v" % [rig.get_bone_name(bone), p]
				if high < 0.0065: now[[bone, n]] = there
				n += 1
		deep = maxf(deep, -lows[i])
		var touches: bool = lows[i] < 0.0065
		if touches and not _touching[i]:
			_drift[i] = Vector3.ZERO
			steps += 1
		if touches and _touching[i]:
			# The part that stays on the ground is the part that moves least: the rest rolls.
			var least := Vector3.INF
			for key in now:
				if not _was[i].has(key): continue
				var went: Vector3 = (now[key] - _was[i][key]) * Vector3(1, 0, 1)
				if went.length_squared() < least.length_squared(): least = went
			if least.is_finite() and not _pivots(_was[i], now): _drift[i] += least
			slid = maxf(slid, _drift[i].length())
		_touching[i] = touches
		_was[i] = now
	low = maxf(low, minf(lows[0], lows[1]))


# Whether a shoe only turned about a place under itself, as people do on the ball or the heel. Nothing slides then, though no vertex lies just there.
static func _pivots(was: Dictionary, now: Dictionary) -> bool:
	var both := now.keys().filter(func(key): return was.has(key))
	if both.size() < 2: return false
	var a = both[0]
	var b = a
	for key in both: if now[key].distance_squared_to(now[a]) > now[b].distance_squared_to(now[a]): b = key
	var flat := func(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
	var before: Vector2 = flat.call(was[b] - was[a])
	var by: float = before.angle_to(flat.call(now[b] - now[a]))
	if before.length() < 0.02 or absf(by) < 0.004: return false
	# The place that stays under a turn by `by` that takes a there.
	var from: Vector2 = flat.call(was[a])
	var went: Vector2 = flat.call(now[a]) - from
	var centre := from + went * 0.5 + went.orthogonal() * -0.5 / tan(by * 0.5)
	for key in both: if centre.distance_to(flat.call(now[key])) < 0.03: return true
	return false


## Two of the three angles from the places of elbow, wrist and knuckles alone. For the twist one has to know the pose at rest.
func wrists(of) -> Dictionary:
	var worst := {"flex": 0.0, "side": 0.0, "twist": 0.0}
	for side in ["Left", "Right"]:
		var at := func(bone: String) -> Vector3: return rig.get_bone_global_pose(rig.find_bone(side + bone)).origin
		var fore: Vector3 = (at.call("Hand") - at.call("LowerArm")).normalized()
		var ahead: Vector3 = (at.call("MiddleProximal") - at.call("Hand")).normalized()
		var across: Vector3 = (at.call("IndexProximal") - at.call("LittleProximal")).slide(ahead).normalized()
		var palm := ahead.cross(across)
		# How far the hand leans from the forearm, and how much of that is to the palm or back and how much to the side.
		var leans := fore.angle_to(ahead)
		var towards := Vector2(fore.dot(palm), fore.dot(across)).normalized() * leans
		var row := {"flex": absf(rad_to_deg(towards.x)), "side": absf(rad_to_deg(towards.y)), "twist": absf(of.angles(side.to_lower()).twist)}
		for key in row:
			worst[key] = maxf(worst[key], row[key])
			wrist[key] = maxf(wrist[key], row[key])
	return worst


func begin() -> void:
	low = -INF
	deep = -INF
	slid = 0.0
	steps = 0
	wrist = {"flex": 0.0, "side": 0.0, "twist": 0.0}
	_touching = [false, false]
