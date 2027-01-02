extends Node3D
## The camera and the film lights of a cutscene. Neon's script has one camera for a whole shot. data/novino/staging.json may cut inside it: who says a line
## is seen saying it, and whoever it is meant for is seen hearing it. scenes.gd says which shot it is and at what time, this file where the lens stands.
##
## A cut is {"at": when, …} and either
##   "cam": {"from", "to", "fov", "dolly", "then"}    as in the script, in the frame of the stage
##   "on": tag or [tags]     their faces, as they stand when it is cut to
##     "size"   metres from the lower to the upper black bar at their distance, or one of SIZES
##     "turn"   degrees from where they look to where the lens stands (28). It stays on the side of the stage that the script films from, so nobody swaps
##              sides; a negative number goes to the other side on purpose
##     "over"   somebody whose shoulder is in the foreground
##     "to"     who or what they look at, if it is not whoever is nearest
##     "high"   metres of the lens over their eyes
##     "fov"    the lens (30)
## and for both
##   "push", "slide", "rise"   metres that the camera goes on, sideways and up, from the first to the last picture of the cut
##   "follow"   somebody it goes along with
##   "only"     whom the picture holds, everybody else waits outside
##   "safe"     goes round walls by itself, for talks that may be held anywhere
##   "sharp"    no blur behind, or "deep": metres behind the person that are sharp too
##   "light"    how strong the key light on people is, "rim" the one from behind, "warm" true for lamps in place of the day

const BAR := 0.115
const SHOWN := 1.0 - 2.0 * BAR
const WIDE := 16.0 / 9.0
const SIZES := {"eyes": 0.40, "close": 0.56, "chest": 0.78, "waist": 1.15, "knees": 1.55, "full": 2.2}
## The layer of place/faces.gd that only people wear. What a film crew puts up lights them and no wall.
const PEOPLE := 1 << 21
## By night the cast of a film stands on this layer and no longer on the first. A camera sees it, and a lamp can leave it out.
const CAST := 1 << 14
## So many lamps of the town light the cast, the ones that give their faces most.
const LAMPS := 3
## How far a light goes beyond the face it is for, in times of its distance. The graphics card asks each point of the picture within its reach about it, even where
## nobody stands, so a reach of 9 m for every light cost 2 to 3 ms in a close picture.
const REACH := 1.7

var scenes
## What the cut was worked out to be: eye, look, goes, turns, fov, and the middle of whoever it is about.
var at := {}
var on := {}
var _which := -1
var _shot := -1
var _from := {}
var _key := OmniLight3D.new()
var _rim := OmniLight3D.new()
var _time := 0.0
## The lamps of the town, those that leave the cast out in this cut, and how much light the faces miss by that.
var _town: Array = []
var _spared: Array = []
var _lost := 0.0


func setup(host) -> void:
	scenes = host
	for light: OmniLight3D in [_key, _rim]:
		light.omni_attenuation = 0.8
		light.light_cull_mask = PEOPLE
		light.light_specular = 0.35
		light.light_volumetric_fog_energy = 0.0
		light.shadow_enabled = false
		light.hide()
		add_child(light)


func rest() -> void:
	_thin(Vector3.INF)
	_town = []
	_key.hide()
	_rim.hide()
	at = {}
	on = {}
	_which = -1
	_shot = -1
	if scenes.sandbox.main and scenes.sandbox.main.rig: scenes.sandbox.main.rig.lens = 1.0


## The middle between somebody's eyes, and the way they face.
static func face(actor) -> Array:
	var rig: Skeleton3D = actor.skeleton
	var i: int = actor._bones.Head
	var head := rig.global_transform * rig.get_bone_global_pose(i) * Transform3D(rig.get_bone_global_rest(i).basis.inverse(), Vector3.ZERO)
	var front := (head.basis * Vector3.BACK).normalized()
	return [head.origin + (head.basis * Vector3.UP).normalized() * 0.085 + front * 0.085, front]


