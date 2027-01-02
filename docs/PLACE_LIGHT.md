# Light, sky, water and wet ground of the place

This page explains how a picture of Ocean Park gets its light, where the numbers are, and how to change them. The drawing itself is done by Atum World. Everything described here lies in this repository and adds to the engine without changing it.

## The camera: `game/place/rig.gd` and `game/data/look.json`

Atum World's `lighting/light_rig.gd` works out how strong and what colour the sun, the sky and the haze are at a given hour, and then behaves like a camera that photographs that light. This was ours until January 2027. `rig.gd` has 33 lines left: it gives the engine the numbers of `look.json`, says where Hanoi lies, adds the last red of the day, and multiplies the exposure by `lens` while a scene is filmed.

- **White balance.** The colour of the light on a grey card is measured, and a share of it (`trust`) is taken out of the sun, the sky and the haze. Lamps keep their own colour. This is what removed the brown veil from the morning.
- **Exposure by the height of the sun.** `by_sun` in `look.json` is a table with one row for each height of the sun in degrees. Values between two rows are found on a straight line. The keys are explained in the file.
- **Exposure by the lamps near the eye.** On a lit street the camera stands at the value of the table. Where few lamps stand near, as on the dark beach, it opens by up to `night.dark_stop` in `data/furniture.json`. The engine's lamps count those within 50 m.
- **The blue hour.** The engine's model of the air goes dark too soon after sunset. `dusk` puts back the blue that a camera sees until about 50 minutes after it, with a band of rose in the west.
- **The last red of the day.** At half past six on the evening of the story the sun stands 14.7 degrees below the horizon. `dusk` was nearly gone by then, and the sky was a plain night sky. `last_red` in `look.json` adds a red to the glow over Hanoi, which lies in the west, strongest at 14 degrees and gone at 18, a quarter of an hour later. `rig.gd` takes it away under a closed sky. By eye, from `lagoon-west-1830` in `tests/evening_views.json`: a real sky has less of it so late, and a camera that is open for a street at night shows more than an eye sees.
- **The glow of the city** on the night sky (`city`), and what it throws on the ground (`night_fill`).
- **Moonlight**, only when there is no sun. It has shadows on the full level.
- **A last curve** on the finished picture (`curve`, `low`, `high`), drawn into a small table that Godot applies to every pixel.

### Near and far

`air` in `look.json` says where haze begins and where it ends, and `veil` in each row how much of what stands there has gone into it. Haze used to grow from the eye on. Made thick enough to part near from far, it greyed every shaded street first. But the air of a street lies in the shade of its houses and is short, and throws next to no light at the eye. So haze now begins at 70 m and grows to 1,600 m. In the villa street the towers at its end stand in it and the street itself stays clear. At 200 m some seven hundredths of a house have gone into it, hardly less than before, at 500 m a quarter and at 1 km a half. There is most of it in a low sun and a little more under a closed sky, and toward the sun it is brighter (`glare`). `haze` only gives the haze its colour now. By eye: no measured visibility lies behind it, and `air.depth` in `data/place.json` still says 16 km, which the sky is reckoned with.

## The mirror: `environment/mirror.gd` in the engine

The town is drawn a second time from under the water, at half of the lines, and water reads that picture where a ripple throws the eye. It runs only on the full level, and only while water or a wet street is before the camera. The nearest water within 60 m has it. When it rains, the streets have it. Ours was taken over by Atum World in its third round, and `ground.gd` sets the engine's up. It is given `finish.seat` and not the camera, for the reason told under *Walls near the eye*.

- `lakes.reflections` in `ground.gd` gives the water the mirror, the path of the sun and the moon on the ripples, and no net of sunlight on the bed at night. It was our `water.gdshader` until Atum World's third round.
- Water without the mirror, and all water on the lighter levels, shows the colour of the sky over the horizon and overhead instead. Street lamps are added to it one by one, see below.
- `lakes.detailed_shore`: trodden sand that becomes washed, wet sand with a thin film and a line of shells. It was our `shore.gdshader`. `lakes.bind_sand()` gives it the colours and the relief of our sand.
- Wet streets read it with `paving.mirror`, which `finish.gd` turns on for the full level alone: even unused, its lines make the program of every road larger.

## Lamps: `roadside/lamps.gd` in the engine, `night` in `game/data/furniture.json`

Each lamp has a soft glow in the damp air round it (`halo`). It is stronger in rain: `furniture.gd` says how damp the air is (`lamps.damp`). Until Atum World's third round the glow was our `halo.gdshader`. The same rows of `night` turn on what else was ours: `cull_pools`, `wet_pool` and `wet_specular`, see *Rain on the ground and in the air*, and `dark_stop`, by which the camera opens where few lamps stand near (`lamps.exposure_open()`).

## Light under roofs and before tall windows: `game/place/porch.gd`

The lamps under Vincom's round roof and in the canopies of the TechnoPark were bright discs that lit nothing, and the shops behind the tall glass were bright rooms beside dark paving. Now two lamps of the round roof throw pools wide enough for the trunk and for people beside it, a light from under the paving gives the ribs, the underside and chins what the paving throws back, and each thirteen metres of glass and each second lamp of a canopy have a light too. `--cheap` has none of it, for even half of these lights took about 0.6 ms there and that level may not get slower. How many lights reach one point is what they cost: with six pools and a light for every eight metres of glass it was 1.6 ms under the canopy.

- `data/novino/porches.json` says which rows of `data/landmarks.json` throw light and how strongly, and holds the two walls of glass at Vincom. `landmarks.json` itself comes from the Hanoi project and is held by `ocp1.lock.json`, so nothing of ours is written there.
- Roofs follow the hour of the night show. Windows follow the share of shops that are open (`TRADING` in `finish.gd`), and neither gives anything by day.
- **People and cars under the round roof have shadows.** One light hangs in the middle of the roof, between its ribs, and gives three quarters of the light (`MIDST`). It alone throws shadows. Two pools of the ring give the rest and fill them, so that a shadow is soft and not black. There were four before that light came: two of twice the strength keep the number of lights, and with it the cost, where it was. Until the evening of 1 January 2027 that one light thinned out early, and the kerb and the road before the roof had half the light of the old four. That was also why a car at the edge had hardly a shadow. Now it thins out late and reaches four times its height. In Godot a larger `spot_angle_attenuation` makes a light thin out *earlier*. The roof itself is on a layer of its own (`ROOF`) and left out of these shadows, for the trunk would have stood in the light. Its shadows end 45 m from the eye.
- **The fronts of cars that face the road** get a weak light from low down before the roof (`facing`, row `mall street` in `porches.json`): what the lamps of the road and its pale paving throw back.
- **Lights with the mark `night`** burn as long as the street lamps do and not only while the towers have their show, which ends at half past ten: what the street throws back (`facing`, two rows at Vincom) and the lamps under the water of a basin (`under()`). The water itself glows by the same mark (`landmarks.gd`, `glows`).
- **`light_specular = 0` counts in panes too.** The engine's own `light()` of walls never asked it, so a light that stands for paving stood as a pale disc in the glass behind it. Atum World's `fronts.dull_glass` puts the question in (`finish.gd` turns it on).
- No other light has a shadow, so it may stand where no lamp could: six metres behind the glass, or five metres under the paving. All fade out between 75 and 105 m.
- **Do not use `AreaLight3D` for this.** One light as large as the roof or the glass was the first way, and looked the same. Under the canopy eight of them took 10 to 20 ms, while the six narrow lights beside them took nothing that could be measured. They also shone on the dark that the engine draws at the foot of cars (`lighting/foot.gdshader`), which answers no other lamp, and drew a pale box round each parked car.

## Shade between houses by day: `game/place/shade.gd`, `environment/canyon.gd` in the engine

The engine keeps a map of how much sky each spot of the town sees. Two rules in it made shaded streets flat: a house always gave back four tenths of the sky that it hides, and a front counted as open to the whole sky from 2.5 m over the pavement. So a narrow street was nearly as bright as an open square, and its walls were lit alike from the foot to the roof. By day three things are different with the engine's `environment/canyon.gd`, and by night nothing (`anka_canyon_shade.x` follows `rig.day`).

- **What houses hide gives back less.** `canyon.throws`, 0.2 in place of 0.4.
- **A front sees the sky over the houses across only as it rises.** The engine's `environment/canyon.gd` draws once, while the town is put together, how steeply these stand before a wall that looks east, west, south or north, and how much of that is lost with each metre of height. Two lookups for each point of a wall read it. Before a low house a front is as bright as it was, from a few metres up.
- **Sunlight comes back from the front across,** warm, onto fronts that look away from the sun and onto the ground before them. `canyon.paint`, 0.16 of the sun, is an estimate: what paint gives back, times the part of such a wall that is not in the shade itself.

Everything that asks for its share of the sky has to know of it, or people would stand in a brighter street than its walls do: ground, walls, people, cars, furniture, trunks and leaves. All of these are told by `still.bind()` of the engine where the map of the sky is, so `shade.gd` hands the engine a `Still` that tells them the canyon in the same breath (`finish.still`). `tests/look_place.gd -- --set "shade.on=false/shade.on=true"` draws both from one camera.

Since most of the light that streets throw back is reckoned there, the general `fill` in `data/look.json` is less than half of what it was by day. The contrast of AgX is 1.48 and not 1.35 while the sun stands above 20 degrees (1.42 at 8 degrees, 1.35 from sunset on). That is a choice by eye beside Veil's pictures, whose darkest twentieth lies at 18 to 20 of 255 where ours lay at 29 to 58.

## What street trees stand in: `game/place/pits.gd`

Trunks came straight out of the slabs. Each tree on a pavement or on the paved part of a plot, 12,051 of them, now stands in a square pit of 1.1 m with a low border of stone and earth in it, laid along the street. Which trees: `data/finish/lies.bin` and `data/lawns.bin` say what lies under each. That the streets have such pits, and how large they are, is an estimate. The edges of the stones are worn off at 45 degrees, for plain uprights were black lines under street lamps. They use the paving's own materials, so nothing new compiles, and throw no shadows. Seen to 90 m.

## Fences of thin bars: `roadside/grounds.gd`, `bars_far.gdshader` in Atum World

A bar of 18 mm is narrower than a point of the picture from some metres on. As steel it broke into dashes that crawled when the eye moved. The engine now draws the bars of far bays as one pane for each bay, whose shader reckons how much of a point the bars cover. The change comes bar by bar where one is 0.7 points wide. `tests/look_motion.gd -- --middle --only school,school_ride --thin 0,0.7` draws the old and the new way from the same cameras, on foot and riding; `--hour 20.5` by night. The leaves of garden gates are hung the same way, each by its hinge: `--only gates,gates_ride`.

## Programs for the graphics card before they are needed: `game/place/early.gd`

The first picture with a new kind of thing in it has to wait for a program on the graphics card. The first street at night needed 22 to 28 at once. **What they were:** the whole street once more. By day a picture has light that is thrown from the screen (`ssil_enabled`), which needs a first pass with the slopes of everything in it. In the dark `light_rig.gd` turns that light off, and the first pass becomes a plainer one that no material had a program for. Turning over that one switch in front of the same street compiled 22 programs. Turning over mirrors on the screen, shade in corners, sun or moon compiled none (`tests/look_first.gd -- --flip dry_street`).

`early.gd` is the last part in `main.PARTS`. While the title stands it takes each shader with each layout of corners that is in the town, puts it on one triangle without any size before two small cameras in a world of their own, and draws it with that light and without. Whatever comes into the town later, such as the figures of strangers, takes its turn in the same way. Nobody sees the triangles. Until 1 January 2027 that camera stood high over the town itself, and it and its sun went through everything that stands there once more: each picture of a fight took twice as long while the materials of its people had their turn. At the first turn it takes everything already in the tree together. The camera and the player on the pier stay at the opening pose for the four passes. What comes later takes up to eight kinds per turn while the title runs quickly and three in play. "Quickly" is measured against the quickest picture of the turn before. A busy machine has slow pictures anyway, and used to get one kind at a time for it.

- **Its small view must not use MetalFX.** A scaler made for it froze the title for 3.4 s. It gathers with `use_taa` in its place.
- **Two cameras, because MetalFX takes two programs for each material.** What moves is drawn with its motion, as `use_taa` draws everything, and what stands still is drawn without, as in a picture that gathers nothing. So the second camera gathers nothing. With the first one alone the dry street after the title had eight or nine programs left to make, and for a long time nobody knew why.
- **`LATER`** names what no title has in its picture but every street needs. A new shader that comes into the town only in the game belongs there.
- **It cannot prepare a shader that is made anew each time.** The sparks of a fight were one, and are a file now (`spark.gdshader`). They and the trail behind a blow take their turn with the first group. So do both forms of the first passer-by's hair. A large group repeats the same eight places inside the two cameras. Moving the rest farther to the right would put them out of sight.

What was compiled while a place came into the picture, `tests/look_first.gd -- --middle`, public cast, 1 January 2027. The first number is for new surfaces, the second for single things that had to wait. "Without" is the code of that morning with `--cold`, "One camera" the same with `early.gd` as it was then, and "Now" has the second camera and the lights of a fight. The private cast gives the same column "Now", but for 342 / 185 in the title and 0 / 1 in the dry street.

| First time | Without | One camera | Now |
|---|---|---|---|
| Title | 322 / 91 | 339 / 165 | 345 / 186 |
| Dry street by day | 21 / 23 | 0 / 8, 4 / 9 | 4 / 1 |
| Rain | 0 / 1 | 0 / 0 | 0 / 0 |
| Lawn | 0 / 3 | 0 / 1 | 0 / 0 |
| Street at night | 0 / 28 | 0 / 0 | 0 / 0 |
| Canopy, lamps off | 0 / 9 | 0 / 2 | 0 / 0 |
| Canopy with its lamps, plaza, spray | 0 / 0 | 0 / 0 | 0 / 0 |
| First stranger | 0 / 3 | 0 / 0 | 0 / 0 |
| First scooter | 0 / 0 | 0 / 0 | 0 / 0 |
| First fight | 6 / 2 | 6 / 2 | 0 / 0 |

What was left in the dry street was the writing of the signs on the landmarks (`Label3D`). `early.gd` shows its camera one letter of each kind of writing now. Until the second camera there were seven or eight more, one each of walls, plants, goods, lawn, tufts, car park and distant cars. `--who dry_street` names whatever is left.

The first time the live game leaves the title, the existing curtain fades to black. After that picture has reached the screen, the street takes the place of the pier. `early.finish()` lets new surfaces and any unfinished passes draw together under the curtain, including the last pass of a group already on the card. It stops asking for more pictures after 1.5 seconds of real time. A draw already in progress and the synchronous fill itself can take longer. The game clock and input follow the existing load curtain. In a new game the opening film is begun behind it as well; before, the street stood there for a third of a second and went black again. There is no delay on reopening the menu, in headless tests or in a town stepped by hand. `look_first.gd` takes the live cut and reports it separately. See the measurements at the end of this file.

## Looking at it

`tests/look_place.gd` always draws from the seventeen cameras in `tests/place_views.json`.

```sh
sh tools/mac.sh draw OUT tests/look_place.gd -- --only s1-plaza,lagoon-pier
sh tools/mac.sh draw OUT tests/look_place.gd -- --only s1-plaza --set "look.trust=0.6/look.trust=0.9,look.curve=0.3"
sh tools/mac.sh draw OUT tests/look_place.gd -- --pace --middle
```

The second line tries two gradings without changing a file. The third prints frame times.

Without more words a picture has every line of its own and no traffic. `--played` draws it as the player's window does, with cars and people. `--still N` waits N frames before the picture while the town stands still, as it does behind a menu, and `--walk N` walks sideways for N frames, which shows what the upscaler drags behind. With `--played` it first waits until the cars near the eye are whole, which takes longer on a busy machine. `tests/startup.gd -- --settle` draws the street a second time after five seconds. A car close by is a coarse copy in the first moments after the title and whole after that.

`tests/near_views.json` holds cameras for light under the canopy, lawns under lamps and leaves at 2 to 6 m. `tests/look_motion.gd -- --middle --only leaves,lawn,lawn_night` draws leaves and lawns while the eye moves. `tests/look_first.gd` counts what the game has to compile while it draws, when rain, spray, a lawn or the canopy come into the picture for the first time. `tests/look_spray.gd` follows the fastest vehicle through rain:

```sh
sh tools/mac.sh draw OUT tests/look_place.gd -- --middle --played --views res://tests/near_views.json --only canopy-under,court-night
sh tools/mac.sh draw OUT tests/look_place.gd -- --middle --played --views res://tests/day_views.json      # ten ordinary views by day
sh tools/mac.sh draw OUT tests/look_spray.gd -- --middle --hour 16.5,20 --kinds car,motorcycle --from behind,beside
```

## Light of the shops: `fronts/spill.gdshader` in the engine

It reaches a little more than twice as far as the engine's own numbers say (`anka_spill_reach` 2.3, `anka_spill_lift` 0.05, `anka_spill_strength` 0.4, set in `finish.gd`). In the Old Village the open shops give the alley most of its light. A shop that is open by `TRADING` (see the next part) throws light, whatever the share of lit flats is.

## Light fins and strips of the towers: `game/place/fin.gdshader`, `fronts.calm_strips` in the engine

