# Wing Chun · Motion spec

Steps 1 to 3 of [ARCHITECTURE_PLAN.md](ARCHITECTURE_PLAN.md) §3.4 (M0, Lane O). Written 2026-12-31.

**State.** Poses are authored and pass the geometry checks. They are not baked, not measured on the baked rig, and nobody has seen them move. Steps 4 to 12 are open, checklist below.

| File in `research/wing_chun/` | What it is |
| --- | --- |
| `sources.json` | 21 videos: link, maker, date, fps, angles, seconds studied, what was seen |
| `tracks/*.json` | 2D joints per frame for the windows that were measured. No picture or video |
| `reduce.py` → `measures/*.measure.json` | Phase times, 60 fps frame numbers, joints in shoulder heights, median and spread |
| `wing_chun.json` | 13 moves plus contact, beats, feel, spacing, receives, flags. Goes to `addons/anka_world/fighting/forms/wing_chun.json` |
| `verify_poses.py` | Checks all of the above |

```sh
python3 research/wing_chun/reduce.py                    # rebuild measures from tracks
python3 research/wing_chun/verify_poses.py              # must print PASS
python3 research/wing_chun/verify_poses.py --report     # contact point of each strike
python3 research/wing_chun/verify_poses.py --selftest   # 17 planted faults, each caught by its own rule
```

## What the clips show

- **Guard.** Lead wrist about 0.37 of shoulder height in front of the neck and 0.08 below it. Rear wrist about 0.22 in front and 0.13 below. Both on the middle line, elbows down, weight on the back leg.
- **Chain punch.** The shoulders stay almost square. The returning hand drops first and passes 0.07 to 0.10 of shoulder height *under* the new punch. The whole exchange is arm, not trunk.
- **Chop.** The hand folds to the opposite shoulder with a high elbow, then the shoulder carries it out flat. In the drills the bridge hand lands first and the chop is out about 0.4 s later. In the game both land within two frames, which is the plan's choice.
- **Elbows.** Kap jarn goes back, up beside the ear, over and down onto the collar. Paai jaang stays flat and is carried by the hips. In kap jarn the shoulder line turns right through, more than the plan's "small waist turn".
- **Stop-kick.** Knee first, then the shin goes out in 0.16 to 0.20 s in four of five kicks. Trunk a little back, standing knee bent, and the foot comes down in front.
- **One-inch punch.** In the clearest clip the body starts about 0.1 s before the fist. Both timed punches reach full arm 0.33 s after the first movement. The shoulder supplies more than half of the fist's travel.

## Measured time against game time

Seconds from release to contact, and from first movement to contact. Game times are the plan's start numbers; the clips are teaching pace, so the game is faster on purpose. **Only the chain punch matches the clips as filmed.**

| Technique | Video, release → contact (median, range) | Video, first move → contact | Game contact | Timed repetitions |
| --- | --- | --- | --- | --- |
| Chain punch | 0.134 (0.134 to 0.167) | 0.20 | 0.13 | 3 |
| Chop | 0.200 (0.134 to 0.375) | 0.33 | 0.19 | 5 |
| Short elbows | 0.233 (0.167 to 0.400) | 0.48 | 0.17, 0.19 | 4 |
| Stop-kick | 0.167 (0.160 to 0.300) | 0.36 | 0.20 | 5 |
| One-inch | 0.217 (0.167 to 0.266) | 0.33 | 0.28, with 0.12 of stillness first | 2 |

Picking an event by eye is good to about one source frame, 33 to 42 ms.

## Input map

Keys and unlocks are those of `story/moves.json`; the checker compares them.

| `moves.json` | Keys, unlock | Forms | Contact · recovery · distance | Harm · stun · send | Receive |
| --- | --- | --- | --- | --- | --- |
| `wc_pak_chop` | `C_perfect`, after M3 | `wc_pak_chop` (outside line) or `wc_tan_chop` (inside), by the side the punch comes from | .19 · .20 · .95 | 30 · 1.4 · 0 | `arm_slapped` → `reel_left`/`reel_right` |
| `wc_short_elbows` | `LLH`, after M3 | `wc_elbow_in`, then `wc_elbow_across` | .17 · .18 · .78, then .19 · .21 · .78 | 34 · 0, then 34 · 1.2 | Veil's `fold`, then `buckle` |
| `wc_stop_kick` | `H_sprint`, after M3 | `wc_stop_kick`, foe approaching at 1.2 to 1.9 m | .20 · .19 · 1.15 | 20 · 0.9 · 0, interrupts | `stopped` |
| `wc_chain_punches` | `LLLH`, after M4 | `wc_chain_l` and `wc_chain_r`, L R L R L | .13 · .11 · .80 | 12 each | `chain_driven` → `rock` |
| `wc_one_inch` | `E_full`, after M4 | `wc_inch` | .28 · .42 · .72 | 60 · 2.6 · 9.5 m/s | `blasted` → knockback |

