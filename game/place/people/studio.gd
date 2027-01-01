extends RefCounted
## Who of the private studio cast plays whom, and where their packs lie. The packs are never in this repository: tools/people/studio makes them, and
## ATUM_HUMANS names the folder that holds `novino/people.json`. Without that folder nothing here does anything, and the public cast plays.
##
##   var studio := Studio.new(folder)
##   studio.who("linh")               "p078", or "" when nobody here plays Linh
##   studio.shape("p078")             the name under which stock.gd finds that head
##
## A head from here stands on our own skeleton, in our own clothes, with the moods, blinks and syllables of life.gd. Whoever is missing is played by the
## public cast, one by one.

const Stock := preload("stock.gd")
const FOLDER := "novino"
## By role. The named people have one performer each and always the same. Of the others every next one of a kind is somebody else.
const CASTING := {
	"player": ["lead"], "nam": ["p067"], "linh": ["p078"], "chu_tam": ["p024"], "my": ["p056"], "chi": ["p037"], "trang": ["p016"], "khanh": ["p028"], "duc": ["p095"],
	"tu": ["p051"], "long": ["p071"], "co_lan": ["p107"], "chu_hung": ["p100"],
	"bql_guard": ["p102", "p018", "p106"], "varsity_jock": ["p034", "p102", "p106"], "haiau_rider": ["p106", "p034", "p018"], "vinuni_bro": ["p034", "p102"], "villa_prefect": ["p034", "p106"],
	"student": ["p101", "p105", "p109", "p042"], "adult_resident": ["p103", "p082", "p110", "p054", "p062", "p086"],
	# By the hair of the crowd, see LIKE in strangers.gd: f1, f5 and f7 long, f2 and f3 tied, f4 and f6 short, m1 tied.
	"street_f1": ["p046"], "street_f2": ["p105"], "street_f3": ["p042"], "street_f4": ["p101"], "street_f5": ["p023"], "street_f6": ["p082"], "street_f7": ["p039"],
	"street_m1": ["p031"], "street_m2": ["p041"], "street_m3": ["p104"], "street_m4": ["p089"], "street_m5": ["p036"], "street_m6": ["p075"], "street_m7": ["p015"]}

var people := {}
var folder := ""


func _init(library: String) -> void:
	folder = library.path_join(FOLDER)
	if not library.is_absolute_path() or not FileAccess.file_exists(folder.path_join("people.json")): return
	var read = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("people.json")))
	if read is Dictionary: people = read


## Those of this role whose pack is here, in their order.
func players(role: String) -> Array: return CASTING.get(role, []).filter(func(id): return people.has(id))


func who(role: String, nth := 0) -> String:
	var all := players(role)
	return all[nth % all.size()] if all else ""


## The pack for the next one of a role who has the build and the clothes of `face`, or "" if nobody here fits. `heads` are the heads this role takes in turn.
func fitting(role: String, face: String, nth: int, heads: Array) -> String:
	var sex: String = Stock.facts(face).get("sex", "")
	# Girls and boys in turn: then every second of them is the next girl.
	var alike := heads.all(func(head): return Stock.facts(head).get("sex", "") == sex)
	@warning_ignore("integer_division")
	var turn := nth if alike else nth / heads.size()
	for from: String in [role, face]:
		var pack := shape(who(from, turn))
		if pack and Stock.has(pack) and Stock.facts(pack).sex == sex: return pack
	return ""


func shape(id: String) -> String: return folder.path_join(id).path_join(id) if id else ""
