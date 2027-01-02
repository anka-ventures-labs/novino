#!/bin/sh
# cost_pair.sh OLDLANE NEWLANE VIEW[,VIEW] ROUNDS [more words for cost_place.gd, such as --middle]
# Runs ON the machine that measures. Two lanes that `tools/mac.sh sync` has made there draw the same views, one waiting while the other draws, under the one
# drawing lock. Prints for each view the median time of a picture in both, and new less old with half of the rounds in brackets.
#   ssh HOST 'sh -s' -- OLDLANE NEWLANE lagoon-pier,s1-plaza 8 --middle < tools/cost_pair.sh
#   ssh HOST 'LIST=evening_views sh -s' -- OLDLANE NEWLANE haiau-west-rain 8 --middle < tools/cost_pair.sh     another list of views in tests/
set -eu
old=$1; new=$2; views=$3; rounds=$4; shift 4
lanes=$HOME/novino-run/lanes
for lane in "$old" "$new"; do
    cd "$lanes/$lane"
    for one in ../../base/data/*; do name=${one##*/}; [ -e "data/$name" ] || ln -s "../../../base/data/$name" "data/$name"; done
    for one in ../../base/assets/*; do name=${one##*/}; [ -e "assets/$name" ] || ln -s "../../../base/assets/$name" "assets/$name"; done
    [ -e .godot/imported ] || ln -s ../../../base/godot/imported .godot/imported
done
# The old game gets the same list of views.
list=${LIST:-switch_views}.json
cmp -s "$lanes/$new/tests/$list" "$lanes/$old/tests/$list" || cp "$lanes/$new/tests/$list" "$lanes/$old/tests/"
lock=/tmp/novino-draw.lock; n=0
while ! mkdir "$lock" 2>/dev/null; do
    [ ! -L "$lock" ] || { echo "Refusing linked lock $lock" >&2; exit 1; }
    kill -0 "$(cat $lock/pid 2>/dev/null || echo 0)" 2>/dev/null || { rm -f "$lock/pid"; rmdir "$lock" 2>/dev/null || true; continue; }
    n=$((n + 1)); [ $n -lt 900 ] || { echo "Somebody else has been drawing for half an hour." >&2; exit 1; }
    sleep 2
done
echo $$ > "$lock/pid"
screen=""; work=$(mktemp -d)
trap 'rm -f "$lock/pid"; rmdir "$lock"; [ -z "$screen" ] || kill "$screen"' EXIT
godot="/Applications/Godot 4.7.2.app/Contents/MacOS/Godot"; awake="caffeinate -dims"
if [ "$(uname)" = Linux ]; then
    awake=""; godot=$HOME/novino-run/godot/Godot_v4.7.2-stable_linux.x86_64
    Xvfb -displayfd 3 -screen 0 2560x1440x24 -nolisten tcp 3>"$work/screen" 2>/dev/null &
    screen=$!; sleep 2; DISPLAY=:$(cat "$work/screen"); export DISPLAY
fi
printf old > "$work/turn"
one() { cd "$lanes/$1"; OUT=$work $awake "$godot" --audio-driver Dummy --path . --script res://tests/cost_place.gd -- --views "res://tests/$list" --view "$views" --off nothing_too --rounds "$rounds" --turn "$work/turn" --me "$2" --other "$3" $4 > "$work/$2.log" 2>&1; }
one "$old" old new "$*" & a=$!
one "$new" new old "$*" & b=$!
code=0; wait $a || code=1; wait $b || code=1
for who in old new; do echo "== $who"; grep -aE "^(cost|all)|SCRIPT ERROR|SHADER ERROR|^ERROR" "$work/$who.log" || true; done
python3 -c '
import json,sys
def rows(f):
    at=None; out={}
    for l in open(f,errors="ignore"):
        if l.startswith("cost ") and ", window" in l: at=l[5:].split(",")[0]
        if l.startswith("all "): out[at]=json.loads(l[4:])["nothing"]
    return out
a,b=(rows(sys.argv[1]+"/"+w+".log") for w in ("old","new"))
for v in a:
    if v not in b: continue
    d=sorted(y-x for x,y in zip(a[v],b[v])); m=lambda r: sorted(r)[len(r)//2]
    print("%-22s old %6.2f ms  new %6.2f ms  new less old %+6.2f [%+.2f to %+.2f]"%(v,m(a[v]),m(b[v]),m(d),d[len(d)//4],d[-1-len(d)//4]))
' "$work"
echo "logs in $work"; exit $code