`L` is LMB, `H` is Heavy, `C` is counter, `E` is finish. The longest unlocked match wins: `LLLH`, then `LLH`, then `LH`. `wc_guard` is the idle once Wing Chun is known.

**Ripple:** fifth chain punch, both chops, second elbow, one-inch. Nothing on chain punches 1 to 4, the first elbow or the stop-kick. The five punches share one hit-stop (`hitstop_group: wc_chain`).

**Targets:** upper chest, collar and shoulder line, upper arm, thigh and hip crease. The checker rejects throat and knee for a defender 6% shorter or taller.

## Where this differs from the plan

1. **Chain distance is 0.80 m, the plan seeds 0.994 and 1.012.** The clips show no lunge. With arms of 0.557 m a square punch reaches a chest at 0.80 m. At 0.994 m the hips must lunge a further 0.19 m on every punch. Step 5 decides.
2. **`feel` zone is `body` or `side`, never `head`.** The plan has `head` for chain punches and elbows. The brief forbids the throat, and the poses land on the chest and collar.
3. **`chain_driven` is one clip for all five punches.** Start it on punch 1 and do not restart it. Fifth-punch weight 1.5 and the 1.2 m drive are in `sequences.wc_chain.last`.

## Open points before the first bake

1. **The pose format cannot turn a hand.** `fist` closes the fingers, but nothing rolls the wrist. The upright fist, the knife-edge and the palm-up tan are therefore *not* in the poses. They are written in `hands` as text. The importer needs a wrist roll per hand, or these will read as ordinary punches and slaps.
2. **Bake at 60 fps.** Veil bakes at 30. Contacts at .17, .19 and .28 fall between those frames, so the baked peak would be short.
3. **Blend time.** Veil blends 0.09 to 0.115 s into an attack. That would cover almost all of the 0.12 s still beat of `wc_inch`. Use 0.05 s or less there, and about 0.05 s for the first chain punch. Punch to punch needs almost none, since each starts where the last one is.
4. **New receives need a short blend.** Veil gives 0.05 to 0.074 s only to names in its own tables. Add `chain_driven`, `arm_slapped`, `stopped` and `blasted`.
5. **Keep `stand`.** It is Veil's `STAND`, and the receives leave fields out on purpose. Every key of the Wing Chun man's own moves is written in full, so his guard does not depend on it.

## How far to trust it

- One camera gives no depth. Forward and up are measured; sideways comes from front views of the chain punch, chop and guard. Side-to-side paths of the elbows, kick and one-inch are authored.
- The receives are authored. Partners' reactions were watched, not measured.
- Body scale is exact only where feet are in frame; elsewhere about 10%.
- No slow-motion clip was found for the chop, elbows or stop-kick. Three clips were seen only on a coarse strip or at teaching pace and gave no numbers; `use` in `sources.json` says which.
- The kick's height is authored. The clips are at shin, thigh and waist; the game's is thigh and hip crease.
- The checker uses the real Rocketbox m01 joint positions and Veil's interpolation, but no mesh. It cannot see a sleeve, a bent wrist or two bodies overlapping.
- No Veil v25 table, study file or CMU take was copied. `stand`, the field names and the feel scale come from `veil:people/fight.gd`.

## Checklist, Steps 4 to 12

- [ ] **4 · Contact.** Import the JSON (triples to Vector3), bake all 13 on Rocketbox at 60 fps. Confirm full extension falls on `contact`.
- [ ] **5 · Spacing.** Run `tools/fighting/measure.gd`. Write `spacing`, replace `spacing_est` and `beats[2]`. Look first at chain (0.80), then one-inch (0.72).
- [ ] **6 · Beats.** Test: `beats[0]` equals the baked contact within 1/60 s. Five punches hold root distance within 4 cm against a retreating man and one against a wall.
- [ ] **7 · Feel.** Play the weights next to jab .75, cross 1.1, hook 1.7. One-inch (2.4) must be the heaviest. Exactly one hit-stop over the five punches.
- [ ] **8 · Receives.** Play each pair together. He must not react before the touch. `blasted` hands over to knockback at 0.62 s with both feet in the air.
- [ ] **9 · Bones.** `bones.gd` and `bones.py` for each move. Look for elbows off the middle line, floating heels, the planted foot sliding, and wrists.
- [ ] **10 · Sheets.** `sheet.py` at 10 fps, attacker and defender, at 1.2, 2.2 and 3.4 m. This is what gets approved. 10 fps can skip a contact, so add the contact frame itself.
- [ ] **11 · Suites.** `flow`, `brawls`, `revision`, no `SKIP`, each new test seen failing first. Add the 4-on-1 replay run twice, and one-inch into bench, wall, second attacker and open ground.
- [ ] **12 · Live.** A person plays `--spar --duel`, then `--spar --court`, camera shake at 0% and 60%, and writes down who and which build.
