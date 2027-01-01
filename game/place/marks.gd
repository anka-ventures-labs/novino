extends "res://addons/anka_world/interface/marks.gd"
## Keep the bearing when the goal leaves the frame.
func _init() -> void:
	super()
	edges = true


## Our marks have a single glyph in a round badge, including the arrows.
func _cap_wide(_key: String, tall: float) -> float:
	return tall
