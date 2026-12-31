extends SceneTree
## Exercise the pinned Body and its Jolt ragdoll without a town or imported models.

const Body := preload("res://addons/anka_world/reacting/body.gd")
const Blow := preload("res://addons/anka_world/blow.gd")
const Bears := preload("res://place/bears.gd")
const DT := 1.0 / 60.0
var deaths := 0
var recoveries := 0
var surrenders := 0
var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _init() -> void:
	run.call_deferred()


func fixture() -> Body:
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)
	var actor := CharacterBody3D.new()
	var capsule := CollisionShape3D.new()
	capsule.shape = CapsuleShape3D.new()
	capsule.position.y = 1.0
	actor.add_child(capsule)
	var sk := Skeleton3D.new()
	var profile := SkeletonProfileHumanoid.new()
	for i in profile.bone_size:
		sk.add_bone(profile.get_bone_name(i))
		sk.set_bone_parent(i, sk.find_bone(profile.get_bone_parent(i)))
		sk.set_bone_rest(i, profile.get_reference_pose(i))
	sk.reset_bone_poses()
	actor.add_child(sk)
	root.add_child(actor)
	var clips := AnimationLibrary.new()
	clips.add_animation("Idle", Animation.new())
	var up := Animation.new()
	up.length = 0.5
	var track := up.add_track(Animation.TYPE_POSITION_3D)
	up.track_set_path(track, NodePath(String(sk.name) + ":Hips"))
	up.track_insert_key(track, 0.0, Vector3.UP * 0.2)
	up.track_insert_key(track, up.length, Vector3.UP * 0.75)
	clips.add_animation("UpTest", up)
	var body := Body.new(actor, sk, clips)
	body.bears = Bears.new()
	body.lie_for = -1.0 # Require explicit rise.
	body.died.connect(func(): deaths += 1)
	body.stood_up.connect(func(): recoveries += 1)
	body.bears.surrendered.connect(func(): surrenders += 1)
	actor.add_child(body)
	return body


func recover(body: Body, label: String, interrupt := false) -> void:
	check(body.state == Body.LIES, label + " must fall alive")
	var before := recoveries
	for tick in 180:
		await physics_frame
		if tick >= 30 and body.rise(): break
	check(body.state == Body.RISES, label + " must be able to rise")
	if interrupt: return
	for tick in 90:
		await physics_frame
		body.go(Vector3.ZERO, DT)
		if body.state == Body.STANDS: break
	check(body.state == Body.STANDS and recoveries == before + 1, label + " must stand up")


func run() -> void:
	var body := fixture()
	await physics_frame
	for kmh in [50.0, 90.0]:
		body.reset()
		var speed: float = kmh / 3.6
		body.struck(Blow.of(Vector3.ZERO, Vector3.RIGHT, 0.5 * body.mass() * speed * speed,
				body.mass() * speed, "car"))
		check(body.bears.reaction == "surrender_curb", "car surrender")
		await recover(body, "car %s km/h" % kmh)
	body.reset()
	check(body.bears.reaction == "rock", "fresh life")
	var head := body.skeleton.global_transform * body.skeleton.get_bone_global_pose(body.skeleton.find_bone("Head"))
	var result := body.struck(Blow.of(head.origin + Vector3.UP * 0.1, Vector3.FORWARD, 112, 21))
	check(result.get("part") == "Head" and body.bears.reaction == "surrender_curb", "112 J brick to head")
	await recover(body, "brick")
	body.reset()
	var chest := body.who.global_position + Vector3.UP
	for energy in [20, 50, 90]:
		body.struck(Blow.of(chest, Vector3.FORWARD, energy, 15))
		check(body.bears.reaction == {20: "rock", 50: "stagger", 90: "fall"}[energy], "fist/bat")
	await recover(body, "bat", true)
	for i in 4:
		var trunk: Vector3 = body.ragdoll.bones.Chest.global_position
		var hit := body.struck(Blow.of(trunk, Vector3.FORWARD, 3000, 40))
		check(hit.get("part") in ["Hips", "Spine", "Chest", "UpperChest"], "heavy trunk hit")
	await recover(body, "repeated blows during get-up")
	check(surrenders == 4 and deaths == 0, "one surrender per defeat, no died signals")
	if not failures: print("OK: zero deaths, ", recoveries, " stood_up signals including cars and brick")
	quit(int(failures > 0))
