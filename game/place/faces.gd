extends Node3D
## At night away from the street lamps people were black shapes. This is a weak soft light beside the camera that falls on people alone, as a film crew keeps a
## face readable without lighting the street: nothing else in the town gets anything of it. It gives way by day, near lamps, and while a scene brings a lamp of
## its own (scenes.gd).
##
## Who counts as people: everything that is moved by bones, whatever hangs on those, and the walkers of life.gd.

## A layer that no camera asks for: they look at the first twenty. Only this light knows it.
const PEOPLE := 1 << 21
## How strong it is where no lamp stands near, and on a lit street. Skin and cloth of the cast give back a little light of their own besides (LENS_LIGHT in
## people/light.gdshaderinc). Any stronger, and a white shirt looks cut out of the dark.
const DARK := 0.5
const LIT := 0.3
var main
var on := true
var _key := OmniLight3D.new()
var _rim := OmniLight3D.new()
var _night := 0.0


func setup(place) -> void:
	main = place
	for row in [[_key, Color("ffe9d6"), 1.0], [_rim, Color("b9cbe8"), 0.7]]:
		var light: OmniLight3D = row[0]
		light.light_color = row[1]
		light.light_cull_mask = PEOPLE
		light.omni_range = 60.0
		# Weaker with the distance, but far less so than a real lamp, or the player's back would be bright and whoever stands before them dark.
		light.omni_attenuation = 0.55
		light.light_specular = 0.25 * row[2]
		light.light_volumetric_fog_energy = 0.0
		light.shadow_enabled = false
		light.hide()
		add_child(light)
	get_tree().node_added.connect(_came)
	for node in get_tree().root.find_children("*", "GeometryInstance3D", true, false): _came(node)


func _exit_tree() -> void: get_tree().node_added.disconnect(_came)


func _came(node: Node) -> void:
	if not node is GeometryInstance3D: return
	var up := node.get_parent()
	for i in 4:
		if up == null: return
		if up is Skeleton3D or main.parts.has("life") and up == main.parts.life.crowd:
			node.layers |= PEOPLE
			return
		up = up.get_parent()


func lit(_sun: float) -> void: _night = smoothstep(0.4, 0.05, main.rig.day)


func step(_dt: float, _eye: Vector3) -> void:
	var host = main.sandbox
	var shown: bool = on and _night > 0.0 and not (host and host.cinema and host.cinema.playing())
	_key.visible = shown
	_rim.visible = shown
	if not shown: return
	var eye: Camera3D = main.camera.get_viewport().get_camera_3d()
	if eye == null: return
	# Above and to one side, so that a nose and a brow throw a little shade of their own. The other comes from behind and draws the shoulders off the dark.
	_key.global_position = eye.global_transform * Vector3(1.6, 1.1, 0.3)
	_rim.global_position = eye.global_transform * Vector3(-7.0, 3.5, -12.0)
	# rig.opens says how few lamps stand near: 1 on a lit street, more on a dark one.
	var dark := clampf((main.rig.opens - 1.0) / maxf(main.parts.furniture.book.night.dark_stop - 1.0, 0.01), 0.0, 1.0) if main.parts.has("furniture") else 1.0
	_key.light_energy = lerpf(LIT, DARK, dark) * _night
	_rim.light_energy = _key.light_energy * 0.5
