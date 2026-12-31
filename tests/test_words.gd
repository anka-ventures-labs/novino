extends SceneTree
## Reads every line of the story in both languages with place/people/words.gd and looks at the mouth it makes. No town, no people, a few seconds.
##   sh tools/mac.sh test tests/test_words.gd [-- --say vi "Bắt lấy."] [--slow]
const Words := preload("res://place/people/words.gd")
const Scenes := preload("res://place/scenes.gd")
const FILES := ["activities", "artifacts", "barks", "cutscenes", "dialogues_act1", "dialogues_acts2_to_4", "missions", "moves", "regards"]
var _bad := 0
var _checked := 0


func expect(good: bool, what: String) -> void:
	_checked += 1
	if good: return
	_bad += 1
	if _bad <= 60: printerr("FAILED: ", what)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--read"):
		# How every word of the story is read, for whoever wants to look it over.
		for language in ["vi", "en"]:
			var rows := []
			for file in FILES: _gather(JSON.parse_string(FileAccess.get_file_as_string("res://story/%s.json" % file)), file, rows)
			var all := {}
			for row in rows: for one in Words.read(row[1][language], language): all[one.word.to_lower()] = ".".join(one.sounds.map(func(part): return part.of))
			var out := PackedStringArray()
			for word in all: if language == "en" or not Words.vietnamese(word): out.append(word + " " + all[word])
			print(language, ": ", ", ".join(out))
		return quit()
	if args.has("--say"):
		var i := args.find("--say")
		show(" ".join(args.slice(i + 2)), args[i + 1])
		return quit()
	letters()
	numbers()
	edges()
	story()
	print("WORDS OK, %d checks" % _checked if not _bad else "WORDS FAILED %d of %d" % [_bad, _checked])
	quit(1 if _bad else 0)


static func sounds(text: String, language: String) -> String:
	return " ".join(Words.read(text, language).map(func(one): return ".".join(one.sounds.map(func(part): return part.of))))


func show(text: String, language: String) -> void:
	var line := Words.line(text, language, Scenes.reading({"en": text, "vi": text}))
	print(sounds(text, language), "   ", line.syllables, " syllables, said after ", line.ends)
	for word in line.words: print(word)


# Words whose sounds are known.
func letters() -> void:
	for row in [["vi", "chuối", "SuOj"], ["vi", "quốc", "KwOM"], ["vi", "phố", "FO"], ["vi", "người", "KUxj"], ["vi", "nghiêng", "KieK"], ["vi", "giữ", "TU"], ["vi", "gì", "Ki"], ["vi", "khuya", "Kwix"],
			["vi", "mừng", "MUK"], ["vi", "ông", "OM"], ["vi", "đẹp", "TEM"], ["vi", "yêu", "iew"], ["vi", "Tú", "Tu"], ["vi", "hoa", "Kwa"], ["vi", "của", "Kux"],
			["en", "maybe", "Mej.Mi"], ["en", "scooter", "TKu.Tx"], ["en", "remember", "RE.MEM.MxR"], ["en", "phone", "FOwT"], ["en", "five", "FajF"], ["en", "wheel", "wiT"], ["en", "Chú", "Su"], ["en", "Tám", "TaM"], ["en", "Tú's", "TuT"], ["en", "Khánh's", "KaKT"], ["en", "stopped", "TToMT"], ["en", "bubble", "Mx.MxT"]]:
		expect(sounds(row[1], row[0]) == row[2], "%s should sound like %s and not %s" % [row[1], row[2], sounds(row[1], row[0])])
	# The same letter written as one character or as two.
	for word: String in ["ế", "ợ", "ậ", "ằ"]:
		var parts: String = {"ế": "ê\u0301", "ợ": "o\u031b\u0323", "ậ": "a\u0323\u0302", "ằ": "a\u0306\u0300"}[word]
		expect(sounds("m" + word, "vi") == sounds("m" + parts, "vi"), "m" + word + " in two pieces sounds different")


func numbers() -> void:
	for row in [["500", "năm trăm", "five hundred"], ["1.02", "một chấm không hai", "one point oh two"], ["7:22", "bảy giờ hai mươi hai", "seven twenty two"], ["21", "hai mươi mốt", "twenty one"], ["15", "mười lăm", "fifteen"],
			["500.000", "năm trăm nghìn", "five hundred thousand"], ["68,000,000", "sáu mươi tám triệu", "sixty eight million"], ["105", "một trăm linh năm", "one hundred five"], ["2026", "hai nghìn hai mươi sáu", "twenty twenty six"], ["04", "không bốn", "oh four"]]:
		expect(Words.number(row[0], true) == row[1], "%s is read as %s" % [row[0], Words.number(row[0], true)])
		expect(Words.number(row[0], false) == row[2], "%s is read as %s" % [row[0], Words.number(row[0], false)])
	for row in [["500k", "vi", 3], ["500k", "en", 4], ["S1.02", "vi", 5], ["S1.02", "en", 5], ["12A1", "vi", 4], ["BQL", "vi", 3], ["BQL", "en", 3], ["1 2 3", "vi", 3]]:
		expect(Words.line(row[0], row[1], 5.0).syllables == row[2], "%s has %d syllables in %s and not %d" % [row[0], row[2], row[1], Words.line(row[0], row[1], 5.0).syllables])


