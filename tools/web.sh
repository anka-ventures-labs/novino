#!/bin/sh
# Build, pack, publish and serve Novino in a browser (WebGL 2 / Compatibility, no threads, public cast only).
#
#   sh tools/web.sh                       build desktop WebGL 2 page, publish outside repo, serve on 127.0.0.1:8070
#   sh tools/web.sh --build-only          build, pack and publish without starting the server
#   sh tools/web.sh --serve-only          serve the already-published page on 127.0.0.1
#   sh tools/web.sh --mobile              build mobile ETC2/ASTC page (pack.mjs --mobile, publish.mjs --shared)
#   sh tools/web.sh --port 8071           choose loopback port (always bound to 127.0.0.1)
#   sh tools/web.sh --out /path/to/dir    output folder outside the repository (default: ~/novino-web or ~/novino-web-mobile)
#   sh tools/web.sh --programs FILE       pre-recorded programs.json (defaults to tools/web_programs.json if present; "none" for empty)
#   sh tools/web.sh --volumes FILE        volume split & strip config (defaults to tools/web_volumes.json if present; "none" for single pack)
#
# Uses Atum World's tools directly (display/simple_files.gd, package_mac.py, tools/play/web/*) rather than copies.
# Public cast only: ATUM_HUMANS and NOVINO_PRIVATE are always cleared. Never exposes a server beyond 127.0.0.1.
set -eu
unset ATUM_HUMANS NOVINO_PRIVATE

cd "$(dirname "$0")/.."
ROOT=$(pwd)

MOBILE=0
BUILD_ONLY=0
SERVE_ONLY=0
PORT=8070
OUT=""
PROGRAMS=""
VOLUMES=""

while [ $# -gt 0 ]; do
    case "$1" in
        --mobile) MOBILE=1 ;;
        --build-only) BUILD_ONLY=1 ;;
        --serve-only) SERVE_ONLY=1 ;;
        --port) shift; PORT=${1:?missing port} ;;
        --out) shift; OUT=${1:?missing output dir} ;;
        --programs) shift; PROGRAMS=${1:?missing programs file} ;;
        --volumes) shift; VOLUMES=${1:?missing volumes file} ;;
        -h|--help)
            sed -n '2,13p' "$0"
            exit 0
            ;;
        *) echo "Unknown argument: $1" >&2; exit 1 ;;
    esac
    shift
done

if [ -z "$OUT" ]; then
    if [ "$MOBILE" -eq 1 ]; then OUT="$HOME/novino-web-mobile"; else OUT="$HOME/novino-web"; fi
