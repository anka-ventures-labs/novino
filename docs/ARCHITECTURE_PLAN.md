# Novino · Architecture & Extraction Plan

> **Working title:** *Last Bell at Ocean Park* · Godot 4.7.2 · Atum World + Hanoi (Ocean Park 1) + systems extracted from Veil
> **Author:** Claude Fable 5.2 (design sub-agent), 2026-12-31 (ICT) · **Status:** reviewed plan, Phase 1 story committed, runtime unbuilt · **Next:** M0 bootstrap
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
6. **A rights line that must not be crossed:** `veil:people/v25/` carries private-use-only character and motion-study data (`veil:people/v25/NOTICE.txt`: "For the project owner's private playtest only. Keep this copy out of the public repository and public releases"). Use independently cleared code and the Atum Rocketbox cast subject to its credits. Treat private-fit material as reference only. See 1.5.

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
| Game clock, day counter, wallet | `atum:addons/anka_world/journey/trip.gd` — `hour`/`day`/`cash` `:172-174`, `step()` `:286`, `_advance_hour()` rolls the day `:259-265`, `format_money()` `:761`, `snapshot()`/`restore()` `:776`/`:791`; rules `currency` `:7-12`, `clock` `:13-21`, `wallet` `:22-26` | VND = `{"symbol":"₫","minor_unit":1,"decimals":0,"suffix":true}`. Set `wallet.road_pay_every_m: 0`, `needs: []`. Omission retains default battery rules (`:190–217`). For clock/wallet only call `step(dt, 0.0, true)` even in vehicles, hide power gauges and ignore battery notices. Test midnight rollover. **Gap G-J1:** no thousands grouping (`500.000 ₫`) — add `currency.group` upstream; format in glue until then |
| Missions, steps, facts, contextual lessons | `atum:.../journey/line.gd` — grammar `:1-11`, `ask`/`perform` `:25-28`, `configure()` keeps unknown keys `:52-70`, built-in words `done/step/doing/lesson/fact` `:265-289`, results `once/if/fact/unfact/complete/learn/note/…perform` `:292-334`, all playable stops evaluated in any order `:405-444`, `leave_open`/`revisit` `:172`/`:183`, `format_actions()` `:553`, save `:576`/`:588` | "No failure states… steps complete in any order of arrival" (`atum:.../journey/README.md:41`) matches Novino's *never failed for good* tone. See 5.2 |
| A car to walk up to, enter, drive, leave, save | `atum:.../streets/ride.gd` — `setup()` `:83`, `near()` `:196`, `enter()` `:200`, `leave()` `:207`, `go()` `:256`, `step()` `:301`, `state()`/`restore()` `:423`/`:428`; `vehicles/car.gd` `open()` `:79`, `repaint()` `:359`; `vehicles/drive.gd` `step()` `:52` | Binds **one** `own` car at setup (`:92-103`). Taking another vehicle is gap **G-V1** (4.1) |
| Traffic that gives way, by width class | `atum:.../streets/traffic.gd` — `add()` `:272`, `add_loose()` `:287`, `remove()` `:298`, `fill()` `:314`, `step()` `:618`, `shove()` `:947`, `shunt()` `:980`; `as: car/motorcycle/bus, by width` (`atum:.../streets/README.md`, "Traffic") | The width rule is what keeps BQL buggies out of the 2 m village lanes for free (4.4) |
| Dents, broken glass, flats, limp-home | `atum:.../vehicles/wreck.gd` — `hit(blow, place)` `:166`, `press()` `:210`, `crack()` `:663`, `limits()` `:738`, `dark()` `:758`, `heal()` `:114`, `state()` `:138`; `streets/wrecks.gd` — `join(ride)` `:98`, `feel(hulls)` `:117`, `hit(id, folder, blow)` `:145`, `sync(ride)` `:312`, save `:477`/`:493` | `wrecks.join(ride)` once, `wrecks.sync(ride)` after each `ride.step()` (`atum:.../streets/README.md:137`); `wrecks.living = true` before joining (`:159`) |
| One vocabulary for every hit | `atum:addons/anka_world/blow.gd` — `of()` `:36`, `feel()` `:50`, `land()` `:61`; kinds include `"blunt"` and `"car"` `:9` | A fist, a bat, a brick and a bumper all become one `Blow`. This is the seam that makes "bat on a VF 7" work with no new code path |
| Cars and town as hit-able bodies | `atum:.../streets/hulls.gd` `signal struck(id, blow, surface)` `:14`; `streets/bumps.gd` `run()` `:35`, `drive(ride, dt)` `:207`; `streets/solid.gd` | On-foot bat → `Blow.land` → hull → `wrecks.hit` (4.3) |
| Panes, crates, walls that break | `atum:.../breaking/` — `breakable.gd`, `pane.gd`; usage `README.md:18-26`; hears blows by itself `:34`; needs Jolt `:85` | Junk crates behind Sao Biển (Chi's date), cardboard VIP standees (M7), shop glass. "Hurt anybody. The game listens for that" (`:120`) |
| People who are hit: rock, step, fall, get up | `atum:.../reacting/body.gd` — `drama` `:36`, `struck(blow)` `:132`, `hit()` `:173`, `fall()` `:197`, `rise()` `:234`, signals `:21-24`; `bears.gd` replaceable (`README.md:9`) | **Tone guard (slice 1):** default rule "a blow on the head kills from 60 J on" (`README.md:27`). Novino supplies its own `bears` that never calls `die` (3.6). Zero blood is native: reacting "cannot show blood" (`README.md:96`) |
| Thrown brick / stone / cone / bottle | `atum:.../weapons/thrown.gd` (signals `:6-10`; `throw()` and `path()` per `README.md:228`, `:234`) | Omit both `fuse` and `impact`. `bounced` needs a hit adapter (§4.3). Verify the aim preview against actual flight |
| Street cones, fences, bins that break loose | `atum:.../roadside/furniture.gd` | 3★ cone lines and barricades are data on this, not a new system |
| Third-person player figure, boarding a car | `atum:.../people/player.gd` — `open()` `:53`, `step()` `:170`, `beside()` `:221`, `_board()` `:257`; `assets/people/players/pm` (`atum:assets/people/players/README.md:3`) | Rig names are `Bip01_*` (`:116`, `:125`). `pm` is an adult in blazer and chinos: a **stand-in** for an 18-year-old in uniform (debt D-1) |
| Keys, hints, marks, saves, titles, cards, clean frames | `atum:.../interface/` — `keys.gd`, `legend.gd`, `marks.gd`, `keep.gd`, `curtain.gd`, `gauges.gd`, `chart.gd`, `titles.gd`, `card.gd`, `shutter.gd` (`README.md:7-16`, `:55-61`; `shutter.gd:1-3`) | `keys.gd` reports keyboard clashes for Veil's rule in code: "Two things on one key at one time are an error". `card.gd` = mission reward card; `titles.gd` = act cards; `shutter.gd` = graduation photo |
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

Each row lands in Atum first with a synthetic test in **two unlike contexts** (`atum:AGENTS.md` §3, `atum:PLAYBOOK.md:386-388`), passes `python3 tests/circles.py` (`atum:tests/circles.py:1-9`), gets a README row in the right layer of `atum:addons/anka_world/README.md`, and only then is pinned by Novino. Layer rule: a module may need its own layer and earlier ones, never a later one. Both new Things are leaves in the dependency graph. Allow outbound references to Things `people` and `reacting`, Basics `camera` and `audio`, and root `blow.gd` (available everywhere). Neither new module names the other. No reverse references from those dependencies, no `streets` or game paths. Pass actors, cameras, world queries and callbacks from the host. VRE's `spatial`, `stealth` and `regard` are Basics. Register both README rows and check the **assembled** graph, including dynamic loads by inspection as `circles.py` cannot follow them.

| New Atum module (layer) | From Veil | What must change on the way | Two synthetic contexts for `tests/anka_*.gd` |
| --- | --- | --- | --- |
| **`fighting/`** (Things: needs `reacting`, `people`, `camera`, `audio`; must not need `streets`) — `motions.gd`, `book.gd` + `forms/*.json`, `freeflow.gd`, `turns.gd`, `knockback.gd`, `streak.gd`, `shock.gdshader(+inc)`, `eye.gd` | `veil:people/fight.gd` (555 lines), `veil:people/v25/repertoire.gd` (reference only, §1.5), `veil:game/player/fight.gd` (2,115), `veil:game/people/melee.gd` `_my_turn()` `:229` + `encircle.gd`, `veil:game/people/knockback.gd`, `veil:game/player/streak.gd`, `veil:ui/fight_light.gdshader` + `.gdshaderinc` (13 + 52), `veil:game/player/view.gd` `contact()` `:79` | Section 3.2. Host facade instead of `game.*`; bone-name map; tables as data; blades and blood removed; hits spoken as `Blow` | (a) one player vs four on flat invented ground, Rocketbox walkers; (b) **no player at all**: two NPCs sparring on a 6° slope with a different bone-name map and a mirrored (southpaw) book, driven by a scripted clock |
| **`staging/`** (Things) — `cinema.gd`, `light.gd` | `veil:game/cinema.gd` (614; schema `:7-25`, `play()` `:137`, `_cast_one()` `:183`, `_speak()` `:431`, `skip()` `:545`), `veil:people/v25/light.gd` (reference only, reimplement lighting) | Cast from a caller's factory; frame from a caller's `frame(place_id) -> Transform3D`; spoken text through a caller's resolver; sets (`veil:game/sets/`) stay in Veil | (a) a two-person handover on a pier with a dolly; (b) a five-person line-up indoors at night with an insert shot and a skip mid-line |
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

Names, coordinates, currency, language and story: `game/main.gd`; `game/place/{story,loc,heat,bql,owners,jobs,classes,dates,arenas,wardrobe,guide}.gd`; `game/ui/{hud,artifact,phone}.gd`; `game/data/novino/*.json` (anchors, zones, posts, spawn sets); `story/**` (Neon, staged under `game/story/`). Target: each glue script ≤ 300 lines, no system logic. Hanoi shows the shape: `main.gd` is 394 lines, `game/place/` is "one short script for each kind of thing" (`hanoi:README.md`, table).

### 1.5 The `people/v25` rights boundary (hard rule)

| Take (Veil-authored code and tuning tables) | Do **not** take into Novino or Atum |
| --- | --- |
| Cleared, non-study parts of `people/fight.gd` and controller logic. Re-author selection, timing tables and lighting from requirements unless independent provenance and permission are recorded | `*_body.res`, `*_face.res`, `lead_*`, `people/v32/*.res`; `atlas.gd` `BIND` (rest skeleton "derived from the Atum study"); `tailor.gd`, `headwear.gd`, `anatomy.gd`, `response.gd` |
| | `rhythm.gd` `KEYS` (residuals from CMU take 14_03) until the owner confirms the attribution route; anything under the study's CC BY-NC-SA / private-recording terms |

All `v25` references below (including `repertoire.gd`, timings and `light.gd`) describe behaviour only. No copying, transcription of fitted tables, or study-derived exports to either repo, store, tests or builds without documented clearance. Track provenance for extracted code, motion and new reference measurements before import. Source: `veil:people/v25/NOTICE.txt`, `veil:people/v25/CREDITS.txt`. `atum:AGENTS.md` §6: "When terms are unclear, use it as reference only or not at all." The procedural solver (`motion.gd`, `hands.gd`, `partner.gd`, `contact.gd`, `kicking.gd`, `steps.gd`, …) is code and *may* be portable, but it is fitted to that skeleton; treat it as a Milestone 2+ upgrade behind an explicit owner decision, never as a dependency.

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
| **P0 · Boot as Hanoi** | Seed Hanoi's v2 lock and root `engine.py`, then `python3 engine.py fill "$ENGINE"` (§2.3). Exact Atum commit `b4833ce8eb19c8c16b999f84d1c2cb5ab59a56b0` | Astra | Prove Hanoi's existing VF 7, town, disk and first frames. No main-only APIs yet |
| **P1 · Combat in isolation** | Test and land VRE (`977a03b8`, parent `5ab18f9d`) on Atum main in M0. Develop fighting on that lineage, independently of P0 | Astra + Opus | Synthetic yard, adapter and two contexts |
| **P2 · Integration** | Start from `b4833ce8` on an Atum integration branch. Merge the tested main lineage including VRE and fighting once. Adapt ride and rider on the combined tree, test, then re-pin | Astra | Town + player + combat + journey + heat |

Resolve conflicts by intended behaviour. Regenerate the six far models with `tools/vehicles/far.py`. Preserve the v2 pin tool including `fill` (a re-pin replaces root `engine.py`). Preserve Hanoi's shared traffic injection, incremental `traffic.stand(bodies, more)` (main accepts only `bodies`), rider support and finish modules alongside main's driver/wreck features. Hanoi's `place/life.gd` creates its own fleet and `driving.gd` passes `models: []`, uses `bonnet` and assumes a cabin. Main's Ride owns a traffic/fleet pair, uses `view` and steps traffic. Provide compatible upstream APIs for Hanoi and a Novino adapter with **one** traffic simulation, one model index and fleet visible to wrecks, one step per tick. Hanoi’s `life.gd` and `driving.gd` remain pinned. Replace their PARTS entries with Novino host adapters where needed, retaining the pinned modules for P0. Test both places including parking, buses, camera, boarding, lighting and saves.

Compare each side's diff with the result. Run Atum `tests/run.sh` with no touched skips and `tests/circles.py`, then Hanoi's `tests/checks.json` and `tests/ocean_park.md` on a separate disposable consumer copy. For candidate tests fetch the pushed branch into ENGINE, fill and verify the old pin first, then `python3 engine.py candidate "$ENGINE" "$FULL_SHA" "$BRANCH"` (40 hex digits, commit reachable from `origin/$BRANCH`, matching repository URL). A candidate is for testing. After upstream merge use `update "$ENGINE" "$LANDED_SHA"` with the actual main commit, add `assets/walkers/rocketbox` and any required player folders via `engine.py add`, verify `landed "$ENGINE"` and retest that pin. Rebuild packs on changed inputs.

Tradeoff recorded: pinning `b4833ce` forever and back-porting `journey/` by hand was rejected (it is copying a system into a place); pinning `main` and re-importing the fleet as loose assets was rejected (the fleet needs `feat/ocean-park`'s `fleet.gd`/`car.gd`).

### 2.3 Consuming Hanoi's Ocean Park 1 without cloning Wanderlust

Novino is a second *game* on the same *place data*. Decision: a **pinned import**, shaped like the engine pin.

- `tools/ocp1.py update WANDERLUST SHA` reads `git ls-tree -rz` and `git cat-file` at `6834201bf477ee45adc8b66755f8185174c52a01` under `hanoi/`. Record repository, ref, full SHA, prefix, source → destination, mode and SHA-256 for each imported file in `ocp1.lock.json`. Accept regular files only. Reject traversal, symlink parents, case/normalization collisions, engine overlap and local edits including removed paths. Stage and validate before replacing managed files. Offline `check` verifies every destination. Preserve credits and check redistribution before publication.
- Import `sources/`, `research/`, `game/{data,place,assets}/` (only Hanoi-owned files), town tools and Hanoi test fixtures at their expected paths. Reserve Novino names, including `tests/check_story.py`. Keep upstream credits separately. Record seed hashes separately for editable bootstrap files including `.gitignore`, `try.json`, `tools/{try,all}.sh`, `game/{main.gd,main.tscn,project.godot,export_presets.cfg}`. Seed once, review later changes explicitly. Keep shader globals, worker settings and generated-file ignores. Give Novino a distinct application/save namespace before play. Use Hanoi's entry point for P0, then adapt its part contracts in Novino at P2.
- **Separate engine ownership.** Seed verbatim `engine.py`, `atum.lock.json` and tracked engine destinations from that same Hanoi commit once. Confirm the tool matches Atum's pinned `tools/play/engine.py`. Leave ignored assets absent until `fill`, then run `python3 engine.py`. All 1,202 lock entries match Atum blobs. A bare candidate takes only default trees and loses asset mappings. No starter overlay. Subsequent engine updates belong exclusively to `engine.py`.
- Commit the lightweight import and tracked engine copy. Only pin updates need the Wanderlust clone. Keep source lists disjoint on subsequent updates.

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

1. **Guard before any heavy operation**, including image creation, clone, checkout, pin/fill, store, import, capture, tests and packaging. `tools/disk.sh` verifies the expected My Book device/volume UUID and mount first. For work on NovinoBuild also resolve real paths, confirm the APFS mount and recorded UUID, and match its device to this bundle via `hdiutil info -plist`. Reject missing mounts, suffix mounts, links escaping the volume and internal fallback directories. Check available bytes on Data (and `/`), APFS **and** exFAT. Keep ≥3 GiB internal as a hard floor, require ≥5 GiB and normal memory pressure to start, ≥8 GiB spare externally **after** peak temporary space on each filesystem (include bundle growth, pack staging, extraction and caches). Recheck during jobs and stop safely before breaching reserves. Defer heavy work under swap pressure. Record peaks and internal delta.
2. **One owner.** One host-wide advisory lock outside the checkout, e.g. Python `fcntl.flock` on a stable local file, covers checkout through last child exit, including other Godot work, tests, imports and streaming. Have the outer runner acquire it once. `tools/godot.sh` uses the same lock for standalone calls and inherits the held descriptor for nested runs, or the locked runner passes the absolute real Godot executable to its children. Never recursively acquire. Verify wrappers propagate to `GODOT` and avoid sibling launches. Add the guard to Novino’s wrappers before they invoke pinned helpers. Run direct engine tests under the same outer lock. Set and verify external `TMPDIR`, pip/npm caches, build and capture paths before tools start (`store.py put` uses Python temp). Probe actual temp, Godot user/cache and log locations with a tiny run first. Redirect heavy writers or stop. System swap can still consume internal capacity.
3. **One detached play tree.** Add with `--detach --lock` from the shared Novino repository so an unplugged disk survives pruning. Worktrees share refs. Use a clean detached checkout of a committed SHA, never switch a lane's checked-out branch. Preserve uncommitted work. Check old pins **before** switching. On pin/input changes retire only verified generated files to external quarantine before refilling, or recreate a clean play tree after preserving work. Ignored files can survive switches. Hanoi's `try.py` can skip stale builds on an existing finish file or clean ignored directories. Use a Novino preflight that checks the current input digest and packs first, with automatic broad cleaning disabled. Set `ENGINE` externally to avoid a duplicate clone.
4. **Reproducible packs.** On a clean build, run the guarded `sh tools/try.sh numbers middle` through picture packing. With `ATUM_STORE` exported as below, use `python3 atum/tools/play/store.py put store.json "$TOWN" game/data/town game/data/finish game/data/ground game/data/plates game/data/furniture_solids.json game/data/paths.json game/data/buses.json` and a second put for `"$PICTURES" game/data/pictures`. Check the full generated inventory. Use names like `ocp1-town-<digest>` and `ocp1-pictures-<digest>` (letters, digits, underscore and hyphen only). Hash both locks plus tracked build inputs, tool versions and renderer settings. Commit current manifest entries only. Use explicit current names for `get store.json "$TOWN" "$PICTURES"` and `check`, never overwrite differing files. Verify packed pictures, pin hashes and a clean restore before relying on packs. A second machine needs access to the immutable packs as well as Git. Rebuild if unavailable.
5. **Durability.** Treat the exFAT-backed image and packs as disposable caches. Keep unique source and manifests in Git. No concurrent attachments, no forced detach. Stop children and close the tree before normal detach and eject. After an unclean disconnect check both filesystems and hashes before reuse. Rebuild suspect caches from trusted inputs.
6. **Thin clients.** Stream `sh tools/try.sh browser` only over Tailscale with loopback binding verified. No public listener. Start on `middle`, record performance before increasing crowds.

Setup sequence for the locked runner **after** each relevant preflight, with shell errors fatal. Create only on first use, attach only when unmounted. The checkout SHA must contain the bootstrap files. Run the backing guard from a light worktree before creating the image. Validate temporary paths and available space again after exporting them.

```sh
set -eu
base="/Volumes/My Book/mac-mini-rolling-offload/novino"
vol=/Volumes/NovinoBuild
export ATUM_STORE="$base/store"
sh tools/disk.sh --backing "$base"
mkdir -p "$ATUM_STORE"
hdiutil create -type SPARSEBUNDLE -fs APFS -size 64g -volname NovinoBuild "$base/novino.sparsebundle"
hdiutil attach "$base/novino.sparsebundle" -nobrowse -mountpoint "$vol"
# Stop here until disk.sh verifies image, device, volumes and capacity.
sh tools/disk.sh "$vol"
export ENGINE="$vol/engine" TMPDIR="$vol/tmp" PIP_CACHE_DIR="$vol/pip-cache" npm_config_cache="$vol/npm-cache"
mkdir -p "$TMPDIR" "$PIP_CACHE_DIR" "$npm_config_cache"
sh tools/disk.sh "$vol"
git clone https://github.com/anka-ventures-labs/atum-world "$ENGINE"
: "${BOOTSTRAP_SHA:?set the committed bootstrap revision}"
git worktree add --detach --lock "$vol/play" "$BOOTSTRAP_SHA"
cd "$vol/play"
python3 engine.py fill "$ENGINE"
python3 engine.py
sh tools/try.sh numbers middle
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
  story/                   ignored runtime copy, verified before import/export
story/                     canonical Neon content incl. loc/ and director_briefs.md
sources/  research/        imported from Hanoi, plus Novino's own measurements
tools/                     ocp1.py, disk.sh, godot.sh, stage_story.py, all.sh, try.sh
tests/                     checks.json, game_ways (mission walker), game_fight, game_heat …
docs/
```

Stage the canonical JSON into `res://story/` per §5.3. Keep the checker at `tests/check_story.py`.

---

## 3. Combat architecture — the feel-good highlight

### 3.1 What Veil's freeflow actually is (VERIFIED)

| Layer | File | What it holds |
| --- | --- | --- |
| Controller | `veil:game/player/fight.gd` | One key, one job (`:1-19`). Blow rows `[act, s to land, s to next, harm, reach]` (`FISTS` `:55`, `HEAVY` `:75`). Taught strings `TAUGHT` `:79-89` with `sends`/`stuns`/`round`/`aside`. Rig-measured origin spacing `SPACING` `:40-47`. Per-blow `FEEL` `[zone, weight, limb, follow-through m]` `:114-125`. Flow meter `FULL := 8` `:92`, on-beat window `BEAT := 0.24` `:100`. Entry points `_press()` `:597`, `_go()` `:628`, `_swing()` `:954`, `_approach()` `:1176`, `_land()` `:1341`, `_impulse()` `:1539`, `_react()` `:1564`, `counter()` `:1691`, `dodge()` `:1741`, `tick()` `:1926`, `takes()` `:2091` |
| Form book | `veil:people/v25/repertoire.gd` | `BEATS` = `[s to contact, recovery, root distance m]` per form `:21-61`; `BASE` maps a staged variant to its saved id `:62`; `choose()` picks the variant from history, keys, distance, incoming `:219-266` |
| Motion | `veil:people/fight.gd` | 60 baked clips. A pose = hip, turn, lean, twist, wrists `L`/`R`, elbow poles, ankles, fist curl (`:1-10`); `MOVES` `:31`; contact instant per clip `CONTACT` `:20-30`; paired receives `RECEIVES` `:19`; bake contacts and reactions at 60 fps, others at 30 fps `_make()` `:403`; two-bone solve `_solve()` `:484` |
| Crowd | `veil:game/people/melee.gd` `_my_turn()` `:229`, `encircle.gd` `cost()` `:11` | One shared melee turn; next attacker steps into view while the first recovers (`veil:docs/COMBAT_FEEL.md:29`, `:50`) |
| Travel | `veil:game/people/knockback.gd` | A thrown or driven body moves along a lane, stopped by benches, walls, people (`:1-4`, `lane()` `:82`, `launch_over()` `:157`) |
| Feel | `veil:game/player/view.gd` `contact()` `:79`; `veil:game/main.gd` `hit_pulse()` `:2720`; `veil:ui/fight_light.gdshader`; `streak.gd` | Kick peaks at 34 ms, reverses at 24 % near 118 ms, settles by 216 ms; ripple ring 158 ms, 205 ms on a finish; ripple on ~6 of 10 contacts, never on a plain jab (`veil:docs/COMBAT_FEEL.md:9-20`) |
| Proof | `veil:tests/game_flow.gd` (1,251 lines), `game_brawls.gd`, `game_revision.gd`, `game_fight.gd`; `veil:tools/workshop/{bones.gd,bones.py,sheet.py,suites.sh}` | Real controller, rig and guard on the physics frame damage lands on (`game_flow.gd:1-3`) |

The controller is coupled to Veil through `game.*`: about 250 references to some 60 members (`game.player`, `game.around`, `game.cues.play`, `game.view.jolt`, `game.hit_pulse`, `game.ui.hud`, `game.yard.*`, `game.watch.noise`, `game.fx.blood`, `game.brawls.*`, …). That list *is* the extraction work.

### 3.2 `fighting/` in Atum World — exact extraction

| New file | From | Change |
| --- | --- | --- |
| `fighting/motions.gd` | `veil:people/fight.gd` | `teach(library, skeleton, hands, names)`: `names` maps logical bones → the rig's (`"Pelvis"→"Hips"`, `"L Hand"→"LeftHand"`). Today the track paths are literal (`"Skeleton3D:Pelvis"` `:407`). Veil-only cloth bones (`Sleeve`, `Cuff`, `Skirt`, `Hem`, `:517-519`, `:549-551`) become optional. `MOVES`/`CONTACT`/`RECEIVES` move to `forms/*.json` so a discipline is data |
| `fighting/book.gd` + `fighting/forms/{boxing,muay_thai,wing_chun,props}.json` | `repertoire.gd` behaviour only | Author fresh selection rules as rows `{when: {clip, history, keys, distance, across, incoming, answer, finish}, use}` evaluated in order. Armed/steel tables (`ARMED`, `STEEL`, `OPENS`) are dropped |
| `fighting/freeflow.gd` | `game/player/fight.gd` | Constructor takes a **host** (below). Removes `Q` knife, `KNIFE`/`CUT`/`SWORD`/`SPEAR`, `KNIFE_FORMS`, `SMEAR_LEN` for steel, `game.fx.blood`, `game.killed`, bolts. Keeps strike, heavy, counter/guard, dodge, grab → aimed throw, finisher, on-beat, flow, target switching |
| `fighting/turns.gd` | `melee.gd` `_my_turn`, `_begin_blow`, `advance_blow`, `deflected`; `encircle.gd` | A scheduler over *any* fighters with `{position, busy, reload, staggered}`; no `walker.gd` base class, no watch |
| `fighting/knockback.gd` | `knockback.gd` | `who.game` → host; obstacle query through the host's `ray` |
| `fighting/streak.gd`, `shock.gdshader`, `shock.gdshaderinc` | `streak.gd`, `fight_light.*` | Unchanged but for paths; the game decides when the canvas layer is shown (`veil:ui/interface.gd:34`) |
| `fighting/eye.gd` | `view.gd` `contact()`, `jolt()`, fight staging; `main.gd` `hit_pulse()` | Returns offsets for the caller's camera; never owns the camera. Hit stop asks the host for `pulse(weight, last)` |

**The host contract** (replaces `game.*`; a plain object with these members — the whole surface the controller may touch):

```gdscript
# who
func me() -> Node3D                      # the fighter this controller drives
func figure(who) -> Object               # act(name) -> s, pose(name), look_at_point(p)   (veil:docs/ARCHITECTURE.md:55-63)
func around(at: Vector3, r: float) -> Array    # fighters near, cheap (spatial/grid.gd)
func hostile(who) -> bool
func eligible(who) -> bool
# world
func ray(from, to, mask := 1) -> Dictionary
func clear(at, r) -> bool
func now() -> float
# consequences — the game says what a hit does
func landed(blow: Dictionary, form: String, on: Node3D) -> void    # Blow.of(..., "blunt", {"by": me(), "on": collider, "shape": shape})
func knocked(who, impulse_ns: Vector3, finish: bool) -> void      # single fall handoff
func move_fighter(who, velocity: Vector3, dt: float) -> void       # collision-aware, once per tick
func facing(who) -> Vector3
func steer() -> Vector3
func noise(at: Vector3, loud: float) -> void                       # witnesses, heat
# feel
func cue(name: String, at := Vector3.INF) -> void                  # sound
func kick(at: Vector3, impulse: Vector3, force: float, finish: bool) -> void
func pulse(weight: float, last: bool) -> void                      # hit stop
func prompt(kind: String, who) -> void                             # gold ring / red warning
# knowledge
func knows(move_id: String) -> bool
func setting(name: String) -> Variant
```

**Host boundary.** These are interface signatures. The controller receives mapped input edges, held state and physics delta from the host. Maintain fighter records keyed by actor identity (busy/reload/stagger, targets and motion history). Pass those records to turns. `around` returns live actors, never the grid's reusable hit buffer. The figure is an adapter, since `people/player.gd` has no Veil `act` API. Promote nearby crowd and fleet visuals to actors before contact and suppress their original representations. Keep one owner for movement and pose per tick.

**Rig and physics gate before extraction is accepted.** Start combat on `assets/walkers/rocketbox/{m01,f01}.glb.bin` with `clips.res`, Jolt and an unscaled +Z metre skeleton under a CharacterBody3D. `Body.new(who, skeleton, clips)` directly looks up `Hips` and uses the humanoid profile. `Body.fitted` rewrites only the node path. `people/player.gd` expects `Bip01_*`, turns its actor to -Z and drives its own animator. Never pass its raw `pm` rig to Body. Use the humanoid for the on-foot stand-in, hand off to player visuals for boarding/seating, and require a tested rest-space retarget or normalized humanoid export for a continuous close-up cast. Keep the same appearance and world pose at handoff. Test both directions including a fall after dismount.

Map Veil logical joints to actual bone indices (Pelvis → Hips, L Hand → LeftHand on humanoids). Convert local rest bases, lengths, axes, scale and root motion, resolve the animation root and skeleton path, validate required bones and leave unmapped tracks untouched. Re-measure spacing at CONTACT on each rig. Extend Body upstream to accept authored standing clips without its walk loop overwriting them. Keep `body.go(want, dt)` as sole physics driver during reactions and get-ups. For deterministic standing melee use the paired clip and game consequence once, bypassing the physical `struck` path. On launch switch once to `body.fall(by, part)` (N·s, convert desired Δv using mass and account for drama). Never simultaneously animate travel with knockback and ragdoll. Resume control on `stood_up`.

**Input gate.** `interface/keys.gd` logs clashes and reads keyboard events only. Build keyboard rows and mouse bindings from one map. Fail tests on nonempty `clashes()` or duplicate physical bindings per state, including InputMap and LMB/wheel. Dispatch each event once. E/F talk or board in interaction state, finish or clinch in combat, separate driving and modal contexts. Enter combat anywhere via strike. C tap and hold share one action. Clear held state on context changes. Test overlapping prompts, focus loss and remaps against rendered caps.

### 3.3 The three disciplines

| Discipline | Forms, by source | Work |
| --- | --- | --- |
| **Boxing** (from the intro) | Baked and ready: `jab`, `cross`, `hook`, `rib`, `rising`, `smash`, `drive`, `parry`, `turn_left`, `turn_right`, `slip_left`, `slip_right`, `block`, `dodge` | Extraction only. Variants that exist solely in the private-fit layer (`backfist`, `overhand`, `short_hook`, `low_cross`, `shovel`) are re-authored as baked poses only if playtests miss them |
| **Muay Thai** (Chú Tám, session 1) | Baked: `kick`, `knee`, `clinch`, `catch_knee`, `elbow`, `shoulder`, `sweep_low`, `spin`, `flying`, `hip_throw`, `palm`, `wrist_palm`. Taught rows exist: `elbow` stuns 1.2 s, `sweep_low` rounds 2.0 m, `hip_throw` sends 6.5 m/s aside (`veil:game/player/fight.gd:80-86`) | Extraction + renaming for the move list (`F → R` plum clinch → knee already is `CLINCH` → `KNEE_STRIKE`, `:48-49`) |
| **Wing Chun** (sessions 2–3) | New — 3.4 | Opus |
| **Street props** | New baked forms: `bat_swing_l`, `bat_swing_r`, `bat_heavy` (overhead), `stick_thrust`, `stick_sweep`. Veil's armed forms (`cut`, `thrust`, `shaft`, `cleave`) are **not** baked clips (F7), so they cannot simply be re-skinned | Opus authors five forms in the same pose format; `kind: "blunt"`. Models: `bat` (`atum:tools/weapons/ROSTER.md:46`; listed "Silent" on rights `:74` — confirm or remake before shipping), staff made in-repo `:53` as the bamboo stick; a broom is a new photo-measured recipe |

Why not Atum's `weapons/blade.gd` for the bat: it swings a weapon relative to a first-person eye with two floating arms (`atum:.../weapons/README.md:246-251`, `hands.gd`), and its poses are estimates (`:295`). Novino is third-person; the whole body must swing. `blade.gd`'s `club` and `pole` timing sets (`swings.json`) are still the reference for swing duration by moment of inertia. Thrown props *are* native: `weapons/thrown.gd`.

### 3.4 Wing Chun move suite — production spec for Claude Opus

**Owner:** Claude Opus. **Lands in:** Atum World `fighting/forms/wing_chun.json` (a martial art is not place data) + receive clips; Novino only says when each is taught (`story/moves.json`). **Bar:** nothing is approved from a still. *"Look at a fight ten pictures a second. Single pictures hide what is wrong with it."* (`veil:docs/GIVING_BACK.md:39`)

#### Workflow (Veil's, made explicit — every step leaves an artefact)

| # | Step | Artefact | Rule |
| --- | --- | --- | --- |
| 1 | **Collect references.** ≥ 3 clips per technique from different practitioners: one side-on, one front, one slow or high-frame-rate | `research/wing_chun/sources.json`: URL, maker, date, licence, fps, what was read | Videos are **reference only**: measured, never downloaded into Git or a build (`atum:AGENTS.md` §2, §6) |
| 2 | **Measure, don't eyeball.** Per clip mark the frames of *load*, *release*, *full extension*, *retract*; per marked frame, wrist, elbow, shoulder, hip, knee, ankle in the image, scaled by that person's shoulder height | `research/wing_chun/<move>.measure.json` with frame numbers and normalised joint positions | "Use the source, do not look at it and then guess" (`atum:AGENTS.md` §2). Where practitioners disagree, record the spread and choose the median |
| 3 | **Write poses.** One row per key instant in Veil's pose space: metres of the male figure, +Y up, +Z facing, +X his left; `hip`, `turn`, `lean`, `twist`, `L`, `R`, `le`, `re`, `lf`, `rf`, `fist`, `nod`, `tilt`, `lt`, `rt` | `forms/wing_chun.json` → `moves.<id> = [seconds, loops, [t, {…}], …]` | Same shape as `veil:people/fight.gd:33-38`. Convert JSON triples to Vector3 before interpolation. Solve depth from calibrated views and measured rig lengths, validate mirrored sides and planted feet. A single projection cannot determine depth |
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
| **Chain punches · Liên Hoàn Quyền** | `wc_chain_l`, `wc_chain_r` | After M4 training, `LLLH` on the same target inside bridge triggers five alternating contacts (`L R L R L`). Steering breaks to a normal switch | Vertical fist, elbows down and in, hands replacing each other along the centreline (the returning hand travels *under* the outgoing one); shoulders square, no hip wind-up; a short advancing step every second punch so the pair drifts backward together | Seed from `centre_left` `[.139,.127,.994]` and `centre_right` `[.157,.135,1.012]` (`veil:people/v25/repertoire.gd:56`): contact 0.12–0.14 s, recovery 0.10–0.12 s → ≈ 4 punches/s as a first readable rate. Harm 12 each (a jab is 22, `fight.gd:55`), so five ≈ one hook + one cross | `feel` `["head", 0.6, "L Hand"/"R Hand", 0.04]`: small bump, **no ripple** on 1–4 (Veil: "No ripple on a standard jab", `COMBAT_FEEL.md:9`). Punch 5: weight 1.5, ripple, drives the target 1.2 m. The five share **one** hit-stop accent — never restart the hold (`veil:game/main.gd:2724`) | `chain_driven`: three short back-steps, guard collapsing, chin tucking; ends in `rock`. Root distance stays within 4 cm of `spacing` through the final contact, before launch (asserted) |
| **Pak Sao / Tan Sao trap & knife-hand chop** | `wc_pak_chop` (outside line), `wc_tan_chop` (inside line) | **C** on the perfect window of the gold ring against a straight hand (`jab`, `cross`, `drive`, `wc_chain_l/r`). Which one plays is chosen by the side the punch comes from (`across` sign) — the same mechanism that already picks `thread_palm` vs `catch_elbow` (`repertoire.gd:220-231`) | *Pak*: lead palm slaps the forearm across and down; the same instant the rear hand chops (fak sao) edge-of-hand to the **collar / shoulder line**. *Tan*: palm-up forearm wedges the punch outward, chop comes through the opened inside line. Simultaneous defence and attack: the chop lands ≤ 2 frames after the slap | Slap at 0.16 s, chop contact 0.19 s, recovery 0.20 s, root distance 0.95 m (near `parry` `[.213,.169,1.099]`, `wrist_palm` `[.233,.199,.969]`). Harm 30; `stuns` 1.4 | `feel` `["side", 1.45, "R Hand", 0.08]`. A "strong counter": directional kick + one rebound + brief zoom + ripple (`COMBAT_FEEL.md:10`) | `arm_slapped` → `reel_left`/`reel_right`: struck arm drops across the body, head turns with the chop. Target is the shoulder line by tone rule — never the throat |
| **Short-bridge elbows · Chỏ Ngắn** | `wc_elbow_in` (kup jarn, over-the-top), `wc_elbow_across` (pai jarn, horizontal) | `LLH` inside *pocket* range plays both elbows | Fist stays by the opposite collar, elbow leads; power from a small waist turn and a sink of the hips, not a step. Second elbow comes from the first's follow-through with no reset | From `elbow` `[.209,.192,.799]` and `short_elbow` `[.219,.198,.834]` (`repertoire.gd:40`): contact 0.17 s and 0.19 s, root distance 0.78 m. Harm 34 each; second `stuns` 1.2 (as `TAUGHT.elbow`, `fight.gd:80`) | `feel` `["head", 1.6, "R Forearm"/"L Forearm", 0.10]`. "A short elbow can carry more weight than a long reaching jab" (`COMBAT_FEEL.md:36`): strong kick, ripple on the second only | `fold` then `buckle`. Spacing check matters most here: at 0.78 m a 3 cm error clips forearm through face |
| **Centreline stop-kick** | `wc_stop_kick` | **R** while sprinting toward an *approaching* foe (`fight.gd` `approaching()` `:1131`) between 1.2 m and 1.9 m. It replaces the heavy only in that state, so the key keeps one meaning: *the heavy answer to what is in front of you* | Low front kick with the heel/sole to the **thigh or hip crease**, supporting knee bent, hands stay up on the centreline, no chamber telegraph; the kicking foot lands forward into range for the next punch | From `stamp` `[.263,.186,1.168]` (`repertoire.gd:57`): contact 0.20 s, recovery 0.19 s, root distance 1.15 m. Harm 20; **interrupts** the wind-up and `stuns` 0.9 | `feel` `["body", 1.3, "R Foot", 0.09]`. Kick tips the view *down-forward*; no ripple (it is a set-up, not a payoff) | `stopped`: run halts, hips fold back over the planted foot, arms windmill once. Tone: aimed at the thigh, never the knee joint |
| **One-Inch Punch · Thốn Kình** | `wc_inch` | **E** with the flow bar full (`FULL := 8`, `fight.gd:92`) at close range including the 0.72 m pocket after the masterclass. It is the Wing Chun finisher of the `finish()` family (`:869`) | Fist already resting 3–8 cm from the sternum; power from the ground: rear heel drives, hips and shoulder snap a few degrees, wrist cocks from fingers-forward to vertical fist at contact. Nearly no visible arm travel — the *body* is the tell. One held beat of stillness before it | Hold 0.12 s (stillness), contact 0.28 s from clip start (0.16 s after release), recovery 0.42 s, root distance 0.72 m. Harm 60; `sends` **9.5 m/s** (the hardest existing is `palm` at 7.5, `fight.gd:82`), `stuns` 2.6 | `feel` `["body", 2.4, "R Hand", 0.14]` — the heaviest in the book (above `spin` 2.3). Finisher treatment: longer lens move, full wave, 205 ms ring, restart prompt waits 0.75 s (`COMBAT_FEEL.md:12`, `:16`); `pulse(…, last = true)` (`main.gd:2726-2729`) | `blasted`: chest caves, feet leave the ground, then `knockback` along the aimed lane (`knockback.gd:82`) into a bench, bush, parked scooter or the next attacker, ending in `reacting` `fall` and a recorded get-up. Steering picks the lane, as for a throw (`COMBAT_FEEL.md:44`) |

Supporting work in the same batch: a Wing Chun guard stance (`wc_guard`: man sao / wu sao, weight 30/70) that the player's idle blends to once Wing Chun is known; `moves.json` rows; the move-list page; three taught drills at Chú Tám's using Veil's `practise()` flow (`fight.gd:780`).

**Acceptance for the Wing Chun batch (all must hold):** (1) every form has steps 1–10 artefacts in the repo or the store; (2) contact time in `beats` equals the baked clip within 1/60 s; (3) at contact the striking limb's end is within 3 cm of the declared zone on a defender of ±6 % height; (4) the chain keeps root distance within 4 cm over five punches against a retreating and a walled-in defender; (5) no ripple on chain punches 1–4, exactly one on the fifth, one on each counter, full wave on `wc_inch`; (6) `wc_inch` launches into each of bench / wall / second attacker / open ground and the body gets up; (7) the 4-on-1 scripted replay logs the same contacts on the same ticks twice (determinism, as Veil's A/B: `COMBAT_FEEL.md:20`); (8) one human has played it live and said so in writing.

### 3.5 Instant arenas

Veil's pattern: user args after `--`, read once at start (`veil:game/main.gd:303-310`), practice saves kept apart (`Saves.apart = "spar_"`, `:2063`), endless by default.

| Launch | Arena | Opponents | Built in |
| --- | --- | --- | --- |
| `tools/godot.sh --path game -- --spar --duel` | Chú Tám's mat | 1 partner, any discipline; `--finish` grants a full bar | M0 (synthetic yard), M1 (shack) |
| `… -- --spar --court` | Sapphire Sports Court (`vinschool court` landmark as the first stand-in) | 4 varsity jocks | M0 |
| `… -- --spar --plaza` | Vincom forecourt (`mall parasol`, `mall pillars corner`) | 6 Hải Âu crew, two with bats | M1 |
| `… -- --spar --pressure` | Crystal Lagoon sand | 16 BQL guards in waves of 4, red unguardable tackles | M1 |

Rules: an arena is a **cut-out** — one anchor, a 40 m disc of town, traffic and walkers at level 0 — so it loads in seconds on 8 GiB. In M0 the same flags run on the engine's synthetic yard with a landmark backdrop only. Add `spar court` to Novino’s `tools/try.sh` before delegating to Atum, whose `try.py` rejects that command. The title screen offers the same four rooms (Veil: `veil:tests/game_practice.gd`).

### 3.6 Free combat anywhere — the offence ladder

No safe zones. Who fights back and what it costs is one data table (`game/data/novino/offence.json`), read by `game/place/heat.gd`, which calls `search.alert(stars, seconds, outfit, chapter)` on `search = Pursuit.new(rules)` (`atum@vre:.../stealth/pursuit.gd:20`). Index observers with `Grid.new(cell_metres)` and `put(id, at)`. Copy `hits[0:count]` after `count = in_radius(at, radius)` before another query. Filter by height and facing, then `Sight.new(first_hit).can_reach(eye, chest, aim, reach, body, shape)` with an observer-excluding ray returning `{}` on miss and exact target shape on self-interception. A witness passes this test; unwitnessed mischief costs nothing.

| Target | Stance & AI | Heat on a witnessed act | Other consequence |
| --- | --- | --- | --- |
| Rival crews (jocks, Hải Âu crew, VinUni flexers, villa clique) | `turns.gd` brawlers; square up in groups; talk trash barks | 0★; **1★ / 45 s** only if a guard sees it or it spills onto a boulevard lane | Pocket change in VND, street cred fact |
| Students | Tough ones join the turn order; nervous ones flee with `"Cô Lan ơi!!"` | **1★ / 45 s** if a prefect or guard is near | Conduct −1 near campus |
| Adult residents | Never join the turn order. Dodge, one comic swing (tote bag, umbrella = a `blunt` prop at harm 4), phone out | **1★ / 60 s** shove; **2★ / 75 s** a landed strike | Conduct warning near campus |
| Parked vehicles & drivers | Owner AI (4.3) | Scooter hop-on **1★ / 45 s**; car pull-out or bat on a car **2★ / 90 s**; third car wrecked in 60 s or ramming a BQL vehicle **3★ / 120 s** | Car alarm; bystanders film |
| BQL guards | Blocks, grabs, baton taps (harm 10, never a knockout blow to the player — "busted" is the fail state) | Instant **2★ / 90 s**; a second guard down → **3★ / 120 s** | Chú Hùng on the megaphone |

Seconds are ESTIMATE; they are the `seconds` argument and tune in data.

**Non-lethality is enforced in one place.** Use a fresh override per actor before its first physics tick, including pooled actors, ejected drivers and load/respawn. Implement `felt(body, blow, part)` and `new_life()` with no lethal fallback. `hit()` alone bypasses `felt`. Route physical blows through `struck` once, including rays on both character and limb layers, deduplicated by body per swing. Test zero `died` signals even above the default car threshold (push/mass >21 m/s), repeated trunk hits and falls while rising. Verify actual `stood_up` with free floor and get-up clips. `game/place/bears.gd` is assigned to every `reacting` body (`body.bears = mine`, `atum:.../reacting/README.md:9`): it clamps what any blow does to *rock → stagger → fall → sit out*, never calls `die`, and converts "down" into the curb-sitting state with a surrender bark. This is a first-slice control (content promise: zero deaths, including by car), with its own test: a 50 km/h `"car"` blow and a 112 J thrown brick to the head both leave the body alive and able to `rise()`.

---

## 4. Vehicles: borrowing, jacking, wrecking — and BQL heat

### 4.1 G-V1 · `ride.take(vehicle)` — any vehicle becomes the player's

Today `ride.setup()` opens one `own` folder and wires one `driver` to it (`atum:.../streets/ride.gd:92-112`). Upstream change (Systems layer, in `streets/ride.gd`):

```gdscript
## Makes a vehicle of the traffic, or one that stands, the player's own. The one he had stays where it is, as a standing car.
func take(v: Dictionary, opts := {}) -> bool     # normalized donor descriptor below
func give_up() -> Dictionary                     # the reverse: own → a standing/loose vehicle; returns it
```

Normalize donors first. A live traffic row has an integer id, `models[v.kind.model].folder` and `Hulls.axles_of(folder, traffic.pose(v))`. Hanoi parked scooters, depot buses and lot cars are rebuilt in `life.gd:_park` as `fleet.standing` rows with separate blockers. Supply stable parking keys, model, axle transform, paint, plate and removal callbacks from the place adapter. Suppress claimed slots across streaming, remove their blocks and traffic reservations, and detach active bus/ambient controllers before they can regenerate a donor.

Make the swap atomic. Reject seated, flying, pending launch, missing assets, invalid or moving targets outside the boarding limit. Preflight the replacement and a safe parked slot for the former own vehicle before releasing either. `car.open(folder, with)` returns void. Refactor Ride's setup to refresh half-size, handle/side, mirrors, view, collision, drive and cabin state. Reuse signal connections once. Use `driver.setup(footing, traffic, drive, size)` then `driver.place(at.origin, at.basis.get_euler().y)`. Remove only live donors with `traffic.remove(v)`. Return the old car as an actual standing row with its blockers. `add_loose` drives back to a lane. On failure keep both owners intact.

Transfer wreck snapshots via fresh id-bound wreck instances (including same-model swaps), rebinding hulls, signals, wear, running gear and cooling. Stock `ride.state()` omits model and livery, and `wrecks.state()` keeps only own. Persist stable vehicle/slot id, folder, paint, plates, parked deltas, occupied state and allowed view alongside them. Rebind the correct model before `ride.restore`, then `wrecks.restore(saved, folder)`. Test save/reload seated, two dented vehicles, a rejected swap and a streamed-out return. Prewarm nearby hulls.

**Exterior-only models.** At P0 only Model Y and VF 3/5/7/8 have cabin binaries. Main setup unconditionally reads `sheet.cabin.eye`. Add a cabinless path for cars, buses and bikes before promising any vehicle. Resolve inherited assets, verify a detailed body or supply one, use `inside: false`, external views, explicit mount points and no cabin/door/dash assumptions. Test VF 9, EC Van, VinBus and Evo200 as well as VF 7.

Drive numbers per model come from each car's `sheet.json` plus a `drive` block (Hanoi already records the VF 7's with sources, `hanoi:game/data/driving.json`); models without published numbers get a labelled ESTIMATE.

