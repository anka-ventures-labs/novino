# Allow desktop builds to opt into `shelf.js` IndexedDB disk-backed packs

## Symptom
`tools/play/web/shelf.js` returns immediately unless `window.atumMobile` is truthy (`if (!window.atumMobile) return`). On desktop browsers, `index.pck` and mounted volumes therefore stay fully resident in Emscripten MEMFS (JS heap), even on low-RAM laptops or large open-world games where IndexedDB-backed piece reads (`shelf.book`) with an 80 MB LRU budget (`opts.shelfRoom`) would cut JS heap further.

## Failing case
Set `window.atumWeb = { shelf: true }` on a desktop browser (fine pointer, `atumMobile === false`) and inspect `window.atumShelf`: it is `undefined`.

## Cause and fix
`11-shelf-desktop-optin.patch` (based on `origin/integrate/fifth-round`, `2039bec4`) changes the guard in `tools/play/web/shelf.js` from `if (!window.atumMobile) return` to `if (!window.atumMobile && !opts.shelf) return`, keeping the default off on desktop while allowing games to opt into disk-backed packs without forcing mobile touch/orientation/DPR overrides.

## Workaround in Novino
Novino uses `steady.js` Cache Storage (`atum-pck-v-<hash>`) + `publish.mjs --shared` on desktop (giving 0 large wire transfers on second visit and single-copy MEMFS via `own.mjs` / pre-sized `/tmp/atum-<id>.pck` with one-shot eviction for `lobby` and `guests`), and `shelf.js` automatically on `--mobile` builds.
