# Veil's combat engine in Atum World `fighting/`, and how Novino adopts it

Owner decision **OR-24, Option 1** (2027-01-02): Veil and Novino share one combat engine, Veil's, whole and faithful. Novino only swaps the repertoire: Boxing, Muay Thai, Wing Chun and non-lethal props.

This is a design, not a patch. There is no `14-*.patch`. Atum World owns the implementation rounds (Row 14, reopened on `integrate/thirteenth-round` `a59fdadd`).

| Pinned source | Revision |
| --- | --- |
| Veil | `main` @ `5be6290` (`anka-ventures-labs/veil`) |
| Atum World | `cbe50e90` (read at `/Volumes/NovinoBuild/atum-r10`) |
| Novino | `9831ae6`, Atum pin `5561e3a2` |

**How far to trust this.** Everything below comes from reading the three trees. Nothing was run: no Godot, no test, no browser (OR-11, and this is a design lane). Line numbers marked *outline* are function start lines from a signature listing; the body was not read. Every budget in §g and §h is a target to be measured, not a measurement, unless it is quoted from Veil's `docs/WEB.md`.

## The decisions in one page

1. **Port, do not rewrite.** Veil's solver moves into `addons/anka_world/fighting/solver/` file for file, with Veil's file names, so `diff` against `veil/people/v25` stays readable. Every tuning constant moves unchanged and becomes the default.
2. **Three things are replaced, nothing is cut.** The ten `.res` actor meshes, the `atlas.gd` bind table and the `rhythm.gd` guard-motion keys stay in Veil's private tree. Each has a drop-in that feeds the same code path (§b). Veil's private build keeps loading its own through one overlay hook.
3. **The solver is opt-in per fighter.** A move with no `solve` row plays its baked clip exactly as today. `Book`, `Motions`, `Flow`, `Turns` and `Host` keep their entry points; `tests/anka_fighting.gd` and `tests/anka_fights.gd` stay green at every round.
4. **Nothing is scaled.** Veil fits a body by scaling the rig node non-uniformly. Atum forbids that. The solver runs in Veil's reference metres and converts through a measured calibration (§d). This is the one real engineering change in the port.
5. **The camera is extended, not duplicated.** Veil's cinematographer (`people/v25/camera.gd`) lands as `camera/stage.gd` and is called from the existing `"fight"` mode of `camera/view.gd`. `camera/` never preloads `fighting/`; the fight reaches it through the state dictionary it already reads.
6. **Games plug in with data and callbacks.** A move book, a prop table, a recovery policy, a foley callback and a HUD adapter. No fork of any file.
7. **Novino deletes its own host.** `game/place/fighter_host.gd` (1248 lines) and the 21-line `_look()` go; `arena.gd` and `street.gd` call `fighting/host.gd` and `camera/view.gd`.
8. **The browser is the first target.** Allocation rules, solver levels, one-draw HUD and shader warm-up are requirements of Rounds 1 to 4, and Round 5 is a dedicated pass with hard gates.

---

## a) Root-cause gap audit

Novino today runs what `docs/plans/fights.md` called the stripped static-clip extraction. Atum's `fighting/` is 4,332 lines; Veil's stack is about 12,100.

| What the player feels | Veil @ `5be6290` | Atum `fighting/` @ `cbe50e90` | Novino @ `9831ae6` | Root cause |
| --- | --- | --- | --- | --- |
| **How a strike is drawn** | Goals solved every tick: `stance.gd` shape → `contact.gd` two-bone IK with pole transport, planted feet, ball pivots, collar, body shift → four spring masses (`motion.gd:79–95`) | `motions.gd` (532) bakes key poses into an `AnimationLibrary`; clips are blended | Same clips, through its own `fighter_host.gd` | The solver was never extracted. Only tables and key poses were |
| **Where a strike lands** | Arm reaches the other body's zone point at `u = 1` (`motion.gd:252–296`); works on any height | Clip ends where it was authored; `spacing` moves the root to suit | Same; 15 body sizes checked by test, ±6% by pose | No target in the pose |
| **Moves** | 73 forms in `repertoire.BEATS` (`:21–60`), each with its own reaction | 74 clips over five books, 38 with a hit row | Those, plus its own `wing_chun.json` | Count is close. The gap is how they are drawn and chosen |
| **Choosing the next move** | `Book.choose()` (`repertoire.gd:219–265`): history, keys, distance, across, incoming, answer, finish, reply, holding | `rules` in forms JSON: clip, keys, history, knows, incoming, distance, sprint, prop, full | Same rules | Narrower context; no `across`, `reply`, `holding` |
| **Beat timing** | `BEAT .24`, `EARLY .10`, first press only; crit gives speed ×1.18, harm ×1.5, force ×1.25 | `freeflow.gd` has `BEAT`, `EARLY`, `STRING` | Same | Present. Crit outcome is thinner |
| **Freeflow leap** | From the third hit: reach 6.0 m, dash 10.6 / 11.4 / 12.3 m/s (`fight.gd:62–111`) | `_approach` steps in | Same | Not ported |
| **Clinch, throws, knees** | `partner.gd` (726): two bodies solved as one, guided throw, Verlet seed for the ragdoll, `breakfall.gd` | `grab.gd` (387) with `grappling.json` clips, no hit rows | Muay clinch knee as a clip | Pair solver not extracted |
| **Footwork into a blow** | `steps.gd` (387): approach, footfall, receive, striding, bound | `footwork.gd` (236) | Its own `footwork.gd` (198) | Partial |
| **Receiving a blow** | `stance.reaction()` (`:219–312`) + springs + `response.gd` effort and brace | `reacting/` flinch and bears, receive clips | Same | Reaction is a clip, not a solved recoil |
| **Hit-stop** | Four phases: hold, slow rate, linger, release; scaled by weight; a crowd shares one accent (`game/main.gd:2965–2988`) | `pulse` callback, host decides | `_stop = (0.02 + 0.028·weight)`, `_slow = 0.5` on the last | One number instead of a curve |
| **Slow motion** | Targets per situation: cue .58, red cue .38, catch .46, throw aim .55 / .38, finishing .39 (`main.gd` ~`2930–2952`) | `settings.slow_motion` switch | Last blow only | Not ported |
| **Impact lens** | Kick 34 ms, recoil 24% at 118 ms, settle 216 ms; zoom 4.6°·power² (`view.gd:250–271`) | `eye.gd` (38): the same curve | Uses `eye.gd` | **No gap** |
| **Fight camera** | `camera.gd` (256): side chosen before contact, crossing predicted, throw and landing framed, finisher crane and push-in, head-fit lens; `view.gd:537–603` damped centre | `camera/view.gd` `"fight"` mode (`:1049–1184`): group centre, nine yaw candidates, fit-all lens | `arena.gd:590–609`: a `boom.gd` follow, 30% toward the foe | Atum has half; **Novino uses none of it** (see below) |
| **Key light and focus** | `light.gd` (76): fill and edge lights on an actor layer, depth-of-field card | `camera/face_light.gd` for faces at night | None | Not ported |
| **Smear** | `fight.gd:2061–2094` + `streak.gd` | `streak.gd` (75): the same | Uses it | **No gap** |
| **Sound of a blow** | `foley.gd` (86): ten synthesized kinds, layered with recordings and a 63 Hz body thump (`cues.gd:90–111`, `:338–356`) | `audio/impact_kit/` stand-ins | `step_wood` and `door_shut`, "stand-ins that nobody has judged by ear" | No blow was ever in the public bank |
| **Combat HUD** | `ui/hud.gd` (2163) through `canvas_batch.gd`: tells, combo, charge, flow | `interface/gauges.gd`, `cue.gd`, `lesson_card.gd` | `ui/hud.gd` (731): style, flow 8, slot, prompts | Generic widgets only |
| **Practice** | `ui/practice.gd`: twelve rounds, endless, score, move list | `lesson.gd` (172) | `--duel/--court/--plaza/--pressure` flags | No round director |
| **Touch** | `ui/touch.gd` `FIGHT` map, swipe dodge 62 px in 190 ms, every prompt pressable | `interface/touch.gd` seats from `keys.gd` rows | Rows exist, not tuned for a fight | No flick; prompts not pressable |

