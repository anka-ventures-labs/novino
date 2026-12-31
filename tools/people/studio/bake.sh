#!/bin/sh
# Has the MacBook write down performers of the private studio, a few at a time, and brings the numbers here.
#
#   sh tools/people/studio/bake.sh /Volumes/NovinoBuild/cast32 lead p078 ...     into /Volumes/NovinoBuild/cast32/dump
#   sh tools/people/studio/bake.sh /Volumes/NovinoBuild/cast32 --hair lead ...   the hair alone
#   sh tools/people/studio/bake.sh /Volumes/NovinoBuild/cast32 --face p015 ...   all but the hair, for whom the hair is there. That takes 100 MB less
#   sh tools/people/studio/bake.sh --clean                                       removes the studio from the MacBook again
#
# Godot may not run on the Mac mini. The MacBook has little room, so it gets only the files that these people need, the results leave it at once, and it
# keeps 1 GB free or nothing is sent. The folder there, ~/novino-run/studio-cast, belongs to this script alone.
set -eu
cd "$(dirname "$0")/../../.."
host=${NOVINO_MAC:-nm-macbook}
far=novino-run/studio-cast
# Keep a receipt outside the project. Refuse to reuse or erase a folder that
# predates the receipt, has changed since the last bake or contains links.
scratch() {
    ssh -o BatchMode=yes "$host" "sh -s -- $far $1" <<'SCRATCH'
set -eu
dir=$1
action=$2
[ ! -L novino-run ] && [ ! -L "$dir" ] || { echo "Refusing linked studio folder." >&2; exit 1; }
if [ ! -e "$dir" ]; then
    [ "$action" != clean ] || exit 0
    [ "$action" = begin ] || exit 1
    mkdir -p novino-run
    mkdir "$dir"
    mkdir "$dir/app" "$dir/out"
    exit 0
fi
cd "$dir"
[ -z "$(find . -type l -print -quit)" ] || { echo "Link in studio folder." >&2; exit 1; }
receipt() { find -s . -type f ! -path './.receipt' -exec cksum {} +; }
if [ "$action" = end ]; then receipt >.receipt; exit 0; fi
if [ ! -f .receipt ] || ! receipt | cmp -s - .receipt; then
    echo "Unrecognised or changed $dir. Keep it for inspection." >&2
    exit 1
fi
if [ "$action" = clean ]; then
    find . -depth -delete
    cd ..
    rmdir studio-cast
fi
SCRATCH
}
if [ "${1:-}" = --clean ]; then scratch clean; exit; fi
work=$1; shift
app=$work/studio/restored/v34/app
[ -f "$app/people25.json" ] || { echo "No studio at $app. Run tools/people/studio/restore.py first." >&2; exit 1; }
free=$(ssh -o BatchMode=yes "$host" "df -m /System/Volumes/Data | tail -1 | awk '{print \$4}'")
[ "$free" -gt "${NOVINO_ROOM:-1300}" ] || { echo "Only $free MB are free on $host." >&2; exit 1; }
list=$(mktemp)
trap 'rm -f "$list"' EXIT
python3 tools/people/studio/needed.py "$app" "$@" > "$list"
scratch begin
rsync -a --files-from="$list" "$app/" "$host:$far/app/"
rsync -a tools/people/studio/dump.gd.in "$host:$far/app/dump.gd"
ssh -o BatchMode=yes "$host" "cd $far || exit 1
G='/Applications/Godot 4.7.2.app/Contents/MacOS/Godot'
[ -f app/.godot/done ] || { nice -n 10 \"\$G\" --headless --path app --import > import.log 2>&1; touch app/.godot/done; }
nice -n 10 \"\$G\" --headless --audio-driver Dummy --path app --script res://dump.gd -- \$PWD/out $* > dump.log 2>&1 || true; grep -E 'DUMPED|SCRIPT ERROR|Failed|ERROR' dump.log | grep -v 'motor.gdext' | sort | uniq -c | sort -rn | head -40; du -sm app; df -m /System/Volumes/Data | tail -1"
mkdir -p "$work/dump"
rsync -a --remove-source-files --include='*.studio' --include='*.hair' --exclude='*' "$host:$far/out/" "$work/dump/"
scratch end
ls -la "$work/dump"
