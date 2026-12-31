extends CanvasLayer
## A separate lit stage keeps trying colours independent of the ride, even when
## the player walked over from a borrowed van on the other side of town.
signal closed(apply: bool)
const Kit := preload("kit.gd")
const Scooter := preload("res://place/scooter.gd")
const Car := preload("res://addons/anka_world/vehicles/car.gd")
const DECALS := {
	"": "custom.none", "bell": "custom.decal.bell", "sapphire": "custom.decal.sapphire",
	"lagoon_wave": "custom.decal.lagoon_wave", "iced_tea": "custom.decal.iced_tea",
	"class_12a1": "custom.decal.class_12a1", "haiau_crew": "custom.decal.haiau_crew",
}
const PAINTS := {
	"": "Evo200", "matte_black": "custom.paint.matte_black", "lagoon_teal": "custom.paint.lagoon_teal",
	"graduation_red": "custom.paint.graduation_red", "pearl_white": "custom.paint.pearl_white",
	"sunset_orange": "custom.paint.sunset_orange", "foam_pink": "custom.paint.foam_pink",
}
var loc
var buttons := {"decal": {}, "paint": {}}
var decal := ""
var paint := ""
var _words := {}
var _view := SubViewport.new()
var _bike: Car
var _eye: Camera3D
var _clock := 0.0


func setup(language) -> void:
	loc = language
	loc.changed.connect(_redraw)
	layer = 50
	hide()
	set_process(false)
	var shade := ColorRect.new()
	shade.color = Color(Kit.NIGHT, .78)
	add_child(Kit.full(shade))
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	add_child(Kit.full(center))
	var plate := Kit.panel(Kit.plate(Color(Kit.PLATE, .98), 18, Vector2(24, 22)))
	center.add_child(plate)
	var content := Kit.box(false, 14)
	plate.add_child(content)
	var title := Kit.label(28)
	_words[title] = "custom.workshop.title"
	content.add_child(title)
	var sides := Kit.box(true, 24)
	content.add_child(sides)
	var preview := TextureRect.new()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.custom_minimum_size = Vector2(578, 456)
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sides.add_child(preview)
	_view.size = Vector2i(1156, 912)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	preview.add_child(_view)
	preview.texture = _view.get_texture()
	var controls := Kit.box(false, 10)
	sides.add_child(controls)
	var pair := Kit.box(true, 12)
	controls.add_child(pair)
	pair.add_child(_column("decal", "custom.decal.title", DECALS))
	pair.add_child(_column("paint", "custom.paint.title", PAINTS))
	for key in ["custom.locked.art", "custom.locked.tu"]:
		var reason := Kit.label(16, Kit.GOLD)
		_words[reason] = key
		controls.add_child(reason)
	var foot := Kit.box(true, 12)
	controls.add_child(foot)
	for key in ["custom.back", "custom.apply"]:
		var button := Kit.button(19, Vector2(250, 48))
		_words[button] = key
		foot.add_child(button)
		if key == "custom.apply":
			button.add_theme_stylebox_override("normal", Kit.plate(Kit.GOLD))
			button.add_theme_stylebox_override("hover", Kit.plate(Kit.GOLD.lightened(.25)))
			button.add_theme_stylebox_override("pressed", Kit.plate(Kit.AMBER))
			for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				button.add_theme_color_override(color, Kit.NIGHT)
		button.pressed.connect(close.bind(key == "custom.apply"))
	_redraw()


func _column(kind: String, heading: String, names: Dictionary) -> Control:
	var column := Kit.box(false, 7)
	var title := Kit.label(20, Kit.GOLD)
	_words[title] = heading
	column.add_child(title)
	var group := ButtonGroup.new()
	for id: String in names:
		var button := Kit.button(17, Vector2(250, 45))
		button.add_theme_color_override("font_disabled_color", Color(Kit.INK, .65))
		button.toggle_mode = true
		button.button_group = group
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_try.bind(kind, id))
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			button.get_theme_stylebox(state).content_margin_left = 68
		if kind == "paint":
			var color := Color(Scooter.PAINT[id])
			Kit.into(button, Kit.picture(Vector2(26, 26), func(s): return [
				["disc", s * .5, 13, Kit.MUTE], ["disc", s * .5, 12, color]]), 20)
		elif id:
			var art := TextureRect.new()
			art.texture = Scooter.sticker(id)
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(art)
			art.size = Vector2(52, 26)
			art.position = Vector2(7, 10)
		else:
			Kit.into(button, Kit.picture(Vector2(26, 26), func(s): return [
				["ring", s * .5, 11, Kit.MUTE, 2, 0, TAU],
				["line", PackedVector2Array([s * .2, s * .8]), Kit.MUTE, 2]]), 20)
		buttons[kind][id] = button
		_words[button] = names[id]
		column.add_child(button)
	return column


func _redraw(_language := "") -> void:
	for label in _words: label.text = loc.t(_words[label])


func open(saved: Dictionary, locks: Dictionary) -> void:
	if not _bike: _stage()
	decal = saved.decal
	paint = saved.paint
	for kind in buttons:
		for id in buttons[kind]:
			var button: Button = buttons[kind][id]
			button.disabled = locks.has(id)
			button.get_child(0).modulate.a = .48 if button.disabled else 1.0
			button.set_pressed_no_signal(id == saved[kind])
	for label in _words:
		if _words[label].begins_with("custom.locked."): label.visible = _words[label] in locks.values()
	_clock = 0.0
	Scooter.dress(_bike, decal, paint)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	show()
	set_process(true)
	_process(0)
	buttons.decal[decal].grab_focus()


func _try(kind: String, id: String) -> void:
	if buttons[kind][id].disabled: return
	set(kind, id)
	Scooter.dress(_bike, decal, paint)


func close(apply := false) -> void:
	if not visible: return
	hide()
	set_process(false)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	closed.emit(apply)


func _unhandled_input(event: InputEvent) -> void:
	if not visible: return
	var pad: bool = event is InputEventJoypadButton and event.pressed
	if event.is_action_pressed("ui_cancel") or (pad and event.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		close()
	elif pad and event.button_index == JOY_BUTTON_A:
		# The project binds the D-pad but has keyboard-only ui_accept.
		var current := get_viewport().gui_get_focus_owner()
		if current is Button and is_ancestor_of(current) and not current.disabled:
			get_viewport().set_input_as_handled()
			if current.toggle_mode: current.button_pressed = true
			current.pressed.emit()


func _stage() -> void:
	var room := WorldEnvironment.new()
	room.environment = Environment.new()
	room.environment.background_mode = Environment.BG_COLOR
	room.environment.background_color = Color("93b1c8")
	room.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	room.environment.ambient_light_color = Color("d7e5ff")
	room.environment.ambient_light_energy = .68
	room.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	_view.add_child(room)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-.95, -.7, 0)
	key.light_color = Color("ffead1")
	key.light_energy = 1.7
	key.shadow_enabled = true
	_view.add_child(key)
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("87a0b7")
	plane.material = material
	floor_.mesh = plane
	_view.add_child(floor_)
	_eye = Camera3D.new()
	_eye.fov = 33
	_view.add_child(_eye)
	_bike = Car.new()
	_view.add_child(_bike)
	_bike.open(Scooter.EVO, {"probe": false})
	_bike.move(0, 0, 0)


func _process(dt: float) -> void:
	_clock += dt
	var aim := Vector3(0, .61, .02)
	var angle := .25 + sin(_clock * .56) * .46
	_eye.look_at_from_position(aim + Vector3(-2.85 * cos(angle), .52, -2.85 * sin(angle)), aim)
