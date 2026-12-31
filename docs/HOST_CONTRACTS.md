# Who does what in the town

One page for everybody who builds a part of the finished game. Change a contract here first and say so in your report.

## Rules for everybody

- **The script is Neon's.** Everything under `story/` is used word for word. Do not shorten, translate, paraphrase or improve it. If a line or a label is missing, list the key you need in your report and use `loc.t("the.key")`. Never write player-facing text in code.
- **No Godot on the Mac mini, not even headless.** `sh tools/mac.sh test tests/x.gd`, `sh tools/mac.sh draw OUTFOLDER tests/look_x.gd` and `sh tools/mac.sh play --play --cheap` run your checkout on the MacBook in a folder of its own. Set `NOVINO_LIMIT=90` for a test. Other people test there too, and it has little free disk: run one thing at a time, delete nothing there, stop nobody else's Godot.
- Keep one test run under about a minute. Split a longer one with arguments.
- Look at what you made. A test proves rules. Only a drawn picture proves a body, a hand or a foot.
- Commit to your own branch in your own worktree. No push, no pull request, no CI.

## The frame

`main.gd` calls `sandbox.tick(dt)` each physics tick while the player is free, and `sandbox.present(dt)` each frame while a scene, card, menu or arena has the screen. `sandbox.gd` owns the story, the heat, the screens and the parts below. `main.town.footing` answers `floor_height_at(Vector3)`, `standing(Vector3)` (a free spot nearby or an infinite vector), `hit(from, to, radius)` (-1 is a clear line), `room(at)`, `opens(from, to, radius, step)` and `slide(from, change, radius, step)`. Streets are Jolt bodies on layer 1 near the player.

Positions of story places are `data/novino/anchors.json`, `[x, z]` in metres. North is -Z.

## Actor, `game/place/actor.gd` (motion lane)

    var who := Actor.new()
    add_child(who)
    who.setup(wardrobe.dress("nam"), main.town.footing.floor_height_at)
    who.global_transform = ...      # the owner moves it. The front is -Z
    who.step(dt)                    # after moving it, once a frame: walks, runs or stands by how far it came
    who.act("point")                # one gesture. False if nobody taught it
    who.act("sit_kerb", 1e9)        # held until the next act or a step away
    who.hold(prop, "right")         # or "left". null empties the hand
    who.look(at_or_null)
    who.talking = true

Beyond that, for whoever needs it: `rest()` ends a gesture gently, `doing()` names the one that is shown, `reset()` after a jump in place, `palm("right")` is where the palm is, `air = true` while somebody jumps or hangs, `seat` is the height of what they sit on. `sits("chair", 0.3)` puts somebody on a seat at once, 0.3 through the gesture, and `goes_on(velocity, 0.3)` lets them walk on from that share of a step: both are for whoever takes the place of somebody who did so already. `shod()` measures their shoes ahead of time. A held thing has its handle at its origin along +Y, towards the thumb, and +Z out of the palm; `set_meta("fingers", "phone")` chooses another grip than round a bar (`Wrists.SHAPES`). `docs/MOTION.md` says how it works.

The player on foot is `main.parts.shoulder`. Set its `away = true` while something else shows the player's body, such as a street fight, and `false` afterwards.

Gestures the script needs: `talk_a`, `talk_b`, `talk_c`, `nod`, `shake_head`, `shrug`, `point`, `arms_crossed`, `hands_up`, `laugh`, `slump`, `fist_bump`, `handshake`, `toss`, `catch`, `hold_phone`, `phone_call`, `hold_slip`, `give`, `take`, `blow_candle`, `wipe_board`, `whistle`, `megaphone`, `wrap_hands`, `stamp`, `photo`, `rip`, `pluck_glasses`, `sit_kerb`, `lean`, `wave`, `strum`, `raise_bat`, `serve`, `pull_up`. For tables in the street: `stool`, `stool_eat`, `stool_talk` (seat at 22.5 cm), `chair`, `chair_eat` (40.5 cm).

