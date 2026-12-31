#!/bin/sh
# Runs this checkout with Godot on the MacBook, never on the Mac mini (owner request OR-11).
#
#   sh tools/mac.sh base                                  once, and again after a new town build: copies the town, cars and people over
#   sh tools/mac.sh app                                   install or update ~/Applications/Novino.app there
#   sh tools/mac.sh test tests/test_story_runtime.gd      one headless test of this checkout
#   sh tools/mac.sh test tests/test_sandbox_host.gd -- --spar --court --finish
#   sh tools/mac.sh play --play --cheap                   opens the game in a window there
#   sh tools/mac.sh draw OUT tests/look_x.gd [-- ARGS]    a script that draws. What it saves in $OUT there comes back into the folder OUT here
#
# Every checkout gets its own project folder there, so several can test at the same time. Only one at a time may draw.
# NOVINO_ATUM_LOCAL names another Atum World tree than the usual one. NOVINO_LIMIT is how many seconds a run may take (240).
# NOVINO_PRIVATE=1 installs, plays, draws or tests with the private cast that tools/play_cast.sh finds here, and says who that is. It is copied beside the lanes there,
# never into one: the packs of the studio's performers (novino/) if there are any, or else the older library.
# NOVINO_SYNCED=1 runs what is there already without copying: `sh tools/mac.sh sync` once, then several tests of one checkout at the same time.
set -eu
cd "$(dirname "$0")/.."
host=${NOVINO_MAC:-nm-macbook}
play=${NOVINO_PLAY_DIR:-/Volumes/NovinoBuild/play}
engine=${NOVINO_ATUM_LOCAL:-/Volumes/NovinoBuild/atum-integrate}
# The build volume is a disk image on My Book and sometimes detaches by itself. Without it there is nothing to copy.
image="/Volumes/My Book/mac-mini-rolling-offload/novino/novino.sparsebundle"
if [ ! -d "$engine" ] && [ -d "$image" ] && [ "${engine#/Volumes/NovinoBuild/}" != "$engine" ]; then
    hdiutil attach "$image" -nobrowse -mountpoint /Volumes/NovinoBuild >/dev/null || { echo "Cannot attach $image" >&2; exit 1; }
fi
lane=$(pwd | shasum | cut -c1-8)
far=novino-run
limit=${NOVINO_LIMIT:-240}
# One connection is kept for ten minutes: a busy MacBook takes long to answer each new one.
wire="-o BatchMode=yes -o ConnectTimeout=60 -o ControlMaster=auto -o ControlPath=/tmp/novino-%C -o ControlPersist=600"
copy() { rsync -a --delete -e "ssh $wire" "$@"; }

# rsync follows links in the destination path, even with --delete. Check every
# component before creating a directory or writing through it.
prepare() {
    ssh $wire "$host" "sh -s -- $*" <<'DIRS'
set -eu
for dir do
    path=$dir
    while [ "$path" != . ]; do
        [ ! -L "$path" ] || { echo "Refusing linked directory $path" >&2; exit 1; }
        path=$(dirname "$path")
    done
done
mkdir -p "$@"
DIRS
}

if [ "${1:-}" = base ]; then
    prepare "$far/base/assets" "$far/base/godot" "$far/lanes"
    ssh $wire "$host" "[ \$(df -k / | awk 'END {print \$4}') -gt 900000 ]" || { echo "Less than 0.9 GB free on the MacBook." >&2; exit 1; }
    copy "$play/game/data" "$host:$far/base/"
    copy --exclude /people/players "$play/game/assets/" "$host:$far/base/assets/"
    copy "$play/game/.godot/" "$host:$far/base/godot/"
    copy "$engine/assets/walkers" "$host:$far/base/assets/"
    prepare "$far/base/assets/people"
    copy "$engine/assets/people/players" "$host:$far/base/assets/people/"
    exit 0
fi

