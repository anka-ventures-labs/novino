extends Node
## Gives the line that stands on the screen to the mouth of whoever says it: in a scene, in a mission, on the street and in a fight. ui/hud.gd is the clock.
## A mouth moves only while its words stand there, so whatever takes them away, a skip, the next line or a menu, stops it too.
##
##   speech.setup(sandbox)
##   hud.say({"who": "nam", "en": …, "vi": …})                    # the nearest Nam that can be seen says it
##   hud.bark({"who": "bql_guard", "from": figure, …})            # this very guard
##
## Only figures of the wardrobe have mouths. The walkers of the town and voices from elsewhere stay as they are.

const Words := preload("res://place/people/words.gd")
const REACH := 30.0	# metres from the camera
const SOON := 0.3	# seconds until it looks again for somebody who was not there yet

var sandbox
var who: Node3D	# the Figure that speaks now
var line: Words.Line

var _row := {}
var _page := -1
var _text := ""
var _tag := ""
var _from := 0.0
var _again := 0.0
var _label := RegEx.create_from_string("\\p{L}+: '")


func setup(host) -> void:
	sandbox = host
	name = "Speech"
	process_mode = PROCESS_MODE_ALWAYS
	# After everything that says something, and before the faces (life.gd).
	process_priority = 1


func _process(_dt: float) -> void: tick()


func tick() -> void:
	var now: Dictionary = {} if hidden() else sandbox.hud.speaks()
	if not now:
		if _row: hush()
		return
	var tag: String = sandbox.scenes.talker()
	if not is_same(now.line, _row) or now.page != _page or now.text != _text or tag != _tag: _begin(now, tag)
	if who and not is_instance_valid(who): who = null
	if not who and now.since >= _again:
		_again = now.since + SOON
		who = _whose(now.line.line, tag)
	if not who: return
	who.says = line
	line.at(now.since - _from)
	# In a scene scenes.gd says who talks.
	if not tag: _moves(not line.over())


func hidden() -> bool: return not sandbox.hud.visible or sandbox.menu.visible or sandbox.card.visible or get_tree().paused


## Nobody says anything any more.
func hush() -> void:
	if is_instance_valid(who):
		who.says = null
		_moves(false)
	who = null
	line = null
	_row = {}
	_text = ""


func _moves(does: bool) -> void:
	var actor := who.get_parent()
	if actor and "talking" in actor: actor.talking = does


func _begin(now: Dictionary, tag: String) -> void:
	# On the last photograph two people share one line, and it names them.
	var second: bool = is_same(now.line, _row) and now.page == _page and now.text == _text and " · " in now.text
	hush()
	_row = now.line
	_page = now.page
	_text = now.text
	_tag = tag
	_from = now.since if second else 0.0
	_again = 0.0
	var text: String = now.text
	if tag and _label.search(text):
		text = text.get_slice(" · ", 1 if second else 0)
		text = _label.sub(text, "", true)
	line = Words.line(text, sandbox.loc.language, now.seconds - _from)


func _whose(row: Dictionary, tag: String) -> Node3D:
	if sandbox.scenes.playing():
		var actor = sandbox.cinema.cast.get(tag)
		return actor.figure if actor else null
	if is_instance_valid(row.get("from")): return row.from
	var id: String = str(row.get("who", ""))
	if not id: return null
	if sandbox.missions.people.has(id): return sandbox.missions.people[id].figure
	var world: Viewport = sandbox._stage if sandbox.arena.state else sandbox.get_viewport()
	var camera := world.get_camera_3d()
	if not camera: return null
	var best: Node3D = null
	var least := REACH * REACH
	for figure: Node3D in get_tree().get_nodes_in_group("figures"):
		if figure.id != id or figure.get_viewport() != world or not figure.is_visible_in_tree(): continue
		# Whoever lies on the ground has said what they had to say.
		if figure.get_parent().get("beaten") == true: continue
		var far := figure.global_position.distance_squared_to(camera.global_position)
		if far < least:
			least = far
			best = figure
	return best
