#!/usr/bin/env python3
"""Every text that Neon wrote is shown somewhere, or stands in ALLOWED with the reason why not. Without Godot.

    python3 tests/check_texts.py            check_story.py runs it too, and so does CI
    python3 tests/check_texts.py --all      also prints what shows each text

A key of story/loc is shown if the living code names it, or if a FAMILY builds it out of data that exists. A pair of any other story file is shown if a
READER takes that place of the file. Families and readers name the piece of code that does it: without that piece they do not count. Code that nobody
calls does not count either.
"""
import json
from pathlib import Path
import re
import sys
import unicodedata

ROOT = Path(__file__).resolve().parents[1]
STORY = ROOT / "story"
DATA = ROOT / "game/data"

# Called by Godot or by the engine, never by name in our own code.
CALLED = {"_init", "_ready", "_enter_tree", "_exit_tree", "_process", "_physics_process", "_input", "_gui_input", "_unhandled_input", "_unhandled_key_input", "_draw", "_get_minimum_size",
    "_process_modification_with_delta", "_notification", "new_life", "hostile", "pulse"}


def read(name):
    return json.loads((STORY / f"{name}.json").read_text(encoding="utf-8"))


def data(name):
    return json.loads((DATA / f"{name}.json").read_text(encoding="utf-8"))


def living_code(steps):
    """Our own scripts without comments and without functions that nobody calls."""
    files = [ROOT / "game/main.gd", ROOT / "game/web.gd", *(ROOT / "game/place").rglob("*.gd"), *(ROOT / "game/ui").rglob("*.gd")]
    parts = []
    for path in sorted(files):
        lines = [line for line in path.read_text(encoding="utf-8").splitlines() if not line.lstrip().startswith("#")]
        body, name = [], ""
        for line in lines:
            head = re.match(r"(?:static )?func (\w+)", line)
            if head or (line and not line[0].isspace() and line[0] not in ")]}"):
                if body:
                    parts.append((name, "\n".join(body)))
                body, name = [], head[1] if head else ""
            body.append(line)
        parts.append((name, "\n".join(body)))
    # missions.gd calls "_" + the id of a step, and things.gd "_" + the kind of a thing.
    while True:
        whole = "\n".join(text for _, text in parts)
        words = {}
        for word in re.findall(r"\w+", whole):
            words[word] = words.get(word, 0) + 1
        heads = {}
        for name, _ in parts:
            heads[name] = heads.get(name, 0) + 1
        left = [(name, text) for name, text in parts if not name or name in CALLED or words[name] > heads[name]
                or name.lstrip("_") in steps or f'"{name.lstrip("_")}"' in whole]
        if len(left) == len(parts):
            return whole
        parts = left


def families(story):
    """(start of the key, piece of code that builds it, what it ends in)."""
    life, driving = data("novino/life"), data("driving")
    anchors_shown = {place for friend in story["regards"] for place in friend["date_spots"]}
    parcels = {parcel["to"] for parcel in story["activities"]["jobs"]["courier"]["parcels"]}
    renamed = {"pearl": "ngoc_trai", "techno": "technopark"}
    speakers = set(data("novino/cast")) | {"coach_minh", "dispatch", "customer", "guest"}
    engine_keys = {row for path in (ROOT / "game").rglob("*.gd") if "addons" not in path.parts for row in re.findall(r'"id": "(\w+)"', path.read_text(encoding="utf-8"))}
    touch_keys = set(re.findall(r'"id": "(\w+)"[^\n]*"touch":', (ROOT / "game/place/actions.gd").read_text(encoding="utf-8")))
    menu = (ROOT / "game/ui/menu.gd").read_text(encoding="utf-8")
    return [
        ("place.", '_ask("place." + place', {"haiau_cafe", "vincom_plaza", "saobien_shop"}),
        ("place.", 'friend.date_spots.map(func(place): return {"text": "place." + place})', anchors_shown),
        ("place.", '"place." + {"pearl": "ngoc_trai", "techno": "technopark"}.get(', {renamed.get(row["id"], row["id"]) for row in driving["destinations"]}),
        ("place.", 'loc._ui.en.has("place." + id)', set(data("novino/anchors"))),
        ("place.", '"place." + route.place', parcels),
        ("district.", '"district." + ', set(data("novino/zones"))),
        ("stop.", '"stop." + ', {row["id"] for row in data("novino/bus_stops")["stops"]}),
        ("item.", '"item." + ', set(life["cafe_prices_vnd"]) | set(life["gift_prices_vnd"])),
        ("speaker.", '"speaker." + ', speakers),
        ("hud.style.", '"hud.style." + ', {"boxing", "muay_thai", "wing_chun"}),
        ("hud.heat.", '"hud.heat.%d" % ', {"0", "1", "2", "3"}),
        ("hud.busted.", '"hud.busted." + kind', {"bql", "school"}),
        ("race.count.", '"race.count.%d" % ', {"1", "2", "3"}),
        ("finale.", '"finale." + id', {"broadcast", "pier_clean", "deal"}),
        ("finale.", '"finale.%s.hint" % id', {"broadcast.hint", "pier_clean.hint", "deal.hint"}),
        ("fail.", '"fail.%s.title" % kind', {f"{kind}.{part}" for kind in ("race", "sneak", "chase", "escort") for part in ("title", "text")}),
        ("custom.outfit.", '"custom.outfit." + ', set(re.findall(r'"(uniform|sapphire|haiau|lagoon)"', menu))),
        ("settings.", '"settings." + ', set(re.findall(r'"(\w+)"', menu))),
        ("arena.", '"arena." + ', {"sapphire4", "vincom6", "lagoon16", "chutam"}),
        ("prop.", '"prop." + ', {"hands", "bat", "stick", "brick"}),
        ("key.", 'loc.t(row.get("word", "key." + row.id))', engine_keys),
        ("touch.", 'var key: String = "touch." + row.id', touch_keys),
        ("ui.touch.", "touch.arrange(", {"smaller", "larger", "reset", "done"}),
        ("group.", 'loc.t("group." + row.under)', {"move", "car", "world", "picture", "fight"}),
        ("world.", '"world." + id', {"time", "clear", "rain"}),
        ("help.", '_pair("help." + id', TIPS),
    ]


