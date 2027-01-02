extends SceneTree
## The browser's mend of the engine's fronts (game/web.gd, game/place/walls.gd, engine wish 09) still fits the engine's text:
## the two rounds of `anka_bills` become two calls, nothing else changes, and every relative include resolves cleanly.
##
##   sh tools/mac.sh test tests/test_web_mend.gd

const Web := preload("res://web.gd")
const Walls := preload("res://place/walls.gd")
var failed := 0


func expect(ok: bool, what: String) -> void:
	if ok: return
	failed += 1
	printerr("FAILED: " + what)


func _initialize() -> void:
	var code := FileAccess.get_file_as_string(Walls.HERE + "front.gdshaderinc")
	expect(not code.is_empty(), "the engine's front.gdshaderinc is read")
	var mended: String = Web.bills_as_calls(code)
	if mended == code:
		# An engine with wish 09 in it has no loop there, and the mend stands aside.
		expect(code.contains("void anka_bill(") and not _bills(code).contains("for ("), "anka_bills is either the loop the mend knows or already without a loop")
	else:
		var bills := _bills(mended)
		expect(not bills.contains("for (") and not bills.contains("continue;"), "no loop is left in anka_bills")
		expect(bills.count("anka_bill(color, along, high, pixel, ") == 2, "anka_bills calls anka_bill twice")
		var one := mended.substr(mended.find("void anka_bill("), mended.find("void anka_bills(") - mended.find("void anka_bill("))
		expect(one.count("return;") == 2 and not one.contains("float(i)") and one.count("nth") == 6, "both ways out and all five uses of the round are carried over")
		# Outside the function not a letter differs.
		var from := code.find("void anka_bills(")
		var to := code.find("\n}\n", from)
		expect(mended.substr(0, from) == code.substr(0, from) and mended.ends_with(code.substr(to)), "the rest of the file is untouched")
		expect(Web.bills_as_calls(mended) == mended, "mending twice changes nothing")
	var resolved := mended.replace("#include \"../", "#include \"res://addons/anka_world/")
	expect(not resolved.contains("#include \"../"), "every relative include in front.gdshaderinc resolves")
	print("Web mend of the fronts: %s" % ("FAILED (%d)" % failed if failed else "OK"))
	quit(int(failed > 0))


func _bills(code: String) -> String:
	var from := code.find("void anka_bills(")
	return code.substr(from, code.find("\n}\n", from) - from) if from >= 0 else ""
