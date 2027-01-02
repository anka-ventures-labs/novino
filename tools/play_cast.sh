#!/bin/sh
# Select the private cast: packs of the studio's performers (novino/people.json, made by tools/people/studio), or else a fitted Atum People library
# (library/looks.json). Never copy either into res://.
set -eu
cd "$(dirname "$0")/.."
usage() {
    cat <<'HELP'
Usage: sh tools/play_cast.sh [--check | --prepare | --play | --spar --court ...]
Checks the local cast first. --prepare verifies without launching or downloading.
Set ATUM_HUMANS or NOVINO_CAST_DIR to the folder that holds novino/people.json
(packs of the studio's performers, docs/PEOPLE.md says how they are made), or
library/looks.json (the older ten looks, used only where there are no packs).
Also searches /Volumes/NovinoBuild/cast32/closer, /Volumes/NovinoBuild/cast32/street, /Volumes/NovinoBuild/cast32, build/cast32 and
~/novino-run/private-studio (the copy on a test machine).

Private studio source recovery (Git LFS, Python 3.11+, authorized login).
Run outside Novino, on a disk with room, with an empty destination:
  GIT_LFS_SKIP_SMUDGE=1 git clone --single-branch -b studio/restore-v32 https://github.com/anka-ventures-labs/atum-world-assets.git Training
  cd Training && git checkout a15490a649915a899644043464cea5a6bdea7335 && git lfs pull && python3 Restore.py ../recovered --game-only

The recovered v32/app is the Training Hall source. Novino requires a fitted
Atum People export (library/looks.json and library/game/*.res). Raw studio
files and Veil ZIPs cannot be loaded as People. Keep all three private.
HELP
}
case ${1:-} in
    --help|-h) usage; exit 0 ;;
    --check|--prepare|--root) [ "$#" -eq 1 ] || { usage >&2; exit 2; } ;;
    '') set -- --play ;;
esac

# Packs of the studio come first. Whoever has none is played by the public cast.
packs=""
for base in "${ATUM_HUMANS:-}" "${NOVINO_CAST_DIR:-}" /Volumes/NovinoBuild/cast32/closer /Volumes/NovinoBuild/cast32/street /Volumes/NovinoBuild/cast32 build/cast32 "$HOME/novino-run/private-studio"; do
    [ -n "$base" ] && [ -f "$base/novino/people.json" ] || continue
    if python3 -B tools/people/studio/found.py "$base"; then packs=$(cd "$base" && pwd); break; fi
done

# Mirrors People.offers for the desktop "game" resolution. Only the selected
# root travels through stdout, and no path or resource is stored in the repo.
if [ -n "$packs" ]; then ATUM_HUMANS=$packs
elif ! ATUM_HUMANS=$(python3 -B - <<'PY'
import json, os, sys
from pathlib import Path

roles = json.loads(Path("game/data/novino/cast.json").read_text())
aliases = {r["atum_humans_id"] for r in roles.values() if r.get("atum_humans_id")}

def ready(look, folder):
    if not isinstance(look, dict) or not look.get("body"):
        return False
    body = look["body"]
    parts = ["body." + body, "clips." + look.get("moves", "f")]
    for slot in ("under", "feet", "legs", "top", "over", "bag", "hair"):
        if slot in look:
            parts.append(("hair" if slot == "hair" else "garment") + "." + look[slot] + "." + body)
    parts.extend("piece." + item + "." + body for item in look.get("wear", []))
    return all(Path(part).name == part and (folder / (part + ".res")).is_file()
               and (folder / (part + ".res")).stat().st_size for part in parts)

for base in (os.getenv("ATUM_HUMANS"), os.getenv("NOVINO_CAST_DIR"),
             "/Volumes/NovinoBuild/cast32", "build/cast32"):
    if not base:
        continue
    for root in (Path(base), Path(base)/"humans", Path(base)/"v32/app"):
        library = root / "library"
        if not (library / "looks.json").is_file():
            continue
        try:
            looks = json.loads((library / "looks.json").read_text())
            if not isinstance(looks, dict):
                raise ValueError
            complete = {k for k, look in looks.items() if ready(look, library / "game")}
        except (OSError, TypeError, ValueError):
            print("Invalid People library metadata.", file=sys.stderr)
            continue
        if not complete or not aliases <= complete:
            print(f"Incomplete cast ({len(complete)} usable looks, {len(aliases - complete)} missing Novino aliases).", file=sys.stderr)
            continue
        print(root.resolve())
        print(f"Private People library found ({len(complete)} looks, all Novino aliases).", file=sys.stderr)
        sys.exit(0)
sys.exit("No compatible private People library found.")
PY
); then
    usage >&2
    exit 1
fi
export ATUM_HUMANS
case $1 in
    # For a script that needs the folder: tools/mac.sh.
    --root) printf '%s\n' "$ATUM_HUMANS"; exit 0 ;;
    --check|--prepare) exit 0 ;;
    *) exec sh tools/try.sh "$@" ;;
esac
