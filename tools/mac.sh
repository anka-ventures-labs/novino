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
# NOVINO_STUDIO_AT names another folder there for these packs, to try new ones (NOVINO_CAST_DIR) while other lanes go on with theirs.
# NOVINO_MAC names another machine: acer-aspire (Ubuntu, docs/BOOTSTRAP.md), or `here` for a checkout that lies on the test machine itself. Never the Mac mini.
# NOVINO_SYNCED=1 runs what is there already without copying: `sh tools/mac.sh sync` once, then several tests of one checkout at the same time.
set -eu
cd "$(dirname "$0")/.."
host=${NOVINO_MAC:-nm-macbook}
play=${NOVINO_PLAY_DIR:-/Volumes/NovinoBuild/play}
engine=${NOVINO_ATUM_LOCAL:-/Volumes/NovinoBuild/atum-integrate}
[ "$host" != here ] || engine=${NOVINO_ATUM_LOCAL:-$HOME/Projects/novino-engine}
# The build volume is a disk image on My Book and sometimes detaches by itself. Without it there is nothing to copy.
image="/Volumes/My Book/mac-mini-rolling-offload/novino/novino.sparsebundle"
if [ ! -d "$engine" ] && [ -d "$image" ] && [ "${engine#/Volumes/NovinoBuild/}" != "$engine" ]; then
    hdiutil attach "$image" -nobrowse -mountpoint /Volumes/NovinoBuild >/dev/null || { echo "Cannot attach $image" >&2; exit 1; }
fi
lane=$(pwd | shasum | cut -c1-8)
far=novino-run
studio=${NOVINO_STUDIO_AT:-private-studio}
limit=${NOVINO_LIMIT:-240}
# One connection is kept for ten minutes: a busy MacBook takes long to answer each new one.
wire="-o BatchMode=yes -o ConnectTimeout=60 -o ControlMaster=auto -o ControlPath=/tmp/novino-%C -o ControlPersist=600"
# `here`: the same folders under this machine's own home, without a connection.
if [ "$host" = here ]; then
    [ "$(uname)" = Linux ] || { echo "NOVINO_MAC=here is for the Linux test machine." >&2; exit 1; }
    at="$HOME/"
    there() { (cd "$HOME" && sh -c "$1"); }
else
    at="$host:"
    there() { ssh $wire "$host" "$1"; }
fi
copy() { rsync -a --delete -e "ssh $wire" "$@"; }

# rsync follows links in the destination path, even with --delete. Check every
# component before creating a directory or writing through it.
prepare() {
    there "sh -s -- $*" <<'DIRS'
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
    there "[ \$(df -k . | awk 'END {print \$4}') -gt 900000 ]" || { echo "Less than 0.9 GB free on $host." >&2; exit 1; }
    copy "$play/game/data" "$at$far/base/"
    copy --exclude /people/players "$play/game/assets/" "$at$far/base/assets/"
    copy "$play/game/.godot/" "$at$far/base/godot/"
    copy "$engine/assets/walkers" "$at$far/base/assets/"
    prepare "$far/base/assets/people"
    copy "$engine/assets/people/players" "$at$far/base/assets/people/"
    exit 0
fi

what=${1:?base, sync, app, test, play or draw}
shift
out=""
if [ "$what" = draw ]; then out=$1; shift; fi
prepare "$far/altered" "$far/lanes/$lane/addons" "$far/lanes/$lane/data" "$far/lanes/$lane/assets" "$far/lanes/$lane/.godot" "$far/lanes/$lane/out"
if [ -z "${NOVINO_SYNCED:-}" ]; then
python3 tools/stage_story.py >/dev/null
# Novino's own cars and scooters, made here out of the engine's (docs/ALTERED_VEHICLES.md). Each machine keeps one copy of every state, which lanes share.
sh tools/altered/make.sh "$engine" build/altered --store build/altered/store ${NOVINO_ALTERED_ANY:+--any}
copy build/altered/links.txt "$at$far/lanes/$lane/altered.txt"
rsync -a -e "ssh $wire" build/altered/store/ "$at$far/altered/"
copy --exclude '*.uid' game/place game/ui game/story tests game/main.gd game/main.tscn game/web.gd game/project.godot "$at$far/lanes/$lane/"
copy --exclude '*.uid' "$engine/addons/anka_world" "$at$far/lanes/$lane/addons/"
copy game/assets/cast game/assets/lobby "$at$far/lanes/$lane/assets/"
copy game/data/ "$at$far/lanes/$lane/data/"
fi
case $what in
    app) copy tools/mac_app.sh tools/brands.py "$at$far/lanes/$lane/"; run="" ;;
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
        prepare "$far/$studio/novino"
        [ -n "${NOVINO_SYNCED:-}" ] || rsync -a -e "ssh $wire" --exclude looks.json "$root/novino/" "$at$far/$studio/novino/"
        humans="ATUM_HUMANS=\$HOME/$far/$studio"
    else
        prepare "$far/private-cast/library"
        rsync -a -e "ssh $wire" "$root/library/" "$at$far/private-cast/library/"
        humans="ATUM_HUMANS=\$HOME/$far/private-cast"
    fi
