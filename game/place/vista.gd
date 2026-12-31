extends Node3D
## What lies behind the menus: the real town at the end of a day, with the player's senior standing in it. The title looks over the round pier into the
## evening sun, and the page where the senior is made stands them on the beach in the clothes and hair that are chosen.
##
##   vista.step(dt, "title")      every frame while it is seen, or "custom"
##   vista.wear(hair, outfit)     from the menu
##   vista.leave()                the town as it was before, with its own camera, hour and rain
##
## The hour of the story is never changed. It is only lent to the light while a frame is made, so whatever is saved meanwhile stays right.

const Actor := preload("res://place/actor.gd")
## Metres in the town. `from` and `to` are the two ends of the camera's slow way, `looks` is where it looks, `stands` where the senior is and `faces` what
## they have before them.
const VIEWS := {
	"title": {"hour": 17.22, "from": [936.2, 1.75, 121.2], "to": [935.4, 1.95, 122.8], "looks": [905.0, 4.1, 109.0], "fov": 46.0, "stands": [929.6, 115.4], "faces": [820, 100], "act": "stand_easy", "long": 48.0},
	"custom": {"hour": 16.8, "from": [838.2, 1.45, 171.4], "to": [838.5, 1.5, 171.0], "looks": [842.6, 1.12, 168.2], "fov": 34.0, "stands": [841.3, 168.1], "faces": [838.2, 171.6], "act": "", "long": 30.0, "near": true}}

var host
var main
var camera := Camera3D.new()
var who: Actor
var now := ""
var _t := 0.0
var _sky := 1.0
var _before: Camera3D
var _worn := {"hair": "", "outfit": "uniform"}


func setup(sandbox) -> void:
	host = sandbox
	main = host.main
	camera.near = 0.05
	camera.far = 6000.0
	add_child(camera)
	visible = false


func wear(hair: String, outfit: String) -> void:
	_worn = {"hair": hair, "outfit": outfit}
	if who: host._wardrobe.wear(who.figure, _worn)


func step(dt: float, id: String) -> void:
	if id != now: _enter(id)
	_t += dt
	var view: Dictionary = VIEWS[id]
	var way := 0.5 - 0.5 * cos(_t * PI / view.long)
	camera.look_at_from_position(main.vector(view.from).lerp(main.vector(view.to), way), main.vector(view.looks))
	who.look(camera.global_position if id == "custom" else null)
	who.step(dt)
	var hour: float = main.hour
	var rain: float = main.rain
	main.hour = view.hour
	main.rain = 0.0
	_sky += dt
	if _sky > 0.25:
		_sky = 0.0
		main.wet.step(1.0, 0.0, true)
		main.light()
	main.seen_from(dt, camera)
	main.hour = hour
	main.rain = rain


func _enter(id: String) -> void:
	var view: Dictionary = VIEWS[id]
	if not now: _before = get_viewport().get_camera_3d()
	if not who:
		who = Actor.new()
		add_child(who)
		who.setup(host._wardrobe.dress("player", _worn), main.town.footing.floor_height_at)
	var spot := Vector3(view.stands[0], 0, view.stands[1])
	spot.y = main.town.footing.floor_height_at(spot + Vector3.UP * 3.0)
	if not is_finite(spot.y): spot.y = 0.0
	who.global_position = spot
	who.global_basis = Basis.looking_at(Vector3(view.faces[0] - spot.x, 0, view.faces[1] - spot.z))
	who.reset()
	who.rest()
	if view.act: who.act(view.act, 1e6)
	camera.fov = view.fov
	var lens: CameraAttributesPractical = null
	if view.get("near", false):
		lens = CameraAttributesPractical.new()
		lens.dof_blur_far_enabled = true
		lens.dof_blur_amount = 0.05
		lens.dof_blur_far_distance = 6.5
		lens.dof_blur_far_transition = 14.0
	camera.attributes = lens
	camera.make_current()
	visible = true
	_t = 0.0
	_sky = 1.0
	if not now: main.fill(main.vector(view.from))
	now = id


func leave() -> void:
	if not now: return
	now = ""
	visible = false
	main.wet.step(1.0, main.rain, true)
	main.light()
	if is_instance_valid(_before): _before.make_current()
	main.fill(main.camera.global_position)
