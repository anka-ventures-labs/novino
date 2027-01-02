extends RefCounted
## Every blow Novino knows: Atum World's boxing and Muay Thai with the books of data/novino/forms on top, and which of them a style or a thing in the hand
## uses. Nothing of Atum's is changed. Its book is read as it is and ours are added to that copy.
##
##   var forms := Forms.new()
##   var fight = Freeflow.new(host, forms.book)
##   forms.book.rules = forms.rules.wing_chun            the same blows, other keys
##   Forms.collars(library, rig)                         after Motions.teach, all three: collar bones at rest,
##   Forms.grip(library, rig, moves, root)               both hands round what a clip holds,
##   Forms.thumbs(library, rig, moves)                   and thumbs over closed fingers
##
## Ours have the shape that fighting/README.md gives, and may also say:
##   steps     receive -> where the recoil of each blow of a string begins, so that one clip answers all of them
##   props     what is held -> its guard and its block. A rule with "prop" is for that thing only
##   hits      settle     he gets there at once and stands still before he strikes
##             stays      whoever is sent away by it keeps their feet
##             aims       false: it goes where the clip has it and not to the height of the other, see place/footwork.gd
##             interrupts it ends a wind-up however light it is
##   poses     tip        which way the thing in the right hand points. +Z is ahead, as everywhere

const ATUM := "res://addons/anka_world/fighting/"
const OURS := "res://data/novino/forms/"
const STYLES := ["boxing", "muay_thai", "wing_chun"]
const BEND := 1.05       # as far as a wrist gives, in radians

var book
## Style or thing -> the rows of the book in order.
var rules := {}
## Form -> the file it stands in.
var from := {}
var steps := {}
var props := {}
## What is wrong with our own books. Empty is well.
var wrong: PackedStringArray = []


func _init(folder := OURS) -> void:
	book = load(ATUM + "book.gd").new()
	var rows := {}
	var theirs := {}
	for id in ["boxing", "muay_thai"]:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ATUM + "forms/%s.json" % id))
		rows[id] = data.rules
		for hit in data.hits: from[hit] = id
		for table in ["moves", "hits", "contact", "blend_s"]: theirs.get_or_add(table, {}).merge(data.get(table, {}))
	# Since its fourth round Atum reads more: our own Wing Chun, bat and broom, which it took over, and holds for a host that Novino does not use. Ours come from our own files, and what nobody
	# here does need not be baked for every skeleton.
	for table in theirs: for id in book[table].keys(): if not theirs[table].has(id): book[table].erase(id)
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() != "json": continue
		var data = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file)))
		if not data is Dictionary or not data.has_all(["moves", "hits", "contact", "rules"]):
			_bad("%s is no book of forms" % file)
			continue
		rows[file.get_basename()] = data.rules
		_add(data, file.get_basename())
	for id in from: _whole(id)
	# A hold is a hold in every style. Whoever knows Wing Chun still has the rest.
	var holds: Array = rows.muay_thai.filter(func(row): return row.when.clip == "grab" or row.when.get("answer") == "clinch")
	rules.boxing = holds + rows.boxing
	rules.muay_thai = rows.muay_thai + rows.boxing
	rules.wing_chun = holds + rows.get("wing_chun", []) + rows.muay_thai + rows.boxing
	for kind in props:
		rules[kind] = []
		for row in rows.props_nonlethal:
			if row.when.get("prop") != kind: continue
			var when: Dictionary = row.when.duplicate()
			when.erase("prop")
			rules[kind].append({"when": when, "use": row.use})
	for table in rules.values():
		for row in table:
			for id in row.use if row.use is Array else [row.use]: if not book.hits.has(id): _bad("a rule wants %s, which is no hit" % id)
	for line in wrong: push_error("Forms: " + line)


func _bad(what: String) -> void:
	wrong.append(what)