**Why Novino is not using `camera/view.gd`'s fight mode.** `camera/view.gd` came into Atum with `f9f0479e` and `fighting/host.gd` with `37f2bbf6`, both on 2027-01-02. Novino's pin `5561e3a2` carries both files, and a search of `game/` finds no user of either: only `place/shoulder.gd` (`camera/shoulder.gd`) and `arena.gd` (`camera/boom.gd`). The switch step of `fights.md` §3, which says to delete `fighter_host.gd`, `footwork.gd`, `bears.gd`, `forms.gd`, `taught.gd`, `prop.gd` and `lesson.gd`, was never done. It is a missing adoption, not a defect in the mode. Round 4 does it.

---

## b) What is private, and what replaces it

`people/v25/NOTICE.txt` says to keep the folder out of public releases, and names what in it is derived from the private study. Read against the code, three things are data from that study. The rest is Veil's own combat code.

### The three that stay in Veil

| File | What is private in it | What consumes it | Drop-in, same code path |
| --- | --- | --- | --- |
| `lead`, `p024`, `p028`, `p071`, `p095` `_body.res` and `_face.res` (ten files, 0.9 and 6 to 7 MB each) | Fitted actor meshes and face data | Drawing only. The solver never reads a mesh | Any skinned body: `StandIn`, the Rocketbox walkers, Novino's cast. Veil already runs the solver on its stock characters (`people/person.gd:1015–1020`, `prepare_combat`) |
| `atlas.gd` `BIND` (`:3–131`, 128 rows) and `BUILD` (`:133–139`) | Rest positions of the study skeleton: 56 rows on Rocketbox-named bones and 72 helper joints for skin deformation; per-principal build figures | `anatomy.gd:17–53` builds the skin bind. `stance.guard()` reads three build figures for guard width | `solver/measure.gd` reads rest offsets live from the `Skeleton3D`, as `motion.gd:119–142` already does for `rest`. The guard-width figures come from measured shoulder and chest width. `anatomy.gd:22–25` already has a stock fallback, so this path exists today |
| `rhythm.gd` `KEYS` (~227 rows × 13 floats at 30 Hz, about 7.6 s) | Small guard movements fitted through the study from CMU take 14_03 | `motion.rhythm()` (`:508–517`) → `stance.guard()` (`:144–217`), channels `k[0..12]`: hip, pelvis yaw, chest, two hands, two toes | A table of the same shape and rate from one of two sources, below |

**The guard rhythm has two clean sources.** Both keep `motion.rhythm()` and `stance.guard()` untouched.

- **Re-derived (recommended).** A new `tools/fighting/rhythm.gd` in Atum, modelled on `tools/reacting/make.gd`, fits the public CMU take 14_03 onto a public Rocketbox walker and writes the 13 residual channels. CMU's data is free to use with a line of thanks (`SOURCES.md:63–64`), and Atum already ships clips made this way: the get-ups and limps in `reacting/` are CMU 140, 91 and 77, and Novino already vendors them. The result is new data made without the study.
- **Procedural.** `guard()` already adds breath (`sin(t·(3.31 + 0.7·tired))`) and bounce (`sin(t·5.1 + style)`). With no table, the 13 channels come from a handful of summed sines seeded per fighter. This is the fallback when the table is absent, and the only choice if the owner wants no mocap-derived data in the fighting module.

> **Owner's call.** My brief says no CMU mocap data goes into Novino. A re-derived table would reach Novino only inside the vendored addon, the same way the `reacting/` clips do now. If that is not wanted, choose the procedural source; Round 1 ships it either way, and the re-derived table is an additive data file.

### Everything else in `people/v25/` ships

| Files | Lines | Verdict |
| --- | --- | --- |
| `motion.gd`, `stance.gd`, `contact.gd`, `joints.gd`, `clearance.gd`, `grip.gd`, `haft.gd` | 667, 312, 653, 77, 82, 32, 164 | Ship. The solver core |
| `hands.gd`, `legs.gd`, `kicking.gd`, `entries.gd`, `finishes.gd`, `steel.gd`, `sweep.gd` | 317, 133, 242, 156, 382, 341, 143 | Ship. The move families |
| `partner.gd`, `breakfall.gd`, `drop.gd`, `carry.gd` | 726, 85, 44, 89 | Ship. Pairs, falls, carrying |
| `steps.gd`, `intercept.gd`, `defence.gd`, `watch.gd` | 387, 107, 159, 117 | Ship. Feet, answers, gaze |
| `repertoire.gd` | 288 | Ship. Its tables become the core book (§c) |
| `camera.gd`, `light.gd`, `focus.gdshader` | 256, 76, — | Ship into `camera/` (§f) |
| `foley.gd`, `ground.gd` | 86, 117 | Ship into `audio/` and `fighting/` |
| `response.gd` | 191 | Ships with one owner sign-off, below |
| `anatomy.gd` | 93 | Splits: `hit`/`tick` (`:55`, `:59`) ship; the bind builder (`:17–53`) stays with `atlas.gd` |
| `headwear.gd`, `tailor.gd` | 138, 300 | Stay in Veil. Wardrobe, not combat. Their bones (`Skirt`, `Hem`, `Sleeve`, `Cuff`, `contact.gd:442–460`) become an optional cloth list |
| `NOTICE.txt`, `CREDITS.txt` | — | Stay in Veil, rewritten to cover what is left |

**`response.gd` needs a yes from the owner.** The NOTICE says it "adapts the contractile bundle model in Atum muscle.gd and the two-layer patch solver in lamina.gd". Those two files are not in public Atum. They are the studio's own code, and the NOTICE calls the table "estimated activation, not anatomical measurements", so I see no third-party data in it. But it is code whose parent lives in the private study, and only the owner can say it may be public. It matters to the feel: `effort`, `press` and `brace` feed the pose (reach grows with effort, the chest flexes under press). If the answer is no, the fallback is three critically damped scalars with the same names and rates; the skin-deformation half (`Patch`, `:98`) is only used by the fitted meshes and stays behind the overlay in either case.

### Sound: nothing is private

I parsed `sound/cues.json` and `sound/recipe.json`: 246 recordings, 195 CC0-1.0, 32 CC-BY-3.0, 19 CC-BY-4.0, none non-commercial or share-alike. Contact foley is synthesized in code.

| Cue | Source | Licence | Action |
| --- | --- | --- | --- |
| Ten contact kinds (glance, knuckle, palm, elbow, cloth, grip, boot, body, floor, edge) | `foley.gd` `BANK`, synthesized at 24 kHz | Studio code | Port |
| Body thump, wind-up, grip, stand-ins | `cues.gd:90–111`, `:249–311`, `:323–356` | Studio code | Port |
| `hit`, `impact_body`, `swing`, `parry`, `takedown`, `body_lift`, `land`, `cloth` | Freesound recordings | CC0 | Copy into `audio/impact_kit/` with maker, link and hash in `SOURCES.md` |
| `body_fall` (one of two layers), `impact_earth`, `choose` | EFlexMusic; juskiddink, Coolshows101sound; Aiwha | CC-BY-3.0 | Copy with a credit line each, or use the CC0 layer alone |
| `knife`, `sword_draw`, `spear` | Freesound | CC0 | Veil's book only |

