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

### Active Lanes
- **Planning (Fable → Astra):**
  - `novino-arch-plan-fable-r1` (`claude-fable-5-2`, `effort: high`, worktree, `taskId`: `node:delegated-task:command%3Amcp%3Ab32cdd63-84d2-4a8b-93a0-de395515013e%3Adelegate-task%3Anovino-arch-plan-fable-r1`) — running in background to author `docs/ARCHITECTURE_PLAN.md`. Next upon completion: single-pass `gpt-6.3-astra` plan review-and-fix.
- **Writing (Gemini Neon, local):**
  - Completed and validated Phase 1 bilingual `story/` data (`missions.json`, `moves.json`, `artifacts.json`, `barks.json`, `regards.json`, `dialogues_act1.json`, `dialogues_acts2_to_4.json`, `loc/ui_en.json`, `loc/ui_vi.json`, `director_briefs.md`) + `tests/check_story.py`.
