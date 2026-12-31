extends RefCounted
## Turns a line of the script into what a mouth does while it is said. Pure: the same words, language and time always give the same mouth.
##
##   var line := Words.line("Bắt lấy. Gậy nhôm, quấn cán rồi", "vi", 3.4)     # 3.4 s is as long as the subtitle stays
##   line.at(1.2)              # then line.mouth holds how much of each of SHAPES, line.brow and line.nod what goes with it
##   line.ends                 # when all is said. Before that time, or at it, the mouth is shut again
##   line.words                # [[word, from, to], …]
##
## Words become syllables, and syllables sounds. A Vietnamese word is one syllable whose letters say exactly how it sounds. English is read by a short list
## of rules and a list of the words that break them. A sound is one letter of SOUNDS, which says how lips and jaw stand. Nobody hears it, so sounds that
## look alike are one: M is b, m and p.

const SHAPES := ["open", "oh", "eh", "ff", "shut", "teeth"]	# of the seventeen in life.gd
## How much of each shape a sound is, and how much of a syllable's time it takes.
const SOUNDS := {
	"a": [[0.46, 0.0, 0.12, 0.0, 0.0, 0.0], 1.6],	# a, ă, ah
	"A": [[0.36, 0.0, 0.34, 0.0, 0.0, 0.0], 1.6],	# cat
	"x": [[0.25, 0.0, 0.16, 0.0, 0.0, 0.0], 1.3],	# ơ, â, and the English vowel without stress
	"E": [[0.24, 0.0, 0.62, 0.0, 0.0, 0.04], 1.6],	# e, bed
	"e": [[0.10, 0.0, 0.74, 0.0, 0.0, 0.10], 1.6],	# ê, day
	"i": [[0.03, 0.0, 0.62, 0.0, 0.0, 0.26], 1.5],	# i, y, see
	"I": [[0.09, 0.0, 0.48, 0.0, 0.0, 0.12], 1.3],	# sit
	"U": [[0.06, 0.0, 0.26, 0.0, 0.0, 0.24], 1.5],	# ư
	"o": [[0.32, 0.50, 0.0, 0.0, 0.0, 0.0], 1.6],	# o, saw
	"O": [[0.13, 0.80, 0.0, 0.0, 0.0, 0.0], 1.6],	# ô, go
	"u": [[0.03, 0.95, 0.0, 0.0, 0.0, 0.0], 1.6],	# u, too
	"w": [[0.02, 0.88, 0.0, 0.0, 0.0, 0.0], 0.8],	# qu, w, oa
	"j": [[0.04, 0.0, 0.52, 0.0, 0.0, 0.18], 0.7],	# the end of ai and say, y of yes
	"M": [[0.0, 0.0, 0.0, 0.0, 1.0, 0.0], 0.95],	# m, b, p
	"F": [[0.03, 0.0, 0.0, 0.90, 0.0, 0.0], 0.85],	# v, ph, f
	"T": [[0.09, 0.0, 0.12, 0.0, 0.0, 0.16], 0.6],	# the tongue behind the teeth: t, đ, n, l, s, x, d, th
	"S": [[0.06, 0.34, 0.0, 0.0, 0.0, 0.20], 0.7],	# sh, ch, tr, j
	"R": [[0.09, 0.26, 0.0, 0.0, 0.0, 0.04], 0.6],	# r
	"K": [[0.13, 0.0, 0.05, 0.0, 0.0, 0.0], 0.5]}	# far back, where nobody sees it: c, k, g, h, ng, nh
const VOWELS := "aAxEeiIUoOu"
## How much of its neighbours a sound of the tongue takes on. Lips and teeth take on nothing.
const LEANS := {"T": 0.5, "K": 0.7, "R": 0.4, "S": 0.3}
## Syllables in a second when there is time enough.
const PACE := {"vi": 4.7, "en": 5.0}
const FIRST := 0.08	# seconds between the first letter on the screen and the first sound
const CLOSES := 0.12	# and what lips need to come to rest
## Seconds of silence after each mark. `BREATH` is as short as they get when there is little time.
const MARKS := {",": 0.18, ";": 0.28, ":": 0.28, ".": 0.40, "!": 0.40, "?": 0.40, "…": 0.48, "—": 0.28, "–": 0.24, "·": 0.30, "\n": 0.35, "(": 0.10, ")": 0.10, "↔": 0.15}
const BREATH := 0.35


