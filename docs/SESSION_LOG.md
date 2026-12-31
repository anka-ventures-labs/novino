# Novino · Session Log

## 2026-12-31 · Kickoff & Story Lock (UTC+07:00)

### Telemetry & Environment Snapshot (2026-12-31 12:38 ICT / 05:38 UTC)
- **Source:** `~/.t3/caches/{codex,claudeAgent,antigravity}.json` + live `orchestrator_capabilities`.
- **Codex (`codex`):** `gpt-6.3-astra` ready — Weekly 26% used (74% remaining), resets `2027-01-06T01:48:12Z`. Reset credits: 0.
- **Claude (`claudeAgent`):** `claude-fable-5-2` ready — Fable weekly 61% used (39% remaining), resets `2027-01-02T01:00:00Z`; `claude-opus-5-6` ready — Weekly 50% used (50% remaining), resets `2027-01-02T01:00:00Z`.
- **Antigravity (`antigravity`):** `gemini-4-neon` ready — 5h 9.0% used, weekly 18.3% used; separate 3P pool `3p-5h` 0% used, `3p-weekly` 24.0% used.
- **Host disk warning:** MacBook Air `/` has **8.5 GiB free** (228 GiB total). All architecture & build lanes must keep disk footprint lean and avoid duplicating multi-GB asset caches.

### Decisions Locked with Owner
1. **Story Bible & 16-Mission Line:** Written in `docs/STORY.md` and `docs/MISSIONS_AND_MECHANICS.md` — 4-Act *"10 Days to Graduation"* arc in Vinhomes Ocean Park 1, customizable male protagonist defaulting to **Phong** (18), full bilingual EN/VI, zero blood/blade/felony, Vinhomes Security (BQL) heat system, OCP 2 & 3 summer teaser.
2. **Combat Highlight:** Chú Tám is a former Boxing / Muay Thai / Wing Chun multi-discipline champion. Reuse Veil's boxing & kicks/Muay Thai freeflow; Claude Opus models Wing Chun moves (rapid chain punches, chops, traps, short elbows, one-inch punch) from real reference videos using Veil's exact workflow.
3. **Minimal Gating + GTA Freedom:** Open entire OCP1 sandbox, free street combat against anyone (with varying offense tiers), and VinFast scooter/car borrowing & wrecking right after brief intro lessons.
4. **Role Split:** Gemini Neon owns all writing/dialogues/bilingual EN/VI strings/artifacts/cutscene scripts; Claude Opus & Codex Astra own visuals, Wing Chun & mechanics wiring, and world building.

### Completed Planning & Phase 1 Writing
- **Public GitHub Repo Created:** `https://github.com/anka-ventures-labs/novino` (`LICENSE` public-source all-rights-reserved, `.gitignore`, `README.md` pushed at `3f37acc`).
- **Architecture Plan (Fable → Astra, SHIPPED):**
  - `novino-arch-plan-fable-r1` (`claude-fable-5-2`, commit `029d826`) authored `docs/ARCHITECTURE_PLAN.md`.
  - `novino-arch-plan-astra-review-r1` (`gpt-6.3-astra`, commit `abbf87f`, merged fast-forward onto `main`) completed single-pass adversarial review-and-fix with `VERDICT: SHIP abbf87f7ba0df8eb2e0c0e7ed79c0ddd3fc98f8b`.
  - Static checks verified: all 1,202 Hanoi engine hashes match Atum pin, proposed `fighting/` & `staging/` edges pass layer/cycle check, `python3 tests/check_story.py` green, inline bilingual `story/` confirmed as canonical contract, independent cross-family review matrix fixed across M0–M3.
- **Human Cast Policy Confirmed (Owner, 2026-12-31):** Pick human characters from existing Atum World public Rocketbox / `walkers_summer` / `players/pm` assets + optional `ATUM_HUMANS` / V32 local overlay (matching Hanoi `origin/feat/ocean-park` & Veil `docs/ATUM_V32.md`).
- **Writing (Gemini Neon, local):**
  - Completed and validated Phase 1 bilingual `story/` data (`missions.json`, `moves.json`, `artifacts.json`, `barks.json`, `regards.json`, `dialogues_act1.json`, `dialogues_acts2_to_4.json` including M9 `trang.card`, all 3 Act IV finale branches, and all 6 conditional epilogue photo variants, `loc/ui_en.json`, `loc/ui_vi.json`, `director_briefs.md`) + `tests/check_story.py`.

