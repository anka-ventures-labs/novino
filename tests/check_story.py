#!/usr/bin/env python3
"""Check the authored EN/VI contract and, optionally, the exact runtime copy."""
import argparse
import json
from pathlib import Path
import re
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import stage_story

VARIABLES = set("player amount fine item job subject vehicle who".split())
PEOPLE = set("linh my chi trang".split())
SPEAKERS = PEOPLE | set("player chu_hung chu_tam co_lan duc khanh nam long tu".split())
SCENES = {
    "open_eighteen": "open_eighteen", "epilogue": "epilogue_bus_east",
    "act1_start": "act1_start_linh", "act1_end": "m4_duc_defeated",
    "act2_start": "act2_start_tu", "act2_end": "act2_end_tu_ally",
    "act3_start": "act3_start_long", "act3_end": "m12_long_surrender",
    "act4_start": "act4_start_council", "act4_end": "m16_khanh_pier",
}
TALKS = {"my.hire": "m2_my_cafe_hire", "chi.bat": "m6_chi_bat", "trang.card": "m9_trang_card"}
FINALE = {"broadcast_receipts": "finale.broadcast", "clean_pier_fight": "finale.pier_clean",
          "cut_deal": "finale.deal"}
BRANCHES = {14: {"hung_tea", "tu_decoy"}, 16: set(FINALE.values())}
MOVES = {
    "boxing_12hook": ("hook", "LLL", "intro"), "boxing_slip": ("parry", "C", "intro"),
    "muay_clinch_knee": ("knee", "FR", "after_m2"), "muay_low_sweep": ("sweep_low", "HH", "after_m2"),
    "muay_elbow": ("elbow", "LH", "after_m2"), "wingchun_pak_chop": ("wc_pak_chop", "C_perfect", "after_m3"),
    "wingchun_short_elbows": ("wc_short_elbows", "LLH", "after_m3"),
    "wingchun_stop_kick": ("wc_stop_kick", "H_sprint", "after_m3"),
    "wingchun_chain_punches": ("wc_chain_punches", "LLLH", "after_m4"),
    "wingchun_one_inch": ("wc_one_inch", "E_full", "after_m4"),
}
ID = r"[a-z][a-z0-9_]*"
FACT = r"fact [a-z][a-z0-9_]*(?:\.[a-z0-9_]+)*"


def require(test, message):
    if not test:
        raise ValueError(message)


def unique(pairs):
    obj = {}
    for key, value in pairs:
        require(key not in obj, f"duplicate JSON key {key!r}")
        obj[key] = value
    return obj


def rows(value, at):
    require(isinstance(value, list) and value, f"{at}: expected nonempty list")
    return value


def indexed(value, at):
    found = {}
    for row in rows(value, at):
        key = row["id"]
        require(re.fullmatch(ID, key) and key not in found, f"{at}: invalid or duplicate id {key!r}")
        found[key] = row
    return found


def tokens(text, at):
    require(isinstance(text, str) and text.strip(), f"{at}: expected nonempty string")
    names = re.findall(r"\{([^{}]*)\}", text)
    require(text.count("{") == text.count("}") == len(names) and set(names) <= VARIABLES,
            f"{at}: malformed or unknown placeholder {names}")
    return sorted(names)


def pair(obj, at, *, array=False):
    require(isinstance(obj, dict) and "en" in obj and "vi" in obj, f"{at}: expected en and vi")
    en, vi = obj["en"], obj["vi"]
    if array:
        require(len(rows(en, at)) == len(rows(vi, at)), f"{at}: unequal EN/VI lists")
        for i, (left, right) in enumerate(zip(en, vi)):
            pair({"en": left, "vi": right}, f"{at}[{i}]")
    else:
        require(tokens(en, at) == tokens(vi, at), f"{at}: placeholder mismatch")


def fields(row, names, at):
    for key in names.split():
        pair(row[key], f"{at}.{key}")


def check_dialogues(documents):
    scenes = {}
    special = {"classes_and_jobs_intro": {"pe_class", "civic_class", "courier_job"},
               "epilogue_photo_variants": PEOPLE | {"solo", "multi_jealous"}}
    for doc in documents:
        require(isinstance(doc["scenes"], dict) and doc["scenes"], "expected scenes object")
        for key, lines in doc["scenes"].items():
            require(re.fullmatch(ID, key) and key not in scenes, f"bad or duplicate scene {key}")
            scenes[key] = lines
            if key in special:
                require(isinstance(lines, dict) and set(lines) == special[key], f"{key}: wrong variants")
                for variant, text in lines.items():
                    pair(text, f"{key}.{variant}")
            else:
                for i, line in enumerate(rows(lines, key)):
                    require(line["who"] in SPEAKERS, f"{key}[{i}]: unknown speaker")
                    pair(line, f"{key}[{i}]")
    needed = set(SCENES.values()) | set(TALKS.values()) | set(special)
    needed |= {"m16_" + fact.replace(".", "_") for fact in FINALE.values()}
    needed |= {"m1_chu_tam_meet", "m4_duc_showdown", "chu_tam_wingchun_unlock"}
    require(needed <= scenes.keys(), f"missing scenes: {sorted(needed - scenes.keys())}")


