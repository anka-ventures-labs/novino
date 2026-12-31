#!/bin/sh
# Usage: sh tools/disk.sh [existing target directory]
set -eu
fail() { echo "Novino disk guard: $*" >&2; exit 1; }
[ "$#" -le 1 ] || fail "expected one target directory"
volume=/Volumes/NovinoBuild
target=$(CDPATH= cd -P -- "${1:-.}" && pwd -P) || fail "cannot resolve ${1:-.}"
if [ "${NOVINO_ALLOW_INTERNAL:-}" != 1 ]; then
    case "$target" in
        "$volume"|"$volume"/*) ;;
        *) fail "$target is outside $volume. Use the external play tree or explicitly set NOVINO_ALLOW_INTERNAL=1." ;;
    esac
    [ "$(df -Pk "$target" | awk 'END {print $NF}')" = "$volume" ] ||
        fail "$target must be on the mounted $volume filesystem"
fi

reserve() {
    available=$(df -Pk "$1" | awk 'END {print $4}')
    case "$available" in ''|*[!0-9]*) fail "cannot read free space for $1" ;; esac
    [ "$available" -ge "$(($2 * 1024 * 1024))" ] ||
        fail "$1 needs at least $2 GiB free, only $available KiB available"
}
reserve / 3
if [ -d /System/Volumes/Data ]; then reserve /System/Volumes/Data 3; fi
reserve "$target" 8
echo "Novino disk guard passed for $target" >&2
