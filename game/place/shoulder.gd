extends Node3D
## The player on foot in the town: a body in the clothes and hair of the story, moved by main.walker, and the view over its shoulder. The view is Atum
## World's camera/shoulder.gd, which feels for walls and the ground. docs/MOTION.md.
##
##   main.parts.shoulder.walk(dt)          after the walker has gone, once a tick
##   if main.parts.shoulder.sees(): camera.global_transform = main.parts.shoulder.eye(dt)
##   main.parts.shoulder.who               the Actor: act("wave"), hold(thing), talking
##   main.parts.shoulder.away = true       somebody else shows the player, for example a fight in the street. The body is hidden and the view is theirs
##   main.parts.shoulder.first = true      through their own eyes, as before. The key of `view` turns it round on foot

const Actor := preload("res://place/actor.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
const Prop := preload("res://place/prop.gd")
const Shoulder := preload("res://addons/anka_world/camera/shoulder.gd")
const Fences := preload("res://place/fences.gd")
const ONLY := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
const ON := GeometryInstance3D.SHADOW_CASTING_SETTING_ON

var main
var who: Actor
var first := false
var away := false
## The town is seen from somewhere else and the body belongs in the picture, also for whoever plays in first person.
var filmed := false
## What the right hand carries through the town: "bat", "stick" or "".
var carries := ""
var _carried := ""
var view := Shoulder.new()
## The ground as the camera knows it, with the fences round schools and gardens. The posts are wider than the wall line.
var fences: Fences
var _wardrobe: Wardrobe
var _worn := []
var _ghost := false
var _there := false
var _fresh := true


func setup(place) -> void:
	main = place
	visible = false
	fences = main.get("fences")


## Whether the player is on their own feet in the town, and nothing else shows them.
func here() -> bool:
	if not main or not main.sandbox or main.capturing or away or main.state() != "foot": return false
	var host = main.sandbox
	return host.started and host.arena.state == "" and host.street.state == "" and not host.falling() and not (host.cinema and host.cinema.playing())


func sees() -> bool: return here() and not first


## Clothes and hair that the story names, also in the middle of a walk.
func dress() -> void:
	var story = main.sandbox.story
	var outfit: String = story.wears()
	var wants := [outfit, story.hair]
	if who and wants == _worn: return
	if not who:
		_wardrobe = main.sandbox.get("_wardrobe")
		if not _wardrobe: _wardrobe = Wardrobe.new()
		who = Actor.new()
		who.name = "Player"
		add_child(who)
		who.setup(_wardrobe.dress("player", {"outfit": outfit, "hair": story.hair}), main.town.footing.floor_height_at)
	else: _wardrobe.wear(who.figure, {"outfit": outfit, "hair": story.hair})
	_worn = wants


func resume() -> void:
	_there = false
	_fresh = true
	if main.state() == "foot":
		main.walker.facing = main.yaw
		if main.ride: main.ride._out = 1.0
		walk(0.0)


## Behind the walker, wherever that has gone.
func walk(dt: float) -> void:
	if not here():
		_there = false
		return
	dress()
	var walker = main.walker
	if not _there:
		_there = true
		walker.facing = main.yaw
		who.reset()
		view.reset()
	if carries != _carried or (carries == "tray" and who.doing() != "tray"):
		if carries == "tray": who.serve(preload("things.gd").make("tray"))
		else:
			if _carried == "tray": who.rest()
			who.hold(Prop.make(carries) if carries else null)
		_carried = carries
	who.global_position = walker.body
	who.rotation.y = walker.facing
	who.air = walker.stride.air or walker.lift > 0.01
	# The head goes with the eyes of whoever plays.
	var looks := Basis.from_euler(Vector3(main.pitch, main.yaw, 0)) * Vector3.FORWARD
	who.look(walker.body + Vector3.UP * 1.6 + looks * 8.0)
	who.step(dt)


## Where the camera is now, for walks only.
func eye(dt: float) -> Transform3D:
	if _fresh: view.reset()
	_fresh = false
	return view.eye(fences.seen(main.walker) if fences else main.walker, main.yaw, main.pitch, dt)


func _process(_dt: float) -> void:
	visible = who != null and here() and (filmed or not first)
	if not visible: _fresh = true
	if not who or not visible: return
	# With no room behind them the eye is in their back: only their shadow is left.
	var close: bool = view.close() and not filmed
	if close == _ghost: return
	_ghost = close
	for mesh: MeshInstance3D in who.figure.find_children("*", "MeshInstance3D", true, false): mesh.cast_shadow = ONLY if _ghost else ON