TIPS = {"strike", "counter", "dodge", "heavy", "prop", "styles"}

# Where a pair of a story file lies (dots between keys, * for any one, ** for the rest) and the code that takes it from there.
READERS = [
    ("barks.chu_tam_workshop.new_look.*", ['shout("chu_tam_workshop", "new_look", "chu_tam")']),
    ("barks.bql_security.talked_over_guard.*", ["bql_security.talked_over_guard[n]"]),
    ("barks.bql_security.talked_over_player.*", ["bql_security.talked_over_player[n]"]),
    ("activities.missions.m10.slides.*.*", ['says("m10/slides")', "pick(says.title)", "pick(says.line)"]),
    ("activities.classes.*.title", ['{"subject": words.classes[id].title}']),
    ("activities.classes.*.intro.*", ["converse(rows.intro"]),
    ("activities.classes.*.done.*", ["converse(rows.done"]),
    ("activities.classes.pe.cues.**", ["_practice(rows.cues)", "cues.slip if slip else cues.counter", "cues.good if success else cues.miss"]),
    ("activities.classes.*.questions.**", ['rows.get("questions", rows.get("tasks"))', "choices[answer].reply"]),
    ("activities.classes.*.tasks.**", ['rows.get("questions", rows.get("tasks"))', "choices[answer].reply"]),
    ("activities.jobs.*.title", ['{"job": words.jobs[id].title}']),
    ("activities.jobs.*.intro.*", ["converse(rows.intro"]),
    ("activities.jobs.*.done.*", ["converse(rows.done"]),
    ("activities.jobs.barista.orders.*", ["rows.orders.duplicate()"]),
    ("activities.jobs.barista.right.*", ["rows.right if right else rows.wrong"]),
    ("activities.jobs.barista.wrong.*", ["rows.right if right else rows.wrong"]),
    ("activities.jobs.courier.parcels.*.text", ["parcel.text"]),
    ("activities.jobs.courier.parcels.*.thanks", ["parcel.thanks"]),
    ("activities.jobs.courier.late.*", ["rows.late.pick_random()"]),
    ("activities.jobs.*.tasks.*.text", ["rows.tasks[i].text"]),
    ("activities.dates.*.ask.*", ["converse(rows.ask)"]),
    ("activities.dates.*.busy.*", ["rows.busy.pick_random()"]),
    ("activities.dates.*.gift.*.*", ["rows.gift.liked if liked else rows.gift.fine"]),
    ("activities.dates.*.spots.**", ["rows.spots[place]", "lines.back().choice"]),
    ("activities.dates.*.bye.*", ["rows.bye.pick_random()"]),
    ("artifacts.*.title", ["it.title"]),
    ("artifacts.*.stamp", ["it.stamp"]),
    ("artifacts.*.heading", ["it.heading"]),
    ("artifacts.*.about", ["it.about"]),
    ("artifacts.*.rows.**", ["it.rows"]),
    ("artifacts.*.text", ["it.text"]),
    ("artifacts.*.columns", ['it.has("columns")']),
    ("artifacts.*.sign", ["it.sign"]),
    ("artifacts.*.reaction", ["it.reaction"]),
    ("moves.*.name", ['{"text": row.name']),
    ("moves.*.line", ["move.line.merged(teacher)"]),
    ("moves.*.coach_tip", ["move.coach_tip.merged(teacher)"]),
    ("regards.*.role", ["friend.role"]),
    ("regards.*.stages.*.title", ["stage.title"]),
    ("regards.*.stages.*.line", ["stage.line"]),
    ("missions.acts.*.name", ["act.name"]),
    ("missions.acts.*.title", ["act.title"]),
    ("missions.acts.*.place", ['act.get("place")']),
    ("missions.acts.*.line", ["act.line"]),
    ("missions.acts.*.boss.what", ["boss.what.en"]),
    ("missions.acts.*.boss.ends.*.head", ['ending.get("head"']),
    ("missions.acts.*.boss.ends.*.text", ['ending.get("text"']),
    ("missions.missions.*.title", ["mission.title"]),
    ("missions.missions.*.why", ["stop.why"]),
    ("missions.missions.*.steps.*.text", ["_step.text"]),
    ("missions.missions.*.stinger", ["stop_by_id(event.id).stinger"]),
    ("dialogues_acts2_to_4.scenes.epilogue_photo_variants.*", ['_photo() if token.get_slice(":", 0) == "epilogue_photo_variants"']),
    ("barks.bql_security.star_1_spot.*", ['_bark("star_1_spot")']),
    ("barks.bql_security.star_2_buggy_chase.*", ['_bark("star_2_buggy_chase")']),
    ("barks.bql_security.star_3_chu_hung_megaphone.*", ['_bark("star_3_chu_hung_megaphone"']),
    ("barks.bql_security.cooldown_lost.*", ['_bark("cooldown_lost")']),
    ("barks.bql_security.busted_office.*", ["bql_security.busted_office[BUSTED.find(kind)]"]),
    ("barks.combat_barks.rival_taunt.[012]", ['.get(role, "rival_taunt"), role, 3)']),
    ("barks.combat_barks.rival_taunt.3", ["combat_barks.rival_taunt[3]"]),
    ("barks.combat_barks.rival_knockout.*", ['say("combat_barks", "rival_knockout"']),
    ("barks.combat_barks.student_react.*", ['"student": "student_react"']),
    ("barks.combat_barks.adult_resident_react.*", ['"adult_resident": "adult_resident_react"']),
    ("barks.combat_barks.vehicle_jack_owner.[012]", ["vehicle_jack_owner[mine]"]),
    ("barks.combat_barks.vehicle_jack_owner.3", ["vehicle_jack_owner[3]"]),
    ("barks.combat_barks.vehicle_smash_bystander.*", ['vehicle_smash_bystander[0 if model == "vinfast_vf9" else 1]']),
    ("barks.chu_tam_sparring.*.*", ['say("chu_tam_sparring"']),
    ("barks.romance_jealousy.caught_two.*", ["romance_jealousy.caught_two"]),
]