### 4.2 G-V2 · the player on two wheels

Bikes already draw, lean and carry riders in traffic on `atum@op:` (1.2). Missing for the player: (a) `ride` accepts an `own` whose sheet has `rider` — no cabin, views `chase`/`wide` only (`VIEWS`, `ride.gd:32`); (b) lean from lateral acceleration, reusing fleet’s lean maths (`atum@op:.../streets/fleet.gd:785–815`) and wheel contact settlement; (c) `people/player.gd` gains `how: "astride"` seated from the sheet's `rider` seat, bars and pegs — worked out from the thing, not recorded, so it fits every scooter (`veil:docs/GIVING_BACK.md:41`); (d) `drive.gd` numbers for a 100–130 kg scooter; (e) a pillion seat (`sheet.pillion`, separate from `rider.hip/grips/feet` on Evo200) for Nam and My. Validate two-wheel steering, ground support, collision and wreck geometry separately. Bypass four-wheel flight assumptions on bikes and implement a scuff/fall path. Falls: "riders who fall" is explicitly not there (`atum:.../streets/README.md`, "Not here") — a hard hit hands the player to `reacting` `fall` and the scooter to `wrecks`; he gets up; the scooter is scuffed.

The opening needs a 30-second playable Evo200 ride, so **G-V2 is on M0's critical path** together with P2. Fallback if it slips: the M0 slice rides in a VF 7 and the scooter ride moves to M1 (recorded as a cut, not hidden).

