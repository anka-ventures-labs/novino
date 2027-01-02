extends Node3D
## Live leather reins from the horse's bit rings to the rider's hands (or draped
## to the neck rein points when unmounted), and long driving reins when hitched
## to a `cart.gd` (or `long_reins = true`): from the bit through the harness
## terret rings on the collar/pad/yoke to the driver's palms, including a team
## of two, put away when nobody drives.
##
## Call `update()` right after stepping the horse, cart and rider/driver so both
## ends match the final bones.

const SEGMENTS := 10
const FRONT_SEGMENTS := 8
const BACK_SEGMENTS := 14
const BIGHT_SEGMENTS := 6
const WIDTH := 0.015
## How far off the line of the model the rein lies at most, for a horse of one metre: that line touches
## the neck where it bends.
const CLEAR := 0.020
const TERRET_RADIUS := 0.028

var horse: Node3D
## Optional team of two horses `[near_left, off_right]` for pair driving.
## Auto-populated from `cart.mounts` when `cart` has two hitched mounts.
var horses: Array[Node3D] = []
## Optional `cart.gd` node: enables long driving reins, front-board clearance and pair detection.
var cart: Node3D = null
## Set true to draw long driving reins even without a `cart.gd` node.
var long_reins := false
## Draw small harness terret rings at each horse's `terret(side)` in long-reins mode.
var show_terrets := true
## Optional people/controller.gd (reads palm("left") and palm("right")).
var person: Node3D
## Optional func(side: float) -> Vector3 overriding where the rein ends at the hand (-1 left, +1 right).
var hand_at := Callable()
## Slack factor (1.08 means 8% extra length before pulling taut).
var slack := 1.08
## Slack factor for the long span from terret to driver's palms.
var long_slack := 1.05
var colour := Color(0.11, 0.06, 0.032)
var terret_colour := Color(0.58, 0.44, 0.18)

var _mesh := ImmediateMesh.new()
var _view := MeshInstance3D.new()
var _mat := StandardMaterial3D.new()
var _terret_mesh := ImmediateMesh.new()
var _terret_view := MeshInstance3D.new()
var _terret_mat := StandardMaterial3D.new()
var _hides: Array[Node3D] = []
var _lines := { -1: PackedVector3Array(), 1: PackedVector3Array() }
var _team_lines: Array[PackedVector3Array] = []
var _ends := { -1: [Vector3.ZERO, Vector3.ZERO], 1: [Vector3.ZERO, Vector3.ZERO] }
var _terrets: Array[Vector3] = []


func _init(of_horse: Node3D = null, of_person: Node3D = null, of_cart: Node3D = null) -> void:
	horse = of_horse
	person = of_person
	cart = of_cart
	top_level = true
	_mat.albedo_color = colour
	_mat.roughness = 0.62
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_view.mesh = _mesh
	_view.material_override = _mat
	_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_view)
	_terret_mat.albedo_color = terret_colour
	_terret_mat.metallic = 0.78
	_terret_mat.roughness = 0.34
	_terret_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_terret_view.mesh = _terret_mesh
	_terret_view.material_override = _terret_mat
	_terret_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_terret_view)


func _exit_tree() -> void:
	_hide_horses([])


func _hide_horses(want: Array[Node3D]) -> void:
	for prev in _hides:
		if is_instance_valid(prev) and not prev in want and prev.has_method("own_reins"):
			prev.own_reins(true)
	var kept: Array[Node3D] = []
	for h in want:
		if is_instance_valid(h) and h.has_method("own_reins"):
			if not h in _hides: h.own_reins(false)
			kept.append(h)
	_hides = kept


## True while reins are currently drawn (false when put away or untacked).
func active() -> bool:
	return _view.visible


## Returns [bit_world, hand_world] of the most recently drawn rein on `side` (-1 left, +1 right).
func endpoints(side: float) -> Array:
	return _ends[-1 if side < 0.0 else 1]


## The points of the rein drawn last on `side`, from the bit to the hand.
func line(side: float) -> PackedVector3Array:
	return _lines[-1 if side < 0.0 else 1]


## Every drawn rein polyline (2 for single horse, 4 for a team of two).
func team_lines() -> Array[PackedVector3Array]:
	return _team_lines


## World positions of the harness terrets used in the most recent long-reins update.
func terret_points() -> Array[Vector3]:
	return _terrets


func _is_long() -> bool:
	return long_reins or is_instance_valid(cart)