what=${1:?base, sync, app, test, play or draw}
shift
out=""
if [ "$what" = draw ]; then out=$1; shift; fi
prepare "$far/lanes/$lane/addons" "$far/lanes/$lane/data" "$far/lanes/$lane/assets" "$far/lanes/$lane/.godot" "$far/lanes/$lane/out"
if [ -z "${NOVINO_SYNCED:-}" ]; then
python3 tools/stage_story.py >/dev/null
copy --exclude '*.uid' game/place game/ui game/story tests game/main.gd game/main.tscn game/project.godot "$host:$far/lanes/$lane/"
copy --exclude '*.uid' "$engine/addons/anka_world" "$host:$far/lanes/$lane/addons/"
copy game/assets/cast "$host:$far/lanes/$lane/assets/"
copy game/data/ "$host:$far/lanes/$lane/data/"
fi
case $what in
    app) copy tools/mac_app.sh "$host:$far/lanes/$lane/"; run="" ;;
    sync) run="--version" ;;
    test) run="--headless --audio-driver Dummy --path . --script res://$1"; shift ;;
    draw) run="--audio-driver Dummy --path . --script res://$1"; shift ;;
    play) run="--path . --"  ;;
    *) echo "base, sync, app, test, play or draw" >&2; exit 1 ;;
esac
humans=""
if [ -n "${NOVINO_PRIVATE:-}" ]; then
    root=$(sh tools/play_cast.sh --root)
    if [ -f "$root/novino/people.json" ]; then
        prepare "$far/private-studio/novino"
        [ -n "${NOVINO_SYNCED:-}" ] || rsync -a -e "ssh $wire" --exclude looks.json "$root/novino/" "$host:$far/private-studio/novino/"
        humans="ATUM_HUMANS=\$HOME/$far/private-studio"
    else
        prepare "$far/private-cast/library"
        rsync -a -e "ssh $wire" "$root/library/" "$host:$far/private-cast/library/"
        humans="ATUM_HUMANS=\$HOME/$far/private-cast"
    fi
fi
code=0
ssh $wire "$host" "cd $far/lanes/$lane && $humans LIMIT=$limit KIND=$what TAG=$$ sh -s -- $run $*" <<'FAR' || code=$?
set -eu
for one in ../../base/data/*; do name=${one##*/}; [ -e "data/$name" ] || ln -s "../../../base/data/$name" "data/$name"; done
for one in ../../base/assets/*; do name=${one##*/}; [ -e "assets/$name" ] || ln -s "../../../base/assets/$name" "assets/$name"; done
[ -e .godot/imported ] || ln -s ../../../base/godot/imported .godot/imported
if [ "$KIND" = app ]; then exec sh mac_app.sh; fi
if [ "$KIND" = play ] || [ "$KIND" = draw ]; then
    # One window at a time. A lock whose owner is gone is taken over.
    lock=/tmp/novino-draw.lock
    n=0
    while ! mkdir "$lock" 2>/dev/null; do
        [ ! -L "$lock" ] || { echo "Refusing linked lock $lock" >&2; exit 1; }
        kill -0 "$(cat $lock/pid 2>/dev/null || echo 0)" 2>/dev/null || { rm -f "$lock/pid"; rmdir "$lock" 2>/dev/null || true; continue; }
        n=$((n + 1)); [ $n -lt 300 ] || { echo "Somebody else has been drawing for ten minutes." >&2; exit 1; }
        sleep 2
    done
    echo $$ > "$lock/pid"
    trap 'rm -f "$lock/pid"; rmdir "$lock"' EXIT
fi
# Never reuse or sweep the output of another run, even after a failed transfer.
if [ "$KIND" = draw ]; then
    mkdir "out/$TAG"
    export OUT="$PWD/out/$TAG"
fi
godot="/Applications/Godot 4.7.2.app/Contents/MacOS/Godot"
if [ "$KIND" = play ]; then "$godot" "$@"; exit; fi
"$godot" "$@" &
pid=$!
code=0
n=0
while kill -0 $pid 2>/dev/null; do
    n=$((n + 1))
    [ $n -le $((LIMIT * 5)) ] || { kill -9 $pid 2>/dev/null; echo "Stopped after $LIMIT s" >&2; break; }
    sleep 0.2
done
wait $pid || code=$?
exit $code
FAR
if [ -n "$out" ] && [ "$code" -eq 0 ]; then
    mkdir -p "$out"
    rsync -a --remove-source-files -e "ssh $wire" "$host:$far/lanes/$lane/out/$$/" "$out/"
    ssh $wire "$host" "find $far/lanes/$lane/out/$$ -depth -type d -empty -delete"
fi
exit $code