SAME_KEYS = "The key guide says the same with key.*, next to the key that does it."
FIRST_DRAFT = "An early opening of this lesson or job. story/activities.json has the later ones, two lines each, and those are played."
# Text that has no place, and why. Nothing else may go unseen.
ALLOWED = {
    **{f"ui.help.{id}": SAME_KEYS for id in ("title", "move", "run", "leave_car", "artifacts", "practice", "language", "menu", "skip", "view", "horn_or_lights", "handbrake")},
    "ui.hud.prompt.open_trunk": "The trunk of the van does not open for a hand, it is forced: hud.prompt.hit_trunk says that.",
    "ui.hud.prompt.style": "It names E, but Q changes the style (help.styles says so) and E picks things up.",
    "ui.car.no_street": "car.no_street_to and car.from_nearest_street say which place it is about.",
    "dialogues_acts2_to_4.scenes.classes_and_jobs_intro.*": FIRST_DRAFT,
    "cutscenes.cutscenes.*.title": "The name of a scene for whoever makes it. The picture tells the player.",
    "cutscenes.cutscenes.*.story_goal": "What a scene is for, written for its makers.",
}


def pairs(value, path):
    if isinstance(value, dict):
        if "en" in value and "vi" in value:
            yield path
        for key, one in value.items():
            if isinstance(one, (dict, list)):
                yield from pairs(one, f"{path}.{key}")
    elif isinstance(value, list):
        for i, one in enumerate(value):
            yield from pairs(one, f"{path}.{i}")