## After everybody has moved. Returns whether the camera is this file's.
func step(dt: float, shot: int, now: Dictionary, t: float) -> bool:
	_time += dt
	var cuts: Array = now.cuts
	var main = scenes.sandbox.main
	if cuts.is_empty():
		if main.rig: main.rig.lens = now.extra.get("exposure", 1.0)
		on = {}
		return false
	var i := 0
	while i < cuts.size() - 1 and t >= cuts[i + 1].t: i += 1
	var fresh := i != _which or shot != _shot
	if fresh:
		if shot != _shot: _town = []
		_which = i
		_shot = shot
		on = cuts[i]
		_from = {}
	# People take a picture to stand where a cut puts them.
	if fresh or t - on.t < 0.04 or scenes._settling > 0:
		_aim(now.at)
		seen()
		if scenes.late: _thin(Vector3.INF if now.extra.get("unlit", false) else at.middle)
	var till: float = cuts[i + 1].t if i < cuts.size() - 1 else scenes.cinema._length
	var k := clampf((t - on.t) / maxf(till - on.t, 0.001), 0.0, 1.0)
	# It sets off and arrives softly, and is on its way in between.
	k = lerpf(k, smoothstep(0.0, 1.0, k), 0.6)
	var eye: Vector3 = at.eye.lerp(at.goes, k)
	var look: Vector3 = at.look.lerp(at.turns, k)
	if on.has("follow") and scenes.cinema.cast.has(on.follow):
		var who = scenes.cinema.cast[on.follow]
		if _from.is_empty(): _from = {"at": who.global_position, "by": Vector3.ZERO}
		_from.by = _from.by.lerp(who.global_position - _from.at, 1.0 - exp(-7.0 * dt))
		eye += _from.by
		look += _from.by
	# Nobody holds a camera quite still.
	var hand: Vector3 = Vector3(sin(_time * 0.83), sin(_time * 1.31 + 1.0), sin(_time * 0.67 + 2.0)) * 0.0035 * at.gap
	var camera: Camera3D = scenes.cinema.camera
	camera.look_at_from_position(eye, look + hand)
	camera.fov = lerpf(at.fov, at.fov_to, k)
	if main.rig: main.rig.lens = on.get("exposure", now.extra.get("exposure", 1.0))
	_light(now, eye)
	return true


# Before Vincom some twenty lamps without a shadow reach everybody. In a close picture each strand of hair asked all of them, 10 to 24 ms. So the strongest light the cast, and the
# film lights give back what the others gave. Streets, walls and cars keep all of their light.
func _thin(middle: Vector3) -> void:
	for light in _spared: if is_instance_valid(light): _mask(light, light.light_cull_mask | CAST)
	_spared = []
	_lost = 0.0
	if not middle.is_finite(): return
	if _town.is_empty():
		for light: Light3D in scenes.sandbox.main.find_children("*", "Light3D", true, false):
			if not light is DirectionalLight3D and not scenes.is_ancestor_of(light) and light.light_cull_mask & CAST: _town.append(light)
	var near := []
	for light in _town:
		if is_instance_valid(light) and light.is_visible_in_tree():
			var gives := _gives(light, middle)
			if light.global_position.distance_to(middle) < _far(light) + 6.0: near.append([gives, light])
	near.sort_custom(func(a, b): return a[0] > b[0])
	for row in near.slice(LAMPS):
		_mask(row[1], row[1].light_cull_mask & ~CAST)
		_spared.append(row[1])
		_lost += row[0]


# The engine links a lamp with whatever stands on a layer of its mask, and unlinks by the mask and the layers of that moment. Changed in between, links stay behind that nobody
# takes away ("indexing did not unpair geometries from light"), and when the lamp goes, the game crashes. What is not seen has no links.
static func _mask(light: Light3D, to: int) -> void:
	RenderingServer.instance_set_visible(light.get_instance(), false)
	light.light_cull_mask = to
	RenderingServer.instance_set_visible(light.get_instance(), light.is_visible_in_tree())


## Puts something that is drawn on other layers, for the same reason while it is not seen.
static func moves(part: VisualInstance3D, layers: int) -> void:
	if part.layers == layers: return
	RenderingServer.instance_set_visible(part.get_instance(), false)
	part.layers = layers
	RenderingServer.instance_set_visible(part.get_instance(), part.is_visible_in_tree())