### The overlay

`Solver.setup()` takes three optional entries: `rhythm` (a key table), `tissue` (an object with `hit` and `tick` that writes helper joints) and `cloth` (bone names). Veil's private build passes its own `rhythm.gd`, `anatomy.gd` + `atlas.gd` and wardrobe. A public build passes nothing and gets the drop-ins. No `if private` anywhere in Atum.

---

## c) Module layout and public interface

### Files

```
addons/anka_world/
  fighting/                         Things. Needs people and reacting, as now, + Basics
    book.gd  freeflow.gd  host.gd  turns.gd  footwork.gd  grab.gd      kept, extended in place
    motions.gd  props.gd  streak.gd  eye.gd  knockback.gd  lesson.gd    kept
    hitstop.gd                      new  ← game/main.gd:2965–2988
    tempo.gd                        new  ← game/main.gd ~2930–2952
    practice.gd                     new  ← ui/practice.gd rounds + game/player/practice_ring.gd
    ground.gd                       new  ← v25/ground.gd
    solver/
      solver.gd                     ← motion.gd        clock, springs, contact, fall; the entry point
      stance.gd  contact.gd  joints.gd  clearance.gd  grip.gd  haft.gd       ← same names
      hands.gd  legs.gd  kicking.gd  entries.gd  finishes.gd  steel.gd  sweep.gd
      partner.gd  breakfall.gd  drop.gd  carry.gd
      steps.gd  intercept.gd  defence.gd  watch.gd
      response.gd                   ← response.gd Bundle only (pending sign-off)
      rig.gd                        new  the only file that touches the Skeleton3D
      measure.gd                    new  replaces anatomy.gd + atlas.gd
      rhythm.gd                     new  loads a key table, or makes one
    forms/core.json                 new  ← repertoire.gd tables
    forms/{boxing,muay_thai,wing_chun,props_nonlethal,grappling}.json    gain `solve` rows
  camera/                           Basics. Needs Basics only
    view.gd                         extended: "fight" mode calls stage.gd
    stage.gd                        new  ← v25/camera.gd
    fight_light.gd  focus.gdshader  new  ← v25/light.gd, focus.gdshader
    shock.gdshaderinc               moved down from fighting/ (see below)
  audio/
    struck.gd                       new  ← v25/foley.gd + cues.gd thump; synthesis and voices
    impact_kit/                     real recordings replace the stand-ins
  interface/
    canvas_batch.gd                 new  ← ui/canvas_batch.gd
    fight_hud.gd  practice_card.gd  new  ← ui/hud.gd combat parts, ui/practice.gd
    touch.gd                        gains a `flick` and pressable prompts
```

### The layer graph stays acyclic

`tests/circles.py` reads `preload`, `load`, `extends` and `#include`.

- `fighting → people` (`controller.gd`, `feet.gd`, `wrists.gd`) and `fighting → reacting` (`body.gd`) are the edges that exist today, with root `blow.gd`. The port adds no new module edge among Things. I checked that nothing in `people/`, `reacting/` or `weapons/` loads a file of `fighting/`; `reacting/body.gd` names it in a comment only.
- `fighting → camera, audio, interface`: Things → Basics, allowed.
- `camera`, `audio`, `interface` name nothing in `fighting`. They get the fight as plain data.
- **One move is forced.** Veil's focus shader includes the shockwave so that WebGL 2 draws both in one pass. A shader in `camera/` may not include one in `fighting/`. So `shock.gdshaderinc` moves to `camera/`, and `fighting/shock.gdshader` stays where it is and includes it from there. Its only includer today is that one shader; nothing in Novino's `game/` outside the addon names it.
- `story → fighting` as today.

New loose root files: none.

### The solver

```gdscript
const Solver := preload("res://addons/anka_world/fighting/solver/solver.gd")

var s := Solver.new()
s.setup(skeleton, {
    "figure": figure,            # the inner +Z node. Never scaled
    "names": "rocketbox",        # or "humanoid", or {canonical: actual}
    "floor_at": floor_at,        # the same callable people/feet.gd takes
    "wrists": wrists,            # a People.Wrists, so limit() runs last. Optional
    "seed": 7,                   # guard style, rhythm phase
    "girth": 1.0,                # thickness of the trunk for clearance
    "rhythm": null, "tissue": null, "cloth": [],   # the overlay
})
s.book = book
s.start(form, other_solver, {"quick": 1.0, "crit": false, "prop": ""})   # ← motion.start :161
s.step(dt)                       # writes every bone it owns. When it returns they are final
s.phase()                        # u. Exactly 1.0 at gameplay contact
s.remaining()  s.window()  s.contact_frame()
s.recoil(zone, weight, from)  s.flinch()  s.block_recoil()  s.interrupt()
s.level = Solver.FULL            # FULL, NEAR, FAR, OFF (§g)
```

Pairs use `Solver.Partner.new(a, b)` with `setup`, `sync`, `finish` (← `partner.gd:56–159`).

It is synchronous. There is no `SkeletonModifier3D`. Inside `People.Controller` it is the `perform` callable, which already runs after clip, legs, head and arms and before `wrists.limit()`. While a fighter's `engage` weight is 1 the solver owns legs, spine, arms and head; as it falls to 0 over the guard blend, the controller's own pose shows through. On a plain `Skeleton3D` with no controller, `rig.gd` calls `Wrists.limit()` itself.

Canonical bone names inside the solver are Veil's Rocketbox names, so the port stays a copy and `hits.feel` rows (`"R Hand"`, `"L Forearm"`) keep working. `rig.gd` resolves them once to bone indices through `Motions.rocketbox()` or `Motions.humanoid()`. Missing bones degrade: no `Toe0` → fixed ball offset and no toe bend; no clavicle → the collar turn goes into the upper arm; no fingers → `wrists.shape()` and `grip()`.

### The book

The forms JSON already carries Veil's rows: `contact` and `hits.next` and `hits.spacing` are `BEATS`; `hits.feel` is `EFFECT`. It gains one key per move:

```json
"solve": {
  "wc_chain_l": {"family": "hands", "like": "centre_left", "base": "jab",
                 "row": {"reach": 0.0, "rib_yaw": 0.0}},
  "wc_stop_kick": {"family": "entries", "like": "stamp", "base": "kick"}
},
"sets": {"leg": ["wc_stop_kick"], "traps": ["wc_pak_chop", "wc_tan_chop"]},
"guards": {"wing_chun": {"like": 0, "lead": [..], "rear": [..], "weight_back": 0.62}},
"zones": {"allowed": ["body", "side", "arm", "thigh"]}
```

- `family` names the file that draws it; `like` names the Veil form whose branch and number row it starts from; `row` overrides named columns of that row (the twelve `HAND` columns, `hands.gd:11–49`).
- `base` is `repertoire.BASE`: the training and save ID the form counts as, which is what `choose()` history matches on. Strings therefore carry across styles.
- `sets` adds to `LEAP`, `LEG`, `STEEL`, `TRAPS`. `zones` clamps `target_point`. `guards` replaces the four seed-picked stances with named ones.
- A move with no `solve` row plays its clip. A book with no `solve` key behaves exactly as today.
- `forms/core.json` holds Veil's 73 forms. Books are merged in order, later rows win.

A shape no Veil branch can make gets a new branch in the Atum family file. Wing Chun is Atum's style already (`forms/wing_chun.json`), so its branches belong there (Rule 1). For a form a game must keep to itself there is `Solver.families[name] = callable`.

### What a game supplies

