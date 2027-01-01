# Novino campaign and BQL runtime

These are host-facing rules. Nothing starts a campaign, drives a guard or
opens a screen on its own. Stage the story before play. The P0 addon pin
stays intact. Story reports `ready == false` without Journey. Heat can run
alone and selects native Pursuit whenever that script is present.

## Host loop

```gdscript
var story = preload("res://place/story.gd").new(loc)
# Start only when story.ready. Keep one Loc, one Story and one Heat per save.
var heat = preload("res://place/heat.gd").new(story)
# In an unpaused frame, before testing objectives
story.position = Vector2(player.global_position.x, player.global_position.z)
story.trip.step(dt, 0.0, true)
heat.tick(dt, identified, story.outfit, story.position, hiding, story.line.facts)
story.look()
```

The single Trip starts at 07:20 on day 1, from Nam's opening line. It has
no road pay or needs. Ignore the battery gauge. Trip owns integer VND.
M0 pays the initial allowance from life.json once. Use `loc.format_vnd`
for grouped amounts. Charge the detailing fee separately when the player
pays it, checking `has cash N` first. Conduct starts at the draft HUD's 100.
Set `loc.player_name`, `story.hair` and `story.outfit` from the menu.

### Mission events

The adapter configures native Line once with 17 ordered stops. Use
`story.current_step()` for available guidance and `story.line.current_stop()`
for its mission, only while the step is nonempty. Stop dictionaries retain
title, why, stinger, rewards and scene ids. Steps retain marks and text.
Pass pairs to `loc.pick` on redraw. A language change never reloads Line.

- Call `story.set_fact(id)` on successful gameplay events, including exact
  dotted fight, boss and race names. Check its boolean result. Raw
  `line.set_fact` and `line.apply(["fact ..."])` bypass event/route checks.
  For the opening Evo200 ride report `m0.rode` at the gate. For the speaker
  van report `m15.escorted` at the lagoon gate. The host verifies the ride
  and occupants. Story checks the active step and distance at that moment.
- Choose one of `hung_tea` and `tu_decoy` at M14. Tea sets `hung.friend`.
  Choose one of `finale.broadcast`, `finale.pier_clean` and `finale.deal`
  at M16. The first successful choice persists even before the next look.
- Use `increment("m5.banners")` and `increment("m6.smashed")` once per
  distinct target. Call `start_talk(id)` for the active conversation.
  `learn_move(id)` checks unlock and cash, then charges once on success.
- Open only items in `story.acquired`. On reader inspection call
  `inspect_artifact(id)`. Only the first successful inspection applies
  the item's gives. The ride, Act I start, Đức's defeat, M10 start, the
  opened trunk and the print-shop win supply mandatory items before use.
  Other pickups can use `story.line.apply(["artifact chu_tam_receipt"])`.
- Use `available(kind, id)` at entry for a class or job. Hours include the
  opening time and exclude closing. The host checks place and mini-game
  success, then calls `complete_activity(kind, id, tips)` once, even if
  closing time passed. Use `class` or `job` and a life.json key. Counts,
  numbered facts, attendance and pay continue after the story stop. Three
  classes set `probation.attended`. English/Art multiplies tips only.
- Line predicates use exact heat and day, minimum count, conduct and cash,
  town X,Z distance, inspected artifacts, learned moves and completed talks.
  `hour 7.75-8.75` supports decimal windows, including overnight ones.
  `perform` handles give/take cash, artifact, begin, fact, scene, stinger,
  card, epilogue, conduct delta, hours and unlock. Take caps at cash.

### Presentations and saves

Poll `story.presentation()`. An empty dictionary means gameplay can run.
For a nonempty result, pause gameplay and capture its `token` when opening
the screen. Pass **that same token** to `story.finish(token)` on normal
completion or confirmed double-press skip. A stale token returns false.
Poll again after dismissal. Do not call raw `line.look()` or `line.tick()`.

| Kind | Presentation |
| --- | --- |
| scene, talk | `story.dialogue(id)` gives bilingual rows. Opening rows 0–2 precede the ride and 3–7 follow it. Act IV plays the pier confrontation and then the selected resolution. |
| stinger | Use `story.line.stop_by_id(id).stinger`. Dismissal applies the payout and exposes the card. |
| card | Use the same stop and its rewards. Closing releases the queued begin and any start scene. |
| epilogue | Choose a photo from `story.scenes.epilogue_photo_variants` using relationship state, then play `story.dialogue(id)` for the bus east. |

Write both snapshots together via Keep, e.g.
`keep.write("auto", {"story": story.snapshot(), "heat": heat.snapshot(), "now_s": now_s})`.
Restore story, then heat, then resume the saved simulation clock and present
the queue head. Language stays in settings. Keep preserves Vector2 and the
nested dictionaries. The queue saves presentation boundaries, not playheads.
The host owns cinematic timing, relationship state, vehicles and actor state.

## BQL

Call `report_offence(event_id, at, witnessed, outfit, now_s)` with town
Vector3 and monotonically increasing **simulation seconds**. Resume that
clock on load so a wreck window spans saves. The return value is the new
level. A false witness leaves existing heat and counters untouched.

Use offence.json group.event keys or their unique event suffixes. Select
the applicable witness tier, e.g. rivals.fight or rivals.guard_or_boulevard.
Report `smash_car` for damage and `wreck_car` once per newly wrecked car.
Three witnessed wrecks in a rolling 60 seconds trigger wreck_spree. Use
`guard_down` once per guard surrender. The second in a chase triggers
guards_down. Direct aggregate ids are for already classified events.
A bound Story receives the level and campus Conduct change. Signals
`conduct_changed(delta)` and `campus_warning(event_id)` are for presentation.

