#!/bin/bash
# heavy.sh COMMAND ARGS...   one heavy job (a drawing Godot, an export, a Chrome) of Novino at a time on this machine.
# It waits for the shared lock and for 1500 MB, makes the job the first one the kernel would stop, and stops it itself
# when less than 450 MB are left for 3 s. On 2027-01-02 a Chrome with 5 GB of graphics memory took four agents down instead.
set -u
exec 9>>"$HOME/novino-web/heavy.lock"
flock 9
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