static func _far(light: Light3D) -> float: return light.spot_range if light is SpotLight3D else light.omni_range if light is OmniLight3D else 30.0


# How much of a lamp arrives somewhere, as the engine reckons it.
static func _gives(light: Light3D, where: Vector3) -> float:
	var way: Vector3 = where - light.global_position
	var d := maxf(way.length(), 0.1)
	var falls: float = light.spot_attenuation if light is SpotLight3D else light.omni_attenuation if light is OmniLight3D else 1.0
	var out: float = light.light_energy * light.light_color.get_luminance() * pow(maxf(1.0 - pow(d / _far(light), 4.0), 0.0), 2.0) * pow(d, -falls)
	if light is SpotLight3D:
		var edge := cos(deg_to_rad(light.spot_angle))
		var along := maxf((way / d).dot(-light.global_basis.z.normalized()), edge)
		out *= 1.0 - pow((1.0 - along) / maxf(1.0 - edge, 0.0001), light.spot_angle_attenuation)
	return out


# Who is not in the picture waits outside. So does whoever would stand between the lens and the face that it is about: a film sends them off as well.
func seen() -> void:
	var cast: Dictionary = scenes.cinema.cast
	var wanted: Array = [] if not on.has("on") else on.on if on.on is Array else [on.on]
	for tag in cast:
		var shown: bool = scenes.cinema._placed.has(tag) and (not on.has("only") or on.only.has(tag))
		if shown and wanted and tag not in wanted and on.get("over", "") != tag:
			var here: Vector3 = cast[tag].global_position
			for other in wanted:
				var to: Vector3 = (cast[other].global_position - at.eye).slide(Vector3.UP)
				var mine: Vector3 = (here - at.eye).slide(Vector3.UP)
				var along := mine.dot(to.normalized())
				if along > -0.3 and along < to.length() - 0.3 and (mine - to.normalized() * along).length() < 0.52: shown = false
		cast[tag].visible = shown


func _spot(where: Variant, frame: Transform3D) -> Vector3:
	if where is Array: return frame * Vector3(where[0], where[1], where[2])
	return face(scenes.cinema.cast[where])[0]


func _aim(frame: Transform3D) -> void:
	var fov: float = on.get("fov", 30.0)
	if on.has("cam"):
		var cam: Dictionary = on.cam
		var eye := _spot(cam.from, frame)
		var look := _spot(cam.to, frame)
		at = {"eye": eye, "look": look, "goes": eye + frame.basis * _vector(cam.get("dolly", [0, 0, 0])), "turns": look + frame.basis * _vector(cam.get("then", [0, 0, 0])), "fov": scenes.open_up(cam.fov),
			"fov_to": scenes.open_up(cam.get("fov_to", cam.fov)), "middle": _spot(on.get("lights", cam.to), frame)}
		at.focus = at.middle if on.has("lights") else at.look
	else:
		_portrait(frame, fov)
		# Where a talk happens nobody has looked beforehand whether there is a wall behind the camera. It goes round or comes nearer until there is none.
		if on.get("safe", false) and _walled():
			var own := on
			for other in [{"turn": 12.0}, {"turn": 48.0}, {"fov": fov * 1.5}, {"fov": fov * 1.5, "turn": 50.0}, {"turn": -28.0}, {"turn": -28.0, "fov": fov * 1.5}, {"fov": fov * 2.0, "turn": 15.0}]:
				on = own.merged(other, true)
				on.erase("over")
				if own.has("over") and not on.has("to"): on.to = own.over
				_portrait(frame, on.get("fov", fov))
				if not _walled(): break
			on = own
	var ahead: Vector3 = (at.look - at.eye).normalized()
	var right := ahead.cross(Vector3.UP).normalized()
	at.goes += ahead * on.get("push", 0.0) + right * on.get("slide", 0.0) + Vector3.UP * on.get("rise", 0.0)
	at.turns += right * on.get("slide", 0.0) * on.get("pan", 0.6) + Vector3.UP * on.get("rise", 0.0) * 0.5
	at.gap = at.eye.distance_to(at.focus)


