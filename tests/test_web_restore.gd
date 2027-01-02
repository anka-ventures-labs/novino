extends SceneTree
## Exercise browser save transitions with the real Ride and locally mounted assets.
## sh tools/mac.sh test tests/test_web_restore.gd

const Web := preload("res://web.gd")
const Host := preload("res://tests/test_sandbox_host.gd")
var failed := 0
var watch := Host.Watch.new()


class Game extends Host.Fixture:
	func arrive(_at: Vector3) -> void: pass


func _initialize() -> void: run.call_deferred()


func check(ok: bool, what: String) -> void:
	if ok: return
	failed += 1
	printerr("FAIL ", what)


func run() -> void:
	OS.add_logger(watch)
	var game := Game.new()
	root.add_child(game)
	var keep := Web.KeepWeb.new("user://test-web-restore-%d" % OS.get_process_id())
	var bytes := FileAccess.get_file_as_bytes("res://tests/before_altered.save")
	var old: Dictionary = keep._inspect_bytes(bytes).data
	bytes[-1] = bytes[-1] ^ 1
	check(keep._inspect_bytes(bytes).is_empty(), "damaged mirror fails SHA-256")
	check(Web.prepare_boot_save(old) == old and Web._pending_save_ride.is_empty(), "desktop bypass")
	check(Web.make_keep("user://unused").get_script() == Web.Keep, "desktop Keep")
	# Simulate the browser before and after mounting the packs, without a JS bridge.
	Web._browser = true
	Web._vol_ready = true
	Web._vol_available = {"cars_story": 1, "cars_veryfast": 1, "bikes": 1}
	var boot := Web.prepare_boot_save(old)
	check(boot.ride.folder == "" and not boot.ride.seated, "defer the old ride")
	check("cars_story" in Web._pending_save_vols and "bikes" in Web._pending_save_vols, "old car and parked bikes mapped before fetching")
	game.restore(boot)
	var pending: Dictionary = game.snapshot()
	check(pending.ride.folder == Host.CAR and pending.ride.parked.size() == 2 and pending.at == old.at, "pagehide before Continue")
	check(not await Web.ensure_for_play(game) and game.snapshot().ride == pending.ride, "interrupted Continue preserves the ride")
	Web._vol_mounted = {"cars_story": true, "bikes": true}
	check(await Web.ensure_for_save(old, game), "old hand save resolves mounted models")
	check(await Web.ensure_for_play(game), "Continue with the old save")
	check(game.ride.folder == Host.CAR and game.ride._returned.size() == 2 and game.parts.driving.wrecks.all.own.stalled, "car, parked bikes and damage restored")
	check(Web._pending_save_ride.is_empty(), "pending save consumed")
	var guards = game.sandbox.guards
	guards._model = null
	var patrol = guards._park(Transform3D.IDENTITY)
	check(patrol.rider != null, "patrol during download")
	guards.clear()
	Web._vol_mounted.cars_veryfast = true
	Web._on_volume_mounted("cars_veryfast", game)
	check(guards._model != null, "mounted patrol model reaches sandbox")
	for id in ["veryfast_34_taxi", "veryfast_minio_taxi", "veryfast_limo_taxi"]:
		var taxi := {"folder": "res://assets/cars/" + id}
		check(not Web._ride_needs_volumes(taxi) and not Web._ride_needs_volumes({"parked": [taxi]}), "base body for " + id)
	var save := game.snapshot()
	save.ride.folder = "res://assets/cars/veryfast_limo_taxi"
	save.ride.livery = {}
	save.ride.drive = {}
	Web._vol_mounted.erase("cars_veryfast")
	game.restore(Web.prepare_boot_save(save))
	Web._vol_mounted.cars_veryfast = true
	check(await Web.ensure_for_play(game) and game.ride.folder == save.ride.folder, "Continue with a taxi")
	Web._browser = false
	game.free()
	await process_frame
	recovery(keep)
	OS.remove_logger(watch)
	print("WEB RESTORE failures=", failed, " errors=", watch.errors)
	quit(int(failed + watch.errors > 0))


func recovery(keep) -> void:
	var path: String = keep.file("auto")
	check(keep.write("auto", {"seq": 1}), "create primary")
	var future := Web.Keep.new(path, 2)
	check(future.write("old", {"seq": 3}), "create a future backup")
	check(keep.write("mirror", {"seq": 2}), "create mirror")
	var bytes := FileAccess.get_file_as_bytes(keep.file("mirror"))
	var before := FileAccess.get_sha256(path + ".old")
	keep._reconcile_bytes(path, Marshalls.raw_to_base64(bytes))
	check(FileAccess.get_sha256(path + ".old") == before and not keep.write("auto", {}) and keep.trouble == keep.NEWER, "future backup blocks rotation")
	for name in [path, path + ".old", keep.file("mirror")]: DirAccess.remove_absolute(name)
