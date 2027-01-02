# People

This page explains how the twenty people of the cast and ten more for the street are made, how the game puts them on, what they cost, and how to change one of them.

## What the game does

`game/place/wardrobe.gd` turns an id of `game/data/novino/cast.json` into a figure. It tries five sources in this order, and `figure.source` says which one it used.

| Source | What it is |
| --- | --- |
| `studio` | Performers of the owner's private studio in our clothes, if `ATUM_HUMANS` names a folder with their packs. See "The private studio cast". Nothing of them is in this repository |
| `humans` | The older private library of ten looks, if there are no such packs |
| `cast` | The public cast in `game/assets/cast`, described on this page |
| `walker` | The plain Rocketbox walkers that were used before |
| `mannequin` | Simple limbs, so that a tree without any assets can still fight |

A figure of the cast has the same bones as the plain walker, with the same names, facing +Z, unscaled, feet at the origin. It carries five more under the head, for two lids, two eyes
and the jaw. Everybody has a build of their own, so their joints lie a little elsewhere (see "Builds").

| File | What it does |
| --- | --- |
| `game/place/people/stock.gd` | Reads meshes and pictures once and shares them. Everybody has materials of their own |
| `game/place/people/build.gd` | Who is tall, round, lean or strong, and where their bones lie because of it |
| `game/place/people/life.gd` | Blinks, moves the eyes, shows a mood, and moves the mouth to the line that the figure `says` |
| `game/place/people/words.gd` | Turns a line, Vietnamese or English, into timed shapes of a mouth. Pure, without a node |
| `game/place/speech.gd` | Finds whoever says the line on the screen and gives it to them |
| `game/place/people/swing.gd`, `swing.gdshaderinc` | Weights on springs that let hair and clothes hang, lag behind and come to rest. See "Hair and cloth that swing" |
| `game/place/strangers.gd` | Gives up to eight people of the street who are near the eye a face, a mouth and feet that stand, whether they walk, stand, sell or sit at a table. See "People of the street" |
| `game/place/people/skin.gdshader` | Skin, lips, pores and eyes |
| `game/place/people/hair.gdshader`, `hair_far.gdshader` | The long hair and bobs of the public women, blended up to 4.5 m away and cut out beyond. Both share `hair.gdshaderinc` |
| `game/place/people/studio_hair.gdshader` | Hair of which every hair is a strip: the short hair of the public men, and all hair of the studio's performers |
| `game/place/people/cloth.gdshader` | Clothes, shoes and hands, with one of thirteen weaves for each part, prints, seams and hems |
| `game/place/people/mane.gdshaderinc` | The dark under long hair, on the collar, the shirt and the nape |
| `game/place/people/light.gdshaderinc` | How skin, hair, eyes and cloth take light |

Three things are for whoever calls the wardrobe:

- `wardrobe.expect(ids)` reads people beside the game before they appear. Reading one takes about a tenth of a second, which would be a stutter in a fight. `dress()` already asks for
  the other heads of a role by itself, and `sandbox.gd` asks for the player, Nam, Linh and the guards while the town opens.
- `wardrobe.lit` is called with every new material, so that the owner of a town can bind its sky. `sandbox.gd` binds the town's own.
- `nth` in `dress(id, config, nth)` tells people of one role apart. Guards, riders, jocks and the like lend each other their heads (`ALIKE`). A named person always looks the same.

## Moods

There are nine: `neutral`, `smile`, `grin`, `angry`, `worried`, `surprised`, `hurt`, `tired` and `smug`. [This sheet](pictures/people/moods.jpg) shows them on six people.

```gdscript
actor.mood("worried")            # until the next one
actor.mood("hurt", 0.8)          # for that many seconds, then back to the one before
actor.mood("smile", 0.0, 0.6)    # weaker
```

A figure without an actor has the same call: `figure.mood(...)`. Moods blend into each other. A figure from another source ignores them.

Skin creases where a mood pushes it together: lines over a raised brow (each side on its own), two between knit brows, crow's feet and a line under narrowed eyes, the fold from the nose to the
mouth, and one below corners that are pulled down. `creases()` in `skin.gdshader` draws them as slopes and a little shade, `_crease()` in `life.gd` sets how much from the shapes that show at
that moment. There is no picture behind them, so they take no memory, and a face at rest skips them. Whoever has grey hair has deeper ones (`lined`). When a crease gets thinner than a pixel,
it fades.

The studio's faces crease in the same places (`creases()` in `studio_skin.gdshader`). All of them share one sheet of the face, so the lines are laid out for it once and no pack had to be made again. They follow the
face's own relief where it has a line already. How deep they are is said by age: `lined` in `wardrobe.gd` is lowest for everybody who is at school, higher for `GROWN` and for grey hair. Speech moves the fold beside the mouth a little as well.

In a cutscene a mood is one more beat of a shot in `game/data/novino/staging.json`: `[second, "mood", who, mood]`, with an optional strength from 0 to 1 at the end. All 28 shots have
some. Every shot begins neutral, and a beat at second 0 is there from the first picture. If a shot has no `mood` beat at all, its speakers get a weak mood that is guessed from the
punctuation of their line (`tone` in `scenes.gd`).

In a fight nobody has to ask (`fighter_host.gd`). Fighters look cross, and whoever is hit flinches for 0.7 s. The beaten look hurt and then tired. The player smiles when nobody is left
standing, and rivals look smug when the player is beaten.

A mood is a mix of seventeen shapes of the face, written down in `MOODS` in `life.gd`. While somebody talks, `GIVES_WAY` says how much of the mood stays in the mouth. Lips that
close on m, b or p close on a grinning face too.

## Talking

There is no recorded speech. The mouth follows the text on the screen, in the language that is shown. [These strips](pictures/people/words.jpg) show one line in both, a tenth of a second apart.

- **What is read.** `words.gd` turns words into syllables and syllables into sounds. A Vietnamese word is one syllable, and its letters say how it sounds. English is read by rules, and `EXTRA`
  lists the words that break them. Numbers, times and names such as `500k`, `S1.02`, `7:22` and `BQL` are read as somebody would say them. `SOUNDS` says how lips and jaw stand for each sound,
  in six of the seventeen shapes: `open`, `oh`, `eh`, `ff`, `shut` and `teeth`. Sounds that look alike are one, so b, m and p are all `M`.
- **How fast.** About 4.7 syllables a second in Vietnamese and 5 in English, with a pause at each mark. Only a line with too little time is said faster. When it is said, mouth and hands rest, however
  long the words stay there.