fi
case "$OUT" in
    "$ROOT"|"$ROOT"/*)
        echo "Refusing to build web output inside the repository: $OUT" >&2
        exit 1
        ;;
esac

if [ -n "${NOVINO_ATUM_LOCAL:-}" ]; then
    ENGINE=$NOVINO_ATUM_LOCAL
elif [ -d "$HOME/Projects/novino-engine-web" ]; then
    ENGINE="$HOME/Projects/novino-engine-web"
elif [ -d "$HOME/Projects/novino-engine" ]; then
    ENGINE="$HOME/Projects/novino-engine"
else
    echo "Set NOVINO_ATUM_LOCAL to the Atum World engine checkout." >&2
    exit 1
fi

if [ -n "${NOVINO_WEB_TOOLS:-}" ]; then
    WEB_TOOLS=$NOVINO_WEB_TOOLS
elif [ -d "$ENGINE/tools/play/web" ]; then
    WEB_TOOLS="$ENGINE/tools/play/web"
elif [ -d "$ROOT/atum/tools/play/web" ]; then
    WEB_TOOLS="$ROOT/atum/tools/play/web"
else
    echo "Could not find tools/play/web." >&2
    exit 1
fi

if [ -n "${GODOT:-}" ]; then
    GODOT_BIN=$GODOT
elif [ -x "$HOME/novino-run/godot/Godot_v4.7.2-stable_linux.x86_64" ]; then
    GODOT_BIN="$HOME/novino-run/godot/Godot_v4.7.2-stable_linux.x86_64"
elif [ -x "/Applications/Godot 4.7.2.app/Contents/MacOS/Godot" ]; then
    GODOT_BIN="/Applications/Godot 4.7.2.app/Contents/MacOS/Godot"
else
    GODOT_BIN=godot
fi

BASE=${NOVINO_BASE:-$HOME/novino-run/base}
SITE="$OUT/site"

if [ "$SERVE_ONLY" -eq 1 ]; then
    test -f "$SITE/index.html" || { echo "No published page at $SITE. Run sh tools/web.sh --build-only first." >&2; exit 1; }
    exec node "$WEB_TOOLS/serve.mjs" "$SITE" --host 127.0.0.1 --port "$PORT"
fi

test -d "$BASE/data/town" && test -d "$BASE/data/finish" && test -d "$BASE/assets/bikes/honda_vision" || {
    echo "Incomplete public base at $BASE. Run sh tools/mac.sh base first." >&2
    exit 1
}

run_godot() {
    if [ -x "$HOME/tools/heavy.sh" ] && [ -z "${NOVINO_IN_HEAVY:-}" ]; then
        NOVINO_IN_HEAVY=1 "$HOME/tools/heavy.sh" "$GODOT_BIN" "$@"
    elif [ -x "$HOME/tools/wait-memory.sh" ]; then
        "$HOME/tools/wait-memory.sh" "$GODOT_BIN" "$@"
    else
        "$GODOT_BIN" "$@"
    fi
}

STAGE="$OUT/stage"
EXPORT="$OUT/export"
mkdir -p "$OUT" "$STAGE/addons" "$STAGE/data" "$STAGE/assets" "$STAGE/.godot" "$EXPORT" "$SITE"

# Clear previous export dir without rm -rf so pack.mjs starts from a fresh export.
find "$EXPORT" -mindepth 1 -depth -delete

# Stage EN/VI story files from locked inputs.
python3 "$ROOT/tools/stage_story.py" >/dev/null

# Assemble disposable copy: tracked game files + pinned engine addon + public base data/assets.
rsync -a --delete --exclude '*.uid' \
    "$ROOT/game/place" "$ROOT/game/ui" "$ROOT/game/story" \
    "$ROOT/game/main.gd" "$ROOT/game/main.tscn" "$ROOT/game/web.gd" \
    "$ROOT/game/project.godot" "$ROOT/game/export_presets.cfg" \
    "$STAGE/"
rsync -a --delete --exclude '*.uid' "$ENGINE/addons/anka_world" "$STAGE/addons/"
rsync -a --delete "$ROOT/game/assets/cast" "$ROOT/game/assets/lobby" "$STAGE/assets/"
rsync -a --delete "$ROOT/game/data/" "$STAGE/data/"
# Copy public base data and assets with hardlinks when possible so directories are real for Godot export and $BASE stays untouched.
copy_base() {
    src=$1; dst=$2
    for one in "$src"/*; do
        name=${one##*/}
        [ -e "$dst/$name" ] && continue
        cp -al "$one" "$dst/$name" 2>/dev/null || cp -R "$one" "$dst/$name"
    done
}
copy_base "$BASE/data" "$STAGE/data"
# Cars and scooters one by one: Novino's own are made out of the engine's (docs/ALTERED_VEHICLES.md), and none that bears a real badge comes along.
sh "$ROOT/tools/altered/make.sh" "$ENGINE" "$ROOT/build/altered" ${NOVINO_ALTERED_ANY:+--any}
for kind in cars bikes; do
    mkdir -p "$STAGE/assets/$kind"
    for old in "$STAGE/assets/$kind"/*; do
        [ -e "$old" ] || continue
        case ${old##*/} in vinfast_*|toyota_vios|hyundai_grand_i10|kia_morning|mazda_cx5|model_y|honda_wave_alpha|honda_vision) find "$old" -depth -delete ;; esac
    done
    for one in "$BASE/assets/$kind"/*; do
        name=${one##*/}
        case $name in vinfast_*|veryfast_*|toyota_vios|hyundai_grand_i10|kia_morning|mazda_cx5|model_y|honda_wave_alpha|honda_vision|rollota_velo|hypeday_i10|cya_sunrise|zoomda_z5|sparkla_why|honkda_surf|honkda_blur) continue ;; esac
        [ -e "$STAGE/assets/$kind/$name" ] || cp -al "$one" "$STAGE/assets/$kind/$name" 2>/dev/null || cp -R "$one" "$STAGE/assets/$kind/$name"
    done
    rsync -a "$ROOT/build/altered/$kind/" "$STAGE/assets/$kind/"
done
copy_base "$BASE/assets" "$STAGE/assets"
# The names and plates that the parody replaced do not go into the page (OR-23).
python3 "$ROOT/tools/brands.py" clean "$STAGE"
python3 "$ROOT/tests/check_brands.py" --packed "$STAGE"
# Copy imported cache so Godot can update imports without touching $BASE.
rsync -a "$BASE/godot/imported/" "$STAGE/.godot/imported/"

