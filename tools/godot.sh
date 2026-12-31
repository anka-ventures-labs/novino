#!/bin/sh
# Standalone Godot, or --run COMMAND... to hold the same lock across a build.
set -eu
fail() { echo "Novino Godot guard: $*" >&2; exit 1; }
here=$(CDPATH= cd -P -- "$(dirname "$0")" && pwd)
lock=/tmp/novino-godot.lock
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
export GODOT
target=.
heavy=no
headless=no
path_arg=no
for arg do
    if [ "$path_arg" = yes ]; then target=$arg; path_arg=no; continue; fi
    case "$arg" in
        --) break ;;
        --path) path_arg=yes ;;
        --path=*) target=${arg#*=} ;;
        --headless) headless=yes ;;
        --run|--import|--editor|-e|--export*|--build-solutions|--movie*|--write-movie) heavy=yes ;;
    esac
done
[ "$path_arg" = no ] || fail "missing directory after --path"
case "${1:-}" in
    --version|--help|-h) [ "$#" -eq 1 ] || fail "use ${1} alone" ;;
    *) if [ "$heavy" = yes ] || [ "$headless" = no ] || [ -f "$target/project.godot" ]; then
        sh "$here/disk.sh" "$target"
    fi ;;
esac

# try.py can exec tools/try.sh again after an update. Keep the outer owner.
if [ "${1:-}" = --run ] && [ -n "${NOVINO_GODOT_OWNER:-}" ] &&
   [ -f "$lock/$NOVINO_GODOT_OWNER" ] && kill -0 "$NOVINO_GODOT_OWNER" 2>/dev/null; then
    shift
    exec "$@"
fi

# A PID-named file prevents a second stale-lock cleaner unlinking the new owner.
if ! mkdir -m 700 "$lock" 2>/dev/null; then
    [ -d "$lock" ] && [ ! -L "$lock" ] || fail "unsafe lock $lock"
    for file in "$lock"/*; do
        owner=${file##*/}
        case "$owner" in ''|*[!0-9]*) fail "lock initializing or damaged: $lock" ;; esac
        if kill -0 "$owner" 2>/dev/null || ps -p "$owner" >/dev/null 2>&1; then
            fail "another Godot run owns $lock (PID $owner)"
        fi
        unlink "$file" || fail "lock changed during recovery"
    done
    rmdir "$lock" && mkdir -m 700 "$lock" || fail "another run is starting"
fi
: > "$lock/$$"
trap 'unlink "$lock/$$" && rmdir "$lock"' EXIT
version=$("$GODOT" --version) || fail "cannot run $GODOT"
case "$version" in 4.7.2|4.7.2.*) ;; *) fail "expected Godot 4.7.2, got $version" ;; esac
case "${1:-}" in
    --version) echo "$version" ;;
    --run)
        shift
        [ "$#" -gt 0 ] || fail "missing command after --run"
        NOVINO_GODOT_OWNER=$$
        export NOVINO_GODOT_OWNER
        "$@" ;;
    *) "$GODOT" "$@" ;;
esac
