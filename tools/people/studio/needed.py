"""Which files of the studio the dump of these people needs: python3 needed.py APP id ... > list. Motion, sound, everybody else and their hair stay here."""
import json
import re
import sys
from pathlib import Path

# With --face nobody's hair is wanted: it was written down before.
app, wanted = Path(sys.argv[1]), set(sys.argv[2:])
people = json.loads((app / "people25.json").read_text())
cuts = dict(re.findall(r'"(\w+)":"(\w+)"', (app / "hair25/look.gd").read_text().split("STYLES={", 1)[1].split("}", 1)[0]))
hair = {name for id in wanted & set(people) if "--face" not in wanted for name in (id, people[id]["base"], cuts.get(people[id]["style"], ""))}
SKIP = ("hairdata/", "gallery/", "physics29/", "kinetics27/performances", "training27/", "takes25/", "capture", ".godot/", "crossing")
KIND = (".wav", ".mp4", ".dyn", ".fem", ".pose", ".tension", ".jpg", ".rise", ".md", ".jpg.import", ".wav.import", ".html")
for path in sorted(app.rglob("*")):
    name = path.relative_to(app).as_posix()
    if name.startswith("hairdata/") and re.split(r"[\d_]", path.stem)[0] in hair:
        print(name)
        continue
    if not path.is_file() or name.startswith(SKIP) and not name.endswith(".gdshaderinc") or name.endswith(KIND):
        continue
    who = set(re.findall(r"p\d\d\d|" + "|".join(p for p in people if not p[1:].isdigit()), path.stem)) & set(people)
    # Files with the name of somebody else, except those of the ten whose bodies the others are made from.
    if who and not who & wanted and all(p[1:].isdigit() for p in who):
        continue
    print(name)