## Guards, `game/place/guards.gd` (guards lane)

    var guards := Guards.new()
    add_child(guards)
    guards.setup(sandbox)
    guards.tick(dt) -> {"seen": bool, "gap": float}    # gap to the nearest guard who is chasing on foot, metres
    guards.sees(at: Vector3) -> bool                   # would a guard witness something there
    guards.roadblock(points: Array, on: bool)          # cone lines and a parked buggy, for M11 and M15
    guards.lure(at: Vector3) -> bool                   # a thrown stone lands: the nearest post looks there and leaves its bench
    guards.lured(post: String) -> bool
    guards.clear()
    signal barked(group: String, kind: String, who: String)

## Wheels, `game/place/wheels.gd` (wheels lane)

    var wheels := Wheels.new()
    add_child(wheels)
    wheels.setup(sandbox)
    wheels.race(route_id) / wheels.chase(route_id) / wheels.stand(folder, at, yaw, more) -> id
    wheels.tick(dt)
    wheels.state() -> Dictionary
    wheels.stop()
    signal won(id)   signal lost(id, why)   signal marked(id, n, of)   signal cornered(id)

## What can be done here, `game/place/spots.gd` (coordinator)

    sandbox.spots.offer("my.job", at_or_node, 2.2, "hud.prompt.job", Callable, {"job": title}, {"car": "no" | "only" | "also", "first": false})
    sandbox.spots.drop("my.job")     sandbox.spots.clear("my.")      # ids begin with whose they are

The nearest one in reach shows its label and E does it. Labels are UI keys or `{en, vi}` pairs.

## A question, `game/ui/choice.gd` (coordinator)

    sandbox.choice.ask(question, [{"text": pair_or_key, "note": …, "vars": {}, "on": true}], func(i): …, {"over": …, "leave": "hud.prompt.leave", "seconds": 12.0})

The game waits while it is open. `leave` and the clock answer -1.

## Fights in the town, `game/place/street.gd` (coordinator)

    if sandbox.street.fight({"ground": sandbox.ground("haiau_cafe"), "who": "varsity_jock", "waves": [3], "barks": rows, "helpers": ["nam"]}):
        var won: bool = await sandbox.street.over

It is the arena's fight with a floor measured from the streets. `lead` and `lead_rounds` name a boss, `drill` is a lesson in which nobody hits back.

## Talk

    await sandbox.converse(rows, place_id_or_transform, stands, vars)     # any dialogue rows, filmed. The game waits
    sandbox.hud.bark(row)                                                 # said while the game goes on

## Missions, scenes and activities (coordinator)

`game/place/scenes.gd` plays `story/cutscenes.json`, `game/place/missions.gd` hosts every step of `story/missions.json`, `game/place/street.gd` runs a fight in the town with `fighter_host.gd`.

## Lessons, jobs, dates and training, `game/place/activities.gd` (activities lane)

    activities.setup(sandbox)      # sandbox makes it when the file is there
    activities.tick(dt)            # while the player is free: offers through sandbox.spots, who stands where by the hour
    activities.due("class", "pe")  # the story asks for this one now: offer it whatever the hour, until it is done
    activities.clear()             # before a load

## How the picture looks (two photoreal lanes)

- People: `wardrobe.gd`, `story_cast` materials, hair, faces and cloth. A figure keeps `skeleton` with Godot's humanoid bone names, facing +Z, unscaled.
- Place: light, sky, air, exposure, water, sand, glass and wet ground. `main.gd` only in `_ready`'s light block and `lines()`.

## People (`game/place/wardrobe.gd`, details in `docs/PEOPLE.md`)

- `expect(ids)` reads the files of people beside the game. Call it a few seconds before a scene or a fight brings in somebody new. Without it, each new person costs about 0.1 s once.
- `lit` is a Callable that gets every new material, so that the town's sky can light it. `sandbox.gd` sets it.
- Roles that come in numbers lend each other heads by `nth`. A named person always keeps their own.
- `Figure.life` blinks and moves the eyes by itself, and it opens the jaw while the actor's `talking` is true.