- `zone_at(pos)` returns the zone with id or an empty dictionary. Check
  `allows_buggy(pos)` on route samples and proposed steering positions.
  The 2 m village alley excludes buggies and cools at ×6.
- `active_posts(facts)` returns ids into `heat.posts`. Chú Hùng's favour
  drops south_gate and multiplies base cooling by 1.5 once.
- Feed identification from sight plus `search.evaluate(outfit, signs, blend)`
  and direct pursuit continuity. Visibility alone cannot identify a new
  outfit. The optional last tick argument defaults to `open`. Use `unseen`
  or `home` when appropriate. Village takes precedence over hidden cover.
- After `rules.grab_seconds`, call `bust(pos, story)` once. Use the returned
  kind and fine_vnd for the card. School detention uses
  `life.detention_seconds` without a fine. Both outcomes clear pursuit and
  advance Trip by half an hour. An already cold grab returns an empty result.
  There are no dedicated office anchors yet. Use `vinschool_gate` and
  `sapphire_s1_plaza` as provisional drop points.
- The current Pursuit has no save methods. Heat reads its six state fields
  directly, plus local recognition, guard and wreck counters. Replace that
  bridge when G-H1 lands and retire LocalSearch with the P2 pin.

## Isolated verification

Ran on Godot 4.7.2 using Journey and Keep at Atum ec4ab4c1 and Pursuit at
977a03b8. From the Novino root, with the other Godot lanes idle, run

```sh
python3 tools/stage_story.py && python3 tests/check_story.py --staged
tmp=$(mktemp -d /tmp/novino-systems.XXXXXX)
world=/Volumes/NovinoBuild/atum-fighting/addons/anka_world
for project in game solo; do
    mkdir "$tmp/$project"
    printf 'config_version=5\n' > "$tmp/$project/project.godot"
    for part in place data story; do
        ln -s "$PWD/game/$part" "$tmp/$project/$part"
    done
done
addon="$tmp/game/addons/anka_world"
mkdir -p "$addon/stealth"
for part in journey interface; do
    ln -s "$world/$part" "$addon/$part"
done
git -C "$HOME/anka-world" show 977a03b8:addons/anka_world/stealth/pursuit.gd > "$addon/stealth/pursuit.gd"
run_novino_test() {
    if pgrep -x Godot; then return 1; fi
    HOME="$tmp" NOVINO_ALLOW_INTERNAL=1 sh tools/godot.sh --headless \
        --path "$tmp/$1" --script "$PWD/tests/$2.gd"
}
run_novino_test game test_story_runtime &&
run_novino_test game test_heat &&
run_novino_test solo test_heat
```

Six campaign walks cover both bridge routes crossed with all three endings,
Keep saves before and after rewards, a late day, repeat activities, EN/VI
and duplicate completion. Both pursuit implementations pass the same
offence, cooldown, outfit, save and capture checks. These are headless
adapter tests. Real sight rays, driving, guard steering and cinematic
playback remain host integration work.

## BQL on foot

At Brighton the guard on the bench is the target of the throw. A throw for this particular post reaches its guard even if he has followed somebody more than 32 metres away. Ordinary noises still carry 32 metres. If the patrol already has eight people, the nearest available guard takes the post. A guard on a scooter sits on it as soon as it appears.

The host adds a Guards node and calls setup(self), then tick(dt) even at zero heat.
Use sees(at) for an offence. The tick reports confirmed sight after 0.28 s
and a gap in metres. Sandbox still owns outfit identification, the continuous
grab clock, fines and detention. Patrols use the town's actual floor and walls.

Post guards stream at 90/130 m. Brighton uses the existing brighton_gate
anchor in addition to Heat's active posts. Call lure(landing) and check
lured("brighton_gate"). Take nearby(at, radius) rows with take(row), then
give_back(at, beaten) in the same order. A beaten guard rests for ten seconds.
The sandbox registers the node in main.parts for in_the_way(), connects barked
to the story bark reader and calls clear() on restore and capture.

A report starts the search. Only confirmed sight updates it. Steering and
sight run at 10 Hz, with interpolated actors. Three stars add Chú Hùng,
a cone line and a third VF 3. A scripted roadblock(points, true) replaces
the automatic line until roadblock([], false). Points can be world vectors,
[x,z] pairs or anchor ids. Vehicle routing and steering both exclude the
village. Its foot pursuit deadline comes from zones.json. The VF 3 body
is kept at setup to avoid reading it again in the middle of a chase.

A guard who gets nowhere for four seconds leaves only when the player
cannot see them. In plain sight they turn round, walk to the nearest free
spot and try again from there. On a round that spot becomes their post.

A guards' buggy is solid for feet and wheels: it keeps a box in
`footing.blocks` and lifts it while it drives itself.
[knocks.gd](../game/place/knocks.gd) reports `ram_bql` when the player drives
into one at 2.5 m/s or more, at most once in three seconds for the same
buggy. It reports `hit_pedestrian` once for each walker who is run over.
The walker falls, gets up after a few seconds and walks on.

On the MacBook, use `NOVINO_LIMIT=90 sh tools/mac.sh test tests/test_guards.gd`
with optional `-- --only NAME` for grab, parked, stuck, sight, escape, village, lure,
sapphire, haiau or ngoctrai. The last three time 3,600 ticks each including
streaming. For the three stills use
`NOVINO_LIMIT=90 sh tools/mac.sh draw out/guards tests/test_guards.gd -- --only draw`.
