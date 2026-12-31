#!/bin/sh
# Has the MacBook write down performers of the private studio, a few at a time, and brings the numbers here.
#
#   sh tools/people/studio/bake.sh /Volumes/NovinoBuild/cast32 lead p078 ...     into /Volumes/NovinoBuild/cast32/dump
#   sh tools/people/studio/bake.sh /Volumes/NovinoBuild/cast32 --hair lead ...   the hair alone
#   sh tools/people/studio/bake.sh --clean                                       removes the studio from the MacBook again
#
# Godot may not run on the Mac mini. The MacBook has little room, so it gets only the files that these people need, the results leave it at once, and it
# keeps 1 GB free or nothing is sent. The folder there, ~/novino-run/studio-cast, belongs to this script alone.
set -eu
cd "$(dirname "$0")/../../.."
host=${NOVINO_MAC:-nm-macbook}
far=novino-run/studio-cast
if [ "${1:-}" = --clean ]; then ssh -o BatchMode=yes "$host" "[ ! -d $far ] || rm -r $far"; exit; fi
work=$1; shift
app=$work/studio/restored/v34/app
[ -f "$app/people25.json" ] || { echo "No studio at $app. Run tools/people/studio/restore.py first." >&2; exit 1; }
free=$(ssh -o BatchMode=yes "$host" "df -m /System/Volumes/Data | tail -1 | awk '{print \$4}'")
[ "$free" -gt "${NOVINO_ROOM:-1300}" ] || { echo "Only $free MB are free on $host." >&2; exit 1; }
list=$(mktemp)
trap 'rm -f "$list"' EXIT
python3 tools/people/studio/needed.py "$app" "$@" > "$list"
ssh -o BatchMode=yes "$host" "mkdir -p $far/app $far/out"
rsync -a --files-from="$list" "$app/" "$host:$far/app/"
rsync -a tools/people/studio/dump.gd.in "$host:$far/app/dump.gd"
ssh -o BatchMode=yes "$host" "cd $far && G='/Applications/Godot 4.7.2.app/Contents/MacOS/Godot'
[ -f app/.godot/done ] || { nice -n 10 \"\$G\" --headless --path app --import > import.log 2>&1; touch app/.godot/done; }
nice -n 10 \"\$G\" --headless --audio-driver Dummy --path app --script res://dump.gd -- \$PWD/out $* > dump.log 2>&1 || true; grep -E 'DUMPED|SCRIPT ERROR|Failed|ERROR' dump.log | grep -v 'motor.gdext' | sort | uniq -c | sort -rn | head -40; du -sm app; df -m /System/Volumes/Data | tail -1"
mkdir -p "$work/dump"
rsync -a --remove-source-files --include='*.studio' --include='*.hair' --exclude='*' "$host:$far/out/" "$work/dump/"
ls -la "$work/dump"