func _walled() -> bool:
	var ground = scenes.sandbox.main.town.footing
	return ground.taken(at.eye, 0.15) or ground.hit(at.middle, at.eye, 0.15) >= 0


func _portrait(frame: Transform3D, fov: float) -> void:
	var cast: Dictionary = scenes.cinema.cast
	var tags: Array = on.on if on.on is Array else [on.on]
	var middle := Vector3.ZERO
	for tag in tags: middle += _spot(tag, frame) / tags.size()
	var tall: float = SIZES.get(on.get("size", "chest"), 0.0) if on.get("size", "chest") is String else float(on.size)
	var towards: Vector3
	if tags.size() > 1:
		# Two people or more: across the line between the outermost of them.
		var a := _spot(tags[0], frame)
		var b := _spot(tags[-1], frame)
		tall = maxf(tall, ((a - b).slide(Vector3.UP).length() + 0.75) / (WIDE / SHOWN) )
		towards = (b - a).slide(Vector3.UP).normalized().rotated(Vector3.UP, PI / 2)
		if towards.dot(frame.basis.z) < 0.0: towards = -towards
		if on.has("to"): towards = (_spot(on.to, frame) - middle).slide(Vector3.UP).normalized()
	elif on.has("over") and not on.has("to"): towards = (_spot(on.over, frame) - middle).slide(Vector3.UP).normalized()
	elif on.has("to"): towards = (_spot(on.to, frame) - middle).slide(Vector3.UP).normalized()
	else:
		# Whoever stands nearest in front of them, and not whoever stands beside them.
		towards = -cast[tags[0]].global_basis.z
		var ahead := towards
		var least := 6.0
		for tag in cast:
			if tag in tags or not cast[tag].visible: continue
			var gap: float = cast[tag].global_position.distance_to(cast[tags[0]].global_position)
			var way := ((cast[tag].global_position - cast[tags[0]].global_position) as Vector3).slide(Vector3.UP).normalized()
			if gap < least and gap > 0.1 and way.dot(ahead) > 0.55:
				least = gap
				towards = way
	var turn: float = on.get("turn", 12.0 if tags.size() > 1 and not on.has("to") else 28.0)
	var ways := [towards.rotated(Vector3.UP, deg_to_rad(absf(turn))), towards.rotated(Vector3.UP, -deg_to_rad(absf(turn)))]
	if ways[0].dot(frame.basis.z) < ways[1].dot(frame.basis.z): ways.reverse()
	var way: Vector3 = ways[0] if turn >= 0.0 else ways[1]
	var eye: Vector3
	if on.has("over"):
		# Behind the ear of whoever listens, a hand's breadth outside the shoulder.
		var other := _spot(on.over, frame)
		var along := (other - middle).slide(Vector3.UP)
		var side := Vector3.UP.cross(along.normalized())
		if side.dot(way) < 0.0: side = -side
		eye = middle + along + along.normalized() * on.get("back", 0.75) + side * on.get("beside", 0.40)
		eye.y = lerpf(middle.y, other.y, 0.5) + on.get("high", 0.08)
		fov = rad_to_deg(2.0 * atan(tall * 0.5 / SHOWN / eye.distance_to(middle)))
	else:
		eye = middle + way * (tall * 0.5 / SHOWN / tan(deg_to_rad(fov) * 0.5))
		eye.y += on.get("high", 0.02)
	# Eyes stand a third below the upper bar, and there is room in front of a face.
	var right := (middle - eye).slide(Vector3.UP).normalized().cross(Vector3.UP)
	var room := towards.dot(right) * tall * 0.46 if tags.size() == 1 else 0.0
	if on.has("over"): room = signf((_spot(on.over, frame) - eye).dot(right)) * tall * 0.10
	var look: Vector3 = middle + right * (room + on.get("aside", 0.0)) - Vector3.UP * tall * on.get("drop", clampf(0.10 + tall * 0.11, 0.12, 0.30))
	at = {"eye": eye, "look": look, "goes": eye, "turns": look, "fov": fov, "fov_to": fov, "middle": middle, "focus": middle, "towards": towards}


