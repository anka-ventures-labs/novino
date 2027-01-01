extends SceneTree
## A new spark is made for every fight. Preparing its program must not keep past fights' shaders alive.

const Early := preload("res://place/early.gd")
const Host := preload("res://place/fighter_host.gd")


func _initialize() -> void:
	var early := Early.new()
	var kept := 0
	for i in 5:
		var host := Host.new()
		host._build_spark()
		var shader: WeakRef = weakref(host._spark.material_override.shader)
		early._came(host._spark)
		early._look()
		host.free()
		# In play the queued material goes away after its last unseen picture.
		early._due.clear()
		if shader.get_ref(): kept += 1
	var kinds := early._known.size()
	early.free()
	print("After five fights: %d spark programs, %d old shaders kept" % [kinds, kept])
	quit(int(kinds != 1 or kept != 0))
