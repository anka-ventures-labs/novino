#!/usr/bin/env python3
"""No sign of the town shows the name or the plate of a real firm (OR-23, docs/PARODY_SIGNS.md). Without Godot.

    python3 tests/check_brands.py                    the sources of everything that is drawn, and how the finished app is packed
    python3 tests/check_brands.py --packed FOLDER    a finished copy of the game: tools/web.sh asks this before it exports

The real names are those of game/data/novino/names.json. Ids, names of folders and notes on sources keep them: nobody sees those in the game.
"""
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / "tools"), str(ROOT / "tests")]
import brands
from check_texts import find_real_names, fold, real_name_patterns

DATA = ROOT / "game/data"
REAL = real_name_patterns()
## Texts under these keys are never drawn.
UNSEEN = {"about", "source", "from", "names", "id", "font", "make"}
## Scripts that hold real names without showing them: loc.gd renames what the map calls things, driving.gd hands the names of vehicles to it, and words.gd knows how they are spoken.
LOOKED_UP = {"game/place/loc.gd", "game/place/driving.gd", "game/place/people/words.gd"}


def read(name):
    return json.loads((DATA / name).read_text(encoding="utf-8"))


def texts(x, skip=UNSEEN, at=""):
    """(where, text) of each text that is not a note."""
    if isinstance(x, dict):
        for key, value in x.items():
            if key not in skip: yield from texts(value, skip, f"{at}.{key}")
    elif isinstance(x, list):
        for i, value in enumerate(x): yield from texts(value, skip, f"{at}.{i}")
    elif isinstance(x, str): yield at, x


def under(x, keys, on=False, at=""):
    """(where, text) of each text under one of these keys."""
    if isinstance(x, dict):
        for key, value in x.items(): yield from under(value, keys, on or key in keys, f"{at}.{key}")
    elif isinstance(x, list):
        for i, value in enumerate(x): yield from under(value, keys, on, f"{at}.{i}")
    elif on and isinstance(x, str): yield at, x


def real(rows, where):
    return [f"{where}{at} shows {hits[0]!r}: {text!r}" for at, text in rows if (hits := find_real_names(text, REAL))]


def sources():
    """What our own layer draws."""
    bad = real(texts(read("novino/brands.json")), "brands.json") + real(texts(read("novino/story_places.json"), UNSEEN | {"name"}), "story_places.json")
    shops = read("finish.json")
    # The boards of the gates come out of the town's build with their old names. covered() sees that each has a new one.
    shops["over"]["grounds"].pop("named")
    for name, book in (("finish.json", shops), ("shopfronts.json", read("shopfronts.json"))): bad += real(under(book, {"lines", "say"} if name == "finish.json" else {"say", "menus"}), name)
    for name in read("novino/emblems.json"): bad += real([("", name)], "emblems.json")
    for path in [*(ROOT / "game/place").rglob("*.gd"), *(ROOT / "game/ui").rglob("*.gd")]:
        where = str(path.relative_to(ROOT))
        if where in LOOKED_UP: continue
        for nth, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            code = re.sub(r'("(?:\\.|[^"\\])*")|#.*', lambda m: m[1] or "", line)
            # What has no capital letter is an id or a part of one.
            bad += real([("", text) for text in re.findall(r'"((?:\\.|[^"\\])*)"', code) if text != text.lower()], f"{where}:{nth}")
    return bad


def covered():
    """Each pinned landmark or gate that would draw a real name is replaced by a row of brands.json."""
    bad, book = [], read("novino/brands.json")
    rows = read("landmarks.json")
    rows = rows.get("rows", rows.get("landmarks", rows)) if isinstance(rows, dict) else rows
    for row in rows if isinstance(rows, list) else rows.values():
        if not isinstance(row, dict) or not any(text == "VIN" or find_real_names(text, REAL) for _, text in under(row, {"words", "text"})): continue
        new = book["instead"].get(row.get("id"), {})
        if not {"words", "letters", "parts"} & set(new): bad.append(f"brands.json has nothing instead of the letters of {row.get('id')}")
    return bad


def named():
    """Every made-up firm on a sign is one of names.json."""
    bad, table = [], read("novino/names.json")
    known = {fold(row[key]) for row in table["entries"].values() for key in ("en", "vi", "short")}
    signs = [(at, text) for name in ("brands.json", "story_places.json") for at, text in texts(read("novino/" + name))]
    for at, text in signs:
        for word in re.findall(r"\bvery\w+(?: \w+)?|\bgizmo\w+|\bbossrise\b|\bmegabay\b", fold(text)):
            if word in {"veryfast_name", "verybighomes_name", "verygood"} or word in {"veryfast", "verygoodschool", "verybus"}: continue
            if not any(word == one or word.split()[0] in one.split() for one in known) and word not in read("novino/emblems.json"): bad.append(f"{at}: {text!r} is not in names.json")
    return bad


def packed(folder):
    """A finished copy holds our plates and not the old ones, and no drawn text has a real name."""
    bad = []
    if (folder / brands.OLD_PLATES).exists(): bad.append(f"{brands.OLD_PLATES} is packed")
    if not (folder / brands.NEW_PLATES).is_file(): bad.append(f"{brands.NEW_PLATES} is missing")
    for name, keys in brands.DRAWN.items():
        if not (folder / name).is_file(): bad.append(f"{name} is missing")
        else: bad += real(under(json.loads((folder / name).read_text(encoding="utf-8")), keys), name)
    return bad


def packing():
    """Both builds clean their copy, and cleaning works on one that is made of links."""
    bad = []
    for name in ("tools/web.sh", "tools/mac_app.sh"):
        if not re.search(r"^\s*python3 \S*brands\.py\"? clean ", (ROOT / name).read_text(encoding="utf-8"), re.M): bad.append(f"{name} does not clean its copy of the game")
    with tempfile.TemporaryDirectory() as at:
        base, copy = Path(at) / "base", Path(at) / "copy"
        for folder in (base / "data/ground", base / "data/finish", copy / "data/novino"): folder.mkdir(parents=True)
        (base / "data/ground/signs.bin").write_bytes(b"old")
        # The gates are built with the town and are not in the repository. These are their texts.
        for name in ("finish", "grounds"): (base / f"data/finish/{name}.json").write_text('{"a": [{"lines": ["TRƯỜNG MẦM NON VINSCHOOL"], "say": "NHÀ ĐẤT OCEAN PARK", "look": "vinschool"}]}', encoding="utf-8")
        before = {path: path.read_bytes() for path in base.rglob("*") if path.is_file()}
        for name in ("ground", "finish"): (copy / "data" / name).symlink_to(base / "data" / name)
        for name in ("landmarks.json", "finish.json", "novino/names.json", "novino/signs.bin"): (copy / "data" / name).write_bytes((DATA / name).read_bytes())
        (copy / "project.godot").write_text("")
        subprocess.run([sys.executable, str(ROOT / "tools/brands.py"), "clean", str(copy)], check=True, stdout=subprocess.DEVNULL)
        bad += packed(copy)
        if '"look":"vinschool"' not in (copy / "data/finish/grounds.json").read_text(encoding="utf-8"): bad.append("cleaning changed the id of a look")
        if before != {path: path.read_bytes() for path in base.rglob("*") if path.is_file()}: bad.append("cleaning wrote to the base")
    return bad


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "--packed": bad = packed(Path(sys.argv[2]))
    elif len(sys.argv) > 1: sys.exit(__doc__)
    else: bad = sources() + covered() + named() + packing()
    for row in bad: print("FAIL", row)
    if bad: sys.exit(1)
    print("BRANDS OK")


if __name__ == "__main__": main()
