extends "res://addons/anka_world/lighting/light_rig.gd"
## Atum World's light rig with the numbers of data/look.json: white balance, exposure by the height of the sun, moonlight, the glow of the city, haze behind the street and a last development of
## the picture are all the engine's. ground.gd gives the moon shadows on the full level. They cost what those of the sun cost, and both never shine together.

const DATA := "res://data/look.json"
const Web := preload("res://web.gd")
## Where Hanoi lies, west by north-west.
const CITY := Vector2(-0.94, -0.34)
## Set by place/lens.gd while a scene is filmed: a camera on a face opens further than one on a street. 1 at any other time. The engine has no such number.
var lens := 1.0
## The row of look.json that has the last red of the day, what the city has in it, and that red.
var _late: Dictionary
var _dome: Array
var _red: Array
var _web_shadows := false


func setup(overrides: Dictionary = {}, sky_shader: Shader = null) -> void:
	var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var more: Dictionary = look.rig
	_late = look.by_sun.filter(func(row): return row.sun == look.last_red.sun)[0]
	_dome = _late.city
	_red = look.last_red.tone
	super.setup(overrides.merged({"grade": look.by_sun, "air_fog": look.air, "moon_energy": more.moon, "moon_color": Color(more.moon_tone[0], more.moon_tone[1], more.moon_tone[2]),
		"night_meter": more.twilight_meter, "adaptation": more.adaptation, "gain_range": Vector2(0.85, 9000.0), "city_way": CITY}, true),
		sky_shader if sky_shader else preload("res://addons/anka_world/lighting/sky.gdshader"))
	# The ground that the sky draws below the horizon is that of the fields far away, and not what lies at one's feet.
	sky_material.set_shader_parameter("anka_eye_height", 60.0)


func update_light() -> void:
	if not _web_shadows:
		_web_shadows = true
		var budget := Web.outdoor_budget()
		if not budget.is_empty():
			sun.directional_shadow_max_distance = float(budget.shadow_distance)
			sun.directional_shadow_split_1 = float(budget.shadow_split)
			RenderingServer.directional_shadow_atlas_set_size(int(budget.shadow_atlas), true)
	# The engine knows a table by the height of the sun alone, and has the glow of a city grow under a closed sky. This red lies behind it.
	_late.city = range(3).map(func(i): return _dome[i] + _red[i] * (1.0 - cover) * (1.0 - cover))
	super.update_light()
	environment.tonemap_exposure *= lens
