# Novino M0.7 runtime core

These are place rules and data for the host to bind. P0 does not start a campaign,
spawn the cast or run pursuit. The scripts require no autoload.

## Rendering text

Create one `preload("res://place/loc.gd").new()` after staging. Retain the UI
key or inline pair and arguments, then redraw with `t(key, vars, keys.cap)` or
`pick(pair, vars, keys.cap)` on `changed(lang)`. Call `pick` per cell for
bilingual lists. Only a switch between `en` and `vi` emits. The host persists
that preference separately from campaign state.

`set_player_name(value)` returns false and preserves the last name on invalid
input. Phong is the default. The limit is 12 Vietnamese letters and internal
spaces, including decomposed vowels counted as one letter. Pass numeric VND
as `amount` or `fine`. Grouping uses commas in English and dots in Vietnamese.
Units belong to the template. Missing variables remain visible. Only original
template caps are resolved after substitutions. `[E]`, `[F]`, `[Esc]` request
`use`, `ride`, `skip` respectively and retain brackets. `{heavy}` requests
`heavy` and inserts the plain cap. An empty or absent binding leaves the token.

## Receiving blows

Assign a **fresh** `preload("res://place/bears.gd").new()` to each
`body.bears` before physics, including drivers, pooled actors and restores.
Use `struck(blow)` once per actor per swing across both collision layers.
Direct `hit()` bypasses the rule. Atum supplies the physical impulse and
get-up. Novino adds a pain response, fall or surrender and never calls
`die()`. Gameplay estimates are 35/80/110 J or 0.5/2.5/12 m/s of car push
divided by actor mass. `reaction` latches `surrender_curb` until `body.reset()`
calls `new_life()`. On `surrendered` remove the actor from combat and queue a
bark, then seat them after `stood_up`. Presentation belongs to the host.

## Reading game/data/novino

- Anchors, zones, posts and cast are keyed by stable id. `at` and polygon
  vertices are [x, z] metres east and south of 20.9945 N, 105.94775 E.
  Use town footing for Y. `measured` denotes map geometry, `from_hanoi`
  a copied position or public model, and `estimated` a gameplay choice.
  Source applies to child values unless overridden. All role assignments
  and uses of locations are fictional.
- Coordinates use the map box and Atum town projection. Checked against
  map buildings, water, pools, corrected Vincom outline, sites and Hải Âu
  plots. S1 Basketball Court 4 is M4. The Vinschool secondary entrance is
  on the mapped service drive. Gates, café, fountain, pier, dates and BQL
  posts are interaction targets. Validate approaches and collisions in the
  built town. District polygons cover activity areas only.
- `crowd` indexes the public summer Rocketbox models by `person` in
  `assets/people/crowd.json`. For combat, `walker` names
  `assets/walkers/rocketbox/{m01,f01}.glb.bin` with `clips.res`.
  `boarding` is relative to `assets/people` and `driver` to its `rocketbox`
  folder. Only the crowd set is resident in the light checkout. Add the
  walker and player packs at the engine integration gate. Never pass the
  boarding rig to Body. The optional `atum_humans_id` uses Hanoi visitor
  aliases only. Resolve it like `place/life.gd` from the local absolute
  `ATUM_HUMANS` library when available, otherwise use the public stand-in.
- Pass heat rules, including `max_stars`, to the pinned Pursuit. For witnessed offences use
  the highest matching event's stars and seconds, capped at three stars.
  No witness means no alert. Apply the `hung.friend` multiplier once to
  base cooling and filter posts by `remove_if`. The village follows Đa Tốn
  alleys 339/43 and 339/47. Two metres is a design width. Enforce the
  buggy exclusion in both routing and steering. Cooling requires lost
  identification.
- Life hours are local decimal hours, start inclusive and end exclusive.
  Grant the allowance once through M0. Cap BQL fines at pocket cash.
  The detailing fee follows the probation notice. Look up gifts across
  both café and gift price tables. Check pay, prices and schedules in play.

## Offline verification

Run from the repository root. The P0 project seed does not select Jolt.
The default physics backend threw the test rig off the floor. Use this
isolated Godot 4.7.2 project until the host selects Jolt for combat.

```sh
python3 tools/ocp1.py check
python3 engine.py
python3 tools/stage_story.py && python3 tests/check_story.py --staged
tmp=$(mktemp -d /tmp/novino-core.XXXXXX)
mkdir "$tmp/game"
ln -s "$PWD/game/addons" "$tmp/game/addons"
ln -s "$PWD/game/place" "$tmp/game/place"
printf 'config_version=5\n[physics]\n3d/physics_engine="Jolt Physics"\n' > "$tmp/game/project.godot"
HOME="$tmp" godot --headless --no-header --path game --script "$PWD/tests/test_loc.gd"
HOME="$tmp" godot --headless --no-header --path "$tmp/game" --fixed-fps 60 --script "$PWD/tests/test_bears.gd"
```

Verified 39 anchors, 20 cast entries, 55 UI keys and all 17 missions.
Faults in anchor, cast and money bindings were rejected. The real Atum Body
with a synthetic humanoid, clear floor and generated get-up clip emitted
four `stood_up` signals and zero `died` signals across 50 and 90 km/h impacts,
a 112 J head hit and interrupted recovery. No town, imports or private assets
were used. These rules stay in Novino because they encode its story, language
and non-lethal tone. Consider upstream reuse if a second place needs them.
