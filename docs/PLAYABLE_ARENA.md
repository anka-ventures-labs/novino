# Playable arenas

Boxing, Muay Thai, Wing Chun, a bat and a bamboo broom against a crowd, on Atum World's `fighting/` and Novino's HUD, menu, cards and words.
Nobody dies, nothing is saved.

**State, 31 December 2026.** The code is complete and the test suite is written, but **the suite has not passed yet**. Godot was stopped on the
Mac mini by the owner's order before the last changes could be run. [What was run](#what-was-run-and-what-was-not) has the exact line between the two.

| File | What it is |
| --- | --- |
| `game/place/arena.gd` | Four rooms, keys, camera, waves, end card, menu |
| `game/place/fighter_host.gd` | The host that `fighting/freeflow.gd` asks for, the crowd's turns, surrender |
| `game/place/forms.gd` | Atum's book of blows with ours on top, the table of each style and thing, hands round what they hold, thumbs |
| `game/place/prop.gd` | The bat and the broom: mesh, body on the ground, thwack. Made from numbers, no asset |
| `game/data/novino/forms/wing_chun.json` | Written by `research/wing_chun/runtime.py`. Do not edit |
| `game/data/novino/forms/props_nonlethal.json` | Bat and broom, written by hand |
| `game/place/wardrobe.gd` | Who looks like what, clothes and hair changed live |
| `tests/test_arena.gd` | Headless test, a window to play in, pictures |

| Room | Flags | Against |
| --- | --- | --- |
| `chutam` | `--spar --duel` | Chú Tám, put down three times: he boxes, then Muay Thai, then Wing Chun. A bat and a broom lie on the ground |
| `sapphire4` | `--spar --court`, or `--spar` alone | 4 jocks |
| `vincom6` | `--spar --plaza` | 6 riders with bats, which they drop when they give up |
| `lagoon16` | `--spar --pressure` | 16 guards, four at a time |

`--style boxing|muay_thai|wing_chun` and `--hold bat|stick` choose what the player begins with. `--finish` starts with a full Flow bar. All three work
where the test script opens the window with `--play`.

## Keys

| Key | What |
| --- | --- |
| WASD or arrows, mouse, Shift | Walk, look, run |
| LMB, R, C, Space, E | Strike, heavy, counter (held: guard), dodge, Finisher |
| **1, 2, 3** | Boxing, Muay Thai, Wing Chun, at once. A blow already on its way still lands |
| **Q** | The next style |
| **F** | Pick up what lies there, with nobody near enough to grab. Lay down what is held. Otherwise grab: twice aims a throw, F then R is a knee |
| **F**, **LMB** or **R** with a brick | Throw it at whoever is fought, or whoever is nearest ahead, up to 14 m. It lies on the ground again afterwards |
| **4** | Practice: hands, bat, broom, hands |
| F8 | EN ↔ VI at once |
| Tab, Enter, Esc | Settings, play again after the end, menu |

All of them are in `BINDINGS`. The HUD's four things to hold show no numbers here, because 1 to 3 choose a style.

**Wing Chun.** LMB alternates chain punches. LMB LMB LMB R adds five more on the same spot, and the fifth drives them back. LMB LMB R is two short elbows,
R from further off or while running is the stop-kick, C on the gold ring is Pak Sao or Tan Sao with the chop, E on a full bar is the one-inch punch.
**Bat and broom.** The same keys: two swings that alternate, a heavy, a shove on the ring. The broom thrusts, knocks and sweeps.

## Play it

Atum's `fighting/` and the walkers are not in Novino's tree yet, so an isolated project links them from a local Atum checkout that has `aa4beac8` or later.
It needs no import. Only one Godot may run at a time, and **none on the Mac mini while the owner uses it**.

Save this as `arena.sh` outside the repository, and call it from the top of the Novino tree:

```sh
set -eu
atum=${ATUM:-/Volumes/NovinoBuild/atum-integrate}
godot=${GODOT:-godot}
lock=/tmp/novino-godot.lock
python3 tools/stage_story.py
until ! pgrep -x Godot >/dev/null && mkdir -m 700 "$lock" 2>/dev/null; do sleep 5; done
me=$$; : > "$lock/$me"
trap 'unlink "$lock/$me"; rmdir "$lock"' EXIT
tmp=$(mktemp -d "${TMPDIR:-/tmp}/novino-arena.XXXXXX")
mkdir -p "$tmp/game/addons/anka_world" "$tmp/game/assets"
for part in place ui data story; do ln -s "$PWD/game/$part" "$tmp/game/$part"; done
for part in "$PWD"/game/addons/anka_world/*; do ln -s "$part" "$tmp/game/addons/anka_world/"; done
for part in "$PWD"/game/assets/*; do ln -s "$part" "$tmp/game/assets/"; done
ln -s "$atum/addons/anka_world/fighting" "$tmp/game/addons/anka_world/fighting"
ln -s "$atum/assets/walkers" "$tmp/game/assets/walkers"
printf 'config_version=5\n[display]\nwindow/size/viewport_width=1280\nwindow/size/viewport_height=720\nwindow/stretch/mode="canvas_items"\n[physics]\n3d/physics_engine="Jolt Physics"\n' > "$tmp/game/project.godot"
flags="--headless --fixed-fps 60"
case " $* " in *" --play "*|*" --look "*) flags="" ;; esac
HOME="$tmp" "$godot" --no-header $flags --path "$tmp/game" --script "$PWD/tests/test_arena.gd" -- "$@"
```

```sh
sh arena.sh --play --spar --duel --style wing_chun                    # Wing Chun against Chú Tám
sh arena.sh --play --spar --plaza --style wing_chun --hold bat        # a bat against six riders with bats
sh arena.sh --only flags,outfits,books,faults                         # ARENA OK and exit code 0 mean it passed
sh arena.sh --only court,styles,props,menu,lost
sh arena.sh --only chutam,vincom6,lagoon16
sh arena.sh --only chutam_bat,vincom6_bat,sapphire4_stick,lagoon16_stick
sh arena.sh --measure                                                 # where every blow of ours lands, in cm
sh arena.sh --look FOLDER --strips                                    # blow by blow. --only hands,wc_inch picks some
sh arena.sh --look FOLDER --only vincom6,lagoon16                     # a rider in mid-swing, both end cards in EN and VI
```

## Wiring into the game

`game/main.gd` does not know the arena yet, so `tools/try.sh` cannot open it. Its owner needs this at the top of `_ready`,
before the town is read. **This hook has not been run.**

```gdscript
var room := preload("res://place/arena.gd").wanted(OS.get_cmdline_user_args())
if room:
	set_process(false)
	set_process_unhandled_input(false)
	var arena := preload("res://place/arena.gd").new()
	add_child(arena)
	arena.setup()
	arena.begin_with(OS.get_cmdline_user_args())
	arena.play(room)
	return
```

Nothing is saved on closing, because `keep` is only made at the end of `_ready`. In a running game, `setup({"loc", "hud", "menu", "card"})`
takes what is already there and listens to the menu's `launch_arena` itself. Signals: `entered(id)`, `ended(id, won)`,
`left`, `start_new_game(config)`. `play` returns false, with a warning, while `fighting/` is missing.

Two things to settle with the pin:

- **Physics.** `game/project.godot` does not choose Jolt. The falling body (`reacting/body.gd`) was tuned on it, so
  without it everybody sits down by an authored clip instead. `chutam`, `vincom6` and `lost` pass that way too.
- **Packs.** Without `assets/walkers` the wardrobe puts up a jointed mannequin. Dressing it is tested, fighting with it is not.

## Clothes

`Wardrobe.dress(id)` reads `data/novino/cast.json`. It tries the local library that `ATUM_HUMANS` names, then the public walkers, then
the mannequin. No private path is written down anywhere. `wear(who, {"player_name", "hair", "outfit"})` takes what the menu sends.
The eight outfits, and Chú Tám's grey, are one shader over the public figure. `drape.gd` is not used.

## How it stays non-lethal

A blow that empties somebody's wind is raised to the surrender energy of `bears.gd`. They fall, say a knockout bark, get up,
walk to the kerb and sit down. The player surrenders the same way. The test counts deaths and wants none.