def check_artifacts(artifacts):
    for key, item in artifacts.items():
        fields(item, "title heading stamp about reaction", key)
        require(type(item["act"]) is int and 0 <= item["act"] <= 4 and re.fullmatch(ID, item["visual"]),
                f"{key}: bad act or visual")
        if "sign" in item:
            pair(item["sign"], key + ".sign")
        for event in rows(item["gives"], key):
            require(re.fullmatch(FACT, event), f"{key}: invalid effect {event}")
        if item["kind"] == "ledger":
            pair(item["columns"], key + ".columns", array=True)
            for row in rows(item["rows"], key):
                pair(row["cells"], key + ".cells", array=True)
                require(len(row["cells"]["en"]) == len(item["columns"]["en"]), f"{key}: ledger width")
        elif item["kind"] in {"memo", "chat_print"}:
            for row in rows(item["rows"], key):
                fields(row, "label value", key)
        else:
            require(item["kind"] in {"photo_print", "flyer", "notebook", "pass", "keepsake"},
                    f"{key}: unknown kind")
            pair(item["text"], key + ".text")


def check_moves(moves):
    require(moves.keys() == MOVES.keys(), "unexpected or missing learned move")
    for key, move in moves.items():
        fields(move, "name line coach_tip", key)
        require((move["move"], move["keys"], move["unlock"]) == MOVES[key]
                and move["teacher"] == "chu_tam" and type(move["cost_vnd"]) is int and move["cost_vnd"] >= 0,
                f"{key}: invalid training binding")


def check_regards(regards, rewards):
    require(regards.keys() == PEOPLE, "missing or unexpected regard")
    for key, arc in regards.items():
        pair(arc["role"], key + ".role")
        require(arc["unlock"] == f"fact romance.{key}.open" and arc["unlock"] in rewards,
                f"{key}: invalid regard unlock")
        for what in ("date_spots", "favorite_gifts"):
            values = rows(arc[what], key)
            require(len(set(values)) == len(values) and all(re.fullmatch(ID, v) for v in values),
                    f"{key}: invalid {what}")
        previous = 0
        for slot in rows(arc["schedule"], key):
            require(previous <= slot["from"] < slot["to"] <= 24 and re.fullmatch(ID, slot["place"]),
                    f"{key}: invalid schedule")
            previous = slot["to"]
        require([s["level"] for s in rows(arc["stages"], key)] == [1, 2, 3, 4], f"{key}: invalid levels")
        for level in arc["stages"]:
            fields(level, "title line", key)


def check_barks(barks):
    required = {
        "bql_security": {"star_1_spot", "star_2_buggy_chase", "star_3_chu_hung_megaphone",
                         "cooldown_lost", "busted_office"},
        "combat_barks": {"vehicle_jack_owner", "vehicle_smash_bystander", "adult_resident_react",
                         "rival_knockout", "rival_taunt", "student_react"},
        "chu_tam_sparring": {"boxing", "muay_thai", "wing_chun"},
        "romance_jealousy": {"caught_two"},
    }
    require(isinstance(barks, dict) and required.keys() <= barks.keys(), "missing bark category")
    for category, groups in barks.items():
        require(isinstance(groups, dict) and groups and required.get(category, set()) <= groups.keys(),
                f"{category}: missing bark group")
        for event, lines in groups.items():
            for line in rows(lines, event):
                pair(line, f"{category}.{event}")
                if "speaker" in line:
                    require(line["speaker"] in SPEAKERS, f"{event}: invalid speaker")
    caught = barks["romance_jealousy"]["caught_two"]
    require({line["speaker"] for line in caught} == PEOPLE, "missing jealousy speaker")


def condition(event, step, artifacts, moves):
    words = event.split()
    if len(words) == 2 and words[0] in {"artifact", "move", "talk"}:
        return words[1] in {"artifact": artifacts, "move": moves, "talk": TALKS}[words[0]]
    if re.fullmatch(fr"near {ID} [1-9][0-9]*", event):
        return "mark" not in step or step["mark"] == {"place": words[1]}
    return re.fullmatch(FACT, event) or re.fullmatch(
        r"heat [0-3]|count [a-z][a-z0-9_.]* [1-9][0-9]*|(?:class|job)\.[a-z_]+\.[1-9]\d*|"
        r"(?:race|fight)\.m\d+(?:_[a-z_]+)?\.won|boss\.(?:duc|tu|long)\.beaten", event)


