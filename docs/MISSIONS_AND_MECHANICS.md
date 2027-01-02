# Mission Line, Combat Highlight & Foundation-Reuse Blueprint

> **Design North Star:** Short, punchy 4-Act story (~16 main missions, 3–4 hours) with **zero heavy gating** — after a brisk 10–15 minute intro teaching combat, wheels, and BQL security, the whole MegaBay Park 1 sandbox is wide open. **Freeflow combat (Boxing + Muay Thai + Wing Chun) is the star attraction.**

---

## 1. The Sandbox Curve (No Artificial Gating)

| Phase | Time | What Opens Immediately |
|---|---|---|
| **Opening (`open_eighteen`)** | 0–5 min | B1.02 apartment intro → playable Vibo200 ride to VeryGoodSchool → framed at the gate → Probation Notice. |
| **Intro Guidance (Missions 1–2)** | 5–15 min | Quick hands-on lessons: **Freeflow basics** (Chú Tám’s boxing intro + first court scrap), **Scooters & Cars** (borrow/drive/wreck any VeryFast), **BQL Security** (1–3 stars & cooling off in the Old Village), **Money/Jobs** (first café shift), **Classes** (first bell). |
| **Full Sandbox Let Loose** | 15 min+ | **Entire MBP1 map open** (BlueGem, VeryGoodSchool, VeryBright, Bồ Nông, VeryCommercial, GizmoPark, VeryUni, Cua Biển, Vỏ Sò, Sparkle Salt Cove, Old Village). Fight anyone anywhere, jack/wreck any VeryFast scooter or car, take part-time jobs, attend classes, buy bats/clothes/snacks, train Muay Thai & Wing Chun with Chú Tám, flirt & go on dates — in any order alongside the 4 Acts. |

---

## 2. Combat Highlight: Boxing + Muay Thai + Wing Chun

Borrowed directly from Veil’s proven freeflow philosophy ([COMBAT_FEEL.md](/Users/nmmacmini/veil/docs/COMBAT_FEEL.md), [fight.gd](/Users/nmmacmini/veil/game/player/fight.gd)): **one key, one job**, crisp target-switching with WASD, directional hitstop, selective shockwave ripples (`fight_light.gdshader`), aimed throws into benches/bushes/bystanders, and crowd attack-turn scheduling (`melee.gd`).

### Control Map (Zero Blades — Street Props Replace Knife)

| Key | Combat Job | Notes |
|---|---|---|
| **LMB** | Freeflow Strike / String | Steer with WASD to switch opponents mid-combo; rhythm-beat timing scores double. |
| **R** | Heavy Strike / Style Finisher | Triggers Muay Thai / Wing Chun heavy & taught combos. |
| **C (tap / hold)** | Counter / Guard | Tap on gold ring for Boxing slip-counter, Muay Thai knee-catch, or Wing Chun **Pak Sao / Tan Sao** trap-and-chop. Hold to guard. |
| **Space** | Dodge / Slip | Evades red unguardable attacks (BQL tackles, heavy bat swings); attack on foot plant for instant riposte. |
| **F** | Clinch / Trap → Aimed Throw | Tap F mid-combo to trap arm/clinch; steer WASD + F to throw into walls, benches, parked scooters, or another attacker. |
| **E** | Takedown / Finisher | Finishes staggered rivals or triggers full-combo Wing Chun **Chain-Punch Flurry** / **One-Inch Punch** knockout! |
| **G** | Quick Throw (Prop) | Tosses a brick, stone, water bottle, or traffic cone to stun/interrupt or shatter a car window. |
| **1–4 / Wheel** | Hands & Non-Lethal Props | `1` Bare Hands · `2` Baseball Bat · `3` Bamboo Stick / Broom · `4` Bricks / Stones / Cones / Firecrackers. |

### Chú Tám’s Three Disciplines (Reuse vs. New Opus Wing Chun Craft)

