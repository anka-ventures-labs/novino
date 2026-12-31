extends Node3D
## Light under roofs and before tall shop windows. The lamps of a landmark are drawn as bright discs, and a wall of shops as bright rooms, but neither threw anything on what
## stands before it. Here each gets one or two lights of the size of the whole thing, as softly as many lamps or a wall of glass light it, and a few narrow ones for the pools.
## landmarks.gd asks for them. None of them throws a shadow. Far off they fade out and cost nothing.

const FADE := 75.0
## The renderer sorts lights into boxes on the screen, and one much longer than its reach was cut off at the edge of such a box.
const PIECE := 25.0
const Surroundings := preload("res://addons/anka_world/surroundings.gd")
## 0 leaves out what weaker hardware does without: pools and what the ground throws back.
var rich := true
var _lamps: Array[Light3D] = []


# A whole car near the eye is put on a layer of its own with everything it has, the dark below it as well (streets/fleet.gd and lot_cars.gd in the engine). That goes back to where
# all other such dark is, or lights of a large face draw its box. Deferred, for the car is moved right after it is made.
func _ready() -> void:
	get_tree().node_added.connect(func(node: Node): if node is MeshInstance3D and node.name == &"under": node.set_deferred("layers", Surroundings.SMALL))


## A round roof with a ring of lamps: `at` is the foot of its trunk. Every other lamp has a pool of its own.
func roof(at: Vector3, high: float, reach: float, lamps: int, tone: Color, strength: float) -> void:
	_area(Transform3D(Basis(Vector3.RIGHT, -PI / 2), at + Vector3.UP * (high - 0.15)), Vector2.ONE * reach * 1.35, high * 2.6, tone, 0.05 * strength)
	if not rich: return
	# What comes back from the paving lights the ribs, the underside and chins.
	_area(Transform3D(Basis(Vector3.RIGHT, PI / 2), at + Vector3.UP * 0.1), Vector2.ONE * reach * 1.5, high * 1.8, tone.lerp(Color("ffdfb8"), 0.5), 0.012 * strength)
	for i in range(0, lamps, 2):
		var a := TAU * (i + 0.5) / lamps
		var spot := SpotLight3D.new()
		spot.position = at + Vector3(cos(a) * reach * 0.7, high - 0.1, sin(a) * reach * 0.7)
		spot.rotation.x = -PI / 2
		spot.spot_angle = 33.0
		spot.spot_angle_attenuation = 1.6
		spot.spot_range = high * 1.6
		spot.spot_attenuation = 0.8
		_add(spot, tone, 5.0 * strength)


## A row of lamps in a flat roof: one long narrow light in place of them all.
func row(at: Transform3D, long: float, tone: Color, strength: float) -> void:
	_area(at * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO), Vector2(long, 0.4), at.origin.y * 2.4, tone, strength)


## Shop windows as tall as a hall. `at` is the middle of the glass and its z looks out. `strength` is how bright the glass is on the picture.
func window(at: Transform3D, size: Vector2, tone: Color, strength: float) -> void:
	var many := maxi(roundi(size.x / PIECE), 1)
	for i in many:
		var x := (i + 0.5 - many * 0.5) * size.x / many
		_area(at * Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, 0)), Vector2(size.x / many, size.y), size.y * 3.0, tone, strength, true)


func _area(at: Transform3D, size: Vector2, reach: float, tone: Color, strength: float, shop := false) -> void:
	var light := AreaLight3D.new()
	light.area_size = size
	light.area_range = reach
	# So `strength` is how bright its face is, whatever its size.
	light.area_normalize_energy = false
	light.area_attenuation = 1.0
	# The engine's dark at the foot of cars and posts (lighting/foot.gdshader) answers no lamp, but this kind of light shone on it all the same and drew a pale box round each car.
	light.light_cull_mask = 0xFFFFF & ~Surroundings.SMALL
	light.transform = at
	_add(light, tone, strength)
	light.set_meta("shop", shop)


func _add(light: Light3D, tone: Color, strength: float) -> void:
	light.light_color = tone
	light.light_specular = 0.5
	light.light_volumetric_fog_energy = 0.0
	light.shadow_enabled = false
	light.distance_fade_enabled = true
	light.distance_fade_begin = FADE
	light.distance_fade_length = 30.0
	light.set_meta("full", strength)
	light.visible = false
	add_child(light)
	_lamps.append(light)


## `lamps`: how far the lamps of the place are up. `trading`: the share of shops that are open. `dark`: 1 at night, 0 by day, when nobody sees what a window throws.
func lit(lamps: float, trading: float, dark: float) -> void:
	for light in _lamps:
		light.light_energy = light.get_meta("full") * (trading * dark if light.get_meta("shop", false) else lamps * dark)
		light.visible = light.light_energy > 0.01