A bat is no different: a heavier blow of the same blunt kind. It has no edge, no point and no blood. Its blows are set to land on the shoulder, chest and hip,
and the test refuses any of our blows that comes within 5 cm of a neck or a head.

## Styles and books

`Forms` reads Atum's boxing and Muay Thai as they are and adds every JSON in `data/novino/forms/`. Since its fourth round Atum brings our Wing Chun, bat and broom along itself, with the same numbers, and some holds for a fight host of its own. `Forms` takes these out of its copy of the book before it adds ours, so nothing is there twice and the old moves play. Each style and each thing in the hand is one table of rules, first match wins.
`set_style` swaps the table, the guard and the HUD in one call. Clinches and throws belong to every style. Our books say a few things more than Atum's, listed at
the top of `forms.gd`; Atum ignores them.

A clip may ask for its own blend in `blend_s`. Atum leaves that on the clip as metadata, and `_play` passes it to `AnimationPlayer.play()`.
`wc_inch` has 0.05 s, or its still beat of 0.12 s would be blended away.

## Hands

`aa4beac8` was checked on `m01` in the window. **The mend holds:** four fingers fold over the palm on both hands, the wrists are straight, and `lr`/`rr` turn
the hand. The host takes its own `palms()` only for a `fighting/` from before that, which it knows by `STAND` having no `lr`. That way back was not run.

Three things were still wrong. All belong in Atum. The host mends the first two after `Motions.teach`:

| What | Seen as | Mend here |
| --- | --- | --- |
| **No clip has a track for the collar bones.** They stay as the last walk or idle left them | Both hands 4 to 8 cm from where the pose puts them, in boxing too, and different after each walk | `Forms.collars`: at rest in every clip |
| **The thumb turns about the finger axis** | It sticks out sideways | `Forms.thumbs`: across the closed fingers |
| **Jab, cross and hook stand too near** | At contact 14, 15 and 10 cm deep, and at the neck or the head | Not mended. Atum's numbers are unchanged |

`Forms.grip` puts both hands round a bat or a broom: the right one by its wrist, the left one by the whole arm, wherever along the shaft the clip has it.

## Bricks

A brick of 1.6 kg leaves the hand 0.30 s into `throw` at 9 m/s over the ground (`THROWN` in `fighter_host.gd`) and brings what its mass and speed say, 68 to 74 J, about as much as the heavy bat blow. It is aimed at the chest and felt from
hips to chest. After Physics it brings 1.3 times that, which is more than the 80 J nobody stays standing after. One lies in the fight at the Brighton gate and in every fight that the player starts in the town.
Nobody throws at the player. A brick does nothing to cars, and outside of a fight there is none to pick up. The stone of `distract_brick` is thrown by `wheels.gd` and only makes a noise.

Until a tenth of a second before it lands it goes on to where the other one is now (`_lead()`), unless it has met something on the way. Aimed once and left alone it lost speed to the air and came down before the feet of somebody 10 to 14 m off, and it passed over or under whoever was just getting up. Somebody who stands still is now hit from everywhere in the ring: 96 throws from 1.2 to 13.5 m, at 60 and at 8 pictures a second, none missed.

## The body after a fall

Two things about Jolt that cost a fight:

- Each tick begins with the pushes of the last one, times the ratio of their lengths. The hit stop ran at 0.02 of the time, so a body that met the floor in it was shot up at fifty times its push, up to 3 m. Bodies
  now rest while the clock stands (`_rest_bodies` in `fighter_host.gd`) and slow motion ends in steps of 1.5. Whoever changes `Engine.time_scale` while bodies fall has to do the same.
- A body past the middle of a thin wall is pushed out on its far side. The edge of the ground is therefore 6 m thick, outwards (`THICK`). A hard throw still got into it, and a garden wall in a street fight is only 0.3 m thick. So `_stay_within()` in `fighter_host.gd` looks in each tick whether the hips of whoever is down have crossed a wall of the ring. If so, the whole body goes back to where it met the wall and loses its speed into it.
- Whoever lies crooked can lose their balance at the end of every rise and begin again from the same place, for good: one in thirty after the hardest throws. The second time they get up, the recorded clip takes the body over (`_rises()`), and it ends on two feet.

