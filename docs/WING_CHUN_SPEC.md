# Wing Chun · Motion spec

[ARCHITECTURE_PLAN.md](ARCHITECTURE_PLAN.md) §3.4. Steps 1 to 3 and then 4 to 12, both 2026-12-31.

**State.** The poses are baked by Atum's `fighting/` at `aa4beac8`, measured on the `m01` body and seen as still pictures. They are in the arena. The suite that covers
them is written and has not run yet, and nobody has played them. The checklist at the end says what each step still lacks.

| File in `research/wing_chun/` | What it is |
| --- | --- |
| `sources.json` | 21 videos: link, maker, date, fps, angles, seconds studied, what was seen |
| `tracks/*.json` | 2D joints per frame for the windows that were measured. No picture or video |
| `reduce.py` → `measures/*.measure.json` | Phase times, 60 fps frame numbers, joints in shoulder heights, median and spread |
| `wing_chun.json` | 13 moves plus contact, beats, feel, spacing, receives, flags |
| `runtime.py` | Writes `game/data/novino/forms/wing_chun.json`, in the shape of Atum's own books: wrist rolls, rules, energies, blend times and two more clips |
| `verify_poses.py` | Checks all of the above |

```sh
python3 research/wing_chun/reduce.py                    # rebuild measures from tracks
python3 research/wing_chun/verify_poses.py              # must print PASS
python3 research/wing_chun/verify_poses.py --report     # contact point of each strike
python3 research/wing_chun/verify_poses.py --selftest   # 17 planted faults, each caught by its own rule
python3 research/wing_chun/runtime.py                   # write the book that the game loads. --check fails if it is stale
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
| `wc_pak_chop` | `C_perfect`, after M3 | `wc_pak_chop` (outside line) or `wc_tan_chop` (inside), by the side the punch comes from | .19 · .20 · 1.04 and 1.00 | 30 · 1.4 · 0 | `arm_slapped` or `arm_wedged` |
| `wc_short_elbows` | `LLH`, after M3 | `wc_elbow_in`, then `wc_elbow_across` | .17 · .18 · .75, then .19 · .21 · .76 | 34 · 0, then 34 · 1.2 | Veil's `fold`, then `buckle` |
| `wc_stop_kick` | `H_sprint`, after M3 | `wc_stop_kick`, running, or from 1.15 m on | .20 · .19 · 1.32 | 20 · 0.9 · 0, interrupts | `stopped` |
| `wc_chain_punches` | `LLLH`, after M4 | `wc_chain_l` and `wc_chain_r`, L R L R L | .13 · .11 · .88 | 12 each | `chain_driven` → `rock` |
| `wc_one_inch` | `E_full`, after M4 | `wc_inch` | .28 · .42 · .72 | 60 · 2.6 · 9.5 m/s | `blasted` → knockback |

`L` is LMB, `H` is Heavy, `C` is counter, `E` is finish. The longest unlocked match wins: `LLLH`, then `LLH`, then `LH`. `wc_guard` is the idle once Wing Chun is known.

**Ripple:** fifth chain punch, both chops, second elbow, one-inch. Nothing on chain punches 1 to 4, the first elbow or the stop-kick. The five punches share one hit-stop (`hitstop_group: wc_chain`).

**Targets:** upper chest, collar and shoulder line, upper arm, thigh and hip crease. The checker rejects throat and knee for a defender 6% shorter or taller.

## Where this differs from the plan

1. **Chain distance is 0.88 m**, the plan seeds 0.994 and 1.012 and the first poses had 0.80. The hips go 5 cm further forward and the arm is longer, so the fist reaches a baked chest without a lunge.
2. **`feel` zone is `body` or `side`, never `head`.** The plan has `head` for chain punches and elbows. The brief forbids the throat, and the poses land on the chest and collar.
3. **`chain_driven` is one clip for all five punches.** `steps` in the book says where in it each punch begins, and the host lets it run on. The fifth punch is its own blow, `wc_chain_5`, with weight 1.7, and sends at 4.3 m/s, which is 1.2 m.
4. **`arm_wedged` is a clip of its own.** Tan Sao opens the arm outward, and `arm_slapped` drops it across the body.
5. **LMB LMB LMB R is three punches and then five.** The plan counts five in all. The first three have landed by the time R is known.

## On the body

`tests/test_arena.gd -- --only books,bodies1,bodies2,bodies3,bodies4`: the player against fifteen bodies, from the smallest to the tallest and the roundest, and five rivals'
own blows against the player, all as the game draws them at the instant of contact. *Deep* is how far hand, forearm, foot, bat or stick is inside the other body, minus
is a gap. *Neck* is the least distance to the skin and collar of neck or head; hair does not count. Allowed are −6 to 14 cm, 26 for the sweep, and more than 5 cm.

| Blow | Spacing, m | Deep on the player's own body, cm | Least and most deep of all fifteen | Least neck of all |
| --- | --- | --- | --- | --- |
| `wc_chain_l`, `wc_chain_r` | 0.88 | 1.9, 3.6 | −3.6 to 3.6, −0.8 to 6.9 | 18.8, 19.6 |
| `wc_pak_chop` | 1.04 | 5.7 | 2.4 to 13.3 | 13.5 |
| `wc_tan_chop` | 1.00 | 8.3 | 4.5 to 11.3 | 8.1 |
| `wc_elbow_in`, `wc_elbow_across` | 0.75, 0.76 | 2.8, 2.7 | 0.2 to 6.5, 0.4 to 6.6 | 7.9, 14.0 |
| `wc_stop_kick` | 1.32 | 9.5 | −0.5 to 13.3 | 35.3 |
| `wc_inch` | 0.72 | 9.1 | 4.2 to 12.4 | 17.7 |
| `bat_swing_r`, `bat_swing_l` | 1.40, 1.24 | 8.6, 4.0 | 3.0 to 9.9, 1.9 to 5.5 | 26.9, 26.0 |
| `bat_heavy`, `bat_check` | 1.24, 0.80 | 7.6, 8.4 | 1.7 to 10.3, 2.0 to 12.9 | 10.2, 20.0 |
| `stick_thrust`, `stick_knock`, `stick_sweep` | 1.70, 1.55, 1.70 | 6.1, 5.4, 20.5 | 0.9 to 9.4, −0.6 to 9.2, 13.8 to 21.5 | 17.6, 9.2, 71.1 |

The tightest of the rivals' own is the short elbow of `chu_tam` on the taller player: 5.4 cm short, where 6 are allowed. How a blow finds the height of a body is in
[MOTION.md](MOTION.md#fighters). Atum's `jab`, `cross` and `hook` are not ours and are not held to these limits.

The five open points of the first draft are closed: `lr`/`rr` turn the hand, the bake has 60 pictures a second and one exactly on the contact, blend times are in
`blend_s`, and `stand` is unchanged.

## What the pictures show

Still pictures from `--look --strips`, seven instants from the first movement to rest, side and front, and hands from near by. All on `m01`.

- **Fists.** Closed on both hands. The chain punch and the one-inch are upright with the thumb across the fingers. Good.
- **Chain punch.** On the middle line, elbows down, the returning hand under the new one. It reads as Wing Chun and not as a jab.
- **Pak Sao and chop.** The front hand slaps the arm while the other goes out flat, palm down, little finger first. The fingers are a little spread and droop, so the edge is softer than it should be.
- **Tan Sao.** The palm clearly looks up as the forearm wedges.
- **Elbows.** Up, over and down, and he folds. The second one is flat and level with the upper chest.
- **Stop-kick.** Knee first, then the sole to the hip crease, trunk back, hands up. It lands at the upper edge of the target, close to the belt.
- **One-inch.** Fist held before the breastbone, no visible wind-up, a few centimetres of travel. The other leaves the ground and skids on his heels. The best of the set.
- **The rear leg** no longer half kneels. That was no fault of the poses: everybody's hips were played 9 cm too low, see [MOTION.md](MOTION.md#fighters).

## How far to trust it

- One camera gives no depth. Forward and up are measured; sideways comes from front views of the chain punch, chop and guard. Side-to-side paths of the elbows, kick and one-inch are authored.
- The receives are authored. Partners' reactions were watched, not measured.
- Body scale is exact only where feet are in frame; elsewhere about 10%.
- No slow-motion clip was found for the chop, elbows or stop-kick. Three clips were seen only on a coarse strip or at teaching pace and gave no numbers; `use` in `sources.json` says which.
- The kick's height is authored. The clips are at shin, thigh and waist; the game's is thigh and hip crease.
- The checker uses the real Rocketbox m01 joint positions and Veil's interpolation, but no mesh. It cannot see a sleeve, a bent wrist or two bodies overlapping.
- No Veil v25 table, study file or CMU take was copied. `stand`, the field names and the feel scale come from `veil:people/fight.gd`.

## Checklist, Steps 4 to 12

A tick means it was run and seen. *Written* means that a test exists in `tests/test_arena.gd` and has not run.

- [x] **4 · Contact.** All 15 clips bake. By Atum's code that is 60 pictures a second and one on the contact. Pictures at contact show the arm at full reach. Written: `books` checks both.
- [x] **5 · Spacing.** Measured on the body, table above. Written back to `spacing_est` and `beats[2]`.
- [ ] **6 · Beats.** `verify_poses.py` holds `beats[0]` to the contact. Written: `styles` wants the first four of five punches within 4 cm. A retreating man and one against a wall are not covered.
- [ ] **7 · Feel.** One-inch 2.4 is the heaviest, chain 0.6, fifth 1.7. Written: one stop of the clock over the five. Nobody has judged the weights by hand.
- [ ] **8 · Receives.** Pairs seen together as pictures. Nobody reacts before the touch. `blasted` was lengthened to 1.6 s so that he skids for as long as he travels. Not seen live.
- [ ] **9 · Bones.** No bone sheets were made. Atum has no `bones.gd` yet. The strips show the skinned bodies from the side instead.
- [ ] **10 · Sheets.** Strips show seven chosen instants, not 10 pictures a second, and one distance. Nothing is approved from them.
- [ ] **11 · Suites.** Written: bouts in all four rooms, and `faults`, which breaks books, a blend, a frame rate and three palms and wants each noticed. No replay on the same ticks yet, and the one-inch only on open ground.
- [ ] **12 · Live.** Nobody has played it.

### Acceptance of §3.4

| | Must hold | Today |
| --- | --- | --- |
| 1 | Steps 1 to 10 have artefacts | **No.** 9 is missing, 10 is partial. Pictures stay outside Git |
| 2 | `beats` equal the baked contact within 1/60 s | **By construction**, the bake puts a picture on `contact`. Test written, not run |
| 3 | The limb ends within 3 cm of the zone, defender ±6 % | **No.** Poses pass for ±6 % on joints. On skin, one size only: chain, Tan and elbows are within 3.2 cm; Pak chop, kick and one-inch are 7 to 10 cm deep |
| 4 | Root distance within 4 cm over five punches, retreating and at a wall | **Open.** Test written for one who stands |
| 5 | Ripple on the fifth, on each counter and on the one-inch, none on 1 to 4 | **Set in the weights.** Atum's ring begins at about 1.45. Not seen live |
| 6 | One-inch into bench, wall, second man and open ground, and the body gets up | **Open.** Open ground written, the rest not |
| 7 | A 4-on-1 replay gives the same contacts on the same ticks twice | **Open.** Not written |
| 8 | A person has played it and said so in writing | **Open** |