## One line, or as much of it as stands on the screen at a time.
class Line extends RefCounted:
	var words := []
	## Seconds until it is said and the mouth is at rest.
	var ends := 0.0
	var t := 0.0
	var mouth := PackedFloat32Array([0, 0, 0, 0, 0, 0])
	## From 0 to 1, brows on the word that matters. In radians, how far the head is bowed.
	var brow := 0.0
	var nod := 0.0
	var syllables := 0
	var _times := PackedFloat32Array()
	var _rows := []	# [when, sound, how loud]
	var _beats := []	# [when, brow, nod]
	# Between which two of the rows it is now, and how the lips stand at both.
	var _here := -1
	var _from: PackedFloat32Array
	var _to: PackedFloat32Array

	func over() -> bool: return t >= ends

	func at(when: float) -> void:
		var last := _times.size() - 1
		if last < 0:
			t = when
			return
		var now := 0 if when < t or _here < 0 else _here
		t = when
		while now < last - 1 and _times[now + 1] <= when: now += 1
		if now != _here:
			_here = now
			_from = _key(_rows, now)
			_to = _key(_rows, now + 1)
		var k := smoothstep(_times[_here], _times[_here + 1], when)
		for i in 6: mouth[i] = lerpf(_from[i], _to[i], k)
		brow = 0.0
		nod = 0.0
		for beat in _beats:
			if absf(when - beat[0]) > 0.6: continue
			var much: float = smoothstep(-0.12, 0.03, when - beat[0]) * (1.0 - smoothstep(0.10, 0.58, when - beat[0]))
			brow += beat[1] * much
			nod += beat[2] * much

	# How the lips stand for one sound between its neighbours.
	func _key(rows: Array, i: int) -> PackedFloat32Array:
		var out := PackedFloat32Array([0, 0, 0, 0, 0, 0])
		var s: String = rows[i][1]
		if not s: return out
		var own: Array = SOUNDS[s][0]
		for k in 6: out[k] = own[k] * (1.0 if k in [3, 4] else rows[i][2])
		var leans: float = LEANS.get(s, 0.0)
		if not leans: return out
		for k in 3:
			var near := 0.0
			for j in [i - 1, i + 1]:
				var other: String = rows[j][1]
				if other and other in VOWELS + "w": near += SOUNDS[other][0][k] * rows[j][2] * (0.35 if j < i else 0.65)
			out[k] = lerpf(out[k], near, leans * (0.6 if k == 0 else 1.0))
		return out


## `seconds` is how long the words stand there. They are said at a natural pace, and faster only if they would not be over by then.
static func line(text: String, language: String, seconds: float) -> Line:
	var out := Line.new()
	var said := read(text, language)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(text)
	# As long as each syllable and silence would like to be.
	var speaks := 0.0
	var waits := 0.0
	for i in said.size():
		var one: Dictionary = said[i]
		if i == said.size() - 1: one.pause = 0.0
		elif one.pause > 0.0: one.sounds[-1].long *= 1.35	# the last syllable before a breath is drawn out
		waits += one.pause
		for part in one.sounds:
			speaks += part.long / PACE[language]
			out.syllables += 1
	if not out.syllables: return out
	var room := maxf(seconds - FIRST - CLOSES - 0.02, 0.05)
	var hush := clampf((room - speaks) / waits, BREATH, 1.0) if waits else 1.0
	var haste := minf(1.0, room / (speaks + waits * hush))
	var lead := FIRST * minf(1.0, seconds)
	var now := lead
	var rows := [[0.0, "", 0.0]]	# [when, sound, how loud]
	var phrase := 0
	for i in said.size():
		var one: Dictionary = said[i]
		var begins := now
		for part in one.sounds:
			var long: float = part.long / PACE[language] * haste
			var share := 0.0
			for s: String in part.of: share += SOUNDS[s][1]
			# Nobody opens the jaw twice alike. It sinks a little toward the end of a sentence.
			var loud: float = dice.randf_range(0.84, 1.10) * one.loud * (1.0 - 0.02 * mini(phrase, 7)) * lerpf(0.86, 1.0, clampf(part.long, 0.0, 1.0))
			for s: String in part.of:
				var takes: float = long * SOUNDS[s][1] / share
				if s in "MF" or s in VOWELS and takes > 0.12:
					# Held for a moment: lips that only touch in passing would not be seen to close.
					rows.append([now + takes * 0.22, s, loud])
					rows.append([now + takes * 0.72, s, loud])
				else: rows.append([now + takes * 0.5, s, loud])
				now += takes
			phrase += 1
		out.words.append([one.word, begins, now])
		if one.pause > 0.0:
			var still: float = one.pause * hush * haste
			if still > 0.12:
				rows.append([now + 0.07, "", 0.0])
				rows.append([now + still - 0.05, "", 0.0])
			now += still
			phrase = 0
	rows.append([now + CLOSES * minf(1.0, haste + 0.3), "", 0.0])
	out.ends = minf(rows[-1][0], seconds)
	rows[-1][0] = out.ends
	out._rows = rows
	for row in rows: out._times.append(row[0])
	_beat(out, said, dice)
	return out


