#!/usr/bin/env python3
"""No vehicle of the engine that bears a real badge may be named by the game: python3 tests/check_altered.py

Pinned data and tools of the place still say the old ids; place/altered.gd maps them (docs/ALTERED_VEHICLES.md)."""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
# The table itself, and the tools that leave the engine's folders out.
MAY = {"game/data/novino/vehicles.json", "game/place/altered.gd", "tests/check_altered.py", "tests/before_altered.save", "tests/test_sandbox_host.gd", "tests/look_altered.gd",
       "tools/mac.sh", "tools/mac_app.sh", "tools/try.sh", "tools/web.sh"}
KINDS = {".gd", ".json", ".sh", ".py", ".mjs", ".tscn", ".godot"}


def main():
    import json
    table = json.loads((ROOT / "game/data/novino/vehicles.json").read_text())
    olds = sorted(set(table["cars"]) | set(table["bikes"]))
    pattern = re.compile(r"(?:vinfast_|\b(?:" + "|".join(re.escape(k) for k in olds if not k.startswith("vinfast_")) + r")\b)")
    pinned = set(json.loads((ROOT / "ocp1.lock.json").read_text())["files"]) | set(json.loads((ROOT / "atum.lock.json").read_text())["files"])
    bad = []
    for name in subprocess.check_output(["git", "ls-files", "-co", "--exclude-standard", "game", "tests", "tools"], cwd=ROOT, text=True).splitlines():
        path = ROOT / name
        if name in MAY or name in pinned or name.removeprefix("game/") in pinned or name.startswith(("game/addons/", "tools/altered/", "game/story/")): continue
        if name == "game/data/novino/names.json": continue
        if path.suffix not in KINDS or not path.is_file(): continue
        for number, line in enumerate(path.read_text(encoding="utf8", errors="replace").splitlines(), 1):
            if pattern.search(line): bad.append(f"{name}:{number}: {line.strip()[:120]}")
    print("\n".join(bad) or "no unaltered vehicle is named")
    return bool(bad)


if __name__ == "__main__":
    sys.exit(main())