| Hook | Form | Veil passes | Novino passes |
| --- | --- | --- | --- |
| Move book | forms JSON, merged | `core.json` + its steel | `core.json` rows it names + `boxing`, `muay_thai`, `wing_chun`, `props_nonlethal` |
| Prop and weapon classes | `props.json` rows with `class`: `blade`, `haft`, `club`, `thrown` | sword, knife, spear | bat, stick, brick, cone |
| Recovery | `bears` object | lethal | `SurrenderBears` (35 / 80 / 110 J), as now |
| Known moves | `knows` callback | its training save | `story/moves.json` unlocks |
| Foley | `cue(kind, at, weight, form)` callback → `audio/struck.gd` | its `cues.gd` bank | the impact kit |
| Effects | `landed`, `knocked` callbacks | dust, blood, sparks | dust only |
| HUD | `hud(event, data)` callback → `interface/fight_hud.gd` | its skin | bilingual skin |
| Time | `pulse` callback, or `settings.owns_time` | its `main.gd` | the host sets `Engine.time_scale` |
| Overlay | `rhythm`, `tissue`, `cloth` | private files | nothing |

### What stays working

`Host.add_fighter`, `set_style`, `step(dt, {move, pressed, held})`, the low-level contract table of the README, `Book.choose`, `Motions` baking, `Flow`, `Turns`: unchanged signatures. New behaviour sits behind `settings.solver` (default `"clips"`) and per fighter `{"solver": true}`. `freeflow.gd` takes Veil's controller (`game/player/fight.gd`) in place; its constants become a `tune` dictionary whose defaults are Veil's values.

---

## d) Fitting any body without scaling it

**What Veil does.** `_rig.scale = (scale·wide, scale, scale·wide)`, with `scale = height / 1.81` for a man or `/ 1.74` for a woman. Every goal in `stance.gd` is then in "the fighter's own fitted metres", the unscaled reference body. `Book.spacing()` (`repertoire.gd:211`) corrects root distance by `clamp(0.76·a + 0.24·b, 0.918, 1.065)`.

**What Atum requires.** `one-person.md`: nothing may be scaled, because physics shakes a scaled body; `feet.step()` takes the figure's transform without scale.

**The change: solve in reference space.** `measure.gd` reads the rest pose once:

| Measure | From |
| --- | --- |
| `stature` | Head rest height plus a fixed crown allowance |
| `leg` | Thigh + calf lengths; `hip_h` the hip joint height |
| `arm` | Upper arm + forearm; `hand` the wrist-to-knuckle length |
| `half_shoulder`, `half_hip` | Lateral rest offsets of the upper arms and thighs |
| `ball` | Foot to `Toe0` offset, or a default |
| `trunk` | Hip to neck |

From these: `s = stature / 1.81` (or 1.74), `k_leg = leg / (s·leg_ref)`, `k_arm = arm / (s·arm_ref)`, `k_wide = half_shoulder / (s·shoulder_ref)`. The reference lengths are those of the Rocketbox body Veil's numbers were tuned on, read from that public rig.

- Goals are converted on the way out: pelvis and root-relative positions × `s`; a hand goal is taken about its shoulder and × `s·k_arm`; a foot goal about its hip and × `s·k_leg`; lateral offsets × `k_wide`. A punch that was at 97% of full reach is at 97% on every body.
- IK runs on the body's true bone lengths. Rotations need no conversion.
- The strike target at `u = 1` is the other body's measured zone point in world space, so height differences are solved, not tabled.
- `spacing()` keeps Veil's formula and clamp, with `scale·wide` replaced by `s·k_arm` for the striker and `s` for the other.
- Constants that are lengths (`.098·scale` floor clamp, `(0, −.091, .135)` ball pivot, `contact.gd:336–461`) are × `s`, with the pivot taken from `ball` when the rig has it.
- `girth` and `k_wide` size the trunk for `clearance.gd`, which Veil got from `wide`.

**Wrists (OR-08).** Veil's `joints.wrist()` (`:37`) limits the wrist inside the solve. `People.Wrists.limit()` still runs last and is the authority. Grips and fist shapes go through `wrists.grip()` and `shape()` when the rig has a `Wrists`.

**Feet on floor, kerbs and stairs (OR-13).** Veil plants a foot by locking a world anchor and clamping to one floor height. The port keeps the lock and the ball pivot and changes the height source:

- Each plant samples `floor_at` under heel and ball, the way `feet._flat` and `_whole` do, and stores height and slope with the anchor.
- The pelvis drops by the deeper foot, bounded by `joints.MAX_LEG`.
- A step in `steps.gd` that would cross a rise above the controller's step limit shortens or turns, and the host's `clear` callback vetoes a leap over an edge.
- On disengage the solver hands its foot transforms to `feet.reset()` so the walk planter resumes without a pop.

The exact calls into `feet.gd` are for Round 1 to settle against the file; I read its signatures, not its body.

**Gate.** On `StandIn`, a Rocketbox walker and a plain humanoid at 1.55, 1.70 and 1.92 m: striking joint within 3 cm of the zone at `u = 1`; a planted sole moves under 5 mm in world space; every wrist inside `wrists.angles()` limits on every tick of every form; no node scale anywhere; the same on a 15 cm kerb and a stair flight.

---

## e) Wing Chun, and Novino's non-lethal repertoire

Veil's repertoire already holds Wing Chun shapes: a vertical-fist centreline pair whose "elbows stay inside the ribs", a threading palm, a wrist trap, a deflect-and-strike, an inside elbow and a thigh kick. Most of Novino's Wing Chun is therefore new rows on existing branches. Timings are Novino's own from `docs/WING_CHUN_SPEC.md` (measured from 21 videos), not Veil's.

### Wing Chun

| Novino move | Starts from Veil's | Family | What the row changes | Contact · recovery · spacing |
| --- | --- | --- | --- | --- |
| `wc_guard` | guard style, `stance.gd:7–24` | stance | A fifth named guard: lead wrist 0.37 of shoulder height ahead of the neck and 0.08 below, rear 0.22 ahead and 0.13 below, both on the middle line, elbows down, weight back | — |
| `wc_chain_l`, `wc_chain_r` | `centre_left`, `centre_right` | hands | Waist and rib-yaw columns near zero (shoulders stay square); passing arc set so the returning hand goes 0.07 to 0.10 under the new punch | .13 · .11 · .88 |
| `wc_chain_5` | `centre_right` | hands | Follow-through and weight 1.7; sends 4.3 m/s | .13 · .11 · .88 |
| `wc_pak_chop` | `parry` + new `chop` branch | defence + hands | Lead hand slaps the arm across (outside line); rear hand folds to the far shoulder with a high elbow and goes out flat, palm down, little finger first, along `contact.edge_line` (`:192`) | .19 · .20 · 1.04 |
| `wc_tan_chop` | `thread_palm` + `chop` | defence + hands | Palm-up forearm wedges the arm outward (inside line) | .19 · .20 · 1.00 |
| `wc_elbow_in` | `short_elbow` | hands | Kap jarn: elbow-height and drop columns raised so it goes back, up beside the ear, over and down onto the collar; more shoulder turn | .17 · .18 · .75 |
| `wc_elbow_across` | `elbow` | hands | Paai jaang: flat at upper-chest height, carried by the hips | .19 · .21 · .76 |
| `wc_stop_kick` | `stamp` (`entries.gd:61`) | entries | Knee first, shin out in 0.16 to 0.20 s, trunk a little back, foot comes down in front; target thigh and hip crease; `interrupts` through `intercept.gd` | .20 · .19 · 1.32 |
| `wc_inch` | `rib` + `motion.load_up` (`:329`) | hands, new `inch` branch | Fist held at the breastbone, 0.12 s still (`stance.hold`, `:134–142`), body starts 0.1 s before the fist, `body_shift` gives more than half the travel; weight 2.4, sends 9.5 m/s | .28 · .42 · .72 |