# One word of a sentence at most is meant, and not every one of them.
static func _beat(out: Line, said: Array, dice: RandomNumberGenerator) -> void:
	var last := -9.0
	var best := -1
	var most := 0.0
	for i in said.size():
		var one: Dictionary = said[i]
		var ends: bool = one.mark in ".!?…\n" and one.mark != "" or i == said.size() - 1
		var weighs: float = one.sounds.size() * 0.3 + one.weight + (3.0 if one.shouts else 0.0) + (1.4 if ends and one.mark in ["!", "?"] else 0.0) + dice.randf() * 0.5
		if weighs > most:
			most = weighs
			best = i
		if not ends: continue
		var when: float = out.words[best][1] + 0.05
		var asks: bool = one.mark == "?"
		var much := 0.75 if asks else 0.85 if said[best].shouts else 0.55 if one.mark == "!" else 0.40
		var lifts: bool = asks or said[best].shouts or dice.randf() < (0.5 if one.mark == "!" else 0.22)
		var nods: bool = not asks and dice.randf() < 0.38
		if when - last > 1.1 and (lifts or nods):
			out._beats.append([when, much * dice.randf_range(0.75, 1.0) if lifts else 0.0, dice.randf_range(0.025, 0.055) if nods else 0.0])
			last = when
		most = 0.0
		best = -1


# --- from letters to sounds

const TOKEN := "\\[[^\\]]*\\]|\\d+(?:[.,:]\\d+)*|[\\p{L}\\p{M}]+(?:['’][\\p{L}\\p{M}]+)*|\\.\\.+|[^\\s]|\\n"
static var _known := [{}, {}]
static var _tokens := RegEx.create_from_string(TOKEN)

## The words of a line: [{word, sounds: [{of: "Ta", long: 1.0}], pause, mark, loud, shouts, weight}].
static func read(text: String, language: String) -> Array:
	var vi := language == "vi"
	var out := []
	var before := ""
	var joined := -1
	for found in _tokens.search_all(text):
		var token := found.get_string()
		var close := found.get_start() == joined	# to what stands before it: 500k, S1
		joined = found.get_end()
		var letter := token[0]
		if token.begins_with("[") and token.length() > 2: continue
		if token.begins_with(".."): token = "…"
		if MARKS.has(token) or token in "-/\"'’“”‘[]{}<>":
			var pause: float = MARKS.get(token, 0.22 if token == "-" and not close else 0.0)
			if out and pause > 0.0:
				out[-1].pause = maxf(out[-1].pause, pause)
				if token in ".!?…\n" or not out[-1].mark: out[-1].mark = "?" if "?" in [token, out[-1].mark] else token
				if token in "!…": for k in range(out.size() - 1, -1, -1):
					if k < out.size() - 1 and out[k].mark in ".!?…\n" and out[k].mark: break
					out[k].loud *= 1.08 if token == "!" else 0.88
			before = ""
			continue
		var spoken := token
		if letter >= "0" and letter <= "9": spoken = number(token, vi)
		elif SIGNS.has(token): spoken = SIGNS[token][1 if vi else 0]
		elif close and before and before[0] >= "0" and before[0] <= "9" and UNITS.has(token): spoken = UNITS[token][1 if vi else 0]
		elif _spelt(token, vi, close): spoken = _letters(token, vi)
		elif not letter.to_lower() != letter.to_upper(): continue
		var one := {"word": token, "sounds": [], "pause": 0.0, "mark": "", "loud": 1.0, "weight": 1.0,
			"shouts": token.length() > 2 and spoken == token and token == token.to_upper()}
		for word in spoken.split(" ", false): one.sounds.append_array(syllables(word, vi))
		if one.shouts: one.loud = 1.12
		if token.to_lower() in LIGHT: one.weight = 0.0
		before = token
		if one.sounds: out.append(one)
	return out