Whoever is propped against a kerb twitches and was never still enough to get up. After five seconds they try it all the same, and roll towards the middle if there is no room (`_struggle`).

As they begin to rise, `body.gd` puts the character where the recording fits the body, which can be 1.3 m past the kerb, and brings them back while they rise. Until they stand, the body says where they are, not the character. The engine's ragdoll then followed the pose of the picture before for one tick and stood upright up to 1.5 m beside where it lay, which was seen in about every second rise. `game/place/body.gd` lets it wait for the next pose. Delete that file once the engine's `rise()` does it.

`reacting/body.gd` leaves a man physical after he gets up and only lets go of him inside `go()`, which this host does not call while he
fights or walks. His limbs then caught on the kerb: an arm or the whole man was missing in the window, while his animated bones read right.
He also had no collision layer. `Fighter.tick` now lets the body go as soon as he stands, through `body._rest()`. That is a private call, so a
public one in Atum would be better. The test reads the seat from the skeleton as drawn, and failed before this.

## Feel

- One hit stop for each blow, 0.02 s and 0.028 s more for each unit of weight, and one for a whole chain. Slow motion only on a Finisher.
- A burst of light where a blow lands, in the colour of the style. It follows the shockwave slider, as the ring does, and is gone at 0.
- The camera kick is Atum's. It follows the shake slider.
- Bat and broom have a thwack, computed in `prop.gd`. Nobody has heard it: Godot ran with a silent driver.
- Nobody is made in the first picture of a fight any more. See the next section.

## Ready before the fight

Until 1 January 2027 a first fight held one picture for 0.7 to 1.8 s. Three quarters of it went into baking the clips of the fight for the two skeletons of the cast (`Motions.teach`, 865 ms), the rest into the shaders of spark and trail (90 ms), the recorded clips, which were read from the disk again for everybody (10 to 40 ms each), and the people themselves (35 to 50 ms each). Now it goes like this:

1. **`taught.gd` keeps what all fights share**: the scripts of `fighting/`, the books of blows, the baked clips of the two skeletons, and the two shaders of light. `Taught.expect()` starts one task beside the game that bakes them. The town calls it a second after the title is there, the arena when its panel opens. Nobody waits for it, unless a fight begins before it is done.
2. **A host waits out of the way.** `arena.make_ready(rows)` takes one small step toward a fight with these people: it makes the host (`arena.soon`), then has each of them read, dressed, given a body, taught and looked through once (`fighter_host.makes()`, five steps or a few more). Each row is `[id, more]` in the words of `Host.enter()`. There is one step every 0.1 s, and never in the same picture as one of `strangers.gd`.
3. **The fight takes that host.** `enter()` finds whoever it is asked for by role, number, clothes and hair (`_key`). Wind, rounds and what they hold are given on entry. Whoever does not wait yet is made on the spot: a fight that begins too early works, only with a pause. In the town nobody lets it come to that, see 5.
4. **Later waves** are made during the fight in the same steps, and behind the card at its end the same people once more, for whoever wants it again.

5. **A fight in the town waits for its people** (`await street.gather(how)` before `street.fight(how)`, since 1 January 2027). The town goes on meanwhile, with about 5 ms of a picture for the next steps (`GATHERS`), and whoever stands there for the story stands there until those who fight in their place are complete. After 3 s it begins in any case (`PATIENCE`). If everybody is ready, as nearly always, it begins in the same picture. Missions, lessons, a blow in the street and "again" after a lost fight all go this way. False means that `street.stop()` came between, and nobody may fight then. Without a screen it does not wait, unless a test says `street.patient = true`. `tests/early_fight.gd` begins a fight in the first second after the title, one right after another, and one with a blow in the street. With `-- --at-once` it is as before, and fails.

**Who is made ready.** In the arena: whoever belongs to the button under the mouse or with the focus. In the town `street._expected()` asks twice a second: the player in the clothes that they wear, the first wave of the next fight of the story (`missions.next_fight()`), the teacher of a place within 70 m (`LESSONS`), up to two kinds of people within 25 m who could be struck, and later waves of the story's fight, nine people at most. Four more may wait on although nobody expects them any more. Friends who only help (M16) wait as actors.