### 4.3 Hop on, pull out, wreck

| Beat | Wiring |
| --- | --- |
| **Hop onto a parked scooter / into a parked car** | `interface/marks.gd` mark within `ride.arm` (1.1 m, `ride.gd:64`) of any standing vehicle → `ride.take(v)` → `ride.enter(camera)`. `people/player.gd` plays the boarding (`_board()` `:257`) |
| **Pull a driver out** | Only at ≤ 2 m/s (stopped at a light, in a jam, parked up). F at the driver's door: reserve the donor, call `ride.take(v)`, then after success hide its occupant and spawn a matched humanoid actor at a checked exit point → stumble → stands. Fleet visuals may be pooled or absent. **Owner AI** (`game/place/owners.gd`, ≤ 200 lines): yells (bark `owner.yell`), chases on foot for 12 s (ESTIMATE) or 60 m, then stops, phones BQL (+★ per the ladder) and films. If the player gets out within reach the owner takes the vehicle back and drives off — comedy, and a way to shed a star honestly |
| **Bat / brick on a car** | Sync nearby hulls including parked rows and own, connect `wrecks.feel(hulls)` once. Use `Blow.land(Blow.of(at, way, energy, push, "blunt", {"by": player, "on": hit.collider, "shape": hit.shape, "normal": hit.normal}))`. Without `on` there is no receiver. The connection handles placement and `wrecks.hit` once. For throws use `throw(from, way, sheet, exclude, carried, safe)`, `tick(dt, space)`, `path(from, way, sheet, seconds, space, …)`. A bounce does no damage by itself. Read `item.hit` synchronously on `bounced(item, at, speed)`, use incoming normal speed and mass for J and N·s and deduplicate per throw/target. Test real car glass and a non-lethal actor hit |
| **Crash wrecking** | Set `ride.bumps` with a live physics space and `wrecks.living = true` before `wrecks.join(ride)`, configure a Solid instance via `solid.take(town)`, exclude mounted actors from bumps, then `wrecks.sync(ride)` after every ride step. `ride.stuck` is a signal. Replace Hanoi’s automatic rescue handler with player exit and explicit recovery on stall. Measure the actual stall threshold |
| **G-V3 · smoke and stall** | Add `vehicles/steam.gd` and wire cooling. Create `Cooling.new(wreck, Car.ends(car.sheet).x, electric)`, tick `step(dt, speed, load)` once per physics tick and persist across lane/flight handoffs (`shell.mechanics.cooling` on adaptive shell). Apply factor/failure to lane drive too. Emit at transformed `source` from puncture/temperature. Front compression drives leaks. A side scrape is a negative control. `wreck.limits().dead` requires mortal and front depth >0.3 m. Blunt skin dents alone do not guarantee a stall. Add a tested, tunable repeated-hit damage threshold upstream for the scripted bat stall and plume, propagated through living limits, save and repair. Verify EV, bus and no fire |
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