The TechnoPark tower has fins of light up its front and strips along its floors. They shine across the lake, where each is thinner than a point of the picture, and for that they need seven times the light of a white wall. From the plaza that strength made white bars with a wide glow, which hid the tower. Now the strength goes with the distance. The fins of `landmarks.json` (`bars`) have a program of their own: 1.9 from the plaza to their full value from 260 m, and near by one sees a milky tube in lengths of 2.4 m with a joint between them, bright in its middle and darker at its edges. The strips that the engine draws on the walls do the same by the metres that a point covers (`fronts.calm_strips`). `tests/thirteen_views.json` has the tower from its door, from the plaza, from across the street and across the lake.

## Walls seen from afar: `fronts.lived` in the engine

Within 62 m a window or balcony is built, with its pots, washing, blind, bars and air conditioner. Beyond that a strip of wall is one flat piece, and its shader drew the opening, the glass and the room behind, but nothing that people had put there. So every tower was a grid of even squares.

- **The same things by the same dice.** With `fronts.lived` the far shader lays washing, pots, blinds, bars and air conditioners over each opening: where the near cell of that opening has them, as large, and as deep behind the edge, so nothing changes its place where one form goes over into the other. Each is laid as the share of a pixel that it covers. That is why nothing crawls: what is smaller than a pixel becomes a tone, and washing that can no longer be told apart becomes one strip.
- **Glass and curtains.** One window's glass differs from the next (`anka_front_sorts`, 0.6), but only an eighth as much where nobody has washing, pots, blinds or bars: with the whole of it a tower of offices looked like a patchwork. Curtains throw back more daylight (`anka_front_curtains`, 0.26 in place of 0.16), and blinds are faded by their own years. All of it holds near by as well, or one would see where the near walls end.
- **Stains** as long as a house is high and 2 to 7 m wide come in where the fine streaks near by are smaller than a pixel.
- **Off** with `--cheap` and `--bare-walls`, and with an engine that does not know `lived`.
- `tests/far_views.json` has seven walls 60, 150 and 400 m away by day, in late sun and at night for `look_place.gd`; `look_motion.gd -- --only walls,walls_past,walls_far,walls_row --row 12` rides towards them.

## Insides of shops: `fronts.shops` in the engine

The engine draws the room behind each pane in the shader of the pane. By day all those rooms were dark and brown, and at night whole stretches of 41 m were black. There were two causes. The lamps in shops followed the share of flats that are lit in the evening, and the pane used the brown tint of the flats above, which lets through four tenths of the light.

- Atum World has our way of drawing them as settings since its third round: `fronts.shops`, `living_guests` and `occlude_panes`. `finish.gd` turns them on. Until 2 January 2027 `shops.gd` put the same lines into the engine's shaders at every start.
- Shops keep hours: `TRADING` in `finish.gd` is the share that is open at each hour. `SHOP_LAMP` is how strong their lamps are by day against the light in the shade outside.
- The pane is clear glass. Rows of tubes run along the ceiling and the tiles of the floor mirror them, which shows how deep the room is.
- Bookshops and clothes shops have plain white upper walls (`fronts.upper_walls`). Brick with pictures is left to places where people eat.
- **Guests.** Cafés, restaurants, salons and clinics have two rows of people and furniture, 1.5 and 3.2 m behind the pane. The engine's are drawn from its coarse crowd at 160 points a metre: from the footway a head was thirty points high and a hand a mitten. `finish.gd` (`_guests`) gives it ours, `assets/cast/guests`: the public company of the street at 320 points a metre, who eat, drink, type and wait with things in their hands. `docs/PEOPLE.md` says how they are made. An engine without `fronts.guests()` and `--cheap` keep the coarse ones.
- **They move a little.** They lean by three centimetres, bow or turn their head, and their hands are busy, each for themselves and at no regular time; chairs, tables and plants stay. Nothing is drawn in addition: the engine (`fronts.living_guests`) shifts the spot at which the picture is read, round the head and above the seat of whoever sits there. `assets/cast/guests/heads.json` says where heads are in the sixteen pictures, as shares of each picture, so **new pictures of guests need new numbers there**. Farther off than some forty metres they sit still. `tests/look_guests.gd -- --live 6` draws them one after the other.
- **Neighbours have other guests.** Each of the four trades has a second company (`KIND.near.2.bin`, `KIND.mid.2.bin`). Every shop has a number in its row, and its two lowest bits say which company sits in the front row and which in the one behind it, so two shops of a trade next to each other never show the same people, and four in a row are four different rooms. An engine that knows only one company passes over the other files.
- **Whoever stands at the counter** on the back wall was part of the coarse picture of that wall. They are taken out of it, and twelve people of ours (`counter.bin`, three a trade) stand there, chosen by the same number. `counter.json` says where in which wall.
- A kind of front counts as a shop if its `lit` is over 1.35. `finish.gd` raises it to 1.4 for every kind with "shop" or "storefront" in its name. Offices stay below.

## Paint and glass of cars in a shaded street: `_shaded()` in `ground.gd`

All cars mirror one shared picture of the street. It is taken without shadows, because these are dear. So walls that lie in the shade were lit by the orange morning sun there, and windows and wheels of cars looked like copper. The engine's `environment/skyline.gd` says whether the houses round the eye hide the sun (`open_to()`). Where they do, that one picture is taken without the sun. The main picture, car mirrors and the mirror of the water are not touched.

## More street lamps: `tools/more_lamps.py`, `data/lamps.json`

The road at the foot of S1 had no lamp within 54 m, and the Old Village none within 500 m. That was the reason why the ground was black at night. `python3 tools/more_lamps.py PLAY/game` looks for lanes without light and sets a lamp every 24 m, clear of roads, houses, water, trees and other things: 385 low lamps in the estate and 1,225 lamps on concrete poles in the villages. `furniture.gd` adds them to the plan of the town. The poles are an estimate, not a survey. Run the tool again after a new town build.

**Lamps for the story: `lamps` in `data/novino/story_places.json`.** Each row is a kind of `data/furniture.json`, x, z and the way its arm points in degrees (0 south, 90 east). `furniture.gd` adds them to the same set. Only the sixteen lamps nearest to the eye are real lights, and a new one takes the place of a farther one. Still, ground that no lamp reached before pays for each that reaches it now: about 0.3 ms on `--middle` for a lamp of 9 m whose light fills the picture, and nothing that can be measured on a street that has its lamps. What to know before setting one:

- A lamp of 9 m (`lamp`) reaches 22 m, one of 6 m (`lamp_low`) about 14, a globe of 3.5 m (`lamp_park`) about 8. So only the 9 m kind lights a ring of 11 m from outside, and no lamp may stand in a ring (`tests/story_places.gd` checks it).
- Lamps on two or three sides of a ring light a face from any side of the fight camera. One alone makes black shapes before a bright ground.
- More lamps close the camera: `lamps.exposure_open()` counts heads within 50 m, so what has no lamp gets darker when its neighbour gets one.

The way to a fight needs light as much as the ring. In M12 one comes to the fountain on the lane west of the TechnoPark, 110 m under trees without one lamp, and the road side of the ring before Vincom was black. Eight `lamp_low` now stand along that lane, every 26 m on the kerb of its west side where nothing is parked, and between them on its east pavement, and two `lamp` stand at the kerb of the forecourt with their arms over the road. None is within a ring. Lamps of 6 m stay below the crowns; the 9 m kind would stand in them.

The TechnoPark fountain has three, the forecourt of Vincom five, and the back lot of Vincom, the Sao Biển promenade and the edge of the old village one each. `tests/look_fight.gd` draws every night fight from its own camera, from four sides and close to a face, and the steps round it; `tests/night_views.json` has cameras for cost.

The concrete of village lanes has poured fields of 3 m, cracks, stains and grain now (`concrete` in `data/finish.json`). `finish.gd` lays the ground rows and the front kinds and palettes of `data/finish.json` over the built town at the start, so such a change needs no new build.

## Lawns and plants: `game/place/turf.gd`, `tools/lawns.py`

Since January 2027 lawns are drawn by Atum World, which took them over from us: the ground by `paving.detailed_lawns`, pavements and asphalt by `paving.detailed_roads`, blades by `lush` of `planting/lawn.gd`, tufts by `planting/tufts.gd`. `turf.gd` turns them on and gives them our maps. What it still writes into the engine's text is for trees, hedges and bark, and two small things for the ground (`PLAIN`, `STIR`).