func _add(data: Dictionary, name: String) -> void:
	for id in data.moves:
		if book.moves.has(id):
			_bad("two clips are called " + id)
			continue
		var move: Array = data.moves[id]
		for i in range(2, move.size()):
			for key in move[i][1]:
				var v = move[i][1][key]
				if v is Array: move[i][1][key] = Vector3(v[0], v[1], v[2])
		book.moves[id] = move
	book.hits.merge(data.hits)
	book.contact.merge(data.contact)
	# The first fighting/ had no such table.
	if "blend_s" in book: book.blend_s.merge(data.get("blend_s", {}))
	for hit in data.hits: from[hit] = name
	steps.merge(data.get("steps", {}))
	props.merge(data.get("props", {}))


func _whole(id: String) -> void:
	var hit: Dictionary = book.hits[id]
	if not hit.has_all(["next", "energy", "reach", "spacing", "feel", "receive"]): _bad(id + " is not complete")
	elif not book.moves.has(id) or not book.moves.has(hit.receive) or not book.contact.has(id): _bad("%s has no clip, no contact or no receive" % id)
	elif hit.next < book.contact[id] or book.contact[id] > book.moves[id][0]: _bad("%s lands after it is over" % id)
	elif book.contact.has(hit.receive) and absf(book.contact[hit.receive] - book.contact[id]) > 1.0 / 60.0: _bad("%s and %s do not meet" % [id, hit.receive])


# --- what is held

## Which way a thing in the hand points at `t` seconds of a clip, in the space of the figure. Zero if the clip does not say.
static func tip(move: Array, t: float) -> Vector3:
	if not move[2][1].has("tip"): return Vector3.ZERO
	var i := 2
	while i < move.size() - 2 and t > move[i + 1][0]: i += 1
	var a: Vector3 = move[i][1].tip.normalized()
	var b: Vector3 = move[i + 1][1].tip.normalized()
	# Evenly round, for a swing does not halt between two keys.
	return a.slerp(b, clampf((t - move[i][0]) / (move[i + 1][0] - move[i][0]), 0.0, 1.0)).normalized()


## A hand as its bone sees it: the line across the knuckles from the little finger to the first, the way to the knuckles, the way the palm looks, and the
## middle of what a closed fist holds. Fingers fold towards `palm`, which test_arena.gd checks: once it was the back of the hand.
static func fist(rig: Skeleton3D, side: String) -> Dictionary:
	var hand := rig.get_bone_global_rest(rig.find_bone(side + "Hand")).affine_inverse()
	var at := func(bone: String) -> Vector3: return hand * rig.get_bone_global_rest(rig.find_bone(side + bone)).origin
	var along: Vector3 = (at.call("IndexProximal") - at.call("LittleProximal")).normalized()
	var middle: Vector3 = at.call("MiddleProximal")
	var palm := middle.cross(along).normalized() * (-1.0 if side == "Right" else 1.0)
	return {"along": along, "ahead": middle.normalized(), "middle": middle * 0.88 + palm * 0.026, "palm": palm}


