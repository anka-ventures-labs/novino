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
			for v in places.size():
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
			if least.is_finite(): _drift[i] += least
			slid = maxf(slid, _drift[i].length())
		_touching[i] = touches
		_was[i] = now
	low = maxf(low, minf(lows[0], lows[1]))


## Two of the three angles from the places of elbow, wrist and knuckles alone. For the twist one has to know the pose at rest.
func wrists(of) -> Dictionary:
	var worst := {"flex": 0.0, "side": 0.0, "twist": 0.0}
	for side in ["Left", "Right"]:
		var at := func(bone: String) -> Vector3: return rig.get_bone_global_pose(rig.find_bone(side + bone)).origin
		var fore: Vector3 = (at.call("Hand") - at.call("LowerArm")).normalized()
		var ahead: Vector3 = (at.call("MiddleProximal") - at.call("Hand")).normalized()
		var across: Vector3 = (at.call("IndexProximal") - at.call("LittleProximal")).slide(ahead).normalized()
		var palm := ahead.cross(across)
		var row := {"flex": absf(rad_to_deg(asin(clampf(fore.dot(palm), -1, 1)))), "side": absf(rad_to_deg(atan2(fore.dot(across), fore.dot(ahead)))), "twist": absf(of.angles(side.to_lower()).twist)}
		if fore.dot(ahead) < 0.0: row.flex = 180.0 - row.flex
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
