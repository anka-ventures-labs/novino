extends Node
## Shade that has a shape, environment/canyon.gd of the engine. Without it a wall across the street gives back four tenths of the sky that it hides, whether the sun lies on it or not, and a house
## front is open to the whole sky from 2.5 m over the pavement: by day a street between towers was nearly as bright as an open square, and its walls were lit alike from the foot to the twentieth
## storey. With it what a wall hides gives back less, a front sees over the houses across only as it rises, and sunlight comes back from the wall that it lies on. By night all is as without it.
##
## Everything that knows how much sky each spot of the town sees (environment/still.gd) has to know this too, or people would stand in a brighter street than its walls do. So whoever asks for the
## one is told the other.

const Canyon := preload("res://addons/anka_world/environment/canyon.gd")


class Still extends "res://addons/anka_world/environment/still.gd":
	var canyon: Canyon
	func bind(material: ShaderMaterial) -> void:
		super.bind(material)
		canyon.bind_material(material)


var on := true
## Its `throws` is the share of the sky's light that comes from a house that hides it, 0.2 where the plain engine has 0.4. Its `paint` is what the paint of the wall across gives back of the sun,
## times the part of such a wall that no other house shades.
var canyon := Canyon.new()
## For the engine's finish, before it opens the town.
var still := Still.new()
var _main: Node
var _said := []


func _init() -> void: still.canyon = canyon


## Once the town is dressed.
func setup(main: Node) -> void:
	_main = main
	add_child(canyon)
	canyon.setup(still)


func lit() -> void:
	canyon.on = on
	var rig = _main.rig
	# Some hundred materials are told, so only when there is something new. A new one is told at once by bind().
	var now := [on, canyon.throws, canyon.paint, snappedf(rig.day, 0.002), rig.sun_direction.snappedf(0.0005), rig.sun_light().snappedf(0.002)]
	if now == _said: return
	_said = now
	canyon.light(rig)