func _has_driver() -> bool:
	if hand_at.is_valid(): return true
	if is_instance_valid(person) and person.has_method("palm"):
		if person.has_method("is_seated"):
			return bool(person.is_seated())
		return true
	return false


func _team() -> Array[Node3D]:
	var out: Array[Node3D] = []
	if not horses.is_empty():
		for h in horses:
			if is_instance_valid(h) and h.has_method("bit") and h.tacked():
				out.append(h)
		return out
	if is_instance_valid(cart) and cart.get("mounts") is Array and cart.mounts.size() >= 2:
		for m in cart.mounts:
			if is_instance_valid(m) and is_instance_valid(m.get("body")):
				var b: Node3D = m.body
				if b.has_method("bit") and b.tacked(): out.append(b)
		if out.size() >= 2: return out
		out.clear()
	if is_instance_valid(horse) and horse.has_method("bit") and horse.tacked():
		out.append(horse)
	return out


func _put_away() -> void:
	_mesh.clear_surfaces()
	_terret_mesh.clear_surfaces()
	_view.visible = false
	_terret_view.visible = false
	_lines[-1] = PackedVector3Array()
	_lines[1] = PackedVector3Array()
	_team_lines.clear()
	_terrets.clear()
	_hide_horses([])


func update() -> void:
	if _is_long():
		_update_long()
		return
	_mesh.clear_surfaces()
	_terret_mesh.clear_surfaces()
	_terret_view.visible = false
	_team_lines.clear()
	_terrets.clear()
	if not is_instance_valid(horse) or not horse.has_method("bit") or not horse.tacked():
		_view.visible = false
		_hide_horses([])
		return
	_view.visible = true
	_hide_horses([horse])
	var basis := horse.global_basis.orthonormalized()
	var withers: float = float(horse.size.get("withers", 1.3))
	var hands := {}
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: int in [-1, 1]:
		var a: Vector3 = horse.bit(s)
		var b := _hand(float(s))
		_ends[s] = [a, b]
		hands[s] = b
		var dist := a.distance_to(b)
		var rest := maxf(dist, withers * 0.56 * slack)
		var extra := maxf(0.0, rest - dist)
		var sag := clampf(sqrt(extra * 0.16), 0.012, 0.18)
		var out_dir := basis.x * float(s)
		# Along the neck where the model has reins of its own, drawn to where the hand is now.
		var pts: PackedVector3Array = horse.rein_line(s) if horse.has_method("rein_line") else PackedVector3Array()
		var along := pts.size() - 1
		if along > 0:
			var to_bit := a - pts[0]
			var to_hand := b - pts[along]
			# Toward the middle only past the withers: before that the neck is in the way.
			var inward := out_dir * minf(0.0, to_hand.dot(out_dir))
			for i in along + 1:
				var t := float(i) / float(along)
				pts[i] += to_bit * (1.0 - t) * (1.0 - t) + (to_hand - inward) * t * t + inward * pow(t, 12.0) + out_dir * (CLEAR * withers * sin(PI * t))
		else: pts.resize(SEGMENTS + 1)
		for i in SEGMENTS + 1 if along <= 0 else 0:
			var t := float(i) / float(SEGMENTS)
			var arch := 4.0 * t * (1.0 - t)
			pts[i] = a.lerp(b, t) - Vector3.UP * (sag * arch) + out_dir * (0.022 * sin(PI * t))
		_lines[s] = pts
		_team_lines.append(pts)
		_emit_ribbon(pts, out_dir)
	_emit_bight(hands[-1], hands[1], -basis.z)
	_mesh.surface_end()