def pattern(text):
    out = re.escape(text).replace(r"\*\*", ".+").replace(r"\*", r"[^.]+")
    return re.compile(re.sub(r"\\\[(\d+)\\\]", r"[\1]", out) + r"\Z")


def fold(text):
    """Lowercase and strip Vietnamese tone/vowel marks for accent-insensitive checks."""
    text = text.replace("đ", "d").replace("Đ", "D")
    return "".join(ch for ch in unicodedata.normalize("NFD", text) if unicodedata.category(ch) != "Mn").lower()


# Ordinary accented phrases whose unaccented form collides with a real estate/street name.
ORDINARY_PHRASES = (
    re.compile(r"\btrắng\s+ngọc\s+trai\b", re.I),  # Pearl White paint colour
    re.compile(r"\bbiện\s+hộ\b", re.I),             # "plead / defend" (unaccented collides with Biển Hồ)
)


# Case-sensitive checks for short tokens that collide with ordinary Vietnamese words when lowercased (e.g. "kia" = "over there").
EXACT_CASE_REAL_NAMES = (
    re.compile(r"(?<![A-Za-z0-9_])KIA(?![A-Za-z0-9_])"),
)


def real_name_patterns():
    """Compile word-boundary regexes from game/data/novino/names.json for every forbidden real name."""
    table = data("novino/names")
    terms = set()
    for key in table.get("entries", {}):
        # Skip multi-word ALL-CAPS shop/building sign strings that are already covered by their brand/zone root.
        if "\n" in key:
            continue
        folded = fold(key).strip()
        # Never match plain "kia" case-insensitively (ordinary Vietnamese word "kia kìa" / "bên kia");
        # "kia morning" is matched case-insensitively and all-caps "KIA" is matched via EXACT_CASE_REAL_NAMES.
        if not folded or '"' in folded or folded == "kia":
            continue
        terms.add(folded)
    for zone in table.get("street_rule", {}).get("zones", []):
        terms.add(fold(zone["real"]))
        terms.add(fold(zone["ascii"]))
    for row in table.get("vehicles_by_id", {}).values():
        terms.add(fold(row["real"]))
    # Also catch plurals of vehicle nicknames (e.g. "Theons") and numbered Sapphire tower codes (S1.02, S2.15).
    patterns = [re.compile(r"(?<![a-z0-9_])s[12](?:\.\d+)?(?![a-z0-9_])")]
    patterns.append(re.compile(r"(?<![a-z0-9_])theons(?![a-z0-9_])"))
    for term in sorted(terms, key=len, reverse=True):
        if re.fullmatch(r"s[12](?:\.\d+)?", term):
            continue
        escaped = r"\s+".join(re.escape(part) for part in term.split())
        patterns.append(re.compile(rf"(?<![a-z0-9_]){escaped}(?![a-z0-9_])"))
    return patterns


def find_real_names(text, patterns):
    """Return any real brand/place/vehicle name found in a player-facing string, with or without accents."""
    cleaned = text
    for ordinary in ORDINARY_PHRASES:
        cleaned = ordinary.sub(" ", cleaned)
    hits = []
    for pat in EXACT_CASE_REAL_NAMES:
        match = pat.search(cleaned)
        if match:
            hits.append(match.group(0))
    folded = fold(cleaned)
    for pat in patterns:
        match = pat.search(folded)
        if match:
            hits.append(match.group(0))
    return hits


