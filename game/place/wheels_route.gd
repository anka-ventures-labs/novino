extends RefCounted
## Keep the turns of the street network. Metres along the resulting line are
## shared by the gate judge, the driver and the guide on the ground.
var line := Curve3D.new()
var length := 0.0
var limit := PackedFloat32Array()


static func between(net, a: Vector3, b: Vector3) -> PackedVector3Array:
	var path := PackedVector3Array()
	var start: Dictionary = net.nearest(a, Vector3.ZERO, 100)
	var end: Dictionary = net.nearest(b, Vector3.ZERO, 100)
	if not start or not end: return path
	var lanes: PackedInt32Array = net.route(start.lane, end.lane)
	if start.lane == end.lane and start.s > end.s:
		var costs := PackedFloat32Array()
		costs.resize(net.lanes[start.lane].next.size())
		lanes = net.quickest(net.lanes[start.lane].next, costs, end.lane)
		if lanes.is_empty(): return path
		lanes.insert(0, start.lane)
	for i in lanes.size():
		var id := lanes[i]
		var first: float = start.s if i == 0 else 0.0
		var last: float = end.s if i == lanes.size() - 1 else net.length(id)
		path.append(net.point(id, first))
		for j in net.at[id].size():
			if net.along[id][j] > first and net.along[id][j] < last: path.append(net.at[id][j])
		path.append(net.point(id, last))
	return path


func build(points: PackedVector3Array, top: float, lateral: float, brake: float) -> void:
	line.bake_interval = 1.0
	for p in points:
		if not line.point_count or line.get_point_position(line.point_count - 1).distance_to(p) > 0.02:
			line.add_point(p)
	length = line.get_baked_length()
	# Brake before a bend. Estimate radius from heading change over six metres.
	limit.resize(ceili(length) + 1)
	var next := top
	for i in range(limit.size() - 1, -1, -1):
		var curve := absf(turn(i))
		next = minf(top, minf(sqrt(lateral / maxf(curve, 0.001)), sqrt(next * next + 2 * brake)))
		limit[i] = next


func at(s: float) -> Vector3:
	return line.sample_baked(clampf(s, 0, length))


func way(s: float) -> Vector3:
	# Who looks ahead past the end still looks along the road there.
	s = clampf(s, 0, length)
	return (at(s + 1.5) - at(s - 1.5)).slide(Vector3.UP).normalized()


func turn(s: float) -> float:
	return way(clampf(s - 3, 0, length)).signed_angle_to(way(clampf(s + 3, 0, length)), Vector3.UP) / 6.0


func pose(s: float, side := 0.0) -> Transform3D:
	var facing := Basis.looking_at(way(s))
	return Transform3D(facing, at(s) + facing.x * side)
