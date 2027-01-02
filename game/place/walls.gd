extends "res://addons/anka_world/fronts/fronts.gd"
## Atum World's fronts, with two moments at which shopfronts.gd has its say. Everything that is drawn is the engine's; finish.gd says which of its settings are on.

const Shopfronts := preload("shopfronts.gd")
const Web := preload("res://web.gd")

## What stands on the paving before the shops, by the names over them.
var before := Shopfronts.new()


# Under WebGL 2 / Compatibility, unroll the 2-round loop in anka_bills() (docs/engine-wishes/09-bills-loop.md)
# before Godot compiles wall shaders so Chrome over NVIDIA OpenGL ES does not drop the depth and shadow passes.
func _worded(name: String, part := "") -> Shader:
	var out: Shader = super._worded(name, part)
	if Web.simple():
		var inc := "#include \"" + HERE + "front.gdshaderinc\""
		if out.code.contains(inc):
			var mended: String = Web.mend_fronts(FileAccess.get_file_as_string(HERE + "front.gdshaderinc"))
			out.code = out.code.replace(inc, mended.replace("#include \"../", "#include \"res://addons/anka_world/"))
	return out


# The records are read and nothing is drawn from them yet: the places of the story get the names and the fronts that the story gives them.
func _tables(styles: Dictionary, scans: RefCounted) -> void:
	super._tables(styles, scans)
	before.begin(get_parent(), self, styles.signs.slice(0, Boards.MOST))


# The names are known now, and the engine has not yet set tables and stools before their shops.
func signs(words: Array, faces := {}, tones := []) -> void:
	before.fit(get_parent())
	super.signs(words, faces, tones)