**The story's fights stand in one table**, `missions.FIGHTS`, by the step that they belong to. A new fight of the story goes there, or nobody knows of it before it begins. `tests/test_sandbox_host.gd -- --expected` goes through all of them and fails if anybody had to be made late (`host.late`); `tests/test_arena.gd -- --only ready` does so for the rooms.

**What it brought.** Old and new code in turns on the MacBook, 1 January 2027, `tests/look_first.gd -- --middle`, in ms. Load over one minute 4 to 17, in the first round 50 to 105:

| | Before | Now |
| --- | --- | --- |
| `street.fight()`, public cast, three rounds | 1816, 1003, 898 | 19, 20, 9 |
| First picture of the fight, public cast | 1861, 1042, 933 | 77, 64, 51 |
| `street.fight()`, private cast, two rounds | 783, 1291 | 15, 11 |
| First picture of the fight, private cast | 817, 1345 | 70, 49 |
| First picture in six more rounds of the public cast, slow phase of the machine | 765 to 1082 | 36 to 110 |
| Programs made while a fight is drawn | 6 surfaces, 2 single | none |
| Worst step of the preparation | all at once | 3 to 10 |
| An ordinary picture, the last 180 of 360 (`--long`), five fights each | 34, 48, 50, 51, 58 | 35, 47, 51, 52, 55 |

Four people who wait take 2 MB, and 5 MB of the graphics card.

**How to compare two versions of a fight.** The MacBook draws the same fight of the same version in 35 ms or in 50 to 60, from one run to the next. And after everything has stood still for a second it draws quickly for two to four seconds: with `--long --pause` the same code took 36 ms at first and 48 later. The old code always stood still before its fight, so its first 90 pictures looked 5 to 10 ms quicker than those of the new one. Compare the later half of `--long`, in the order old, new, new, old.

## Narrow places in the street

In `game/data/novino/stages.json` a fight normally gives x, z and radius. The café and the colonnade add a half depth and yaw in radians. The radius then measures half the long axis. Two straight stretches join the rounded ends. The same twenty physics boxes as before keep throws and dodges inside. During a walking step the fighter eases off in the last metre towards the edge and keeps the whole sideways component of the step.

At My’s the 8.4 by 4.1 m ground runs along a 4.5 m deep patio. The tables and their guests stay in the end bays. The menu easel stands next to them. Traffic already waits during a street fight and the parking exclusion stays in force. At VinUni the 9.2 by 5.8 m ground runs along the row of columns. Both waves face the player along the long axis. The bench, weights and pillars keep their own collisions. The ring has no effect on ordinary travel.

Run `sh tools/mac.sh test tests/test_lobby.gd -- --play` for the physics survey of both places, including the starting positions.

## A jump across the town

**Where the time went** (1 January 2027). Each block of the town that came in held its picture for 29 to 36 ms, 80 at worst. It was not the block itself, which hangs in within 2 ms. It was its body: `solid.gd` asked the graphics card for the triangles that had just gone there, and Jolt sorted them in the same picture. The first car of each kind and the first guard did the same, 50 to 60 and 11 to 22 ms.

**Now:**

1. The engine (`b13e9cf2` and after) brings the triangles along from the thread that reads the block, and sorts them on another. One body comes into the world in each picture. `hulls.prepare()` reads the bodies of all kinds of cars beside the game once the town stands; `driving.gd` asks for it.
2. `guards.gd` makes the parts of its people one at a time, one step in a picture, and the chief only once somebody is looked for.
3. **`main.arrive(at)`** is for an instant jump back to the car or after the guards let the player go. It waits until everything within 300 m (`NEAR`) stands, with its bodies, and returns at once if it stands already. The rest comes in behind. Jumps with a card call `fill()` as before.

For F9, `main.gd` asks the town to start reading the saved neighbourhood during the fade. Behind the opaque curtain it restores the story, the vehicle and the walker in stages. When the same vehicle is still parked it reuses the body and restores its position. It turns the walker and resets the shoulder camera before gathering the new fronts. Street sections, parking, pedestrians and traffic come in over several pictures. Ordinary play stays paused until the nearby streets and their collision bodies are ready.