## Turns forearms and wrists of every clip with a `tip` until the knuckles lie along what is held, and brings the left fist onto it, wherever along it the
## clip has that hand. The arms were set by where the wrists are, which says nothing about how they grip.
static func grip(library: AnimationLibrary, rig: Skeleton3D, moves: Dictionary, root: Node) -> void:
	var model := rig.transform.basis
	var node := rig.get_parent()
	while rig != root and node != root:
		model = node.transform.basis * model
		node = node.get_parent()
	model = model.orthonormalized().inverse()
	for id in moves:
		if not moves[id][2][1].has("tip") or not library.has_animation(id): continue
		var clip := library.get_animation(id)
		var path := str(clip.track_get_path(0)).get_slice(":", 0)
		# Where the right fist is by now, picture by picture.
		var holds := PackedVector3Array()
		for side in ["Right", "Left"]:
			var chain := []
			var bone := rig.find_bone(side + "Hand")
			while bone >= 0:
				chain.push_front([bone, clip.find_track(NodePath("%s:%s" % [path, rig.get_bone_name(bone)]), Animation.TYPE_ROTATION_3D)])
				bone = rig.get_bone_parent(bone)
			var hand: int = chain[-1][1]
			var how := fist(rig, side)
			var to_elbow := rig.get_bone_rest(chain[-2][0]).origin
			var to_wrist := rig.get_bone_rest(chain[-1][0]).origin
			var way := 0.0
			var part := 0.0
			var before := []
			for k in clip.track_get_key_count(hand):
				var t := clip.track_get_key_time(hand, k)
				var above := Quaternion.IDENTITY
				var shoulder := Vector3.ZERO
				for i in chain.size() - 2:
					shoulder += above * rig.get_bone_rest(chain[i][0]).origin
					if i < chain.size() - 3: above *= _turn(rig, clip, chain[i], t)
				var arm := [above * _turn(rig, clip, chain[-3], t)]
				arm.append(arm[0] * _turn(rig, clip, chain[-2], t))
				arm.append(arm[1] * _turn(rig, clip, chain[-1], t))
				var tip_ := (model * tip(moves[id], t)).normalized()
				# The left holds it whichever way round is nearer.
				if way == 0.0: way = 1.0 if side == "Right" or (arm[2] * how.along).dot(tip_) > -0.2 else -1.0
				if side == "Right":
					_close(arm, to_wrist, how.along, tip_)
					holds.append(shoulder + arm[0] * to_elbow + arm[1] * to_wrist + arm[2] * how.middle)
				else:
					var from: Vector3 = shoulder + arm[0] * to_elbow + arm[1] * to_wrist + arm[2] * how.middle - holds[k]
					var along := from.dot(tip_)
					# Above or below the right hand, all through the clip, and nearer to it where the arm is too short.
					if part == 0.0: part = 1.0 if along > 0.0 else -1.0
					along = maxf(along * part, 0.085)
					# Two ways of holding it can be equally near. It stays with the one of the picture before.
					if before:
						arm[1] = before[1]
						arm[2] = before[2]
					# The wrist turns while the arm reaches, so again and again.
					for i in 12:
						_close(arm, to_wrist, how.along, tip_ * way)
						var goal: Vector3 = holds[k] + tip_ * along * part - arm[2] * how.middle - shoulder
						while along > 0.1 and goal.length() > to_elbow.length() + to_wrist.length() - 0.012:
							along -= 0.01
							goal -= tip_ * 0.01 * part
						_reach(arm, to_elbow, to_wrist, goal)
					before = arm.duplicate()
				clip.track_set_key_value(chain[-3][1], k, (above.inverse() * arm[0]).normalized())
				clip.track_set_key_value(chain[-2][1], k, (arm[0].inverse() * arm[1]).normalized())
				clip.track_set_key_value(hand, k, (arm[1].inverse() * arm[2]).normalized())


# Rolls the forearm and then bends the wrist until `knuckles` lie along `want`. `arm` is how upper arm, forearm and hand are turned.
static func _close(arm: Array, to_wrist: Vector3, knuckles: Vector3, want: Vector3) -> void:
	var along: Vector3 = (arm[1] * to_wrist).normalized()
	var flat := want.slide(along)
	var line: Vector3 = arm[2] * knuckles
	var turned := Quaternion(along, line.slide(along).signed_angle_to(flat, along) * smoothstep(0.08, 0.4, flat.length()))
	arm[1] = turned * arm[1]
	arm[2] = turned * arm[2]
	line = arm[2] * knuckles
	var axis := line.cross(want)
	if axis.length() > 1e-4: arm[2] = Quaternion(axis.normalized(), minf(line.angle_to(want), BEND)) * arm[2]


# Moves the wrist to `goal`, seen from the shoulder, with the elbow on the side it was on. The hand itself keeps looking where it did.
static func _reach(arm: Array, to_elbow: Vector3, to_wrist: Vector3, goal: Vector3) -> void:
	var elbow: Vector3 = arm[0] * to_elbow
	var a := to_elbow.length()
	var b := to_wrist.length()
	var far := clampf(goal.length(), absf(a - b) + 0.01, a + b - 0.004)
	var way := goal.normalized()
	var share := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	var bent := way * a * share + elbow.slide(way).normalized() * a * sqrt(1.0 - share * share)
	var first := Quaternion(elbow.normalized(), bent.normalized())
	for i in 2: arm[i] = first * arm[i]
	arm[1] = Quaternion((arm[1] * to_wrist).normalized(), (way * far - bent).normalized()) * arm[1]


