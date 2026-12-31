# P1 fighting handoff · 31 December 2026

Atum World local branch `feat/fighting` at `ec4ab4c11418c90b2bbc8013c2c9c9eb2546d950` in `/Volumes/NovinoBuild/atum-fighting`. The fetched base was `origin/main@bc671a37`, which includes the planned `5ab18f9d` and a mirror fix. Local checkpoint only. Merge upstream before changing Novino's pin. No change to the play tree or runtime here.

## Host adapter

All paths below are relative to Atum's `addons/anka_world/fighting/`. See its README and `tests/anka_fighting.gd` for the working adapter. Use `Book.new(southpaw=false)`, `Motions.teach(library, skeleton, hands, bone_names, book, animation_root)` and `Freeflow.new(host, book)`. Bake once per rest rig, path and stance. Use `Motions.rocketbox()` for the close Bip01 model and `Motions.humanoid()` for m01/f01. The close rig has rotated rest axes, clavicles under Neck and thighs under Spine. Keep the normalized walker for physical reactions.

- Call `tick(dt, pressed, held)` with boolean dictionaries once per physics tick. LMB/R/C/Space/F/E map to strike/heavy/counter/dodge/grab/finish. Held counter guards. Held sprint enables running recipes. Supply world-space WASD via `steer()`. Press grab twice to aim a throw, grab then heavy for a learned knee. Read `flow`, `combo.score`, `target`, `form` and `record(actor)`.
- Supply `me()`, `figure(who)` with act/pose/look_at_point, `around(at,r)` returning a live snapshot, `hostile(who)`, `eligible(who)`, `ray(from,to,mask=1)` for scenery, `clear(at,r)`, `now()` in simulation seconds, `facing(who)`, `steer()`, `knows(id)` and host-side settings. Map learned form ids knee, sweep_low and elbow to story ids muay_clinch_knee, muay_low_sweep and muay_elbow. Decide access to kick and other optional techniques in the host.
- Supply `move_fighter(who,velocity,dt)`, `landed(blow,form,on)`, `knocked(who,impulse_ns,finish)`, `noise(at,loud)`, `cue(name,at)`, `kick(at,impulse,force,finish)`, `pulse(weight,last)` and `prompt(kind,who)`. Account for each blunt hit once. Keep the standing receive separate from physical struck. Let lane movement finish before handing off to fall at knocked. The residual impulse after travel is zero.
- Share one Turns per group. Feed records to choose/lane, reserve with begin, call `warn(actor,clip,seconds,red)` and poll advance. Use `takes(actor,red)` to scale contact and deflected to cancel. The host owns the camera, HUD, bindings, actor promotion and recovery.

## Adding forms

Include `forms/*.json` in packaged exports. Book scans at construction. Later filenames win and the first matching row wins within each file. A new `wing_chun.json` needs four top-level fields.

| Field | Contract |
| --- | --- |
| moves | Unique clip id to [length_s, loop, [time_s, pose], ...]. Keys from 0 to length override STAND independently. XYZ triples in +Z model metres for hip offset, L/R wrists, lf/rf ankles and le/re elbow poles. Radians for turn, lean, twist, nod, tilt, lt, rt. Fist curl 0–1 |
| contact | Clip id to extension seconds. Give synchronized receives matching times. Other receives start on impact |
| hits | Hit id to next (seconds from start), energy, reach, spacing, feel [head/side/body, weight, limb, follow_m], receive id. Optional stuns (s), sends (m/s), aside (aim), round (radius m) |
| rules | Ordered rows like `{"when":{"clip":"heavy","keys":"LLH","knows":"wc_short_elbows","distance":[0,0.85]},"use":["wc_elbow_in","wc_elbow_across"]}`. Use a string for a single hit. Keys and history match suffixes of four inputs or clips. Distance and across use inclusive ranges. Other conditions include answer, incoming, finish, full, same, sprint and approaching |

## Verification

- Godot 4.7.2 headless printed `ANKA FIGHTING OK`. The flat 1 v 4 replay produced 19 blows including a second-fighter collision. It covered the directed jab/cross/hook, beat scoring, parry, guard, red dodge, riposte, clinch knee, throw, learned elbow, stagger and full finishes. Two scripted NPCs on a 6° grade each landed a mirrored right-hand jab. All three rigs baked 39 clips each in 166–196 ms on the final run. A temporary JSON override forcing rib instead of jab failed the string assertion and was removed.
- `python3 tests/circles.py` reported 36 modules in 3 layers, no circle or later dependency, 3 dynamic names unfollowed and 17 invented faults seen. The module only names its own files and loose blow.gd. `sh -n tests/run.sh` passed. The test is registered in things.
- Scope was focused headless verification with synthetic terrain. Still outstanding are the full engine suite, human motion review, rig-specific spacing, real collision and get-up integration, packaged export and the Novino yard. No Wing Chun assets or private study files were included.