# Resolve volume split & strip config (defaults to tools/web_volumes.json when present).
if [ "$VOLUMES" = "none" ]; then
    VOLUMES=""
elif [ -z "$VOLUMES" ] && [ -s "$ROOT/tools/web_volumes.json" ]; then
    VOLUMES="$ROOT/tools/web_volumes.json"
fi

# Configure Web export preset and strip browser-unused files in the disposable copy.
if [ -n "$VOLUMES" ]; then
    python3 "$ROOT/tools/web_preset.py" "$STAGE/export_presets.cfg" \
        --shell "$WEB_TOOLS/shell.html" \
        --volumes "$VOLUMES" --stage "$STAGE" \
        $([ "$MOBILE" -eq 1 ] && printf '%s' '--mobile')
else
    python3 "$ROOT/tools/web_preset.py" "$STAGE/export_presets.cfg" \
        --shell "$WEB_TOOLS/shell.html" \
        $([ "$MOBILE" -eq 1 ] && printf '%s' '--mobile')
fi

# Turn every shader file in the disposable copy for WebGL 2 / Compatibility.
run_godot --headless --audio-driver Dummy --path "$STAGE" --script "res://addons/anka_world/display/simple_files.gd"

# Ensure all project resources (including ui/pier.png and mobile textures) are imported in the disposable copy.
run_godot --headless --audio-driver Dummy --path "$STAGE" --import

# Verify no data/asset files are left out of the Web export and build combined NOTICES.txt.
python3 "$ENGINE/tools/play/package_mac.py" "$STAGE" --check Web --notices "$EXPORT/NOTICES.txt"

# Export Web release (single-threaded WebGL 2 / Compatibility).
run_godot --headless --audio-driver Dummy --path "$STAGE" --export-release Web "$EXPORT/index.html"
test -s "$EXPORT/index.html" && test -s "$EXPORT/index.pck" || { echo "Web export failed." >&2; exit 1; }

# Copy foundation browser scripts and Novino's bilingual page copy beside index.html.
for js in ahead.js horizon.js renderer.js courier.js steady.js shelf.js; do
    cp "$WEB_TOOLS/$js" "$EXPORT/$js"
done
# Bundle pre-recorded programs.json when present; fall back harmlessly to an empty file if missing or --programs none.
if [ "$PROGRAMS" = "none" ]; then
    : > "$EXPORT/programs.json"
elif [ -n "$PROGRAMS" ] && [ -s "$PROGRAMS" ]; then
    cp "$PROGRAMS" "$EXPORT/programs.json"
elif [ -z "$PROGRAMS" ] && [ -s "$ROOT/tools/web_programs.json" ]; then
    cp "$ROOT/tools/web_programs.json" "$EXPORT/programs.json"
else
    : > "$EXPORT/programs.json"
fi
if [ "$MOBILE" -eq 1 ]; then
    printf 'window.novinoMobile = true;\n' > "$EXPORT/novino-web.js"
    cat "$ROOT/tools/web_head.js" >> "$EXPORT/novino-web.js"
else
    cp "$ROOT/tools/web_head.js" "$EXPORT/novino-web.js"
fi

# Pack (BOM-safe pieces, volume split, Godot 4.7.2 MEMFS/heap/audio patches, audio worklet bridge, Brotli) and publish with shared piece pool.
if [ "$MOBILE" -eq 1 ]; then
    if [ -n "$VOLUMES" ]; then
        node "$WEB_TOOLS/pack.mjs" "$EXPORT" --mobile --volumes "$VOLUMES"
    else
        node "$WEB_TOOLS/pack.mjs" "$EXPORT" --mobile
    fi
    node "$WEB_TOOLS/publish.mjs" "$EXPORT" "$SITE" --days 30 --shared
else
    if [ -n "$VOLUMES" ]; then
        node "$WEB_TOOLS/pack.mjs" "$EXPORT" --volumes "$VOLUMES"
    else
        node "$WEB_TOOLS/pack.mjs" "$EXPORT"
    fi
    node "$WEB_TOOLS/publish.mjs" "$EXPORT" "$SITE" --days 30 --shared
fi

echo "Published Novino browser build in $SITE"
if [ "$BUILD_ONLY" -eq 1 ]; then
    echo "Serve locally with: sh tools/web.sh --serve-only --out $OUT --port $PORT"
    exit 0
fi
exec node "$WEB_TOOLS/serve.mjs" "$SITE" --host 127.0.0.1 --port "$PORT"