# Letter by letter: BQL, the S of S1, and whatever has no vowel to say it with.
static func _spelt(token: String, vi: bool, close: bool) -> bool:
	if token != token.to_upper() or token.length() > 4: return false
	if token.length() == 1: return close or token not in "AIO" and not token.to_lower() in TONES
	if token in ["BQL", "VIP", "OCP", "VF", "PE", "PA", "HOA", "CCTV", "SD", "ID", "DJ", "UV", "GB", "HDMI", "USB", "CLB", "EC", "VND", "TV", "GPS", "KO"]: return true
	if token == "LED": return not vi
	for one in token.to_lower(): if one in "aeiouy" or TONES.has(one): return false
	return true


static func _letters(token: String, vi: bool) -> String:
	var out := PackedStringArray()
	for one in token.to_lower(): out.append(NAMES.get(one, ["", ""])[1 if vi else 0])
	return " ".join(out)


## One word as [{of: its sounds, long: 1 for a usual syllable}]. What was read once is remembered: people say the same words again and again.
static func syllables(word: String, vi := false) -> Array:
	var known: Dictionary = _known[int(vi)]
	if not known.has(word): known[word] = _read(word, vi)
	# line() draws some of them out.
	return known[word].map(func(part): return part.duplicate())


static func _read(word: String, vi: bool) -> Array:
	var small := word.to_lower().replace("’", "'")
	if EXTRA.has(small) and not vi: return _cut(EXTRA[small], small)
	var marked := false
	for one in small: marked = marked or one in "ăâđêôơư" or TONES.has(one) and TONES[one][1] > 0
	if vi or marked or small in NAMED:
		# Tú's is Tú, and then an s.
		var row := vietnamese(small.trim_suffix("'s"))
		if row:
			if small.ends_with("'s"): row.of += "T"
			return [row]
	return _cut(EXTRA.get(small, english(small)), small)


## A Vietnamese syllable, or {} if it is none.
static func vietnamese(word: String) -> Dictionary:
	var plain := ""
	var tone := 0
	for one in word:
		if MODIFIES.has(one):
			# A letter whose mark comes as a character of its own.
			var how: Variant = MODIFIES[one]
			if how is int: tone = how
			elif plain: plain = plain.left(-1) + how.get(plain[-1], plain[-1])
			continue
		var row: Array = TONES.get(one, [one, 0])
		plain += row[0]
		if row[1]: tone = row[1]
	var first := ""
	for one: String in BEGINS:
		if plain.begins_with(one) and (one not in ["gi", "qu"] or plain.length() > 2 and plain[2] in "aăâeêioôơuưy"):
			first = one
			break
	var rest := plain.substr(first.length())
	var last := ""
	for one: String in ["ng", "nh", "ch", "c", "m", "n", "p", "t"]:
		if rest.length() > one.length() and rest.ends_with(one):
			last = one
			break
	var core := rest.left(-last.length()) if last else rest
	if not CORES.has(core): return {}
	var sounds: String = BEGINS.get(first, "") + CORES[core]
	if last: sounds += "M" if last in ["m", "p"] or last in ["ng", "c"] and core in ["o", "ô", "u"] else "T" if last in ["n", "t"] else "K"	# ông, học, cũng end with shut lips
	return {"of": sounds, "long": 0.86 if last in ["c", "ch", "p", "t"] else 1.12 if tone >= 3 else 1.0}


## The sounds of an English word by its spelling.
static func english(word: String) -> String:
	var out := ""
	var i := 0
	var n := word.length()
	var vowels := 0
	for one in word: vowels += int(one in "aeiouy")
	while i < n:
		var c := word[i]
		var next := word[i + 1] if i + 1 < n else ""
		if TONES.has(c) and c not in "aeiouy": c = {"ă": "a", "â": "a", "ê": "e", "ô": "o", "ơ": "o", "ư": "u"}.get(TONES[c][0], TONES[c][0])
		var took := 0
		for long in [5, 4, 3, 2]:
			var piece := word.substr(i, long)
			if piece.length() < long: continue
			if i + long == n and ENDS.has(piece) and (i > 0 or piece.length() > 2):
				out += ENDS[piece]
				took = long
				break
			if PIECES.has(piece):
				out += PIECES[piece]
				took = long
				break
		if took:
			i += took
			continue
		if c == next and c not in "aeiou":
			i += 1
			continue
		if c in "aeiou" or c == "y" and i > 0:
			var tail := word.substr(i + 1)
			if c == "e" and i > 0 and out and (tail == "" or tail == "'s" or tail == "s" and word[i - 1] not in "sxzcg" or tail == "d" and word[i - 1] not in "td") and _voiced(out): pass
			elif i + 2 < n and next not in "aeiouywxr'" and word[i + 2] == "e" and (i + 3 == n or word.substr(i + 3) in ["s", "d", "r", "rs", "'s"]): out += {"a": "ej", "e": "i", "i": "aj", "o": "Ow", "u": "u", "y": "aj"}[c]
			elif c == "y": out += "aj" if vowels == 1 and i == n - 1 else "i" if i == n - 1 else "I"
			elif i == n - 1: out += {"a": "x", "e": "i", "i": "i", "o": "Ow", "u": "u"}[c]
			else: out += {"a": "A", "e": "E", "i": "I", "o": "o", "u": "x"}[c]
		elif c in "bmp": out += "M"
		elif c in "fv": out += "F"
		elif c == "w": out += "w"
		elif c == "r": out += "R"
		elif c == "y": out += "j"
		elif c == "c": out += "T" if next and next in "eiy" else "K"
		elif c == "g": out += "S" if next and next in "ei" and i > 0 else "K"
		elif c == "j": out += "S"
		elif c in "kqh": out += "K"
		elif c == "x": out += "KT"
		elif c in "dlnstzđ": out += "T"
		i += 1
	return out