The curtain opens after 15 s (`LATEST` in `main.gd`) even if some part never gets ready. What is missing then comes in while one plays, as after any other jump. Behind the curtain `sandbox.blocked()` is true, so a click starts no fight there. Whoever closes the window in the middle of a load keeps the save that was being put in, and never half of each game. `tests/test_load.gd` quits in every picture of a load, and puts in a part that never comes:

    sh tools/mac.sh test tests/test_load.gd -- --play --cheap --test-fade

The engine could offer a nonblocking `prepare_near(at, radius)` that reports completion for the town, fronts, nearby objects and parking, and a budgeted pedestrian fill. For now Novino uses the loaders' task state and the same placement calls as the engine's full fill. No engine files change. The load check measures the longest picture including both fades, as well as the full preparation time and whether anything close was late.

On a quiet MacBook, run the following from a freshly synced checkout with the same graphics settings on each run.

    sh tools/mac.sh draw out/after-jump tests/after_jump.gd -- --middle

The test visits the east villas and the west side, then loads the same on-foot save near (1206, 103) at nine in the morning. Compare the longest frame in `Loading with both fades` against 100 ms and `preparing the save` against one second. The latter covers the work behind the curtain. The frame count includes both fades and will vary with the frame rate. Check that the walker faces the saved direction, the town is complete within 300 m and nothing within 290 m arrives late during the next 90 frames. The third slowest block update after the load should take at most 12 ms. A successful run prints `AFTER JUMP OK`.

`tests/after_jump.gd -- --middle` jumps to two places with nothing in front, loads a save at a third and rides from there, `--fast` at 36 m/s, and says what part of each picture was the town's. `--pictures` saves what is seen of the 1st, 8th, 20th and 39th picture after jumps to four places. It fails with the engine as it was.

## What was run, and what was not

Godot 4.7.2 on the Mac mini, 31 December 2026, against Atum `aa4beac8`, until the owner stopped it at about 15:45.

| What | Result |
| --- | --- |
| `--only flags,court`, after styles, props and cards went in | 23 blows, 4 surrenders, 0 deaths, longest tick 2.6 ms, no engine error. 4 old assertions failed because the behaviour had changed on purpose. They are rewritten and **not run again** |
| `--measure`, on the last poses | Every blow of ours touches. Table in [WING_CHUN_SPEC.md](WING_CHUN_SPEC.md) |
| `--look --strips` | All Wing Chun and prop blows seen as still pictures |
| `verify_poses.py`, `--selftest`, `runtime.py --check`, `check_story.py` | 3438 of 3438, 17 of 17, OK, OK |
| All scripts through `gdparse` | They parse. It knows neither types nor names |

**Never run:** the parts `books`, `faults`, `styles` and `props`, every room other than the court since these changes, `lost` and `menu`, `--style` and `--hold`,
`test_ui.gd` and `test_bears.gd` after the changes to `hud.gd` and `card.gd`, an older `fighting/`, the new `--look` pictures. **No picture exists of a rider
swinging a bat on the plaza, of the burst of light or of the end cards.** The bat was seen in the player's hands on the court.
The last change to `Forms.grip`, for the reach of the left arm in `stick_sweep`, came after the last run.

The limits in `books` and `props` were set from the last measurement or by estimate. If one fails by a little, look at the picture before moving the limit.

## Known limits

- No person has played it. Difficulty is set by a simple scripted player.
- `bat_swing_r`: 0.39 s in, well after contact, the left wrist jumps 12 cm in one frame, and the hand is 2 cm off the handle.
- The broom's sweep passes about 20 cm behind the front of the shin. It is meant to go past the leg, but the bodies overlap for a moment.
- Other sounds are stand-ins from the public bank that nobody has judged by ear.
- All men are the one public walker with other clothes. Hair changes only in shape and shows patches in grey. Long trousers have a step
  at the knee.
- `ATUM_HUMANS` with a real library is not tested. It was not set here.
- The HUD has no health. The arena draws a wordless bar and a pip for each opponent left.
- Benches and houses are plain boxes, and onlookers sometimes stand in a bunch.