func _update_long() -> void:
	var team := _team()
	if team.is_empty() or not _has_driver():
		_put_away()
		return
	_mesh.clear_surfaces()
	_terret_mesh.clear_surfaces()
	_team_lines.clear()
	_terrets.clear()
	_view.visible = true
	_hide_horses(team)
	var hand_l := _hand(-1.0)
	var hand_r := _hand(1.0)
	var lead_fwd := -team[0].global_basis.orthonormalized().z
	var clearance: Array[Dictionary] = []
	for h in team:
		clearance.append(_horse_clear_data(h))
	var board_info := _board_clear_data()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if team.size() == 1:
		var h := team[0]
		var basis := h.global_basis.orthonormalized()
		for s: int in [-1, 1]:
			var palm := hand_l if s < 0 else hand_r
			var pts := _build_long_strand(h, s, palm, clearance[0], clearance, board_info)
			_lines[s] = pts
			_team_lines.append(pts)
			_ends[s] = [h.bit(s), palm]
			_terrets.append(_terret_of(h, s))
			_emit_ribbon(pts, (basis.x * float(s) * 0.45 + Vector3.UP * 0.89).normalized())
	else:
		# Team of two abreast: near (left) horse = team[0], off (right) horse = team[1].
		var near_h := team[0]
		var off_h := team[1]
		var outer_l := _build_long_strand(near_h, -1, hand_l, clearance[0], clearance, board_info)
		var outer_r := _build_long_strand(off_h, 1, hand_r, clearance[1], clearance, board_info)
		_lines[-1] = outer_l
		_lines[1] = outer_r
		_ends[-1] = [near_h.bit(-1), hand_l]
		_ends[1] = [off_h.bit(1), hand_r]
		_team_lines.append(outer_l)
		_team_lines.append(outer_r)
		_emit_ribbon(outer_l, (-near_h.global_basis.orthonormalized().x * 0.45 + Vector3.UP * 0.89).normalized())
		_emit_ribbon(outer_r, (off_h.global_basis.orthonormalized().x * 0.45 + Vector3.UP * 0.89).normalized())
		# Coupling reins: each inner bit passes through its own inner terret to a buckle on the opposite outer rein.
		var buckle_l := outer_l[mini(outer_l.size() - 2, maxi(1, int(outer_l.size() * 0.62)))]
		var buckle_r := outer_r[mini(outer_r.size() - 2, maxi(1, int(outer_r.size() * 0.62)))]
		var couple_r := _build_long_strand(near_h, 1, buckle_r, clearance[0], clearance, board_info)
		var couple_l := _build_long_strand(off_h, -1, buckle_l, clearance[1], clearance, board_info)
		_team_lines.append(couple_r)
		_team_lines.append(couple_l)
		_emit_ribbon(couple_r, (near_h.global_basis.orthonormalized().x * 0.45 + Vector3.UP * 0.89).normalized())
		_emit_ribbon(couple_l, (-off_h.global_basis.orthonormalized().x * 0.45 + Vector3.UP * 0.89).normalized())
		for h in [near_h, off_h]:
			for s: int in [-1, 1]: _terrets.append(_terret_of(h, s))
	_emit_bight(hand_l, hand_r, lead_fwd)
	_mesh.surface_end()
	_terret_view.visible = false
	if show_terrets and not _terrets.is_empty():
		var need_fallback := false
		for idx in _terrets.size():
			var h := team[0] if team.size() == 1 else team[idx >> 1]
			if not (h.has_method("harnessed") and h.harnessed()):
				need_fallback = true
				break
		if need_fallback:
			_terret_view.visible = true
			_terret_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			for idx in _terrets.size():
				var h := team[0] if team.size() == 1 else team[idx >> 1]
				if not (h.has_method("harnessed") and h.harnessed()):
					_emit_terret(_terrets[idx], h.global_basis.orthonormalized())
			_terret_mesh.surface_end()


func _terret_of(h: Node3D, s: int) -> Vector3:
	if h.has_method("terret"): return h.terret(s)
	var b := h.global_basis.orthonormalized()
	var withers: float = float(h.size.get("withers", 1.3))
	return h.rein(s) + b.x * (float(s) * 0.06 * withers) + Vector3.UP * (0.06 * withers)


