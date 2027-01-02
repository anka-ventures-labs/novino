#!/bin/bash
# when_room.sh MEGABYTES COMMAND ...   waits (at most 45 minutes) until that much memory is available, then runs the command.
# For a Chrome with the whole game in it on a machine that other projects fill: heavy.sh starts at 1500 MB, which is too
# little headroom when a neighbour's job of 1.7 GB starts a minute later.
set -u
need=$1; shift
deadline=$((SECONDS + 2700))
while :; do
    free=$(awk '$1=="MemAvailable:" {print int($2/1024)}' /proc/meminfo)
    if (( free >= need )); then break; fi
    if (( SECONDS >= deadline )); then echo "when_room.sh: no $need MB within 45 minutes ($free MB now)." >&2; exit 124; fi
    sleep 5
done
echo "when_room.sh: $free MB available, starting." >&2
exec "$@"