def check_real_names(story, ui_en, ui_vi, shown):
    """Fail if any player-visible text in EN or VI contains a forbidden real name (accented or unaccented)."""
    patterns = real_name_patterns()
    bad = []

    def inspect(where, text):
        hits = find_real_names(text, patterns)
        if hits:
            bad.append(f"real name {hits[0]!r} in {where}: {text!r}")

    for lang, table in (("en", ui_en), ("vi", ui_vi)):
        for key, text in table.items():
            if f"ui.{key}" in shown:
                inspect(f"ui_{lang}.{key}", text)

    def walk(value, path):
        if isinstance(value, dict):
            if "en" in value and "vi" in value:
                if path in shown:
                    for lang in ("en", "vi"):
                        one = value[lang]
                        if isinstance(one, str):
                            inspect(f"{path}.{lang}", one)
                        elif isinstance(one, list):
                            for i, item in enumerate(one):
                                if isinstance(item, str):
                                    inspect(f"{path}.{lang}[{i}]", item)
            else:
                if path.endswith(".boss") and isinstance(value.get("name"), str):
                    inspect(f"{path}.name", value["name"])
                for key, one in value.items():
                    if isinstance(one, (dict, list)):
                        walk(one, f"{path}.{key}")
        elif isinstance(value, list):
            for i, one in enumerate(value):
                walk(one, f"{path}.{i}")

    for name, doc in story.items():
        walk(doc, name)
    return bad


def check(show=False):
    names = ["activities", "artifacts", "barks", "cutscenes", "dialogues_act1", "dialogues_acts2_to_4", "missions", "moves", "regards"]
    story = {name: read(name) for name in names}
    ui = read("loc/ui_en")
    ui_vi = read("loc/ui_vi")
    steps = {step["id"] for mission in story["missions"]["missions"] for step in mission["steps"]}
    code = living_code(steps)
    shown, wrong = {}, []

    # UI keys: named in the code or in our data, or built.
    named = code + "\n".join(path.read_text(encoding="utf-8") for path in (DATA / "novino").rglob("*.json"))
    for key in ui:
        if f'"{key}"' in named:
            shown[f"ui.{key}"] = "named"
    for start, piece, ends in families(story):
        if piece not in code:
            wrong.append(f"no code builds {start}* with {piece}")
            continue
        for end in ends:
            if start + end in ui:
                shown.setdefault(f"ui.{start}{end}", piece)

    # Dialogue: by a cutscene line for line, or whole by its id.
    said = {row[1] for scene in story["cutscenes"]["cutscenes"] for shot in scene["shots"] for row in shot.get("says", [])}
    talks = dict(re.findall(r'"([\w.]+)": "(\w+)"', code[code.index("const SCENES := {"):].split("}")[0]))
    asked = {word.split(" ", 1)[1] for mission in story["missions"]["missions"] for step in mission["steps"] for word in step["done"] if word.startswith("talk ")}
    asked |= set(re.findall(r'"scene (\w+)"', code)) | set(re.findall(r'unlock := "(\w+)"', code))
    whole = {talks.get(id_, id_) for id_ in asked}

    # What a mission says: says("m1/snitch/run"), or says("m1/drill") for all of it.
    spoken = [path.replace("/", ".") for path in re.findall(r'says\("([\w/]+)"\)', code)]

    readers = [(pattern(place), pieces) for place, pieces in READERS]
    for place, pieces in READERS:
        for piece in pieces:
            if piece not in code:
                wrong.append(f"no code reads {place} with {piece}")
    everything = [f"ui.{key}" for key in ui]
    for name in names:
        for path in pairs(story[name], name):
            everything.append(path)
            parts = path.split(".")
            if name.startswith("dialogues") and (f"{parts[2]}:{parts[3]}" in said or parts[2] in whole):
                shown[path] = "scene"
            elif path.startswith("activities.missions.") and any(path[len("activities.missions."):].startswith(one + ".") for one in spoken):
                shown[path] = "says"
            else:
                for match, pieces in readers:
                    if match.match(path) and all(piece in code for piece in pieces):
                        shown[path] = pieces[0]
                        break
    allowed = {place: pattern(place) for place in ALLOWED}
    used = set()
    for path in everything:
        excuse = [place for place, match in allowed.items() if match.match(path)]
        if path in shown:
            if excuse:
                wrong.append(f"{path} is shown and needs no excuse any more")
        elif excuse:
            used.update(excuse)
        else:
            wrong.append(f"never shown: {path}")
        if show:
            print(f"{path:90} {shown.get(path, '-- ' + ALLOWED[excuse[0]] if excuse else '-- NEVER')}")
    wrong += [f"nothing left that {place} excuses" for place in allowed if place not in used]
    wrong += check_real_names(story, ui, ui_vi, shown)
    if wrong:
        raise ValueError("\n  ".join(["texts:", *wrong]))
    return len(everything), len(everything) - len(shown)


if __name__ == "__main__":
    try:
        total, without = check("--all" in sys.argv)
    except (KeyError, ValueError, OSError) as exc:
        sys.exit(f"Unseen {exc}")
    print(f"OK: {total} texts, {total - without} are shown, {without} are excused with a reason")