Receives: `chain_driven` → Veil's `rock` solved once and held through the five (one `hitstop` group, `wc_chain`, so the string has a single stop of the clock); `arm_slapped` and `arm_wedged` → `RECEIVED` `opened` and `bound_arm` through `defence.gd`; `stopped` → `fold` with no travel; `blasted` → `lifted` into `knockback.gd`.

Two new branches are real work: `chop` and `inch`. Everything else is a row.

### Boxing and Muay Thai

| Style | Veil forms used as they are |
| --- | --- |
| Boxing | `jab`, `cross`, `hook`, `rib`, `rising`, `overhand`, `short_hook`, `low_cross`, `shovel`, `high_guard`, and the slips (`REACTION` `slip_left`, `slip_right`) |
| Muay Thai | `kick` (teep), `sickle` (roundhouse), `sweep_low`, `knee`, `catch_knee`, `switch_knee`, `elbow`, `turning_elbow`, `clinch` with a two-hands-behind-the-neck row in `partner.gd` (`CLINCH 1.02`) |
| Any | `hip_throw`, `reap`, `leg_turn`, ending in a breakfall |

Novino's book does not name `slash`, `stab`, `cut`, `thrust`, `twin` or the six steel finishers, so they cannot be chosen.

### Props

Each prop takes a class, and the class picks Veil's weapon solver.

| Prop | Class | Veil solver | Forms |
| --- | --- | --- | --- |
| Bat (0.83 m, 0.9 kg) | `club` | `steel.gd` guard, bar, check, offhand, with no edge | `bat_swing_r` ← `cut`, `bat_swing_l` ← `return_cut`, `bat_heavy` ← `cleave`, `bat_check` ← `hilt_turn`, `bat_block` ← `steel.bar` |
| Stick (1.58 m, 0.7 kg) | `haft` | `haft.gd`, two hands on the pole | `stick_thrust` ← `thrust`, `stick_knock` ← `shaft`, `stick_sweep` ← the sweep of `crescent_drop`, `bat_check` ← `pole_check` |
| Brick (1.6 kg) | `thrown` | `hands.gd` release-phase column on `overhand` | throw at 9 m/s as `props.gd` has it; the other side may catch it (`weapon_catch.gd`, window .49 s) |
| Cone (new row; about 0.46 m and 1.4 kg, **a stand-in to be measured**) | `club` + `thrown` | as bat and brick, light | swing ← `hammer`, throw staggers and does little harm, held up it blocks |

A prop is bound to the hand through `grip.gd` and `wrists.grip()`. `zones.allowed` keeps every prop off the head, throat and knee. Energies stay the book's, and `SurrenderBears` decides who gives up.

### Three styles

- `1`, `2`, `3` and one touch button. A switch is taken at the next recovery through the input buffer's tail (`fight.gd:597–625`), never mid-blow.
- The switch swaps the active rules and the named guard. The guard changes as a goal blend over 0.18 s; no clip is involved.
- A string survives the switch because history is matched on `base`: jab, cross, switch, chain punch is one string while each press comes within `STRING` 0.9 s.
- The HUD's style colours stay Novino's (`ff6b57`, `b48cff`, `35d6bb`).

### Unlocks

`story/moves.json` has ten rows. Its keys differ from Veil's letters only by name, and the loader maps them: `R` → `H`, `F` → `G`. Suffixes become conditions that the rules already know.

| Row | Keys | Becomes | Unlock |
| --- | --- | --- | --- |
| `boxing_12hook` | `LLL` | keys `LLL` → `jab`, `cross`, `hook` | intro |
| `boxing_slip` | `C` | counter → slip and reply (`REPLY .95`) | intro |
| `muay_clinch_knee` | `FR` | `G` then `H` in the clinch → `knee` | after M2, 150,000 ₫ |
| `muay_low_sweep` | `HH` | → `sweep_low` | after M2 |
| `muay_elbow` | `LH` | → `elbow` | after M2 |
| `wingchun_pak_chop` | `C_perfect` | counter inside `PERFECT .30` → pak or tan by the incoming side | after M3, 250,000 ₫ |
| `wingchun_short_elbows` | `LLH` | → `wc_elbow_in`, `wc_elbow_across` | after M3 |
| `wingchun_stop_kick` | `H_sprint` | heavy while sprinting, or from 1.15 m | after M3, 200,000 ₫ |
| `wingchun_chain_punches` | `LLLH` | → five chain punches | after M4, 350,000 ₫ |
| `wingchun_one_inch` | `E_full` | finish with the bar at `FULL` 8 | after M4, 400,000 ₫ |

The longest unlocked match wins, as now. Veil's timing applies unchanged to all of it: the beat window, the crit, the leap from the third hit, the charge to eight, the three-second cool-down. Teaching runs through `lesson.gd` and `interface/lesson_card.gd`, with Chú Tám's lines from `moves.json` word for word.

---

## f) Camera, hit-stop, sound and the practice screen

### Camera: `view.gd` learns what `camera.gd` knows

`camera/stage.gd` is Veil's `people/v25/camera.gd`, pure arithmetic on positions. `view.gd` `_update_fight` (`:1049–1184`) calls it when the mode spec has `"stage": true`. Without the key the mode behaves as today.

| Veil | Lines | Lands in | Enters as |
| --- | --- | --- | --- |
| Score a side: silhouettes apart, travel, walls | `camera.gd:48–79` | `stage.score`, merged with `view.gd`'s existing bystander and wall terms | — |
| Predict the crossing of two bodies | `:83–101` | `stage.crossing` | `fight.pair` |
| Choose the side before contact: 15 candidates in 0.172 rad steps | `:103–142` | `stage.choose`; candidates become a mode setting beside `FIGHT_YAW_CANDIDATES` | `fight.beat` |
| Frame a throw and its landing; finisher crane, air, wide, hold, push-in | `:144–227` | `stage.frame` | `fight.finish`, `fight.landing` |
| Head-fit lens | `:229–256` | `stage.space` | `fight.heads` |
| Damped centre on the brawl | `view.gd:537–603` | `view.gd` fight centre | `opponents` (exists) |
| Follow-through pan (`.072`, limit `.315`) | `view.gd:384–498` | `view.gd` | `fight.beat.dir` |
| Incoming attacker, clear shoulder | `view.gd:503`, `:517` | `view.gd` | `fight.incoming` |
| Impact lens | `view.gd:250–271` | already `fighting/eye.gd` | `eye_fx` (exists) |
| Jolt, punch, knock | `view.gd:317–328` | already `view.gd:609–623` | — |

`state.fight` is one dictionary the host owns and refills each step; the camera only reads it. Its fields are numbers and vectors: form class, `u`, seconds to contact, weight, last, direction; two roots and two heads; landing point; finish kind and the room it has (`repertoire.ROOM`, `:14–17`).

`camera/fight_light.gd` is `light.gd`: a cool fill and a warm edge light, range 10.5 m, no shadows, on an actor layer, with `update(camera, at, stage, weight, alert)`. The layer is a setting; Veil uses bit 19, and Atum has bit 18 for warm-up and bit 21 for the face light. The depth-of-field card is skipped on phones, as in Veil.

### Hit-stop and slow motion, as Veil has them

`fighting/hitstop.gd`, stepped in real time:

```
power   = smoothstep(0.65, 2.1, weight)
hold    = 0.062 if last else lerp(0.025, 0.057, power)      # the clock stands
rate    = 0.26  if last else lerp(0.70, 0.27, power)        # then runs this slow
linger  = 0.115 if last else 0.042 · power
release = 0.31  if last else lerp(0.076, 0.173, power)      # and eases back to 1
```