| Discipline | Source & Production Bar | Signature Moves |
|---|---|---|
| **1. Boxing** *(Starts unlocked / Intro)* | **Reuse & refine from Veil** (`jab`, `cross`, `hook`, `rib`, `rising`, `parry`, `turn_left`/`turn_right`, slip-counter). | Crisp 1–2–hook rhythm, shoulder-roll slip counters, snapping body shots. |
| **2. Muay Thai** *(Session 1 at Chú Tám’s)* | **Reuse & extend from Veil** (`kick`, `sweep_low`, `clinch`, `knee`, `catch_knee`, `elbow`, `shoulder`). | Plum clinch → driving knee (`F → R`), low calf-sweep that trips crowds, stepping horizontal elbow. |
| **3. Wing Chun** *(Sessions 2 & 3 at Chú Tám’s — **NEW SIGNATURE SHOWPIECE**)* | **Crafted by Claude Opus using Veil’s exact combat workflow:** study real Wing Chun footage/videos first → measure frame timings, bone poses, footwork pivots, and rig `SPACING` → tune `FEEL` impulses, camera kicks, and paired defender stagger → inspect at **10 fps in motion** before approval. | • **Chain Punches (*Liên Hoàn Quyền*):** Iconic rapid-fire centerline vertical-fist barrage (`L→R→L→R→L`) driving an opponent backward.<br>• **Pak Sao / Tan Sao Trap & Knife-Hand Chop:** Sticky-hand parry turning an incoming punch into a crisp neck/shoulder chop.<br>• **Short-Bridge Elbows (*Chỏ Ngắn*):** Rapid close-range slicing elbows inside pocket distance.<br>• **Centerline Stop-Kick:** Snappy low front kick interrupting charging bullies/guards.<br>• **One-Inch Punch (*Thốn Kình*):** Short-range explosive palm/knuckle finisher that blasts a rival back across the street with the full `fight_light` shockwave! |

### Instant Combat Playgrounds (Just Like Veil)
- **Chú Tám’s Back-Alley Sparring Mat:** Walk in anytime in freeroam to train Boxing, Muay Thai, or Wing Chun combos.
- **Quick-Launch Brawl Arenas** (like Veil’s `--spar` / `--brawl` / `--pressure`):
  - *BlueGem Court 4-on-1* (4 varsity jocks)
  - *VeryCommercial Plaza 6-on-1* (Bồ Nông Scooter Crew)
  - *Salt Cove Security Pressure* (16-wave BQL Security guard brawl — pure "pick a fight in the yard" bliss!)

---

## 3. GTA-Style Free Combat & Offense Ladder (Anywhere, Anyone)

No invisible "safe zone" walls that disable your fists. You can taunt or throw hands with **anyone** anywhere in MegaBay Park 1, with natural comedic consequences:

| Target | How They React | Offense / Heat Result |
|---|---|---|
| **Rival Crews (Varsity Jocks, Bồ Nông Crew, VeryUni Flexers, Villa Cliques)** | Talk trash and eagerly square up in groups (1-at-a-time melee turns like Veil, surround framing). | **0–1 Star** (only draws BQL if a guard sees it or it spills onto a main boulevard). Drops VND pocket change & street cred. |
| **VeryGoodSchool / VeryBright Students** | Tough kids swing back; nervous kids scatter yelling *"Cô Lan ơi!!"* | **1 Star** if prefect/guard nearby + minor Conduct Score dip. |
| **Adult Residents (Shoppers, Joggers, Aunties, Uncles)** | Hilarious non-lethal reactions — dodge, swing a tote bag/umbrella, yell *"Ối giời ơi, bảo vệ đâu?!"* and whip out their phone. | Instant **1–2 Star BQL Security** + Conduct warning if witnessed near campus. |
| **Vehicle Drivers / Parked VeryFast Cars** | Pulling a driver out of a Very 7 / Vibo200 makes them sprint after you yelling; smashing a car with a bat/brick triggers car alarms & bystanders filming. | **1 Star** (scooter borrow) → **2 Stars** (car jacking / bat smashing) → **3 Stars** (wrecking multiple cars or ramming BQL buggies). |
| **VeryBigHomes Security (BQL) Guards** | Blow whistle, radio backup, fight back with blocks, grabs, and baton-taps (non-lethal). | Instant **2 Stars** → escalates to **3 Stars** (buggy pursuit, boulevard cone barricades, Chief Hùng on megaphone). |