Veil's own multipliers were unseen ×2, hidden ×3, home ×4 (`veil:game/watch/watch.gd:1114-1116`); `village: 6` is new and an ESTIMATE. `level()` drops one star at each equal division of the timer (`pursuit.gd:16-17`) — the "stars fade one by one" the design asks for, with no new code. Each frame: `search.tick(dt, seen, outfit, cover)` where `seen` means a guard has sight **and identifies** the player using `evaluate(outfit, signs, blend)` score plus direct pursuit continuity. Raw visibility of an unrecognized outfit must not refresh the search. While seen, the timer resets to full and ignores cover. Otherwise pass one explicit cooling key (`village`, `home`, `hidden`, `unseen` or `open`).

| ★ | Who comes | Built from | Barks |
| --- | --- | --- | --- |
| 1 | One guard on foot from the nearest post: whistle, jog, tries a collar grab (a red unguardable — dodge with Space) | `fighting/turns.gd` brawler + `walking/wayfinder.gd`; posts in `data/novino/posts.json` | `bql.1.*` — "Này cháu ơi, đứng lại!" |
| 2 | + two guards on electric scooters (M1) or a buggy (M2), who dismount to grab | A second `streets/driver.gd` per pursuit vehicle, re-aimed at the player with `go(point)` once a second (ASSUMPTION — spike **S-1**: several `Driver` instances on one town). Vehicle `as: "car"` for the buggy, `"motorcycle"` for scooters | `bql.2.*` — "Đi chậm con Evo lại!" |
| 3 | + Chú Hùng's lead buggy with megaphone; cone lines and barricades at the next two boulevard junctions ahead of the player | Cones/barriers are `roadside/furniture.gd` things placed at lane points from `streets/network.gd`; they break loose when hit; megaphone = positional voice | `bql.3.*` — "Đề nghị cư dân dừng xe chấp hành nội quy!" |