Several impacts in one tick share one accent, and a book may name a `hitstop` group so that a string does too. `fighting/tempo.gd` holds the situational targets: cue .58, red cue .38, catch .46, throw aim .55 and .38, finishing .39. The speed of the world is the lesser of the two. `settings.slow_motion` switches `tempo` off; hit-stop has its own switch.

### Sound

`audio/struck.gd` builds the ten kinds once, while the loading screen is up, from rows of six numbers (tail, noise decay, body frequency, skin snap, chest, fabric), and plays them from a small pool of voices on a bus the game names. It knows nothing of fights. `fighting/` picks the kind from the form's striking joint and zone (← `foley.strike_kind`) and layers it as `cues.strike` does: synthesized contact, a recording, and the body thump under heavy blows. Wind-up, grip and slam follow `cues.gd:323–356`. Novino's `HEARD` table is deleted.

### HUD and practice, in English and Vietnamese

`interface/canvas_batch.gd` draws rects, fades, triangles, polygons, diamonds, circles, arcs and lines into one triangle array a frame. `interface/fight_hud.gd` draws through it:

| Widget | From Veil | Fed by |
| --- | --- | --- |
| Tell over an attacker: gold to counter, red to dodge | `hud.gd:366` | `prompt` |
| Combo count and beat flash | ~`:717–749` | `landed`, crit |
| Charge bar to eight, with the finisher cue when full | ~`:717–749`, `:1719–1749` | `flow`, `full` |
| Key or touch cap for the next taught move | `:845` | `keys.cap()` |
| Style badge, prop slot | Novino's own | `set_style`, `set_slot` |

`interface/practice_card.gd` lists rounds from rows; `fighting/practice.gd` spawns and scores them (`practice.gd:68`, `:91`).

| Round | Veil | Novino |
| --- | --- | --- |
| gauntlet, duel, finish, brawl, surround, pressure | yes | yes |
| disarm | a blade | a bat |
| bolts | crossbows | thrown bricks and cones: dodge or catch |
| knife, sword, spear | yes | bat, stick |
| patrol | yes | no |

Every word goes through `interface/loc.gd`. No widget holds a string or assumes a width: Vietnamese runs longer and stacks diacritics, so each label is measured, as `lesson_card.fits()` does, and Round 3's test draws every key in both languages at 844×390.

### Touch

Veil's fight layout is nine seats with a swipe to dodge. Atum's `touch.gd` seats rows by `main` (1), `near` (3), `far` (5), `side` (3) and `top` (5).

| Action | Seat | Gesture | Shown |
| --- | --- | --- | --- |
| Move and aim | left stick | `move` | always |
| Look | free right area | `look` | always |
| Strike, on the beat | `main` | `tap` | always |
| Heavy | `near` | `tap` | always |
| Counter; hold to guard | `near` | `tap`, down and up | always |
| Dodge | `near`, and a flick anywhere on the look area | `tap`; **new `flick`**: 62 px in under 190 ms | always |
| Grab, throw from the trap | `far` | `tap` | when someone is in reach |
| Finish | `far` | `tap` | when the bar is full or someone is off balance |
| Pick up, use, throw the prop | `far` | `tap`, `hold` to aim | when there is one |
| Style | `top` | `tap` cycles | always, small |

Four buttons and a stick are on the glass in a neutral fight; the rest appear through `show_state("fight", now)` only when they do something. Tells are pressable: a tap on a gold ring counters that attacker (Veil: every prompt is a button). `touch.gd` needs two additions, the `flick` and a way for the HUD to register a prompt's rectangle as a button; both are data, and neither makes `interface/` name `fighting/`.

---

## g) Performance and WebGL 2

Novino is a browser game first. These are rules for every round, not a late pass.

**No garbage in a step.** Vectors, bases and transforms are values and cost nothing. These allocate and are forbidden in `step()` and below: `{}` and `[]` literals, string building, `StringName` from a string, lambdas, `bind`. So: forms are resolved to an index and a family callable in `start()`; bones are indices; book rows are parsed at load into packed arrays; the `stance` shape is one object per fighter, reset in place as Veil does (`stance.gd:81–132`); `state.fight` is refilled, never rebuilt.

**Four levels of solve.**

| Level | Who | What runs |
| --- | --- | --- |
| `FULL` | The player, the current target, anyone within a beat of a contact. At most three | Everything |
| `NEAR` | The ring around the player | Goals and springs every second tick; feet stay locked; no clearance, no response |
| `FAR` | Brawlers in the background | The baked guard clip through `Motions`; only a recoil impulse on a hit |
| `OFF` | Off screen or beyond 25 m | Nothing |

The host sets the level. A fighter is raised to `FULL` one beat before he strikes or is struck, so no contact is ever drawn at a lower level.

**Draws.** The fight HUD is one batched array plus its text. All smears share one mesh. Contact shadows are one MultiMesh (`ground.gd`). In Compatibility every extra light redraws what it touches, so the two key lights are masked to the actor layer and light only the fighters in frame. Shockwave, grade and focus are one full-screen pass.

**Samplers, of 11 allowed.** Smear 0. Shock 1 (screen). Focus with shock and grade 2 (screen, depth). Contact shadow 0. `tests/shader_pictures.py` covers them once they are in `addons/`.

**No pause for a shader.** `fighting/` lists every material it can show: smear, shock and focus, hit flash, contact shadow, the skin and prop materials under two extra lights. `display/rehearsal.gd` draws the list on its warm layer while the loading screen is up.

**Sound.** The ten kinds are built before play, never on a blow. At 24 kHz mono, ten kinds of under half a second are under 1 MB.

**Even pace.** `interface/pace.gd` may hold a phone at 30. The shortest hold (25 ms) is then less than a frame, so hit-stop counts real time and always holds at least one drawn frame; Round 5 checks that a string still reads at 30.

**Today's cost, for scale.** The README gives 12.5 to 14.3, 147 to 172 and 313 to 322 µs per fighter per step for the clip path. Nobody has measured Veil's solver per fighter. Round 1 measures it natively and in Chrome before any budget is fixed.

---

## h) Rounds and gates

Every round: branch from Atum `main`, new tests seen failing first, cost measured on the target machine, one independent review, one pull request per mergeable outcome (Rule 5). Godot runs on `acer-aspire` first, then the MacBook. Never on the Mac mini.

### Round 1 · The solver stands on any body

- `rig.gd`, `measure.gd`, `rhythm.gd` (procedural source); port `solver.gd`, `stance.gd`, `contact.gd`, `joints.gd`, `clearance.gd`, `grip.gd`, `hands.gd`, `legs.gd`, `kicking.gd`; `forms/core.json`; `solve` rows for `boxing.json`; `settings.solver`.
- **Gate.** The §d gate on three rigs at three heights, floor, kerb and stairs. New `tests/anka_solver.gd` with faults planted for each rule. Old suites green with the solver off and on. Cost per fighter at each level, native and Chrome. No growth in object count over 600 steps.

### Round 2 · The whole repertoire, pairs, and the feel

- `entries.gd`, `finishes.gd`, `steel.gd`, `haft.gd`, `sweep.gd`, `partner.gd`, `breakfall.gd`, `drop.gd`, `carry.gd`, `steps.gd`, `intercept.gd`, `defence.gd`, `watch.gd`, `response.gd`; `freeflow.gd` takes `fight.gd`'s controller; `hitstop.gd`, `tempo.gd`; melee turn rules into `turns.gd`; the re-derived rhythm table if approved.
- **Gate: parity with Veil.** A scripted four-on-one is recorded in Veil at `5be6290` on a stock Rocketbox actor (bone transforms per tick, contacts, clock speed) and replayed through Atum's solver on the same rig at `s = 1`. Contacts on the same ticks; bones within 1 mm and 0.5°; clock speed equal. Veil then runs on Atum's solver behind a switch, and someone who knows Veil plays both.