## One driving rein: bit -> harness terret (clearing neck) -> target (driver palm or coupling buckle),
## sagging naturally while staying strictly clear of every horse's body and the cart's front board.
func _build_long_strand(h: Node3D, s: int, target: Vector3, own_clear: Dictionary, team_clear: Array[Dictionary], board_info: Dictionary) -> PackedVector3Array:
	var a: Vector3 = h.bit(s)
	var ring := _terret_of(h, s)
	var basis := h.global_basis.orthonormalized()
	var withers: float = float(h.size.get("withers", 1.3))
	var out_dir := basis.x * float(s)

	# 1) Front span: bit -> terret ring, routing outside the neck and cheek.
	var front := PackedVector3Array()
	var model_line: PackedVector3Array = h.rein_line(s) if h.has_method("rein_line") else PackedVector3Array()
	if model_line.size() >= 3:
		var m := model_line.size() - 1
		var to_bit := a - model_line[0]
		var to_ring := ring - model_line[m]
		front.resize(m + 1)
		for i in m + 1:
			var t := float(i) / float(m)
			var p := model_line[i] + to_bit * (1.0 - t) * (1.0 - t) + to_ring * t * t + out_dir * (CLEAR * 1.9 * withers * sin(PI * t))
			if i > 0 and i < m:
				p = _clear_neck(p, own_clear, out_dir)
			front[i] = p
	else:
		front.resize(FRONT_SEGMENTS + 1)
		var f_dist := a.distance_to(ring)
		var f_sag := clampf(f_dist * 0.035, 0.008, 0.045)
		var bow := maxf(0.055 * withers, float(h.size.get("width", 0.56)) * 0.16)
		for i in FRONT_SEGMENTS + 1:
			var t := float(i) / float(FRONT_SEGMENTS)
			var arch := sin(PI * t)
			var p := a.lerp(ring, t) + out_dir * (bow * arch) + Vector3.UP * (0.04 * withers * arch - f_sag * 4.0 * t * (1.0 - t))
			if i > 0 and i < FRONT_SEGMENTS:
				p = _clear_neck(p, own_clear, out_dir)
			front[i] = p

	# 2) Back span: terret ring -> target (palm or coupling buckle), one smooth sagging curve
	# lifted only where the horse's real dorsal profile or the cart's front board is in the way,
	# via a 2D upper-convex-hull envelope so there is never a mid-air corner.
	var back := PackedVector3Array()
	back.resize(BACK_SEGMENTS + 1)
	var b_dist := ring.distance_to(target)
	var b_rest := maxf(b_dist, b_dist * long_slack)
	var sag := clampf(sqrt(maxf(0.0, b_rest - b_dist) * 0.14), 0.04, 0.16)
	var free_y := PackedFloat32Array()
	var ceil_y := PackedFloat32Array()
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	free_y.resize(BACK_SEGMENTS + 1)
	ceil_y.resize(BACK_SEGMENTS + 1)
	xs.resize(BACK_SEGMENTS + 1)
	zs.resize(BACK_SEGMENTS + 1)
	var hits := false
	for i in BACK_SEGMENTS + 1:
		var t := float(i) / float(BACK_SEGMENTS)
		var base := ring.lerp(target, t)
		xs[i] = base.x
		zs[i] = base.z
		var fy := base.y - sag * (4.0 * t * (1.0 - t))
		free_y[i] = fy
		if i == 0 or i == BACK_SEGMENTS:
			ceil_y[i] = -INF
			continue
		var p := Vector3(base.x, fy, base.z)
		var floor_req := -INF
		for info in team_clear:
			floor_req = maxf(floor_req, _horse_ceiling(p, info))
		if not board_info.is_empty():
			floor_req = maxf(floor_req, _board_ceiling(p, board_info))
		ceil_y[i] = floor_req
		if floor_req > fy:
			hits = true

	var ys := free_y.duplicate()
	if hits:
		# Upper convex hull of endpoints + violated obstacle ceilings in (i, y) space.
		var hull: Array[int] = [0]
		var hy: Array[float] = [ring.y]
		for i in range(1, BACK_SEGMENTS + 1):
			var yi := target.y if i == BACK_SEGMENTS else ceil_y[i]
			if i < BACK_SEGMENTS and yi <= free_y[i]:
				continue
			while hull.size() >= 2:
				var ha := hull[-2]
				var hb := hull[-1]
				var ya := hy[-2]
				var yb := hy[-1]
				if (yb - ya) * float(i - hb) <= (yi - yb) * float(hb - ha):
					hull.pop_back()
					hy.pop_back()
				else:
					break
			hull.append(i)
			hy.append(yi)
		# Fill each sub-span between consecutive hull vertices with bounded natural sag.
		for seg in hull.size() - 1:
			var ia := hull[seg]
			var ib := hull[seg + 1]
			var ya := hy[seg]
			var yb := hy[seg + 1]
			ys[ia] = ya
			ys[ib] = yb
			if ib - ia <= 1: continue
			var span_frac := float(ib - ia) / float(BACK_SEGMENTS)
			var sub_sag := sag * span_frac * span_frac
			for j in range(ia + 1, ib):
				var u := float(j - ia) / float(ib - ia)
				var chord := lerpf(ya, yb, u)
				if ceil_y[j] > -INF:
					sub_sag = minf(sub_sag, maxf(0.0, (chord - ceil_y[j]) / maxf(4.0 * u * (1.0 - u), 0.01)))
			for j in range(ia + 1, ib):
				var u := float(j - ia) / float(ib - ia)
				ys[j] = lerpf(ya, yb, u) - sub_sag * (4.0 * u * (1.0 - u))
		# Gently round any sharp apex over a narrow obstacle while keeping ys[i] >= ceil_y[i].
		for _pass in 4:
			var prev := ys.duplicate()
			for i in range(1, BACK_SEGMENTS):
				var avg := (prev[i - 1] + 2.0 * prev[i] + prev[i + 1]) * 0.25
				if ceil_y[i] > -INF:
					ys[i] = maxf(ceil_y[i], avg)
				else:
					ys[i] = maxf(ys[i], avg) if (ceil_y[i - 1] > -INF or ceil_y[i + 1] > -INF) else avg
	for i in BACK_SEGMENTS + 1:
		back[i] = Vector3(xs[i], ys[i], zs[i])

	var out := PackedVector3Array()
	out.append_array(front)
	for i in range(1, back.size()):
		out.append(back[i])
	return out