static func _turn(rig: Skeleton3D, clip: Animation, link: Array, t: float) -> Quaternion:
	return clip.rotation_track_interpolate(link[1], t) if link[1] >= 0 else rig.get_bone_rest(link[0]).basis.get_rotation_quaternion()


## fighting/ says nothing of the collar bones, so they stay as the last walk or idle left them and both hands are 4 to 8 cm from where they were set. Every
## clip gets them at rest.
static func collars(library: AnimationLibrary, rig: Skeleton3D) -> void:
	for id in library.get_animation_list():
		var clip := library.get_animation(id)
		var path := str(clip.track_get_path(0)).get_slice(":", 0)
		for bone in ["LeftShoulder", "RightShoulder"]:
			var at := NodePath(path + ":" + bone)
			if rig.find_bone(bone) < 0 or clip.find_track(at, Animation.TYPE_ROTATION_3D) >= 0: continue
			var track := clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(track, at)
			clip.rotation_track_insert_key(track, 0.0, rig.get_bone_rest(rig.find_bone(bone)).basis.get_rotation_quaternion())


## Lays the thumb over the closed fingers, as far as each hand is closed. fighting/ turns it about the line of the knuckles like a finger, so on its fists
## it stands off to the side.
static func thumbs(library: AnimationLibrary, rig: Skeleton3D, moves: Dictionary) -> void:
	for side in ["Left", "Right"]:
		var how := fist(rig, side)
		var bones := ["ThumbMetacarpal", "ThumbProximal", "ThumbDistal"].map(func(part): return rig.find_bone(side + part))
		var hand := rig.find_bone(side + "Hand")
		if -1 in bones or rig.get_bone_parent(bones[0]) != hand: continue
		# Where each joint points in a fist: along the hand, then over the second joints of the first two fingers.
		var points := [how.ahead * 0.55 + how.palm * 0.80 + how.along * 0.12, how.ahead * 0.45 + how.palm * 0.62 - how.along * 0.62, how.ahead * 0.15 + how.palm * 0.05 - how.along]
		var above := Quaternion.IDENTITY
		var closed: Array[Quaternion] = []
		for i in 3:
			var rest := rig.get_bone_rest(bones[i]).basis.get_rotation_quaternion()
			var along: Vector3 = rig.get_bone_rest(bones[mini(i + 1, 2)]).origin.normalized()
			var now := above * rest
			var turned: Quaternion = Quaternion((now * along).normalized(), points[i].normalized()) * now
			closed.append((above.inverse() * turned).normalized())
			above = turned
		for id in moves:
			if not library.has_animation(id): continue
			var clip := library.get_animation(id)
			var path := str(clip.track_get_path(0)).get_slice(":", 0)
			var curl := clip.find_track(NodePath(path + ":" + side + "MiddleProximal"), Animation.TYPE_ROTATION_3D)
			if curl < 0: continue
			var open := rig.get_bone_rest(rig.find_bone(side + "MiddleProximal")).basis.get_rotation_quaternion()
			for i in 3:
				var track := clip.find_track(NodePath(path + ":" + rig.get_bone_name(bones[i])), Animation.TYPE_ROTATION_3D)
				if track < 0: continue
				var rest := rig.get_bone_rest(bones[i]).basis.get_rotation_quaternion()
				for k in clip.track_get_key_count(track):
					# A finger folds 1.18 at its root in a full fist.
					var shut := clampf(open.angle_to(clip.track_get_key_value(curl, k)) / 1.18, 0.0, 1.0)
					clip.track_set_key_value(track, k, rest.slerp(closed[i], shut))
