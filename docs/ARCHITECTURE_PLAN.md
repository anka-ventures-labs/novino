# Novino · Architecture & Extraction Plan

> **Working title:** *Last Bell at Ocean Park* · Godot 4.7.2 · Atum World + Hanoi (Ocean Park 1) + systems extracted from Veil
> **Author:** Claude Fable 5.2 (design sub-agent), 2026-12-31 (ICT) · **Status:** plan only, nothing built · **Next:** one-pass Codex Astra review-and-fix, then lanes start
> **Reads with:** [STORY.md](STORY.md), [MISSIONS_AND_MECHANICS.md](MISSIONS_AND_MECHANICS.md), [BACKLOG.md](BACKLOG.md) (`OR-02`), [SESSION_LOG.md](SESSION_LOG.md)

## How to cite and trust this document

Every claim about an upstream repository was read from disk on 2026-12-31 and is cited as `repo:path:line`.

| Prefix | Means | Pinned at |
| --- | --- | --- |
| `atum:` | `/Users/nmmacmini/anka-world`, branch `main` | `5ab18f9d` |
| `atum@op:` | same repo, `origin/feat/ocean-park` | `b4833ce8` (Hanoi's pin) |
| `atum@vre:` | same repo, `origin/feat/veil-reusable-engines` | `977a03b8` (= `main` + 1 commit) |
| `veil:` | `/Users/nmmacmini/veil`, `main` | `050fb06` |
| `hanoi:` | `/Users/nmmacmini/wanderlust`, `origin/feat/ocean-park`, folder `hanoi/` | `6834201b` |

Three labels are used on purpose: **VERIFIED** (read in the code), **ESTIMATE** (my number, to be replaced by a measurement), **ASSUMPTION** (plausible, not proven — has a named spike). Nothing here was run in Godot; no test, build or frame backs any of it yet.

---

## 0. Executive summary

1. **One engine per concern, and most of them already exist.** Clock + day + wallet = `journey/trip.gd`. Missions, steps, lessons, facts = `journey/line.gd` (it is the generalised descendant of Veil's `story.gd` + `missions.gd`, so those two are **not** ported). Heat stars = `stealth/pursuit.gd` and romance standing = `regard/regard.gd`, both **already extracted from Veil** on an unmerged Atum branch. Cars, wrecks, breakables, hit reactions, thrown things and blows are native Atum.
2. **The real extraction work is four things:** freeflow combat (`fighting/`), watched scenes (`staging/`), "take any vehicle" in `streets/ride.gd`, and a rider on two wheels for the player. Everything else is thin Novino glue and data.
3. **The biggest schedule risk is not combat — it is the engine pin.** Hanoi's Atum pin `b4833ce` lives on an unmerged Atum branch that has diverged from `main` by 294 vs 428 commits; a trial merge conflicts in **65 files**. Novino needs both sides (the VinFast fleet and town modules from one, `journey/`, `people/player.gd` and newer wrecks from the other). Section 2 gives a three-step path that keeps every lane unblocked while that merge is done once, properly.
4. **Disk: the constrained machine is this Mac mini, and it is getting worse by the minute.** `/` had 8.6 GiB free at the start of this session, 6.0 GiB forty minutes later and **4.7 GiB at 12:51 ICT**. Novino must put zero heavy bytes on the internal SSD. There is already a working pattern on this machine (APFS sparsebundles on the 1.6 TiB-free `My Book`), and the plan uses it: one shared *play tree* on an external APFS volume, light agent worktrees, `store.py` packs for generated data.
5. **Wing Chun is authored as numbers, not mocap.** Veil's moves are hand-set pose keyframes solved by two-bone IK and baked to clips (`veil:people/fight.gd:31`, `:403`, `:484`). That is exactly the format Claude Opus can author from measured video frames, and Veil already contains the seed of chain punching (`centre_left`/`centre_right`, `veil:people/v25/repertoire.gd:56`, `:241-246`).
6. **A rights line that must not be crossed:** `veil:people/v25/` carries private-use-only character and motion-study data (`veil:people/v25/NOTICE.txt`: "For the project owner's private playtest only. Keep this copy out of the public repository and public releases"). Novino takes Veil's *code and tables*, and ships on Atum's redistributable Rocketbox cast. See 1.5.

### Findings that correct the project's current docs

| # | Earlier assumption | What is true (VERIFIED) | Consequence |
| --- | --- | --- | --- |
| F1 | "MacBook Air `/` has 8.5 GiB free" (`SESSION_LOG.md`) | The host is **`Mac14,3` "NM's Mac mini", 8 GiB RAM**; `/` is 228 GiB with 4.7 GiB free and falling; `/System/Volumes/Data` is 98 % used | "Offload to the Mac mini" is not a relief. Offload to its **external** volumes. If a MacBook Air is also used, it gets streaming only (2.5) |
| F2 | "Pin latest Atum World `main`, carry over OCP1" (`MISSIONS_AND_MECHANICS.md` §6) | `b4833ce` is **not** an ancestor of `main`; merge-base `4bda8bc1` (26 Dec); 65 conflicting files | A dedicated integration branch in Atum World is on M0's critical path (2.2) |
| F3 | Veil has given nothing back (`veil:docs/GIVING_BACK.md:6`) | `atum@vre:` already holds `regard/regard.gd`, `stealth/pursuit.gd`, `spatial/grid.gd`, `spatial/sight.gd`, `journey/rest.gd` with tests; `journey/line.gd` is on `main` | Do not extract regard/heat/missions again. Land that branch |
| F4 | Reuse Veil's `v25/repertoire.gd` wholesale | `v25/` mixes Veil-authored code with private-fit assets and study-derived data | Split by file (1.5). Baked-pose path first |
| F5 | Novino is pushed somewhere | This repository has **no git remote** (`git remote -v` is empty) | All Novino work is local-only until `origin` exists. First M0 task |
| F6 | Hanoi is a studio repo | `wanderlust` origin is `github.com/minhnkn22/wanderlust` (personal owner) | Novino vendors a *pinned import* of `hanoi/` (31 MB) instead of fetching at build time (2.3) |
| F7 | 47 of Veil's combat forms are reusable clips | Only **60** forms are baked clips; 47 more (incl. `cut`, `thrust`, `short_elbow`, `stamp`, `centre_*`) exist only in the private-fit procedural layer | Bat/stick forms and several Muay Thai variants must be re-authored as baked poses (3.3) |

---

## 1. Adopt & Reuse Inventory

Rule applied throughout (`atum:AGENTS.md` §1): *"Never copy a system into a place to change it. Give it a setting, or change it here."* and *"A place is data, assets and rules of its own. Its names, coordinates, traffic side, language, currency, plants, cars and story never appear in a shared module."*

### 1.1 Already native in Atum World `main` — adopt as is

| Novino capability | Atum module & entry points | Notes for wiring |
| --- | --- | --- |
| Game clock, day counter, wallet | `atum:addons/anka_world/journey/trip.gd` — `hour`/`day`/`cash` `:172-174`, `step()` `:286`, `_advance_hour()` rolls the day `:259-265`, `format_money()` `:761`, `snapshot()`/`restore()` `:776`/`:791`; rules `currency` `:7-12`, `clock` `:13-21`, `wallet` `:22-26` | VND = `{"symbol":"₫","minor_unit":1,"decimals":0,"suffix":true}`. Set `road_pay_every_m: 0`, `needs: []` (`:194`), no `power`. **Gap G-J1:** no thousands grouping (`500.000 ₫`) — add `currency.group` upstream; format in glue until then |
| Missions, steps, facts, contextual lessons | `atum:.../journey/line.gd` — grammar `:1-11`, `ask`/`perform` `:25-28`, `configure()` keeps unknown keys `:52-70`, built-in words `done/step/doing/lesson/fact` `:265-289`, results `once/if/fact/unfact/complete/learn/note/…perform` `:292-334`, all playable stops evaluated in any order `:405-444`, `leave_open`/`revisit` `:172`/`:183`, `format_actions()` `:553`, save `:576`/`:588` | "No failure states… steps complete in any order of arrival" (`atum:.../journey/README.md:41`) matches Novino's *never failed for good* tone. See 5.2 |
| A car to walk up to, enter, drive, leave, save | `atum:.../streets/ride.gd` — `setup()` `:83`, `near()` `:196`, `enter()` `:200`, `leave()` `:207`, `go()` `:256`, `step()` `:301`, `state()`/`restore()` `:423`/`:428`; `vehicles/car.gd` `open()` `:79`, `repaint()` `:359`; `vehicles/drive.gd` `step()` `:52` | Binds **one** `own` car at setup (`:92-103`). Taking another vehicle is gap **G-V1** (4.1) |
| Traffic that gives way, by width class | `atum:.../streets/traffic.gd` — `add()` `:272`, `add_loose()` `:287`, `remove()` `:298`, `fill()` `:314`, `step()` `:618`, `shove()` `:947`, `shunt()` `:980`; `as: car/motorcycle/bus, by width` (`atum:.../streets/README.md`, "Traffic") | The width rule is what keeps BQL buggies out of the 2 m village lanes for free (4.4) |
| Dents, broken glass, flats, limp-home | `atum:.../vehicles/wreck.gd` — `hit(blow, place)` `:166`, `press()` `:210`, `crack()` `:663`, `limits()` `:738`, `dark()` `:758`, `heal()` `:114`, `state()` `:138`; `streets/wrecks.gd` — `join(ride)` `:98`, `feel(hulls)` `:117`, `hit(id, folder, blow)` `:145`, `sync(ride)` `:312`, save `:477`/`:493` | `wrecks.join(ride)` once, `wrecks.sync(ride)` after each `ride.step()` (`atum:.../streets/README.md:137`); `wrecks.living = true` before joining (`:159`) |
| One vocabulary for every hit | `atum:addons/anka_world/blow.gd` — `of()` `:36`, `feel()` `:50`, `land()` `:61`; kinds include `"blunt"` and `"car"` `:9` | A fist, a bat, a brick and a bumper all become one `Blow`. This is the seam that makes "bat on a VF 7" work with no new code path |
| Cars and town as hit-able bodies | `atum:.../streets/hulls.gd` `signal struck(id, blow, surface)` `:14`; `streets/bumps.gd` `run()` `:35`, `drive(ride, dt)` `:207`; `streets/solid.gd` | On-foot bat → `Blow.land` → hull → `wrecks.hit` (4.3) |
| Panes, crates, walls that break | `atum:.../breaking/` — `breakable.gd`, `pane.gd`; usage `README.md:18-26`; hears blows by itself `:34`; needs Jolt `:85` | Junk crates behind Sao Biển (Chi's date), cardboard VIP standees (M7), shop glass. "Hurt anybody. The game listens for that" (`:120`) |
| People who are hit: rock, step, fall, get up | `atum:.../reacting/body.gd` — `drama` `:36`, `struck(blow)` `:132`, `hit()` `:173`, `fall()` `:197`, `rise()` `:234`, signals `:21-24`; `bears.gd` replaceable (`README.md:9`) | **Tone guard (slice 1):** default rule "a blow on the head kills from 60 J on" (`README.md:27`). Novino supplies its own `bears` that never calls `die` (3.6). Zero blood is native: reacting "cannot show blood" (`README.md:96`) |
| Thrown brick / stone / cone / bottle | `atum:.../weapons/thrown.gd` (signals `:6-10`; `throw()` and `path()` per `README.md:228`, `:234`) | A sheet without `fuse` never goes off; `bounced` gives the sound; `path()` draws the aim arc |
| Street cones, fences, bins that break loose | `atum:.../roadside/furniture.gd` | 3★ cone lines and barricades are data on this, not a new system |
| Third-person player figure, boarding a car | `atum:.../people/player.gd` — `open()` `:53`, `step()` `:170`, `beside()` `:221`, `_board()` `:257`; `assets/people/players/pm` (`atum:assets/people/players/README.md:3`) | Rig names are `Bip01_*` (`:116`, `:125`). `pm` is an adult in blazer and chinos: a **stand-in** for an 18-year-old in uniform (debt D-1) |
| Keys, hints, marks, saves, titles, cards, clean frames | `atum:.../interface/` — `keys.gd`, `legend.gd`, `marks.gd`, `keep.gd`, `curtain.gd`, `gauges.gd`, `chart.gd`, `titles.gd`, `card.gd`, `shutter.gd` (`README.md:7-16`, `:55-61`; `shutter.gd:1-3`) | `keys.gd` enforces Veil's rule in code: "Two things on one key at one time are an error". `card.gd` = mission reward card; `titles.gd` = act cards; `shutter.gd` = graduation photo |
| Sun, sky, rain, sound, camera boom | `lighting/`, `weather/`, `audio/`, `camera/boom.gd`, `camera/shoulder.gd` | Already used by Hanoi (`hanoi:game/main.gd:16-28`) |
| Pin, verify and extend the engine | `atum:tools/play/engine.py:1-13` (`update`, `candidate`, `landed`, `add`, `drop`; `fill` on `atum@op:`), `atum:tools/play/store.py:1-16`, `check.py`, `verify_views.py`, `package_mac.py`, `stream/serve.mjs` (`atum:PLAYBOOK.md:20-28`) | Section 2 |

### 1.2 In Atum World but on unmerged branches — land, don't rewrite

| Capability | Where | State | Action |
| --- | --- | --- | --- |
| VinFast fleet: 26 car folders, 7 bike folders (VF 3/5/6/7/8/9, e34, Herio, Limo, Minio, EC Van, VinBus, taxis; Evo200, Evo Grand, Klara S, Theon S, Vento S, Honda Wave/Vision) | `atum@op:assets/cars`, `atum@op:assets/bikes`; pinned by `hanoi:atum.lock.json` (trees) | Only on `feat/ocean-park`. `main` has 6 non-VinFast cars | Integration branch (2.2) |
| Riders on two wheels in traffic, lean, side stand | `atum@op:.../streets/fleet.gd:18-20`, `:77`, `:531-565`, `:734`; `atum@op:.../vehicles/car.gd:49`, `:571` | Traffic only. `ride.gd`/`driver.gd` have no rider path (grep empty) | Gap **G-V2** (4.2) |
| Town finish, paving, lagoon | `atum@op:addons/anka_world/{finish,paving,lagoon}/` | Only on `feat/ocean-park` | Integration branch |
| Heat stars that go out one by one, faster in cover; outfit memory | `atum@vre:.../stealth/pursuit.gd` — `level()` `:16`, `alert()` `:20`, `wanted()` `:32`, `tick(dt, seen, outfit, cover)` `:36`, `evaluate()` `:61`, `capture()` `:81` | `main` + 1 commit, tests in `tests/anka_gameplay.gd`. No PR open for this head | Land it. **Gap G-H1:** no `state()`/`restore()` ("There is no… persistence") |
| Romance standing, chapters, paced actions, gifts | `atum@vre:.../regard/regard.gd` — `move()` `:12`, `chapter()` `:16`, `bond()` with per-chapter caps `:20-23`, `visit()` `:33`, `act()` `:44-62` | Same branch | Land it. State lives in the caller's dictionary → saves for free |
| Neighbour queries without physics | `atum@vre:.../spatial/grid.gd`, `sight.gd` | Same branch | Use for witnesses (who saw the punch) and jealousy radius |

### 1.3 Extract from Veil into Atum World

Each row lands in Atum first with a synthetic test in **two unlike contexts** (`atum:AGENTS.md` §3, `atum:PLAYBOOK.md:386-388`), passes `python3 tests/circles.py` (`atum:tests/circles.py:1-9`), gets a README row in the right layer of `atum:addons/anka_world/README.md`, and only then is pinned by Novino. Layer rule: a module may need its own layer and earlier ones, never a later one.

| New Atum module (layer) | From Veil | What must change on the way | Two synthetic contexts for `tests/anka_*.gd` |
| --- | --- | --- | --- |
| **`fighting/`** (Things: needs `reacting`, `people`, `camera`, `audio`; must not need `streets`) — `motions.gd`, `book.gd` + `forms.json`, `freeflow.gd`, `turns.gd`, `knockback.gd`, `streak.gd`, `shock.gdshader(+inc)`, `eye.gd` | `veil:people/fight.gd` (555 lines), `veil:people/v25/repertoire.gd` (tables + `choose()` `:219`), `veil:game/player/fight.gd` (2,115), `veil:game/people/melee.gd` `_my_turn()` `:229` + `encircle.gd`, `veil:game/people/knockback.gd`, `veil:game/player/streak.gd`, `veil:ui/fight_light.gdshader` + `.gdshaderinc` (13 + 52), `veil:game/player/view.gd` `contact()` `:79` | Section 3.2. Host facade instead of `game.*`; bone-name map; tables as data; blades and blood removed; hits spoken as `Blow` | (a) one player vs four on flat invented ground, Rocketbox walkers; (b) **no player at all**: two NPCs sparring on a 6° slope with a different bone-name map and a mirrored (southpaw) book, driven by a scripted clock |
| **`staging/`** (Things) — `cinema.gd`, `light.gd` | `veil:game/cinema.gd` (614; schema `:7-25`, `play()` `:137`, `_cast_one()` `:183`, `_speak()` `:431`, `skip()` `:545`), `veil:people/v25/light.gd` (74 lines, code only) | Cast from a caller's factory; frame from a caller's `frame(place_id) -> Transform3D`; spoken text through a caller's resolver; sets (`veil:game/sets/`) stay in Veil | (a) a two-person handover on a pier with a dolly; (b) a five-person line-up indoors at night with an insert shot and a skip mid-line |
| **`streets/ride.gd` `take()`** (Systems, change in place) | new, informed by `veil:game/riding/` (mount/dismount, theft asks the watch) | 4.1 | (a) car → car, right-hand invented quarter; (b) car → bus → scooter, left-hand quarter, with a dented donor |
| **Rider for the player** in `streets/ride.gd` + `people/player.gd` | `atum@op:` fleet riders; `veil:people/ride.gd` for the seat-from-the-thing rule (`veil:docs/GIVING_BACK.md:41`) | 4.2 | (a) scooter on a bend at 40 km/h; (b) a cargo trike sheet with a different `rider` seat and no lean |
| **Mission walker test** (tools/tests, not a module) | `veil:tests/game_ways.gd:1-3` — "the most useful of all" (`veil:docs/GIVING_BACK.md:18`) | "Hands over to the game how a step is done" | `tests/anka_line.gd` already has two domains; extend with a walker that does every step a day late |

**Deliberately not extracted now** (each with its trigger):

| Veil system | Why it stays | Second use that would move it |
| --- | --- | --- |
| `veil:game/watch/watch.gd` (1,513) + `guard.gd` (1,030) | Wards, drums, crossbows, killing. Novino needs only stars + three pursuit behaviours; `stealth/pursuit.gd` already carries the general part | A second game with patrol posts and lines of sight → extract `senses.gd`/`hunt.gd` |
| `veil:game/story.gd`, `veil:game/missions.gd` | Superseded by `journey/line.gd` (5.2) | — |
| `veil:ui/artifact.gd` (960) + `ink.gd` | Its kinds are period paper (edict, ledger, rice paper, seals). Novino's are a probation slip, a CCTV printout, a group-chat screenshot. Reuse the **contract** (`veil:ui/artifact.gd:6-27`), draw anew in the place | Novino's reader used by another modern-day game → `interface/paper.gd` |
| `veil:game/disguise.gd` | One mission (M10) needs "wears vest"; `pursuit.evaluate()` already scores signs and outfits | — |
| `veil:people/v25/*` procedural solver | Rights (1.5) | Owner's written yes + a rig map onto a public cast |

### 1.4 Thin Novino place glue (stays here, by rule)

Names, coordinates, currency, language and story: `game/main.gd`; `game/place/{story,loc,heat,bql,owners,jobs,classes,dates,arenas,wardrobe,guide}.gd`; `game/ui/{hud,artifact,phone}.gd`; `game/data/novino/*.json` (anchors, zones, posts, spawn sets); `game/story/**` (Neon). Target: each glue script ≤ 300 lines, no system logic. Hanoi shows the shape: `main.gd` is 394 lines, `game/place/` is "one short script for each kind of thing" (`hanoi:README.md`, table).

### 1.5 The `people/v25` rights boundary (hard rule)

| Take (Veil-authored code and tuning tables) | Do **not** take into Novino or Atum |
| --- | --- |
| `repertoire.gd` tables `BEATS`/`BASE`/`REACTION`/`EFFECT`/`TRAPS` and `choose()`; `people/fight.gd` entire; `light.gd` | `*_body.res`, `*_face.res`, `lead_*`, `people/v32/*.res`; `atlas.gd` `BIND` (rest skeleton "derived from the Atum study"); `tailor.gd`, `headwear.gd`, `anatomy.gd`, `response.gd` |
| | `rhythm.gd` `KEYS` (residuals from CMU take 14_03) until the owner confirms the attribution route; anything under the study's CC BY-NC-SA / private-recording terms |

Source: `veil:people/v25/NOTICE.txt`, `veil:people/v25/CREDITS.txt`. `atum:AGENTS.md` §6: "When terms are unclear, use it as reference only or not at all." The procedural solver (`motion.gd`, `hands.gd`, `partner.gd`, `contact.gd`, `kicking.gd`, `steps.gd`, …) is code and *may* be portable, but it is fitted to that skeleton; treat it as a Milestone 2+ upgrade behind an explicit owner decision, never as a dependency.

---

## 2. Hanoi OCP1 → Novino bootstrap & lean-disk strategy

### 2.1 Measured facts (2026-12-31)

| Fact | Value | How measured |
| --- | --- | --- |
| Host | `Mac14,3`, "NM's Mac mini", 8 GiB RAM | `sysctl hw.model`, `scutil --get ComputerName` |
| Internal `/` | 228 GiB; free **8.6 → 6.0 → 4.7 GiB** between ~11:50 and 12:51 ICT | `df -h /` three times. Something else on the machine is writing; this session wrote < 1 MB |
| External | `/Volumes/My Book` exFAT, 7.3 TiB, **1.6 TiB free** | `df`, `mount` |
| Existing offload pattern | APFS sparsebundles stored on My Book, mounted as `/Volumes/AtumReleaseBuild` (30 GiB) and `/Volumes/WanderlustScratch` (32 GiB) from `My Book/mac-mini-rolling-offload/…` | `hdiutil info` |
| Hanoi tracked source | 914 files, **30.9 MB** (`game` 19.4, `sources` 7.2, `atum` 3.6) | `git ls-tree -r -l` |
| Atum trees Hanoi pins | **≈ 266 MB** (cars 158, bikes 28, plants 28, finish 24, people 16) | same, at `b4833ce` |
| Generated, not in Git | `game/data/{town,finish,pictures,plates,ground}`, fleet folders, `build/` (`hanoi:.gitignore`) | **Unmeasured.** First build ≈ 10 min + ≈ 10 min packing pictures (`hanoi:README.md`). For scale: Veil's `.godot` alone is 940 MB |
| Local repos | `anka-world` 919 MB, `veil` 2.3 GB, `wanderlust` 7.6 GB (`.git` 3.2 GB) | `du -sh` |

**Budget (ESTIMATE until the M0 gate measures it):** Novino tracked ≤ 150 MB; per play tree: fleet 0.3 GiB + generated town 1–4 GiB + `.godot` 1–2 GiB + `build/` (Atum clone, venv, node_modules) 1–2 GiB ≈ **4–8 GiB**. Three lanes each building their own copy on the internal SSD is impossible today and unwise ever.

### 2.2 Reconciling the pin: `b4833ce` ↔ `main@5ab18f9d`

VERIFIED: merge-base `4bda8bc1` (26 Dec). `feat/ocean-park` is 294 commits ahead of it; `main` 428. An in-memory `git merge-tree` of the two reports **65 conflicts** (63 content, 2 add/add). Hot spots: `streets/` (`dash, driver, fleet, footing, lot_cars, network, ride, town, traffic`), `vehicles/` (`car, chassis, distant, lights, wreck`), `planting/` (7), `dressing/` (4), `fronts/`, `people/` (`seated, visitors`), six `far.glb.bin`, ~9 tests, `starter/place/game/main.gd`.

What each side has that Novino cannot do without:

| Only on `feat/ocean-park` | Only on `main` |
| --- | --- |
| The whole VinFast fleet and bikes; `finish/`, `paving/`, `lagoon/`; fleet riders; `engine.py fill` | `journey/` (`line.gd`, `trip.gd`); `people/player.gd` + `assets/people/players`; `interface/shutter.gd`; 49 files of newer `vehicles/` (wreck work), 43 of `streets/`; `reacting` and `weapons` updates |

**Decision — three steps, so nobody waits:**

| Step | Pin | Who | Unblocks |
| --- | --- | --- | --- |
| **P0 · Boot as Hanoi** | `python3 engine.py candidate ENGINE b4833ce feat/ocean-park` — the exact pin Hanoi proved (`hanoi:STATE.md`: "all 27 installed models completed the 60-step turn") | Astra | Town, fleet, VF 7 drive, disk plan, first frames. Zero engine work |
| **P1 · Combat in the engine's own yard** | Atum branch `feat/fighting` from `main` (+ `feat/veil-reusable-engines`) | Opus + Astra | All of combat, on synthetic ground, with no town. The two-context rule demands this anyway |
| **P2 · Integration** | Atum branch `integrate/ocean-park` = `feat/ocean-park` with `main` merged **into it**, then `feat/veil-reusable-engines` (clean: it is `main` + 1) and `feat/fighting`; Novino re-pins with `engine.py candidate` | Astra, one PR in Atum World | Combat + journey + player figure inside OCP1 |

Rules for P2: resolve by module owner's intent, not by side; regenerate the six `far.glb.bin` with `tools/vehicles/far.py` instead of picking a binary; run `GODOT=… tests/run.sh` with no `SKIP` for touched parts (`atum:AGENTS.md`, "Working here"); then apply Veil's lesson literally — *"After a merge compare what each side changed with what the merge has of it"* (`veil:docs/GIVING_BACK.md:46`); then re-run Hanoi's own checks against the candidate (`hanoi:tests/checks.json`, `hanoi:tests/ocean_park.md`) because Hanoi is the second consumer of that merge. The long-term goal is that this lineage reaches `main` (Atum PR #26 "Hanoi's share…" is the open draft in that direction) and Novino switches from `candidate` to `update`; `engine.py landed ENGINE` tells when.

Tradeoff recorded: pinning `b4833ce` forever and back-porting `journey/` by hand was rejected (it is copying a system into a place); pinning `main` and re-importing the fleet as loose assets was rejected (the fleet needs `feat/ocean-park`'s `fleet.gd`/`car.gd`).

### 2.3 Consuming Hanoi's Ocean Park 1 without cloning Wanderlust

Novino is a second *game* on the same *place data*. Decision: a **pinned import**, shaped like the engine pin.

- `ocp1.lock.json` at the Novino root: `{repository, ref: "feat/ocean-park", commit: "6834201b…", prefix: "hanoi/", files: {path: sha256}}`.
- `tools/ocp1.py check | update WANDERLUST SHA`: reads files **from the commit** (`git -C WANDERLUST archive SHA hanoi/{sources,tools,game/data,game/place,game/assets,tests,research,try.json,CREDITS.md}`), never from a working tree; refuses if a pinned file was edited here. Same contract as `engine.py` ("Files come from the commit, never from its working tree", `atum:tools/play/engine.py:11-12`).
- Imported paths are **read-only in Novino**. A fix to the map goes into Hanoi, then the pin moves. Novino's own additions live beside them: `game/data/novino/*.json`, `game/place/*.gd` with new names.
- Cost: 31 MB in Git, once. No 7.6 GB clone on any machine; on this Mac mini the existing clone is the source. Elsewhere: `git clone --filter=blob:none --sparse` + `sparse-checkout set hanoi`.
- `main.gd` is **not** imported verbatim: Novino starts from `atum:starter/place/game/main.gd` and takes Hanoi's town/light/traffic setup blocks, because Hanoi walks with `walking/walker.gd` (`hanoi:game/main.gd:20`) and Novino needs the third-person `people/player.gd`.
- Give-back note: `tools/ocp1.py` is general ("pin a place's data in another game"). It moves to `atum:tools/play/place.py` on its second use.

Landmarks available on day one (VERIFIED, `hanoi:game/data/landmarks.json`, 33 rows): `sapphire S1.02`, the TechnoPark fins, canopies, letters, band and **`techno star lake`** (the LED star of M12), mall fins/band/posters/screen/parasol, `vinuni gate/colonnade/fountain/vault/spire`, charging signs, **`vinschool court`** (M4's arena). Bus stop `Bến trả OCP 2-3 (Cạnh VinUni)` exists (`hanoi:game/data/stops.json`) — the epilogue's teaser is already on the map. The Old Village is inside the map box: Đa Tốn lanes are in `hanoi:sources/ocean-park/map.osm:50694`, and alleys of "2.2 m between buildings, mostly alleys in the villages" are recorded (`hanoi:STATE.md:241`).

Not there yet (new place work, all photo-first per `atum:AGENTS.md` §2): interiors (S1.02 flat, Vinschool classroom and detention room, BQL office, Hải Âu café, Chú Tám's shack) via `atum:tools/interior`; the lagoon round pier and palm huts as playable ground; Brighton fence line; the Sao Biển print kiosk.

### 2.4 Lean-disk layout (the rule: **no heavy byte on the internal SSD**)

```text
/Volumes/My Book/mac-mini-rolling-offload/novino/
    novino.sparsebundle            APFS, sparse, 64 GiB cap  → mounts at /Volumes/NovinoBuild
    store/                         store.py packs (plain .tar.xz on exFAT is fine)

/Volumes/NovinoBuild/
    engine/                        clone of atum-world, the ENGINE argument (≈ 0.8 GiB)
    play/                          THE play tree: a git worktree of Novino with real directories
        game/assets/{cars,bikes,…}     engine.py fill        (ignored)
        game/data/{town,finish,…}      tools/all.sh          (ignored)
        game/.godot/                   import cache          (ignored)
        build/                         venv, node_modules, app
    out/                           packaged apps, captures, 10-fps sheets

~/.t3/worktrees/novino/<lane>/     LIGHT worktrees: tracked files only (≤ 150 MB each)
```

1. **One play tree, many light worktrees.** Agent worktrees never run `engine.py fill`, `tools/all.sh` or a full Godot import. They edit, lint, and run *town-free* checks (JSON validators, `line`/`loc`/`heat` logic on fixtures with the 2.7 MB addon only). To see a lane's branch in the town: in `play/`, `git fetch` the local repo and `git switch --detach <branch>`. Ignored heavy folders stay put, so nothing is rebuilt or duplicated; Godot re-imports only what changed.
2. **One Godot at a time**, through a locking wrapper `tools/godot.sh` (Veil's rule: "Run Godot only through `tools/godot.sh`. It holds a lock, so runs queue", `veil:docs/ARCHITECTURE.md:29`). On 8 GiB of shared memory two Godots with a 2 GB town do not fit, and "one machine draws one picture at a time" (`veil:tools/workshop/README.md`).
3. **Generated data is built once and packed.** After the first good build: `python3 atum/tools/play/store.py put store.json ocp1-town game/data/town game/data/finish game/data/ground game/data/plates` and `… ocp1-pictures game/data/pictures`, with `ATUM_STORE=/Volumes/My Book/mac-mini-rolling-offload/novino/store`. Only `store.json` (names, sizes, SHA-256) is in Git. Any other machine or a fresh play tree runs `store.py get` instead of a twenty-minute build. Packs are immutable and content-named, so an old pin still finds its own (`atum:tools/play/store.py:9-14`). Note `store.py get` "goes through no links": destinations must be real directories — which is why the play tree uses none.
4. **Pin-keyed safety.** `store.json` entries are named with the two pins (`ocp1-town@<atum7>-<ocp7>`), so a play tree on another pin can never read stale town data silently.
5. **Preflight guard — part of the first slice, not hardening.** `tools/disk.sh` runs first in `tools/all.sh`, `tools/try.sh`, `tools/godot.sh` and packaging; it refuses when (a) the target path is not under `/Volumes/NovinoBuild`, or (b) `/` has < 3 GiB free, or (c) the volume has < 8 GiB free. A full system volume at 98 % can lose unsaved work in every open session on the machine; that is the "irreversible data loss" class that is never deferred.
6. **MacBook Air (or any thin client): zero GB.** Play by stream: `sh tools/try.sh browser` on the Mac mini, open the address over Tailscale (`hanoi:README.md`, "In a browser…"; `atum:PLAYBOOK.md:28`). Never on the open internet — that path has no password.
7. **Do not symlink heavy folders into light worktrees** in M0. ASSUMPTION to spike later: Godot and `engine.py` behave through a symlinked `game/.godot` / `game/assets`. Until someone has seen it work, the single play tree is the design.
8. **Quality tier:** start on Hanoi's `--middle` ("meant for an M2", `hanoi:README.md`), measure with `sh tools/try.sh numbers` before adding crowds of fighters.

Commands to set up (documented for Astra; **not run** by this plan):

```sh
hdiutil create -type SPARSEBUNDLE -fs APFS -size 64g -volname NovinoBuild \
  "/Volumes/My Book/mac-mini-rolling-offload/novino/novino.sparsebundle"
hdiutil attach "/Volumes/My Book/mac-mini-rolling-offload/novino/novino.sparsebundle" -nobrowse
git clone https://github.com/anka-ventures-labs/atum-world /Volumes/NovinoBuild/engine
git worktree add /Volumes/NovinoBuild/play <branch>      # from the Novino repo
cd /Volumes/NovinoBuild/play && python3 engine.py fill ../engine && sh tools/try.sh numbers
```

### 2.5 Novino repository layout (target)

```text
engine.py  atum.lock.json  ocp1.lock.json  store.json  try.json
atum/                      pinned tools + rules (engine.py)
game/                      the Godot project
  addons/anka_world/       pinned, never edited
  main.gd  main.tscn  project.godot
  place/                   Hanoi's imported scripts (read-only) + Novino glue
  ui/                      hud, artifact reader, phone, customisation
  data/                    Hanoi's imported data (read-only) + data/novino/
  story/                   Neon's files — section 5
sources/  research/        imported from Hanoi, plus Novino's own measurements
tools/                     ocp1.py, disk.sh, godot.sh, story_check.py, all.sh, try.sh
tests/                     checks.json, game_ways (mission walker), game_fight, game_heat …
docs/
```

Neon's files must live under `game/story/` because Godot reads only `res://`. If drafts were started at a repo-root `story/`, the assembling lane does one `git mv story game/story`.

---

## 3. Combat architecture — the feel-good highlight

### 3.1 What Veil's freeflow actually is (VERIFIED)

| Layer | File | What it holds |
| --- | --- | --- |
| Controller | `veil:game/player/fight.gd` | One key, one job (`:1-19`). Blow rows `[act, s to land, s to next, harm, reach]` (`FISTS` `:55`, `HEAVY` `:75`). Taught strings `TAUGHT` `:79-89` with `sends`/`stuns`/`round`/`aside`. Rig-measured origin spacing `SPACING` `:40-47`. Per-blow `FEEL` `[zone, weight, limb, follow-through m]` `:114-125`. Flow meter `FULL := 8` `:92`, on-beat window `BEAT := 0.24` `:100`. Entry points `_press()` `:597`, `_go()` `:628`, `_swing()` `:954`, `_approach()` `:1176`, `_land()` `:1341`, `_impulse()` `:1539`, `_react()` `:1564`, `counter()` `:1691`, `dodge()` `:1741`, `tick()` `:1926`, `takes()` `:2091` |
| Form book | `veil:people/v25/repertoire.gd` | `BEATS` = `[s to contact, recovery, root distance m]` per form `:21-61`; `BASE` maps a staged variant to its saved id `:62`; `choose()` picks the variant from history, keys, distance, incoming `:219-266` |
| Motion | `veil:people/fight.gd` | 60 baked clips. A pose = hip, turn, lean, twist, wrists `L`/`R`, elbow poles, ankles, fist curl (`:1-10`); `MOVES` `:31`; contact instant per clip `CONTACT` `:20-30`; paired receives `RECEIVES` `:19`; bake at 60 fps `_make()` `:403`; two-bone solve `_solve()` `:484` |
| Crowd | `veil:game/people/melee.gd` `_my_turn()` `:229`, `encircle.gd` `cost()` `:11` | One shared melee turn; next attacker steps into view while the first recovers (`veil:docs/COMBAT_FEEL.md:29`, `:50`) |
| Travel | `veil:game/people/knockback.gd` | A thrown or driven body moves along a lane, stopped by benches, walls, people (`:1-4`, `lane()` `:82`, `launch_over()` `:157`) |
| Feel | `veil:game/player/view.gd` `contact()` `:79`; `veil:game/main.gd` `hit_pulse()` `:2720`; `veil:ui/fight_light.gdshader`; `streak.gd` | Kick peaks at 34 ms, reverses at 24 % near 118 ms, settles by 216 ms; ripple ring 158 ms, 205 ms on a finish; ripple on ~6 of 10 contacts, never on a plain jab (`veil:docs/COMBAT_FEEL.md:9-20`) |
| Proof | `veil:tests/game_flow.gd` (1,251 lines), `game_brawls.gd`, `game_revision.gd`, `game_fight.gd`; `veil:tools/workshop/{bones.gd,bones.py,sheet.py,suites.sh}` | Real controller, rig and guard on the physics frame damage lands on (`game_flow.gd:1-3`) |

The controller is coupled to Veil through `game.*`: about 250 references to some 60 members (`game.player`, `game.around`, `game.cues.play`, `game.view.jolt`, `game.hit_pulse`, `game.ui.hud`, `game.yard.*`, `game.watch.noise`, `game.fx.blood`, `game.brawls.*`, …). That list *is* the extraction work.

### 3.2 `fighting/` in Atum World — exact extraction

| New file | From | Change |
| --- | --- | --- |
| `fighting/motions.gd` | `veil:people/fight.gd` | `teach(library, skeleton, hands, names)`: `names` maps logical bones → the rig's (`"Pelvis"→"Bip01_Pelvis"`, `"L Hand"→"Bip01_L_Hand"`). Today the track paths are literal (`"Skeleton3D:Pelvis"` `:407`). Veil-only cloth bones (`Sleeve`, `Cuff`, `Skirt`, `Hem`, `:517-519`, `:549-551`) become optional. `MOVES`/`CONTACT`/`RECEIVES` move to `forms/*.json` so a discipline is data |
| `fighting/book.gd` + `fighting/forms/{boxing,muay_thai,wing_chun,props}.json` | `repertoire.gd` | Tables as data; `choose()` rules become rows `{when: {clip, history, keys, distance, across, incoming, answer, finish}, use}` evaluated in order. Armed/steel tables (`ARMED`, `STEEL`, `OPENS`) are dropped |
| `fighting/freeflow.gd` | `game/player/fight.gd` | Constructor takes a **host** (below). Removes `Q` knife, `KNIFE`/`CUT`/`SWORD`/`SPEAR`, `KNIFE_FORMS`, `SMEAR_LEN` for steel, `game.fx.blood`, `game.killed`, bolts. Keeps strike, heavy, counter/guard, dodge, grab → aimed throw, finisher, on-beat, flow, target switching |
| `fighting/turns.gd` | `melee.gd` `_my_turn`, `_begin_blow`, `advance_blow`, `deflected`; `encircle.gd` | A scheduler over *any* fighters with `{position, busy, reload, staggered}`; no `walker.gd` base class, no watch |
| `fighting/knockback.gd` | `knockback.gd` | `who.game` → host; obstacle query through the host's `ray` |
| `fighting/streak.gd`, `shock.gdshader`, `shock.gdshaderinc` | `streak.gd`, `fight_light.*` | Unchanged but for paths; the game decides when the canvas layer is shown (`veil:ui/interface.gd:34`) |
| `fighting/eye.gd` | `view.gd` `contact()`, `jolt()`, fight staging; `main.gd` `hit_pulse()` | Returns offsets for the caller's camera; never owns the camera. Hit stop asks the host for `time_scale(rate, hold)` |

**The host contract** (replaces `game.*`; a plain object with these members — the whole surface the controller may touch):

```gdscript
# who
func me() -> Node3D                      # the fighter this controller drives
func figure(who) -> Object               # act(name) -> s, pose(name), look_at_point(p)   (veil:docs/ARCHITECTURE.md:55-63)
func around(at: Vector3, r: float) -> Array    # fighters near, cheap (spatial/grid.gd)
func hostile(who) -> bool ; func eligible(who) -> bool
# world
func ray(from, to, mask := 1) -> Dictionary ; func clear(at, r) -> bool ; func now() -> float
# consequences — the game says what a hit does
func landed(blow: Dictionary, form: String, on: Node3D) -> void    # Blow.of(..., "blunt", {"by": me})
func knocked(who, push: Vector3, finish: bool) -> void             # → reacting body.fall(push)
func noise(at: Vector3, loud: float) -> void                       # witnesses, heat
# feel
func cue(name: String, at := Vector3.INF) -> void                  # sound
func kick(at: Vector3, impulse: Vector3, force: float, finish: bool) -> void
func pulse(weight: float, last: bool) -> void                      # hit stop
func prompt(kind: String, who) -> void                             # gold ring / red warning
# knowledge
func knows(move_id: String) -> bool ; func setting(name: String) -> Variant
```

**Settling with `reacting`** (the open point in `veil:docs/GIVING_BACK.md:20`). Decision: *authored on the feet, physical off them.* A standing hit plays Veil's paired receive clip (`flinch`, `rock`, `fold`, `lifted`, `buckle`, `reel_*`, `brace`, `veil:people/fight.gd:18`) because a counter window needs a deterministic 60 fps partner. The moment somebody is thrown, launched, tripped, hit by a car or knocked out, the host calls `reacting` `body.fall(push)` (`atum:.../reacting/body.gd:197`) and gets the recorded get-ups for free. One blow vocabulary either way: every contact is a `Blow` (`atum:.../blow.gd:36`), so the same punch that staggers a jock cracks a shop pane.

**Rig.** Atum's public cast is Rocketbox with `Bip01_*` names (`atum:.../people/player.gd:116`); Veil's names are the same bones with the prefix stripped (`veil:tools/workshop/bones.gd:8`). `reacting` uses Godot's humanoid profile (`atum:.../reacting/body.gd:73`). One `names` table per rig bridges all three. `SPACING` is **re-measured, not copied**: `tools/fighting/measure.gd` poses each form at its `CONTACT` time on the target rig and writes fist/sole reach — Veil's numbers were "measured from the rig" (`veil:game/player/fight.gd:38-39`) and a different body has different arms.

### 3.3 The three disciplines

| Discipline | Forms, by source | Work |
| --- | --- | --- |
| **Boxing** (from the intro) | Baked and ready: `jab`, `cross`, `hook`, `rib`, `rising`, `smash`, `drive`, `parry`, `turn_left`, `turn_right`, `slip_left`, `slip_right`, `block`, `dodge` | Extraction only. Variants that exist solely in the private-fit layer (`backfist`, `overhand`, `short_hook`, `low_cross`, `shovel`) are re-authored as baked poses only if playtests miss them |
| **Muay Thai** (Chú Tám, session 1) | Baked: `kick`, `knee`, `clinch`, `catch_knee`, `elbow`, `shoulder`, `sweep_low`, `spin`, `flying`, `hip_throw`, `palm`, `wrist_palm`. Taught rows exist: `elbow` stuns 1.2 s, `sweep_low` rounds 2.0 m, `hip_throw` sends 6.5 m/s aside (`veil:game/player/fight.gd:80-86`) | Extraction + renaming for the move list (`F → R` plum clinch → knee already is `CLINCH` → `KNEE_STRIKE`, `:48-49`) |
| **Wing Chun** (sessions 2–3) | New — 3.4 | Opus |
| **Street props** | New baked forms: `bat_swing_l`, `bat_swing_r`, `bat_heavy` (overhead), `stick_thrust`, `stick_sweep`. Veil's armed forms (`cut`, `thrust`, `shaft`, `cleave`) are **not** baked clips (F7), so they cannot simply be re-skinned | Opus authors five forms in the same pose format; `kind: "blunt"`. Models: `bat` (`atum:tools/weapons/ROSTER.md:46`; listed "Silent" on rights `:74` — confirm or remake before shipping), staff made in-repo `:53` as the bamboo stick; a broom is a new photo-measured recipe |

Why not Atum's `weapons/blade.gd` for the bat: it swings a weapon relative to a first-person eye with two floating arms (`atum:.../weapons/README.md:246-251`, `hands.gd`), and its poses are estimates (`:295`). Novino is third-person; the whole body must swing. `blade.gd`'s `club` and `pole` timing sets (`swings.json`) are still the reference for swing duration by moment of inertia. Thrown props *are* native: `weapons/thrown.gd`.

### 3.4 Wing Chun move suite — production spec for Claude Opus

**Owner:** Claude Opus. **Lands in:** Atum World `fighting/forms/wing_chun.json` (a martial art is not place data) + receive clips; Novino only says when each is taught (`game/story/moves.json`). **Bar:** nothing is approved from a still. *"Look at a fight ten pictures a second. Single pictures hide what is wrong with it."* (`veil:docs/GIVING_BACK.md:39`)

#### Workflow (Veil's, made explicit — every step leaves an artefact)

| # | Step | Artefact | Rule |
| --- | --- | --- | --- |
| 1 | **Collect references.** ≥ 3 clips per technique from different practitioners: one side-on, one front, one slow or high-frame-rate | `research/wing_chun/sources.json`: URL, maker, date, licence, fps, what was read | Videos are **reference only**: measured, never downloaded into Git or a build (`atum:AGENTS.md` §2, §6) |
| 2 | **Measure, don't eyeball.** Per clip mark the frames of *load*, *release*, *full extension*, *retract*; per marked frame, wrist, elbow, shoulder, hip, knee, ankle in the image, scaled by that person's shoulder height | `research/wing_chun/<move>.measure.json` with frame numbers and normalised joint positions | "Use the source, do not look at it and then guess" (`atum:AGENTS.md` §2). Where practitioners disagree, record the spread and choose the median |
| 3 | **Write poses.** One row per key instant in Veil's pose space: metres of the male figure, +Y up, +Z facing, +X his left; `hip`, `turn`, `lean`, `twist`, `L`, `R`, `le`, `re`, `lf`, `rf`, `fist`, `nod`, `tilt`, `lt`, `rt` | `forms/wing_chun.json` → `moves.<id> = [seconds, loops, [t, {…}], …]` | Same shape as `veil:people/fight.gd:33-38`. Scale image-space measurements by the rig's shoulder height |
| 4 | **Contact instant.** The clip-second of full extension | `contact.<id>` | Shared by cue, damage and reaction — one number (`veil:people/fight.gd:14-15`) |
| 5 | **Spacing from the rig.** Run `tools/fighting/measure.gd` | `spacing.<id>` (origin-to-origin metres at extension, with room for knuckles and the other body) | Never typed by hand (`veil:game/player/fight.gd:38-39`) |
| 6 | **Beats.** Seconds to contact, recovery to next input, root distance | `beats.<id>` | Must equal the baked clip's contact time within one 60 fps frame; a test asserts it |
| 7 | **Feel.** `[zone, weight, limb, follow-through m]` | `feel.<id>` | Weight scale is Veil's: jab 0.75, cross 1.1, hook 1.7, palm 2.1, spin 2.3 (`:114-125`) |
| 8 | **Paired receive.** A defender clip authored *with* the attack, sharing its contact time | `moves.<receive id>`, `receives.<id>` | As `tipped`/`opened`/`drawn`/`bound_arm` are for throws and traps (`veil:people/fight.gd:19`) |
| 9 | **Side-view bone sheet** | `out/wing_chun/<id>.bones.png` via ported `bones.gd` + `bones.py` | "A motion can be judged from the side in seconds" (`veil:tools/workshop/bones.gd:2-3`). Catches bent wrists, floating heels, elbows flaring off the centreline |
| 10 | **10 fps contact sheet in the game camera** at 1.2 m, 2.2 m and 3.4 m, attacker + defender, via `sheet.py` | `out/wing_chun/<id>.sheet.png`, one per distance | The distances Veil filmed at (`veil:SESSION_LOG.md:233-234`). This is the approval artefact |
| 11 | **Automated checks** (ported `flow`, `brawls`, `revision` suites) | green run, no `SKIP` | Each new test is seen failing first (`atum:AGENTS.md` §5) |
| 12 | **Live judgement** in `--spar --duel` then `--spar --court`, shockwave toggled alone, camera shake 0 % and 60 % | a line in the session log: who judged, which build | "Camera comfort and ease of play still need live input" (`veil:docs/COMBAT_FEEL.md:62`) |

#### The five techniques

All timings below are **ESTIMATE** starting points placed relative to Veil's existing rows; step 2 replaces every one of them. Reach words: *pocket* < 0.85 m, *bridge* 0.85–1.05 m, *long* > 1.05 m (origin to origin).

| Technique | Form ids | Input (per `MISSIONS_AND_MECHANICS.md` §2) | Body mechanics to hit | Start numbers (ESTIMATE) | Feel & camera | Receive |
| --- | --- | --- | --- | --- | --- | --- |
| **Chain punches · Liên Hoàn Quyền** | `wc_chain_l`, `wc_chain_r` | After it is taught: from the **third** consecutive LMB on the same target inside *bridge* range, strikes become the chain; each further on-rhythm tap adds one, to five (`L R L R L`). Steering WASD breaks to a normal switch | Vertical fist, elbows down and in, hands replacing each other along the centreline (the returning hand travels *under* the outgoing one); shoulders square, no hip wind-up; a short advancing step every second punch so the pair drifts backward together | Seed from `centre_left` `[.139,.127,.994]` and `centre_right` `[.157,.135,1.012]` (`veil:people/v25/repertoire.gd:56`): contact 0.12–0.14 s, recovery 0.10–0.12 s → ≈ 4 punches/s as a first readable rate. Harm 12 each (a jab is 22, `fight.gd:55`), so five ≈ one hook + one cross | `feel` `["head", 0.6, "L Hand"/"R Hand", 0.04]`: small bump, **no ripple** on 1–4 (Veil: "No ripple on a standard jab", `COMBAT_FEEL.md:9`). Punch 5: weight 1.5, ripple, drives the target 1.2 m. The five share **one** hit-stop accent — never restart the hold (`veil:game/main.gd:2724`) | `chain_driven`: three short back-steps, guard collapsing, chin tucking; ends in `rock`. Root distance stays within 4 cm of `spacing` for the whole string (asserted) |
| **Pak Sao / Tan Sao trap & knife-hand chop** | `wc_pak_chop` (outside line), `wc_tan_chop` (inside line) | **C** tapped on the gold ring against a straight hand (`jab`, `cross`, `drive`, `centre_*`, `low_cross`). Which one plays is chosen by the side the punch comes from (`across` sign) — the same mechanism that already picks `thread_palm` vs `catch_elbow` (`repertoire.gd:220-231`) | *Pak*: lead palm slaps the forearm across and down; the same instant the rear hand chops (fak sao) edge-of-hand to the **collar / shoulder line**. *Tan*: palm-up forearm wedges the punch outward, chop comes through the opened inside line. Simultaneous defence and attack: the chop lands ≤ 2 frames after the slap | Slap at 0.10 s, chop contact 0.19 s, recovery 0.20 s, root distance 0.95 m (near `parry` `[.213,.169,1.099]`, `wrist_palm` `[.233,.199,.969]`). Harm 30; `stuns` 1.4 | `feel` `["side", 1.45, "R Hand", 0.08]`. A "strong counter": directional kick + one rebound + brief zoom + ripple (`COMBAT_FEEL.md:10`) | `arm_slapped` → `reel_left`/`reel_right`: struck arm drops across the body, head turns with the chop. Target is the shoulder line by tone rule — never the throat |
| **Short-bridge elbows · Chỏ Ngắn** | `wc_elbow_in` (kup jarn, over-the-top), `wc_elbow_across` (pai jarn, horizontal) | **R** inside *pocket* range; a second **R** on the beat gives the second elbow | Fist stays by the opposite collar, elbow leads; power from a small waist turn and a sink of the hips, not a step. Second elbow comes from the first's follow-through with no reset | From `elbow` `[.209,.192,.799]` and `short_elbow` `[.219,.198,.834]` (`repertoire.gd:40`): contact 0.17 s and 0.19 s, root distance 0.78 m. Harm 34 each; second `stuns` 1.2 (as `TAUGHT.elbow`, `fight.gd:80`) | `feel` `["head", 1.6, "R Forearm"/"L Forearm", 0.10]`. "A short elbow can carry more weight than a long reaching jab" (`COMBAT_FEEL.md:36`): strong kick, ripple on the second only | `fold` then `buckle`. Spacing check matters most here: at 0.78 m a 3 cm error clips forearm through face |
| **Centreline stop-kick** | `wc_stop_kick` | **R** while the targeted foe is *approaching* (`fight.gd` `approaching()` `:1131`) between 1.2 m and 1.9 m. It replaces the heavy only in that state, so the key keeps one meaning: *the heavy answer to what is in front of you* | Low front kick with the heel/sole to the **thigh or hip crease**, supporting knee bent, hands stay up on the centreline, no chamber telegraph; the kicking foot lands forward into range for the next punch | From `stamp` `[.263,.186,1.168]` (`repertoire.gd:57`): contact 0.20 s, recovery 0.19 s, root distance 1.15 m. Harm 20; **interrupts** the wind-up and `stuns` 0.9 | `feel` `["body", 1.3, "R Foot", 0.09]`. Kick tips the view *down-forward*; no ripple (it is a set-up, not a payoff) | `stopped`: run halts, hips fold back over the planted foot, arms windmill once. Tone: aimed at the thigh, never the knee joint |
| **One-Inch Punch · Thốn Kình** | `wc_inch` | **E** with the flow bar full (`FULL := 8`, `fight.gd:92`) inside *bridge* range, or **E** on a staggered foe once the masterclass is done. It is the Wing Chun finisher of the `finish()` family (`:869`) | Fist already resting 3–8 cm from the sternum; power from the ground: rear heel drives, hips and shoulder snap a few degrees, wrist cocks from fingers-forward to vertical fist at contact. Nearly no visible arm travel — the *body* is the tell. One held beat of stillness before it | Hold 0.12 s (stillness), contact 0.16 s after release, recovery 0.42 s, root distance 0.72 m. Harm 60; `sends` **9.5 m/s** (the hardest existing is `palm` at 7.5, `fight.gd:82`), `stuns` 2.6 | `feel` `["body", 2.4, "R Hand", 0.14]` — the heaviest in the book (above `spin` 2.3). Finisher treatment: longer lens move, full wave, 205 ms ring, restart prompt waits 0.75 s (`COMBAT_FEEL.md:12`, `:16`); `pulse(…, last = true)` (`main.gd:2726-2729`) | `blasted`: chest caves, feet leave the ground, then `knockback` along the aimed lane (`knockback.gd:82`) into a bench, bush, parked scooter or the next attacker, ending in `reacting` `fall` and a recorded get-up. Steering picks the lane, as for a throw (`COMBAT_FEEL.md:44`) |

Supporting work in the same batch: a Wing Chun guard stance (`wc_guard`: man sao / wu sao, weight 30/70) that the player's idle blends to once Wing Chun is known; `moves.json` rows; the move-list page; three taught drills at Chú Tám's using Veil's `practise()` flow (`fight.gd:780`).

**Acceptance for the Wing Chun batch (all must hold):** (1) every form has steps 1–10 artefacts in the repo or the store; (2) contact time in `beats` equals the baked clip within 1/60 s; (3) at contact the striking limb's end is within 3 cm of the declared zone on a defender of ±6 % height; (4) the chain keeps root distance within 4 cm over five punches against a retreating and a walled-in defender; (5) no ripple on chain punches 1–4, exactly one on the fifth, one on each counter, full wave on `wc_inch`; (6) `wc_inch` launches into each of bench / wall / second attacker / open ground and the body gets up; (7) the 4-on-1 scripted replay logs the same contacts on the same ticks twice (determinism, as Veil's A/B: `COMBAT_FEEL.md:20`); (8) one human has played it live and said so in writing.

### 3.5 Instant arenas

Veil's pattern: user args after `--`, read once at start (`veil:game/main.gd:303-310`), practice saves kept apart (`Saves.apart = "spar_"`, `:2063`), endless by default.

| Launch | Arena | Opponents | Built in |
| --- | --- | --- | --- |
| `godot --path game -- --spar --duel` | Chú Tám's mat | 1 partner, any discipline; `--finish` grants a full bar | M0 (synthetic yard), M1 (shack) |
| `… -- --spar --court` | Sapphire Sports Court (`vinschool court` landmark as the first stand-in) | 4 varsity jocks | M0 |
| `… -- --spar --plaza` | Vincom forecourt (`mall parasol`, `mall pillars corner`) | 6 Hải Âu crew, two with bats | M1 |
| `… -- --spar --pressure` | Crystal Lagoon sand | 16 BQL guards in waves of 4, red unguardable tackles | M1 |

Rules: an arena is a **cut-out** — one anchor, a 40 m disc of town, traffic and walkers at level 0 — so it loads in seconds on 8 GiB. In M0 the same flags run on the engine's synthetic yard with a landmark backdrop only. `tools/try.sh spar court` is the one-word form. The title screen offers the same four rooms (Veil: `veil:tests/game_practice.gd`).

### 3.6 Free combat anywhere — the offence ladder

No safe zones. Who fights back and what it costs is one data table (`game/data/novino/offence.json`), read by `game/place/heat.gd`, which calls `Pursuit.alert(stars, seconds, outfit, chapter)` (`atum@vre:.../stealth/pursuit.gd:20`). A witness is anyone within sight per `spatial/sight.gd`; unwitnessed mischief costs nothing.

| Target | Stance & AI | Heat on a witnessed act | Other consequence |
| --- | --- | --- | --- |
| Rival crews (jocks, Hải Âu crew, VinUni flexers, villa clique) | `turns.gd` brawlers; square up in groups; talk trash barks | 0★; **1★ / 45 s** only if a guard sees it or it spills onto a boulevard lane | Pocket change in VND, street cred fact |
| Students | Tough ones join the turn order; nervous ones flee with `"Cô Lan ơi!!"` | **1★ / 45 s** if a prefect or guard is near | Conduct −1 near campus |
| Adult residents | Never join the turn order. Dodge, one comic swing (tote bag, umbrella = a `blunt` prop at harm 4), phone out | **1★ / 60 s** shove; **2★ / 75 s** a landed strike | Conduct warning near campus |
| Parked vehicles & drivers | Owner AI (4.3) | Scooter hop-on **1★ / 45 s**; car pull-out or bat on a car **2★ / 90 s**; third car wrecked in 60 s or ramming a BQL vehicle **3★ / 120 s** | Car alarm; bystanders film |
| BQL guards | Blocks, grabs, baton taps (harm 10, never a knockout blow to the player — "busted" is the fail state) | Instant **2★ / 90 s**; a second guard down → **3★ / 120 s** | Chú Hùng on the megaphone |

Seconds are ESTIMATE; they are the `seconds` argument and tune in data.

**Non-lethality is enforced in one place.** `game/place/bears.gd` is assigned to every `reacting` body (`body.bears = mine`, `atum:.../reacting/README.md:9`): it clamps what any blow does to *rock → stagger → fall → sit out*, never calls `die`, and converts "down" into the curb-sitting state with a surrender bark. This is a first-slice control (content promise: zero deaths, including by car), with its own test: a 50 km/h `"car"` blow and a 112 J thrown brick to the head both leave the body alive and able to `rise()`.

---

## 4. Vehicles: borrowing, jacking, wrecking — and BQL heat

### 4.1 G-V1 · `ride.take(vehicle)` — any vehicle becomes the player's

Today `ride.setup()` opens one `own` folder and wires one `driver` to it (`atum:.../streets/ride.gd:92-112`). Upstream change (Systems layer, in `streets/ride.gd`):

```gdscript
## Makes a vehicle of the traffic, or one that stands, the player's own. The one he had stays where it is, as a standing car.
func take(v: Dictionary, opts := {}) -> bool     # v as traffic.gd has it
func give_up() -> Dictionary                     # the reverse: own → a standing/loose vehicle; returns it
```

Inside: refuse while `in_flight()` (`:193`) or `seated`; read `v`'s folder, pose, paint, plate and wreck (`wrecks.of(id, folder)`, `atum:.../streets/wrecks.gd:76`); `traffic.remove(v)` (`traffic.gd:298`); `car.open(folder, …)`, `car.repaint(pigment)` (`car.gd:359`), `car.wear(wreck)` (`:223`); `driver.setup(…)` with that sheet's size and drive numbers; `driver.place(pose)`; the previous own car goes back as `traffic.add_loose(kind, at)` (`traffic.gd:287`) keeping its dents. Cost to state in the README: the first open of a folder is 25–60 ms (`atum:.../streets/README.md`, "What gives…") → pre-warm `Hulls.shapes(folder)` for vehicles within 30 m.

Drive numbers per model come from each car's `sheet.json` plus a `drive` block (Hanoi already records the VF 7's with sources, `hanoi:game/data/driving.json`); models without published numbers get a labelled ESTIMATE.

### 4.2 G-V2 · the player on two wheels

Bikes already draw, lean and carry riders in traffic on `atum@op:` (1.2). Missing for the player: (a) `ride` accepts an `own` whose sheet has `rider` — no cabin, views `chase`/`wide` only (`VIEWS`, `ride.gd:32`); (b) lean from lateral acceleration, reusing fleet's lean maths (`atum@op:.../streets/fleet.gd:531`); (c) `people/player.gd` gains `how: "astride"` seated from the sheet's `rider` seat, bars and pegs — worked out from the thing, not recorded, so it fits every scooter (`veil:docs/GIVING_BACK.md:41`); (d) `drive.gd` numbers for a 100–130 kg scooter; (e) a pillion seat (Nam in the opening, My on dates). Falls: "riders who fall" is explicitly not there (`atum:.../streets/README.md`, "Not here") — a hard hit hands the player to `reacting` `fall` and the scooter to `wrecks`; he gets up; the scooter is scuffed.

The opening needs a 30-second playable Evo200 ride, so **G-V2 is on M0's critical path** together with P2. Fallback if it slips: the M0 slice rides in a VF 7 and the scooter ride moves to M1 (recorded as a cut, not hidden).

### 4.3 Hop on, pull out, wreck

| Beat | Wiring |
| --- | --- |
| **Hop onto a parked scooter / into a parked car** | `interface/marks.gd` mark within `ride.arm` (1.1 m, `ride.gd:64`) of any standing vehicle → `ride.take(v)` → `ride.enter(camera)`. `people/player.gd` plays the boarding (`_board()` `:257`) |
| **Pull a driver out** | Only at ≤ 2 m/s (stopped at a light, in a jam, parked up). F at the driver's door: the fleet's driver figure is detached and handed to a `reacting` body → stumble → stands. Then `ride.take(v)`. **Owner AI** (`game/place/owners.gd`, ≤ 200 lines): yells (bark `owner.yell`), chases on foot for 12 s (ESTIMATE) or 60 m, then stops, phones BQL (+★ per the ladder) and films. If the player gets out within reach the owner takes the vehicle back and drives off — comedy, and a way to shed a star honestly |
| **Bat / brick on a car** | The prop's contact builds `Blow.of(at, way, energy, push, "blunt", {"by": player})` → `Blow.land()` (`blow.gd:61`) → the hull's `struck` (`hulls.gd:14`) → `wrecks.hit(id, folder, blow)` (`wrecks.gd:145`) → `wreck.hit(blow, place)` (`wreck.gd:166`): panels press in (`:210`), panes crack (`:663`), lamps go dark (`:758`), `broke(what, box)` (`:21`) drives sound and chips. Energy from the swing: a 0.9 kg bat tip at 20 m/s ≈ 180 J (ESTIMATE; `blade.gd` derives tip speed from moment of inertia — reuse its constants) |
| **Crash wrecking** | Native: `wrecks.living = true`, `wrecks.join(ride)`, `Solid.take(town)`, `wrecks.sync(ride)` each tick (`atum:.../streets/README.md:137-165`). A wall at ~40 km/h disables the car; `ride.stuck` says so (`:168`) |
| **Smoke and stall** | `wreck.limits()` (`:738`) already degrades the drive and `vehicles/cooling.gd` models coolant loss and temperature (`:1-12`), but **nothing draws smoke or steam** (grep of `vehicles/` and `streets/wrecks.gd`: only a README mention). **Gap G-V3:** `vehicles/steam.gd` — a plume at the bonnet driven by `cooling` temperature and puncture, grey → white; stall when `limits()` says the drive is gone. Upstream, with the two contexts "EV after a frontal hit" and "bus after a side scrape". No fire, no explosion: `wreck.mortal` stays a stall |
| **Car alarm** | Place glue: hazard blink (`blink` on the traffic row) + alarm loop for 20 s on any `struck` over 60 J on a parked car; it is also a `noise()` for witnesses |
| **Pedestrians and cars** | "At a walking pace nobody is hurt: they are shoved along" (`atum:.../streets/README.md`, "What gives…"). At speed `reacting` throws a body as measured (`reacting/README.md:29`) — Novino's `bears` keeps everyone alive and adds a star. ASSUMPTION to spike: walkers step aside from an approaching car early enough to make this rare |

### 4.4 BQL security: 1–3★

One `Pursuit` instance, rules in `game/data/novino/heat.json`:

```json
{ "wanted_from": 0, "wanted_level": 2, "wanted_seconds": 60, "remember_seconds": 120,
  "cooling": {"open": 1, "unseen": 2, "hidden": 3, "village": 6, "home": 4},
  "weights": {"running": 0.2, "prop_in_hand": 0.35, "recognised": 0.4, "wanted": 0.95},
  "unmistakable": 0.9 }
```

Veil's own multipliers were unseen ×2, hidden ×3, home ×4 (`veil:game/watch/watch.gd:1114-1116`); `village: 6` is new and an ESTIMATE. `level()` drops one star at each equal division of the timer (`pursuit.gd:16-17`) — the "stars fade one by one" the design asks for, with no new code. Each frame: `search.tick(dt, seen, outfit, cover)` where `seen` = any guard has line of sight, `cover` = the zone the player stands in.

| ★ | Who comes | Built from | Barks |
| --- | --- | --- | --- |
| 1 | One guard on foot from the nearest post: whistle, jog, tries a collar grab (a red unguardable — dodge with Space) | `fighting/turns.gd` brawler + `walking/wayfinder.gd`; posts in `data/novino/posts.json` | `bql.1.*` — "Này cháu ơi, đứng lại!" |
| 2 | + two guards on electric scooters (M1) or a buggy (M2), who dismount to grab | A second `streets/driver.gd` per pursuit vehicle, re-aimed at the player with `go(point)` once a second (ASSUMPTION — spike **S-1**: several `Driver` instances on one town). Vehicle `as: "car"` for the buggy, `"motorcycle"` for scooters | `bql.2.*` — "Đi chậm con Evo lại!" |
| 3 | + Chú Hùng's lead buggy with megaphone; cone lines and barricades at the next two boulevard junctions ahead of the player | Cones/barriers are `roadside/furniture.gd` things placed at lane points from `streets/network.gd`; they break loose when hit; megaphone = positional voice | `bql.3.*` — "Đề nghị cư dân dừng xe chấp hành nội quy!" |

- **The buggy is a new vehicle** (no such folder in the fleet): an Atum car recipe from photographs (`atum:tools/vehicles`), added to the engine, not the place (`atum:PLAYBOOK.md`, "The other cars on the road"). Until it exists the 2★ vehicle is an Evo200 with a BQL rider — a listed stand-in (D-2).
- **Old Village blind zone.** A polygon `village` in `data/novino/zones.json` sets `cover = "village"` (×6). Buggies cannot follow because traffic already "stays out of streets that the map closes to them… by width" — give the buggy its true width and the 2.2 m lanes close by themselves. Guards on foot give up at the zone edge after 8 s (ESTIMATE). Scooter guards *can* enter: that is the 2★ tension the design wants; if playtests say otherwise, flip one flag.
- **Changing outfit** (S1.02 wardrobe, Vincom): `pursuit.wanted(outfit)` is false for a new outfit, and `evaluate()` drops `recognised` once that description expires — native.
- **Busted.** A grab that holds 1.2 s (ESTIMATE): `interface/curtain.gd` → `search.capture()` (`pursuit.gd:81`) → cutscene `busted_bql` or `busted_school` by zone → fine `mini(fine, trip.cash)` or the 15-second chalkboard/sweeping gag → set down at the office door, gear intact, clock +0.5 h. Never a fail screen, never a reload.
- **Chú Hùng's favour** (M14, side stories): a fact `hung.friend` multiplies every `cooling` value by 1.5 and removes the south-gate post — data only.
- **G-H1:** add `state()`/`restore()` to `pursuit.gd` upstream so a save mid-chase resumes honestly; until then heat is cleared on load (documented behaviour, not a silent one).

---

## 5. Bilingual EN/VI & narrative runtime contract

### 5.1 Principles

1. **Text lives only in `loc/`.** Every other story file holds **keys**. A key is `area.id.field`, lower-case ASCII, dots as separators: `m04.step.confront.text`, `cut.act1_end.s3.l1`, `bark.bql.2.03`, `art.probation.heading`.
2. **Both languages are authored**, never derived. `loc/en.json` and `loc/vi.json` have exactly the same key set; `tools/story_check.py` fails the build otherwise.
3. **Live toggle.** `Loc.language` is a setting, not part of a save. Changing it emits `changed`; HUD, menus, marks, artifact reader and the *next* subtitle line re-resolve. Nothing stores resolved text — including `journey/line.gd`, whose step `text` fields carry keys (5.2).
4. **Two kinds of braces.** `{player}` and other named values are filled by `Loc.t(key, vars)`. `{action}` key caps are filled afterwards by `Line.format_actions(text, keys.cap)` (`atum:.../journey/line.gd:553`). `story_check.py` holds the list of legal names so a typo cannot ship.
5. **`{player}`** defaults to `"Phong"`; max 12 characters; letters, spaces and Vietnamese diacritics only. The protagonist is always male, and every line is written around the name, so no grammatical agreement is ever computed. Pronoun pairs (tao/mày, ông/bà, cháu/chú) are fixed per speaker pair in the authored line.
6. **Fonts** must cover Vietnamese precomposed and combining marks in every weight the UI uses. Hanoi already ships Vietnamese street and shop names from `hanoi:sources/fonts`; reuse those, and add a test that renders `"Đề nghị cư dân dừng xe chấp hành nội quy!"` and fails on any `.notdef` box.

### 5.2 One mission / clock / wallet engine — how `line.gd`, `trip.gd` and Veil's `story.gd`/`missions.gd` relate

`journey/line.gd` already *is* Veil's idea in general form: Veil's conditions and results "written in the data as short lines of words" (`veil:game/story.gd:1-33`) became line's `holds()`/`apply()` with the world's words handed to the game through `ask` and `perform`. So:

| Concern | Single owner | Veil equivalent — **not ported** |
| --- | --- | --- |
| Hour, day, VND | `trip.gd` (`hour`, `day`, `cash`) | `state.hour`, `economy.gd` coin |
| Missions = stops; steps; contextual lessons; facts | one `Line` instance for the whole game | `missions.gd` rows/steps, `lessons.gd`, `state.facts` |
| Words that ask the world / change it | `game/place/story.gd`: **one** `ask(words) -> bool` and **one** `perform(words)` (≤ 300 lines) | `story.gd` `_one()` `:113`, `apply()` `:142` |
| Standing with people | `regard.gd`, one per person, state in the save | `people/regard.gd` |
| Heat | `pursuit.gd` | `watch.heat()` |

Novino's world words (the complete list `ask` answers; anything else is a `story_check` error):

`hour 16-18` · `day 3` · `has cash 50000` · `has item bat` · `wears courier_vest` · `stars 2` (at least) · `calm` · `near <anchor> 4` · `in <zone>` · `riding` · `driving <model>` · `bond linh 3` · `stage linh 2` · `knows wc_inch` · `class pe 1` (attended at least) · `conduct 60` · `lang vi`

Results `perform` runs: `give cash N` · `take cash N` · `give item X` · `take item X` · `bond linh +1` · `scene <cutscene id>` · `card <mission id>` · `artifact <id>` · `teach <move id>` · `stars N S` · `clear_heat` · `hours 0.5` · `conduct ±N` · `unlock <thing>` · `wear <outfit>` · `spawn <set id>` · `arena <id>`. Line's own (`fact`, `unfact`, `complete`, `learn`, `note <loc key>`, `once k: …`, `if cond: …`) need nothing from the game.

What `missions.gd` had that `line.gd` lacks, and the decision for each:

| Veil feature | Decision |
| --- | --- |
| `mark` — where a step is (`missions.gd:9`) | Rides along as data: `configure()` keeps unknown keys, and `step_entered(stop, step)` hands the row to `game/place/guide.gd`, which draws marker, minimap pin and chart head (`interface/marks.gd`, `chart.gd`) |
| A mission begins when its `needs` hold | A stop's `when` (`line.gd:411-413`) |
| Several missions under way; follow one | Native: every playable stop is evaluated each tick; `revisit(id)` chooses which one guidance shows (`:183`) |
| `lost` / `else` | Not used. Novino never fails a step; a missed chance is a fact that a later `any` list accepts |
| Opening hours (`missions.shut`, `:443`) | `when: ["hour 7-17"]` on the stop or step; the guide shows the loc'd opening time when the only unmet condition is an hour |
| "in 48 …" delayed results (`story.gd` `run_late` `:185`) | A 30-line scheduler in `story.gd` keyed on `trip.day`/`hour`; stored in the save. Upstream to `line.gd` if a second game wants it |
| Three ways to end the finale | Step `any: [[…],[…],[…]]` + a fact per route (`ending.broadcast`, `ending.pier`, `ending.deal`), read by the epilogue's cutscene `only` conditions |
| The test that does every step of every mission | Port the idea of `veil:tests/game_ways.gd` as `tests/game_ways.gd`: walk to each `mark`, satisfy each `done`, a game-day late. Gate for every milestone |

Save file (`interface/keep.gd`): `{trip: trip.snapshot(), line: line.snapshot(), regards: {...}, heat: pursuit.state(), wrecks: wrecks.state(), ride: ride.state(), player: {name, outfit, hair, moves, conduct}, late: [...]}`. Language and key bindings are settings, outside it.

### 5.3 File contracts for `game/story/` (owner: Gemini Neon unless marked)

`"schema": 1` at the top of every file. Unknown top-level keys are an error; unknown keys inside rows are an error unless prefixed `x_`. Ids are `lower_snake`. Wherever a field ends in `_key` or is named `text`, `name`, `title`, `help`, `line`, it holds a **loc key**.

**`loc/en.json`, `loc/vi.json`**

```json
{ "schema": 1, "lang": "vi",
  "strings": {
    "m01.name": "Trống Đầu Giờ & Cú Đấm Đầu Tiên",
    "m01.step.class.text": "Vào lớp Thể dục trước 7 giờ 45",
    "m01.step.class.help": "Nhấn {action:use} ở cửa nhà thi đấu",
    "cut.open_eighteen.s3.l1": "Yên tâm đi ông ơi. 7 giờ 20 ai soi làn trả khách đâu.",
    "talk.linh.s1.hello.0": "Lại là {player} à. Hạnh kiểm còn mấy điểm rồi?" } }
```

Flat map, one string per key. Caps checked by `story_check.py`: subtitles ≤ 84 characters per line and ≤ 2 lines; HUD step text ≤ 60; barks ≤ 70. A line that needs more is split into two keys by its author.

**`missions.json`** — the argument to `Line.configure()` plus what Novino's guide and cards read.

```json
{ "schema": 1,
  "acts": [ {"id": 1, "name": "act.1.name", "title": "act.1.title", "start": "act1_start", "end": "act1_end"} ],
  "stops": [
    { "id": "m04", "act": 1, "kind": "main", "name": "m04.name",
      "when": ["done m03"],
      "steps": [
        { "id": "go", "text": "m04.step.go.text", "mark": {"anchor": "sapphire_court", "r": 6},
          "done": ["near sapphire_court 6"] },
        { "id": "brawl", "text": "m04.step.brawl.text", "requires": ["go"],
          "on": ["spawn court_duc_and_four"], "done": ["fact m04.duc_down"] },
        { "id": "escape", "text": "m04.step.escape.text", "requires": ["brawl"],
          "on": ["stars 2 90"], "done": ["calm"] } ],
      "then": ["scene act1_end", "artifact vip_flyer", "give cash 300000", "card m04", "unlock jobs", "fact act.2"] } ],
  "lessons": [
    { "id": "l_counter", "text": "lesson.counter.text", "at": ["m01/class"], "when": ["fact fight.cue"], "secs": 6, "priority": 5 } ] }
```

`kind`: `main` | `side` | `class` | `job` | `date` | `lesson`. `mark` is one of `{anchor, r}`, `{who}`, `{vehicle}`, `{zone}`. Classes, jobs and dates are ordinary stops with `kind` and hour conditions, so there is no second scheduler.

**`cutscenes.json`** — Veil's schema (`veil:game/cinema.gd:7-25`) with three changes: words are keys; `place` is a Novino anchor id; `only` uses Novino's words.

```json
{ "schema": 1, "scenes": {
  "act1_end": { "place": "sapphire_court", "hour": 17.4, "mood": "late_sun",
    "cast": { "me": {"me": true}, "duc": {"who": "duc"}, "nam": {"who": "nam"} },
    "shots": [
      { "beat": "fence", "time": 3.2, "fade": "in",
        "put": [["duc", [1.2, -0.4], 200, "sit_against"], ["me", [0.0, 1.1], 10, "idle"]],
        "cam": {"from": [-2.0, 1.1, 2.6], "to": [-1.4, 1.2, 2.0], "look": "duc", "fov": 32},
        "says": [["duc", "cut.act1_end.fence.l1"], ["me", "cut.act1_end.fence.l2"]] } ],
    "next": [], "only": [] } } }
```

All points are metres **in the frame of the place** — x right, z out of its front, y above the ground there (`cinema.gd:7-9`) — so a scene survives a re-surveyed map. "A scene is written in the frame of a place, and drawn before it is believed" (`veil:docs/GIVING_BACK.md:44`). Split of duties: **Neon** writes `cast`, `says`, `beat` names, `text`, `only`/`next` and the director brief; **Opus** writes `cam`, `put`, `go`, `act`, `pose`, `eyes`, `fade`, `time`, `mood` and owns the picture. Both edit the same row; `story_check.py` verifies that every `says` tag is in `cast` and every key exists in both languages. Mission stingers are scenes of 5–12 s with `"stinger": true` and are followed by `card`.

**`artifacts.json`** — Veil's reader contract (`veil:ui/artifact.gd:6-27`: *only what is written on the thing* goes on the thing), with modern kinds.

```json
{ "schema": 1, "artifacts": [
  { "id": "probation", "act": 0, "kind": "notice",
    "title": "art.probation.title", "about": "art.probation.about", "says": "art.probation.says",
    "heading": "art.probation.heading", "text": "art.probation.text",
    "stamp": "school", "sign": "art.probation.sign",
    "fields": [["art.probation.f.days", "10"], ["art.probation.f.fine", "{fine}"]] } ] }
```

`kind`: `notice` | `cctv` | `flyer` | `receipt` | `chat` | `badge` | `invoice` | `wristband` | `photo` | `ticket`. Per kind: `chat` has `messages: [[who, key, "06:55"]]`; `cctv` has `stamp_time`, `frame` (an image made in-game with `shutter.gd`, never a real photograph); `receipt`/`invoice` have `columns` + `rows` with `struck`/`mark`; `photo` is composed at run time from who reached top trust. `says` is what the protagonist makes of it, drawn off the sheet.

**`moves.json`** — taught strings, as Veil's rows (`veil:game/story/moves.json`).

```json
{ "schema": 1, "moves": [
  { "id": "wc_inch", "form": "wc_inch", "discipline": "wing_chun", "keys": "E",
    "name": "move.wc_inch.name", "line": "move.wc_inch.line", "where": "move.wc_inch.where",
    "session": "tam_wc_2", "cost": 0 } ] }
```

`form` must exist in the pinned engine's `fighting/forms/*.json`; `keys` uses `L`, `H`, `C`, `F`, `E`, `G`.

**`barks.json`** — one-liners chosen by situation.

```json
{ "schema": 1, "barks": {
  "bql.2": { "who": "guard", "cool": 6, "lines": ["bark.bql.2.01", "bark.bql.2.02"] },
  "rival.down": { "who": "rival", "cool": 2, "lines": ["bark.rival.down.01"] },
  "owner.yell": { "who": "owner", "cool": 3, "lines": ["bark.owner.yell.01"], "when": ["driving"] } } }
```

Required groups (the mechanics call these ids): `bql.1`, `bql.2`, `bql.3`, `bql.megaphone`, `bql.lost`, `bql.busted`, `rival.taunt`, `rival.hit`, `rival.down`, `student.flee`, `adult.shock`, `adult.phone`, `owner.yell`, `owner.giveup`, `alarm.bystander`, `tam.praise`, `tam.correct`, `nam.pillion`, `jealous.<a>.<b>` for each ordered pair of the four.

**`talks.json`** — conversations opened with `use` on a named person.

```json
{ "schema": 1, "talks": {
  "linh": [
    { "id": "gate_gap", "when": ["stage linh 1", "hour 15-18"], "once": true,
      "lines": [["linh", "talk.linh.gate_gap.1"], ["me", "talk.linh.gate_gap.2"]],
      "choices": [ {"text": "talk.linh.gate_gap.c1", "then": ["bond linh +1", "fact tip.south_gate"]},
                   {"text": "talk.linh.gate_gap.c2", "then": []} ] } ] } }
```

**`regards.json`** — the `rules` handed to `regard.gd` (`atum@vre:.../regard/regard.gd`) plus the words.

```json
{ "schema": 1, "people": {
  "linh": {
    "rules": { "min": -5, "max": 10, "caps": [2, 5, 8, 10],
      "chapters": ["linh_s1", "linh_s2", "linh_s3"],
      "actions": {
        "chat":  {"gain": 1, "days": 0, "through": 4},
        "flirt": {"gain": 1, "days": 1, "from": 2, "tiers": [[2, "warm"], [5, "close"], [8, "sure"]]},
        "gift":  {"days": 1, "items": {"peach_tea": 2, "keychain": 1}},
        "date":  {"gain": 2, "days": 1, "chapter": 1, "progress": true} } },
    "after": "m04", "spots": ["s1_shophouse_cafe", "ngoc_trai_walk", "vinschool_bench"],
    "hello": ["talk.linh.hello.0", "talk.linh.hello.1", "talk.linh.hello.2", "talk.linh.hello.3"],
    "flirt": {"warm": ["…"], "close": ["…"], "sure": ["…"]},
    "other": {"my": "jealous.linh.my", "chi": "jealous.linh.chi", "trang": "jealous.linh.trang"} } } }
```

**Four stages** = `chapter()` 0–3 with `caps` holding the bond at 2 / 5 / 8 / 10 until that person's side story (`chapters[i]`) is done: "Help can buy goodwill quickly. Only personal history makes people close" (`veil:game/people/regard.gd:35`). **Jealousy** is place glue in `game/place/dates.gd`: on `act("flirt")` or `act("date")` with A while another B of `stage ≥ 2` is within 12 m and has sight (`spatial/sight.gd`), play scene `other[B]`, `B.move(-1)`, and set `fact jealous.<b>`; the epilogue photo reads those facts. Comedy, never a lock-out: a `sorry` action always exists.

**Mechanics data that carries no prose** (owner: Astra/Opus; text by key): `cast.json` (who each `who` is: role, rig, outfit, home anchor, hourly schedule), `life.json` (class bell times, job shifts and pay in VND, shop prices), `wardrobe.json` (hair, tops, bottoms, shoes; price; which outfits count as a disguise), `data/novino/{anchors,zones,posts,offence,heat,spawns}.json`.

### 5.4 Customisation, classes, jobs, wallet

- **Protagonist:** name at first launch (5.1). Appearance = hair set + four clothing slots on the `pm` body, recoloured and re-cut with `people/drape.gd` ("garments cut to the body", `atum:PLAYBOOK.md:111`). Honest limit: the public cast today offers one male head and adult clothes (D-1); hair variety needs new cleared assets — Atum PR #24 ("Ten people from pictures… faces and hair") is the upstream route. Outfit id is what `pursuit` remembers, so changing clothes is mechanics, not cosmetics.
- **Classes:** stops with `kind: "class"`, `when: ["hour 7.75-8.75", "day 1"]`, a 45–60 s mini-game each, a perk as `unlock`. Three attended satisfies probation (a `class pe 1`-style count).
- **Jobs:** stops with `kind: "job"`; pay through `give cash`; tips ×1.25 once English/Art is attended.
- **Wallet:** `trip.cash` only. Starting allowance, fines "capped to pocket cash", prices and pay are all in `life.json` so Neon's lines and the numbers cannot drift apart: a line that quotes an amount uses `{fine}`/`{pay}`.

### 5.5 `tools/story_check.py` — the contract's enforcement (first slice)

Pure Python, no Godot, runs in a light worktree in under two seconds, and in CI. Fails on: a key missing in either language or unused; placeholder sets that differ between EN and VI; an unknown brace name; a `says`/`lines` speaker not in `cast`; a condition or result word not in 5.2's lists; an id referenced but not defined (mission, scene, artifact, move, anchor, zone, bark group, outfit); a move whose `form` is absent from the pinned engine; over-long lines; the literal `Phong` outside the default-name key; `schema` ≠ 1. It is the Novino form of the continuity checker the draft Atum game playbook asks for (Atum PR #133, `GAME_PLAYBOOK.md` §2).

---

## 6. Phased parallel roadmap & acceptance gates

### 6.1 Lanes (mutually exclusive ownership)

| Lane | Owner | Owns (writes) | Never touches |
| --- | --- | --- | --- |
| **N · Words** | Gemini Neon | `game/story/loc/**`, `missions.json` text keys and step prose, `cutscenes.json` `says`/`cast`/briefs, `artifacts.json`, `barks.json`, `talks.json`, `regards.json` words, `docs/director_briefs/**` | `cam`/`put` in cutscenes, any `.gd`, `data/novino/**` |
| **O · Motion & picture** | Claude Opus | Atum `fighting/forms/**`, `fighting/eye.gd`, `shock.*`, `streak.gd`; Wing Chun research; Novino `game/ui/**`, wardrobe, HUD, artifact reader; cutscene `cam`/`put`/`go`/`mood`; arenas' look | `loc/**`, mission logic, `streets/**` |
| **A · Systems** | Codex Astra | Atum integration branch; `fighting/{freeflow,turns,knockback,book,motions}.gd` extraction; `staging/`; `ride.take`, rider, steam; Novino `engine.py`/locks/tools, `game/main.gd`, `game/place/**`, `data/novino/**`, tests; **the single cross-family checkpoint review-and-fix per milestone** | `loc/**` prose, pose numbers in `forms/**` |

Seams between lanes are the contracts in this document: the host contract (3.2), the forms JSON shape (3.4), the story schemas (5.3), the word lists (5.2). A lane that needs a seam changed says so in its PR; it does not edit the other side.

Cadence (from the owner's standing rules): lanes report to the coordinating session; one PR per independently mergeable outcome; **engine merges first, the place pins second** (`atum:AGENTS.md` §3); at most one primary cross-family review per assembled outcome plus one targeted follow-up; nothing is "done" until it ran in the built game with checks green on the current head.

### 6.2 Milestone 0 — Vertical slice: playable OCP1 + freeflow yard brawl + scooter/car ride

| Lane | Work | Outcome (PR) |
| --- | --- | --- |
| A | **0.1** Create `origin` for Novino (owner's yes; `anka-ventures-labs`), branch protection. **0.2** Sparsebundle + play tree + `tools/disk.sh` + `tools/godot.sh` (2.4). **0.3** `starter/new.py` scaffold, `ocp1.py` + pinned import, pin **P0**; first frames; `store.py put` of the generated town; *measure and write down the real GiB*. **0.4** Atum `integrate/ocean-park` (**P2**). **0.5** Extract `fighting/` skeleton with host contract + two-context test (with O). **0.6** `ride.take()`; rider for the player (**G-V1**, **G-V2**). **0.7** `story.gd` (`ask`/`perform`), `loc.gd`, `story_check.py`, `bears.gd`, heat with 1★ only | Novino: *bootstrap*; Atum: *integration*, *fighting (boxing)*, *take any vehicle + rider*; Novino: *slice* |
| O | Boxing + Muay Thai forms as data on the Rocketbox rig; `measure.gd` spacing; `eye.gd` + shockwave; HUD v0 (flow bar, gold ring, red warning, stars, VND, clock); `--spar --duel` and `--spar --court`; start Wing Chun steps 1–2 (references + measurement) | inside *fighting (boxing)* and *slice* |
| N | `loc` EN/VI for opening, M1–M2, HUD, 12 bark groups; `missions.json` stops `open`, `m01`, `m02`; `cutscenes.json` `says` for `open_eighteen`; probation artifact | Novino: *story data v0* (joins *slice*) |

**Gate M0 — all true, with evidence in `SESSION_LOG.md`:**

1. From the play tree: start → walk out of Sapphire as a third-person figure → hop on an Evo200 (or, if G-V2 slipped, a VF 7 — stated) → ride to the Vinschool court → 4-on-1 boxing/Muay Thai brawl → 1★ guard → lose him → mission card. One uninterrupted recording.
2. `--spar --court` reaches the first punch in ≤ 15 s from launch on this Mac mini (ESTIMATE target; record the real number).
3. Language toggles mid-brawl; the next prompt and bark are in the other language; `{player}` shows a non-default name.
4. `tests/run.sh` green in Atum for touched parts with **no `SKIP`**; `python3 tests/circles.py` clean; Novino `story_check.py`, `game_ways` (two stops), `game_fight` (bears never dies), `engine.py` and `ocp1.py` checks green.
5. Disk: internal `/` did not lose more than 0.5 GiB to Novino; generated-data size and import-cache size are written into this document's 2.1 table, replacing the estimates.
6. `sh tools/try.sh numbers` on `--middle`: day and night figures recorded with the brawl running.
7. One Astra cross-family review of the assembled slice read and its blocking findings fixed.

### 6.3 Milestone 1 — Wing Chun + full GTA offence/BQL + Intro/Act I

| Lane | Work |
| --- | --- |
| O | Wing Chun suite through all 12 steps (3.4) → Atum PR *fighting: wing chun*; five prop forms; `--spar --plaza`, `--pressure`; artifact reader; act and mission cards; name/wardrobe UI; camera direction for `open_eighteen`, `act1_start`, `act1_end` and M1–M4 stingers |
| A | `staging/` extraction → Atum PR; offence ladder + witnesses; owner AI; pull-out; bat/brick on cars; **G-V3** steam; 2★ scooter guards (spike **S-1**), 3★ cones + megaphone; Old Village zone; busted flow; `pursuit` save (**G-H1**); `currency.group` (**G-J1**); land `feat/veil-reusable-engines`; mission walker over Act I |
| N | Act I complete in both languages (M1–M4, `act1_*`, three artifacts), all bark groups, Linh and My stage 0–1 talks, Chú Tám's three sessions |

**Gate M1:** Opening → Act I finale playable start to finish with no developer keys; the Wing Chun acceptance list (3.4) holds; every row of the offence ladder demonstrated in one recording; 1★→2★→3★→village cooldown→0★ and busted→fine→walk out both recorded; mission walker passes Act I a game-day late; wrecking a VF 7 with a bat ends in steam and a stall, never fire; `bears` test green; one cross-family review.

### 6.4 Milestone 2 — Acts II–III + jobs, classes, dates, artifacts

| Lane | Work |
| --- | --- |
| A | Jobs, classes (four mini-games), dates and jealousy on `regard`; VinBus and EC Van as `take()` targets (M7, M15); pursuit driving for Long's VF 9 (M11); disguise words for M10; BQL buggy recipe in Atum; interiors (café, classroom, detention, BQL office, TechnoPark lobby) via `tools/interior`; scooter race (M8) |
| O | Camera direction for `act2_*`, `act3_*`, M5–M12 stingers, four jealousy scenes; phone UI (group chat, job board); paint/sticker customisation at Chú Tám's; TechnoPark night look with the lake star |
| N | Acts II–III; Chi and Trang arcs; five artifacts; side stories; job/class/date dialogue |

**Gate M2:** mission walker passes M0–M12 including off-hours arrivals; each of the four romance arcs reaches stage 3 in a scripted test and a jealousy scene fires for each ordered pair; a full in-game day (class → shift → date → brawl → chase) costs no frame over 100 ms in the recorded run; saves round-trip mid-mission, mid-chase and seated in a taken vehicle; one cross-family review.

### 6.5 Milestone 3 — Act IV + epilogue + polish & release

Act IV (M13–M16) with the three endings and the conditional epilogue photo via `shutter.gd`; lagoon pier and sand as fighting ground (uneven ground: Veil never rendered finishers there — `veil:SESSION_LOG.md:236-238` — so test it first); barricade gauntlet; teen cast and hair assets replacing stand-ins (owner's yes for anything paid); sound pass; performance pass on `--cheap`/`--middle`/full; `package_mac.py` signed build with every credit; give-back batch and `LESSONS.md` entries; `engine.py landed` true — Novino pins `main`, not a candidate.

**Gate M3:** three endings × epilogue variants walked by test; a fresh machine goes from clone → `engine.py fill` → `store.py get` → play with no rebuild; credits list every model, recording and font with licence; no stand-in left unlisted; owner's playable review recorded (`atum:PLAYBOOK.md` §4.5); release only on the owner's yes (`atum:AGENTS.md` §6).

### 6.6 Dependency spine (what blocks what)

```text
0.1 origin ─┐
0.2 disk ───┼─ 0.3 boot@P0 ──────────────┐
            │                            ├─ slice (M0 gate)
P1 fighting ┴─ 0.5 extraction ─┐         │
0.4 P2 integration ────────────┴─ re-pin ┤
0.6 take() + rider ──────────────────────┘
story_check + loc ── Neon unblocked from day one (needs only 5.3)
Wing Chun research (steps 1–2) starts in M0; needs only 3.4, not the town
```

---

## 7. Risks, stand-in debts, deferred safeguards

### 7.1 Risks

| # | Risk | Likelihood / impact | Mitigation |
| --- | --- | --- | --- |
| R1 | The 65-file Atum merge goes wrong quietly (a setting falls out, as it once did in Veil) | Medium / high | 2.2 rules; Hanoi's checks re-run on the candidate; P0 and P1 keep lanes moving meanwhile |
| R2 | Internal disk fills during somebody else's session | **High today** / high | 2.4 guard in slice 1; no heavy step ever targets `/`. The free-space drop seen this session is **not** from Novino — the owner should look at what is writing |
| R3 | Controller extraction drags Veil's `main.gd` (2,945 lines) along | Medium / medium | Host contract is the only door; a `circles.py`-style grep test asserts `fighting/` names no file outside its allowed modules |
| R4 | Veil's feel does not survive a different rig | Medium / high | Spacing re-measured; A/B the same scripted 4-on-1 on both rigs at 10 fps before any new move is authored |
| R5 | Several `Driver` instances for pursuit vehicles do not work (S-1) | Unknown / medium | Spike in M1 week 1; fallback: guards on foot + scooters as ordinary traffic that "arrive", then dismount |
| R6 | Rights: `bat` model "Silent", `people/v25` study data, font licences | Medium / high at release | 1.5; rights table in `CREDITS.md` from M0; remake rather than argue |
| R7 | 8 GiB RAM: town + 16 fighters + wrecks | Medium / medium | Arenas are cut-outs; `--middle`; measure at every gate |
| R8 | Neon's drafts predate this schema | High / low | Astra adapts *data* at the first checkpoint; the word lists and key rules do not bend |

### 7.2 Stand-in debts (listed, per `atum:AGENTS.md` §2)

- **D-1** Protagonist and classmates are adult Rocketbox bodies in recoloured adult clothes. Needs: teen-proportioned cast, Vinschool uniform from photographs, hair variety.
- **D-2** BQL buggy is an Evo200 with a guard until the buggy recipe exists.
- **D-3** `vinschool court` landmark stands in for the Sapphire Sports Court until that court is measured.
- **D-4** Every timing marked ESTIMATE in 3.4, 3.6 and 4.4.
- **D-5** Interiors are absent; the opening's flat is a stage set until `tools/interior` plans exist.

### 7.3 Safeguards built in the first slice (never deferred)

Disk preflight (2.4) · `bears` non-lethality (3.6) · practice saves kept apart from the campaign (3.5) · `engine.py`/`ocp1.py` edit detection · `story_check.py` · no private-study file in the repo (1.5; a CI grep for `people/v25` paths) · streaming only over Tailscale.

### 7.4 Safeguards deliberately deferred (with trigger)

Symlinked heavy folders (when two play trees are really needed) · heat persistence (M1) · a general `interface/paper.gd` (second modern-day game) · the v25 procedural solver (owner's rights decision) · browser export (after M3) · a general "pin a place" tool in Atum (second use of `ocp1.py`).

---

## 8. Decisions taken without asking, and why

| Decision | Alternatives rejected | Reason |
| --- | --- | --- |
| `journey/line.gd` + `trip.gd` are the only mission/clock/wallet engines | Port Veil's `story.gd`/`missions.gd` | Native first; the Veil pair is the ancestor of what is already shared and tested in two domains |
| Baked-pose combat path first; v25 solver later and only with a rights yes | Take `people/v25` whole | Private-use notice; the baked path is all Veil-authored and is the easier format to author Wing Chun in |
| Wing Chun forms live in Atum, taught-when lives in Novino | Keep moves in the place | A martial art is not place data; a second game gets it for free |
| Integration branch merging `main` into `feat/ocean-park` | Pin `b4833ce` and back-port; pin `main` and re-import the fleet | Both rejected options copy a system into a place |
| Pinned import of `hanoi/` | Submodule or build-time fetch of Wanderlust | 31 MB vs a 7.6 GB personal-owner repo; reproducible by hash |
| One play tree on an external APFS sparsebundle | Per-lane full builds; symlink farms | The only layout that fits the disk today with no unverified behaviour |
| Authored reactions standing, `reacting` physics off the feet | All-physical or all-authored | Counters need determinism; falls and get-ups are already recorded and physical |
| Props re-authored as third-person blunt forms | Atum `weapons/blade.gd` | That module swings first-person arms |
| Old Village cooldown via traffic width + a zone multiplier | Invisible walls for guards | Uses what the map and traffic already know; nobody gets stuck |
| Do not extract Veil's watch | Extract 2,500 lines | `stealth/pursuit.gd` already holds the general part |

## 9. Handoff status

- **Branch:** `t3/fable-novino-architecture-foundation` (local only — this repository has no remote).
- **Changed:** this file only. No code, no build, no Godot run, no test.
- **Upstream repositories:** read-only throughout, with one exception to report: the first trial `git merge-tree --write-tree` in `/Users/nmmacmini/anka-world` wrote unreferenced loose objects into that repository's object store (no ref, index or working-tree change; `git gc` removes them). The repeat run used a scratch object directory.
- **Rule departures in this session, for the record:** besides the object-store write above, one read-only scan of Veil's move tables was run by piping a heredoc into `python3` (no file was written). Three small scratch items were left in `/tmp` (`novino_merge.txt`, `novino_both.txt`, empty `novino_scratch_objects/`) rather than removed.
- **Disk at hand-off:** `/` read 8.6 GiB free at the start of the session, 4.7 GiB at its lowest and 5.3 GiB at commit time — it moves by gigabytes without this work touching it. Treat 2.1's budget as optimistic and do 0.2 first.
- **Not verified by running anything:** every ASSUMPTION and ESTIMATE above; that `engine.py candidate` accepts an integration branch as described; that Hanoi's build fits the 2.1 budget; Godot behaviour on the external volume.
- **Next concrete step:** Astra's single review-and-fix pass on this plan; then 0.1 (create `origin`) and 0.2 (disk) before any other lane writes a heavy byte.
