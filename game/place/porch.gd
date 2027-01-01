extends Node3D
## Light under roofs and before tall shop windows. The lamps of a landmark are drawn as bright discs, and a wall of shops as bright rooms, but neither threw anything on what
## stands before it. landmarks.gd asks for them here. Nearly all of them are narrow lights without a shadow, for these cost next to nothing. One light as large as the roof or the glass
## looked the same and took 2 to 5 ms (AreaLight3D). Without a shadow a light may stand where no lamp could: that of a window some metres behind the glass, and what paving throws back
## under the paving. Far off they fade out.
##
## Only a round roof has one light with a shadow, in its middle, so that people and cars below it stand on the ground and do not float.

const FADE := 75.0
## One light for so many metres of glass.
const PANE := 13.0
const BEHIND := 6.0
## A roof on this layer throws no shadow in its own light, which hangs between its ribs. Everything that asks for no layer of its own still sees it.
const ROOF := 1 << 12
## How much of a round roof's light comes from its middle and throws shadows. The rest comes from the ring of lamps and fills them, as twelve lamps would.
const MIDST := 0.75
## False on the cheap level, which may not get slower: it has none of this.
var on := true
var _lamps: Array[SpotLight3D] = []


## A round roof with a ring of lamps: `at` is the foot of its trunk. Two lamps that face each other have a pool, wide enough to reach the trunk and people beside it. Its mesh has to be on ROOF.
func roof(at: Vector3, high: float, reach: float, lamps: int, tone: Color, strength: float) -> void:
	for i in 2:
		var a := PI * i + TAU * 0.5 / lamps
		_down(at + Vector3(cos(a) * reach * 0.7, high - 0.1, sin(a) * reach * 0.7), 56.0, 1.5, high * 1.7, tone, 16.8 * (1.0 - MIDST) * strength)
	# Near the trunk it alone is brighter than the ring was. It thins out late towards its rim (0.5; the larger that number, the earlier) and hardly with distance, because the lamps it stands for
	# hang near the edge: otherwise kerb and road had half the light that they had from the ring, and a car there threw no shadow that one could see.
	var midst := _add(Transform3D(Basis(Vector3.RIGHT, -PI / 2), at + Vector3.UP * (high - 0.4)), 76.0, 0.5, high * 4.0, 0.1, tone, 2.0 * MIDST * strength, false, true)
	if midst:
		midst.shadow_enabled = true
		# No lamp hangs there, so nothing may mirror one.
		midst.light_specular = 0.0
		midst.shadow_caster_mask = 0xFFFFFFFF & ~ROOF
		midst.shadow_blur = 1.4
		midst.shadow_opacity = 1.0
		midst.distance_fade_shadow = 45.0
	# What comes back from the paving lights the ribs, the underside and chins.
	_add(Transform3D(Basis(Vector3.RIGHT, PI / 2), at + Vector3.DOWN * 5.0), rad_to_deg(atan(reach * 1.3 / (high + 5.0))), 0.8, high * 2.0 + 5.0, 0.0, tone.lerp(Color("ffdfb8"), 0.5), 0.45 * strength)


## A row of lamps in a flat roof, `at` its middle.
func row(at: Transform3D, long: float, tone: Color, strength: float) -> void:
	var many := maxi(roundi(long / 6.4), 1)
	for i in many: _down(at * Vector3(((i + 0.5) / many - 0.5) * long, 0, 0), 58.0, 1.3, at.origin.y * 2.4, tone, 3.0 * strength)


## Shop windows as tall as a hall. `at` is the middle of the glass and its z looks out.
func window(at: Transform3D, size: Vector2, tone: Color, strength: float) -> void:
	var many := maxi(roundi(size.x / PANE), 1)
	for i in many:
		var x := ((i + 0.5) / many - 0.5) * size.x
		_add(at * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.3), Vector3(x, size.y * 0.25, -BEHIND)), 64.0, 0.8, 21.0, 1.0, tone, strength, true)


## What the lit street and its paving throw back at whatever stands before a roof: weak, from low down and nearly level, so that it lights fronts and hardly the ground.
func facing(at: Vector3, toward: Vector3, reach: float, tone: Color, strength: float) -> void:
	var light := _add(Transform3D(Basis.looking_at(toward - at), at), 42.0, 1.0, reach, 0.3, tone, strength)
	# The lamps of the street burn till morning, whatever the roof does.
	if light:
		light.set_meta("facing", true)
		light.set_meta("night", true)


## Lamps under the water of a basin, `at` just over it.
func under(at: Vector3, reach: float, tone: Color, strength: float) -> void:
	var light := _add(Transform3D(Basis(Vector3.RIGHT, PI / 2), at), 80.0, 0.6, reach, 0.8, tone, strength)
	if light: light.set_meta("night", true)


func _down(at: Vector3, angle: float, soft: float, reach: float, tone: Color, strength: float) -> void:
	_add(Transform3D(Basis(Vector3.RIGHT, -PI / 2), at), angle, soft, reach, 0.8, tone, strength, false, true)


func _add(at: Transform3D, angle: float, soft: float, reach: float, falls: float, tone: Color, strength: float, shop := false, lamp := false) -> SpotLight3D:
	if not on: return null
	var light := SpotLight3D.new()
	light.transform = at
	light.spot_angle = angle
	light.spot_angle_attenuation = soft
	light.spot_range = reach
	light.spot_attenuation = falls
	light.light_color = tone
	# Glass and paving are no points of light, and would lie as bright spots in whatever shines: in the lamps of cars and as a streak on a wet road.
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
	return light


## `lamps`: how far the lamps of the place are up. `trading`: the share of shops that are open. `dark`: 1 at night, 0 by day, when nobody sees what a window throws.
func lit(lamps: float, trading: float, dark: float) -> void:
	for light in _lamps:
		light.light_energy = light.get_meta("full") * dark * (1.0 if light.has_meta("night") else trading if light.get_meta("shop") else lamps)
		light.visible = light.light_energy > 0.01