# As a lens does: sharp where the shot looks, softer before and behind.
func focus(lens: CameraAttributesPractical) -> void:
	var gap: float = scenes.cinema.camera.global_position.distance_to(at.focus)
	lens.dof_blur_far_enabled = not on.get("sharp", false)
	lens.dof_blur_far_distance = gap + on.get("deep", 0.45 + gap * 0.25)
	lens.dof_blur_far_transition = 1.2 + gap * 1.6
	lens.dof_blur_near_enabled = on.has("over") and not on.get("sharp", false)
	lens.dof_blur_near_distance = gap * 0.72
	lens.dof_blur_near_transition = gap * 0.45


# A large soft light from where the face looks, higher than the lens, and a weak one behind the shoulder on the other side. It falls on people alone.
func _light(now: Dictionary, eye: Vector3) -> void:
	var night: bool = scenes.cinema._scene.get("night", false)
	var much: float = on.get("light", now.extra.get("light", 0.72 if night else 0.56))
	var back: float = on.get("rim", now.extra.get("rim", 0.55 if night else 0.30))
	# A lamp overhead gives a face that looks straight on about half of its light.
	much += _lost * 0.5
	back += _lost * 0.25
	var unlit: bool = now.extra.get("unlit", false)
	_key.visible = much > 0.0 and not unlit
	_rim.visible = back > 0.0 and not unlit
	var lamps: bool = on.get("warm", now.extra.get("warm", night))
	_key.light_color = Color("ffd9b0") if lamps else Color("fff3e4")
	_rim.light_color = Color("9fb9ec") if night else Color("fff0dc")
	var middle: Vector3 = at.middle
	var way := (eye - middle).slide(Vector3.UP)
	var far := clampf(way.length(), 1.2, 4.5)
	way = way.normalized()
	# A talk in the street is held at any hour and looks any way. Where the sun is in that face already, little is added, or the skin burns out.
	if on.get("safe", false) and not night and not on.has("light") and scenes.sandbox.main.rig:
		much *= lerpf(1.0, 0.35, clampf(scenes.sandbox.main.rig.sun.global_basis.z.slide(Vector3.UP).normalized().dot(way), 0.0, 1.0))
	var towards: Vector3 = at.get("towards", way)
	var side := signf(Vector3.UP.cross(way).dot(towards))
	if side == 0.0: side = 1.0
	_put(_key, middle + way.rotated(Vector3.UP, side * deg_to_rad(on.get("key", 42.0))) * far * 0.9 + Vector3.UP * far * 0.42, middle, much)
	_put(_rim, middle - way.rotated(Vector3.UP, side * deg_to_rad(35.0)) * far * 0.75 + Vector3.UP * far * 0.5, middle, back)


## Where no cut says what it is about, the light stands beside the camera. A shot may bring one of its own: "key": [x, y, z, strength] in the frame of the stage.
func beside(camera: Camera3D, now: Dictionary, night: bool) -> void:
	var own: Array = now.extra.get("key", [])
	_rim.hide()
	_key.visible = (night or not own.is_empty()) and not now.extra.get("unlit", false)
	_key.light_color = Color("ffe2c4")
	_key.global_position = now.at * _vector(own) if own else camera.global_transform * Vector3(1.1, 0.7, 0.2)
	_key.omni_range = 9.0
	_key.light_energy = own[3] if own else 0.3


# So strong that it gives that much at the face, whatever the distance.
func _put(light: OmniLight3D, from: Vector3, to: Vector3, much: float) -> void:
	light.global_position = from
	var d := from.distance_to(to)
	light.omni_range = maxf(d * REACH, d + 1.0)
	var fall := pow(maxf(1.0 - pow(d / light.omni_range, 4.0), 0.0), 2.0) * pow(maxf(d, 0.01), -0.8)
	light.light_energy = much / maxf(fall, 0.05)


static func _vector(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2])
