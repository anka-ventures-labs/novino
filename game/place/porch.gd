extends Node3D
## Light under roofs and before tall shop windows. The lamps of a landmark are drawn as bright discs, and a wall of shops as bright rooms, but neither threw anything on what
## stands before it. landmarks.gd asks for them here. All of them are narrow lights without a shadow, for these cost next to nothing. One light as large as the roof or the glass
## looked the same and took 2 to 5 ms (AreaLight3D). Without a shadow a light may stand where no lamp could: that of a window some metres behind the glass, and what paving throws back
## under the paving. Far off they fade out.

const FADE := 75.0
## One light for so many metres of glass.
const PANE := 8.0
const BEHIND := 5.0
## False leaves out what weaker hardware does without: every other pool, and what the ground throws back.
var rich := true
var _lamps: Array[SpotLight3D] = []


## A round roof with a ring of lamps: `at` is the foot of its trunk. Every other lamp has a pool, wide enough to reach the trunk and people beside it.
func roof(at: Vector3, high: float, reach: float, lamps: int, tone: Color, strength: float) -> void:
	var every := 2 if rich else 4
	for i in range(0, lamps, every):
		var a := TAU * (i + 0.5) / lamps
		_down(at + Vector3(cos(a) * reach * 0.7, high - 0.1, sin(a) * reach * 0.7), 56.0, 1.5, high * 2.2, tone, 1.9 * every * strength)
	if not rich: return
	# What comes back from the paving lights the ribs, the underside and chins.
	_add(Transform3D(Basis(Vector3.RIGHT, PI / 2), at + Vector3.DOWN * 5.0), rad_to_deg(atan(reach * 1.3 / (high + 5.0))), 0.8, high * 2.0 + 5.0, 0.0, tone.lerp(Color("ffdfb8"), 0.5), 0.32 * strength)


## A row of lamps in a flat roof, `at` its middle.
func row(at: Transform3D, long: float, tone: Color, strength: float) -> void:
	var many := maxi(roundi(long / 6.4), 1)
	for i in many: _down(at * Vector3(((i + 0.5) / many - 0.5) * long, 0, 0), 58.0, 1.3, at.origin.y * 2.4, tone, 3.0 * strength)


## Shop windows as tall as a hall. `at` is the middle of the glass and its z looks out.
func window(at: Transform3D, size: Vector2, tone: Color, strength: float) -> void:
	var many := maxi(roundi(size.x / PANE), 1)
	for i in many:
		var x := ((i + 0.5) / many - 0.5) * size.x
		_add(at * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.3), Vector3(x, size.y * 0.25, -BEHIND)), 62.0, 0.8, 26.0, 1.0, tone, strength, true)


func _down(at: Vector3, angle: float, soft: float, reach: float, tone: Color, strength: float) -> void:
	_add(Transform3D(Basis(Vector3.RIGHT, -PI / 2), at), angle, soft, reach, 0.8, tone, strength, false, true)


func _add(at: Transform3D, angle: float, soft: float, reach: float, falls: float, tone: Color, strength: float, shop := false, lamp := false) -> void:
	var light := SpotLight3D.new()
	light.transform = at
	light.spot_angle = angle
	light.spot_angle_attenuation = soft
	light.spot_range = reach
	light.spot_attenuation = falls
	light.light_color = tone
	# Glass and paving are no points of light, and would lie as bright spots in whatever shines.
	light.light_specular = 0.5 if lamp else 0.0
	light.light_volumetric_fog_energy = 0.0
	light.shadow_enabled = false
	light.distance_fade_enabled = true
	light.distance_fade_begin = FADE
	light.distance_fade_length = 30.0
	light.set_meta("full", strength)
	light.set_meta("shop", shop)
	light.visible = false
	add_child(light)
	_lamps.append(light)


## `lamps`: how far the lamps of the place are up. `trading`: the share of shops that are open. `dark`: 1 at night, 0 by day, when nobody sees what a window throws.
func lit(lamps: float, trading: float, dark: float) -> void:
	for light in _lamps:
		light.light_energy = light.get_meta("full") * (trading * dark if light.get_meta("shop") else lamps * dark)
		light.visible = light.light_energy > 0.01