- **Cooling Down:** Duck into the **Old Village 2m lanes**, slip behind shophouses/parks out of sight, or change outfit at BlueGem B1.02 / VeryCommercial — stars fade one by one (Veil’s `watch.gd` cooling curve).
- **Getting Busted:** Never death or prison — smash-cut to **BQL Office** or **VeryGoodSchool Detention**, pay a small VND fine (capped to pocket cash) or do a 15-second chalkboard/sweeping gag, and walk straight out keeping all your gear.

---

## 4. Complete Mission Line (16 Main Missions + Side Stories)

Every mission has a **tailored completion stinger cutscene + card + reward** (never an abrupt fade), and every Act opens and closes with a **directed setpiece cutscene**.

### Prologue
- **M0 · *Happy 18th, Don’t Mess Up* (`open_eighteen`):** Directed opening in B1.02 → short playable Vibo200 ride to VeryGoodSchool with Nam → framed for pink foam on Cô Lan’s Very 8 → Probation Notice artifact.

### Act I · *Probation & Petty Justice* (BlueGem & VeryGoodSchool)
*(Opening Cutscene `act1_start`: Linh slips Phong the BQL Gate-Cam Printout outside detention.)*
1. **M1 · *First Bell & First Fist*:** Attend a brisk 60-second VeryGoodSchool PE/Boxing intro class (learns dodge/counter) → chase a prefect snitch into the **Old Village lane** → meet **Chú Tám** (unlocks Boxing fundamentals + sparring mat + safe haven).
2. **M2 · *Clock In, Cash Out*:** Work a quick, funny first barista shift at **My’s Bồ Nông 2 café** (introduces money/jobs & meets My) → two of Đức’s jocks try to trash the café patio → freeflow street brawl + 1-star BQL scooter escape (**entire sandbox now wide open!**).
3. **M3 · *VeryBright Scrimmage*:** Track Đức’s foam supplier to the **VeryBright College** fence line; toss bricks/cones to distract the gate guard, grab the receipt, and scrap with VeryBright/VeryGoodSchool ringers.
4. **M4 · *Court Rules* *(Act I Finale / Boss)*:** Confront **Đức** at the **BlueGem Sports Court** — 4-on-1 freeflow brawl + BQL buggy escape → Đức taps out and drops the **VIP Salt Cove Flyer** → Cutscene `act1_end`.

### Act II · *Cash, Chaos & Scooters* (Bồ Nông & VeryCommercial Mega Mall)
*(Opening Cutscene `act2_start`: Tú "Throne" and the Bồ Nông Scooter Crew rip down Nam’s posters outside VeryCommercial.)*
5. **M5 · *Banner Swap*:** Climb/sneak around **VeryCommercial Mega Mall** forecourt to swap Khánh’s VIP promo banners for Nam’s *"Everyone’s Invited"* flyers while dodging 2-star BQL scooter guards.
6. **M6 · *Bat Meets Plastic*:** Pure GTA mischief — **Chi** shows up with an aluminum baseball bat; roll up to Tú’s livestreamed scooter flex on Bồ Nông 2, smash 5 parked show-scooters to pieces, and escape a raging 2-star BQL chase on a borrowed **Very 7**.
7. **M7 · *Bus Hijink*:** Nam’s band gear gets impounded at the mall loading zone — "borrow" an empty **VeryBus** (or EZ Van), smash through a row of cardboard VIP standees, and drop the speakers at Chú Tám’s alley.
8. **M8 · *Midnight on Bồ Nông 2* *(Act II Finale / Boss)*:** **Midnight Scooter Race** down lit Bồ Nông 2 against **Tú "Throne"**, finishing straight into a **6-on-1 VeryCommercial Forecourt Brawl** (freeflow + bats/cones) → Tú respects Phong and flips his crew → Cutscene `act2_end` pointing across the lake to GizmoPark.

