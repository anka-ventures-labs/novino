extends SceneTree
## The contract of game/place/actor.gd: it goes by how far it was moved, and an unknown gesture changes nothing.
const Actor := preload("res://place/actor.gd")
const Wardrobe := preload("res://place/wardrobe.gd")
var bad := 0


func check(ok: bool, what: String) -> void:
	if ok: return
	bad += 1
	print("FAIL ", what)


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var one := Actor.new()
	root.add_child(one)
	one.setup(Wardrobe.new().dress("nam"), func(_p): return 0.0)
	one.step(1.0 / 60)
	check(one.player.current_animation == "Idle", "stands")
	for i in 40:
		one.position.z -= 1.4 / 60
		one.step(1.0 / 60)
	check(one.player.current_animation == "Walk", "walks when moved at 1.4 m/s")
	for i in 40:
		one.position.z -= 3.2 / 60
		one.step(1.0 / 60)
	check(one.player.current_animation == "Run", "runs when moved at 3.2 m/s")
	for i in 40: one.step(1.0 / 60)
	check(one.player.current_animation == "Idle", "stands again")
	var hips := one.skeleton.get_bone_pose_rotation(one.skeleton.find_bone("LeftUpperLeg"))
	for i in 10:
		one.position.z -= 1.4 / 60
		one.step(1.0 / 60)
	check(hips.angle_to(one.skeleton.get_bone_pose_rotation(one.skeleton.find_bone("LeftUpperLeg"))) > 0.02, "the legs really move")
	check(not one.act("no such thing"), "an unknown gesture is refused")
	var toe := one.skeleton.global_transform * one.skeleton.get_bone_global_pose(one.skeleton.find_bone("LeftToes")).origin
	var heel := one.skeleton.global_transform * one.skeleton.get_bone_global_pose(one.skeleton.find_bone("LeftFoot")).origin
	check(toe.z < heel.z, "the front is -Z")
	one.free()
	Wardrobe.forget()
	print("ACTOR FAILED: %d" % bad if bad else "ACTOR OK")
	quit(1 if bad else 0)