fi
code=0
there "cd $far/lanes/$lane && $humans LIMIT=$limit KIND=$what TAG=$$ sh -s -- $run $*" <<'FAR' || code=$?
set -eu
# The base holds the vehicles as the engine has them. A lane takes other makers' from there, and ours from beside it.
if ! cmp -s altered.txt assets/altered.txt; then
    for kind in cars bikes; do
        [ ! -L assets/$kind ] || rm -f assets/$kind
        mkdir -p assets/$kind
        find assets/$kind -maxdepth 1 -type l -exec rm -f {} +
        for one in ../../base/assets/$kind/*; do
            name=${one##*/}
            case $name in vinfast_*|veryfast_*|toyota_vios|hyundai_grand_i10|kia_morning|mazda_cx5|model_y|honda_wave_alpha|honda_vision|rollota_velo|hypeday_i10|cya_sunrise|zoomda_z5|sparkla_why|honkda_surf|honkda_blur) ;; *) ln -s "../../../../base/assets/$kind/$name" "assets/$kind/$name" ;; esac
        done
    done
    while read -r to from; do ln -s "../../../../altered/$from" "assets/$to"; done <altered.txt
    cp altered.txt assets/altered.txt
    # The installed app and its rollback copies link straight to the store.
    # Changing the last lane on an old design must not break those links.
    for one in ../../altered/*; do
        [ -d "$one" ] || continue
        state=${one##*/}
        cat ../*/altered.txt ../*/assets/altered.txt 2>/dev/null | grep -q " $state\$" && continue
        for bundle in "$HOME/Applications/Novino.app" ../../previous.*; do
            packs="$bundle/Contents/Resources/game/assets"
            if [ "$packs/cars/${state%-*}" -ef "$one" ] || [ "$packs/bikes/${state%-*}" -ef "$one" ]; then continue 2; fi
        done
        find "$one" -depth -delete
    done
fi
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
    screen=""
    trap 'rm -f "$lock/pid"; rmdir "$lock"; [ -z "$screen" ] || kill "$screen"' EXIT
fi
# Ubuntu has nobody's screen to draw on. It gets one of its own, and the graphics card draws into that.
if [ "$KIND" = draw ] && [ "$(uname)" = Linux ]; then
    said=$(mktemp)
    Xvfb -displayfd 3 -screen 0 2560x1440x24 -nolisten tcp 3>"$said" 2>/dev/null &
    screen=$!
    n=0
    while [ ! -s "$said" ]; do n=$((n + 1)); [ $n -lt 50 ] || { echo "Xvfb gave no screen." >&2; exit 1; }; sleep 0.2; done
    DISPLAY=:$(cat "$said")
    export DISPLAY
    rm -f "$said"
fi
# Never reuse or sweep the output of another run, even after a failed transfer.
if [ "$KIND" = draw ]; then
    mkdir "out/$TAG"
    export OUT="$PWD/out/$TAG"
fi
godot="/Applications/Godot 4.7.2.app/Contents/MacOS/Godot"
[ "$(uname)" = Darwin ] || godot=$HOME/novino-run/godot/Godot_v4.7.2-stable_linux.x86_64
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
    rsync -a --remove-source-files -e "ssh $wire" "$at$far/lanes/$lane/out/$$/" "$out/"
    there "find $far/lanes/$lane/out/$$ -depth -type d -empty -delete"
fi
exit $code