### Round 3 · Camera, light, sound, HUD, practice, touch

- `camera/stage.gd` and the `view.gd` extension, `fight_light.gd`, `focus.gdshader`, the `shock.gdshaderinc` move; `audio/struck.gd` and the real impact kit with `SOURCES.md` rows; `canvas_batch.gd`, `fight_hud.gd`, `practice_card.gd`, `practice.gd`; `flick` and pressable prompts.
- **Gate.** `tests/circles.py`, `shader_pictures.py`, `shader_places.py` green. Camera replay: the chosen side and lens match Veil's on the Round 2 recording. HUD at 844×390 in both languages with nothing clipped. HUD draws counted. Foley judged by ear by a person, in writing.

### Round 4 · Novino and Veil adopt it

- **Novino.** Pin the round. `solve` rows for Wing Chun, Muay Thai and props; `chop` and `inch` branches; the cone row. Delete `fighter_host.gd`, `footwork.gd`, `bears.gd`, `forms.gd`, `taught.gd`, `prop.gd`, `lesson.gd` and `_look()`; `arena.gd` and `street.gd` call `host.gd` and `view.gd`. `ui/hud.gd` becomes a skin over `fight_hud.gd`. Practice rounds. `moves.json` unlocks. Update `WING_CHUN_SPEC.md`, `PLAYABLE_ARENA.md`, `MOTION.md`.
- **Veil.** Delete the ported files from `people/v25/`; keep the overlay files and a NOTICE that covers only them.
- **Gate.** `tests/test_arena.gd` on fifteen bodies with the solver on: the §3.4 acceptance table of `WING_CHUN_SPEC.md`, whose rows 3 to 7 are open today. A four-on-one replay gives the same contacts twice. **The owner plays Combat Practice and says so in writing; OR-24 closes on nothing less.**

### Round 5 · Ruthless browser and mobile pass (Gemini Neon)

After adoption, on the exported build, in Chrome WebGL 2 on the GTX 1650 reference machine and on real phones. Measured as Wish 13 was: alternating old and new, four turns, zero errors. Veil's own build at `5be6290` is run beside it as the control.

| What | Target | Veil's measured reference (`docs/WEB.md`) |
| --- | --- | --- |
| Duel, 1280×720 | p95 ≤ 16.67 ms | 60 FPS budget |
| Four-on-one and brawl, 1280×720 | p95 ≤ 22.22 ms, worst ≤ 33.3 ms | practice about 45 to 46 FPS, p95 about 30.9 ms |
| Practice, 844×390 phone layout | p95 ≤ 22.22 ms, and an even 30 on a low phone | about 52 to 54 FPS, p95 22 to 30 ms |
| Fight logic and all poses, one player and eight others, in Chrome | ≤ 4.0 ms p95 | not measured in Veil |
| HUD and touch | ≤ 14 draws a frame; HUD alone ≤ 3 | 5 to 14, down from 105 to 202 |
| Draws the fight adds to the scene | ≤ 12 | — |
| `linkProgram` and `compileShader` after "ready", over a 60 s scripted practice | 0; no frame over 50 ms | warm-up under the loading screen |
| JS heap after practice | ≤ 30 MiB, slope ≤ 0.1 MiB a minute | about 26.5 to 27.8 MiB |
| WASM memory after practice | no more than the pre-adoption build | 723 MiB backing in Veil |
| Video memory the fight adds | ≤ 8 MiB | — |
| Godot object count over 600 fight frames | flat | — |

- Touch on a real iPhone and a real Android phone: every action reachable with two thumbs, a flick dodges, no button under a tell.
- Anything that misses goes back as an engine wish with a patch, in the manner of Wishes 05 to 13. Nothing is worked around in Novino if the cause is in `addons/`.

---

## Extraction map · Veil `main` @ `5be6290`

Paths are from the root of the Veil tree. *Outline* means start lines only.

**`people/v25/motion.gd` (667) → `solver/solver.gd`**

| Lines | Symbol |
| --- | --- |
| 4–18, 19–76 | constants, state |
| 79–95 | `SPRINGS`: four masses, each Hz, damping, limit |
| 96–105 | form sets |
| 119–142 | `_init`: `rest`, `ids`, guard style from the seed |
| 144, 147 | `owns`, `active` |
| 161–190 | `start`: `span = until_hit + max(.235, recovery·1.47)` |
| 192, 195 | `remaining`, `step_clock` |
| 211, 216, 224 | `separate`, `interrupt`, `meet` |
| 236–250, 252–265 | `_pick_target`, `target_point` |
| 267, 271–296, 298–318 | `commit_line`, `contact`, `margin` |
| 320, 325, 329, 333–343, 345–351 | `flinch`, `block_recoil`, `load_up`, `recoil`, `landed` |
| 353–388 | `integrate` |
| 390, 393, 396, 402, 405 | `window`, `aim_throw`, `set_phase`, `connect_hit`, `contact_frame` |
| 428–438, 441–470, 473–494, 496 | `throw_lane`, `follow_throw`, `release_fall`, `fall_frame` |
| 508–517 | `rhythm()`: reads the key table. The table itself is replaced |
| 522–554, 556–658, 660–667 | `_spot`, `perform`, `expression` |

**`people/v25/repertoire.gd` (288) → `forms/core.json` and `book.gd`**

| Lines | Symbol |
| --- | --- |
| 6, 8–11, 14–17, 20 | `FINISHES`, `ARMED`, `ROOM`, `OPENS` |
| 21–60 | `BEATS`: 73 forms, each seconds to contact, recovery, root spacing |
| 62–79 | `BASE` |
| 80, 81–85 | `RECEIVED`, `REACTION` |
| 86–89 | `LEAP`, `LEG`, `STEEL`, `TRAPS` |
| 90–136 | `EFFECT`: zone, weight, striking joint, trail |
| 137–162 | `TITLES` (become `loc` keys) |
| 166, 174, 179, 199, 208 | `finish_move`, `is_armed`, `armed_finish`, `armed`, `known` |
| 211 | `spacing` |
| 219–265 | `choose` |
| 267, 281 | `threat`, `drunken` |

**`people/v25/contact.gd` (653) → `solver/contact.gd`**

| Lines | Symbol |
| --- | --- |
| 67–159 | `chain`: two-bone IK, pole transport, rate limits |
| 161, 178, 184, 192, 199 | `curl`, `change`, `spin`, `edge_line`, `collar` |
| 209–234 | `body_shift` |
| 236–653 | `pose`: feet 336–461 (ball pivot, anchor lock, floor clamp), cloth bones 442–460 (→ optional list), arms 462–602, foregrip and spear 603–646 |

Its reads of `who.Stock.facts.hands`, `who._hand()`, `who._prop`, `who.outfit` go through `rig.gd`.

**`people/v25/stance.gd` (312) → `solver/stance.gd`**: statics and four guards 7–24 · fields 25–79 · `reset` 81–132 · `bell`, `hold`, `drive` 134–142 · `guard` 144–217 · `reaction` 219–312.

**`people/v25/hands.gd` (317) → `solver/hands.gd`**: `HAND`, 37 forms × 12 columns, 11–49 · sets 50–61 · `draw` 63–317.

**The rest of `people/v25/`** (*outline*)

