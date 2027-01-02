#!/usr/bin/env python3
"""The made-up names in place of the real ones (docs/NAMES.md, docs/PARODY_SIGNS.md).

    from brands import rename                    rename("Nhà để xe Hải Đăng") == "Nhà để xe Đèn Biển"
    python3 tools/brands.py clean FOLDER         takes the old drawn names out of a copy of the game that is about to be packed

The town's own files are pinned by their hashes (ocp1.lock.json) and keep the real names. Our own layer covers them while the game runs. `clean` is for the
disposable copies of tools/web.sh and tools/mac_app.sh. In the copy
  - data/ground/signs.bin goes, for the game takes data/novino/signs.bin
  - the texts that a landmark, a school gate or a shop would draw get their new names
data/novino/names.json stays: game/place/loc.gd renames streets and stops with it. What a program looks something up by, such as the folder of a model or the
id of a row, stays too: nobody ever sees it.
Where a folder of the copy is a link to the shared base, it becomes a folder of links in which only the changed file is a real one. Files are written anew and
then put in the place of the old ones, because the copy may share them with the base by hard links. The base is never written to.
"""
import json
import os
import re
import sys
import unicodedata
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
NAMES = HERE / "game/data/novino/names.json"
OLD_PLATES = "data/ground/signs.bin"
NEW_PLATES = "data/novino/signs.bin"
# The bus's old lit route sign; place/altered.gd shows data/routes/mbp1.bin in its place.
OLD_ROUTE = "data/routes/ocp1.bin"
## The keys of a file whose texts are drawn on something.
DRAWN = {"data/landmarks.json": {"words", "text"}, "data/finish/grounds.json": {"lines"}, "data/finish/finish.json": {"lines", "say"}, "data/finish.json": {"lines", "say"}}


def table():
    book = json.loads(NAMES.read_text(encoding="utf-8"))
    rows = {}
    for real, row in book["entries"].items(): rows[real] = row["vi"]
    for row in book["stops_by_id"].values(): rows[row["real_vi"]] = row["vi"]
    for row in book["street_rule"]["zones"]:
        rows[row["real"]] = row["vi"]
        rows[row["ascii"]] = row["vi"]
    return {unicodedata.normalize("NFC", k): v for k, v in rows.items()}


# Too short to be replaced wherever they stand: see TOWER.
SHORT = {"S1", "S2", "Evo", "VF 3", "VF 5", "VF 6", "VF 7", "VF 8", "VF 9"}
_rows = None
TOWER = [(re.compile(r"\bS([12])(?=(\.\d\d)?\b)"), r"B\1"), (re.compile(r"\b(tòa|Tòa) P(?=[1-4]\b)"), r"\1 G"), (re.compile(r"\bR1(?=\.\d\d\b)"), "C1")]


def rows():
    """[pattern, real, new], the longest first."""
    global _rows
    if _rows is None:
        _rows = []
        for real, new in sorted(table().items(), key=lambda r: -len(r[0])):
            if real not in SHORT: _rows.append((re.compile(r"(?<!\w)" + re.escape(real).replace(r"\ ", r"\s+") + r"(?!\w)", re.I), real, new))
    return _rows


def rename(text, towers=True):
    text = unicodedata.normalize("NFC", text)
    for pattern, real, new in rows(): text = pattern.sub(lambda m: new.upper() if m[0].isupper() and len(m[0]) > 3 else new, text)
    if towers:
        for pattern, new in TOWER: text = pattern.sub(new, text)
    # "Đại học VinUniversity" has the word before the name already.
    return re.sub(r"(?i)\b(Đại học|Trường|Tòa|Bệnh viện) \1\b", r"\1", text)


def drawn(data, keys, change):
    """The same data, with each text under one of these keys changed."""
    def walk(x, on):
        if isinstance(x, dict): return {k: walk(v, on or k in keys) for k, v in x.items()}
        if isinstance(x, list): return [walk(v, on) for v in x]
        return change(x) if on and isinstance(x, str) else x
    return walk(data, False)


def own(folder, name):
    """Makes every folder on the way to this file a real one. What lay in a linked one is linked singly."""
    at = folder
    for part in Path(name).parts[:-1]:
        at = at / part
        if at.is_symlink():
            there = at.resolve()
            at.unlink()
            at.mkdir()
            for one in there.iterdir(): (at / one.name).symlink_to(one)


def put(path, text):
    fresh = path.with_name(path.name + ".new")
    fresh.write_text(text, encoding="utf-8")
    os.replace(fresh, path)


def new_text(text):
    # "VIN" and "SCHOOL" are two rows of letters on the front of the school.
    return "VERYGOOD" if text == "VIN" else rename(text)


def clean(folder):
    global NAMES
    NAMES = folder / "data/novino/names.json"
    for name in [NEW_PLATES, *DRAWN]:
        if not (folder / name).is_file(): sys.exit(f"No {name} in {folder}")
    for name, keys in DRAWN.items():
        before = json.loads((folder / name).read_text(encoding="utf-8"))
        after = drawn(before, keys, new_text)
        if after == before: continue
        own(folder, name)
        put(folder / name, json.dumps(after, ensure_ascii=False, separators=(",", ":")))
        print(f"New names in {name}")
    for old in (OLD_PLATES, OLD_ROUTE):
        if not (folder / old).exists(): continue
        own(folder, old)
        (folder / old).unlink()
        print(f"Took out {old}")


def main():
    if len(sys.argv) != 3 or sys.argv[1] != "clean": sys.exit(__doc__)
    folder = Path(sys.argv[2]).resolve()
    if folder == HERE / "game" or not (folder / "project.godot").is_file(): sys.exit("clean works on a finished copy of the game, never on the repository.")
    clean(folder)


if __name__ == "__main__": main()
