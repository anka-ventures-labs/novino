# Browser saves can be lost on close or reload

Godot 4.7.2's single-threaded Web export mounts `user://` with Emscripten `IDBFS` without `autoPersist`. Writing a save through `addons/anka_world/interface/keep.gd` only updates MEMFS in RAM; IndexedDB syncing waits for a later `main_loop_iterate()`, runs across several asynchronous IndexedDB callbacks, and `GodotFS.sync()` drops any second request while one is in flight (`Already syncing!`).

## Failing case
`tests/web_saves.mjs --mode raw` runs unmodified `addons/anka_world/interface/keep.gd` in a tiny Godot 4.7.2 Web export in Chrome and reloads after 0, 50, 200, 500 and 2000 ms:
- Idle page (4 KB save): 2/4 reloads at 0 ms revert to an older save.
- Busy page (80 ms/frame CPU load, 220 KB save): 4/4 missing at 0 ms, 4/4 missing at 50 ms, 3/4 older at 200 ms, 3/4 older at 500 ms, and 1/4 older even at 2000 ms.
- `pagehide`-only autosaves: 5/5 missing (100% lost).
- Busy deletes: 6/6 resurrected on reload.

## Wished for
1. In `tools/play/web/pack.mjs`, patch Godot 4.7.2's `GodotFS.sync()` so a second call while syncing queues one follow-up sync instead of logging `Already syncing!` and dropping writes, and expose `window.atumSyncFS = () => GodotFS.sync()` so games can start an IndexedDB flush immediately and track completion or errors. `08-browser-saves.patch` applies cleanly to `0191d3ab`.
2. Fold the synchronous `localStorage` mirror + deletion tombstone + reconciliation of `game/place/keep_web.gd` into `addons/anka_world/interface/keep.gd` on Web while keeping `ATUMKEEP` checksum, version (`NEWER`), and `_shut` guards unchanged.

## Workaround in Novino
`game/place/keep_web.gd` (instantiated only on Web via `game/web.gd:make_keep()`) mirrors the verified `ATUMKEEP` bytes synchronously to `localStorage`, records deletion tombstones on `erase()`, reconciles only newer valid bytes on boot, triggers immediate IDBFS flushes with completion/error tracking (using `window.atumSyncFS` when present and falling back to `JavaScriptBridge.force_fs_sync()` + IDB transaction observation), and returns `STORAGE_BLOCKED` if both browser stores refuse writes. Desktop is untouched. Verified by `tests/web_saves.mjs --mode fixed` (51/51 reloads ok, 0 missing, 0 older, 6/6 busy deletes kept).