static func _voiced(sounds: String) -> bool:
	for one in sounds: if one in VOWELS: return true
	return false


# A string of sounds as syllables: a consonant goes to the vowel after it, and the first of several to the one before.
static func _cut(sounds: String, word: String) -> Array:
	if not sounds: return []
	var out := []
	var from := 0
	var seen := false
	var i := 0
	while i < sounds.length():
		if sounds[i] in VOWELS:
			if seen:
				var k := i
				while k > from and sounds[k - 1] not in VOWELS + "wj": k -= 1
				# The end of "ow" stays with it, but a w that begins "away" goes on.
				if i - k > 1: k += 1
				elif k == i and sounds[i - 1] == "w" and i > from + 1 and sounds[i - 2] not in "aO": k -= 1
				out.append(sounds.substr(from, k - from))
				from = k
			seen = true
		i += 1
	out.append(sounds.substr(from))
	var rows := []
	for k in out.size(): rows.append({"of": out[k], "long": 0.68 if word in LIGHT else 1.12 if k == 0 else 0.86})
	return rows


# --- numbers

## "S1.02" has "1.02": one point oh two, một chấm không hai. "7:22" is a time, "500.000" half a million.
static func number(token: String, vi: bool) -> String:
	if ":" in token:
		var parts := PackedStringArray()
		var hand := token.split(":")
		for i in hand.size():
			if vi: parts.append(count(int(hand[i]), true) + [" giờ", "", " giây"][mini(i, 2)] if i != 1 or int(hand[i]) else "")
			elif i == 0 or int(hand[i]): parts.append(("oh " if hand[i].begins_with("0") and hand[i].length() == 2 else "") + count(int(hand[i]), false))
		return " ".join(parts)
	for mark in [".", ","]:
		if not mark in token: continue
		var groups := token.split(mark)
		if range(1, groups.size()).all(func(i): return groups[i].length() == 3): return count(int("".join(groups)), vi)
		var after := PackedStringArray()
		for one in "".join(groups.slice(1)): after.append(["không" if vi else "oh", count(int(one), vi)][int(one != "0")])
		return "%s %s %s" % [count(int(groups[0]), vi), "chấm" if vi else "point", " ".join(after)]
	if token.length() > 1 and token[0] == "0": return ("không " if vi else "oh ") + count(int(token), vi)
	if not vi and token.length() == 4 and token[0] in "12" and token[1] != "0" or not vi and token.begins_with("202"): return count(int(token.left(2)), false) + " " + count(int(token.right(2)), false)
	return count(int(token), vi)


static func count(n: int, vi: bool) -> String:
	var ones: Array = VI_ONES if vi else EN_ONES
	if n < (10 if vi else 20): return ones[n]
	for row in [[1000000000, "billion", "tỷ"], [1000000, "million", "triệu"], [1000, "thousand", "nghìn"], [100, "hundred", "trăm"]]:
		if n < row[0]: continue
		var rest: int = n % int(row[0])
		@warning_ignore("integer_division")
		var out: String = count(n / int(row[0]), vi) + " " + row[2 if vi else 1]
		return out if not rest else out + (" linh " if vi and row[0] == 100 and rest < 10 else " ") + count(rest, vi)
	@warning_ignore("integer_division")
	var ten := n / 10
	var one := n % 10
	if vi: return ("mười" if ten == 1 else ones[ten] + " mươi") + ("" if not one else " mốt" if one == 1 and ten > 1 else " lăm" if one == 5 else " " + ones[one])
	return EN_TENS[ten] + (" " + ones[one] if one else "")


