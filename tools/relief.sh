#!/bin/sh
# What stands beside each strip of wall, for the shadows that place/finish.gd has the engine draw on it: sh tools/relief.sh PLAY/game ENGINE
# PLAY/game is a dressed town (tools/town.sh), ENGINE a checkout of Atum World that has tools/fronts/beside.py. Writes game/data/beside.bin. Run it again whenever data/finish/fronts changes, or
# the game says "What stands beside the fronts was worked out for other records" and leaves the walls without.
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
play=$(cd "$1" && pwd)
engine=$(cd "$2" && pwd)
made=$(mktemp -t novino-relief)
over=$(mktemp -t novino-over)
trap 'rm -f "$made" "$over"' EXIT
cd "$engine"
python3 -m tools.fronts.beside "$play/data/finish/finish.json" "$play/data/finish/fronts" "$made"
gzip -9 -n -c "$made" > "$here/game/data/beside.bin"
ls -l "$here/game/data/beside.bin"
