extends "res://addons/anka_world/reacting/body.gd"
## Atum World's body that can be hit, which gets up from where it lies.
##
## As somebody begins to rise they are put where the recording fits how they lie. The ragdoll still had the pose of the picture before, on two feet, as what
## to follow from there. If that was more than a metre off it took the whole body there at once, and back in the next tick: for one picture somebody stood
## bolt upright up to a metre and a half beside the place where they lay, at the edge of a ring beyond it. Without a pose it waits for the next one.
## To be deleted once the engine's rise() does this.


func rise() -> bool:
	if not super(): return false
	ragdoll._target_mod.targets.clear()
	return true