- **Who.** `speech.gd` looks at `hud.speaks()` in every frame. In a scene the speaker is `scenes.talker()`, elsewhere the nearest visible figure whose id is the line's `who`. Where several share a role,
  a line can name one: `hud.bark({"who": "haiau_rider", "from": figure, "en": …, "vi": …})`. Nothing else has to be called. A new line that goes through `hud.say` or `hud.bark` moves a mouth.
- **When it stops.** The subtitle is the clock. A skip, the next line, a menu, a card or a paused fight stops the mouth, and a change of language goes on in the other one.
- **Beside the mouth.** At most one word of a sentence lifts the brows, most often in a question, and some statements have a small nod (1.5 to 3 degrees). The same line always looks the same.
- An actor who is `talking` without a line shapes syllables of no language, as before.

To see how every word of the story is read, and to draw somebody who says a line:

```sh
sh tools/mac.sh test tests/test_words.gd -- --read
sh tools/mac.sh draw OUT tests/look_people.gd -- --public --ids linh --shots near --at day --line dialogues_acts2_to_4/scenes/m6_chi_bat/0/vi --step 0.1
```

`tests/test_words.gd` reads the whole story in both languages. `tests/test_speech.gd` checks who speaks and when they stop.

The inside of a mouth was blue because it mirrored the sky. `skin.gdshader` keeps the sky and most of the sun out of it. Where its lining has gaps, the inside of the head is drawn dark instead of the
street behind it. [Here](pictures/people/mouths.jpg) it is by day and by night.

## People of the street

Walkers now go around tree trunks, posts, bins and groups of tables, parasols and carts. A shoe can cross the low corner of a tree pit. People look a few steps ahead and prefer the pavement. A pair can fall into single file. Where there is only a strip of road they can step down briefly and traffic sees them. If the way is closed they turn back.

The ordinary crowd and the nearest figures use the same path and step phase. In `game/place/life.gd`, `pavement()` adds the two remaining kinds of lamp, the shop groups set by `Shopfronts` and the extra trees planted by `tools/dress.py` to the solids already loaded by `main.gd`. The player and wheels use that same map. Each kind in the finish must still begin with the rows from the ground pack. If the planting order changes, run `tests/test_pavement.gd` to check coverage.

Walkers need Atum World's `Strollers.avoid_furniture` for this behaviour. Older copies keep the previous walk. Run `sh tools/mac.sh test tests/test_pavement.gd` for three minutes on each of four streets, or append `-- --bench` for 95 people. The village has no mapped footway near the view, so the test alone adds paths along Ngách 339/43 and the fronts of nearby shops. For the close view of a walker passing a tree at S1 use `sh tools/mac.sh draw OUT tests/look_pavement.gd -- --play --middle`.

The town draws its walkers and guests as a crowd: hundreds at once from eight figures, without eyes that look or feet that stand. That is right for far away. `strangers.gd` puts somebody of
the wardrobe in the place of up to eight of them who come nearer than 22 m, and gives them back to the crowd at 27 m. With `finish.cheap` it is one, from 13 m to 17 m.
[Here](pictures/people/street_row.jpg) each of the eight stands beside the figure that takes their place, and [here](pictures/people/street_seats.jpg) are two tables drawn both ways.

- **The company.** Fourteen people (`COMPANY`), seven women and seven men, wait dressed and hidden: [ten](pictures/people/street_faces.jpg) who were made for the street (`street_f1` to `f5`, `street_m1` to
  `m5`), and four heads lent by a resident, a pupil, a VinUni student and the prefect (`ALIKE`). Their bodies are not lent: `street_f6`, `f7`, `m6` and `m7` have lines of their own in `build.gd`. Each has a head, hair and build of their own, and each is in the street only once. So no two in one picture are the same
  person, and there are more of them than can be shown at once.
- **Made ahead.** The company is read beside the game after the town has opened. Meshes, textures and what `feet.gd` wants to know of the soles are made there as well (`stock.gd`): before, the soles alone had each garment read back from the graphics card, for 40 to 60 ms of one picture. In each picture at most one garment, one walk or one figure is made (`_prepare`). When somebody comes near later, nothing is left to
  make: the figure only puts on clothes that it has worn before. The company is complete after about 65 pictures.