func edges() -> void:
	for text in ["", " ", "...", "—", "[E]", "?!"]:
		var none := Words.line(text, "vi", 2.0)
		none.at(0.5)
		expect(none.over() and none.mouth == PackedFloat32Array([0, 0, 0, 0, 0, 0]), "'%s' is no word" % text)
	var one := Words.line("Bố mẹ ơi! Con về rồi.", "vi", 4.0)
	var two := Words.line("Bố mẹ ơi! Con về rồi.", "vi", 4.0)
	one.at(3.0)
	one.at(0.7)
	two.at(0.7)
	expect(one.mouth == two.mouth, "The same moment looks the same whether time ran back or not")
	var quick := Words.line("Bố mẹ ơi! Con về rồi, con mệt lắm rồi, cho con ngủ một giấc đã.", "vi", 1.5)
	expect(quick.ends <= 1.5, "Little time makes haste")
	expect(Words.line("Đi!", "vi", 9.0).ends < 1.0, "Much time does not draw words out")


func story() -> void:
	var rows := []
	for file in FILES:
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://story/%s.json" % file))
		expect(data != null, "Cannot read " + file)
		_gather(data, file, rows)
	expect(rows.size() > 900, "Only %d lines" % rows.size())
	var began := Time.get_ticks_usec()
	var lines := []
	for row in rows:
		# As short as each may stay: a line of a scene, or a shout of the street.
		var long := minf(Scenes.reading(row[1]), maxf(2.5, maxi(row[1].en.length(), row[1].vi.length()) / 15.0))
		for language in ["vi", "en"]:
			var text: String = row[1][language].replace("{player}", "Phong")
			lines.append([row[0], language, text, long, Words.line(text, language, long)])
	print("%d lines, %.2f ms for each" % [lines.size(), (Time.get_ticks_usec() - began) / 1000.0 / lines.size()])
	began = Time.get_ticks_usec()
	var steps := 0
	for row in lines.slice(0, 300):
		var t := 0.0
		while t < row[4].ends:
			row[4].at(t)
			t += 1.0 / 60.0
			steps += 1
	print("%.1f us for each picture of a mouth that speaks" % [float(Time.get_ticks_usec() - began) / steps])
	var pace := {"vi": [], "en": []}
	for row in lines: check(row, pace)
	for language in pace:
		pace[language].sort()
		var all: Array = pace[language]
		print("%s: syllables a second, slowest %.1f, middle %.1f, one in ten above %.1f, fastest %.1f" % [language, all[0], all[all.size() / 2], all[all.size() * 9 / 10], all[-1]])


func _gather(value: Variant, at: String, rows: Array) -> void:
	if value is Dictionary:
		if value.get("en") is String and value.get("vi") is String: rows.append([at, value])
		for key in value: _gather(value[key], at + "/" + str(key), rows)
	elif value is Array: for i in value.size(): _gather(value[i], "%s/%d" % [at, i], rows)


func check(row: Array, pace: Dictionary) -> void:
	var language: String = row[1]
	var text: String = row[2]
	var line: Words.Line = row[4]
	var where := "%s %s '%s'" % [row[0], language, text.left(50)]
	expect(line.syllables > 0, where + " has no shapes")
	expect(line.ends <= row[3], where + " is said after %.2f s and shown for %.2f" % [line.ends, row[3]])
	for i in line._times.size() - 1: if line._times[i + 1] < line._times[i]: expect(false, where + " runs backwards")
	line.at(line.ends)
	expect(line.over() and Array(line.mouth).max() < 0.001, where + " ends with an open mouth")
	if line.syllables > 7: pace[language].append(line.syllables / (line.words[-1][2] - line.words[0][1]))
	for word in line.words:
		var most := PackedFloat32Array([0, 0, 0, 0, 0, 0])
		var least := 1.0	# how far lips come apart in it
		var t: float = word[1]
		while t <= word[2]:
			line.at(t)
			for i in 6: most[i] = maxf(most[i], line.mouth[i])
			least = minf(least, line.mouth[4])
			t += 0.008
		# Straight from the letters, without the code that is tested.
		var small: String = word[0].to_lower()
		if small.length() < 2 or small[0] >= "0" and small[0] <= "9" or word[0] == word[0].to_upper() and small.length() < 5: continue
		var bare := small.replace("pph", "f").replace("ph", "f")
		if language == "en" and "receipt" in bare: bare = bare.replace("p", "")
		var what := "%s: '%s' at %.2f" % [where, word[0], word[1]]
		if "m" in bare or "b" in bare or "p" in bare: expect(most[4] > 0.85, what + " with open lips, %.2f" % most[4])
		expect(least < 0.2 or small in ["hmm", "mm"], what + " and lips never part, %.2f" % least)
		if "f" in bare or "v" in bare: expect(most[3] > 0.7, what + " without a lip at the teeth, %.2f" % most[3])
		if language != "vi" or not Words.vietnamese(small): continue
		var vowels := ""
		for one in small: vowels += Words.TONES[one][0] if Words.TONES.has(one) else ""
		if vowels in ["a", "ă", "ai", "ay", "ao", "au"] and small.left(2) != "qu": expect(most[0] > 0.24, what + " with a shut jaw, %.2f" % most[0])
		if vowels in ["o", "ô", "u", "ôi", "uô", "oi"] and small.left(2) != "qu": expect(most[1] > 0.30, what + " without round lips, %.2f" % most[1])
		if vowels in ["i", "ê", "e", "iê"] and small.left(2) not in ["gi", "qu"]: expect(most[2] > 0.34, what + " without wide lips, %.2f" % most[2])
