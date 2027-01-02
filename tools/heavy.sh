#!/bin/bash
# heavy.sh COMMAND ARGS...   one heavy job (a drawing Godot, an export, a Chrome) of Novino at a time on this machine.
# It waits for the shared lock and for 1500 MB, makes the job the first one the kernel would stop, and stops it itself
# when less than 450 MB are left for 3 s. On 2027-01-02 a Chrome with 5 GB of graphics memory took four agents down instead.
#
#   HEAVY_FIRST=1 heavy.sh ...    goes before everybody who has no such mark. Only for the lane that others wait for.
set -u
line="$HOME/novino-web/heavy.first"; mkdir -p "$line"
first=${HEAVY_FIRST:-}; unset HEAVY_FIRST
[ -z "$first" ] || : > "$line/$$"
others() {          # whether somebody with the mark still waits; marks of the dead are taken away
    local mark pid
    for mark in "$line"/*; do
        pid=${mark##*/}
        [ -e "$mark" ] || continue
        if kill -0 "$pid" 2>/dev/null; then return 0; fi
        rm -f -- "$mark"
    done
    return 1
}
exec 9>>"$HOME/novino-web/heavy.lock"
trap '[ -z "$first" ] || rm -f -- "$line/$$"' EXIT
while :; do
    flock 9
    if [ -n "$first" ]; then rm -f -- "$line/$$"; break; fi
    others || break
    flock -u 9; sleep 2
done
"$HOME/tools/wait-memory.sh" || exit $?
setsid choom -n 1000 -- "$@" 9>&- &
job=$!
stop() { kill -TERM -- "-$job" 2>/dev/null; sleep 2; kill -KILL -- "-$job" 2>/dev/null; }
trap "stop; exit 143" TERM INT HUP
low=0
while kill -0 "$job" 2>/dev/null; do
    free=$(awk "\$1==\"MemAvailable:\" {print int(\$2/1024)}" /proc/meminfo)
    if (( free < 450 )); then low=$((low+1)); else low=0; fi
    if (( low >= 6 )); then
        echo "heavy.sh: stopped, only $free MB were left. The job took too much memory; make it smaller, do not just repeat it." >&2
        stop; wait "$job" 2>/dev/null; exit 137
    fi
    sleep 0.5
done
wait "$job"; code=$?
# Nothing of the job may live on after it, or it would hold memory without the lock.
kill -KILL -- "-$job" 2>/dev/null
exit $code