const VI_ONES := ["không", "một", "hai", "ba", "bốn", "năm", "sáu", "bảy", "tám", "chín"]
const EN_ONES := ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
const EN_TENS := ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
const SIGNS := {"&": ["and", "và"], "%": ["percent", "phần trăm"], "+": ["plus", "cộng"], "#": ["number", "số"], "=": ["is", "bằng"], "×": ["times", "nhân"]}
const UNITS := {"k": ["kay", "nghìn"], "K": ["kay", "ca"], "M": ["million", "triệu"], "m": ["metres", "mét"], "mm": ["millimetre", "mi li"], "km": ["kay em", "cây"], "kg": ["kilos", "cân"], "đ": ["dong", "đồng"],
	"x": ["ex", "ích"], "h": ["hours", "giờ"], "s": ["seconds", "giây"], "th": ["th", ""], "st": ["st", ""], "nd": ["nd", ""], "rd": ["rd", ""]}
## What a letter is called.
const NAMES := {"a": ["ay", "a"], "b": ["bee", "bê"], "c": ["see", "xê"], "d": ["dee", "dê"], "đ": ["dee", "đê"], "e": ["ee", "e"], "f": ["ef", "ép"], "g": ["jee", "giê"], "h": ["aych", "hát"], "i": ["eye", "i"],
	"j": ["jay", "di"], "k": ["kay", "ca"], "l": ["el", "lờ"], "m": ["em", "mờ"], "n": ["en", "nờ"], "o": ["oh", "ô"], "p": ["pee", "pê"], "q": ["cue", "quy"], "r": ["ar", "rờ"], "s": ["ess", "ét"], "t": ["tee", "tê"],
	"u": ["you", "u"], "v": ["vee", "vê"], "w": ["double you", "vê kép"], "x": ["ex", "ích"], "y": ["why", "y"], "z": ["zee", "dét"]}


# --- Vietnamese spelling

## Each letter without its tone, and which tone: 1 sắc, 2 huyền, 3 hỏi, 4 ngã, 5 nặng.
static var TONES := _tones()
const MODIFIES := {"\u0301": 1, "\u0300": 2, "\u0309": 3, "\u0303": 4, "\u0323": 5, "\u0302": {"a": "â", "e": "ê", "o": "ô"}, "\u0306": {"a": "ă"}, "\u031b": {"o": "ơ", "u": "ư"}}
const BEGINS := {"ngh": "K", "ng": "K", "nh": "K", "gh": "K", "kh": "K", "ph": "F", "th": "T", "tr": "S", "ch": "S", "gi": "T", "qu": "Kw",
	"b": "M", "m": "M", "p": "M", "v": "F", "t": "T", "đ": "T", "d": "T", "n": "T", "l": "T", "s": "S", "x": "T", "r": "R", "c": "K", "k": "K", "g": "K", "h": "K"}
const CORES := {"a": "a", "ă": "a", "â": "x", "e": "E", "ê": "e", "i": "i", "y": "i", "o": "o", "ô": "O", "ơ": "x", "u": "u", "ư": "U",
	"ai": "aj", "ao": "aw", "au": "aw", "ay": "aj", "âu": "xw", "ây": "xj", "eo": "Ew", "êu": "ew", "ia": "ix", "iê": "ie", "yê": "ie", "iu": "iw", "iêu": "iew", "yêu": "iew",
	"oa": "wa", "oă": "wa", "oe": "wE", "oai": "waj", "oay": "waj", "oao": "waw", "oeo": "wEw", "oi": "oj", "oo": "o", "ôi": "Oj", "ơi": "xj",
	"ua": "ux", "uâ": "wx", "uây": "wxj", "uê": "we", "uô": "uO", "uôi": "uOj", "uơ": "wx", "ui": "uj", "uy": "wi", "uya": "wix", "uyê": "wie", "uyu": "wiw",
	"ưa": "Ux", "ươ": "Ux", "ưi": "Uj", "ưu": "Uw", "ươi": "Uxj", "ươu": "Uxw"}
## Names that English lines write without a mark.
const NAMED := ["anh", "linh", "nam", "chi", "long", "phong", "trang", "vinh", "hai", "trai", "minh", "tam", "hung", "duc", "em", "lan", "khanh"]


static func _tones() -> Dictionary:
	var out := {}
	for row: String in ["aáàảãạ", "ăắằẳẵặ", "âấầẩẫậ", "eéèẻẽẹ", "êếềểễệ", "iíìỉĩị", "oóòỏõọ", "ôốồổỗộ", "ơớờởỡợ", "uúùủũụ", "ưứừửữự", "yýỳỷỹỵ"]:
		for i in row.length(): out[row[i]] = [row[0], i]
	return out