- **Who takes whose place.** `LIKE` names the three of the company whose hair is most like each figure of the crowd. Half of the crowd's women have long open hair, a quarter have it tied and a quarter wear a bob, and half of its men have it tied back.
  The public company has about the same shares. When three women with the same hair are near at once, the third may get other hair.
  The choice is made at 34 m (`KNOWN`), and from then on the crowd draws that person as broad, as tall and as deep as the figure will be (`Stock.drawn`, see [Builds](#builds)). `CLOTHES` names the outfit, with the colours of shirt, legs and shoes measured from pictures of the crowd. A person who comes back is played by the same one again.
- **Skin at the change.** `SKIN` holds the skin of each figure of the crowd, measured on face and arms of its page. `_tans` makes face and hands of whoever takes their place as light as that, and halfway as yellow, because some of the crowd are more orange than a face may be near by. A performer of the studio goes four fifths of the
  way. Nobody of the crowd is grey, so the two old people of the company have only a little grey there (`GREY`).
- **The change** happens farther away than 13 m (`PLAIN`), or outside the picture, or right after a cut of the camera. The figure begins with the leg on which the crowd's walk was (`actor.goes_on`). Whoever would have to change
  nearer than that in plain sight stays as they are.
- **At tables.** Guests on stools and chairs, those who eat and those who talk get figures as well. `DO` says which gesture belongs to which clip of the crowd. `actor.sits(gesture, share)` begins it at once and not
  with a movement into it. The hips rest on the seat, both soles stand on the ground, and elbows and hands are placed from the table, so short and tall people reach it alike. One who eats on a stool holds chopsticks, one on a chair a glass.
  Nobody sits near somebody of the crowd who looks the same (`_seated` in the town's `life.gd`).
- **Meals have pauses.** After five bites or two sips they lay down what they hold, rest their hands, look at whoever sits with them and at the street, and go on (`MEALS`, `_eats`; the poses are in `docs/MOTION.md`). The crowd goes on eating for ever,
  so whoever pauses keeps their figure up to 8 m farther out.
- **Bowls and glasses grow emptier** (`game/place/meal.gd`, `meal.gdshader`). Each bite takes 4.5 % of what is left and each sip 10 %, so a bowl is half empty after a minute and a half of eating and never ends in the middle of a mouthful. People come in the middle of a meal, each with another share left. Below a tenth the next
  order comes, but only while the eye does not see it. Each table of the town carries two full bowls in its own mesh, which the engine draws for the whole town at once. The bowl of a near guest stands round one of them, a little larger, and its shader gives it a depth just before that one, so only the new one is seen. Whoever
  eats by a food cart without a table has the bowl in the left hand, and holds it through the pauses as well. A drink stands in the glass in the hand, one of four, with ice. What stands untouched on tables is as it was. Cutscenes have glasses too (`things.gd`), which nobody drinks from.
- **On scooters.** Up to four of the eight may ride (`RIDING`), none with `finish.cheap`. The town's `fleet.gd` makes up a rider for each scooter and gives them no number, so `_number` does, and looks up the sheet of the scooter, which says
  where hips, hands and feet go. `astride.gd` seats them, with the helmet in the colour that the crowd's had. A scooter whose sheet names no hands, like the stand-in, keeps the rider of the crowd.
- **Clothes at the change.** The crowd's eight figures are avatars of the same library that our clothes come from. So seven garments (`STREET` in `tools/people/dress.py`) are cut from the very bodies that the crowd shows far away: tee and jeans,
  a shirt with buttons, a striped polo with dark collar, a top with thin straps and a belt of cloth, a tank top, a tee over a leather belt, a tee with a pale band. Their pictures keep how light the avatar's own cloth is in every place, bleached knees and dark folds too, and the
  script prints the colour that goes with them for `CLOTHES`. The crowd's tint colours trousers and shoes as well, and `_dye` does the same. What could be read or belongs to a film (a figure on a tee, writing on an arm) is left out; `print` 20 and 21 draw a patch and squares instead. One of the four women wears ankle boots with a heel of six centimetres, and she wears the same boots near by: the crowd has no other heels. [Here](pictures/people/street_heels.jpg) they stand, walk and climb. All female avatars share one skeleton, so a shoe with a heel is drawn round a foot that is stretched already, and `feet.gd` reads where such a shoe stands. No number for the heel is needed. The gait is the ordinary one, as in the crowd: the library has no clip of somebody in heels. The low shoes of another woman have the bare instep painted on the same piece as the shoe. For such a piece the green of the picture says where skin is, and `cloth.gdshader` paints it as skin. Two backs had the shade of the avatar's own long hair painted on the cloth, which stood there as a dark patch under anybody's shorter hair; `SHADED` in `dress.py` takes it out. The avatar's neck ends inside a wide neckline, and beside ours one looked past it into the shirt. `sew.shoulders` closes that with skin for the four garments named in `BARE`.
- **Light at the change.** A house front between other houses gets less of the sky than the street does (`place/shade.gd`), and near people were counted as such fronts, so whoever came near in the shade grew darker and the crowd did not. `surroundings()` in
  `light.gdshaderinc` gives people the sky of the ground that they stand on, as the crowd's shader does.
- **Who speaks.** `strangers.speaker(at)` gives whoever is near enough to be heard, for the `from` of `hud.bark`. They stop, turn to the player for 4.5 seconds, look at them and walk on. The owner of a
  vehicle that the player takes stands beside it now and shouts, and then walks home. Guests who stand and talk take turns, and whoever serves at a stall calls out now and then.
- **Who is knocked over** keeps the clothes that they had in the crowd, and joins it again when they are up.

**What everybody beyond these eight does by themselves** (`game/place/chatter.gd`). It puts changes into the text of the engine's crowd shader when the game starts, as `shops.gd` does with the fronts, and warns if a line no longer fits. The engine's file stays as it is.

- **Mouth and head.** Whoever stands or sits and talks (`talk`, `low_talk`, `sit`) lowers the jaw about four times a second, with pauses between words, and the gap between the lips is painted dark. The head nods and turns with the words. Whoever listens nods now and then, and whoever sells calls out. `LIPS` says where the mouth is on each of the eight.
- **Turns.** The time and the way somebody faces decide whether they talk, so two who face each other alternate. The near figures ask `turn()` and keep to the same turns, also with somebody of the crowd.
- **Glasses.** Whoever drinks within 30 m holds a glass, drawn in one call for all. Its place comes from the same table of bones as the hand. Drink and level are those that `meal.gd` would give. At the tables of cafés half of those who only sat there drink now too (`_seated` in `life.gd`). Chopsticks are too thin to be seen from 15 m and are left to the near figures.
- **The same shirts and skin as near by** (`MENDS`, `_match` in `strangers.gd`). The pages of the crowd had a face with letters on one shirt and large squares on another, tattoos on two people and a bracelet and a watch on two, and all of it went at the change. Now the crowd does without, and has the same patch and squares as `print` 20 and 21 near by. What near figures have too, such as the
  emblem on the grey shirt and the other bracelets, stays. Arms and legs are on the half of the page that is dyed with the clothes, so somebody in a green shirt had greenish arms until they came near. They keep their own colour now, and all skin of a figure has the hue of the one who most often takes the place. 
- **Tied and long hair** (`_ties`). Five of the crowd have hair that hangs or is tied at the back. Whoever takes the place may have it as a tail, a knot, a plait or longer and wider. `Stock.loose` measures from the pack where hair stands off a head, and the points of the crowd's two meshes move there once, when that figure is ready. So it costs nothing later, and no haircut is written down in the code.
- **The same shade.** The crowd took all the sky over the street, and the near figures only as much as each part of a body sees, so people in the shade lost half their light at the change. The crowd has six tenths of it now, which is the middle of theirs. Its hair is matt, for it turned brown against a low sun.
- **Only as far as it is seen.** The changes to points run for those within 26 m, the crowd's nearer form. For everybody they cost 0.4 ms.

`tests/look_strangers.gd` looks at all of this: `--row` and `--seats` draw crowd and figure side by side,
`--meal` shows a whole pause, `--riders` and `--ride` people on scooters beside the eye and past it, `--walk` goes up to people and past them and shows every change in six pictures, `--beat` lays the steps of both over each other, and `--pace` and `--stutter` time it. `tests/test_speech.gd` checks the rest.

`tests/look_near.gd` needs no town and little memory: `--only pairs` puts the crowd's figure beside each of the three who may take its place, `come` follows one from 30 m to 2 m through the real change, always at the same size, `talk` shows two of the crowd who talk and drink, `neck` shows collars and hair from near, and `feet`, `sit` and `ride` show the heels on the ground, a kerb, a stair, a stool and a scooter. `--who all` adds the men, `--evening` a low sun and a lamp.

## Hair and cloth that swing

No cloth is worked out thread by thread. `swing.gd` holds at most four weights on springs for each person: two for the hair, one under the other, one for what hangs from the hips and one for what hangs
from the neck. After the pose is final, whoever made it (a clip, a gesture, a blow, a fall, a scooter), they are pulled by the ground and by the air that the person moves through. Their places go to
the shaders as a few numbers, and every point follows by how far it hangs down. No pack had to be built again: `stock.gd` works out on loading which points are free (`HANGS`, `SKIRTS`).

| What | How it goes |
| --- | --- |
| Long hair | Bends through both weights. It may go no nearer to the chest than where it was combed, so it slides over the back and never through it. Where its middle and its ends lie in a pose comes from the bones that carry them (`_lies_of` in `stock.gd`), so it also lies on the back of somebody who sits bent forward |
| What lies under long hair | Goes dark where the hair is now, because hair in the game is thinner than on a head and pale cloth would shine through (`mane.gdshaderinc`, with the same numbers as the hair). Only what looks to the back, and not under tied hair |
| Skirt | Sways and turns after the hips, and is then pushed out of both thighs and of what is between them. On a lap it lies: beside a scooter's saddle too |
| Hems of polos and shirts, open jackets, hoodies | Go outward only, by as much of them as is free of the body. The lowest edge stands a finger off the shorts |
| Ties and strings of a hood | Swing off the chest when somebody bends or stops, and never into it |

Nothing lifts a hem along the legs, neither a fall nor the wind of riding: the weight at the hips may only go sideways, and `tests/test_swing.gd` checks that. Whoever sits behind somebody gets less
than half of the wind (`air`). Beyond 7 m every second picture is worked out, and beyond 14 m nothing hangs.

```sh
sh tools/mac.sh test tests/test_swing.gd
sh tools/mac.sh draw OUT tests/look_swing.gd --fixed-fps 60 -- --ids linh --only walk,turn,run,sit,ride,blow,fall
```

## Builds

[This sheet](pictures/people/bodies.jpg) shows the twenty of the cast; the fourteen of the street have lines of their own. Each line of `BUILDS` in `build.gd` holds shares of the body that the clothes were cut for: lengths of legs, back and arms,
breadth of chest, waist and hips, depth, and how thick arms, thighs and neck are. `belly` is in metres. To change somebody, change their numbers. Nothing has to be built again.

- No bone is scaled. Joints move, and the skin of clothes, neck and hair is bound to them through a stretch. Hands, shoes and head keep their size, so grips and soles still fit.
- The bodies of the avatars are those of men and women of about thirty. Pupils are therefore narrower in shoulders and chest, with thinner arms and necks and no belly.
- The player keeps the plain lengths of legs, back and arms, because the camera, the scooter and the fights were set for them. Only breadth and depth differ.
- All builds of one sex share the fight clips of its plain body. `motion_scale` sets their hips as high as their legs are long, and `footwork.gd` aims a blow at the height of whoever takes it, see [MOTION.md](MOTION.md#fighters). Teaching the clips anew would take 355 ms and 10 MB a build.
- **The street.** The near clothes of the street are cut from the crowd's own bodies, so a near body looks like the far one if its shares are those that the crowd is drawn with. `Build.drawn()` works that scale out from the line: breadth is the mean of chest, waist and hips, height goes to the top of the skull, depth is `deep`. So chest, waist, hips and thighs of a line of the street have to lie within 2.5 % of each other, or the change is seen; `test_arena.gd` checks it. People still differ: from slim and small to broad and tall. Measured with a cut through both bodies at shoulders, bust, waist, hips, thigh and calf, in the clothes, for each of the three who may take a figure's place:

  | Near body against the far one | Mean difference before | Most before | Mean now | Most now |
  |---|---|---|---|---|
  | Women, breadth and depth | 11 % | 30 % (`f6`; `f5` 26 %) | 2 % | 7 % (calf) |
  | Men, without the one of the crowd whose tee and trousers are another man's | 8 % | 12 % | 2 % | 7 % (calf) |
  | Height, women and men | 1.2 and 2.3 % | 1.3 and 2.3 % | 0 | 0 |

  Two of the women who came first were 2 to 4 % slimmer than their far figure. Others who could come were a quarter broader, and the men were up to an eighth slimmer, which was seen as well.
- After a change, run `test_actor.gd` with and without `-- --fight`. `-- --rig nam` (or several ids) walks, climbs and sits with these people only. `-- --rig street_f5:street_knit` names an outfit too: that one wears the heels of the street. Without it all twenty and the heels are
  measured; `-- --part 1/4` to `4/4` split that into parts of less than a minute.

## The uniform of the school

[Here](pictures/people/uniform.jpg) it is. It follows photographs of the school, by eye. No picture and no logo of the school is in the repository.

| Outfit | What it is | Garments |
| --- | --- | --- |
| `uniform` | A navy polo with ribbed collar and cuffs, each with a thin white line and a gold one beside it, and the crest of VeryGoodSchool on the left of the chest: a shield, red over blue, with a gold star that is too large for it ([PARODY_SIGNS.md](PARODY_SIGNS.md)). Boys wear it over beige khaki trousers, girls tucked into a beige khaki skirt with a wrap and two buttons. White canvas shoes | `m_polo`, `f_polo` |
| `formal` | A white shirt with short sleeves and a navy tie, tucked into the same trousers or skirt | `m_formal`, `f_formal` |

- Everybody at school wears `uniform` unless the cast says otherwise. The player cannot choose `formal`. A picture of a cutscene asks for it with `"wears": {"linh": "formal"}` in
  `staging.json`, and the next picture has the usual clothes again. The last photograph of the epilogue does that.
- `tools/people/sew.py` makes what no avatar has: collar, cuffs, skirt, the shorts under it, and buttons. The skirt goes with both thighs, so it opens in a stride and lies on the lap of
  somebody who sits. The shorts are of the same cloth, and the upper legs under them are cut away.
- Colours are in `OUTFITS` of `wardrobe.gd`, the emblem is drawn by `cloth.gdshader`, and its place comes with the garment (`BADGE` in `dress.py`).

### The borrowed vest of M10

`courier` in `wardrobe.gd` is the uniform with a zipped orange vest over it, two reflective strips, three pockets, and an orange lanyard with the visitor's badge. It has no maker's or company's mark. `story.wears()` says when: from the moment Trang hands the tray over (`m10.tray`) until the plaza is left (`exit_plaza`), on foot, on the scooter, in films and in fights. What the player chose stays in `story.outfit` and comes back by itself. The uniform is under the vest whatever they chose, for it was cut over that polo only.

- `tools/people/courier.py` makes the vest from the packed polo: a shell at least 7.8 mm off it that carries the same weights, so cloth under it cannot come through in a stride. It needs no download, only numpy, scipy, Pillow, meshoptimizer and scikit-image, and takes about a minute: `python3 tools/people/courier.py game/assets/cast`. Run it again whenever `m_polo` is built again.
- Its pack has `"kind": "over"` and says what it lies `over`. `stock.gd` hangs it as loosely as the cloth under it, and fits it to every build, of the public and the private cast alike. `CUTS` names it as `"over"`, and `OVERS` has its colours.
- The badge is `things.gd make("badge")`, hung on the bone `UpperChest` by `wardrobe.badge`. It shows the page of the artifact reader.
- `tests/test_courier.gd` checks who wears it and when, and the tray. `tests/look_courier.gd` draws both.

## Where they come from

Heads, clothes, hands and shoes start from about thirty adults of the Microsoft Rocketbox Avatar Library (MIT). The shapes of the face come from the `_facial` files of two of them.
`game/assets/cast/CREDITS.md` has the licence and the exact revision. The method
was first written for *Veil* and *Atum World*, which belong to the same owner. No asset of theirs is used.

1. `tools/people/faces.py` mixes two heads into one and reshapes it by numbers for width, jaw, nose, lids and so on. It then paints one picture and one relief for it.
2. `tools/people/hair.py` lays broad strips of strands on the skull of the women, along a direction that each style describes, and adds lashes and brows to everybody. `tools/people/fibres.py` grows the men's short hair, hair by hair.
3. `tools/people/dress.py` cuts garments out of several avatars, joins them into one mesh with one picture, removes badges and old colours, and marks which part is shirt, tie, belt or sole.
   `tools/people/sew.py` adds collars, cuffs and the skirt of the school uniform.
4. `tools/people/weave.py` draws the thirteen weaves.
5. `tools/people/moods.py` makes the seventeen shapes of the face. `faces.py` calls it. All heads of one sex share the points of one skull, so what fits one fits all.

`tools/people/pack.py` writes the files and explains their format. Every file ends in `.bin`, because Godot would otherwise convert it or leave it out of an exported game.

## Building them again

This needs Python 3.14 (or an older one with `zstandard`) with numpy, scipy, Pillow and meshoptimizer, about 300 MB of space outside the repository, and no Godot.

```sh
work=/Volumes/NovinoBuild/people/work        # any folder that is not in the repository
art=game/assets/cast
python3 tools/people/fetch.py $work                     # downloads the avatars and shrinks their pictures
python3 tools/people/weave.py $art
python3 tools/people/hair.py $work $art strands         # the picture of the strands
python3 tools/people/dress.py $work $art rig            # both skeletons
python3 tools/people/dress.py $work $art                # all outfits. Name one to build only that: f_polo
python3 tools/people/faces.py $work $art linh           # one head
python3 tools/people/hair.py $work $art linh            # always after the head and the outfit, because hair lies on both
```

Two short ways save time. `faces.py $work $art bare linh` makes only the shapes and leaves the pictures alone. `hair.py $work $art bald linh` packs only the head, with its lashes and brows.
`hair.py $work $art comb linh khanh` makes only the hair again, on the heads that are packed already, and leaves the head as it is. It takes about five seconds for each and needs no `faces.py` before it. It stops when the head in `$work` is not the packed one.
A folder with `fbx`, `tex` and `tree.json` of `fetch.py` is enough to begin with: `faces.py ... bare` puts into it what `hair.py` needs.

**Short hair** (`fibres.py`) is not laid out of broad strips, because these ended in tufts on top. 13,000 to 17,000 hairs are sown on the scalp, closer at the hairline, and each grows along the direction of its cut: from a whorl, away from a parting,
up and over, or down. A cut is a few lines at the end of the file that say how long hair is where, how far it stands off and how unlike each other hairs are. `python3 tools/people/fibres.py $work $art OUT khanh player:quiff` draws a cut from four sides in a few seconds, without the game.
Each hair becomes a strip that `studio_hair.gdshader` turns to the eye, in the colour of the person (`dyed`). Four coarser sets hold fewer and broader hairs and take over where a pixel covers 0.7, 2.1, 9 and 16 mm. The last one (`last`) has about 300 and is for heads a few pixels high.

`brow` cuts off what would hang down between the eyes. Hair grows round the women's ears, and not across them (`over_ears` in `hair.py`).

Two rules keep the outline of the women's hair clean. A strip that lies on the head all along is laid with `close=True`, and the shader then never shows its inside: beyond the horizon of the head the insides
of strips were what made the outline of tied-back hair blocky. And a strip must not be as wide as it is long, or it looks like a scale. Any change in how many strips a style begins with moves all
later ones, because they share one row of chance, so look at everybody who wears it.

Behind the parting of the women's loose and tied styles two extra patches of strips (`loose()` in `hair.py`) cover what used to be a dark gap at the crown. Bake one person after another on a machine with 8 GB: two
runs of `faces.py` side by side filled its memory. `hair.py` needs the `$work/faces` that the head was made with, or it cannot put the moods back into it.

Dark hair in the shade is seen by the sky in it. `mirrors()` in `light.gdshaderinc` turns the surface of the hair a little to the eye and lets every hair stand a little otherwise, so a sheen follows the waves where there was one black shape.
The first highlight is broad enough that two locks a few degrees apart do not shine all or nothing, and light that comes through hair is seen only along the outline of the head.

To change somebody, edit their line in `PEOPLE` (`faces.py`) or their style in `MEN` and `WOMEN` (`hair.py`), run the last two commands for them, and look at the result:

```sh
sh tools/mac.sh draw OUT tests/look_people.gd -- --public --ids linh --shots near,face,side,full --at day,night
```

`--ids linh:formal` puts another outfit on. `tests/look_rider.gd` draws riders, with Nam and with Linh behind the player.

`--moods all` draws the nine moods instead, and `--talk 16` adds sixteen pictures of somebody who speaks. `tests/look_people_town.gd` draws people in the town, by day and by night.

A new outfit needs a line in `OUTFITS` of `dress.py`, and one each in `OUTFITS` and `CUTS` of `wardrobe.gd`.

### Guests behind shop windows

`game/assets/cast/guests` has eight pictures of 4.8 by 2.4 m: for cafés, restaurants, salons and clinics a near row and a middle one. They show the **public** company of the street at furniture from Poly Haven, and they are the same whichever cast the game has: pictures of the studio's performers may not be in this repository. `tests/make_guests.gd` draws them with the figures, clothes and gestures of the game, and `tools/people/guests.py` halves and packs them; its head has the commands. Draw them again when the company's heads or clothes change. `heads.json` beside them says where each head is, as shares of the picture from the left and from the top, and 1 for who looks out at the street, so that the engine can let it move: new pictures need new numbers there. Together they are 0.4 MB in the repository. On the graphics card they take 12.6 MB once the engine's `tools/play/pack.gd` has run for the release, and 50 MB in a copy where it has not.

`tests/look_guests.gd` looks at them from 2, 3.5 and 5 m before the pane, by day and by night, and with `--coarse` at the engine's own.

## The private studio cast

The owner's studio has 110 finished performers. With their packs on the machine they play our people: their head, eyes, teeth, ears and neck, on our own skeleton and builds, in our
own clothes, with our moods, blinks and syllables. Whoever has no pack is played by the public cast, one by one. Without the packs nothing here does anything, and the game is as it was.

```sh
sh tools/play_cast.sh --check                                    # says which people it found
NOVINO_PRIVATE=1 sh tools/mac.sh play --play --middle            # copies the packs to the MacBook and plays with them
```

`play_cast.sh` looks into `/Volumes/NovinoBuild/cast32/closer` first, then into `street` beside it and then into `/Volumes/NovinoBuild/cast32`. `closer` and `street` hold all 37 packs and differ only in the hair: `closer` has the round bends that `studio_hair.gdshader` wants near by (`rounder` in `groom.py`). The third has the first 28. Older folders are left as they were. To try new packs on a test machine while others use the old ones, `NOVINO_STUDIO_AT=private-closer` gives them a folder of their own there (`tools/mac.sh`).

**Privacy.** This repository is public. Meshes, pictures, screenshots and descriptions of the performers stay outside it, in `/Volumes/NovinoBuild/cast32`. Only their numbers appear here.

### Who plays whom

`CASTING` in `game/place/people/studio.gd` is the only place that says so.

| Role | Performer | Role | Performer |
| --- | --- | --- | --- |
| Phong (`player`) | lead | Linh | p078 |
| Nam | p067 | My | p056 |
| Khánh | p028 | Chi | p037 |
| Đức | p095 | Trang | p016 |
| Tú | p051 | Cô Lan | p107 |
| Long | p071 | Chú Tám | p024 |
| Chú Hùng | p100 | | |

See `CASTING` for the rotating roles and street company. Every person of the story is 18 or older, and so is every performer.

### How it works

| File | What it does |
| --- | --- |
| `game/place/people/studio.gd` | The casting, and which packs are there |
| `game/place/people/studio_life.gd` | `life.gd` with lids that are shapes of the face and no bones: `lid_half`, `lid` and `wide` |
| `game/place/people/studio_skin.gdshader` | Their skin, the drawn eye, teeth, gums, and dark roots on the scalp, in our light |
| `tools/people/studio/fit.py` | Fits the head to our skeleton, bakes twenty shapes of the face, thins it to about 25,000 triangles, and runs the neck into ours so that every collar fits |
| `game/place/people/studio_hair.gdshader` | Their hair: every strip turns to the eye and is painted as single hairs from near, in our light |
| `tools/people/studio/strands.py` | Bends the studio's hairs once, on the processor, the way the studio's own shader for that style bends them in every frame |
| `tools/people/studio/groom.py` | Thins the bent hairs to what the game can draw, with three coarser levels, and makes lashes and brows |
| `tools/people/studio/found.py` | Checks the packs and names the people |

A pack lies in `novino/<id>/`: the head, its lashes and brows, the hair (four for the player), the picture of the face and its relief. All 28 together take 86 MB on disk.
The hands are ours, in the colour of the performer's skin. `cast.json` and the builds are not touched: a performer takes the height and shape of the role.

**The hair is the studio's own.** There a hair is a band of up to ninety steps, and a shader of hundreds of lines per style combs, waves and clips it while it draws. `dump.gd.in`
writes those bands down together with everything that the shader is told for that performer (`dump/<id>.hair`). `strands.py` turns the shader's own text into C++, runs it once for every
step and keeps where the hair then lies, how wide and what colour it is, and how much sky it sees. The studio's shaders are read where they lie and never copied here. What is left for our shader is to
turn each strip to the eye, to keep it at least a pixel wide, to paint the single hairs on it and to light it.

- People of the story take the studio's second level, the crowd its third. Fewer hairs are made wider until they cover as much as all of the studio's did.
- Three coarser levels hold 38, 13 and 5 of 100 hairs, those that show most. They take over where a pixel covers 0.7, 2.1 and 9 mm. The same numbers stand in `groom.py` and in the shader.
- Long hair keeps its width to the end. The studio's ends are so fine that a white shirt shone through them. Each hair that is painted on a strip ends for itself.
- **From near every strip is the hairs it stands for.** A strip of the story's people is 1.4 mm wide and one of the crowd's up to 3.5 mm, and as long as each had one tone they looked like strips of paper from half a metre. Where a pixel is smaller than about half a millimetre, the shader paints single hairs 0.42 mm apart
  on them. Each has a tone, a gloss, a root and a tip of its own. Between them there are gaps at the edge of a strip, at its end and along the outline of the head. `mean`, which `stock.gd` reads from the hair, is the middle colour of a head: a light strip stands for some light hairs among dark ones, so grey hair is grey hair by hair and not in stripes.
- Strips lean to either side by chance, so that two of them cross on a long slant. When all faced the eye squarely they changed places in square steps.
- The studio's hairs have a corner every 10 to 30 mm. `rounder` lays a curve through them, and bends are kept to 0.4 to 0.7 mm. That is a quarter more points than before.
- Hair that falls over an ear is laid over it (`off_ears`), so no skin looks through. What is combed behind the ear stays there.
- Skin between the roots is darker and greyer the closer the hairs stand, as it lies in their shade. It was as bright as a forehead and shone through where hair is parted.
- The dark roots on the scalp follow the hairline that the studio tells its own scalp shader, with the same thin places at shaved sides (`hairline` in `fit.py`).
- Long hair moves in the wind as much as that of the public cast. Short hair stands still.

**Phong's four cuts.** `crop`, the first one and what a new game begins with, is Phong's own hair. The other three are the studio's too, from men with nearly the same skull: `fringe` from p095,
`quiff` from p089, `tousled` from p104, dyed in Phong's colour (`PLAYER` in `groom.py`). The small drawing of `crop` in the menu is longer and parted when a performer plays Phong (`own_hair` in `game/ui/picture.gd`); the other three fit both.

**Size of the head.** The studio's figure is 1.69 m tall in its own metres and ours 1.80 m, 1.065 times as much. Phong's head is made 1.035 times as large. So it is about 3 in 100 smaller for
the body than in the studio, and not too large. What looked like a big head was the missing volume of the hair.

Head size, place and the reading of the studio's sheets follow Veil's `tools/workshop/cast32` and `people/v32`, same owner.

### Building the packs again

```sh
work=/Volumes/NovinoBuild/cast32
py=/Volumes/NovinoBuild/people/venv/bin/python
$py tools/people/studio/restore.py $work                     # once: fetches the studio of the pinned commit. Needs access to the private repository
sh tools/people/studio/bake.sh $work p078 p037               # opens the studio on the MacBook and brings the bare numbers back. Five or six at a time
sh tools/people/studio/bake.sh $work --hair p089 p104         # only the hair: for Phong's other cuts, or after a change of dump.gd.in
sh tools/people/studio/bake.sh --clean                       # and removes the studio from the MacBook. It takes 560 MB there
sh tools/people/studio/bake.sh $work --face p015 p018         # only the head, for somebody whose hair is already there
$py tools/people/studio/fit.py $work linh                    # a role or a number, about a minute and a half each. No name builds all of the casting
$py tools/people/studio/fit.py $work --hair linh             # only the hair, on the head that lies there: seconds
NOVINO_PRIVATE=1 sh tools/mac.sh draw $work/pictures/x tests/look_people.gd -- --ids linh,student:::1 --shots near,side,back
```

After each successful transfer the MacBook keeps checksums in `~/novino-run/studio-cast/.receipt`. The next bake and `--clean` refuse linked, changed or unrecognised folders. If an older bake or an interrupted transfer left one, inspect it and move the folder aside before baking again.

Streaks that the hair before the ears left in every photograph are taken out at the same place on all sheets (`LOCKS`), where the face used to end in a faint edge. `fit.py WORK --face` makes only these pictures anew. A change of the fit, the hair or the casting needs only `fit.py`. `$work/novino/looks.json` may say otherwise for one performer: `{"p000": {"grey": 0.4, "dark": 0.5}}`, which now counts for the brows and lashes alone. `mend` there takes something that the camera saw and that is no part of the face, such as a loose
lock on the forehead, out of the picture: an outline in shares of the sheet, and either `from`, where the grain comes from, or nothing, and then the other half of the face takes its place.

### What they cost

`tests/time_people.gd -- --private` on the MacBook, 1920 x 1080. The old packs with our own strips of hair and the new ones with the studio's took turns under one lock, four rounds at a
load of 9 to 20 from other programs. Milliseconds that the frame takes longer, least and most. In every round the scene for three and the fight cost more than before by about as much as the
table says, so the difference is real; its size is good to about 0.3 ms.

| Scene | Our strips, before | The studio's hair |
| --- | --- | --- |
| Close-up, one person at 1.5 m | 2.8 to 3.0 | 1.7 to 3.3 |
| Scene, three people at 2.5 m | 4.4 to 4.5 | 4.9 to 5.3 |
| Fight, sixteen people at 6 m | 5.8 to 6.2 | 6.4 to 6.5 |
| Crowd, twenty people at 15 m | 2.1 to 2.4 | 2.3 to 2.4 |
| Crowd, twenty people at 40 m | 0.9 to 1.3 | 1.5 to 1.9 |
| Graphics memory, twenty people | 538 MB (shapes 217) | 703 MB (shapes 383) |
| Ordinary memory, twenty people | 113 MB | 144 MB |
| Dressing twenty, files read for the first time | 1.5 to 1.9 s | 2.4 to 2.9 s |

**With single hairs painted on the strips**, in turns with the packs and the shader before it, within one run, as in the owner's window (MetalFX from 65 %, 1920 x 1080, MacBook). Milliseconds over the same picture without the person:

| One person | Before | Single hairs |
| --- | --- | --- |
| `player` at 0.5 m | 2.9 | 3.7 |
| `player` at 1.5 m | 1.6 | 2.1 |
| `my` at 0.5 m | 2.8 | 3.7 |
| `my` at 1.5 m | 1.6 | 1.8 |

One person holds about 90 MB on the graphics card instead of 84.

Nearer than about 1.3 m in a window of 1080 lines all hairs are drawn. A window with
twice the lines draws the finer levels twice as far away.

### Not good enough yet

- The outer edge of hair is a little rougher than the studio's. MetalFX gathers it over a few pictures, so it is finest when nobody moves.
- One pack (p034) has a small dark line that `mend` could take out.
- Hands are ours, in the colour of the performer and without their own veins and lines. At the nearest the game shows hands, about a metre, a line on a finger is less than a pixel, so this waits for a picture that goes nearer.

## What they cost

Measured on the MacBook with `tests/time_people.gd` (add `-- --plain` for the plain stand-ins), at 1920 x 1080 with 4x MSAA and one sun with a shadow. The numbers are what the whole frame
takes longer than the same frame without people. The first column is from the calmer of two runs, the last from one in which other programs kept the machine busy.

| Scene | All | Each | Each, busy machine |
| --- | --- | --- | --- |
| Close-up, one person at 1.5 m | 2.9 ms | 2.9 ms | 3.6 ms |
| Scene, three people at 2.5 m | 4.6 ms | 1.5 ms | 2.0 ms |
| Fight, sixteen people at 6 m | 5.4 ms | 0.34 ms | 0.48 ms |
| Crowd, twenty people at 15 m | 2.0 ms | 0.10 ms | 0.19 ms |
| Crowd, twenty people at 40 m | 0.9 ms | 0.05 ms | 0.07 ms |

All twenty at once hold 472 MB on the graphics card: 358 for pictures, 96 for shapes, the rest for smaller things. It was 542 MB until the gloss of each relief became a small picture of its
own: a graphics card has no format for three values and kept a fourth byte for nothing (`_small` in `stock.gd`). The gloss at half its size differs by 1 in 100, the relief itself by nothing.
The shapes of the face are about 34 MB of it by calculation. A scene with five people uses roughly a quarter.

Somebody who speaks near by costs the processor about 0.02 to 0.03 ms a frame, where a silent face costs 0.01 ms. Reading a new line takes 0.2 to 0.4 ms once. Drawing the inside of heads costs
about 0.3 ms in a close-up and nothing that could be told from noise farther away.

Dressing all twenty for the first time takes 1.3 s, or 2.9 s on a busy machine, because their files are read then. Once the files are in memory it takes 8 ms for all twenty. The first fighter
of each build costs 12 ms more. A scene or a fight should therefore call `wardrobe.expect(ids)` a few seconds before new people appear, which reads the files beside the game.

### People of the street

`tests/look_strangers.gd -- --play --middle --pace` times one corner of S1 in turns with nobody, three and as many as there are (eight are allowed, six were near). At a load of 33 to 39 from other programs a whole
picture took 51.5, 51.3 and 51.0 ms, with turns that differ by 1 ms: more of them cost less than can be told from noise, about 0.5 ms. Four later series agree with it, with turns that differ by 5 to 20 ms: S1 again, S1 with the private cast (77.6, 77.8 and 74.4 ms) and two tables with all eight there (91.2, 89.8 and 90.1 ms). `--stutter` goes through the street: a picture in
which somebody gets or gives back a figure costs the processor 2 to 3 ms and at most 6.5 to 7.8, and one in which the company is made ahead 2.5 ms, in 95 of 100 below 8.4. Single ones took 45 ms, each time another
job, so that is most likely the busy machine. They fall into the first seconds of a game. The ten heads of the street take 10 MB on disk. To seat somebody on a scooter with a helmet takes 4.4 ms at most.

Finer hair, riders and pauses in meals against the code before them (`3ef5fbe`), old and new in turns in one run on `--middle`, at a load of 7 to 12 from other programs. What is written is the median of all pairs of turns, and in brackets where the
middle half of them lies. So these differences are smaller than what the busy machine does by itself:

| New against old | Public cast | Studio cast |
|---|---|---|
| Fight, sixteen people at 6 m, 12 to 16 ms | -0.17 ms (-1.20 to 1.25) | 0.16 ms (-0.41 to 0.82) |
| Fight, sixteen people at 12 m, 8 to 13 ms | -0.38 ms (-1.99 to 1.03) | 0.03 ms (-0.43 to 0.63) |
| S1 plaza, six figures, 84 ms | 0.34 ms (-0.98 to 1.61) | -0.90 ms (-2.21 to 0.95) |
| Two tables in Hải Âu, seven figures, 84 to 88 ms | 0.19 ms (-1.29 to 1.90) | 0.71 ms (-1.48 to 2.29) |

Short hair drawn hair by hair, creases and the clothes of the crowd against the code before them (`c5a2cbb`), public cast, the whole frame against the same frame without people. Old and new ran in turns, three of each, and the median is written.
The first three rows are from a quiet hour before the fourth set of short hair, which is not drawn that near. The others are of the final code with other programs running, and are good to about 0.5 ms:

| `tests/time_people.gd` | Old | New |
|---|---|---|
| Close-up, one person at 1.5 m | 3.1 ms | 2.4 ms |
| Scene, three people at 2.5 m | 5.1 ms | 4.4 ms |
| Fight, sixteen people at 6 m | 5.7 ms | 5.8 ms |
| Crowd, twenty people at 15 m | 2.3 ms | 2.7 ms |
| Crowd, twenty people at 40 m | 0.95 ms | 1.1 ms |
| `--street`: eight of the street, 4 to 20 m (four turns) | 2.1 ms (2.0 to 2.6) | 1.1 ms (0.2 to 1.8) |
| `--street --small`: the same at the size of `--cheap` (four turns) | 0.5 ms (0.2 to 1.3) | 0.1 ms (-0.1 to 2.8) |

The boots, the closed necks and the matching bodies of 2027-01-02 cost nothing that can be told from noise: with old and new code in turns, ten each, eight of the street took 2.0 and 2.4 ms more than an empty picture (the middle turn 2.4 ms both times), with turns from -0.8 to 3.9 ms, for 95 and 97 thousand faces in 37 calls each.

So the usual street is not slower. Twenty of the cast in one picture from 15 m on probably cost a few tenths of a millisecond more. All twenty hold about 580 MB on the graphics card instead of 494, because short hair now has 200 MB of shapes with everything else and not 112.
The time of `--cheap` in the town itself and that of the private cast were drowned by other programs.

Three things pay for the finer hair: in the shadow of the sun hair no longer asks for the light of the town, public hair takes its coarser sets a fifth nearer (`lod_bias` in `wardrobe.gd`), and the broader strips of the studio's long hair end at 4 m.

## Pictures

Now: [all twenty bodies](pictures/people/bodies.jpg), [all twenty faces by day and by night](pictures/people/faces.jpg), and [the moods](pictures/people/moods.jpg).

[Guests behind shop windows](pictures/people/shop_guests.jpg), two metres before the pane at night: above the engine's, below ours.

The first pass, before and after: faces [1](pictures/people/face_1.jpg) and [2](pictures/people/face_2.jpg), whole figures [1](pictures/people/full_1.jpg) and
[2](pictures/people/full_2.jpg). They show the old cast without builds, and with a squint that has since been put right.

## What is not good enough yet

- A mouth that talks shows no tongue between the teeth, and `ư`, `ơ` and `t` look much alike, because none of the seventeen shapes is made for them. English is read by rules, so a rare name can be wrong.
- People behind shop windows turn and lean but move no mouth and lift no glass, for they are pictures (`anka_guest` in `shops.gd`). A mouth needs no new picture: in `anka_guest`, for `head.z > 0.0`, the strip from 20 to 60 mm under the head's middle moves down by 6 mm times a syllable, and a dark line is laid where it parts. A lifted glass needs a second picture of each room with the hand at the mouth (`make_guests.gd`, gesture `chair_eat` at 0.36), and a mix of both within 0.3 m of that guest.
- Voices on the radio have nobody who moves a mouth.
- At the change from the crowd's figure to the near one the haircut is the nearest that one of the company has. When several with the same haircut are near at once, the last of them gets another one.
- Only the near figures empty their bowl or glass sip by sip; whoever drinks farther off has one that stays as full as it is. The tables of a café keep glasses that nobody drinks from, and knees of whoever sits at the corner of a low table go through its top.
- Behind shop windows everybody sits still, all shops of a trade have the same guests, turned or shifted, and who stands at the counter in the back is still one of the engine's coarse crowd.
- The teeth of `nam` have a dark notch at one side in a grin with the mouth wide open.
- Cloth swings as a whole and makes no new folds: those are part of its shape and picture. Hair moves as one body with soft ends and does not part into strands.
- From less than about 30 cm one can tell that the hair of the public women is made of strips. The men's short hair and that of the studio's performers hold from nearer.
- All heads of one sex share one skull, so the faces are related more closely than those of twenty real people. "Hurt" draws a small double line at the brows of `chi`.
- In the middle of a running stride the skirt lies close to the back of the thighs.
- While somebody with long hair falls, single strands can go through the collar for a moment.
- The boys' polo follows the hips. In a high kick its hem goes up with the thigh and does not fold.
- All twenty people pass `test_actor.gd` with their feet, on stairs and slopes too. What is still not perfect at other speeds than those of the test is written down in `docs/MOTION.md`.
- Pictures are kept uncompressed on the graphics card, because an exported Godot cannot compress them.
- Faces can be read at night away from lamps, because the shaders add a faint light at the lens (`LENS_LIGHT` in `light.gdshaderinc`). It is flat, and no substitute for real light there.