- **The buggy is a new vehicle** (no such folder in the fleet): an Atum car recipe from photographs (`atum:tools/vehicles`), added to the engine, not the place (`atum:PLAYBOOK.md`, "The other cars on the road"). Until it exists the 2★ vehicle is an Evo200 with a BQL rider — a listed stand-in (D-2).
- **Old Village blind zone.** A polygon `village` in `data/novino/zones.json` sets `cover = "village"` (×6). Enforce an explicit no-buggy route and steering boundary at village entries. Check lane width and access against the actual map. Traffic filtering alone cannot constrain a separately driven pursuit vehicle. Guards on foot give up at the zone edge after 8 s (ESTIMATE). Scooter guards *can* enter: that is the 2★ tension the design wants; if playtests say otherwise, flip one flag.
- **Changing outfit** (S1.02 wardrobe, Vincom): `pursuit.wanted(outfit)` is false for a new outfit, and `evaluate()` drops `recognised` once that description expires — native.
- **Busted.** A grab that holds 1.2 s (ESTIMATE): `interface/curtain.gd` → `search.capture()` (`pursuit.gd:81`) → cutscene `busted_bql` or `busted_school` by zone → fine `mini(fine, trip.cash)` or the 15-second chalkboard/sweeping gag → set down at the office door, gear intact, clock +0.5 h. Never a fail screen, never a reload.
- **Chú Hùng's favour** (M14, side stories): a fact `hung.friend` (set by the side story or M14’s `hung_tea` route) multiplies every `cooling` value by 1.5 and removes the south-gate post — data only.
- **G-H1:** add `state()`/`restore()` to `pursuit.gd` upstream for peak, duration, time left, description timers, outfit and wanted time. Save pursuing actors, vehicle assignments, search targets and offence counters in the place so a save mid-chase resumes honestly; until then heat is cleared on load (documented behaviour, not a silent one).

