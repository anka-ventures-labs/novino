# `data/pictures/` duplicates raw sources on Web and cannot drop them cleanly

## Symptom
In Novino's browser export (`gl_compatibility` / WebGL 2), shipping `data/pictures/*.bin` alongside the original WebP/JPEG/scan textures sends **every environment texture twice**:
- `data/pictures/` contains 64 Zstd-compressed BC7 (`format=22`) `.bin` files + `packed.json`: **99.72 MB raw / 99.66 MB Brotli** (incompressible on the wire).
- The 129 raw source textures that feed them total only **32.91 MB raw**.
- Keeping both costs 100 MB of wire download and 100 MB of MEMFS RAM, making a ~100 MB first visit impossible.

## Why raw sources could not simply be dropped
Even when `OS.has_feature("bptc")` is true, stripping the raw sources while keeping `data/pictures/` fails today in two ways:
1. `addons/anka_world/pictures.gd:_name()` calls `FileAccess.get_md5(path)` on every source path; when the source file is absent it returns `""`, changing the cache hash so the `.bin` file in `data/pictures/` is never found — even though `data/pictures/packed.json` already records `"from": { path: md5 }`.
2. Callers (`paving/paving.gd:83,115`, `planting/grove.gd:65`, `finish/finish.gd:94`, `fronts/fronts.gd:447`) probe source files via `FileAccess.file_exists()` / `DirAccess.get_files_at()`, and `paving.gd` decodes raw `.scan.bin` pixels for `_even()` on ground rows with `grain > 0`.
3. Even if raw sources were stripped, 57 live BC7 `.bin` files alone still weigh **82.37 MB Brotli** — over 2.5x larger on the wire than the 32.91 MB WebP/JPEG sources (and non-BPTC GPUs still need raw fallback).

## Cause and fix
`10-pictures-web-wire-size.patch` (based on `origin/integrate/fifth-round`, `2039bec4`) adds a fallback in `addons/anka_world/pictures.gd` so `_name()` reads recorded MD5s from `data/pictures/packed.json` when a source file is absent from the exported pack (and caches the `packed.json` table once). A follow-up in Atum World could also expose `Pictures.source_exists(path)` and optionally encode Web-targeted `data/pictures/` with BasisU/UASTC or ETC2/BC7 supercompression so browser builds can save GPU VRAM without paying ~100 MB over the wire.

## Workaround in Novino
`tools/web_volumes.json` strips `data/pictures/` from the disposable Web `$STAGE` before export (while keeping desktop Forward+ untouched). `Pictures._read()` already returns `[]` cleanly when `res://data/pictures` is absent, falling back to the 32.91 MB raw WebP/JPEG sources (saving ~100 MB Brotli and ~100 MB MEMFS).