func _horse_clear_data(h: Node3D) -> Dictionary:
	var h_inv := h.global_transform.orthonormalized().affine_inverse()
	var withers := float(h.size.get("withers", 1.3))
	var neck: Array = []
	var prof_x := PackedFloat32Array()
	var prof_z := PackedFloat32Array()
	var prof_y := PackedFloat32Array()
	var prof_hw := PackedFloat32Array()
	if h.has_method("body_clearance"):
		var info: Dictionary = h.body_clearance()
		withers = float(info.withers)
		neck = info.neck
		if info.has("profile"):
			for row: Dictionary in info.profile:
				var loc: Vector3 = h_inv * (row.at as Vector3)
				prof_x.append(loc.x)
				prof_z.append(loc.z)
				prof_y.append((row.at as Vector3).y)
				prof_hw.append(float(row.hw))
	return {
		"inv": h_inv,
		"withers": withers,
		"half_w": float(h.size.get("width", 0.56)) * 0.5,
		"nose": float(h.size.get("nose", -1.0)),
		"rump": float(h.size.get("rump", 0.95)),
		"fallback_y": h.global_position.y + maxf(float(h.size.get("height", 1.2)), withers) + 0.04,
		"prof_x": prof_x,
		"prof_z": prof_z,
		"prof_y": prof_y,
		"prof_hw": prof_hw,
		"neck": neck,
		"neck_r": (0.21 if h.get("kind") == "ox" else 0.145) * withers,
	}


func _board_clear_data() -> Dictionary:
	if not is_instance_valid(cart) or not cart.has_method("front_board"): return {}
	var fb: Dictionary = cart.front_board()
	if fb.is_empty(): return {}
	var xf := cart.global_transform.orthonormalized()
	return {
		"xf": xf,
		"inv": xf.affine_inverse(),
		"z": float(fb.z),
		"half_x": float(fb.half_x) + 0.06,
		"top": float(fb.top),
	}


func _clear_neck(p: Vector3, info: Dictionary, out_dir: Vector3) -> Vector3:
	var neck: Array = info.neck
	if neck.is_empty(): return p
	var neck_r: float = info.neck_r
	for idx in neck.size():
		var c: Vector3 = neck[idx]
		var r := neck_r * lerpf(1.15, 0.82, float(idx) / maxf(1.0, float(neck.size() - 1)))
		var d := p - c
		if d.length() < r:
			var push := (out_dir * 0.78 + Vector3.UP * 0.62).normalized()
			p += push * (r - d.length() + 0.02)
	return p


## Minimum world Y needed to clear the horse's actual dorsal hide surface at `p`, or -INF if outside the body.
func _horse_ceiling(p: Vector3, info: Dictionary) -> float:
	var loc: Vector3 = (info.inv as Transform3D) * p
	var px: PackedFloat32Array = info.prof_x
	var pz: PackedFloat32Array = info.prof_z
	var py: PackedFloat32Array = info.prof_y
	var phw: PackedFloat32Array = info.prof_hw
	var n := pz.size()
	if n >= 2:
		if loc.z < pz[0] - 0.04 or loc.z > pz[n - 1] + 0.08: return -INF
		var idx := 0
		while idx < n - 2 and pz[idx + 1] < loc.z:
			idx += 1
		var span := maxf(pz[idx + 1] - pz[idx], 1e-4)
		var u := clampf((loc.z - pz[idx]) / span, 0.0, 1.0)
		var spine_x := lerpf(px[idx], px[idx + 1], u)
		var hw := lerpf(phw[idx], phw[idx + 1], u)
		var lat := absf(loc.x - spine_x)
		if lat > hw + 0.055: return -INF
		var top_y := lerpf(py[idx], py[idx + 1], u)
		var frac := clampf((lat / maxf(hw, 0.06) - 0.50) / 0.50, 0.0, 1.0)
		return top_y - frac * frac * 0.022 * float(info.withers) + 0.032
	if loc.z < float(info.nose) or loc.z > float(info.rump) + 0.06 or absf(loc.x) > float(info.half_w) + 0.045:
		return -INF
	return float(info.fallback_y)


