#!/bin/sh
# Plays this place on a computer that has only a clone of it: sh tools/try.sh [full | middle | cheap | numbers | pictures | browser | build]
# What each does stands at the head of atum/tools/play/try.py, and what is different here in try.json.
cd "$(dirname "$0")/.." || exit 1
# The draft reuses the completed external town and its imports. Layer this
# checkout's source and an optional Atum tree over it for just one process.
draft() (
    set -eu
    play=${NOVINO_PLAY_DIR:-/Volumes/NovinoBuild/play}
    play=$(CDPATH="" cd -P -- "$play" && pwd -P)
    sh tools/disk.sh "$play"
    if pgrep -x Godot >/dev/null; then echo "Another Godot is running." >&2; exit 1; fi
    engine=${NOVINO_ATUM_LOCAL:-/Volumes/NovinoBuild/atum-integrate}
    if [ ! -d "$engine" ] && [ -z "${NOVINO_ATUM_LOCAL:-}" ]; then engine="$play/game"; fi
    engine=$(CDPATH="" cd -P -- "$engine" && pwd -P)
    for required in addons/anka_world/fighting/freeflow.gd assets/walkers/rocketbox/clips.res; do
        [ -s "$engine/$required" ] || { echo "Missing $required. Set NOVINO_ATUM_LOCAL to the integrated Atum tree." >&2; exit 1; }
    done
    case " $* " in
        *" --spar "*) ;;
        *)
            for required in journey/trip.gd staging/cinema.gd vehicles/steam.gd; do
                [ -s "$engine/addons/anka_world/$required" ] || { echo "Missing P2.2 $required" >&2; exit 1; }
            done
            for required in data/finish/finish.json data/finish/points.json data/buses.json data/town/parking.json data/furniture_solids.json assets/bikes/honda_vision/body.glb.bin; do
                [ -s "$play/game/$required" ] || { echo "Incomplete play tree ($required). See docs/BOOTSTRAP.md." >&2; exit 1; }
            done
            [ -s "$engine/assets/people/players/pm/player.json" ] || { echo "Missing close player pack." >&2; exit 1; }
            ;;
    esac
    python3 tools/stage_story.py
    mkdir -p "$play/build"
    temp=$(mktemp -d "$play/build/draft.XXXXXXXX")
    trap 'python3 -c "import shutil,sys; shutil.rmtree(sys.argv[1])" "$temp"' EXIT
    mkdir -p "$temp/addons" "$temp/data" "$temp/assets/people" "$temp/.godot"
    for part in place ui story main.gd main.tscn web.gd project.godot; do ln -s "$PWD/game/$part" "$temp/$part"; done
    ln -s "$engine/addons/anka_world" "$temp/addons/anka_world"
    ln -s "$engine/assets/walkers" "$temp/assets/walkers"
    if [ -d "$engine/assets/people/players" ]; then ln -s "$engine/assets/people/players" "$temp/assets/people/players"; fi
    if [ -d "$play/game/.godot/imported" ]; then ln -s "$play/game/.godot/imported" "$temp/.godot/imported"; fi
    # The light tree only has stand-ins in these two directories.
    sh tools/altered/make.sh "$engine" build/altered
    for kind in cars bikes; do
        mkdir -p "$temp/assets/$kind"
        for one in "$play/game/assets/$kind"/* "$PWD/build/altered/$kind"/*; do
            case ${one##*/} in vinfast_*|toyota_vios|hyundai_grand_i10|kia_morning|mazda_cx5|model_y|honda_wave_alpha|honda_vision) continue ;; esac
            [ -e "$temp/assets/$kind/${one##*/}" ] || ln -s "$one" "$temp/assets/$kind/${one##*/}"
        done
    done
    for folder in data assets assets/people; do
        for src in "$PWD/game/$folder"/* "$play/game/$folder"/*; do
            [ -e "$src" ] || continue
            dst=$temp/$folder/${src##*/}
            [ -e "$dst" ] || ln -s "$src" "$dst"
        done
    done
    sh tools/godot.sh --path "$temp" -- "$@"
)

case ${1:-} in
    --play|--spar) draft "$@"; exit $? ;;
    --duel|--court|--plaza|--pressure|--finish) draft --spar "$@"; exit $? ;;
esac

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