---

## 5. Bilingual EN/VI & narrative runtime contract

### 5.1 Principles

1. **Single source.** Keep the committed `c3ff36d` contract. Neon authors narrative values inline as `{en, vi}`, including paired lists. Shared UI lives in the two flat `story/loc/ui_{en,vi}.json` maps. No second authoring format.
2. **Live toggle.** `Loc.language` is a setting outside the campaign save. Keep stable ids, inline pairs and arguments until draw time. On `changed` re-resolve HUD, prompts, key rows, open cards, artifacts, active subtitle and queued barks without restarting timers or missions. Test all font weights with Vietnamese combining marks.
3. Resolve `{player}`, `{amount}`, `{fine}`, `{item}`, `{job}`, `{subject}`, `{vehicle}`, `{who}` before key caps. Use the mission default (Phong, also both UI defaults), allow names up to 12 characters with Vietnamese letters, marks and spaces. Replace existing bracketed caps such as `[E]` via the prompt's action id and current bindings. `Line.format_actions(text, keys.cap)` accepts bare action names in braces and passes the entire token to its resolver. Never feed it unresolved variables or `action:use`.

### 5.2 Runtime adapter in `game/place/story.gd`

One Trip owns day, hour and integer VND. One Line owns mission progress, lessons and facts. Keep Veil's mission engine out of the place. Build the following in memory once, bind `ask(words: PackedStringArray) -> bool` and `perform(words: PackedStringArray) -> void`, require successful `line.configure({"stops": stops})`, then initialize or restore. Never reconfigure on language change because configure resets progress.

- For each mission preserve its id, use its title pair as `name`, retain `steps[].id/text/mark` (mark by `place` or `who`), and retain title/why/stinger by id. Start only `m0_eighteen`. Each later stop has `when: ["fact begun.<id>"]` set by the preceding `begin` unlock after presentation. Gate later steps with `when: ["step <mission>/<previous>"]`, never optional `requires` for mandatory steps. Line finishes when all **active** steps are done. Gate the actual gameplay event as well, e.g. require a real ride to the school and the escort vehicle at M15. Allow retry and late arrival.
- Keep `done` as AND. Native `fact X` stays. Convert bare dotted events (class, job, fight, boss, race) to `fact <exact-event>` set by their successful handlers. For the sole `any fact.X fact.Y …` entry at M14/M16, omit `done` and generate `any: [["fact X"], ["fact Y"], …]`. Strip only the leading `fact.`. Latch one route before completion, including exactly one of `finale.broadcast`, `finale.pier_clean`, `finale.deal`. Use `hung_tea` or `tu_decoy` for M14. Test both routes.
- `ask` handles `near <anchor> <metres>`, `heat N` (exact level), `count <id> N` (at least), `artifact <id>` (inspected), `move <id>` (learned) and `talk <id>` (completed). Persist progress instead of relying on one-frame events. Add `hour` and `day` predicates with scheduled activities. Repeatable classes and jobs update counters independently of finished one-shot stops.
- Translate rewards to stop `then` results, e.g. `give cash <integer>`, native `fact X`, `artifact <id>` and queued `begin <id>`. Implement non-native results in `perform`. Acquiring an artifact and inspecting it are separate. Apply its `gives` once on inspection. Supply required items before their conditions, including probation after the opening ride, gate slip at Act I start, flyer on Đức's surrender and invoice at the trunk. Never gate an item on completion of its own step.
- `look()` may advance several stops in one tick. Serialize start scenes, step interactions, end scenes, stinger + card, next begin and epilogue with saved once flags and a pending queue. Suspend evaluation across blocking scenes. Double-press skip and normal finish commit the same transition once. Split opening around the playable ride. `step_entered` is guidance only. `current_stop()` ignores `when`, and `revisit` only restores a previously left-open stop. Filter guidance by availability.
- Save via `interface/keep.gd` with Trip/Line snapshots, player and position, inventory/inspection, counters, conversations, pending transitions, relationship states, ride and wreck data (§4.1) and heat (§4.4 from M1). Test reload before and after rewards, skip, branching and a day late.

