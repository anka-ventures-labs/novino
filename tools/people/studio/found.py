"""Says which people of the story the private packs in FOLDER can play, and refuses packs that are broken.

    python3 tools/people/studio/found.py FOLDER        FOLDER holds novino/people.json, which fit.py wrote"""
import json
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
HAIRS = ("crop", "fringe", "quiff", "tousled")


def casting():
    """Who plays whom, as game/place/people/studio.gd has it."""
    text = (ROOT / "game/place/people/studio.gd").read_text().split("const CASTING := {", 1)[1].split("}", 1)[0]
    return {role: re.findall(r"\w+", ids) for role, ids in re.findall(r'"(\w+)": \[([^\]]*)\]', text)}


def whole(path):
    """A shape whose header fits its length, or a picture that is one."""
    try: raw = path.read_bytes()
    except OSError: return False
    if path.name.endswith(".webp.bin"): return raw[:4] == b"RIFF" and struct.unpack_from("<I", raw, 4)[0] + 8 <= len(raw) + 1
    if raw[:4] != b"NVC1": return False
    n = struct.unpack_from("<I", raw, 4)[0]
    try: return len(raw) > 12 + n and "bones" in json.loads(raw[12:12 + n])
    except ValueError: return False


def missing(folder, id, player):
    names = [f"{id}.cast.bin", f"{id}_brow.cast.bin", f"{id}_face.webp.bin", f"{id}_face_relief.webp.bin"]
    names += [f"{id}_hair_{h}.cast.bin" for h in HAIRS] if player else [f"{id}_hair.cast.bin"]
    return [n for n in names if not whole(folder / "novino" / id / n)]


def main():
    folder = Path(sys.argv[1])
    people = json.loads((folder / "novino/people.json").read_text())
    roles = casting()
    broken = {id: gone for id in people if (gone := missing(folder, id, id in roles["player"]))}
    for id, gone in broken.items(): print(f"The pack of {id} is broken: {', '.join(gone)}", file=sys.stderr)
    if broken: sys.exit(1)
    there = {role: [id for id in ids if id in people] for role, ids in roles.items()}
    print("Private studio cast found: " + ", ".join(f"{role} ({' '.join(ids)})" for role, ids in there.items() if ids) + ".", file=sys.stderr)
    others = [role for role, ids in there.items() if not ids]
    if others: print("Played by the public cast: " + ", ".join(others) + ".", file=sys.stderr)
    if not any(there.values()): sys.exit(1)


if __name__ == "__main__": main()
