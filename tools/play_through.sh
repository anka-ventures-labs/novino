#!/bin/sh
# One fresh process per leg. See docs/PLAYTHROUGH.md for the order.
set -eu
cd "$(dirname "$0")/.."
slot=${1:?give the campaign a slot name}
leg=${2:?give the next leg}
case "$slot" in *[!a-zA-Z0-9_-]*) echo "Use a short slot name without spaces" >&2; exit 2 ;; esac
case "$leg" in
    school) set -- --stop go_brighton ;;
    court) set -- --continue --expect go_brighton --stop banners ;;
    van) set -- --continue --expect swap_four --stop race_tu ;;
    race) set -- --continue --expect race_tu --stop brawl_vinuni ;;
    chase) set -- --continue --expect brawl_vinuni --stop raid_saobien ;;
    bands) set -- --continue --expect raid_saobien --stop clear_bridge --mark ;;
    decoy) set -- --continue --expect clear_bridge --decoy --stop escort_van --skip ;;
    tea) set -- --continue --load --expect clear_bridge --stop escort_van ;;
    beach) set -- --continue --expect escort_van --stop confront_khanh --mark ;;
    broadcast) set -- --continue --expect confront_khanh --ending broadcast ;;
    pier_clean|deal) set -- --continue --load --expect confront_khanh --ending "$leg" --skip ;;
    *) echo "Unknown leg $leg" >&2; exit 2 ;;
esac
export NOVINO_LIMIT=${NOVINO_LIMIT:-560}
sh tools/mac.sh test tests/play_through.gd --fixed-fps 60 -- --play --parts driving --no-poses --slot "$slot" "$@"