## Minimum world Y needed to clear the cart's front board at `p`, or -INF if not over the board.
func _board_ceiling(p: Vector3, fb: Dictionary) -> float:
	var loc: Vector3 = (fb.inv as Transform3D) * p
	var bz: float = fb.z
	if absf(loc.x) > float(fb.half_x) or absf(loc.z - bz) > 0.14: return -INF
	return ((fb.xf as Transform3D) * Vector3(loc.x, float(fb.top) + 0.032, bz)).y


func _hand(side_sign: float) -> Vector3:
	if hand_at.is_valid():
		var p: Variant = hand_at.call(side_sign)
		if p is Vector3 and (p as Vector3).is_finite(): return p
	if is_instance_valid(person) and person.has_method("palm"):
		var sname := "left" if side_sign < 0.0 else "right"
		return person.palm(sname)
	return horse.rein(side_sign)


func _emit_bight(hl: Vector3, hr: Vector3, hint: Vector3) -> void:
	if hl.distance_to(hr) > 0.01 and hl.distance_to(hr) < 1.2:
		var bight := PackedVector3Array()
		bight.resize(BIGHT_SEGMENTS + 1)
		var drop := clampf(0.04 + hl.distance_to(hr) * 0.08, 0.03, 0.12)
		for i in BIGHT_SEGMENTS + 1:
			var t := float(i) / float(BIGHT_SEGMENTS)
			bight[i] = hl.lerp(hr, t) - Vector3.UP * (drop * 4.0 * t * (1.0 - t))
		_emit_ribbon(bight, hint)


func _emit_terret(center: Vector3, basis: Basis) -> void:
	const SIDES := 12
	var r_out := TERRET_RADIUS
	var r_in := TERRET_RADIUS * 0.72
	var axis_x := basis.x
	var axis_y := basis.y
	var normal := basis.z
	for i in SIDES:
		var a0 := TAU * float(i) / float(SIDES)
		var a1 := TAU * float(i + 1) / float(SIDES)
		var d0 := axis_x * cos(a0) + axis_y * sin(a0)
		var d1 := axis_x * cos(a1) + axis_y * sin(a1)
		var o0 := center + d0 * r_out
		var o1 := center + d1 * r_out
		var i0 := center + d0 * r_in
		var i1 := center + d1 * r_in
		_terret_mesh.surface_set_normal(normal)
		_terret_mesh.surface_add_vertex(i0)
		_terret_mesh.surface_add_vertex(o0)
		_terret_mesh.surface_add_vertex(o1)
		_terret_mesh.surface_add_vertex(i0)
		_terret_mesh.surface_add_vertex(o1)
		_terret_mesh.surface_add_vertex(i1)


func _emit_ribbon(pts: PackedVector3Array, hint: Vector3) -> void:
	var half := WIDTH * 0.5
	var n := pts.size()
	if n < 2: return
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_n := Vector3.UP
	for i in n:
		var tangent := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var across := tangent.cross(hint)
		if across.length_squared() < 1e-6: across = tangent.cross(Vector3.UP)
		if across.length_squared() < 1e-6: across = Vector3.RIGHT
		across = across.normalized()
		var norm := across.cross(tangent).normalized()
		var pl := pts[i] - across * half
		var pr := pts[i] + across * half
		if i > 0:
			_mesh.surface_set_normal(prev_n)
			_mesh.surface_add_vertex(prev_l)
			_mesh.surface_add_vertex(prev_r)
			_mesh.surface_set_normal(norm)
			_mesh.surface_add_vertex(pl)
			_mesh.surface_set_normal(prev_n)
			_mesh.surface_add_vertex(prev_r)
			_mesh.surface_set_normal(norm)
			_mesh.surface_add_vertex(pr)
			_mesh.surface_add_vertex(pl)
		prev_l = pl
		prev_r = pr
		prev_n = norm