# --- English spelling

const PIECES := {"ought": "oT", "aught": "oT", "eight": "ejT", "tion": "SxT", "sion": "SxT", "cious": "Sx", "tious": "Sx", "ture": "Sx", "igh": "aj", "eigh": "ej", "tch": "S", "dge": "S", "sch": "SK", "eer": "ix", "ear": "ix", "air": "Ex",
	"oor": "O", "our": "aw", "ous": "xT", "ph": "F", "gh": "", "th": "T", "sh": "S", "ch": "S", "ck": "K", "ng": "K", "wh": "w", "qu": "Kw", "kn": "T", "wr": "R", "ee": "i", "ea": "i", "ie": "i", "ei": "i", "oo": "u",
	"ou": "aw", "ow": "aw", "oa": "Ow", "oi": "oj", "oy": "oj", "ai": "ej", "ay": "ej", "au": "o", "aw": "o", "ew": "u", "ue": "u", "ui": "u", "eu": "u", "ar": "aR", "er": "xR", "ir": "xR", "ur": "xR", "or": "OR", "'s": "T", "'t": "T",
	"'re": "x", "'ll": "xT", "'ve": "F", "'d": "T", "'m": "M", "guy": "Kaj", "gue": "K", "igh'": "aj"}
const ENDS := {"ows": "OwT", "owed": "OwT", "owing": "OwIK", "owner": "OwTx", "are": "Ex", "ore": "O", "ire": "ajx", "ure": "ux", "ow": "Ow", "ey": "i", "ies": "iT", "ied": "iT", "ted": "TIT", "ded": "TIT", "ble": "MxT", "ple": "MxT", "tle": "TxT", "dle": "TxT", "gle": "KxT", "kle": "KxT", "fle": "FxT",
	"mb": "M", "all": "oT", "alk": "oK", "old": "OwT", "ind": "ajT", "ing": "IK", "ful": "FxT", "que": "K"}
