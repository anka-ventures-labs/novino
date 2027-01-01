extends SceneTree
## All fights share one shader for their sparks (place/taught.gd). Five fights must not leave a second one behind, nor a second program to prepare.

const Early := preload("res://place/early.gd")
const Host := preload("res://place/fighter_host.gd")


func _initialize() -> void:
	var early := Early.new()
	var seen := {}
	for i in 5:
		var host := Host.new()
		host._build_spark()
		var shader: Shader = host._spark.material_override.shader
		seen[shader.get_instance_id()] = weakref(shader)
		shader = null
		early._came(host._spark)
		early._look()
		host.free()
		# In play the queued material goes away after its last unseen picture.
		early._due.clear()
	var kinds := early._known.size()
	early.free()
	var kept := seen.values().filter(func(one: WeakRef) -> bool: return one.get_ref() != null).size()
	print("After five fights: %d spark programs, %d shaders kept" % [kinds, kept])
	quit(int(kinds != 1 or kept > 1))
