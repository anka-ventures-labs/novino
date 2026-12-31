"""Which files of the studio the dump of these people needs: python3 needed.py APP id ... > list. Hair, motion, sound and everybody else stay here."""
import json
import re
import sys
from pathlib import Path

app, wanted = Path(sys.argv[1]), set(sys.argv[2:])
people = set(json.loads((app / "people25.json").read_text()))
SKIP = ("hairdata/", "gallery/", "physics29/", "kinetics27/performances", "training27/", "takes25/", "capture", ".godot/", "crossing")
KIND = (".wav", ".mp4", ".dyn", ".fem", ".pose", ".tension", ".jpg", ".rise", ".md", ".jpg.import", ".wav.import", ".html")
for path in sorted(app.rglob("*")):
    name = path.relative_to(app).as_posix()
    if not path.is_file() or name.startswith(SKIP) and not name.endswith(".gdshaderinc") or name.endswith(KIND):
        continue
    who = set(re.findall(r"p\d\d\d|" + "|".join(p for p in people if not p[1:].isdigit()), path.stem)) & people
    # Files with the name of somebody else, except those of the ten whose bodies the others are made from.
    if who and not who & wanted and all(p[1:].isdigit() for p in who):
        continue
    print(name)
