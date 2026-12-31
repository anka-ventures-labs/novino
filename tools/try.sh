#!/bin/sh
# Plays this place on a computer that has only a clone of it: sh tools/try.sh [full | middle | cheap | numbers | pictures | browser | build]
# What each does stands at the head of atum/tools/play/try.py, and what is different here in try.json.
cd "$(dirname "$0")/.." || exit 1
sh tools/disk.sh . || exit 1
# Atum writes finish.json before dressing starts. try.py treats it as a
# completed build, even if generation stopped before the last town outputs.
if [ -f game/data/finish/finish.json ]; then
  for output in finish/points.json buses.json town/parking.json; do
    if [ ! -s "game/data/$output" ]; then
      echo "Incomplete Ocean Park build: missing game/data/$output. See docs/BOOTSTRAP.md for recovery." >&2
      exit 1
    fi
  done
fi
python3 tools/stage_story.py || exit 1
export PLACE="$PWD"
for one in python3.13 python3.12 python3.14 python3; do
  if command -v "$one" >/dev/null; then exec sh tools/godot.sh --run "$one" atum/tools/play/try.py "$@"; fi
done
echo "Python is missing: brew install python@3.13"
exit 1