### Act III · *The Flex & The Receipt* (GizmoPark & VeryUni)
*(Opening Cutscene `act3_start`: Anh Long flexing by his white Very 9 at VeryUni, harassing Trang over her camera.)*
9. **M9 · *Golden Hour Frame*:** Help **Trang** rescue her memory card from Long’s gym-bro buddies on the **VeryUni colonnade** (great Wing Chun playground) and grab candid shots of Long arguing with Khánh.
10. **M10 · *Intern of the Month*:** Borrow a courier/intern vest (disguise mechanic) to bluff past **GizmoPark** lobby security, dodge floor guards, and swap Long’s investor slide deck with Nam’s meme reel.
11. **M11 · *Lake Loop Pursuit*:** Long bolts in his leased white **Very 9** around **Vỏ Sò Lake** — high-speed vehicle pursuit in any VeryFast ride, ramming/tossing bricks while outrunning a **3-star BQL megaphone lockdown**.
12. **M12 · *Under the Star* *(Act III Finale / Boss)*:** Night showdown at the **GizmoPark Fountain** (giant red-and-gold holiday LED star blazing behind you). Multi-wave brawl against Long’s crew + smash Long’s Very 9 until he hands over the **Signed 68M VND Event Invoice** → Cutscene `act3_end` as the leak blows up the class group chat.

### Act IV · *Crash Salt Cove* (Vỏ Sò / Cua Biển & Sparkle Salt Cove)
*(Opening Cutscene `act4_start`: Graduation Eve war-council at Chú Tám’s Old Village shack with all crews & dates.)*
13. **M13 · *Wristband Run*:** Raid the **Cua Biển** villa print kiosk for VIP Salt Cove wristbands; brawl villa prefects across the paired-villa lanes and escape through the Vỏ Sò pool gardens.
14. **M14 · *Chú Hùng’s Tea Break*:** Choose how to neutralize the Vỏ Sò bridge checkpoint — either complete a funny last-minute favor for **Chú Hùng** so he "conveniently" leaves the south gate unguarded, or stage a massive firecracker/scooter decoy with Tú’s crew.
15. **M15 · *Speakers on the Sand*:** Escort Nam’s PA gear in an **EZ Van / VeryBus** through a 3-star BQL barricade gauntlet across Vỏ Sò Avenue right onto the **Sparkle Salt Cove** promenade.
16. **M16 · *Last Bell on the Pier* *(Act IV Finale / Boss)*:** Sunset-to-fireworks finale on the **Sparkle Salt Cove** white sand and palm huts — big crew brawl against Khánh’s villa clique, culminating on the **round pier** with **3 endings** (Broadcast the Receipts / Clean 1-on-1 Pier Fight / Cut a Deal) → Cutscene `act4_end` + **Conditional Epilogue (`epilogue`)** with the **`Bến trả MBP 2-3`** VeryBus teaser!

---

## 5. Side Activities, Classes, Jobs & Romance (Always Open)

- **Chú Tám’s 3 Martial Arts Sessions (Early-accessible optional challenges):**
  1. *Boxing Fundamentals* (M1) → sharpens jab-cross-hook & slip counter.
  2. *Muay Thai Clinch & Low Kick* (open anytime after M2) → unlocks clinch-knee, elbow, low sweep.
  3. *Wing Chun Masterclass* (2 quick sessions open after M3/M4) → unlocks **Pak Sao trap-chop**, **Chain-Punch Flurry**, and **One-Inch Punch** finisher!
- **VeryGoodSchool Classes (Short 45–60s mini-games on a school bell schedule — attend 3 to satisfy probation, more for perks):**
  - *PE / Sparring* (+max stamina & faster combo meter)
  - *Civic Ed / Debate* (talk your way out of 1-star BQL warnings + bonus charm)
  - *Physics / Workshop* (+thrown brick/bat impact & better vehicle handling)
  - *English / Art* (+25% part-time job tips & unlock custom scooter decals)
- **Part-Time Jobs (VND Economy):**
  - *Bồ Nông Café Barista* (chill drink orders + eavesdrop gossip)
  - *MBP1 Scooter Courier* (timed deliveries across BlueGem, VeryUni, Vỏ Sò)
  - *Salt Cove Beach Attendant* (hauling loungers, shooing unruly tourists, comedy gigs)
  - *Chú Tám’s Garage Helper* (test-driving & delivering repaired VeryFast rides)