## Words that do not sound as they are written.
const EXTRA := {"the": "Tx", "a": "x", "to": "Tu", "of": "xF", "i": "aj", "i'm": "ajM", "i'll": "ajT", "i've": "ajF", "i'd": "ajT", "you": "ju", "your": "jO", "you're": "jO", "yours": "jOT", "youre": "jO", "one": "wxT", "once": "wxT",
	"two": "Tu", "are": "a", "aren't": "aT", "was": "wxT", "wasn't": "wxTxT", "were": "wx", "have": "KAF", "haven't": "KAFxT", "having": "KAFIK", "do": "Tu", "does": "TxT", "doesn't": "TxTxT", "done": "TxT", "don't": "TOwT", "what": "wxT",
	"what's": "wxT", "who": "Ku", "who's": "KuT", "whose": "KuT", "said": "TET", "says": "TET", "some": "TxM", "something": "TxMTIK", "someone": "TxMwxT", "somebody": "TxMMoTi", "come": "KxM", "comes": "KxMT", "coming": "KxMIK",
	"love": "TxF", "loves": "TxFT", "give": "KIF", "gives": "KIFT", "live": "TIF", "gone": "KoT", "none": "TxT", "there": "TEx", "there's": "TExT", "their": "TEx", "they": "Tej", "they're": "TEx", "they'll": "TejT", "where": "wEx", "where's": "wExT",
	"here": "Kix", "here's": "KixT", "because": "MiKxT", "people": "MiMxT", "great": "KRejT", "break": "MRejK", "know": "TOw", "knows": "TOwT", "known": "TOwT", "now": "Taw", "how": "Kaw", "how's": "KawT", "wow": "waw", "cow": "Kaw", "own": "OwT",
	"shown": "SOwT", "slowly": "TTOwTi", "bowl": "MOwT", "good": "KuT", "could": "KuT", "would": "wuT", "should": "SuT", "couldn't": "KuTxT", "wouldn't": "wuTxT", "shouldn't": "SuTxT", "put": "MuT", "full": "FuT", "pull": "MuT", "push": "MuS",
	"eye": "aj", "eyes": "ajT", "buy": "Maj", "by": "Maj", "my": "Maj", "be": "Mi", "me": "Mi", "he": "Ki", "she": "Si", "we": "wi", "we're": "wix", "we'll": "wiT", "we've": "wiF", "he's": "KiT", "she's": "SiT", "it's": "IT", "so": "TOw", "go": "KOw",
	"no": "TOw", "yo": "jOw", "oh": "Ow", "ooh": "u", "ah": "a", "hey": "Kej", "okay": "OwKej", "ok": "OwKej", "away": "xwej", "fourth": "FOT", "đ": "TOM", "maybe": "MejMi", "hundred": "KxTTRET", "money": "MxTi", "honey": "KxTi", "month": "MxTT", "mother": "MxTx", "brother": "MRxTx", "other": "xTx", "another": "xTxTx", "nothing": "TxTIK",
	"brother's": "MRxTxT", "minute": "MITIT", "minutes": "MITITT", "friend": "FRETT", "friends": "FRETT", "head": "KET", "ready": "RETi", "already": "oTRETi", "dead": "TET", "bread": "MRET", "breath": "MRET", "heavy": "KEFi", "weather": "wETx", "instead": "ITTET",
	"heard": "KxT", "heart": "KaT", "learn": "TxT", "early": "xTi", "earth": "xT", "earn": "xT", "earned": "xT", "year": "jix", "years": "jixT", "wear": "wEx", "bear": "MEx", "door": "TO", "four": "FO", "pour": "MO", "course": "KOT", "court": "KOT", "hour": "awx", "hours": "awxT",
	"through": "TRu", "though": "TOw", "enough": "ITxF", "rough": "RxF", "tough": "TxF", "laugh": "TAF", "cough": "KoF", "touch": "TxS", "trouble": "TRxMxT", "double": "TxMxT", "young": "jxK", "country": "KxTTRi", "cousin": "KxTIT", "group": "KRuM", "soup": "TuM",
	"receipt": "RITiT", "receipts": "RITiTT", "sign": "TajT", "island": "ajTxTT", "talk": "ToK", "walk": "woK", "half": "KAF", "listen": "TITxT", "answer": "ATTx", "world": "wxTT", "work": "wxK", "works": "wxKT", "word": "wxT", "words": "wxTT", "worth": "wxT",
	"water": "woTx", "want": "woTT", "watch": "woS", "wants": "woTT", "won": "wxT", "won't": "wOwTT", "only": "OwTTi", "both": "MOwT", "most": "MOwTT", "post": "MOwTT", "ghost": "KOwTT", "over": "OwFx", "even": "iFxT", "ever": "EFx", "every": "EFRi", "never": "TEFx",
	"very": "FERi", "any": "ETi", "many": "METi", "anybody": "ETiMoTi", "everybody": "EFRiMoTi", "everyone": "EFRiwxT", "body": "MoTi", "move": "MuF", "moves": "MuFT", "prove": "MRuF", "shoes": "SuT", "shoe": "Su", "lose": "TuT", "school": "TKuT", "scooter": "TKuTx", "sure": "SO",
	"sugar": "SuKx", "beautiful": "MjuTIFxT", "business": "MITTIT", "busy": "MITi", "women": "wIMIT", "child": "SajTT", "wild": "wajTT", "kind": "KajTT", "find": "FajTT", "mind": "MajTT", "behind": "MIKajTT", "high": "Kaj", "hi": "Kaj", "bye": "Maj", "die": "Taj", "lie": "Taj", "tie": "Taj",
	"try": "TRaj", "pier": "Mix", "photo": "FOwTOw", "video": "FITiOw", "radio": "RejTiOw", "piano": "MiATOw", "idea": "ajTix", "area": "Exix", "science": "TajxTT", "quiet": "Kwajx", "giant": "Sajx", "museum": "MjuTixM", "being": "MiIK", "doing": "TuIK", "going": "KOwIK", "seeing": "TiIK",
	"bro": "MROw", "pro": "MROw", "tú": "Tu", "café": "KAFej", "hmm": "KM", "mm": "M", "mmm": "M", "uh": "x", "um": "xM", "huh": "Kx", "shh": "S", "psst": "MT", "pfft": "MF", "th": "T", "st": "T", "nd": "T", "rd": "T", "kph": "K", "dj": "TiSej", "vietnam": "FiETAM", "hanoi": "KATOj"}
## Said in passing. Nobody means them.
const LIGHT := ["the", "a", "an", "to", "of", "and", "in", "on", "at", "for", "is", "it", "it's", "be", "as", "or", "but", "if", "that", "with", "from", "by", "your", "my", "his", "her", "their", "our", "you", "i", "he", "she", "we", "they", "are", "was", "were", "has", "have", "had", "can", "will",
	"thì", "là", "mà", "của", "và", "cho", "với", "ở", "để", "cái", "một", "được", "đi", "nhé", "nha", "ạ", "à", "rồi"]
