#!/usr/bin/env python3
"""The made-up names in place of the real ones (docs/NAMES.md, docs/PARODY_SIGNS.md).

    from brands import rename                    rename("Nhà để xe Hải Đăng") == "Nhà để xe Đèn Biển"
    python3 tools/brands.py clean FOLDER         a copy of the game that is about to be packed: its data loses the real names

`clean` is for disposable copies only (tools/web.sh, tools/mac_app.sh). The town's own files are pinned by their hashes (ocp1.lock.json) and lie in the base as they were built. In the copy
  - data/ground/signs.bin goes, for the game takes data/novino/signs.bin
  - data/novino/names.json goes: nothing in the game reads it, and it is a list of the very names
  - in JSON, texts that name something get the new name, and notes on where something was seen are left out
What a program looks something up by, such as the folder of a model or the id of a row, stays: nobody ever sees it.
A file is written anew and then put in the place of the old one, because the copy may share its files with the base by hard links.
"""
import json
import os
import re
import sys
import unicodedata
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
## Keys whose text says where something comes from. No program reads them.
NOTES = {"about", "source", "sources", "from_", "note", "notes", "credit", "licence", "license", "seen_on", "why"}


def table():
    book = json.loads((HERE / "game/data/novino/names.json").read_text())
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


def main():
    if len(sys.argv) != 3 or sys.argv[1] != "clean": sys.exit(__doc__)
    from brands_clean import clean
    clean(Path(sys.argv[2]))


if __name__ == "__main__": main()