### Mandatory 90-Minute Rolling Sweep
- **Schedule ID:** `scheduled-task:command:mcp:b32cdd63-84d2-4a8b-93a0-de395515013e:schedule-task:novino-90m-rolling-sweep`
- **Bound Thread:** `16f72bde-5a82-4374-a899-1bf7f8cdf8da` (`everyMs: 5400000`, `sendMode: queue`)
- **Created:** `2026-12-31 13:44:39 ICT` (`2026-12-31T06:44:39Z`)
- **Next Sweep:** `2026-12-31 15:14:39 ICT` (`2026-12-31T08:14:39Z`)

### External Build Volume (Option A Activated after Option B SSD Audit)
- Internal `/System/Volumes/Data`: 2.7 GiB free (`197 GiB` used across active apps/repos/DBs; safe >3d regenerable caches < 2 GiB).
- External APFS sparsebundle created & mounted: `/Volumes/NovinoBuild` (`64 GiB` free, backed by `/Volumes/My Book/mac-mini-rolling-offload/novino/novino.sparsebundle`), store dir `/Volumes/My Book/mac-mini-rolling-offload/novino/store`.

### Active & Recently Merged Milestone 0 Lanes
- **Merged locally on `main` (`ecc7df2`, `af5c87f`):** `novino-m0-bootstrap-astra-r1` & `novino-m0-playtree-boot-astra-r1` (`gpt-6.3-astra`) — `tools/disk.sh`, `tools/godot.sh`, `tools/ocp1.py` + `ocp1.lock.json` (164 Hanoi files), `tools/stage_story.py`, `tests/check_story.py`, `.github/workflows/ci.yml`, incomplete-build detection fix in `tools/try.sh`, `docs/BOOTSTRAP.md`.
- **Merged locally on `main` (`de02dacf`):** `novino-m0-runtime-core-astra-r1` (`gpt-6.3-astra`) — `game/place/loc.gd`, `game/place/bears.gd` (0 deaths / 4 recoveries), `game/data/novino/*.json` (39 anchors, 20 cast w/ `ATUM_HUMANS`, 7 districts, 6 posts), headless Godot tests, `docs/RUNTIME_CORE.md`.
- **Merged locally on `main` (`d08fec9`):** `novino-m0-ui-opus-r1` (`claude-opus-5-6`) — `game/ui/{hud,menu,card,artifact,kit,picture}.gd`, `tests/test_ui.gd` (`UI OK`), `docs/UI_DRAFT.md` + Neon added `settings.*` & `speaker.*` bilingual EN/VI keys.
- **Merged locally on `main` (`f9a340c`):** `novino-m0-wingchun-opus-r1` (`claude-opus-5-6`) — Wing Chun Steps 1–3 (`research/wing_chun/sources.json` 21 real videos, 6 `.measure.json` + tracks + `reduce.py`, `wing_chun.json` 13 moves, `verify_poses.py` 3,438/3,438 PASS + 17/17 selftest, `docs/WING_CHUN_SPEC.md`). Baking notes for Step 4: add wrist roll, bake at 60 fps, One-Inch blend ≤ 0.05 s.
- **Running:** `novino-m0-playtree-boot-astra-r2` (`gpt-6.3-astra`, `reasoningEffort: high`, worktree) — resuming M0.3 `/Volumes/NovinoBuild/play` Ocean Park 1 build, GPU `numbers middle` benchmark, and `store.py` packs.
- **Running:** `novino-p1-fighting-astra-r1` (`gpt-6.3-astra`, `reasoningEffort: high`, worktree) — P1 Atum World `feat/fighting` extraction on `/Volumes/NovinoBuild/atum-fighting` (already implemented; running headless `tests/anka_fighting.gd`).

### Next Queue (Milestone 0)
1. Integrate Opus (`novino-m0-wingchun-opus-r1`) + Astra A2 (`novino-m0-runtime-core-astra-r1`) as they finish.
2. Run batched single-pass cross-family **Fable** checkpoint review-and-fix on the assembled M0 bootstrap + runtime core + Wing Chun research batch, then push to `origin/main` and verify green public Linux CI.
3. Once `/` headroom recovers above 3 GiB (or verified safe), initialize `/Volumes/NovinoBuild/play` (`engine.py fill`, `tools/try.sh numbers`, `store.py put`) and start Atum World `feat/veil-reusable-engines` landing + `feat/fighting` extraction + `integrate/ocean-park` P2 merge.
