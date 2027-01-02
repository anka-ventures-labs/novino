extends "res://addons/anka_world/fronts/fronts.gd"
## Atum World's fronts, with two moments at which shopfronts.gd has its say. Everything that is drawn is the engine's; finish.gd says which of its settings are on.

const Shopfronts := preload("shopfronts.gd")
const Web := preload("res://web.gd")

## What stands on the paving before the shops, by the names over them.
var before := Shopfronts.new()


func _enter_tree() -> void:
	if Web.simple() and not child_entered_tree.is_connected(_tune_boards):
		child_entered_tree.connect(_tune_boards)


# Keep the 90-row Compatibility/WebGL 2 sign atlas <= 8192 px high (640x80 per row, 3 GPU-merged strips).
func _tune_boards(node: Node) -> void:
	if node is Boards:
		node.by_hand_scale = 0.625
		node.by_hand_strip_rows = 30


# The records are read and nothing is drawn from them yet: the places of the story get the names and the fronts that the story gives them.
func _tables(styles: Dictionary, scans: RefCounted) -> void:
	super._tables(styles, scans)
	before.begin(get_parent(), self, styles.signs.slice(0, Boards.MOST))


# The names are known now, and the engine has not yet set tables and stools before their shops.
func signs(words: Array, faces := {}, tones := []) -> void:
	before.fit(get_parent())
	super.signs(words, faces, tones)