def check_missions(doc, artifacts, moves):
    missions = indexed(doc["missions"], "missions")
    ids = list(missions)
    acts = rows(doc["acts"], "acts")
    require(len(ids) == 17 and ids[0] == "m0_eighteen" and len(acts) == 4, "expected prologue + four acts")
    for n, act in enumerate(acts, 1):
        fields(act, "name title place line", f"act {n}")
        require(type(act["id"]) is int and act["id"] == n and act["boss"]["mission"] == ids[n * 4],
                f"act {n}: wrong act or boss mission")
        pair(act["boss"]["what"], f"act {n}.boss")
        for edge in ("start", "end"):
            require(act["cutscene_" + edge] == f"act{n}_{edge}", f"act {n}: wrong {edge} scene")
    ends = indexed(acts[-1]["boss"]["ends"], "finale")
    require(ends.keys() == FINALE.keys(), "missing ending")
    for key, ending in ends.items():
        fields(ending, "head text", key)
        require(ending["when"] == ["fact " + FINALE[key]], f"{key}: incorrect ending condition")
    rewards = set()
    for n, (key, mission) in enumerate(missions.items()):
        act = (n + 3) // 4
        require(key.startswith(f"m{n}_") and type(mission["act"]) is int and mission["act"] == act,
                f"{key}: wrong mission order or act")
        fields(mission, "title why stinger", key)
        start = "open_eighteen" if n == 0 else f"act{act}_start" if n % 4 == 1 else None
        end = f"act{act}_end" if n and n % 4 == 0 else None
        require(mission.get("cutscene_on_start") == start and mission.get("cutscene_on_end") == end
                and mission.get("epilogue") == ("epilogue" if n == 16 else None), f"{key}: scene binding")
        steps = indexed(mission["steps"], key)
        branches = 0
        for sid, step in steps.items():
            at = f"{key}/{sid}"
            pair(step["text"], at)
            if "mark" in step:
                mark = step["mark"]
                require(isinstance(mark, dict) and (set(mark) == {"who"} and mark["who"] in SPEAKERS
                        or set(mark) == {"place"} and re.fullmatch(ID, mark["place"])), f"{at}: bad mark")
            done = rows(step["done"], at)
            require(len(set(done)) == len(done), f"{at}: duplicate condition")
            for event in done:
                if event.startswith("any "):
                    options = event.split()[1:]
                    require(n in BRANCHES and len(done) == 1 and sid == list(steps)[-1]
                            and len(options) == len(BRANCHES[n])
                            and set(options) == {"fact." + f for f in BRANCHES[n]}, f"{at}: invalid any branches")
                    branches += 1
                else:
                    require(condition(event, step, artifacts, moves), f"{at}: invalid condition {event}")
        require(branches == int(n in BRANCHES), f"{key}: missing or unexpected any branch")
        reward = mission["rewards"]
        require(type(reward["vnd"]) is int and reward["vnd"] >= 0, f"{key}: bad VND")
        unlock = rows(reward["unlock"], key)
        require([s for s in unlock if s.startswith("begin ")] == ["begin " + i for i in ids[n+1:n+2]],
                f"{key}: progression must begin only the next mission")
        for effect in unlock:
            require(re.fullmatch(FACT, effect) or effect.startswith("begin ") or
                    effect.startswith("artifact ") and effect[9:] in artifacts, f"{key}: bad reward {effect}")
        rewards.update(unlock)
    return rewards


def main(staged):
    if staged:
        stage_story.stage(check=True)
    root = stage_story.STAGED if staged else stage_story.SOURCE

    def read(name):
        try:
            return json.loads((root / (name + ".json")).read_text(encoding="utf-8"), object_pairs_hook=unique)
        except ValueError as exc:
            raise ValueError(f"{name}: {exc}") from exc

    doc = read("missions")
    dialogues = [read("dialogues_act1"), read("dialogues_acts2_to_4")]
    for obj in [doc, *dialogues]:
        require(isinstance(obj, dict) and type(obj["version"]) is int and obj["version"] == 1, "expected version 1 object")
    en, vi = read("loc/ui_en"), read("loc/ui_vi")
    require(isinstance(en, dict) and isinstance(vi, dict) and en.keys() == vi.keys(), "UI key mismatch")
    require(en["custom.name_default"] == vi["custom.name_default"] == doc["default_player_name"] == "Phong",
            "default name must be Phong")
    for key in en:
        pair({"en": en[key], "vi": vi[key]}, f"UI.{key}")
    check_dialogues(dialogues)
    artifacts = indexed(read("artifacts"), "artifacts")
    moves = indexed(read("moves"), "moves")
    check_artifacts(artifacts)
    check_moves(moves)
    check_barks(read("barks"))
    rewards = check_missions(doc, artifacts, moves)
    check_regards(indexed(read("regards"), "regards"), rewards)
    print(f"OK: {len(en)} EN/VI UI keys, 17 missions, 4 acts, {len(artifacts)} artifacts, "
          f"{len(moves)} moves, 4 regards, dialogues and barks")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--staged", action="store_true")
    try:
        main(parser.parse_args().staged)
    except (KeyError, TypeError, AttributeError, ValueError, OSError) as exc:
        sys.exit(f"Invalid story: {exc}")
