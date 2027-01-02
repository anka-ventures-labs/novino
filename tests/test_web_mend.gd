extends SceneTree
## Verify Atum World's fronts/front.gdshaderinc keeps `anka_bills` unrolled into two calls
## (engine wish 09 / round 8) so Chrome ANGLE over NVIDIA does not drop depth/shadow passes.
##
##   sh tools/mac.sh test tests/test_web_mend.gd

const Walls := preload("res://place/walls.gd")
var failed := 0


func expect(ok: bool, what: String) -> void:
	if ok: return
	failed += 1
	printerr("FAILED: " + what)


func _initialize() -> void:
	var code := FileAccess.get_file_as_string(Walls.HERE + "front.gdshaderinc")
	expect(not code.is_empty(), "the engine's front.gdshaderinc is read")
	var bills := _bills(code)
	expect(code.contains("void anka_bill("), "anka_bill helper exists in front.gdshaderinc")
	expect(not bills.contains("for ("), "no loop in anka_bills")
	expect(bills.count("anka_bill(color, along, high, pixel, ") == 2, "anka_bills calls anka_bill twice")
	print("Web mend of the fronts: %s" % ("FAILED (%d)" % failed if failed else "OK"))
	quit(int(failed > 0))


func _bills(code: String) -> String:
	var from := code.find("void anka_bills(")
	return code.substr(from, code.find("\n}\n", from) - from) if from >= 0 else ""