- **Romance & Flirting (`regard.gd` 4-Stage Arcs — Linh, My, Chi, Trang):**
  - Meet naturally in the world → build regard via banter, iced coffee/trà sữa dates, double-riding scooters at sunset, small VeryCommercial gifts, or backing them up in side errands.
  - Each has 3 short personal side stories + repeatable date spots + comedic *Bully* jealousy cutscenes if you flirt with two in front of each other.
- **Neighborhood Side Stories (6–8 bite-sized comedy errands):**
  - *Chú Hùng’s Missing Buggy Keys* (unlocks friendly security perks)
  - *Nam’s Viral Meme Shoot* (jump a scooter over a lagoon ramp while Nam films)
  - *Old Village Street-Food Dash* (fetch hot bún chả before it cools while dodging traffic)
  - *BlueGem Underground Garage Demolition Derby* (pure vehicle-wrecking fun)

---

## 6. Foundation Reuse & Division of Labor

Per **Atum World `AGENTS.md`**, **Veil `GIVING_BACK.md`**, and the **T3 Code Playbook** — build thin, never duplicate what already works:

| System | Reuse From | What Needs New / Extraction Work | Owner |
|---|---|---|---|
| **MegaBay Park 1 World, Streets, Landmarks, Lighting, Weather, 27+ VeryFast Fleet** | **Hanoi (`origin/feat/ocean-park`)** + **Atum World (`addons/anka_world`)** | Pin latest Atum World `main`, carry over MBP1 data/tools/fleet, add interior/courtyard hangout anchors (B1.02 room, VeryGoodSchool quad/classroom, Bồ Nông café, Chú Tám alley shack). | **Opus / Astra** |
| **Vehicle Borrowing, Driving, Wrecking & Breakables** | **Atum World** (`vehicles/car.gd`, `drive.gd`, `wreck.gd`, `breaking/`, `streets/ruins.gd`, `streets/traffic.gd`) | Wire player enter/pull-out-driver/jacking flow, car-alarm/owner chase reaction, bat/brick damage hits into `blow.gd` → `wreck.gd`. | **Astra / Opus** |
| **Freeflow Combat (Boxing + Muay Thai + Wing Chun) & Crowd Turns** | **Veil** (`game/player/fight.gd`, `streak.gd`, `grab.gd`, `game/people/melee.gd`, `knockback.gd`, `ui/fight_light.gdshader`, `people/fight.gd`, `v25/repertoire.gd`) | Extract core freeflow & crowd scheduler cleanly to Atum World (per `GIVING_BACK.md`); **Opus models the Wing Chun move set** (chain punches, Pak/Tan Sao traps, chops, short elbows, one-inch punch) from real reference videos using Veil’s 10-fps motion-inspection bar; add non-lethal bat/stick/brick props. | **Opus** (Wing Chun animation, combat feel & VFX) + **Astra** (wiring/extraction/review) |
| **BQL Security Heat, Detention & Disguises** | **Veil** (`game/watch/`, `game/disguise.gd`) | Adapt to non-lethal BQL whistles, buggy chases, megaphone 3-star barricades, detention/fine reset, and Old Village blind-zone cooldown. | **Astra / Opus** |
| **Missions, Guidance, Cinema Cutscenes, Artifacts, Romance & Economy** | **Atum World** (`journey/trip.gd`, `journey/line.gd`, `interface/`) + **Veil** (`story.gd`, `missions.gd`, `guide.gd`, `cinema.gd`, `regard.gd`, visual artifact reader) | Extract general `story`/`missions`/`cinema`/`regard`/artifact systems upstream to Atum World; wire bilingual EN/VI lookup table (`loc/`), Phong customization UI, classes, and part-time jobs. | **Opus** (UI/UX, customization, HUD, camera direction) + **Astra** (systems wiring & checkpoint review-and-fix) |
| **All Writing, Bilingual EN/VI Scripts, Cutscenes, Dialogues & Artifacts** | New — authored natively in EN & VI | Full story bible, all 16 main mission scripts, side stories, class/job/date dialogues, street barks, BQL megaphone lines, 9 visual artifacts, and director briefs for every cutscene. | **Gemini Neon** |