- **One map says where a lawn is.** The ground and the blades of grass used to ask two different ones. The engine's ground divided plots by a rule (so many metres from a kerb and a wall are paved) and by squares of two metres, while the blades stood where `data/ground/lawn.bin` has a lawn. Where the two disagreed, blades stood on white paving: on about 80,000 m² of the whole town, among them the island inside the hedge of the S1 plaza. `python3 tools/lawns.py PLAY/game` now makes `data/lawns.bin` out of `lawn.bin` and lets roads, paths, kerbs, water and houses cut into it. `turf.gd` gives that one map to both (`paving.set_lawns()`, `Lawn.clear_mask()`). Blades are still counted on 3,300 m² of paving, and about 22,000 m² along the edges of lawns have none. The tool also removes every lawn narrower than two metres and rounds the corners. It takes 20 seconds. Run it again after a new town build.
- **Mown grass near and far.** Blades stand up to 9 m from the eye on `--middle`. Between 2.5 and 7 m the ground under them turns from the even, darker green that they need into a lawn of its own: two looks into the scan of the lawn at two heights make tufts that stand before each other, and clumps of 15 and 37 cm and soft worn places some metres wide follow until each is smaller than a point of the picture. Blades are lighter than the ground and lean differently in the sun. Their roots are hardly darker than their tips, for dark roots lay on the lawn like litter.
- **Blades on the ground at one's feet: `paving/sward.gdshaderinc` in the engine, `tools/sward.py`.** The scan of the lawn is soft within some ten metres. `python3 tools/sward.py` draws 1.28 m of lawn from above, blade by blade, and a second picture with clover, by our own dice and out of nobody's photograph (`data/sward.bin`, 0.8 MB). The ground takes its light and dark from them out to 15 m: tips stand before the shade between them, some blades are straw, clover grows in patches that run into the grass, and where a lawn is worn the soil looks through. The strip of lawn that runs out into the sand of the lagoon is drawn by `sand.gdshader` and uses the same. Not on `--cheap`.
- **Tufts out to 60 m: `planting/tufts.gd` in the engine.** Beyond the blades a lawn was a drawn surface. Low tufts stand before each other there, 5 to 10 cm high and one in each square of 19 cm. They are higher and their blades broader by four tenths than the engine has them (`mow()` in `finish.gd`), for with its numbers a lawn in the sun had no blade that could be told from the next from some five metres on. From above they are left out, for seen so a tuft is a comb that lies on the lawn. The scan of the blades near by is nine tenths empty and nothing of it is left from ten metres, so these blades are reckoned in the shader, each as softly as a pixel is wide; far off a pixel holds a share of many. Tufts turn to the eye by and large, for seen from its end a tuft looked like a leaf on the lawn. The meshes of the rings (16, 36 and 64 tiles, without those that would be empty) are made at the start, and nothing after that; those without a lawn under them are left out. They stand by the same map as the blades. Not on `--cheap`.
- **Lawns from 12 to 60 m (pass twelve).** Seen along itself a scan that lies flat is smeared sideways, whatever is done to its colour, so a far lawn was a soft green sheet. Two more rings of tufts stand there now: one in each square of 50 cm from 12 to 36 m, one in each of 105 cm from 25 to 60 m, a little higher and with broader blades (`DEFAULT_RINGS`). At that angle few are enough, for each hides what is behind it. They come and go one by one over ten metres and more, and wear the colour of the ground under them, so no ring shows. What they cost are mostly the corners of tufts that lie over a street and are nothing: with tiles of up to 34 m nearly every tile held some lawn and was drawn, and a rainy street without a lawn paid 0.4 ms. So tiles are 10 to 15 m wide (`parts`).
- **Rows that are only reckoned: `paving/lawn_rows.gdshaderinc` in the engine.** Between those tufts the ground itself still has to look like grass. From 12 to 95 m its shader follows the line of sight through up to four rows of tufts, 27 cm apart, which lie still in the world and take their height from the scan. The first one that is high enough is seen: light at its tip, darker at its foot, darkest between two. Against the sun one sees their dark sides, with it the lit ones. Beyond 95 m nothing of it would be left in a point of the picture.
- **Worn lawns: `anka_lawn_thin()` in the engine.** Photographs of the estate show lawns that are short, full of straw, and thin where people cut a corner or step over a kerb. It says where, for the ground and for the tufts alike, in three sizes from some metres down to a hand's breadth. Few and low tufts stand there. It uses two patterns (`clump`, `crumb`) that the ground reckons for its tufts anyway. Two of its own cost 0.15 ms on a lawn.
- **`--cheap` keeps the lawns and crowns it had** (`PLAIN` in `turf.gd` takes worn places and rows out of the engine's text, for it has no switch for these alone; and no `BUNCHES` or `TRADE`). Everything together had cost it 0.2 ms in every view.
- **Lawns and leaves under lamps.** The lamps are warm, and all grass and leaves in their light were mustard or neon yellow. `set_lamplit()` (lawns, blades, tufts) and `NIGHT` (leaves) take red away and give blue back while the lamps are up.
- **No yellow bands.** The built town tints its lawns by up to 3 to 1 in red. `over.ground.rows.grass.drift` in `data/finish.json` takes that down to 1.32 without a new build.
- **Crowns with sun in them.** Leaves let through 2.6 times as much sun as in the engine, and more light of the sky reaches the inside of a crown, which was black. By night both stay as they were near lamps. Where MetalFX Temporal gathers, each point of a distant leaf has its own threshold in every frame, so a crown gets fine holes and soft tips in place of flat clumps. Shadows keep the fixed threshold.
- **Leaves near the eye** (`CLOSE` in `turf.gd`). From 14 m on, and fully from 5 m, a crown is no longer lit as one round thing. Leaflets of palms are lit by the plane in which each lies. All other leaves lean more than twice as strongly by their picture of slopes, and take a lighter or darker tone from it. They are glossier, but only where their upper side looks at the eye: a leaf seen from below was as white as the sky otherwise. A card seen along its edge looked like a ribbon and now goes.
- **Trees from some 20 m on (pass twelve, `BUNCHES`, `BUNCHES_FAR`).** They were clumps of one neon green with a blue sheen. Photographs show darker and more olive crowns, almost black inside, with bunches of leaves that catch the light. Each bunch now keeps the light and dark of its own picture, measured against the mean of the whole spray (near form) or against a coarser copy of itself (pictures beyond 75 m), the inside of a crown gets less of the sky, and leaves far off mirror a quarter of what they did. All leaves lost a fifth of their colour (`DULL`). Gaps are open again: pictures of far trees had been made fatter than they are, so that they would not fall apart. Near, middle and far form get the same treatment, so no change can be seen where one takes the other's place.
- **Bark** (`BARK`). Trunks were smooth and brown. Bark now turns grey in streaks and patches, and its cracks are darker than its ridges.
- **Lawns from some ten metres on.** A tuft is less than a pixel there. The scan of the lawn, three and twelve times as large, lays cushions of grass over it that are lighter and darker and lean to the sun or away from it. Full from 24 m. Not on `--cheap`. A far lawn is still softer than in a photograph.
- **Dust and spills on asphalt.** Photographs of these roads show a mid grey with pale clouds of dust that wheels have drawn out, dark spots where something dripped, and hardly a patch. The wide scan of the ground, bent by itself, draws the clouds, the two tracks of the tyres stay clearer of them, and one square of 2.3 m in five has a spill of 5 to 34 cm. When it is wet the dust goes. Not on `--cheap`.
- **Roads at a low angle.** Asphalt was one dark grey from one's feet to the end of the street. At a low angle one sees the worn tips of its stones and not the tar between them, so it is up to half as bright again far ahead.
- **Litter gets wet** (`SOAKED`). Fallen leaves, paper, benches and piers of fences kept their dry colours in the rain, and leaves were the brightest spots of a wet pavement at night. What looks up is now half as bright when all is wet, and shinier (`novino_wet` of the engine's `ware.gdshader`).
- **No white spots before leaves on a wet road.** They were not on the leaves: where a ray of the reflections on the screen passes behind a leaf it finds nothing, and the road mirrored the bare sky there. Litter is now drawn after the reflections and out of the depth (`finish.litter_last` of Atum World; an engine without it draws the spots as before, and so does `-- --litter-first`).
- **Straight rows on pavements.** The red band and the yellow guide strip wound like snakes beside straight kerbs, for the map that says how far the road is has squares of a metre. Within 60 m the ground now takes the mean of that map over seven places along the street. Not on `--cheap`.
- **Tufts of more than one tone.** Blades near the eye and tufts farther out differ more from their neighbours, and one in twenty is straw. Tufts mirror less sky: those that leaned away from the eye were blue.
- **The map is read only where a plot is divided into lawn and paving.** Read for every point of the ground, it cost up to 0.8 ms at S1.
- **Dots.** Two models of a plant share their pixels by a fixed pattern while one takes the other's place. With MetalFX Temporal the pattern now changes in every frame (`novino_turn`), and MetalFX gathers it into a soft change. Where MetalFX Temporal is not used, the pattern stands still as before. Whoever rides past a tree uncovers a new strip in each frame where nothing is gathered yet, and saw the pattern itself there. So from 3 m/s on the thresholds of leaves and tufts draw together, down to 0.15 of their range at 9 m/s (`novino_calm`, `rides()`; tufts are told by `tufts.set_temporal()`).
- **Dots at the rims of crowns on a ride (pass twelve).** Two causes mended and one left, each shown by pictures in a row (`look_motion.gd -- --middle --only trees_eight --row 12`). (1) With MetalFX a picture is read finer than the points that are drawn, for it gathers several of them. At 8 m/s nothing is gathered, and rims fell into single light and dark points. From 3 to 9 m/s leaves are now read coarser and coarser (`HASTE`), but not near by, where a leaf is larger than a point and only became soft. (2) Where two forms of a tree share its points, the pattern of that was seen: their bar draws together with the speed as well (`TRADE`), and both forms ask the same one, so there is never a hole. (3) Godot takes what stood at the same number of a card's list a picture ago for the same plant. Whenever a tree came into a list, all behind it got another number, and MetalFX was told that they had jumped. `--mix` turns a whole list round on purpose: 119,000 points of that picture are wrong and it takes six pictures to mend. Atum World can keep the numbers now (`finish.steady_plants`, here `-- --plants-kept`), but it is off: in a real ride it changed 300 of a million points, and the gaps it leaves in the lists made the school's view about 0.2 ms dearer. Single light or dark points among the crowns, all twelve pictures of a ride together: 30,547 before, 23,447 now, not quite a quarter fewer. Two levels coarser would take away a third, but then crowns look made of large round leaves.

- **Hedges** (`HEDGES` in `turf.gd`). A hedge is a box with a picture of leaves on it and twigs on top. Where no twig covered it, its edge was ruled, and its upper side mirrored the sky like glass. The whole hedge now waves by some centimetres from metre to metre, the box mirrors a fifth of the sky it did and is as dark as its sides, and where it is seen along its side, the dark between the leaves is a gap that one looks through.
- **Blades of grass in shade** mirrored the sky more than the ground of the lawn does and lay on it grey and blue. They now mirror half as much.
- **More than one green.** Trees along a street differ from yellow and young to dark and old. The change flows over some metres, so that trees in a row differ and the bushes of one hedge do not. Leaves no longer mirror a street lamp beside them, which had made whole palm fronds white at night.

**Green at night.** Leaves and lawns beside a lamp were the brightest and purest green of every night view, as if they shone themselves. Eye and camera see little colour in the dark. So with the lamps up, leaves keep about half of their colour (`DULL`) and let less light through (`SUNLIT`), and lawns keep seven tenths (`set_lamplit()` of the engine's lawns). By day nothing changes, for all of it goes with `anka_lamp_tone` and `lamplit`.

**Crowns beyond 75 m** (`ROUND` in `turf.gd`, over `planting/far.gdshaderinc` of the engine). A far tree is one upright pane with one of two pictures of the plant, taken at right angles. Past the diagonal it jumped from one to the other, its light turned with the eye, and the sun's shade cut it along a straight line. Now each point knows how far the crown bulges towards the eye there. A very small copy of the picture says so, for that is full where the crown is thick and nearly empty at the trunk and the rim. Three things follow from it:

- Going round a tree, bunches in the middle of the crown pass before those at the rim. Each bunch of about a metre moves as one piece, for a shift from leaf to leaf drew leaves out into streaks.
- Near the diagonal one bunch after the other takes its leaves from the next picture, over some thirty degrees, in place of all at once.
- Light falls on leaves as they stand in the world, and shade as on something round (`LIGHT_VERTEX`).

It is drawn with the same two triangles; each point reads two more small copies. `--cheap` keeps the flat picture, and `--flat-crowns` shows it at any level. `tests/look_crowns.gd` draws one tree of each kind from ten sides, as a mesh and as a pane. What the pane still lacks beside the mesh are sharp single leaves against the sky.

## Rain on the ground and in the air

Without more the engine wets the ground in puddles and leaves the rest of the street nearly dry. `paving.wet_film` (ours, in the engine since its third round, turned on in `finish.gd`) lays a thin film of water over all of a paved street, never over lawn, so that sky and lamps lie in the asphalt between the puddles as well. `main.gd` asks for 4,200 drops, draws them with a longer shutter (0.032 s) and gives them at least half of the day's light, because most thin drops were lost with half of the lines.

On `full` a wet street has a real mirror. `--middle` and `--cheap` have none, and until 1 January 2027 their wet roads looked nearly dry at night. Now they show lamps, signs and cars by four things together:

- **The film.** It is broken where the stones look out of it (`f_lies` in `paving/laid.gdshader`), darkens the road by about half and leaves puddles as clear mirrors. Pale slabs of a pavement are three times as light as asphalt when dry and lose nearly four fifths of it, because their pores fill. Small puddles stand where slabs have sunk, and shop windows lie in the film.
- **Streaks of street lamps.** The engine's `skyline.gd` keeps a picture of 256 points for streets (`over_streets`), as it does for water: for each direction, the nearest lamp within 320 m that no house hides. The engine is told of it by `paving.street_lamps()` and draws the light of five such points, long toward the eye and narrow to the side. This is done only while the street is wet.
- **What stands beside the road** comes from the mirroring on the screen (SSR). With MetalFX Temporal each point leans a little otherwise in each frame, never more than the look allows at a low angle, and MetalFX makes one long smear of it. Without that it was a clear picture, and with more of it the lamps had a weave of dots. Some twenty metres ahead a leaning ray finds nothing on the screen any more, and that drew a weave of dots too. So the lean fades out between 8 and 20 m, and squares of two by two points lean alike, because the screen is mirrored at half of its lines.
- **Lamps of the traffic:** see the next section.

The engine's own lamps shine half as strongly in the wet, for the street draws them itself. All of it follows the hour at which the lamps come on, so it is there at dusk too. `tests/wet_views.json` has the views.

**Pools of far lamps.** The sixteen nearest lamps are real. All others are pools that the engine paints over the ground (`roadside/pool.gdshader`), added to whatever lies there, and it knows no rain. A wet road darkens to a fraction, the pools did not, so everything beyond the real lamps was nearly white: on `rain-night` the far lane had 2.3 times the light of the near one (0.67 and 0.29). `wet_pool` in `data/furniture.json` takes them back in the wet. Now both have the same (0.27 and 0.29), and the streaks of the lamps can be seen on the far road too. It costs nothing: it is one number. The pool of a lamp near the eye has no strength, for the real light does its work there, but its sheet of 43 m was laid over the street all the same. `cull_pools` leaves it out.

**Spray: `weather/spray.gd` in the engine.** It was ours until Atum World's third round. Tyres throw up water from a wet road: mist that stays behind and drops in it. One bundle of 25 squares hangs behind each wheel of the eight nearest moving vehicles within 50 m, the player's as well, all in one draw. No particle is simulated. Each square asks the clock how old it is, and that says where it is, how large and how thin. It begins at 3.5 m/s, is full at 14 m/s, and grows with the wetness of the street. The light of the day, of the street lamps and of the headlamps falls on it, and it shines most with a lamp behind it. The squares of a wheel follow one another at nearly even distances: with ages thrown by dice they gathered in puffs, like smoke from an exhaust. In the first twenty pictures after the start one wheel without water is drawn, which nobody can see, so that the first rain has nothing left to compile (`spray.warmup`, set in `ground.gd`). Not on `--cheap`.

On `full` the mirror smears its picture with another pattern in every frame (`paving.mirror_turn()`, called by `turf.gd`), as the leaves do. On `--middle`, where there is no mirror, the engine's film alone would keep its pattern still. So `turf.gd` changes one line of its text there (`STIR`). The pattern used to stand still and lay on the road as a weave of dots. It still did so faintly at night under lamps: the numbers of the pattern turned from frame to frame, but its squares stayed where they were. They move on as well now, and what is left are short uneven strokes in the brightest stripe under a lamp.

## Lamps of the traffic: `roadside/beams.gd` in the engine

The engine lights the lamps on a car but not what they throw, except for the player's. Its `roadside/beams.gd`, ours until its third round, adds that, and `ground.gd` tells it the traffic, the rain and the skyline (`step_traffic()`). At night each moving vehicle within 130 m now has a glow round its lamps and the light of its low beams on the road, all in one draw. The twelve nearest that no house hides are told to the wet street, which draws them as white and red streaks. The engine's `skyline.gd` answers whether a house hides one: by the outline of the high houses, which is reckoned every ten metres, and by a walk through `data/finish/lies.bin` from the lamp to the eye in steps of 1.5 m, which also knows the low houses of the villages. Each vehicle is asked again every seventh frame, and only in the wet. Parked cars have no light.

On `full` pictures of wet roads showed no streak under the lamps of cars. Why the mirror hardly shows them was not traced. The streaks of the same twelve lamps are now added there too (`paving.car_lamps()`, told by `beams.gd`). Street lamps stay with the mirror.

Behind each tail lamp the road is red for three metres, stronger while the vehicle brakes. Without it the red streak in a wet road began where water mirrors the lamp, some metres nearer to the eye, and hung there by itself. The streak of a vehicle's lamp is also longer than that of a street lamp (rougher film), and its strength bends toward a limit: a hard limit gave each streak the edge of an oval. `tests/look_spray.gd -- --middle --hour 20 --kinds car,motorcycle --from behind` shows both.

## Relief on walls and windows that people live behind: `finish.gd`, `tools/relief.sh`

Large walls were paint. The engine's cells throw a shadow of their own only within 28 m on `--middle`, so the pillars of the school, 60 cm deep, lay on its brown bays like stripes, and a house 40 m off had ledges without an underside. `finish.carve()` turns on what Atum World now has for that (branch `feat/novino-relief`): the shader works out the shadow of every ledge, sill, balcony and pillar from where the sun is, and the dark in the corner behind it. No shadow map and no geometry is added.

- **The neighbour of a wall.** A strip of wall does not know that a pillar stands next to it. `sh tools/relief.sh PLAY/game ENGINE` works that out for the whole town and writes `data/beside.bin` (121 KB, 81,751 of 263,468 strips). **Run it again after every new build of the town.** With a file for another build the game warns and leaves walls without.
- **White paint is not paper.** Sunlit white was as light as a picture goes, so an edge in it or the next house could not be seen. `over.walls.paint` in `data/finish.json` takes white paint down to nine tenths, walls, trims, fences and gate posts alike. Fronts are painted out of three tins that differed by three percent. Now the second has greyed and the third yellowed a little (`tins`). By eye.
- **Plaster is not flat.** All walls take waves of some metres from the scan of plaster, and edges that stand out are worn and lighter. Kept weak: this is a new and well-kept district.
- **Windows.** One in three stands open to the room, the others have veils, curtains left half open, a blind or a shut curtain, and storeys above each other never have the same. Panes mirror the houses that stand across the street, out of the map of heights, and not plain sky. At a very low angle a pane next to open sky is still white, as it is outside.
- **Panes at a low angle (pass twelve).** They could be white although a house stood across the street. The engine finds that house and takes the sky out of the pane's own mirror, but a pane is a metal for Godot, and Godot lets every metal mirror all of the sky at a low angle. The engine's `fronts.occlude_panes` gives such a pane the same share as AO, which keeps the sky out at every angle. Where there is open sky across the street, a pane seen along itself is still as bright as that sky. Real glass is too.
- **Without that engine** `carve()` finds no `carved()` and does nothing, and the town looks as it did, in the new paint. Not on `--cheap`. There `fronts.plain` even leaves the lines for it out of the shaders, for a test that is never true still made them slower.

## Years of rain on the walls: `over.walls` in `data/finish.json`, `fronts.weathered_paint` in the engine

Large walls and painted bands were one even colour. Three numbers in `over.walls` count now without a new build, because `finish.gd` lays them over the built town at the start: `weather` 1.1 (streaks under sills and roofs, dark feet), `mended` 0.12 (patches of repaired render on walls without windows, in a shade beside the old paint and not in raw cement) and `years` 0.12, which is added to the age of every paint. `fronts.weathered_paint` adds fields of bleached and of damp paint, much larger than a window. They are of two sizes that never meet twice, and they lie in the town and not on the house, so no wall repeats its neighbour. All of this is an estimate by eye.

**Clean paint is not concrete (pass eleven).** Until then these numbers were two to four times as high, and the school had a grid of joints 1.9 by 2.4 m: large walls looked like raw concrete. Photographs of the real school and of S1.02 show smooth clean paint with one thin line at each floor. So the fields differ from the paint by 7 percent and no longer by 28, and the walls of the school have one joint a storey (`n pillar` in `over.walls.kinds`).

**What hangs on a blind wall.** Some columns of wall without windows have a rain pipe on its collars, others the cap of a kitchen fan in each storey, with the shadow that the sun gives them. The engine draws them in the wall's own shader (`fronts.fitted`), and no mesh is added. Not on `--cheap`, nor with an engine that does not know the word. Where they hang is drawn by lot: estimate.

## Walls near the eye: `fronts.watched` and `fronts.sparing` in the engine

The fronts of Atum World used to send every window and balcony of each section of the town within reach, also those behind the camera and on the far side of a house. At the foot of the S1 towers that is 16,900 cells, of which about 1,200 are in the picture. Our choice of them is the engine's own since its third round, as long as it is told whose eye counts.

- Each section is cut into stretches of wall, 24 m long and looking one way. Only those that are near, face the eye and lie inside a somewhat wider view are sent. The choice is made anew after 5 degrees or 1.5 m and took 0.7 ms.
- **`watched` is `finish.seat` and not the camera.** `seat` is an empty node that goes where the player's camera goes. The engine asks such a node which camera its window looks through just now. In a cutscene or a fight that is another one. Given a camera, the engine would choose the walls for that camera all the time.
- The last cell before a corner is always kept, because its posts and rooms reach round the corner. Without this rule a window post at Technopark was missing.
- Stretches that were left out are drawn as the engine's flat strip. Only car mirrors, paint and the water's mirror see that.
- `-- --all-walls` sends every cell, to compare.
- **Walls and panes have a program each** (`fronts.apart`, set in `finish.gd`; `-- --whole-walls` leaves them in one, to compare). Pass ten had put relief, curtains and mirrored houses into the one large program of the walls, and the street of villas took 2.5 to 4 ms a picture more. Turning them off won nothing back, because a graphics card keeps room in every pixel for the longest way through a program, also in a pixel of bare wall. Now bare wall runs a program without rooms. Far strips without an opening do the same. `_shell` and `_flat` share a shader, and only the second has `anka_front_flat` set: it keeps the other side of the distance limit, casts no shadows and leaves out both the balcony details and the long stains.
- **`walls.gd` is still here, with 19 lines.** It gives `shopfronts.gd` the two moments it needs: after the records of the shops are read and before anything is drawn from them, and before the engine sets tables before the shops.

## Water without a mirror: `environment/skyline.gd` and `lagoon/` in the engine

On `--middle` and `--cheap` the lagoon used one colour from the horizon and one from above, which was far too pink in the evening. It now asks the same functions as the sky itself for five rays, and puts the town under them as a band. The engine's `skyline.gd`, which was ours until its third round, keeps the outline of the houses round the eye in a picture of 256 points, reckoned on another thread every ten metres. The colours of that band (`TOWN`, `WINDOWS` in `ground.gd`, handed over with `lakes.light()`) were set by eye beside the mirror of the full level. The sky that water asks has the glow of Hanoi and the blue hour in it. Sky and water draw them by the same file of the engine, `lighting/sky.gdshaderinc`, with the same numbers. Single houses are not in it.

In the simple renderer, which is the browser's, `skyline_web.gd` does the work a part in each picture and in numbers that WebGL 2 can blend ([wish 06](engine-wishes/06-skyline-in-a-browser.md)).

**Streaks of lamps.** `skyline.gd` keeps a second picture of 512 points: for each direction round the eye, the nearest street lamp within 600 m that stands within 70 m of water. The water's shader draws the light of five such points on the ripples, by the same law as the path of the sun and the moon. The picture is reckoned on another thread after every metre. `LAMP` sets the strength. Palms and parasols hide some lamps from the water in life. Nobody reckons that, so each lamp has a fixed share between 12 and 100 percent. A lamp behind a house of 7.5 m or more draws none. Where the houses stand is reckoned every ten metres, so the choice may be some metres late.

## Finer lines on a dense screen: `lines()` in `main.gd`

On a MacBook the town is drawn with half of the window's lines and made larger. Until 31 December 2026 this was done by MetalFX Spatial, which guesses from one picture. That guess was the cause of the smeared, painted-looking edges in the distance. Neither the distant models nor the choice of texture sizes had a part in it: with more lines, the same models were clean.

- `full` and `--middle` now use MetalFX Temporal, which collects the detail of several frames. It smooths edges itself, so MSAA and SMAA are off. `--cheap` and machines without MetalFX stay as they were. `-- --one-picture` gives the old way, to compare.
- By itself this costs 2 to 3 ms. Three things on `--middle` pay for it: blades of grass reach 9 m in place of 12 m, the glow is made larger with a simpler filter (also on `full`), and mirroring on the screen (SSR) runs only while the street is wet.
- Do not draw less than half of the lines with it. At 0.45 every edge had a row of dots. FSR 2 was tried and left dots in palms. A texture bias of -0.5 showed little and may cost some milliseconds.
- **The very first start is slower.** Godot needs a second set of shaders for this and builds it at the first picture. With an empty shader cache the menu appeared after 53 to 59 s, against 27 to 29 s before. That happens once on each machine, and the cache grows from 14 to 57 MB. Later starts were about one second slower (14.8 against 13.4 s in one pair on a busy machine). Naming the mode in `project.godot`, or drawing a tiny picture first, did not make the first start reliably faster. One start of the installed game after an update, before the player sees it, would take the wait away.

**Ghosts.** `tests/look_motion.gd` draws a ride at 12 m/s, a turn of 120 degrees a second by day, one of 90 degrees at night and one along the S1 plaza, at 30 frames a second, and then the last frame again at rest. On 31 December 2026 neither people nor lamp posts, trees or signs drew a ghost or a smear behind them. Only the thin bars of the Vinschool fence break up into short pieces while one rides past, and are whole again at rest. Drawing far bars at least one pixel wide and leaving out a share of their pixels in turn was tried on 1 January 2027. It changed next to nothing: MetalFX throws away what it has gathered behind a moving bar. A second trial let far bars grow until they joined to an even veil. It was dropped as well: the bars break up at about 20 m, where they can still be told apart, and a veil that began so near would take away the bars that one sees at rest.

**The slow seconds at the start are mended in the engine** (commit `bf10d98d` of Atum World, in our local tree `integrate/ocean-park`, which `tools/mac.sh` and `Novino.app` run on. It is not published, so a game built from GitHub and the pin alone still has them). `tests/jump_place.gd` prints how evenly the pictures come after the eye has jumped across town, and which part takes the time. For five to eight seconds after the title a picture at S1 took 50 to 70 ms and not 32 to 40. The cause was the finer light copies of all makes of car. The engine read them on another thread, but it put 30 to 37 parts of each make on the card there and asked every one back, and before each answer the card first finishes all its work. The clock showed it under "light", only because that is the first call to the card in a frame. Now the copies are read in main memory, all in one task, and handed over in one frame. The whole bodies follow, the makes nearest to the eye first. Reading all of it behind the loading picture would take 7 to 8 s, and reading each make when it first comes near made one picture of 60 to 100 ms for each new make. The table is under "Frame times".

`fleet.waits` stays above 0 until the last body is there, so `tests/look_place.gd` simply waits for it. With the old engine it may take a picture with coarse cars.

## Inside the car parks: `garage.gd`, `garage.gdshader`

The engine draws an open storey as an empty white box. `garage.gd` reads the same records as the walls (kinds `g open` and `g band`) and puts a storey behind each opening: columns with guard stripes, beams, strip lamps, a red pipe, a cable tray, painted walls, a floor with bays, wheel stops, tyre marks and oil. Every part is one mesh for each cell, drawn as one multimesh for each storey height. The concrete is the scan that the walls use already.

- `STOREYS` says how deep a storey is and whether it has parked vehicles. `life.gd` takes these cars and scooters into its own rows, so they get the same models, plates and dark ground as others in the street.
- The light of the strip lamps on walls and floor is reckoned in the shader. Lamps of Godot's own light only the vehicles, only at night and only within 60 m.
- The house stays solid. Nobody can walk in.
- By day the strip lamps count for a third of what they did (`by_day`, 0.07 in place of 0.2): a car park was as bright inside as the street before it.

## Shop signs

Two of three boards had no words, because the kinds of shop front said so. `finish.gd` now gives every front with a board a sign (`signs = 1`). The words are the names in `data/finish.json`; `finish.gd` reads them there at the start, so a new name needs no new dressing of the town.

- The engine took the first 48 of the 90 names. It takes 96 since `feat/novino-even-start` (`Boards.MOST`), so all 90 hang in the town with our local engine, and with the pin alone once it has moved. `tests/shops.gd` says how many do, and whether the goods behind the glass belong to the name. The picture of the names takes 60 MB on the card for 90 names and 32 MB for 48. The engine makes it on the card in strips of two names a frame. With `feat/novino-walls` another thread has worked out beforehand where each letter goes and has cut it, which took up to 20 ms of a single picture before. They hang after 47 pictures. `tests/names_first.gd -- --again 9` says what the names cost; compare starts only from the second run of a version on, since the first compiles its graphics programs. Their letters take 72 MB more until play begins or goes on after the menu (`_resume()` in `sandbox.gd` calls `signs_done()`): giving them back makes one picture wait for the card, and there the view cuts anyway.
- Accents are whole with the same change. Before, the grave, acute, hook or tilde over Â, Ê, Ô and Ư could be missing (CÔNG TRƯƠNG for CỔNG TRƯỜNG), and dots below were cut off.
- With 90 names most shops wear another name than before, and the room behind it changes with it. What stands before them follows since 1 January 2027, see the next part.

## What stands before the shops: `game/place/shopfronts.gd`, `data/shopfronts.json`

The town was dressed with an older list of 30 names, so a pharmacy could have café tables before it. `shopfronts.gd` now takes everything away that the dressing had set before shops and sets it again when the game starts. It reads the same number of each shop from which the shaders take its name (`row_of()`, 32-bit like `anka_row()`), so things and name cannot disagree. A new name or another order needs no new dressing.

- **The rule is data.** `trades` in `data/shopfronts.json` says which groups stand before a trade and how often, `names` the same for a single name, `share` how many shops of a trade put anything out, `sets` what a group is and who sits there. Food and drink have tables, stools, parasols and carts. Others have a rack, crates, plants, tyres, flowers, a board without a word on it, or nothing. Every shop is treated alike, by lot with its own dice.
- **Room at a low table.** A table for low stools is 0.80 by 0.56 m and 0.56 m high here (`TABLE` in `meal.gd`), for a man's knees stand up to 0.55 m high on a low stool and went through the engine's 0.46 m. The hands, the chopsticks and where they are laid down go by the same number (`HIGHER` in `gestures.gd`). Who eats sits 0.58 m from its middle and 0.17 m to one side, so four knees pass each other, and a third guest sits at a short end, 0.8 m from the middle. New sets keep to these distances. A table moves together with everybody at it (`_put()` in `shopfronts.gd`); before, each thing was shifted and turned by its own dice. Look at them with `tests/look_tables.gd -- --sets noodles,beer,PLACE.N`, from two sides, with the figures of the crowd and with the full ones.
- **Room** was found beforehand: `data/shopfronts.bin` says for each shop which squares of 0.4 m before it are free of streets, lamps, trees, posts, stops, walkers' ways, parked vehicles and the stages of missions. After the town has been dressed anew: `sh tools/mac.sh test tests/find_shopfronts.gd > FILE; python3 tools/shopfronts.py FILE`. If the number of records does not fit, nothing stands before the shops and a warning says why.
- **People** sit only where a seat stands. Not quite half of the groups have guests (`busy`), and `there` of their seats are taken; whoever sells is always there. `life.gd` asks `company()` for them and for the ground that parked scooters keep free. Tables have no collision, as before, so nobody bumps into what is gone.
- **Own goods** are in `wares.gd`: a blank folding board, a clothes rail, buckets of flowers, boxes and tyres. Everything else is made by Atum World's `trade.gd`.
- `tests/shops.gd` asks each shop whether what stands there belongs to its name. `-- --old` shows the town as it was dressed, and fails.
- **Cost.** `tests/cost_shops.gd` has the old and the new things ready in one opening and shows them by turns, `--middle`, new against dressed in ms: S1 row +0.8 ± 0.6, Hải Âu row -0.1 ± 1.2, Old Village row -1.0 ± 0.8, `s1-garage` +1.0 ± 0.8, `s1-plaza` -0.6 ± 0.7, `sapphire-court` -0.9 ± 0.8. In S1 eight guests sit near the eye where nobody sat before. Fewer guests: lower `busy`.

| `jump_place.gd -- --middle --once --each`, ms | engine before | `feat/novino-shopfronts` |
| --- | --- | --- |
| pictures while the names are set | about 36 | about 41, single ones to 52 |
| the picture after they hang | 79 to 123 | 34 to 44 |
| pictures until they hang | 14 to 20 | 46 |
| the 10th and the 18th picture | about 65 | about 70 |

## Places of the story: `game/place/named.gd`, `data/novino/story_places.json`

Names and trades are dealt out over ten thousand shops by one number each, and that number knew nothing of the story: My's café was a housewares shop with the sign ĐỒ GIA DỤNG. `story_places.json` now says what has to be where the story plays.

- **`shops`** gives a strip of the fronts a name of `data/finish.json`. `named.gd` puts in the number that deals this name, before the first front is drawn. Sign, goods, room and light follow from it, at no cost. Among the numbers that deal a name it takes one with which the shop is open as long as any is. A strip is given by its number and by the middle of its foot. If the town is built anew and the two disagree, nothing changes there, a warning says so and `tests/story_places.gd` fails.
- **The list of names did not grow.** The name of a café on it would hang a hundred times in the town, and every other shop would get a new name. The place's own name hangs beside as a board of its own (`made`: `sign`), word for word from `story/loc/ui_vi.json`. The test checks the words.
- **`made`** also knows `awning`, `glow` (what windows throw on the paving, by real lamps through `porch.gd`: only at the café, for each lamp costs wherever it reaches and the engine paints a glow before every open shop anyway), `basin`, `pier` and `seat`. **`sets`** are groups of `data/shopfronts.json` or groups of their own, and take their ground before all other shops do. **`clear`** is ground where no car parks.
- **Stages.** The camera of a talk stands at the z end of a stage. At eight places it looked away from what the place is called after, or stood inside a shop. Those rows of `stages.json` say `"by": "hand"` now, which `tests/find_stages.gd` respects. `friend` in a row says where somebody waits who is out at this hour, if the usual step aside would be on a road. After a change of stages `data/shopfronts.bin` has to be made anew (see the part before).
- **Letters.** Anton, Be Vietnam Pro, Lobster, Oswald and Pacifico can be made as solid letters with all accents. Baloo 2, Bitter and partly Playfair Display cannot: outlines of accents cross, and Godot leaves letters out.
- `tests/story_places.gd` checks names, words, ground, rings, stages, cameras and parked cars. `tests/story_places_views.json` has each changed place as one comes to it and as the camera of a talk sees it, by day and in the evening.

| Place | What the story calls it | What one sees now |
| --- | --- | --- |
| `haiau_cafe`, `haiau_closing_shift` | Quán Cà Phê Hải Âu 2; Sân Trước Quán Hải Âu | **Changed.** Three bays with a café behind the panes, one long green board with the name, striped awnings, a lit sign across the pavement at each end, tables with guests and plants on both sides, a menu. The middle is free for the story. The fight follows the shopfront between the two sets of tables. The menu easel stands beside the east set |
| `haiau_scooter_cruise` | Đoạn Phố Hải Âu 2 | **Changed.** The pavement east of the café, with its awnings and palms behind. The camera had stood in a shop |
| `haiau_2` | Phố Hải Âu 2 | The street with its row of shops, and the café across it |
| `haiau_start` | Vạch Xuất Phát Hải Âu 2 | Open road. Gates and a line come with the race; before it nothing shows a start. Left, see below |
| `s1_coffee` | Quán Cà Phê Chân S1 | **Changed.** Café in three bays at the foot of S1 with its board, parasols and guests. It was a snack shop, a scooter repair and a noodle shop |
| `sapphire_s1`, `sapphire_s1_plaza`, `sapphire_court` | Tòa S1.02 Sapphire; Sảnh S1; Sân Bóng Rổ S1 | The tower, its plaza, the court |
| `masteri_waterfront` | Masteri Waterfront | Towers and water |
| `vinschool_gate` | Cổng Vinschool | **Changed.** The name hangs on the fence. It hung only over another court |
| `vinschool_yard` | Sân Trường Vinschool | The yard between its wings |
| `vinschool_bench` | Ghế Đá Cánh Tây Vinschool | **Changed.** Two stone benches by the west wing, where there was none |
| `brighton_gate` | Cổng Phụ Brighton | **Changed.** The name hangs on the fence. The red school behind it was there |
| `vincom_plaza` | Sảnh Vincom Mega Mall | The mall, its plaza and the roof on a trunk. Its own name is nowhere |
| `vincom_bay` | Bãi Hậu Cần Vincom | **Changed.** Crates and parcels by the wall of the mall and on the paving. There is still no dock |
| `vincom_snacks` | Góc Ăn Vặt Vincom | **Changed.** Three carts with stools by the roof on a trunk, where there was only paving |
| `technopark_lobby` | Sảnh Tòa TechnoPark | **Changed.** A hall behind the glass that one walks into, see "The lobby of the TechnoPark" below. It was the paving under the canopy, before painted shop shelves |
| `technopark_blue_hour` | Sân Ngôi Sao TechnoPark | The terrace |
| `technopark_fountain` | Đài Phun Nước TechnoPark | **Changed.** A round basin with a bowl from which water falls. It stands behind those who talk, 14 m from the middle of the ring, between the forecourt and the wall |
| `vinuni_lawn` | Bãi Cỏ VinUni | The lawn before the university |
| `vinuni_arches` | Mái Vòm VinUni | **Changed.** The gate, and beside it the two arcs of columns with a stone floor and lamps in the beam. Long's gym crew trains between the columns (`crew`, `fight`) |
| `ocp23_bus_stop` | Bến Trả OCP 2-3 | The stop with its shelter |
| `ngoc_trai_villa` | Biệt Thự Ngọc Trai | **Changed.** A street of villas with their fences. It was a bus stop before noodle shops; the anchor moved 95 m to the nearest villas |
| `ngoc_trai_lake_walk`, `ngoc_trai_sunset`, `ngoc_trai_pool` | Đường Dạo Hồ; Bờ Hồ; Vườn Bể Bơi Ngọc Trai | Path, shore and pool |
| `saobien_shop` | Tiệm In Sao Biển | **Changed.** The print shop with its board, a lit sign and shelves of paper. It was a lawn; the anchor moved 26 m across the street, and the fight is before the shop with a ring of 5.2 m instead of 11 m |
| `saobien_promenade` | Phố Đi Bộ Sao Biển | The promenade |
| `saobien_smash_yard` | Bãi Sau Sao Biển | **Changed.** Crates and parcels before a shutter and a parcel service. It is still the front of a row of shops and not its back |
| `lagoon_gate` | Cổng Nam Biển Hồ | **Changed.** Two pillars over the road with the name on both sides, lit in the evening. Cars and the van drive under it |
| `lagoon_beach`, `lagoon_pier`, `lagoon_dusk_pier`, `lagoon_palm_huts` | Bãi Cát; Cầu Cảng Tròn; Đầu Cầu Cảng; Chòi Lá Dừa Biển Hồ | Beach, pier and huts |
| `old_village_edge` | Đầu Ngõ Làng Cũ | The mouth of the lane |
| `old_village_shack` | Xưởng Chú Tám (Ngõ Cũ) | **Changed.** An open workshop with the board XƯỞNG CHÚ TÁM, tyres and crates, behind the mat. It was a Korean school and housewares, and the camera looked at a bare wall |
| `old_village_noodles` | Quán Bún Ngõ Làng | **Changed.** Noodle shops with the board, and a stall with low tables in the yard. It was a nail bar |
| `old_village_bun_cha` | Góc Bún Chả Làng Cũ | **Changed.** A bún chả shop with the board and a cart. It sold shoes |

Left as it is: the start line of Hải Âu (a painted line would lie on the road all the time and the race brings its own gates), the name of the mall (no text of the game has it alone, and it is a real mark), a real loading dock (the mall has glass all round there) and the back of Sao Biển (its block has no yard).

**Talks at the Brighton gate** were filmed through the fence: the stage stands 1.1 m inside it and its camera outside. The row has a `talk` of its own now, `[-808.5, 151.5, 4.15]`, in the yard. Fence, street and the board with the name lie behind the people. Stage and ring are where they were.

**Rooms need the names.** Until all names of the shops are made, some fifty drawn pictures after the start, every room behind a pane has goods at random and no board has a word on it. In the game that falls into the first seconds after the start, but a tool that takes pictures has to draw until `fronts.named()` says yes, as `look_place.gd` and `look_scenes.gd` do.

### The lobby of the TechnoPark: `game/place/lobby.gd`, `tools/lobby.py`

M10 says that Phong walks past the guard into the lobby and up to a projector. Behind the glass of the west entrance there was only a painted picture of shop shelves. Now there is a hall, 22 m wide and 17 m deep, and one walks into it from the plaza at any hour and without a loading picture.

- **What is in it.** A glass front with a sliding door that opens by itself. A floor of stone plates, a white ceiling of 4.9 m behind the glass and 6.4 m over the hall, with lines of light. A reception desk before a wall of wooden slats with the name of the tower. Four gates with glass flaps, and a glass fence on both sides of them, so that nobody gets past. Lifts, seats, plants, a stair of 17 steps, and a gallery with a low stage, a screen, chairs and the projector. The only words are ones that the game already had: the name of the tower, the title of the gala, and the sheet that the USB drive shows.
- **Town data stays as it was generated.** The town has walls inside the building, 5 m apart and seen by nobody. They are records in memory. `named.gd` takes away those that stand in the hall, and the lowest storeys of those that go on above it, before the first front is drawn. `hollow` in `story_places.json` names them by number and says where they have to be. If the town is built anew and the numbers mean other walls, nothing is taken away and a warning says so.
- **Light.** `tools/lobby.py` draws the room and bakes two lights for it with the baker of Atum World (`tools/roomlight`): that of the sky through the glass, and that of the lamps. `lit()` mixes them for the hour. The sun comes in as the real light with real shadows. The gloss of floor and stone mirrors a simple copy of the room and the plaza (`lobby.gdshaderinc`). Four lamps fall only on people.
- **The gallery was almost black,** by day as well, for its back wall, carpet and ceiling were all dark and its lamps shone only on the carpet. It is a pitch room with the lights down now, not a cave. Grey felt lies round the screen and oak slats on both sides of it, washed by a hidden slot of light. A pale raft hangs under the ceiling over the chairs, with four lines in it and light from its upper edge on the ceiling. Small spots stand along the end wall. In the hall below, the lines hang half a metre under the ceiling and light it as well. All of that is baked. The screen lights floor, stage, wall and chairs in `lobby.gdshader` (`from_screen`, four points, no shadows), and the faces that look at it by one real light which falls on people only. Its colour goes with the slide: blue for the title, pale for the invoice (`_shines()`).
- **The moon** throws shadows only at the full level of detail, so at the others it shone through the walls and made white stone blue. The room is on a render layer of its own (`INDOORS`) that the moon does not light. The sun always has its shadows.
- **The light fins of the tower** (`techno fins fold west` in `data/landmarks.json`) began at 5 m and hung into the hall. The first ten metres of that row now begin over the roof of the entrance. The file belongs to the Hanoi project and stays as it is; the other numbers stand under `instead` in `data/novino/porches.json`.
- **Walls.** `data/novino/lobby.json` has floors, walls and furniture, and the same tool writes it. Feet, guards and the camera ask `footing` for them. They are in its list only while somebody is within 70 m, because everybody in town goes through that list with every step.
- **Finding the gallery.** In M10 the existing goal plate points through the entrance, the wide gate, around the foot of the stair, then to the projector. It leads back out through the same openings. The walker’s position and the guard’s decision are enough to recover the next turn after Continue. The projector is 1.36 m beyond the wall downstairs. The 1.35 m offer cannot reach through that wall.
- **A save in the hall.** The first picture can come before the first step. After the story is read, `main.restore` asks the lobby to put the steps and walls in place and set the doors and screen before placing the walker. The title and the hand load both call `fill`, which shows the completed room while the curtain still covers it. The test below writes its own two saves, continues on the gallery and loads the stair from across town.
- **The story.** The gates stay shut until the guard has seen the badge (`m10.lobby`). Then the wide one opens for the player. Long and his investors are upstairs as long as `swap_usb` or `exit_plaza` lasts. Once the drive is in (`m10.deck_swapped`), the projector cycles through Nam's first slide, the invoice and his other two slides. The words come from `missions.m10.slides` in the activities file. The drawn save test checks their order and the return to the first slide.
- **Far away** there is one sheet with a picture of the hall behind the glass, from 130 m on. The file is read 240 m before the door, in a thread, and put up one piece a picture. `tests/cost_lobby.gd` measures what the place costs with and without it. On a GTX 1650 at 1280×720 and the middle level, the graphics card needed this much more with it: nothing from 500 m and 200 m, 0.4 ms at 60 m (of 14), 0.1 ms at 15 m. In the hall and on the gallery it needed about 1 ms less, for the walls hide the town.
- **The people in it** were the dear part: to move one costs a millisecond or more. Those further off move every second, fourth or eighth picture and not all in the same one. That brought the gallery with its 13 people from 15 ms a picture to 2.6, and the hall to 0.5.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 tools/lobby.py WORK --light draft --rays 96    # room and light, with numpy, Pillow and embreex; ten minutes on acer-aspire. 48 rays leave spots beside hidden lamps
PYTHONDONTWRITEBYTECODE=1 python3 tools/lobby.py WORK --walls        # only walls and floors
sh tools/mac.sh test tests/test_lobby.gd -- --play
sh tools/mac.sh test tests/test_lobby_load.gd -- --play --prepare
sh tools/mac.sh test tests/test_lobby_load.gd -- --play --test-fade
sh tools/mac.sh draw OUT tests/test_lobby_load.gd -- --play --cheap
sh tools/mac.sh draw OUT tests/look_places_story.gd -- --play --middle --views res://tests/story_rooms_views.json --hour 10,15,18.5,21
```

### The colonnade of VinUni: `game/place/colonnade.gd`

The text of M9 puts the gym crew into the colonnade. It is the pair of arcs beside the gate, and the crew stands in the south-eastern one, between the columns. The arcs got a floor of stone plates in the lawn, and round lamps in the beam over every bay, half of which are real. During M9 there are rubber mats, a bench with a bar, weights, bags and bottles. What is heavy is known to feet and camera.

The slabs stand 0.137 m above the lawn. Nearby bays register that height with the town for walkers and for the mesh of the fight, including in headless play. A bay leaves the floor index when the player moves away. The fight follows the paving along the arc, centred at radius 39 m. The playable ground measures 9.2 by 5.8 m, including the rounded ends. A ring with columns in it is new: a stage whose row in `missions.gd` has `pillars` gets round solid columns, nobody comes on in one, and the camera goes neither into a column nor behind one (`street.gd`).

## People at night: `game/place/faces.gd`

Two weak lights without shadows go with the camera, one beside it and one from behind the people. They fall on a layer of their own that only people wear, so ground and walls get nothing of them. They are stronger where few lamps stand near, reach 60 m, and are off by day and in films, which bring their own lamp. `DARK` and `LIT` are their strengths.

```sh
sh tools/mac.sh draw OUT tests/look_night.gd -- --play --at sapphire,beach
```

## Painted, plastered and played on: `game/place/ware.gdshader`

It takes the place of the engine's `roadside/ware.gdshader` for street furniture, play courts and landmarks, and reads the same meshes. It adds blotches, grain, rain streaks, dirt at the foot of walls, joints between plaster fields (`joints`, metres across and up, set in `landmarks.gd`), scuffs on courts, and water after rain (`wet`). `worn = 0` shows a surface as the engine draws it.

## What costs what

- Every level has the white balance, the exposure table, the blue hour, the city glow, the moonlight, the new water and shore, the lamp glow and the longer shop light.
- Only the full level has the mirror, the shadows of the moon and the second contact shade (`finish.depth = "both"`).

## What Atum World should take over

The slow start, the number of names and the accents were changed in Atum World itself, on `feat/novino-even-start`. These parts are useful for every place and would be better in the engine too:

1. **White balance and the exposure table** in `lighting/light_rig.gd`. Today each game has to extend the class to photograph its light.
2. **Twilight.** Between 6 and 14 degrees under the horizon the model's sky is much darker than on a photograph. `dusk` in `look.json` covers that up, a better model would remove the need.
3. **The level mirror** and the film on wet streets are in the engine since its third round and are used from there.
4. **Moonlight as a real light with shadows.** The engine has a moon in the sky but nothing it shines on.
5. **The ripples' path of sun and moon** and no net of sunlight on the bed at night are in the engine since its third round and are used from there.
6. and 7. **The reach of the light of shops** and **only the walls that the eye can see** are in the engine since its third round and are used from there.
8. **The dark at the foot of things** (`lighting/foot.gdshader`) should take no light from an `AreaLight3D`. Its own `light()` is not asked about those, so every car, post and trunk within reach of one stands in a pale box. Nothing here uses such lights now.

## What a frame costs

`tests/cost_place.gd` leaves out one thing after another in a single run, in another order each round, and prints the median and the range of what each saves. A name of two words is written with an underscore. `nothing_too` changes nothing: what it seems to save is noise, and other numbers of that size say nothing. The line `calm` compares only the quietest quarter of the rounds, for other work on a shared machine only ever adds time. `engine_shops` and `engine_ground` draw the shops and the ground as the engine does, without the settings in `finish.gd` and without `turf.gd`, and `even_walls` leaves out the fields of bleached and damp paint. `--lines 1` draws all lines of the window, so that the cost of a shader shows four times as strong against the same noise.
 `pass_seven` leaves out light under roofs, spray, tufts and the new near leaves together; `porch`, `spray`, `tufts` and `near_leaves` each by itself. `pass_ten` leaves out relief on walls, dressed windows and the blades on the ground together; `flat_walls`, `old_windows` and `old_lawn` each by itself. `--views` takes another list of cameras.

`--tight` draws the pictures one right after the other without waiting for the screen. **Use it when the screen of the MacBook is locked**, where pictures otherwise come in steps of 33 ms. `--alone walls` leaves out everything but the groups of that name (`--list` names them; a name that nothing has is an error). `--off walls:NAME` draws walls with other programs, out of `tests/programs/NAME` (not in the repository): the engine's `cell.gdshader`, `shell.gdshader` and `front.gdshaderinc` of another version. Compare two such names with each other and not with `nothing`.

```sh
sh tools/mac.sh draw OUT tests/cost_place.gd -- --view s1-plaza --middle --list
sh tools/mac.sh draw OUT tests/cost_place.gd -- --view s1-plaza --script --off "every_cell,ssr,lawn,walls,half_the_lines"
```

Two whole programs, such as a release and the work after it, are compared by `tools/cost_pair.sh`. It runs on the measuring machine, where `tools/mac.sh sync` has made a lane of each (`pwd | shasum | cut -c1-8` in a checkout says its name). Both draw the same views in turns under one drawing lock: `ssh HOST 'sh -s' -- OLDLANE NEWLANE lagoon-pier,s1-plaza 8 --middle < tools/cost_pair.sh`. The views are those of `tests/switch_views.json`; `'LIST=evening_views sh -s'` takes those of `tests/evening_views.json`.

S1 plaza, MacBook Air M2, window 2560 × 1440, 2026-12-31, on a quiet machine. "Old" and "new" are the walls sent the engine's way and ours, alternating in one run of nine rounds (the range is over the rounds):

| Level | Old | New | Saved | Triangles seen |
|---|---|---|---|---|
| full | 31.6 | 25.0 | 6.6 (4.7 to 6.8) | 4.01 M to 2.36 M |
| `--middle` | 30.2 | 24.5 | 5.8 (0.0 to 6.3) | 3.63 M to 2.21 M |
| `--cheap` | 20.2 | 19.6 | nothing beyond the noise | 2.22 M to 2.01 M |

The table under "Frame times" shows 48 to 51 ms for the old plaza because other work ran on the machine. While it was busy, `--middle` took 28.6 to 49.1 ms with the new walls and 35.1 to 60.4 ms with the old.

What is left on full, each left out by itself: half the lines 8.3 ms, all walls 6.4, the lawn 2.5, walkers 1.4, cars 1.3, reflections on the screen (SSR) 1.2, contact shade 0.3. The sky in the water costs 2.3 ms at the pier on `--middle`, the light on people 0.4 ms at most.

On a busy machine the traffic's own script (`fleet.gd`, 5 ms) and the reflections looked dear. On a quiet one all scripts together take 3 ms, and leaving them out saves nothing. The reach of the walls on `--middle` and that of the richer cars were tried shorter and saved nothing, so both stayed.

## Frame times

### First car sounds, 2 January 2027

The sound step in S1 frame 24 took 25.06 and 26.41 ms on two public rides. Timing each part separately on a warm machine showed two passing-car recordings read in that step. The whole sound step took 0.576 ms on the warm replay, including 0.343 in the pass update. [Sound](../game/place/sound.gd) now asks the existing bank for all seven clips at setup. They occupy 1,092,400 bytes in the bank. The same step then took 0.220 ms including 0.021 in the pass update, with no first reads. The first 50 random choices were identical. This removes synchronous clip reads from the road. The warm comparison cannot attribute the entire earlier stall to those reads.

The public run after raising the probe, before moving these reads, took 64.71 s after warm-up at a load of 4.67 → 5.25. Median 29.59, p95 32.86, p99 38.91, maximum 47.26 ms. There were 19 frames above 40 ms. This illustrates the remaining variation on a shared computer. A run with concurrent compilation is recorded separately in the build-volume study.

### Fewer reflection updates while riding, 2 January 2027

On `--middle` the shared vehicle probe now stays at the last capture point for up to 150 drawn frames or 40 m of travel, whichever comes first. This is for scooters and the view from inside a car above 4 m/s. Slowing to 3.5 m/s, leaving the vehicle, a camera cut or a jump brings a new request. The two speeds keep small changes at 4 m/s from continually restarting it. [Finish](../game/place/finish.gd) lets Atum collect and clear the roof offers each step and holds the update until then. Godot would redraw on moving the probe itself. The horizontal box widens from 28 to 96 m while held, so the player stays inside the 5 m blend border. Atum World leaves its reflection-only copies where they are while the probe is complete. The renderer still takes all six views together when it updates.

**Where to take the picture.** The scooter sheet puts the top of the vehicle at 1.127 m. Adding 15 cm as for a car put the shared probe at torso height. At S1 frame 168 the silver car on the right and several parked vehicles turned almost black. The moving scooter now takes the picture at 2.1 m, clear of the helmet, with a box 16 m high. The roof, paint and window reflections returned in the same frame. The different origin changes highlights on nearby cars. Positions, lights, draw distances and vehicle models are unchanged.

**A car seen from outside needs a shorter interval.** At 8 m/s a 135-frame hold carried the bright sky of Vincom onto a shaded roof 36 m away. In the comparison strip the roof went dark over frames 137–139. The outside view now asks again after 8 m, or earlier when the existing sun visibility test changes. The large jump was gone in the same strip. Reflections still change in steps, and an exterior car view can still hitch more often than the scooter. No rear-view camera was slowed. The three mirrors have their own viewports. The comparisons include the Vincom canopy and S1 in daylight and at night, a turn of the eye towards the driver's mirror and the first pictures at a stop. The earlier interval of 135 frames was used for the cabin comparison.

**Scooter measurements.** Repeat the four-leg test below with the same 2,340 moving frames. It now checks the update count, that the scooter stays within the probe, and the response to a camera cut, jump and slowing. Each new request toggles Atum's `max_distance`, even at the same position. The count dropped from 117 to 16 (0.68%). All four legs requested at frames 0, 150, 300 and 450. Frame times below exclude the first five seconds of the first leg, in ms. The before build is `fdaad4f`. The 150-frame run used `8d84263`, before the correction to capture height. Each load pair is taken at the request and return of the shared MacBook window.

| Public run | Load | Seconds after warm-up | Median | p95 | p99 | Maximum | Over 40 |
|---|---|---:|---:|---:|---:|---:|---:|
| Before | 5.65 → 3.48 | 65.56 | 29.58 | 36.85 | 43.52 | 48.64 | 65 |
| First trial, 135 frames, busy host | 20.44 → 7.90 | 77.50 | 34.02 | 50.20 | 59.11 | 85.06 | 439 |
| Final, 150 frames | 4.23 → 2.82 | 67.60 | 30.56 | 35.43 | 38.18 | 51.74 | 14 |

The final run came within 7.62 ms of its median at p99. It missed the 40 ms maximum. Ten of the remaining 14 long intervals followed a probe request. The others were at Hải Âu 459, 465 and 479 (traffic and street activity) and lagoon 100 (including 13.98 ms between post-draw and the next step). The peak on the first trial coincided with a spell of heavy host load. Metal compilation used several cores. That run does not establish a speed change. The drop in refresh count repeated even there. The long frame is still possible because Godot draws all six faces in the same step.

**People.** A separate diagnostic on two held views alternated the whole picture with one group hidden at a time while continuing the poses. Four rounds, ten settled frames per sample, regular draw loop. S1 had four nearby actors plus two riders. The lagoon had eight plus two. On the public run hiding all those figures saved 0.74 and 1.24 ms. Hair alone saved 0.26 and 0.75, clothes 0.10 and 0.27, remaining body meshes 0.08 and 0.23, shadows 0.01 and 0.34. The repeated control differed by 0.12 and 0.09. These overlap. The normal pose step took 2.37 and 4.34 ms of CPU time and expressions another 0.10 and 0.26. None explains a repeatable 100 ms stall. No reduction in nearby people, animation, hair, clothing or shadows. The full timings, frames over 35 ms, diagnostic scripts and public strips are under `/Volumes/NovinoBuild/scratch/no-stutter/second`.

### The single long pictures, 2 January 2027

Godot 4.7.2, Metal Forward+ on the MacBook Air M2, Atum World `577f2ebb`, public cast. Use `sh tools/mac.sh draw OUT tests/ride_frames.gd -- --middle`. The test gives the game's scooter a repeatable path on the lane centre line at 8 m/s, with its rider, chase camera, gameplay, moving traffic and pedestrians. It supplies the steering and position directly, so this is a rendering test and cannot check driving or collisions. The window is 2560 × 1440, half scale before MetalFX Temporal. Vsync is off. One step of 1/30 s per ordinary rendered frame. No forced draws.

Each run has four legs of 585 consecutive moving frames, 156 m each. Hải Âu 2 goes west on 2262. At S1 take 1559, 5867 and 1561. Pass Vincom on 2610 and ride along the lagoon on 1767. S1 is at 07:20, the others at 16:00. There is one untimed title and an untimed fill and 60 stationary frames at the start of each leg. All moving frames count, including the first five seconds. This measures riding on each street, not the jumps between districts. The table uses nearest rank, milliseconds and the MacBook's one-minute load at request and return, including any wait for the shared window.

| Run | Load | Seconds | Median | p95 | p99 | Longest | Over 40 | Longest after 5 s | Over 40 after 5 s |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Before A | 6.68 → 4.34 | 71.82 | 29.62 | 41.95 | 54.26 | 58.10 | 118 | 58.10 | 110 |
| After A | 4.34 → 4.16 | 70.58 | 29.53 | 36.92 | 43.38 | 46.36 | 73 | 46.36 | 65 |
| Before B | 4.16 → 5.40 | 77.55 | 32.32 | 46.52 | 57.12 | 60.14 | 119 | 60.14 | 111 |
| After B | 5.40 → 4.77 | 76.54 | 32.79 | 40.03 | 46.59 | 64.93 | 118 | 49.15 | 106 |

The p99 improvement was 10.88 and 10.53 ms. The median did not improve consistently. After the first five seconds the two changed runs still had p99 43.50 and 46.59 ms against medians of 29.64 and 32.91. Both miss the 8 ms spread and 40 ms maximum goals.

**Why it happens.** The original camera-only test had six recurring hitches on Hải Âu at frames 78, 101, 118, 127, 173 and 211, and three at S1 at 79, 110 and 169. Vehicle paint and glass share a reflection probe. Its position changed exactly two frames earlier in every case. On the scooter, when the nearest vehicle remains the scooter, 5 m between refreshes means every 19 steps. The spike is inside the render interval. The work is submitted earlier than the wait for it. The [renderer in this Godot build](https://github.com/godotengine/godot/blob/ed1daf0bf/servers/rendering/renderer_scene_cull.cpp#L3777-L3848) draws **all six faces in step zero** and spreads the filtering over later pictures. The comment about one face per frame in Atum's `surroundings.gd` predates that behaviour.

**Isolating the cost.** At the stationary cafés a deliberate refresh every 16 frames produced a 51.7 and 51.9 ms third frame against about 25.7 otherwise. With the same probe looking at no geometry the third frame took 28.9 both times. A 16 m limit still took 49.6, a mesh LOD threshold of 36 took 51.8, and a 96 pixel face instead of 256 took 49.1. Those switches change the picture and were discarded. Removing distant traffic from the reflection alone saved about 11 ms, plants 3, walls 3.5 and street furniture 1.5. These costs overlap. The earlier 183 ms interval has no per-frame trace. A separate run saw delays over a second while a Metal compiler used several cores and load climbed above 20. That shows how contention can look. It does not identify the cause of the earlier outlier.

**Since Atum World's fourth round the engine does this itself** (`picture` in `vehicles/distant.gd`), and `_reflect()` is gone from Life. Theirs also works on the full level, and far vehicles are in the picture of the reversing camera again, which ours had left out. What follows tells how ours worked and what it won.

**What changed.** [Life](../game/place/life.gd) kept Atum's batches for the main camera and rear-view mirrors. The renderer used to submit an entire batch on each of six faces because its bounding box covered the world. On middle quality the shared reflection gets reusable instances of the same far meshes, material, pose, paint and lights. Only bounds intersecting the probe's cube are candidates. Godot can then reject each vehicle separately on each face. At the cafés 97 of 348 vehicles intersected that cube. Two alternating stationary trials went from 50.9 to 40.6 and 51.5 to 41.1 ms. There is extra CPU work to update these bounds. No change to distance, occlusion, shadow copies, reflection resolution or refresh interval.

**Reading the trace.** Each `slow` line over 35 ms records the frame number, interval, script time, remaining work to pre-draw, render call and time to the next step in microseconds, then the script breakdown, events, counter changes and shadow draws. `since_probe` counts frames since the probe moved. The stranger update is part of Life. A section arrival, background task or hull creation on the same frame is not proof it blocked drawing. Node and resource counts, additions and removals and net live graphics bytes do not measure disk wait, garbage collection or upload bandwidth. The renderer reports zero GPU timestamps here.

All four runs have the same 117 delayed refreshes over 35 ms. Compare each to the mean of its two neighbours to allow for a whole street running slower. Here is the median extra time per refresh in ms.

| Street | Refresh frames | Before A → after A | Before B → after B |
|---|---:|---:|---:|
| Hải Âu | 31 | 22.22 → 11.76 | 24.26 → 11.50 |
| S1 | 26 | 19.79 → 10.97 | 23.40 → 12.07 |
| Vincom | 29 | 17.87 → 9.32 | 20.18 → 10.62 |
| Lagoon | 31 | 22.95 → 11.94 | 23.67 → 12.71 |

Outside those refreshes, before A had two long draws at the lagoon. After A had one slow step at Vincom 85, including 14.36 ms on strangers. In B many ordinary frames crossed 35 ms as the machine slowed. Before B the two other frames over 40 were Hải Âu 316 (7.45 ms after drawing) and S1 583 (bodies and Life). After B, Hải Âu 13 and 16 were still loading the fleet. Frame 16 made 62 geometry nodes, removed 78 nodes and took 49.52 ms in Life. Hải Âu 30, 39 and 180 and S1 498 and 580 had slower script steps across several parts. S1 24 spent 24.95 ms in sound. Those outliers did not repeat consistently. The different frame numbers give no case for delaying any of those things. Use `--strip 24` for an untimed comparison of 25 pictures per leg. The complete slow-frame ledger, pictures and trial patches are under `/Volumes/NovinoBuild/scratch/no-stutter` on the build host.

**Engine work.** The first part was done in Atum World's fourth round. Atum World can own this selection in `vehicles/distant.gd:513–540` beside the existing low copy and reuse `_twin` at line 157. Then Life can stop reaching into the batches. The remaining six-face burst belongs to Godot. A trial would spread the faces of the single update-once probe over frames before filtering and extend Atum's completion and refresh counters (`surroundings.gd:27–30,132–137`). Multiple probes sharing a scratch cube and moving objects crossing a face boundary need testing. The game and its pinned engine use the stock renderer. There is no measured saving for that proposed renderer change. The title moves less than two metres over the pier. This repair cannot remove the steady cost of its indirect light and water, which are unchanged.

### Hidden streets, 2 January 2027

MacBook Air M2, Metal Forward+, Godot 4.7.2, Atum World `577f2ebb`, public cast. The 2560 × 1440 window draws 1280 × 720 before MetalFX Temporal. With `--middle` the camera now uses Godot's occlusion culling. The occluders come from the existing shadow meshes in [fronts.gd](../game/addons/anka_world/fronts/fronts.gd) (`_lay_boxes`, `_stand_boxes`), already half a metre inside the fronts. Sections with the open parking decks or the TechnoPark entrance stay out. These are real rooms. The sun's boxes would close them. This leaves 53,262 triangles for Godot in 79 static pieces. No change to lights, shadows, reflections, weather, drawing distance, meshes shown to the player or simulation.

**Counting frames matters.** With `RenderingServer.force_draw(false)` even 30 more pictures left `Engine.get_frames_drawn()` at 3. Godot's [occlusion timer](https://github.com/godotengine/godot/blob/master/servers/rendering/renderer_scene_occlusion_cull.h) gives a visible object nine frames of grace. In an initial paired run the cafés still drew everything and saved nothing. With the regular render loop for 16 frames before measurement, the same café view went from 1,179 draws to 718. The study viewports now take the window's culling setting and settle with the regular loop when needed.

**Before and after.** Eight rounds for each view with `--middle --turn --tight`, old and new in turn under one drawing lock. Each took two ten-frame samples per round, with five lead-in draws per sample. The table gives the median of each round's average, the median paired saving and the middle half of those savings. The repeats of the same picture are the noise control. Times are ms per frame. The separate step column gives the median interval over 35 moving steps including scripts in the brief warm-up, one sample each. These study viewport times exclude display pacing.

| View | Before | After | Saved (middle half) | Visible draws | Step before → after |
|---|---:|---:|---:|---:|---:|
| Hải Âu cafés, 16:00 | 27.59 | 24.32 | 3.28 (3.23–3.32) | 1179 → 718 | 29.62 → 26.26 |
| S1 plaza, 07:20 | 24.99 | 23.29 | 1.76 (1.57–1.80) | 864 → 605 | 26.73 → 25.23 |
| S1 plaza, rain, 20:30 | 26.25 | 24.44 | 1.83 (1.80–1.85) | 1030 → 675 | 28.16 → 26.54 |
| Vincom, rain, 20:00 | 24.13 | 23.76 | 0.39 (0.34–0.42) | 530 → 350 | 26.44 → 26.13 |
| Hải Âu, rain, 20:00 | 27.75 | 26.69 | 1.04 (1.02–1.09) | 759 → 556 | 29.89 → 28.91 |
| Live title after warm-up | 25.71 | 25.63 | 0.05 (0.03–0.21) | 832 → 828 | 26.65 → 26.72 |

The same-picture controls differed by up to 0.07 ms in the median. The title looks over open water and gained nothing measurable. The two live cameras were about 3 cm apart by the time they were held. This was the real `--play` menu after 95 warm-up pictures, with the title actor and menus. The street views use the cameras of `shop_views.json`, `place_views.json` and `wet_views.json`. The two daylight views still submit 347 and 393 shadow draws, the title 316. The wet views report zero shadow draws in the held frame.

Four street views beat 25 ms in the tight comparison. With scripts running the intervals still exceed 25 ms. The wet Hải Âu redraw needs another 1.69 ms, and the title 3.63 ms to reach 22. Dropping the reflections from the wet road or the indirect light from the title saved about 3.7 or 3.9 ms in isolation but changes the picture. Those tests give upper bounds. The largest remaining drawing costs include the fronts and the water. Their shaders are unchanged.

**What pays for what.** Separate runs of `tests/cost_place.gd`, with each group hidden in turn on the unchanged game. The scratch copy froze the view across switches so the next step could not turn rain reflections back on. Median savings in ms, rounded. These overlap and cannot be added. Grove includes cut-out leaves, wood and their shadows. The leaves use alpha scissoring in the opaque pass. The wet views have no sun shadows. The paint probe is distinct from screen-space reflections (SSR) and wet roads at this level have no planar mirror. Daylight uses screen-space indirect light (SSIL).

| View | Sun shadows | Walls | Grove | Crowd | Fleet | Furniture | Paint probe | Street lamps | SSIL or SSR | Ground with water |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Hải Âu cafés | 1.8 | 5.7 | 2.5 | 1.0 | 3.7 | 1.0 | 0.8 | 0.1 | 3.6 | 0.4 |
| S1 07:20 | 2.4 | 5.6 | 2.7 | 0.7 | 2.3 | 0.6 | 0.3 | 0.2 | 3.2 | 0.3 |
| S1 wet | 0 | 5.6 | 2.0 | 0.8 | 2.1 | 0.4 | 0.2 | 1.4 | 3.9 | 0.4 |
| Vincom wet | 0 | 3.0 | 0.6 | 0.7 | 2.5 | 0.1 | 0.4 | 1.3 | 2.9 | 0.2 |
| Hải Âu wet | 0 | 3.3 | 2.6 | 0.7 | 3.3 | 1.3 | 0.5 | 2.8 | 3.7 | 0.3 |
| Title | 2.0 | 5.1 | 2.5 | 0.4 | ≈0 | 1.4 | ≈0 | 0.1 | 3.9 | 3.3 |

Metal reports zero for every GPU timestamp, including with `--gpu-profile`. CPU timestamps around each rendering phase show the cost to submit work. They do not tell how long the GPU spent on the pass. These are medians in ms on the original game, with the scripts moving. The title ran out of timestamp slots during startup, before measuring the settled frame. Setup and submission can overlap the preceding picture. The CPU usually finishes its own work well before the card can accept another frame. Repeated draws of the same view without simulation still take almost the whole frame.

| View | Script step | CPU viewport | Depth | Shadows | Opaque | Motion | Transparent | Frame interval |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Hải Âu cafés | 3.06 | 1.45 | .37 | .14 | .23 | .02 | .03 | 29.85 |
| S1 07:20 | 3.16 | 1.58 | .37 | .21 | .24 | .03 | .03 | 26.88 |
| S1 wet | 3.13 | 1.24 | .33 | — | .21 | .03 | .10 | 28.44 |
| Vincom wet | 3.85 | .95 | .18 | .06 | .12 | .02 | .07 | 25.70 |
| Hải Âu wet | 3.77 | 1.10 | .31 | — | .19 | .03 | .08 | 29.88 |
| Title | 3.58 | 1.29 | .23 | .09 | .14 | .02 | .02 | 26.04 |

`--script` put Life on the streets at 1.70–2.65 ms, including 1.08–1.61 for the fleet and 0.29–0.40 for the crowd. On the title Life took 1.81 ms including 0.50 for the fleet. Taking the mesh LOD threshold to 4 saved 0.0–0.1 ms by day. SSIL already runs at half size. Dropping one quality level saved only 0.1 ms. Removing it loses light reflected between buildings. Removing SSR loses wet reflections. At Vincom the porch lights cost another 0.9 ms.

**Engine follow-up.** [vehicles/distant.gd](../game/addons/anka_world/vehicles/distant.gd) gives each visible MultiMesh a huge box and computes tight bounds only for shadow copies (lines 109–122 and 511–570). Letting Godot bound the whole street-life batches saved 0.2–0.4 ms. A temporary test kept only the vehicles whose transformed bounds intersected the camera frustum. It saved 1.3 ms at the cafés, 1.4 at S1 and 1.2 at Vincom, before any cost of maintaining the selection in motion. Doing this in the engine would need stable instance slots for motion vectors, all mirror cameras, and separate shadows and paint copies. The game does not filter traffic.

**Riding past the fronts.** The camera follows the straight sections of Hải Âu 2 lane 2262 and S1 lane 1559, 1.65 m up, 16:00 and 07:20. Each leg has 60 warm frames, then 240 timed frames with traffic and pedestrians, regular render loop, vsync off and a fixed 1/30 s simulation step. The two builds take turns by leg. This tests the street as the camera moves, without player input or the menu. Percentiles use nearest rank. All numbers are milliseconds, before → after.

| Ride | Median | p95 | p99 | Longest |
|---|---:|---:|---:|---:|
| Hải Âu | 29.44 → 26.93 | 30.73 → 58.75 | 54.90 → 98.84 | 55.29 → 182.85 |
| S1 | 28.07 → 26.34 | 29.27 → 27.70 | 49.25 → 48.40 | 50.86 → 50.30 |
| Hải Âu, repeat | 29.54 → 26.95 | 30.55 → 28.22 | 54.74 → 52.23 | 55.12 → 53.15 |
| S1, repeat | 28.15 → 26.49 | 29.46 → 28.10 | 49.02 → 48.06 | 51.39 → 50.48 |

On the first Hải Âu run the new build had 17 intervals over 45 ms in the first 20 frames. The MacBook's one-minute load rose from about 4 to over 17. The repeat at load 3–4 did not reproduce that burst. The other long frames in the first run fell on exactly the same frames in both builds (78, 101, 118, 127, 173 and 211 at Hải Âu, 79, 110 and 169 at S1, counting from zero). Hitches around 50 ms remain. The repeat shows steady riding. The cause of the first spike is unconfirmed.

**Picture checks.** All 43 `--played` views of `tour_views.json`, `thirteen_views.json` and `near_views.json` were compared by eye and by absolute RGB difference. The first comparison averaged 0.562 per channel out of 255, with the largest view mean 1.285. The old forced warm-up and the new regular warm-up give different animation and temporal samples, particularly on leaves, the tower lights and moving people. Both sides of the garage street are still open to view. The fixed-step title's mean difference was 0.063. A separate ride saved every sixth frame at 960 × 540, 40 pairs each street. The mean was 0.108 and the worst pair 0.184. The same trees, parked vehicles and buildings passed in the same order with no new pop visible in those samples. The pixels differ as described above.

### Previous measurements

Pass thirteen (2 January 2027), `--middle`, window 2560 × 1440, against `9e84165`. Two programs in turns, `--tight`, 12 rounds, the same picture twice in each round. New less old in ms, in brackets half of the rounds. The limit was about 0.5.

| View | Old | New less old | Control |
|---|---|---|---|
| `tree-road` | 22.8 | 0.44 (0.36 to 0.56) | 0.05 |
| `haiau-cafes-day` | 26.7 | 0.44 (0.33 to 0.52) | -0.06 |
| `gate-row` | 23.2 | 0.47 (0.36 to 0.56) | 0.04 |
| `plaza-noon` | 24.6 | 0.44 (0.38 to 0.53) | -0.02 |
| `mall-road` | 18.0 | 0.18 (0.12 to 0.26) | 0.00 |
| `fountain-night` | 20.4 | 0.55 (0.53 to 0.61) | 0.10 |
| `forecourt-night` | 16.2 | 0.33 (0.32 to 0.43) | -0.03 |
| `lane-north` | 21.4 | 0.19 (0.15 to 0.32) | -0.02 |
| `leaf-lane-night` | 16.8 | 0.21 (0.16 to 0.31) | 0.00 |
| `lob_hall` at 21 | 19.5 | 0.83 (0.80 to 0.84) | 0.00 |
| `lob_up` at 21 (gallery) | 16.5 | 0.66 (0.62 to 0.74) | -0.01 |
| `lob_over` at 21 | 17.1 | 0.41 (0.39 to 0.57) | 0.02 |

The hall and the gallery take more than half a millisecond for their lamps and things, but they are far cheaper than any street by day, so that stayed. `tests/cost_lobby.gd` says 0.00 for the card on the MacBook, which gives no such times there; measure the lobby with `cost_place.gd` and the views of `story_rooms_views.json`.

The first version took 1.34 at `tree-road` and 0.96 at `haiau-cafes-day`, on a busier machine. Far crowns asked for their picture by slopes (`textureGrad`), and looked for bunches in the shadow pass too, where nobody sees them. Now they ask for one numbered copy (`textureLod`), which for a pane that faces the eye is the same picture: the mean difference is 1.3 of 255 or less.

Night fights (2 January 2027), `--middle`, window 2560 × 1440, cameras of `tests/night_views.json`, against `46f6d74`. Two programs in turns, `--tight`, 16 rounds, the same picture twice in each round. New less old in ms, in brackets half of the rounds. The limit was 0.3.

| View | Old | First | Second |
|---|---|---|---|
| `fountain-night` | 19.2 | 0.95 (0.89 to 0.98) | 0.96 (0.89 to 1.02) |
| `fountain-back` | 20.2 | 1.00 (0.73 to 1.23) | 1.27 (1.07 to 1.42) |
| `fountain-back`, busier machine | 20.9 | 1.41 (1.11 to 1.70) | 1.55 (1.44 to 2.05) |
| `forecourt-night` | 17.5 | 1.04 (0.89 to 1.28) | 0.94 (0.80 to 0.98) |
| `forecourt-evening` | 21.6 | 1.10 (0.84 to 1.27) | 1.24 (1.03 to 2.38) |
| `promenade-night` | 21.2 | 0.14 (-0.03 to 0.31) | 0.09 (-0.22 to 0.47) |
| `village-edge-night` (busy machine) | 22.8 | 0.15 (-1.09 to 0.69) | 0.30 (-0.09 to 0.90) |
| `bay-night` | 21.5 | 0.05 (-0.29 to 0.19) | -0.05 (-0.52 to 0.23) |
| `rain-night` | 32.5 | -0.31 (-0.50 to 0.48) | -0.17 (-0.77 to 0.30) |

So the fountain and the forecourt miss the limit by 0.6 to 1.2 ms. Each has three lamps where the ground had none, and with them they are still among the cheaper views of the town. Switched off one by one within one run (`--off story_lamps`), the three cost 0.9 at the fountain, about 0.3 each. Before the sheets of near pools were left out, the same pairs read 1.6 at the fountain and in the forecourt and 1.0 on the promenade. Tried without gain: real lights no farther than 60 m, no gloss of lamps on dry ground. A shorter reach (0.8) or a narrower cone (60°) saves 0.6 to 0.7 and takes the light off the faces, for the lamps stand 12 to 13 m from the middle of the ring.

Chú Tám's shack in the evening, `b6c0bbf` (*story places*) against `6d14387`, same way: `old_village_shack-come-night` 0.32 (0.05 to 0.49) and 0.14 (0.13 to 0.31), `old_village_shack-talk-night` 0.87 (0.54 to 1.28) and 0.64 (0.37 to 0.96), of 17 ms. It is what one sees: a workshop full of goods under tubes in place of a room with plain shelves, a board, tyres and crates. Nothing there is done twice, so it stays.

Walls seen from afar (2 January 2027), `--middle`, window 2560 × 1440, `--tight`, in one run by turns: `cost_place.gd --views res://tests/far_views.json --off "walls:old,walls:new,nothing_too"`, 24 rounds, `tower-150-day` 60. "Old" are the front shaders of Atum World `e5fad2e4`, "new" those of `feat/novino-walls`, both handed the same words. Calm values, new less old in ms; the control is the same picture against itself.

| View | Old | New less old | Control |
|---|---|---|---|
| `tower-60-day` | 28.3 | 0.1 | 0.0 |
| `tower-150-day` | 26.4 | 0.2 | 0.0 |
| `tower-400-day` | 25.5 | 0.1 | 0.4 |
| `tower-60-night` | 24.3 | 0.2 | 0.1 |
| `row-60-late` | 30.2 | -0.4 | 0.0 |
| `s1-row-day` | 30.8 | -0.3 | 0.0 |
| `s1-row-night` | 24.8 | -0.4 | -0.1 |
| `haiau-row-night` | 23.2 | -0.5 | 0.1 |

`tower-150-night` could not be told in that run (the control was 1.8 ms off); an earlier one said 0.0 to 0.1. With the walls alone in the picture and four times the points the new shader takes 2.0 ms more at 60 m and 2.4 to 2.9 at 150 m, so where nothing hides the walls and they fill the picture it may come to 0.4 to 0.7 ms. Tried without gain: one field of noise for all stains, leaving early, no small tables, one light for all rooms, no rooms behind drawn blinds, fewer fine streaks.

Pass twelve (1 January 2027), `--middle`, window 2560 × 1440, against pass eleven (`f18ce2e`). Two programs in turns as below, `--tight`, 16 rounds. Every round drew the same picture twice, so there are two rows of numbers for each view. New less old in ms, in brackets half of the rounds.

| View | First | Second |
|---|---|---|
| `court-late` (lawns fill the picture) | 0.77 (0.49 to 1.35) | 0.64 (0.29 to 1.32) |
| `lawn-near` | 0.35 (0.21 to 0.54) | 0.51 (0.38 to 0.74) |
| `lawn-low` (the eye just above a lawn) | 0.15 (-0.21 to 0.87) | 0.33 (-0.13 to 1.05) |
| `school` | 0.66 (0.40 to 0.81) | 0.07 (-0.41 to 0.27) |
| `plaza-noon` | 0.38 (0.07 to 0.64) | 0.43 (0.12 to 0.53) |
| `tower-street` | 0.25 (-0.07 to 0.54) | 0.11 (-0.13 to 0.30) |
| `gate-row` | 0.27 (0.06 to 0.43) | 0.19 (-0.04 to 0.25) |
| `scooter-road` | 0.21 (-0.03 to 0.35) | 0.08 (0.01 to 0.18) |
| `tree-road` | 0.07 (-0.17 to 0.38) | 0.16 (-0.13 to 0.22) |
| `park-night` | -0.03 (-0.47 to 0.08) | 0.02 (-0.32 to 0.38) |
| `rain-day` | -0.12 (-1.00 to 0.12) | 0.00 (-0.60 to 0.44) |

So a usual street takes 0.1 to 0.3 ms more and the greenest view about 0.7. The two new rings of tufts hold 3.9 MB on the graphics card. There are no new pictures. `--cheap`, 20 rounds on a loaded machine: `court-late` 0.07 and 0.08, `plaza-noon` -0.08 and 0.31, `tree-road` 0.04 and 0.13, each with half of the rounds between about -0.5 and 0.5. So at most 0.1 ms, which these runs cannot tell from nothing.

Guests behind shop windows (1 January 2027), `--middle`, window 2560 × 1440, a street of cafés by day (`haiau-cafes-day` of `tests/shop_views.json`), `--tight`, 12 rounds in one run (`cost_place.gd --off nothing_too,coarse_guests,walls:old,walls:new`): with our guests 34.8 ms, with the engine's coarse ones 34.7 (control 34.7, half of the rounds -0.3 to 0.3). The programs of the walls from before `fronts.guests()` and after it, each written out whole: 35.6 and 35.4. Nothing that can be told from the noise.

All of "Faces and bowls" together (hair, bowls, guests, the lamp of the canopy) against `b8a2691`, `--middle`, two programs by turns (`--turn`, `--tight`), new less old in ms, in brackets half of the rounds:

| View | Rounds | Old | New less old | Control |
|---|---|---|---|---|
| `canopy-under`, night | 12 | 23.9 | -0.12 (-0.20 to 0.10) | -0.07 |
| `haiau-row-day` | 12 | 26.1 | -0.01 (-0.20 to 0.07) | -0.19 |
| `haiau-cafes-day` | 12 | 33.6 | 0.22 (0.10 to 0.54) | -0.18 |
| `haiau-cafes-day`, again | 24 | 33.7 | 0.15 (-0.04 to 0.35) | 0.13 |

Eight people of the street, 4 to 20 m away (`time_people.gd --street`): 1.96 and 1.54 ms before, 1.65 and 2.09 now, 95,000 faces in place of 88,000, and 9 MB less on the graphics card.

Pass eleven (1 January 2027), `--middle`, window 2560 × 1440. Two programs beside each other on the MacBook, each drawing while the other waits (`cost_place.gd --turn`, 16 rounds), with `--tight`, because the screen was locked. New less old in ms, in brackets half of the rounds. "Live" is `f427b22`. "Goals 2 and 3" compares the finished walls, lawns, asphalt and shops with a build that has only the two programs for walls and panes.

| View | Against live | Goals 2 and 3 alone |
|---|---|---|
| `gate-row` | -0.73 (-1.38 to -0.20) | 0.03 (-0.62 to 0.36) |
| `tree-road` | -0.87 (-1.53 to -0.42) | -0.35 (-0.89 to -0.09) |
| `plaza-noon` | -1.40 (-2.11 to -0.94) | -0.21 (-0.26 to -0.03) |
| `school` | -0.87 (-1.67 to -0.11) | -0.28 (-0.57 to -0.18) |
| `court-late` | -0.65 (-0.87 to -0.04) | -0.15 (-0.36 to -0.02) |
| `tower-street` | -1.36 (-1.76 to -1.11) | -0.16 (-0.38 to 0.00) |
| `shops-shade` | -1.30 (-9.25 to -0.55) | -0.18 (-0.61 to 0.05) |

These two columns were taken before litter moved behind the reflections. The finished version against live: `gate-row` -0.54 (-0.73 to -0.29), `scooter-road` -0.66 (-0.90 to -0.29), `shops-shade` -0.58 (-0.74 to -0.52), in the rain (`rain-day`) -0.39 (-0.59 to -0.24). `--cheap` against live, before the litter change: `gate-row` -0.77, `court-late` 0.03, `tower-street` -0.43.

**Against pass nine (`ad0050f`)** the finished version takes 0.55 ms (0.25 to 0.94) and 1.04 ms (0.42 to 1.49) more in `gate-row`, two runs of 32 rounds. So the aim of 1 ms is reached only just. Other views, one run with an earlier state of this pass: `tree-road` 0.64, `plaza-noon` 0.71, `school` 1.10, `tower-street` 1.43, `court-late` 1.69. That is what the relief, curtains and lawns of pass ten still cost there.

After the pass over walls, windows and lawns (1 January 2027), window 2560 × 1440, cameras of `tests/day_views.json`, each part switched off in turn within one run of seven rounds. All lines of the window were drawn, four times those of `--middle`, so a quarter of each number is what `--middle` pays. Milliseconds, middle of the rounds and, in brackets, the quietest quarter:

| Place | All three | Relief on walls | Windows | Control |
|---|---|---|---|---|
| court | 5.0 (4.6) | 2.3 (2.9) | -0.7 (-1.4) | 1.0 (1.2) |
| street of towers | 2.7 (2.9) | 1.1 (2.3) | 0.6 (0.5) | -0.3 (-0.4) |

So on `--middle` all of it takes about 0.7 ms in the street of towers and 1.0 to 1.3 ms at the court, where lawn and walls fill the picture. After that run the far look of the lawn was left out where only the blades are seen. Haze, the darker tins of paint and the denser tufts are not in these numbers.

`--cheap` draws none of it. At first the tests for it were still in the programs of the walls, and two pairs of runs, new less old, read 1.3 and 2.6 ms more at the court. Since then relief is left out of those programs altogether (`ANKA_PLAIN`, `fronts.plain`). Two more pairs then read, new less old, -0.9 and -0.3 at the court, -1.4 and 1.2 at the school, -1.5 and -0.2 in the street of towers. Runs of one and the same program differ by 2 to 3 ms there.

After the pass over daylight (1 January 2027), window 2560 × 1440, cameras of `tests/day_views.json`. First each part switched off in turn within one run of 14 rounds in the villa street on `--middle` (37.8 ms a picture), which is the surest number there is:

| Part | It costs | Half of the rounds |
|---|---|---|
| bars of gates | 0.2 | -0.8 to 1.2 |
| tree pits | 0.2 less | -1.4 to 1.3 |
| shade between houses | 0.1 less | -1.5 to 1.1 |
| control | 0.1 less | -0.5 to 0.6 |

With all lines of the window, which is four times the points, shade read 1.0 and 1.6 (controls 0.5 less and 3.3), so a quarter of that at the most on `--middle`. What goes into the shaders for good (ground, bark, tufts, leaves, wet litter) cannot be switched off, so the whole pass was also timed as two programs in turns, new less old, middle of the runs:

| Level | Pairs | Plaza | Shops in shade | Court | Villa street | Street of towers |
|---|---|---|---|---|---|---|
| `--middle` | 3 | -2.3 | -3.6 | 0.7 | 2.0 | |
| `--middle`, all lines | 3 and 4 | | | | 1.9 | -0.2 |
| `--cheap` | 2 | -1.1 | | -2.2 | 2.0 | |
| full | 2 | -0.2 | | -1.4 | -0.2 | |

Runs of one and the same program differ by 2 to 7 ms on that shared machine, so these pairs only say that nothing large was added. The villa street read slower in all three pairs on `--middle`, by 0.8, 8.6 and 2.0. Of its parts that can be switched off none explains it, and with all lines the pairs there read 1.9, -0.3 and -5.9. If anything costs there, it is not reckoned per point.

After the pass over fences, shadows under the canopy and hedges (1 January 2027), window 2560 × 1440. One run draws every place with and without each change in turn (`cost_place.gd --views res://tests/near_views.json --off "nothing_too,old_fences,roof_shade,old_green"`), and "control" is the new against itself. Milliseconds, middle of the rounds.

| Place | Level | What | It costs | Control | Machine |
|---|---|---|---|---|---|
| School's fence by day | `--middle` | fences | 0.1 | 0.2 less | quiet, 33 ms a picture |
| Garden fences by day | `--middle` | fences | 0.1 | 0.1 less | quiet, 33 |
| Under the canopy at night, dry | `--middle` | its new lights | 0.1 | 0.5 | busy, 38 |
| Under the canopy at night, rain | `--middle` | its new lights | 0.2 less | 0.4 less | busy, 45 |
| Hedge by day | `--middle` | hedge and blades | 0.6 less | 0.8 less | busy, 47 |
| School's fence by day | `--cheap` | fences | 0.1 less | 0.1 less | quiet, 19 |
| Hedge by day | `--cheap` | hedge and blades | 0.2 | 0.0 | quiet, 21 |

The canopy has 20 rounds, against its four pools as they were. While it still had those four beside the new lights, two runs in the rain read 1.4 and 1.5 ms with controls of 0.3 and 0.4, so two pools took their place. With all lines of the window (`--lines 1`) the fences read 0.1 less at the school (control 0.7 less).

After the pass over the mall's canopy, night lawns, near leaves and spray (1 January 2027), `--middle`, window 2560 × 1440, against commit `cacbd40`. One run draws every place with and without the whole pass in turn (`cost_place.gd --off "nothing_too,pass_seven"`), and "control" is the new against itself. Milliseconds, middle of the rounds; the last column says where half of the rounds lay. `pass_seven` leaves out the canopy's lights, the tufts, the spray and the shader of near leaves. The one multiplication that the pass adds to ground and blades stays in both.

| Place | Rounds | The pass costs | Control | Half of the rounds |
|---|---|---|---|---|
| S1 plaza 7:20, dry | 24 | 0.9 | 0.0 | 0.2 to 1.7 |
| Under the canopy at night, dry | 12 | 0.5 | 0.0 | 0.1 to 1.1 |
| Vincom at night, rain, first run | 12 | 1.1 | 0.3 | 0.4 to 1.6 |
| Vincom at night, rain, second run | 12 | 1.3 | 0.4 | 0.7 less to 2.9 |
| Lawn at night, first run | 9 | 0.7 | 0.4 | 0.5 less to 1.4 |
| Lawn at night, second run | 12 | 1.4 | 0.4 | 0.7 to 2.4 |
| Hải Âu at night, rain | 14 | 0.1 less | 0.1 | 2.1 less to 1.4 |
| S1 at night, rain | 10 | 0.2 | 0.4 | 0.8 less to 1.5 |
| Lane of trees by day | 12 | 0.1 | 0.5 | 0.6 less to 0.7 |

The runs read 1.1 to 1.4 ms at their highest with a control of 0.3 to 0.4, so what is left for the pass is about 1 ms at most. Noise is large against that: the machine had a load of 8 to 58. With four times the points (`--lines 1`) the lawn at night cost 0.8 ms (control 0.3 less) and the canopy 2.9 (control 0.3), of which the game pays a quarter for what depends on the points. The same run for Vincom in rain is of no use, for its control read 3.4 less.

On `--cheap` there are no tufts, no spray and no lights under the canopy. What is left cost 0.2 less in the lane of trees (control 0.1 less), 0.3 at the plaza (control 0.9), 0.5 under the canopy (control 0.1) and 0.5 on the lawn at night (control 0.5 less). No growth can be told from the noise there.

**The first seconds at S1, old and new engine in turns**, 1 January 2027, `tests/jump_place.gd -- --middle` on the shared M2. Each pair of numbers is the mean and the worst picture in milliseconds of one third of a second after the first jump. Load is the one-minute load before the run. The settled value is the fourth jump, again to S1: 31 to 41 ms with both.

| Engine | Load | 1st | 2nd | 3rd | 4th | 5th | 6th | 7th | 8th | 9th |
|---|---|---|---|---|---|---|---|---|---|---|
| old | 7.3 | 1053 | 191/327 | 58/108 | 58/81 | 50/87 | 61/79 | 65/89 | 52/88 | 64/93 |
| new | 6.5 | 1421 | 74/204 | 36/65 | 39/100 | 32/39 | 34/39 | 33/39 | 35/39 | 35/42 |
| old | 8.6 | 4623 | 334/343 | 69/92 | 72/113 | 67/87 | 53/85 | 70/108 | 50/87 | 63/94 |
| new | 7.3 | 2275 | 111/233 | 39/64 | 48/83 | 33/38 | 34/38 | 35/40 | 35/41 | 37/42 |
| old | 12.0 | 1115 | 362/362 | 59/106 | 52/75 | 59/95 | 60/97 | 56/85 | 58/88 | 52/80 |
| new | 15.1 | 1369 | 111/234 | 35/64 | 39/113 | 31/33 | 33/41 | 34/38 | 33/39 | 34/37 |
| old | 9.1 | 1114 | 194/321 | 68/116 | 60/86 | 51/87 | 66/93 | 56/84 | 53/90 | 52/82 |
| new | 7.6 | 1504 | 111/218 | 36/64 | 42/119 | 32/37 | 32/35 | 33/38 | 33/38 | 35/39 |
| old | 8.6 | 1086 | 195/330 | 59/108 | 52/84 | 60/94 | 56/93 | 60/92 | 66/91 | 49/88 |
| new | 5.0 | 1109 | 69/183 | 34/56 | 39/107 | 31/34 | 31/38 | 32/35 | 32/38 | 34/39 |

- The first third holds the first picture. The second holds the picture of the names, which the old engine put together on the main thread. In the fourth the names are handed over, in one picture of 83 to 119 ms. One of 55 to 81 ms can still come while a late body is read, with both engines.
- **Start, seconds until the first picture**, four pairs: 15.8, 14.5, 12.0, 12.1 with the old engine (load 9.9, 8.9, 6.4, 5.7) and 14.5, 12.7, 13.1, 13.2 with the new (8.4, 7.5, 6.4, 6.0). No difference beyond the noise.
- **The nearest car** at Vincom had its finer form after 2.3 to 2.6 s before and after 0.1 to 0.2 s now. With whole cars allowed near by, the first was there after 6.5 to 7.4 s before and after 0.7 to 1.0 s now.

After the pass over clean wet streets, whole lawns and crowns (1 January 2027), `--middle`, window 2560 × 1440, against commit `48ec5f0`. Whole runs of old and new in turn said nothing this time: with a load of 13 to 27 the same old build took 24 ms in one run and 43 in the next. So one run drew every place with the new and with the old shaders of ground, leaves and blades in turn, 14 rounds, and "control" is the new against itself. Milliseconds, middle of the rounds.

| Place | New | New less old | Control |
|---|---|---|---|
| S1 plaza 7:20, dry | 41.7 | 0.0 | 0.4 |
| Vincom 18:10, dry | 37.3 | 0.6 less | 0.4 |
| Lagoon pier 19:50, dry | 33.6 | 0.1 more | 0.3 |
| S1 at night, rain | 32.3 | 0.1 more | 0.3 |
| Hải Âu at night, rain | 54.0 | 0.8 less | 0.1 |
| Vincom at night, rain | 29.0 | 0.1 less | 0.5 |

The absolute numbers are those of a busy machine. With four times the points (`--lines 1`) the new ground cost 0.6 ms, the leaves 1.3 and the blades 0.8 at the plaza by day, with a control of 1.3, and 0.2, 0.4 and 0.2 at S1 in the rain, with a control of 0.0. A quarter of that is what the game pays: at most 0.7 ms at the plaza and about 0.2 ms in the rain. The walk through `lies.bin` that hides the lamps of cars runs on the script's side and was not timed by itself: it is at most a few such walks in a frame, only in the wet.

After the pass over wet streets, walls and greens (1 January 2027), `--middle`, window 2560 × 1440, against commit `2e7faee`. Old and new in turn, two runs each and every place twice in a run, after two turns at the plaza that do not count. Load of the machine 10 to 20. Median frame in milliseconds.

| Place | Before | After | Mean of the four |
|---|---|---|---|
| S1 plaza 7:20, dry | 29.7, 27.8, 29.1, 28.6 | 30.2, 28.7, 29.6, 28.2 | 0.4 more |
| Vincom 18:10, dry | 21.8, 24.2, 21.9, 24.9 | 23.4, 24.7, 21.8, 24.5 | 0.4 more |
| Lagoon pier 19:50, dry | 23.4, 25.8, 23.4, 26.1 | 23.2, 26.0, 23.2, 25.8 | 0.1 less |
| S1 at night, rain | 29.0, 29.6, 28.7, 29.7 | 29.8, 30.8, 29.6, 30.5 | 0.9 more |
| Hải Âu at night, rain | 33.2, 33.7, 33.7, 34.3 | 34.5, 35.0, 34.4, 35.5 | 1.1 more |
| Vincom at night, rain | 28.4, 29.4, 28.6, 29.7 | 29.7, 30.2, 28.9, 30.5 | 0.8 more |

In rain every single pair shows more, so those numbers are good to some tenths. The dry ones are not: single pairs went from 0.4 less to 1.6 more. `cost_place.gd --lines 1 --off "nothing_too,even_walls"` draws four times the points with and without the new fields of paint, and found no difference beyond the noise at the plaza or at Vincom.

After the pass over shops, night streets, lawns and rain (1 January 2027), `--middle`, window 2560 × 1440, against commit `742b03b`. Three pairs of runs, old and new in turn, load of the machine 9 to 16. Median frame in milliseconds.

| Place | Before | After |
|---|---|---|
| S1 plaza 7:20 | 34.2, 35.1, 33.8 | 35.2, 34.2, 33.2 |
| Vincom 18:10 | 19.5, 19.7, 19.4 | 19.8, 19.9, 19.9 |
| Lagoon pier 19:50 | 21.2, 21.2, 20.9 | 21.1, 21.3, 21.5 |

So Vincom costs about 0.3 ms more and the pier about 0.2 ms. The S1 plaza took 34 ms in both that night, not the 24 ms of the table below, and single frames there lay up to 20 ms apart. Its pairs alone would not show half a millisecond. `cost_place.gd --lines 1` draws four times the points. There the new shops cost 0.7 to 1.1 ms and the new ground 0 to 1.2 ms, while the control read 0.0. That makes 0.2 to 0.3 ms and 0 to 0.3 ms at the resolution of the game.

After the picture pass of 31 December 2026 (finer lines, car parks, streaks on the water), `--middle`, window 2560 × 1440, against commit `3416606`. Four pairs of runs, old and new in turn. The table gives the median frame in milliseconds of the three pairs in which the machine was fairly quiet. In the other one both took 31 to 42 ms and say nothing.

| Place | Before | After |
|---|---|---|
| S1 plaza 7:20 | 23.9, 24.0, 24.0 | 24.0, 24.2, 24.3 |
| Vincom 18:10 | 20.6, 20.7, 21.9 | 19.5, 20.8, 21.0 |
| Lagoon pier 19:50 | 22.6, 24.9, 24.9 | 20.5, 22.7, 23.0 |

The older table, from before the walls were chosen by what the eye sees: MacBook Air M2, window 2560 × 1440 as the player gets it, mean of 90 frames in milliseconds. "Before" is commit `c497b0d`, timed next to "after" with the same script. Other work ran on the same machine, so differences under about 3 ms say nothing.

| Level | Place | Before | After |
|---|---|---|---|
| full | S1 plaza 7:20 | 49.2 | 50.8 |
| full | Vincom 18:10 | 22.5 | 25.6 |
| full | Lagoon pier 19:50 | 21.5 | about 30 |
| `--middle` | S1 plaza | 65.8 | 48.4 |
| `--middle` | Vincom | 37.6 | 23.8 |
| `--middle` | Lagoon pier | 36.5 | 23.8 |
| `--cheap` | S1 plaza | 38.6 | 32.8 |
| `--cheap` | Vincom | 26.2 | 19.9 |
| `--cheap` | Lagoon pier | 27.5 | 21.4 |

- **Full at the pier** is dearer because of the mirror (about 7 ms) and the shadows of the moon (about 1 ms). Both were timed against each other in one run of 90 frames each. The mirror's cost is the number of things it draws. Halving its lines again saved almost nothing.
- **The two lighter levels are faster because they draw fewer lines.** On a dense screen they used to draw more than the full level (0.75 and 0.62 of the window against 0.5). `main.lines()` no longer allows that. They are a little softer than before for it.
- **The S1 plaza** is slow on every level and was so before. It draws over 1,100 things. That is a matter of the buildings and trees there, not of the light.
- A wet street on the full level also has the mirror. It was not timed.

## The first start after the far walls, 2 January 2027

The MacBook used Metal Forward+ on the M2 at `--middle`. The comparison starts at `fb087ac`, with Atum World `36a6cab4` on both sides. The public cast and the ordinary window were used throughout.

[Godot's pipeline guide](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html) describes what Forward+ already does. It precompiles from meshes and surfaces, and draws with ubershaders while it specializes. The `Performance.PIPELINE_COMPILATIONS_*` monitors in `look_first.gd` distinguish a draw that needs a program from a specialization. Neither count measures seconds. The export baker prepares intermediate code. The driver still builds the pipelines here, and `tools/mac_app.sh` launches a project with `--path` without exporting a PCK.

**Which wall costs time?** A temporary test took each actual material's program, used a fresh constant in its colour for each round and showed just its test triangle to the two small cameras with the main 3D picture off. The order reversed each round. Nothing was removed from a cache. The one-minute load was 8.22 at launch and reached 39 during this run. These are seconds for a new program by itself, including its four ways of drawing and two extra frames. They cannot be added to predict a start, where compilation overlaps.

| Material | Round 1 | Round 2, reversed | Round 3 |
|---|---:|---:|---:|
| Far strip with rooms | 17.02 | 12.55 | 13.47 |
| Same without `ANKA_LIVED` | 14.48 | 1.52 | 13.43 |
| Strip without openings | 11.71 | 11.02 | 10.51 |
| Near reflection strip | 1.59 | 15.87 | 1.48 |
| Near wall | 10.49 | 10.78 | 9.68 |
| Near panes | 11.53 | 11.47 | 11.05 |

Whichever of the reflection strip and the strip without `ANKA_LIVED` came second took only 1.5 seconds. Their fragment programs match. The balcony details made those two different in the game. The near walls and panes already lacked the definition. The large saving available was the second program for reflections, even when drawing the balcony details themselves costs very little. In the two whole starts below the old reflection strip held pictures 19 and 23 for 2.38 and 2.20 seconds when it reached the hidden camera.

**Pictures 5 to 9.** In a separate trace at load 19.81, preparation alone took 22 and 38 ms for the flash and trail, then 356 and 155 ms when the two cameras opened and the scan of 16,000 nodes began. The first passer-by stood up and changed clothes in those pictures, taking 1 to 7 ms each. At load 17.18 the first group took 239 ms together on the script side. Pictures 5 to 9 spent under 0.5 ms each in that script. The new hair programs which still came in then went into the first group too. Frames can still wait on the renderer and scheduling even when no new programs are counted.

**Whole starts.** A temporary copy of `names_first.gd -- --play --middle --tight --pictures 55 --timing` also read the pipeline monitors after each draw and recorded the materials under the hidden cameras. Each fresh test build added a different constant below one millionth to the final strip colour, so Metal saw new strip programs. This simulates a wall update. A fresh installation would have many more misses. Each warm row repeated the build immediately. The bare control was the original game with `--bare-walls`, which removes the details on distant walls. It approximates the earlier release.

Load is the one-minute value from `uptime` at launch. Draws are in milliseconds, counting from 1. The last column is seconds from when the first picture could be drawn through picture 47, when the signs hang. The table follows the order of the runs. The intermediate build shared the program and drew the first group together, but waited for the first process step to submit it. The final build submits it as soon as the pier is ready, before drawing.

| Start | Load | First draw | Second | Third | 5–9 middle / max | 4–47 middle / max | Through 47 (s) |
|---|---:|---:|---:|---:|---:|---:|---:|
| Before, cold | 10.21 | 26966 | 2219 | 159 | 105 / 181 | 77.6 / 2382.7 | 35.02 |
| Before, warm | 16.73 | 3793 | 531 | 66 | 109 / 146 | 77.9 / 146.1 | 7.61 |
| Intermediate, cold | 12.85 | 24343 | 3079 | 223 | 140 / 156 | 59.2 / 269.8 | 30.87 |
| Intermediate, warm | 22.21 | 1637 | 759 | 65 | 62 / 94 | 44.8 / 94.4 | 4.93 |
| Before, cold | 17.90 | 23354 | 2508 | 90 | 90 / 159 | 85.0 / 2203.8 | 32.27 |
| Before, warm | 23.29 | 1670 | 709 | 118 | 112 / 133 | 81.7 / 133.2 | 5.70 |
| Intermediate, cold | 16.31 | 17880 | 2116 | 84 | 84 / 99 | 47.5 / 98.7 | 22.44 |
| Intermediate, warm | 20.51 | 1442 | 500 | 60 | 61 / 91 | 48.1 / 110.9 | 4.64 |
| Final, cold | 15.53 | 20671 | 836 | 108 | 83 / 155 | 49.2 / 154.5 | 24.25 |
| Final, warm | 20.07 | 1896 | 555 | 82 | 80 / 87 | 47.3 / 104.4 | 5.17 |
| Bare control, cold | 13.16 | 21380 | 2208 | 198 | 110 / 196 | 75.0 / 195.6 | 27.50 |
| Final, cold | 24.77 | 21186 | 567 | 119 | 82 / 87 | 43.8 / 95.2 | 24.14 |
| Final, warm | 19.49 | 2359 | 542 | 96 | 78 / 95 | 63.3 / 141.8 | 6.00 |

On the last cold row, load had fallen to 13.31 when the window became available. From process launch the first picture took 51.92 and 44.91 s cold before, 40.31 and 43.33 s with the final code. Warm, 25.69 and 20.24 s became 17.72 and 21.56 s. The first draw is still expensive and the shared machine varied too much to promise a particular speedup. The clearest change is how much work remains after that draw. Picture 2 went from 71 surfaces and 24 draws requiring new pipelines to 70 surfaces and zero such draws. These counts are from the tight loop, which draws before the next process step. Cold pictures 4 through 47 at or above 90 ms fell from 10 and 16 to 3 and 1. On warm starts pictures 5 through 9 no longer started the hidden cameras or made either light. Their longest went from 146 and 133 ms to 87 and 95 ms. The machine was never quiet during these pairs and even some later pictures were over 100 ms. The 25 ms target remains open.

**Leaving the title.** `look_first.gd -- --middle --hurry` leaves after six pictures. It then jumps to the dry street for 90 pictures. The cut includes changing the scene and the fill as well as any fade and wait. The middle and longest are after the first two pictures of that jump. These runs used the original colours.

| Build | Load | Cut, s | Surface / draw in cut | Surface / draw on dry street | First two, max ms | Then middle / max ms |
|---|---:|---:|---:|---:|---:|---:|
| Before | 12.95 | 1.30 | 0 / 0 | 31 / 62 | 354 | 59 / 224 |
| Intermediate | 12.08 | 1.98 | 0 / 3 | 0 / 0 | 62 | 45 / 83 |
| Before | 15.18 | 0.93 | 0 / 0 | 27 / 91 | 96 | 47 / 93 |
| Final | 15.24 | 1.82 | 7 / 0 | 0 / 0 | 82 | 31 / 75 |
| Final, full route with the ordinary 90-picture title | 11.08 | 1.87 | 0 / 0 | 0 / 0 | 81 | 29 / 54 |
| Final, full route with six pictures | 10.43 | 1.61 | 7 / 0 | 4 / 0 | 46 | 29 / 44 |
| Before, six pictures with `--new` | 10.55 | 0.87 | 0 / 0 | 27 / 95 | 89 | 30 / 49 |
| Final, six pictures with `--new` | 9.88 | 1.55 | 7 / 0 | 0 / 0 | 56 | 29 / 71 |

Both full routes had zero new draw pipelines in all twelve places and activities, including the first stranger, scooter and fight. The four surface compilations on the short title route are the only surface compilations after the cut in those two runs. The 90-picture title had a 28 ms middle and 58 ms longest after the first two intervals.

**Picture check.** `startup.gd -- --play --middle --timing` at loads 9.80 and 10.41 drew the same title over the pier and the same first street by the car park. The camera coordinates match. On visual inspection nothing moved or disappeared. The PNGs differ slightly, especially at edges and in foliage. Mean absolute channel differences were 0.033 and 0.073 in 255, maxima 23 and 22. These separate runs are for checking pictures. They reached the first draw at 16.62 and 22.27 s with no control over what Metal had cached.