### 5.3 Canonical Phase 1 files

`tools/stage_story.py` copies the seven root JSON files and two UI maps byte-for-byte from `story/` into ignored `game/story/` before run, test or export. Reject missing, extra or stale runtime JSON. Use `FileAccess` on explicit `res://story/…` paths, include nested story and fighting JSON in the export preset and test a packaged cold load. `story/director_briefs.md` is production guidance only. Keep all mechanics bindings in `game/data/novino/`, separate from Hanoi's own `life.json`.

| Input | Runtime contract |
| --- | --- |
| `missions.json` | Version 1 object with `default_player_name`, four numeric `acts` and 17 `missions` including the prologue. Use full ids such as `m1_first_bell` and `m2_clock_in`. See §5.2 |
| `dialogues_act1.json` and `dialogues_acts2_to_4.json` | Merge version 1 `scenes` by unique id. Ordered rows have `who,en,vi`. Exception `classes_and_jobs_intro` is a keyed map of pairs. Opus's separate shot data binds scene + line index to framing, timing, blocking and conditional variants. Feed staging resolved lines at presentation time |
| `artifacts.json` | Array by id. Preserve kind, visual, heading, stamp, about, reaction, sign, text and rows as present. Render label/value pairs, chat rows and bilingual ledger columns/cells without flattening |
| `moves.json` | Array by learned id. Preserve `move,keys,teacher,unlock,cost_vnd` and bilingual name/line/coach_tip. `intro` and `after_m2/m3/m4` mean training availability. `L` = LMB, `H` and literal `R` = Heavy, `F` = grab, `C` = counter, `E` = finish. Dispatch `C_perfect`, `H_sprint` and `E_full` only in their declared contexts. Prefer the longest unlocked match on the final input (`LLLH` before `LLH` before `LH`). Map `wc_short_elbows` → in/across, `wc_chain_punches` → alternating l/r, `wc_one_inch` → `wc_inch`, `wc_pak_chop` → pak/tan by side (§3.4). Other move names resolve directly |
| `barks.json` | Nested categories → groups → pairs. Bind BQL events in order to `bql_security.{star_1_spot,star_2_buggy_chase,star_3_chu_hung_megaphone,cooldown_lost,busted_office}`, owner to `combat_barks.vehicle_jack_owner`, jealousy to `romance_jealousy.caught_two`. Event ids in §4 are aliases only. Keep cooldowns in mechanics |
| `regards.json` | Array with fact unlock, schedule, favorite gifts, date spots and four authored levels. Use `Regard.new(rules, state)` per person, with separate min/max, caps, three ordered chapter event ids and actions. Display `chapter()+1`. Call `visit(event, day, progress)` with increasing distinct milestones on separate days. Spend gifts only after nonempty `act(action, day, progress, item)`. On successful flirt/date with a visible second partner within 12 m at level ≥3, play that pair's scene, call `move(-1)` on the witness and set a jealousy fact. Keep a reconciliation action |
| `loc/ui_en.json`, `loc/ui_vi.json` | Flat identical UI key sets, no schema wrapper |

Bind logical scene ids explicitly. `open_eighteen` maps directly. Act start/end pairs map respectively to `act1_start_linh / m4_duc_defeated`, `act2_start_tu / act2_end_tu_ally`, `act3_start_long / m12_long_surrender`, `act4_start_council / m16_khanh_pier` (pier confrontation only). `epilogue` includes `epilogue_bus_east`. Bind `my.hire` → `m2_my_cafe_hire`, `chi.bat` → `m6_chi_bat`. Neon supplies missing lines such as `trang.card`, distinct finale resolutions and conditional photo variants before their gates. A mission stinger is an inline pair, with a separate directed shot. Never substitute an unrelated scene.

### 5.4 Customisation, classes, jobs, wallet

- **Protagonist:** name at first launch (5.1). Appearance = hair set + four clothing slots on the normalized humanoid body (§3.2), recoloured and re-cut with `people/drape.gd` ("garments cut to the body", `atum:PLAYBOOK.md:111`). Honest limit: the public cast today offers one male head and adult clothes (D-1); hair variety needs new cleared assets — Atum PR #24 ("Ten people from pictures… faces and hair") is the upstream route. Outfit id is what `pursuit` remembers, so changing clothes is mechanics, not cosmetics.
- **Classes:** repeatable activities with `kind: "class"` on a recurring bell schedule, e.g. `when: ["hour 7.75-8.75"]`, a 45–60 s mini-game each, a perk as `unlock`. Three attended satisfies probation (a saved attendance count).
- **Jobs:** repeatable activities with `kind: "job"`; pay through `give cash`; tips ×1.25 once English/Art is attended.
- **Wallet:** `trip.cash` only. Cap fines to pocket cash. Give the initial allowance once via the prologue reward. Keep the detailing fee consistent with the written 500,000 VND. G-J1 adds optional currency grouping upstream. Until then format digits in glue and pass numbers without suffixes to UI templates, which already supply units.

### 5.5 `tests/check_story.py` — enforcement

Extend the existing checker in M0. Today it checks UI parity, some bilingual values, player-token parity and selected references. It does **not** prove runtime compatibility. Require valid top-level shapes, unique ids, paired nonempty strings or equal-length paired lists, placeholder parity and known variables, valid versions where present, default-name agreement, valid marks, speakers, event words, branches and progression. Check the whole authored corpus structurally. Gate runtime bindings, scenes, forms and anchors for the playable subset at each milestone, all at M3. Compare loader output to fixtures for M0–M2 and both `any` branches. Test language switching mid-line, non-default name, artifact tables and staged/exported parity. One checker, no parallel schema.

---

## 6. Phased parallel roadmap & acceptance gates

### 6.1 Lanes (mutually exclusive ownership)

| Lane | Owner | Owns (writes) | Never touches |
| --- | --- | --- | --- |
| **N · Words** | Gemini Neon | Canonical `story/**`, all prose, dialogue, UI strings, artifact content, stingers and director briefs | Shot transforms, GDScript, mechanics bindings |
| **O · Motion & picture** | Claude Opus | Atum `fighting/forms/**`, `fighting/eye.gd`, `shock.*`, `streak.gd`; Wing Chun research; Novino `game/ui/**`, wardrobe, HUD, artifact reader; `data/novino/shots/**` for cutscene `cam`/`put`/`go`/`mood`; arenas' look | `story/**`, mission logic, `streets/**` |
| **A · Systems** | Codex Astra | Atum integration branch; `fighting/{freeflow,turns,knockback,book,motions}.gd` extraction; `staging/`; `ride.take`, rider, steam; Novino `engine.py`/locks/tools, `game/main.gd`, `game/place/**`, `data/novino/**` except shot data, tests and runtime story adapter | `story/**`, pose numbers in `forms/**` |

Seams between lanes are the contracts in this document: the host contract (3.2), the forms JSON shape (3.4), the story schemas (5.3), the word lists (5.2). A lane that needs a seam changed says so in its PR; it does not edit the other side.

**Independent checkpoint review (M0–M3).** One fresh non-builder task reviews and directly fixes the whole assembled outcome after focused local verification. For any batch containing foundational/systems work built by Codex Astra, use **Claude Fable** (or a non-building **Claude Opus** for an Astra-only build). For Claude Opus and/or Gemini Neon builds without Astra, use **Codex Astra**. For mixed Astra + Opus batches use Fable. No lane reviews its own work. Record the reviewer, retained verdict, exact fixed head and verification before the ship decision. One targeted follow-up only if the retained result requires it.