| File (lines) | Symbols at | → |
| --- | --- | --- |
| `partner.gd` (726) | constants 5–17; `_init` 56, `sync` 73, `silhouette` 92, `finish` 97, `valid` 105, `setup` 159–463, `hip_turn` 465, `outside_reap` 578, `rise` 631, `recover_leg` 715 | `solver/partner.gd` |
| `steps.gd` (387) | `approach` 45, `footfall` 89, `receive` 115, `striding` 152, `bound` 159, `clear` 271, `prepare` 282, `record` 385 | `solver/steps.gd` |
| `finishes.gd` (382) | `draw` 10, `leap` 19, `side_kick` 52, `tornado` 95, `elbow` 142, armed 202–218, `armed` 315 | `solver/finishes.gd` |
| `steel.gd` (341) | `guard` 9, `winded` 25, `escort` 47, `bar` 99, `check` 131, `offhand` 164, `draw` 208 | `solver/steel.gd` |
| `kicking.gd` (242) | `plant` 11, `reach` 22, `draw` 32, `wheel` 139, `axe` 198 | `solver/kicking.gd` |
| `legs.gd` (133) | `draw` 12, `knee` 23, `sweep` 64 | `solver/legs.gd` |
| `entries.gd` (156) | `change_lead` 9, `stamp` 61, `fly` 99 | `solver/entries.gd` |
| `defence.gd` (159) | `enter` 13, `draw` 25, `read` 125 | `solver/defence.gd` |
| `joints.gd` (77) | `MAX_ARM 2.51`, `MAX_LEG 2.52`; `wrist` 37, `hold` 49, `socket` 68 | `solver/joints.gd` |
| `breakfall.gd` (85) | `balance` 12, `relax` 66, `limit` 83 | `solver/breakfall.gd` |
| `response.gd` (191) | `TABLE` 7–20, `Bundle` 28, `Patch` 98 | `solver/response.gd`, `Bundle` only |
| `watch.gd` (117) | `live` 11 | `solver/watch.gd` |
| `haft.gd` 164, `sweep.gd` 143, `intercept.gd` 107, `carry.gd` 89, `clearance.gd` 82, `drop.gd` 44, `grip.gd` 32 | whole file | same name under `solver/` |
| `ground.gd` (117) | whole file | `fighting/ground.gd` |
| `camera.gd` (256) | `reset` 28, `score` 48–79, `crossing` 83–101, `choose` 103–142, `frame` 144–227, `space` 229–256 | `camera/stage.gd` |
| `light.gd` (76), `focus.gdshader` | whole file | `camera/fight_light.gd`, `camera/focus.gdshader` |
| `foley.gd` (86) | `BANK`, voices, `strike_kind` | `audio/struck.gd`; `strike_kind` to `fighting/` |
| `anatomy.gd` (93) | `hit` 55, `tick` 59 ship; `_init` 17–53 stays | overlay |
| `atlas.gd`, `rhythm.gd`, `*.res`, `headwear.gd`, `tailor.gd` | — | **stay in Veil** |

**`game/player/fight.gd` (2125) → `fighting/freeflow.gd`, `grab.gd`, `props.gd`**

| Lines | Symbol |
| --- | --- |
| 1–20 | the controls, in words |
| 22–124 | constants: `SPACING` 40–47, blow rows 48–61, tuning 62–111, `TAUGHT` 79–88, `FEEL` 114–124 |
| 597–625 | `_press`: the input buffer and its tail |
| 628–733 | `_go`: key strings, clinch follow-ups, taught moves |
| 869 | `finish` (*outline*) |
| 954–1121 | `_swing`: target, substitution, `choose`, duration, approach |
| 1176, 1241 | `_approach`, `after_move` (*outline*) |
| 1341–1509 | `_land` |
| 1514–1535, 1539–1561, 1564–1590, 1594 | `_landing_beats`, `_impulse`, `_react`, `_drive` |
| 1691, 1741, 1831 | `counter`, `dodge`, `_counter` (*outline*) |
| 1926–2047 | `tick` |
| 2061–2094 | `_smear` (already `fighting/streak.gd`) |
| 2101–2125 | `takes`: guard strain |

Values that must arrive unchanged: `BEAT .24`, `EARLY .10`, `STRING .9`, crit ×1.18 speed, ×1.5 harm, ×1.25 force; `FREE 3`, `LEAP 6.0`, `SWIFT 16`, dash 10.6 / 11.4 / 12.3; `FULL 8`, `COOLS 3.0`; `DODGE .42`, `SAFE .34`, `DASH 5.6`; `EVADE_WINDOW .34`, `REPLY .95`, `PERFECT .30`, `GRIP_WINDOW 1.0`, `THROW_SPEED 5.17`.

**Other Veil files**

| File | Lines | → |
| --- | --- | --- |
| `game/main.gd` | `hit_pulse` 2965–2975, `_advance_impact` 2978–2988; slow-motion targets ~2930–2952 | `fighting/hitstop.gd`, `tempo.gd` |
| `game/player/view.gd` (691) | `contact` 98–104, `reset_beat` 196, `_beat_tick` 213–244, `_impact_lens` 250–271, `_light` 274–314, `jolt` 317, `punch` 323, `knock` 328, `tick` 384–498, `_incoming` 503, `_clear_shoulder` 517, `_brawl` 537–603 | `camera/view.gd` |
| `game/cues.gd` (356) | `CUES` 18–44, `thump` 90–111, `_stand_in` 249–311, `prepare_combat` 317, `wind_up` 323, `grip` 331, `strike` 338–347, `slam` 350–356 | `audio/struck.gd`, host `cue` |
| `game/player/weapon_catch.gd` (112) | `WINDOW .49` | `fighting/props.gd` |
| `game/people/melee.gd` (573), `encircle.gd` (193), `brawls.gd` (364), `knockback.gd` (344); `people/fight.gd` (555) | *not read beyond size* | `fighting/turns.gd`, `footwork.gd`, `knockback.gd` |
| `game/player/grab.gd` (293), `training.gd` (190), `practice_ring.gd` (143) | *outline* | `fighting/grab.gd`, `lesson.gd`, `practice.gd` |
| `people/person.gd` (2331) | `act` 323, `strike_frame` 442, `pair_with` 467, `reel` 533, `limb` 583, `prepare_combat` 1015–1020, `_hand` 1608, `_grip` 1617, `_place` 1631 | the `rig.gd` contract |
| `ui/hud.gd` (2163) | `tell` 366, combo and charge ~717–749, `_combat_key` 845, `_flow` 1719–1749 | `interface/fight_hud.gd` |
| `ui/practice.gd` (115) | `ROUNDS` 6–19, `score` 68, `moves` 91 | `interface/practice_card.gd`, `fighting/practice.gd` |
| `ui/canvas_batch.gd` (195) | whole file | `interface/canvas_batch.gd` |
| `ui/touch.gd` (1022) | `FIGHT` 46, `SWIPE` 58–59, flick 666–677 | `interface/touch.gd` |
| `game/web_warm.gd` (107) | whole file | pattern for `display/rehearsal.gd` |
| `docs/COMBAT_FEEL.md`, `docs/WEB.md` | — | the feel and the browser numbers to hold to |

## Open, for the owner and the coordinator

1. **Guard rhythm:** re-derive from public CMU 14_03, or procedural only? (§b)
2. **`response.gd`:** may the muscle-effort model be public? (§b)
3. **Three CC-BY-3.0 sounds:** credit them, or use the CC0 layers alone? (§b)
4. **The cone** has no measured size or weight. (§e)
5. **Not read:** Veil's enemy side (`melee.gd`, `encircle.gd`, `brawls.gd`, `people/fight.gd`) and the bodies of `partner.gd` and `steps.gd`. The lane that ports them reads them first.