Cadence (from the owner's standing rules): lanes report to the coordinating session; one PR per independently mergeable outcome; **engine merges first, the place pins second** (`atum:AGENTS.md` §3); at most one primary cross-family review per assembled outcome plus one targeted follow-up; nothing is "done" until it ran in the built game with checks green on the current head.

### 6.2 Milestone 0 — Vertical slice: playable OCP1 + freeflow yard brawl + scooter/car ride

| Lane | Work | Outcome (PR) |
| --- | --- | --- |
| A | **0.1** Create `origin` for Novino (owner's yes; `anka-ventures-labs`), branch protection. **0.2** Sparsebundle + play tree + `tools/disk.sh` + `tools/godot.sh` (2.4). **0.3** `ocp1.py` + pinned Hanoi bootstrap at **P0**; first frames; `store.py put` of the generated town; *measure and write down the real GiB*. **0.4** Land VRE on main for **P1**, prepare **P2**, integrate after 0.5. **0.5** Extract `fighting/` skeleton with host contract + two-context test (with O). **0.6** `ride.take()`; rider for the player (**G-V1**, **G-V2**). **0.7** `story.gd` (`ask`/`perform`), `loc.gd`, `tests/check_story.py`, staging of story JSON, `bears.gd`, heat with 1★ only | Novino: *bootstrap*; Atum: *integration*, *fighting (boxing)*, *take any vehicle + rider*; Novino: *slice* |
| O | Boxing + Muay Thai forms as data on the Rocketbox rig; `measure.gd` spacing; `eye.gd` + shockwave; HUD v0 and slice-only reward card (flow bar, gold ring, red warning, stars, VND, clock); `--spar --duel` and `--spar --court`; start Wing Chun steps 1–2 (references + measurement) | inside *fighting (boxing)* and *slice* |
| N | Use committed `story/` as-is for `m0_eighteen`, `m1_first_bell`, `m2_clock_in`, UI, barks and artifacts. Fill only confirmed EN/VI gaps in the same shapes. Verify prompt/action parity with O and A | joins *slice* |

**Gate M0 — all true, with evidence in `SESSION_LOG.md`:**

1. From the play tree, in an isolated demo scenario with its own save and temporary lesson grants (campaign sequence stays as authored): start → walk out of Sapphire as a third-person figure → hop on an Evo200 (or, if G-V2 slipped, a VF 7 — stated) → ride to the Vinschool court → 4-on-1 boxing/Muay Thai brawl → 1★ guard → lose him → mission card. One uninterrupted recording.
2. `--spar --court` reaches the first punch in ≤ 15 s from launch on this Mac mini (ESTIMATE target; record the real number).
3. Language toggles mid-brawl; the next prompt and bark are in the other language; `{player}` shows a non-default name.
4. `tests/run.sh` green in Atum for touched parts with **no `SKIP`**; `python3 tests/circles.py` clean; Novino `tests/check_story.py`, `game_ways` (prologue and M1–M2 on fixtures), `game_fight` (bears never dies), `engine.py` and `ocp1.py` checks green.
5. Disk: internal `/` did not lose more than 0.5 GiB to Novino; generated-data size and import-cache size are written into this document's 2.1 table, replacing the estimates.
6. `sh tools/try.sh numbers` on `--middle`: baseline figures recorded. Add a separate instrumented brawl replay for day and night, as the stock numbers script runs its own route.
7. Pass §6.1 independent review (Fable for this mixed slice) on the assembled head.

### 6.3 Milestone 1 — Wing Chun + full GTA offence/BQL + Intro/Act I

| Lane | Work |
| --- | --- |
| O | Wing Chun suite through all 12 steps (3.4) → Atum PR *fighting: wing chun*; five prop forms; `--spar --plaza`, `--pressure`; artifact reader; act and mission cards; name/wardrobe UI; camera direction for `open_eighteen`, `act1_start`, `act1_end` and M1–M4 stingers |
| A | `staging/` extraction → Atum PR; offence ladder + witnesses; owner AI; pull-out; bat/brick on cars; **G-V3** steam; 2★ scooter guards (spike **S-1**), 3★ cones + megaphone; Old Village zone; busted flow; `pursuit` save (**G-H1**); `currency.group` (**G-J1**); playable PE, café shift and inspection handlers needed by M1–M4, opening rider if deferred, mission walker over Act I |
| N | Act I complete in both languages (M1–M4, `act1_*`, three artifacts), all bark groups, Linh and My level 1–2 talks, Chú Tám's three sessions |

**Gate M1:** Opening → Act I finale playable start to finish with no developer keys; the Wing Chun acceptance list (3.4) holds; every row of the offence ladder demonstrated in one recording; 1★→2★→3★→village cooldown→0★ and busted→fine→walk out both recorded; mission walker passes Act I a game-day late; wrecking a VF 7 with a bat ends in steam and a stall, never fire; `bears` test green; pass §6.1 independent review (Fable for mixed Astra/Opus work).

### 6.4 Milestone 2 — Acts II–III + jobs, classes, dates, artifacts

| Lane | Work |
| --- | --- |
| A | Jobs, classes (four mini-games), dates and jealousy on `regard`; VinBus and EC Van as `take()` targets (M7, M15); pursuit driving for Long's VF 9 (M11); disguise words for M10; BQL buggy recipe in Atum; interiors (café, classroom, detention, BQL office, TechnoPark lobby) via `tools/interior`; scooter race (M8) |
| O | Camera direction for `act2_*`, `act3_*`, M5–M12 stingers, four jealousy scenes; phone UI (group chat, job board); paint/sticker customisation at Chú Tám's; TechnoPark night look with the lake star |
| N | Acts II–III; Chi and Trang arcs; five artifacts; side stories; job/class/date dialogue |

**Gate M2:** mission walker passes M0–M12 including off-hours arrivals; each of the four romance arcs reaches chapter 3 (authored level 4) in a scripted test and a jealousy scene fires for each ordered pair; a full in-game day (class → shift → date → brawl → chase) costs no frame over 100 ms in the recorded run; saves round-trip mid-mission, mid-chase and seated in a taken vehicle; pass §6.1 independent review (Fable for mixed Astra/Opus work).

### 6.5 Milestone 3 — Act IV + epilogue + polish & release

Act IV (M13–M16) with the three endings and the conditional epilogue photo via `shutter.gd`; lagoon pier and sand as fighting ground (uneven ground: Veil never rendered finishers there — `veil:SESSION_LOG.md:236-238` — so test it first); barricade gauntlet; teen cast and hair assets replacing stand-ins (owner's yes for anything paid); sound pass; performance pass on `--cheap`/`--middle`/full; `package_mac.py` signed build with every credit; give-back batch and `LESSONS.md` entries; `engine.py landed` true — Novino pins `main`, not a candidate.

**Gate M3:** three endings × epilogue variants walked by test; a fresh machine goes from clone → guarded `engine.py fill` → named `store.py get` and `check` with accessible store → stage story → play with no rebuild; credits list every model, recording and font with licence; no stand-in left unlisted; §6.1 independent review passed for the actual builders and owner's playable review recorded (`atum:PLAYBOOK.md` §4.5); release only on the owner's yes (`atum:AGENTS.md` §6).

### 6.6 Dependency spine (what blocks what)

```text
0.1 origin (owner authorization) → PR handoff. Local lightweight work can start now.
0.2 guards + bootstrap commit → 0.3 Hanoi P0 fill, boot, pack and measure
VRE landed → P1 yard + rig proof → 0.5 fighting
P0 compatibility proof + P1 → 0.4 P2 merge → 0.6 take + rider → test both places
Landed combined engine → Novino re-pin, rebuild, verify → 0.7 real slice → M0 review
Story fixtures, validator and staging start now. Live 1★ needs VRE in the M0 pin.
M0 VF 7 fallback defers only rider acceptance to M1. Opening and Act I require G-V2.
M1 staging + PE, shift, artifacts and throws precede Act I gate. M2 expands activities.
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
| R8 | Phase 1 ids differ from engine ids | High / high | Astra tests explicit §5 bindings. Neon retains canonical content |

### 7.2 Stand-in debts (listed, per `atum:AGENTS.md` §2)

- **D-1** Protagonist and classmates are adult Rocketbox bodies in recoloured adult clothes. Needs: teen-proportioned cast, Vinschool uniform from photographs, hair variety.
- **D-2** BQL buggy is an Evo200 with a guard until the buggy recipe exists.
- **D-3** `vinschool court` landmark stands in for the Sapphire Sports Court until that court is measured.
- **D-4** Every timing marked ESTIMATE in 3.4, 3.6 and 4.4.
- **D-5** Interiors are absent; the opening's flat is a stage set until `tools/interior` plans exist.

### 7.3 Safeguards built in the first slice (never deferred)

Disk preflight (2.4) · `bears` non-lethality (3.6) · practice saves kept apart from the campaign (3.5) · `engine.py`/`ocp1.py` edit detection · `tests/check_story.py` · no private-study file in the repo (1.5; a CI grep for `people/v25` paths) · streaming only over Tailscale.

### 7.4 Safeguards deliberately deferred (with trigger)

Symlinked heavy folders (when two play trees are really needed) · heat persistence (M1) · a general `interface/paper.gd` (second modern-day game) · the v25 procedural solver (owner's rights decision) · browser export (after M3) · a general "pin a place" tool in Atum (second use of `ocp1.py`).

---

## 8. Decisions taken without asking, and why

| Decision | Alternatives rejected | Reason |
| --- | --- | --- |
| `journey/line.gd` + `trip.gd` are the only mission/clock/wallet engines | Port Veil's `story.gd`/`missions.gd` | Native first; the Veil pair is the ancestor of what is already shared and tested in two domains |
| Baked-pose combat path first; v25 solver later and only with a rights yes | Take `people/v25` whole | Private-use notice; use only cleared baked poses and fresh measurements |
| Wing Chun forms live in Atum, taught-when lives in Novino | Keep moves in the place | A martial art is not place data; a second game gets it for free |
| Integration branch merging `main` into `feat/ocean-park` | Pin `b4833ce` and back-port; pin `main` and re-import the fleet | Both rejected options copy a system into a place |
| Pinned import of `hanoi/` | Submodule or build-time fetch of Wanderlust | 31 MB vs a 7.6 GB personal-owner repo; reproducible by hash |
| One play tree on an external APFS sparsebundle | Per-lane full builds; symlink farms | The only layout that fits the disk today with no unverified behaviour |
| Authored reactions standing, `reacting` physics off the feet | All-physical or all-authored | Counters need determinism; falls and get-ups are already recorded and physical |
| Props re-authored as third-person blunt forms | Atum `weapons/blade.gd` | That module swings first-person arms |
| Old Village cooldown via traffic width + a zone multiplier | Invisible walls for guards | Uses what the map and traffic already know; nobody gets stuck |
| Do not extract Veil's watch | Extract 2,500 lines | `stealth/pursuit.gd` already holds the general part |

## 9. Original planning handoff (historical)

- **Branch:** `t3/fable-novino-architecture-foundation` (local only — this repository has no remote).
- **Changed:** this file only. No code, no build, no Godot run, no test.
- **Upstream repositories:** read-only throughout, with one exception to report: the first trial `git merge-tree --write-tree` in `/Users/nmmacmini/anka-world` wrote unreferenced loose objects into that repository's object store (no ref, index or working-tree change; `git gc` removes them). The repeat run used a scratch object directory.
- **Rule departures in this session, for the record:** besides the object-store write above, one read-only scan of Veil's move tables was run by piping a heredoc into `python3` (no file was written). Three small scratch items were left in `/tmp` (`novino_merge.txt`, `novino_both.txt`, empty `novino_scratch_objects/`) rather than removed.
- **Disk at hand-off:** `/` read 8.6 GiB free at the start of the session, 4.7 GiB at its lowest and 5.3 GiB at commit time — it moves by gigabytes without this work touching it. Treat 2.1's budget as optimistic and do 0.2 first.
- **Not verified by running anything:** every ASSUMPTION and ESTIMATE above; that `engine.py candidate` accepts an integration branch as described; that Hanoi's build fits the 2.1 budget; Godot behaviour on the external volume.
- **Next after review:** 0.1 (create `origin`) and 0.2 (disk) before any other lane writes a heavy byte.

## 10. Single-pass review checkpoint · Codex Astra

Reviewed the assembled plan at `c01226f` against Phase 1 and the pinned upstream revisions. Corrected the boot and integration order, external storage and pack safeguards, actor and vehicle handoffs, non-lethal hit path, story adapter and independent review gates. Kept upstream repositories and story files read-only.

Static evidence: all 1,202 Hanoi engine lock hashes match the Atum pin, tracked engine files match their lock, and the proposed Things edges pass an in-memory cycle/layer check. `python3 tests/check_story.py` passes on the original corpus. The Godot integration, actual merge, disk attachment, cache budget and runtime gates remain implementation work. No Novino remote was configured during this review.
