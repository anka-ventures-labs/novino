extends RefCounted
## Everything by which the browser (Web / WebGL 2 / Compatibility) differs from desktop Forward+.
## Keep every browser or simple-renderer decision behind this file so Forward+ stays untouched.

const Simple := preload("res://addons/anka_world/display/simple.gd")
const Keep := preload("res://addons/anka_world/interface/keep.gd")
const KeepWeb := preload("res://place/keep_web.gd")
const Altered := preload("res://place/altered.gd")
const VehicleFolder := preload("res://addons/anka_world/vehicles/folder.gd")
const _GLYPH_FALLBACKS := {"◀": "<", "▶": ">", "↔": "—", "★": "*"}
const _VOL_PREFIX := "/tmp/atum-"
const _LOBBY_AT := Vector3(-614.53, 0.0, 622.295)
const _DEFAULT_ORDER := [
	"cast_act1",
	"town_south",
	"guests",
	"cast_street",
	"lobby",
	"town_north",
	"cars_story",
	"bikes",
	"cast_act2",
	"cast_act3",
	"cars_veryfast",
	"cars_other",
]
const _VOL_ROLES := {
	"cast_act1": ["linh", "chu_tam", "varsity_jock", "haiau_rider", "vinuni_bro", "student", "bql_guard", "adult_resident", "villa_prefect"],
	"cast_act2": ["my", "chi", "tu"],
	"cast_act3": ["trang", "long"],
}
const _VEHICLE_VOLUMES := {
	"veryfast_7": "cars_story",
	"veryfast_9": "cars_story",
	"veryfast_ecvan": "cars_story",
	"veryfast_bus": "cars_story",
	"veryfast_3": "cars_veryfast",
	"veryfast_5": "cars_veryfast",
	"veryfast_6": "cars_veryfast",
	"veryfast_8": "cars_veryfast",
	"veryfast_34": "cars_veryfast",
	"veryfast_34_taxi": "cars_veryfast",
	"veryfast_herio": "cars_veryfast",
	"veryfast_limo": "cars_veryfast",
	"veryfast_limo_taxi": "cars_veryfast",
	"veryfast_minio": "cars_veryfast",
	"veryfast_minio_taxi": "cars_veryfast",
	"hypeday_i10": "cars_other",
	"cya_sunrise": "cars_other",
	"zoomda_z5": "cars_other",
	"rollota_velo": "cars_other",
	"honkda_blur": "bikes",
	"honkda_surf": "bikes",
	"veryfast_grand": "bikes",
	"veryfast_k": "bikes",
	"veryfast_t": "bikes",
	"veryfast_v": "bikes",
}
const _ACT_VOLUMES := {
	1: ["cast_act1"],
	2: ["cast_act1", "cast_act2", "cars_story"],
	3: ["cast_act1", "cast_act2", "cast_act3", "cars_story", "town_south", "lobby"],
	4: ["cast_act1", "cast_act2", "cast_act3", "cars_story", "town_south", "town_north"],
}
const _SCENE_VOLUMES := {
	"open_eighteen": [],
	"act1_start_linh": ["cast_act1"],
	"m1_chu_tam_meet": ["cast_act1", "town_south"],
	"m2_my_cafe_hire": ["cast_act2"],
	"chu_tam_wingchun_unlock": ["cast_act1", "town_south"],
	"m4_duc_showdown": ["cast_act1"],
	"act2_start_tu": ["cast_act1", "cast_act2"],
	"m6_chi_bat": ["cast_act2", "cars_story"],
	"act2_end_tu_ally": ["cast_act2"],
	"act3_start_long": ["cast_act1", "cast_act2", "cast_act3", "cars_story"],
	"m9_trang_card": ["cast_act3"],
	"m12_long_surrender": ["cast_act1", "cast_act3", "cars_story", "town_south"],
	"act3_end_khanh_panic": ["cast_act1", "town_north"],
	"act4_start_council": ["cast_act1", "cast_act2", "cast_act3"],
	"m16_khanh_pier": ["cast_act1", "cast_act2", "cast_act3"],
	"m16_finale_broadcast": ["cast_act1", "cast_act2", "cast_act3"],
	"m16_finale_pier_clean": ["cast_act1", "cast_act2", "cast_act3"],
	"m16_finale_deal": ["cast_act1", "cast_act2", "cast_act3"],
	"epilogue_bus_east": ["cast_act1", "cast_act2", "cast_act3", "cars_story"],
	"epilogue_vignettes": ["cast_act1", "cast_act2", "cast_act3"],
	"busted_bql": ["cast_act1"],
	"busted_school": ["cast_act1"],
}
const _STEP_VOLUMES := {
	"meet_chu_tam": ["cast_act1", "town_south"],
	"chase_snitch": ["cast_act1"],
	"brawl_s1": ["cast_act1"],
	"pe_class": ["cast_act1"],
	"barista_shift": ["cast_act2"],
	"clear_bridge": ["cast_act1", "cast_act2"],
	"getaway_vf7": ["cast_act1", "cast_act2", "cars_story"],
	"deliver_village": ["cast_act1", "cast_act2", "cars_story", "town_south", "town_north"],
	"race_tu": ["cast_act2", "bikes"],
	"escort_van": ["cast_act1", "cast_act2", "cast_act3", "cars_story", "town_south"],
	"swap_usb": ["cast_act1", "cast_act3", "cast_street", "town_south", "lobby"],
	"exit_plaza": ["cast_act1", "cast_act3", "cast_street", "town_south", "lobby"],
	"chase_vf9": ["cast_act1", "cast_act3", "cars_story", "town_south"],
	"brawl_fountain": ["cast_act1", "cast_act3", "cars_story", "town_south"],
	"wreck_vf9": ["cast_act1", "cast_act3", "cars_story", "town_south"],
}

static var _browser := OS.has_feature("web")
static var _simple := RenderingServer.get_current_rendering_method() == "gl_compatibility"
static var _hide_cb: Variant = null
static var _vis_cb: Variant = null
static var _last_hide_ms := -10000
static var _boot_marks := {}
static var _harness_cbs: Array = []
static var _main: Node = null
static var _saved_glass := []
static var _skip_mat: ShaderMaterial = null
static var _harness_want := -1

# --- browser volume streaming & MEMFS lifecycle ---
static var _vol_ready := false
static var _vol_available := {}        # id -> total byte size
static var _vol_mounted := {}          # id -> true (currently mounted or already consumed)
static var _vol_evicted := {}          # id -> true (one-shot MEMFS file truncated & removed)
static var _vol_writers := {}          # id -> { file, path, total, offset, piece_off, piece_len, piece_idx, piece_count }
static var _vol_memfs_bytes := {}      # id -> bytes currently in MEMFS
static var _vol_js: JavaScriptObject = null
static var _ready_msec := 0
static var _prefetch_clock := 0.0
static var _deferred_town := {}        # vol_id -> { town_node, rows: Dictionary }
static var _deferred_visitors := {}    # { visitors, rows, folder, footing, library, done }
static var _pending_save_ride := {}
static var _pending_save_trip := {}
static var _pending_save_at := Vector3.INF
static var _pending_save_vols: Array = []
static var _curtain_waiting := false
static var _last_step_checked := ""
static var _harness_busy := false


## True when running inside a web browser export.
static func in_browser() -> bool:
	return _browser


## True when using Godot's Compatibility (WebGL 2 / OpenGL ES 3) renderer.
static func simple() -> bool:
	return _simple


## True when background worker threads really run off the main thread.
## Our Web export is single-threaded, so WorkerThreadPool tasks would block the main thread.
static func threaded() -> bool:
	return not _browser


## Desktop apps can quit to the OS; a browser tab stays open.
static func can_quit() -> bool:
	return not _browser


## True when the game should begin in touch mode (native mobile, phone/tablet browser, or mobile web build).
static func starts_with_touch() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"): return true
	if not _browser: return false
	if DisplayServer.is_touchscreen_available() and bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches", true)): return true
	return bool(JavaScriptBridge.eval("Boolean(window.atumMobile || window.novinoMobile)", true))


## Convert a runtime-authored spatial/sky shader for Compatibility; no-op in Forward+.
static func adapt_shader(code: String) -> String:
	return Simple.adapt(code) if _simple else code


## Apply text replacements to a shader that may already have been turned by display/simple_files.gd.
## Returns "" if any target fails to match, so callers can warn and keep the original shader.
static func patch_shader(code: String, pairs: Array) -> String:
	if not _simple:
		for pair in pairs:
			if not code.contains(pair[0]): return ""
			code = code.replace(pair[0], pair[1])
		return code
	# Workaround for upstream addons/anka_world/planting/lawn.gdshaderinc using textureQueryLod in WebGL 2.
	if code.contains("textureQueryLod(turf, place).x"):
		if not code.contains("smaller.gdshaderinc"):
			code = "#include \"res://addons/anka_world/smaller.gdshaderinc\"\n" + code
		code = code.replace("textureQueryLod(turf, place).x", "ANKA_SMALLER(turf, place)")
	var turned := code.contains(Simple.HELP)
	var pictures: Array = Simple._marked(code, true) if turned else []
	var colours: Array = Simple._marked(code, false) if turned else []
	for pair in pairs:
		var target: String = pair[0]
		var replacement: String = pair[1]
		if code.contains(target):
			code = code.replace(target, _adapt_snippet(replacement, pictures, colours) if turned else replacement)
			continue
		if not turned: return ""
		var adapted_target := _adapt_snippet(target, pictures, colours)
		if code.contains(adapted_target):
			code = code.replace(adapted_target, _adapt_snippet(replacement, pictures, colours))
			continue
		# Handle partial call targets such as "\tvec4 leaf = texture(map, UV, " whose call was wrapped in anka_to_light(...) by an earlier pass.
		var prefix_target := _adapt_prefix(target, pictures)
		if prefix_target != target and code.contains(prefix_target):
			code = code.replace(prefix_target, _adapt_snippet(replacement, pictures, colours))
			continue
		return ""
	if turned and code.contains("ALBEDO = anka_to_screen(ALBEDO);") and not code.contains("EMISSION = anka_to_screen(EMISSION);") and code.contains("EMISSION"):
		code = code.replace("ALBEDO = anka_to_screen(ALBEDO);", "ALBEDO = anka_to_screen(ALBEDO); EMISSION = anka_to_screen(EMISSION);")
	return code


## Workaround for engine wish 09 (docs/engine-wishes/09-bills-loop.md): the engine's `anka_bills` in
## fronts/front.gdshaderinc is a loop of two rounds. With that loop in the text, the depth-only and the shadow
## program of a wall link in Chrome (ANGLE over an NVIDIA driver) and then draw nothing, without an error, so
## near walls stand in no depth and are painted over by what lies behind them. The same two rounds as two calls
## draw rightly and give the same picture. Forward+ keeps the engine's text; so does an engine that is mended.
static func mend_fronts(code: String) -> String:
	return bills_as_calls(code) if _simple else code


## The text of fronts/front.gdshaderinc with the two rounds of `anka_bills` as two calls of one function; unchanged where the loop is not found as it was.
static func bills_as_calls(code: String) -> String:
	var head := "void anka_bills(inout vec3 color, vec2 along, float high, float pixel) {"
	var loop := "\tfor (int i = 0; i < 2; i++) {\n"
	var from := code.find(head)
	var to := code.find("\n}\n", from) if from >= 0 else -1
	var at := code.find(loop, from) if from >= 0 else -1
	if to < 0 or at < 0 or at > to: return code
	var first := code.substr(from + head.length(), at - from - head.length())
	var body := code.substr(at + loop.length(), to - at - loop.length()).trim_suffix("\t}")
	if body.contains("\tfor (") or body.contains("break;"): return code
	body = body.replace("continue;", "return;").replace("float(i)", "nth")
	if RegEx.create_from_string("\\bi\\b").search(body) != null: return code
	return (code.substr(0, from) + "void anka_bill(inout vec3 color, vec2 along, float high, float pixel, float nth) {\n" + body + "}\n\n"
			+ head + first + "\tanka_bill(color, along, high, pixel, 0.0);\n\tanka_bill(color, along, high, pixel, 1.0);" + code.substr(to))


static func _adapt_snippet(snippet: String, pictures: Array, colours: Array) -> String:
	var out := snippet
	for name: String in pictures:
		out = Simple._around(out, Simple.READ % name)
	for name: String in colours:
		out = Simple._named(out, name)
	return out


static func _adapt_prefix(snippet: String, pictures: Array) -> String:
	var out := snippet
	for name: String in pictures:
		var pat := "texture(%s," % name
		if out.contains(pat) and not out.contains("anka_to_light(" + pat):
			out = out.replace(pat, "anka_to_light(" + pat)
	return out


## Replace the four glyphs absent from the bundled font in a browser where no system font fallback exists.
static func safe_text(text: String) -> String:
	if not _browser: return text
	for missing: String in _GLYPH_FALLBACKS:
		if text.contains(missing): text = text.replace(missing, _GLYPH_FALLBACKS[missing])
	return text


## Report startup progress (0..1) to tools/play/web/shell.html.
static func progress(done: float, next: float, stage := "") -> void:
	if not _browser: return
	if stage: _boot_marks[stage] = Time.get_ticks_msec()
	JavaScriptBridge.eval("window.atumProgress?.(%f, %f)" % [done, next])


## Signal tools/play/web/shell.html that the first live title frame is ready.
static func ready() -> void:
	if not _browser: return
	_boot_marks["ready"] = Time.get_ticks_msec()
	_ready_msec = _boot_marks["ready"]
	JavaScriptBridge.eval("window.atumReady?.()")


## Tell the page which language the player chose so browser-level messages follow it.
static func sync_language(lang: String) -> void:
	if _browser:
		JavaScriptBridge.eval("window.novinoLang?.('%s')" % lang.c_escape())


## Initial language from the browser (saved choice or navigator.language), or "en" on desktop.
static func default_language() -> String:
	if not _browser: return "en"
	var chosen := str(JavaScriptBridge.eval("window.novinoInitialLang || 'en'"))
	return "vi" if chosen == "vi" else "en"


## Return browser-safe Keep on Web and unmodified engine Keep on desktop.
static func make_keep(path: String, version := 1, upgrade := Callable()) -> Keep:
	return KeepWeb.new(path, version, upgrade) if _browser else Keep.new(path, version, upgrade)


## Flush autosaves once when a browser tab is hidden, reloaded, or unloaded.
static func on_page_hide(callback: Callable) -> void:
	if not _browser or _hide_cb != null: return
	var run := func() -> void:
		var now := Time.get_ticks_msec()
		if now - _last_hide_ms < 1000: return
		_last_hide_ms = now
		if callback.is_valid(): callback.call()
	_hide_cb = JavaScriptBridge.create_callback(func(_args): run.call())
	_vis_cb = JavaScriptBridge.create_callback(func(_args):
		if str(JavaScriptBridge.eval("document.visibilityState || ''")) == "hidden": run.call())
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if win:
		win.addEventListener("pagehide", _hide_cb)
		win.addEventListener("beforeunload", _hide_cb)
	var doc: JavaScriptObject = JavaScriptBridge.get_interface("document")
	if doc:
		doc.addEventListener("visibilitychange", _vis_cb)


# --- browser volume loader (pieces via steady.js Cache Storage / shelf.js IndexedDB, zero double copy)

static func _init_volumes() -> bool:
	if not _browser: return false
	if _vol_ready: return not _vol_available.is_empty()
	_vol_ready = true
	var info_json := str(JavaScriptBridge.eval("""(() => {
  const vols = window.atumVolumes;
  if (!vols || typeof vols !== 'object' || !Object.keys(vols).length) return '';
  if (!window.novinoVolumes) {
    const useShelf = Boolean(window.atumShelf);
    const jobs = {};
    const queue = [];
    let running = null;
    let tapped = false;
    window.addEventListener('pointerdown', () => { tapped = true; }, true);
    const waitMs = (ms) => new Promise((r) => setTimeout(r, ms));
    const sum = (parts) => parts.reduce((a, [, n]) => a + n, 0);
    for (const [id, parts] of Object.entries(vols)) {
      jobs[id] = {
        id, parts, total: sum(parts), state: 'idle', urgent: false,
        pieceIdx: 0, loadedPieces: 0, piece: null, pieceReady: false,
        shelfDone: false, shelfBytes: 0, tries: 0, backoffUntil: 0, ctrl: null
      };
    }
    const api = window.novinoVolumes = {
      useShelf,
      takeTap() { const t = tapped; tapped = false; return t; },
      start(id, urgent) {
        const j = jobs[id];
        if (!j || j.state === 'done' || j.state === 'mounted') return;
        if (urgent) {
          j.urgent = true;
          j.backoffUntil = 0;
          if (j.state === 'offline' || j.state === 'paused') { j.state = 'idle'; j.tries = 0; }
        }
        if (j.state === 'idle') {
          j.state = 'queued';
          if (urgent) queue.unshift(id);
          else if (!queue.includes(id)) queue.push(id);
        } else if (urgent) {
          const at = queue.indexOf(id);
          if (at > 0) { queue.splice(at, 1); queue.unshift(id); }
        }
        pump();
      },
      retry(id) {
        const j = jobs[id];
        // Re-queuing a fetching job strands its next piece while it owns the pump.
        if (!j || (j.state !== 'offline' && j.state !== 'paused')) return;
        j.urgent = true;
        j.tries = 0;
        j.backoffUntil = 0;
        j.state = 'queued';
        const at = queue.indexOf(id);
        if (at >= 0) queue.splice(at, 1);
        queue.unshift(id);
        pump();
      },
      retryAll() {
        for (const j of Object.values(jobs)) {
          if (j.state === 'offline' || j.state === 'paused') api.retry(j.id);
        }
      },
      markMounted(id) {
        const j = jobs[id];
        if (!j) return;
        if (j.piece?.buffer?.transfer) { try { j.piece.buffer.transfer(0); } catch {} }
        j.piece = null;
        j.pieceReady = false;
        j.state = 'mounted';
        if (running === id) running = null;
        pump();
      },
      slice(id, off, end) {
        const j = jobs[id];
        if (!j || !j.piece) return null;
        return j.piece.slice(off, end).buffer;
      },
      release(buf) {
        if (buf && typeof buf.transfer === 'function') { try { buf.transfer(0); } catch {} }
      },
      ackPiece(id) {
        const j = jobs[id];
        if (!j) return;
        if (j.piece?.buffer?.transfer) { try { j.piece.buffer.transfer(0); } catch {} }
        j.piece = null;
        j.pieceReady = false;
        j.loadedPieces += j.parts[j.pieceIdx][1];
        j.pieceIdx++;
        if (j.pieceIdx >= j.parts.length) {
          j.state = 'done';
          if (running === id) running = null;
          pump();
        } else {
          fetchNext(j);
        }
      },
      status(idsJson) {
        const ids = idsJson ? JSON.parse(idsJson) : Object.keys(jobs);
        let loaded = 0, total = 0, offline = false, active = '';
        const pendingPieces = [];
        const shelfReady = [];
        for (const id of ids) {
          const j = jobs[id];
          if (!j) continue;
          total += j.total;
          if (j.state === 'mounted' || j.state === 'done') loaded += j.total;
          else if (useShelf) loaded += j.shelfBytes;
          else loaded += j.loadedPieces + (j.piece ? j.piece.byteLength : 0);
          if (j.state === 'offline') offline = true;
          if (j.state === 'fetching' || j.state === 'queued') active ||= id;
          if (j.pieceReady && j.piece) {
            pendingPieces.push({ id, index: j.pieceIdx, count: j.parts.length, total: j.total, len: j.piece.byteLength });
          }
          if (useShelf && j.shelfDone && j.state === 'done') shelfReady.push(id);
        }
        return JSON.stringify({
          loaded, total, offline, active,
          pct: total > 0 ? Math.min(100, Math.round((loaded * 100) / total)) : 100,
          pendingPieces, shelfReady
        });
      },
      activeCount() {
        return Object.values(jobs).filter((j) => j.state === 'fetching' || j.state === 'queued' || j.pieceReady).length;
      },
      offlineIds() {
        return Object.values(jobs).filter((j) => j.state === 'offline').map((j) => j.id);
      },
    };
    window.addEventListener('online', () => {
      for (const j of Object.values(jobs)) {
        if (j.state === 'paused' || j.state === 'offline') {
          j.state = 'queued';
          j.tries = 0;
          j.backoffUntil = 0;
          if (!queue.includes(j.id)) queue.push(j.id);
        }
      }
      pump();
    });
    function pump() {
      if (running) {
        const cur = jobs[running];
        if (!cur || cur.state === 'mounted' || cur.state === 'done' || cur.state === 'offline' || cur.state === 'paused') {
          running = null;
        } else {
          return;
        }
      }
      const now = Date.now();
      while (queue.length) {
        const id = queue.shift();
        const j = jobs[id];
        if (!j || j.state === 'mounted' || j.state === 'done') continue;
        if (!j.urgent && j.backoffUntil > now) continue;
        running = id;
        j.state = 'fetching';
        if (useShelf) fetchShelf(j);
        else fetchNext(j);
        return;
      }
    }
    async function fetchShelf(j) {
      try {
        if (navigator.onLine === false) throw new Error('offline');
        await window.atumShelf.fill(j.parts, (f) => { j.shelfBytes = Math.round(j.total * f); });
        j.shelfBytes = j.total;
        j.shelfDone = true;
        j.state = 'done';
        if (running === j.id) running = null;
        pump();
      } catch (err) {
        handleFail(j);
      }
    }
    async function fetchNext(j) {
      if (j.state !== 'fetching' || j.pieceIdx >= j.parts.length) return;
      const [name, size] = j.parts[j.pieceIdx];
      const maxTries = j.urgent ? 2 : 1;
      for (let attempt = 0; attempt <= maxTries; attempt++) {
        if (navigator.onLine === false) { handleFail(j); return; }
        const ctrl = typeof AbortController === 'function' ? new AbortController() : null;
        j.ctrl = ctrl;
        try {
          const bytes = await window.atumSteady.piece(name, size, attempt > 0, ctrl?.signal || null);
          j.ctrl = null;
          j.piece = bytes;
          j.pieceReady = true;
          j.tries = 0;
          return;
        } catch (err) {
          j.ctrl = null;
          if (attempt < maxTries && navigator.onLine !== false) await waitMs(500);
        }
      }
      handleFail(j);
    }
    function handleFail(j) {
      j.tries++;
      if (j.urgent) {
        j.state = 'offline';
      } else {
        j.state = 'paused';
        j.backoffUntil = Date.now() + 15000;
      }
      if (running === j.id) running = null;
      pump();
    }
  }
  const summary = {};
  for (const [id, parts] of Object.entries(vols)) summary[id] = parts.reduce((a, [, n]) => a + n, 0);
  return JSON.stringify(summary);
})()"""))
	if info_json.is_empty(): return false
	var parsed = JSON.parse_string(info_json)
	if not parsed is Dictionary: return false
	_vol_available = parsed
	_vol_js = JavaScriptBridge.get_interface("novinoVolumes")
	return not _vol_available.is_empty()


## True if volume `id` is already available in the VFS (desktop, single-pack, or mounted).
static func has_volume(id: String) -> bool:
	if not _browser: return true
	if not _init_volumes(): return true
	if not _vol_available.has(id): return true
	return _vol_mounted.has(id)


## Request background download of a volume without blocking.
static func want_volume(id: String, urgent := false) -> void:
	if not _browser or has_volume(id): return
	if _vol_js: _vol_js.start(id, urgent)


## Move town blocks belonging to unmounted south/north volumes out of `town._rows` so
## `town._mount_section()` never errors before those volumes arrive.
static func defer_town(town: Node) -> void:
	if not _browser or not _init_volumes(): return
	if not town or not ("_rows" in town): return
	var rows: Dictionary = town._rows
	for vol_id in ["town_south", "town_north"]:
		if has_volume(vol_id): continue
		var kept := {}
		for key: String in rows.keys():
			if not key.begins_with("block_"): continue
			var parts := key.split("_")
			if parts.size() < 3: continue
			var bz := int(parts[2])
			if (vol_id == "town_south" and bz >= 2) or (vol_id == "town_north" and bz <= -2):
				kept[key] = rows[key]
				rows.erase(key)
		if not kept.is_empty():
			_deferred_town[vol_id] = {"town": town, "rows": kept}


## Defer `visitors.set_down(...)` on Web until the `guests` volume mounts, then evict `guests` from MEMFS.
static func defer_visitors(visitors: Node, rows: Array, folder: String, footing, library = null) -> void:
	if not _browser or has_volume("guests"):
		visitors.set_down(rows, folder, footing, library)
		return
	_deferred_visitors = {
		"visitors": visitors,
		"rows": rows,
		"folder": folder,
		"footing": footing,
		"library": library,
		"done": false,
	}


static func _vehicle_ready(folder: String) -> bool:
	if folder.is_empty(): return true
	if not has_volume(volume_for_vehicle(folder)): return false
	if not FileAccess.file_exists(folder.path_join("sheet.json")): return false
	# Taxis carry extra.glb.bin and share the body of their base car, just as in Ride._available.
	for path in VehicleFolder.files(folder, "body.glb.bin"):
		if not FileAccess.file_exists(path): return false
	return true


static func _ride_needs_volumes(ride_dict: Dictionary) -> bool:
	var folder: String = str(ride_dict.get("folder", ""))
	if not _vehicle_ready(folder): return true
	for row in ride_dict.get("parked", []):
		if row is Dictionary and not _vehicle_ready(str(row.get("folder", ""))): return true
	return false


## On Web boot, if the autosave references a vehicle whose volume is not in `index`, defer `ride`
## so boot-time `restore()` does not try to open an unmounted `body.glb.bin`, while passing an
## explicit unseated empty-folder pose so `ride.restore()` actually unseats and `main.restore()`
## places the walker at the saved foot coordinates rather than keeping the default boot Evo200.
static func prepare_boot_save(save: Dictionary) -> Dictionary:
	if not _browser or save.is_empty() or not _init_volumes(): return save
	# The pending ride bypasses main.restore when Continue applies it.
	save = Altered.all(save)
	clear_pending_save()
	_pending_save_vols = volumes_for_save(save)
	var ride_dict: Dictionary = save.get("ride", {})
	if not _ride_needs_volumes(ride_dict): return save
	_pending_save_ride = ride_dict.duplicate(true)
	_pending_save_trip = save.get("trip", {}).duplicate(true)
	_pending_save_at = save.get("at", Vector3.INF) if save.get("at") is Vector3 else Vector3.INF
	var copy := save.duplicate(false)
	copy["ride"] = {
		"pose": ride_dict.get("pose", Transform3D.IDENTITY),
		"folder": "",
		"parked": [],
		"claimed": [],
		"identity": "",
		"serial": 0,
		"seated": false,
	}
	copy["trip"] = {}
	return copy


static func clear_pending_save() -> void:
	_pending_save_ride = {}
	_pending_save_trip = {}
	_pending_save_at = Vector3.INF
	_pending_save_vols.clear()


## Preserve deferred boot-save vehicle/position data if autosave runs on the title screen before Continue.
static func merge_pending_save(save: Dictionary) -> Dictionary:
	if _pending_save_ride.is_empty(): return save
	save["ride"] = _pending_save_ride.duplicate(true)
	if not _pending_save_trip.is_empty():
		save["trip"] = _pending_save_trip.duplicate(true)
	if _pending_save_at.is_finite():
		save["at"] = _pending_save_at
	return save


## Volumes required by a world position (town block + TechnoPark lobby).
static func volumes_for_pos(at: Vector3) -> Array:
	var out: Array = []
	if at.z >= 320.0: out.append("town_south")
	if at.z <= -100.0: out.append("town_north")
	if at.distance_to(_LOBBY_AT) < 260.0:
		for v in ["town_south", "lobby", "cast_act1", "cast_street"]:
			if v not in out: out.append(v)
	return out


## Volume required for a vehicle folder (`res://assets/cars/...` or `res://assets/bikes/...`).
static func volume_for_vehicle(folder: String) -> String:
	var model := folder.get_file()
	return str(_VEHICLE_VOLUMES.get(model, ""))


## Volumes required to safely restore a save dictionary.
static func volumes_for_save(save: Dictionary) -> Array:
	var out: Array = []
	var add := func(v: String) -> void:
		if not v.is_empty() and v not in out: out.append(v)
	var at = save.get("at", Vector3.ZERO)
	var ride_dict: Dictionary = save.get("ride", {})
	if ride_dict.get("seated", false) and ride_dict.has("pose"):
		at = ride_dict.pose.origin
	if at is Vector3:
		for v in volumes_for_pos(at): add.call(v)
	var folder := str(ride_dict.get("folder", ""))
	if not folder.is_empty(): add.call(volume_for_vehicle(folder))
	for row in ride_dict.get("parked", []):
		if row is Dictionary:
			var pf := str(row.get("folder", ""))
			if not pf.is_empty(): add.call(volume_for_vehicle(pf))
	var novino: Dictionary = save.get("novino", {})
	var story_data: Dictionary = novino.get("story", {})
	var line_data: Dictionary = story_data.get("line", {})
	var act := int(line_data.get("act", 1))
	if act > 1 or not str(line_data.get("mission", "")).is_empty():
		for v in _ACT_VOLUMES.get(clampi(act, 1, 4), ["cast_act1"]): add.call(v)
	return out


## Volumes required by a mission step id or act number.
static func volumes_for_step(step_id: String, act := 1) -> Array:
	var out: Array = []
	for v in _STEP_VOLUMES.get(step_id, []):
		if v not in out: out.append(v)
	if act >= 2:
		for v in _ACT_VOLUMES.get(clampi(act, 1, 4), []):
			if v not in out: out.append(v)
	return out


## Volumes required by a story presentation event (cutscene or dialogue).
static func volumes_for_event(event: Dictionary) -> Array:
	var id := str(event.get("id", ""))
	if _SCENE_VOLUMES.has(id): return _SCENE_VOLUMES[id].duplicate()
	if id.is_empty() or id == "open_eighteen": return []
	return ["cast_act1", "cast_act2", "cast_act3"]


## Background driver called each frame from main._process(dt):
## drains received pieces incrementally into MEMFS (<= 2 MiB/frame), evicts one-shot packs,
## and schedules distance / mission / idle prefetching after the first title frame settles.
static func step_volumes(dt: float, main: Node) -> void:
	if not _browser or not _init_volumes(): return
	if _ready_msec == 0: return
	_pump_pieces(2, main)
	_check_evictions(main)
	if Time.get_ticks_msec() - _ready_msec < 1500: return
	_prefetch_clock -= dt
	if _prefetch_clock > 0.0: return
	_prefetch_clock = 0.5
	if _vol_js and int(_vol_js.activeCount()) > 0: return
	var next := _pick_next_prefetch(main)
	if not next.is_empty(): want_volume(next, false)


static func _pick_next_prefetch(main: Node) -> String:
	# 1. Pending boot-save volumes first (instant from Cache Storage on 2nd visit).
	for v: String in _pending_save_vols:
		if not has_volume(v): return v
	var pos := Vector3.ZERO
	if main and main.get("sandbox") and main.sandbox.started:
		pos = main.sandbox.position()
	elif main and main.get("camera"):
		pos = main.camera.global_position
	# 2. Distance-based prefetch (300 m ahead of south/north town cut and TechnoPark lobby).
	if pos.z > 220.0 and not has_volume("town_south"): return "town_south"
	if pos.distance_to(_LOBBY_AT) < 550.0:
		for v in ["town_south", "lobby", "cast_act1", "cast_street"]:
			if not has_volume(v): return v
	if pos.z < 50.0 and not has_volume("town_north"): return "town_north"
	# 3. Mission / act-based prefetch.
	if main and main.get("sandbox") and main.sandbox.story:
		var stop: Dictionary = main.sandbox.story.line.current_stop()
		var step: Dictionary = main.sandbox.story.current_step()
		var act := int(stop.get("act", 1))
		for v in volumes_for_step(str(step.get("id", "")), act):
			if not has_volume(v): return v
		# Also look one act ahead while playing.
		if act < 4:
			for v in _ACT_VOLUMES.get(act + 1, []):
				if not has_volume(v): return v
	# 4. Idle trickle across the remaining volumes.
	for v in _DEFAULT_ORDER:
		if not has_volume(v): return v
	return ""


## Drain up to `max_chunks` (1 MiB each) of any JS-received volume piece into `/tmp/atum-<id>.pck`,
## release the JS buffer via transfer(0), and mount completed volumes.
static func _pump_pieces(max_chunks: int, main: Node) -> void:
	if not _vol_js: return
	var raw_status := str(_vol_js.status(""))
	var st = JSON.parse_string(raw_status)
	if not st is Dictionary: return
	# Mobile shelf.js path: volume pieces are stored in IndexedDB; mount virtual disk-backed book.
	for id: String in st.get("shelfReady", []):
		if has_volume(id): continue
		# The shell returns true only after the virtual file has been copied to FS.
		if not JavaScriptBridge.eval("window.atumFetchVolume?.('%s')" % id.c_escape()): continue
		var path := _VOL_PREFIX + id + ".pck"
		if ProjectSettings.load_resource_pack(path, false):
			_vol_mounted[id] = true
			_vol_memfs_bytes[id] = 0
			_vol_js.markMounted(id)
			_on_volume_mounted(id, main)
	var budget := max_chunks
	for info: Dictionary in st.get("pendingPieces", []):
		if budget <= 0: break
		var id := str(info.get("id", ""))
		if has_volume(id):
			_vol_js.markMounted(id)
			continue
		var total := int(info.get("total", 0))
		var piece_len := int(info.get("len", 0))
		var piece_idx := int(info.get("index", 0))
		var piece_count := int(info.get("count", 1))
		var w: Dictionary = _vol_writers.get(id, {})
		if w.is_empty():
			var path := _VOL_PREFIX + id + ".pck"
			var f := FileAccess.open(path, FileAccess.WRITE)
			if f == null:
				push_error("Cannot open MEMFS volume file: " + path)
				continue
			# Pre-size once so Emscripten MEMFS allocates exact `total` bytes with no 2x growth copy.
			f.resize(total)
			f.seek(0)
			w = {
				"file": f,
				"path": path,
				"total": total,
				"offset": 0,
				"piece_off": 0,
				"piece_idx": piece_idx,
			}
			_vol_writers[id] = w
		var file: FileAccess = w.file
		const CHUNK := 1 << 20
		while budget > 0 and w.piece_off < piece_len:
			var end := mini(w.piece_off + CHUNK, piece_len)
			var slice_js = _vol_js.slice(id, w.piece_off, end)
			if slice_js == null: break
			var bytes := JavaScriptBridge.js_buffer_to_packed_byte_array(slice_js)
			_vol_js.release(slice_js)
			file.store_buffer(bytes)
			bytes.clear()
			var wrote: int = end - w.piece_off
			w.piece_off = end
			w.offset += wrote
			budget -= 1
		if w.piece_off >= piece_len:
			w.piece_off = 0
			_vol_js.ackPiece(id)
			if piece_idx + 1 >= piece_count:
				var path: String = w.path
				file.close()
				_vol_writers.erase(id)
				if ProjectSettings.load_resource_pack(path, false):
					_vol_mounted[id] = true
					_vol_memfs_bytes[id] = total
					_vol_js.markMounted(id)
					_on_volume_mounted(id, main)
				else:
					push_error("Failed to mount volume pack: " + path)
					_unlink_memfs(path)


static func _on_volume_mounted(id: String, main: Node) -> void:
	# 1. Restore deferred town blocks (town_south / town_north).
	if _deferred_town.has(id):
		var entry: Dictionary = _deferred_town[id]
		var town = entry.town
		if is_instance_valid(town):
			for key: String in entry.rows:
				town._rows[key] = entry.rows[key]
			town._asked = Vector3.INF
		_deferred_town.erase(id)
	# 2. Populate deferred lookout visitors (guests) gently, then evict guests.pck from MEMFS.
	if id == "guests" and not _deferred_visitors.is_empty() and not _deferred_visitors.get("done", false):
		_deferred_visitors["done"] = true
		var v = _deferred_visitors.visitors
		if is_instance_valid(v):
			_finish_deferred_visitors(v, _deferred_visitors.rows, _deferred_visitors.folder, _deferred_visitors.footing, _deferred_visitors.library)
	# 3. Refresh traffic fleet (and BQL buggy model cache) when a vehicle volume mounts.
	if id in ["bikes", "cars_story", "cars_veryfast", "cars_other"] and main and main.parts.has("life"):
		_refresh_fleet(main.parts.life.fleet)
	if id == "cars_veryfast" and main and main.get("sandbox") and main.sandbox.guards._model == null:
		var guards = main.sandbox.guards
		guards._model = guards.Buggy.Car.kept(guards.Buggy.MODEL)
	# 4. Warm up newly arrived cast roles gently in the background.
	if _VOL_ROLES.has(id) and main and main.get("sandbox") and main.sandbox._wardrobe:
		main.sandbox._wardrobe.expect(_VOL_ROLES[id])


static func _finish_deferred_visitors(visitors: Node, rows: Array, folder: String, footing, library) -> void:
	await visitors.set_down(rows, folder, footing, library, true)
	# Standing._seen holds the decoded meshes in memory while visitors live; guests.pck is no longer needed in MEMFS.
	_evict_volume("guests")


static func _refresh_fleet(fleet) -> void:
	if not is_instance_valid(fleet): return
	for folder in fleet._ready.keys():
		if fleet._ready[folder] == null and FileAccess.file_exists(fleet.Car.Folder.files(folder, "body.glb.bin")[0]):
			fleet._ready.erase(folder)
	if fleet.distant and fleet._task < 0:
		for folder: String in fleet.distant.models:
			if fleet.distant.models[folder].get("mid") == null and not fleet._richer.has(folder) and fleet.Distant.richer(folder) != "":
				fleet._richer.append(folder)


static func _check_evictions(main: Node) -> void:
	# Once TechnoPark lobby is built into GPU meshes, lobby.bin is never read again.
	if _vol_mounted.has("lobby") and not _vol_evicted.has("lobby"):
		if main and main.parts.has("lobby") and main.parts.lobby.built:
			_evict_volume("lobby")


static func _evict_volume(id: String) -> void:
	if _vol_evicted.has(id): return
	_vol_evicted[id] = true
	var path := _VOL_PREFIX + id + ".pck"
	if bool(JavaScriptBridge.eval("Boolean(window.atumShelf)")):
		JavaScriptBridge.eval("window.atumEvictVolume?.('%s')" % id.c_escape())
	else:
		_unlink_memfs(path)
	_vol_memfs_bytes[id] = 0


static func _unlink_memfs(path: String) -> void:
	if path.is_empty() or not FileAccess.file_exists(path): return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.resize(0)
		f.close()
	DirAccess.remove_absolute(path)


static func _missing(ids: Array) -> Array:
	var out: Array = []
	for id: String in ids:
		if not has_volume(id) and id not in out: out.append(id)
	return out


static func _loc_text(main: Node, key: String, vars := {}) -> String:
	if main and main.get("sandbox") and main.sandbox.loc:
		return main.sandbox.loc.t(key, vars)
	if main and main.get("hud") and main.hud.loc:
		return main.hud.loc.t(key, vars)
	return key


## Wait for all `ids` to download and mount, updating `main.load_curtain` with bilingual progress
## and handling network loss with a clear Retry/Back state (never crashing or stalling silently).
## Returns true when all volumes are mounted, false if the player pressed Esc while offline.
static func ensure_volumes(ids: Array, main: Node) -> bool:
	var need := _missing(ids)
	if need.is_empty(): return true
	if not _browser or not _init_volumes() or not _vol_js: return true
	var curtain = main.load_curtain if main else null
	for id: String in need:
		_vol_js.start(id, true)
	var ids_json := JSON.stringify(need)
	var tree := main.get_tree() if main else null
	if tree == null: return false
	var last_note := ""
	while true:
		_pump_pieces(8, main)
		if _missing(need).is_empty():
			if curtain: curtain.show_progress("")
			return true
		var st = JSON.parse_string(str(_vol_js.status(ids_json)))
		var pct := int(st.get("pct", 0)) if st is Dictionary else 0
		var offline := bool(st.get("offline", false)) if st is Dictionary else false
		var note := _loc_text(main, "web.offline") if offline else _loc_text(main, "web.loading", {"percent": pct})
		if curtain and note != last_note:
			curtain.show_progress(note)
			last_note = note
		if offline:
			var tap := bool(_vol_js.takeTap())
			if Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER) or Input.is_key_pressed(KEY_SPACE) or tap:
				for id: String in _missing(need):
					_vol_js.retry(id)
				last_note = ""
			elif Input.is_key_pressed(KEY_ESCAPE):
				if curtain: curtain.show_progress("")
				return false
		else:
			_vol_js.takeTap()
		await tree.process_frame
		if not is_instance_valid(main) or not main.is_inside_tree(): return false
	return true


## Called inside `sandbox._first_street()` (already behind `load_curtain`):
## guarantees every volume needed for New Game or Continue is mounted before the curtain lifts.
static func ensure_for_play(main: Node) -> bool:
	if not _browser or not main: return true
	var need: Array = volumes_for_pos(main.walker.body)
	if _pending_save_at.is_finite():
		for v in volumes_for_pos(_pending_save_at):
			if v not in need: need.append(v)
	for v in _pending_save_vols:
		if v not in need: need.append(v)
	if main.get("sandbox") and main.sandbox.story:
		var stop: Dictionary = main.sandbox.story.line.current_stop()
		var step: Dictionary = main.sandbox.story.current_step()
		for v in volumes_for_step(str(step.get("id", "")), int(stop.get("act", 1))):
			if v not in need: need.append(v)
		var event: Dictionary = main.sandbox.story.presentation()
		if not event.is_empty():
			for v in volumes_for_event(event):
				if v not in need: need.append(v)
	var ok := await ensure_volumes(need, main)
	if not ok: return false
	if not _pending_save_ride.is_empty():
		if not main.ride or _ride_needs_volumes(_pending_save_ride): return false
		var saved_ride := _pending_save_ride
		var saved_trip := _pending_save_trip
		var saved_at: Vector3 = _pending_save_at if _pending_save_at.is_finite() else main.walker.body
		main.ride.restore(saved_ride, saved_at)
		if main.ride.folder != saved_ride.get("folder", ""): return false
		if main.parts.has("driving"): main.parts.driving.resume(saved_trip)
		clear_pending_save()
		if not saved_ride.get("seated", false) and saved_at.is_finite():
			if main.parts.has("lobby"): main.parts.lobby.restore(saved_at)
			if main.walker.body.distance_to(saved_at) > 0.5:
				main.walker.place(saved_at)
	else:
		_pending_save_vols.clear()
	if not need.is_empty():
		var focus: Vector3 = main.ride.car.position if main.ride and main.ride.seated else main.walker.body
		main.arrive(focus)
		if main.parts.has("lobby"): main.parts.lobby.fill(focus)
		main.look_out(0.0)
	return true


## Called inside `main._load_hand(from)` (already behind `load_curtain`).
static func ensure_for_save(save: Dictionary, main: Node) -> bool:
	if not _browser or not main: return true
	save = Altered.all(save)
	if not await ensure_volumes(volumes_for_save(save), main): return false
	return not _ride_needs_volumes(save.get("ride", {}))


## Called from `sandbox.present(dt)` before starting a cutscene/dialogue:
## if required volumes are not mounted yet, hides behind `load_curtain` with progress.
static func curtain_event(event: Dictionary, main: Node) -> bool:
	if not _browser or not main or _curtain_waiting: return false
	var need := _missing(volumes_for_event(event))
	if need.is_empty(): return false
	if main.load_curtain:
		_curtain_waiting = true
		main.load_curtain.across(func():
			var ok := await ensure_volumes(need, main)
			_curtain_waiting = false
			# Esc leaves the event pending. Otherwise present() would immediately
			# open the same offline curtain on the next frame.
			if not ok and is_instance_valid(main) and main.sandbox:
				main.sandbox.title(main.sandbox.started))
		return true
	for id: String in need: want_volume(id, true)
	return false


## Called from `sandbox.tick(dt)`: checks if a new mission step requires an unmounted volume
## and fetches it cleanly behind `load_curtain` before gameplay encounters a missing asset.
static func step_sandbox(sandbox: Node) -> void:
	if not _browser or not sandbox or not sandbox.main or _curtain_waiting: return
	var step: Dictionary = sandbox.story.current_step()
	var step_id := str(step.get("id", ""))
	if step_id == _last_step_checked: return
	_last_step_checked = step_id
	var stop: Dictionary = sandbox.story.line.current_stop()
	var need := _missing(volumes_for_step(step_id, int(stop.get("act", 1))))
	if need.is_empty(): return
	for id: String in need: want_volume(id, true)


## Called from `arena.play(id)`: if `cast_act1` is not mounted yet, waits behind `load_curtain`
## with progress and then starts the requested practice room.
static func curtain_arena(id: String, arena: Node) -> bool:
	if not _browser or _curtain_waiting or has_volume("cast_act1"): return false
	var main = arena.get_tree().current_scene if arena and arena.get_tree() else null
	if main and main.get("load_curtain"):
		_curtain_waiting = true
		main.load_curtain.across(func():
			var ok := await ensure_volumes(["cast_act1"], main)
			_curtain_waiting = false
			if ok and is_instance_valid(arena): arena.play(id))
		return true
	want_volume("cast_act1", true)
	return false


## Called from `driving.borrow(at)`: if a donor vehicle's `body.glb.bin` volume is not mounted yet,
## fetches it behind `load_curtain` with progress instead of failing silently.
static func borrow_needs_volume(folder: String, main: Node) -> bool:
	if not _browser or FileAccess.file_exists(folder.path_join("body.glb.bin")): return false
	var vol := volume_for_vehicle(folder)
	if vol.is_empty() or has_volume(vol): return false
	if main and main.load_curtain and not _curtain_waiting:
		_curtain_waiting = true
		main.load_curtain.across(func():
			await ensure_volumes([vol], main)
			_curtain_waiting = false)
		return true
	want_volume(vol, true)
	return true


## Optional inspection/camera/probe bridge for automated verification and benchmarks.
## Enabled only in a browser when the URL query includes harness=1.
static func attach_harness(main: Node) -> void:
	if not _browser: return
	var want := bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('harness') === '1'"))
	if not want: return
	_main = main
	_harness_cbs.clear()
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if not win: return
	var api: Variant = JavaScriptBridge.create_object("Object")
	var reg := func(name: String, fn: Callable) -> void:
		var cb := JavaScriptBridge.create_callback(fn)
		_harness_cbs.append(cb)
		api[name] = cb
	reg.call("state", func(_a): api._state = JSON.stringify(_state()))
	reg.call("view", func(args): api._last = _set_view(str(args[0]) if args.size() > 0 else "{}"))
	reg.call("resumePlay", func(_a): api._last = _resume_play())
	reg.call("goto", func(args): api._last = _goto(str(args[0]) if args.size() > 0 else "{}"))
	reg.call("hide", func(args): api._last = _hide_part(str(args[0]) if args.size() > 0 else "", bool(args[1]) if args.size() > 1 else true))
	reg.call("frontsInfo", func(_a): api._fronts = JSON.stringify(_fronts_info()))
	reg.call("ensureVolumes", func(args):
		var list_str := str(args[0]) if args.size() > 0 else "[]"
		var ids = JSON.parse_string(list_str)
		if ids is Array: _ensure_harness_volumes(ids, Callable())
		api._last = "ok")
	reg.call("cut", func(args): api._last = load("res://place/web_trim.gd").toggle(_main, str(args[0]) if args.size() > 0 else "", bool(args[1]) if args.size() > 1 else true))
	reg.call("traffic", func(args): api._last = load("res://place/web_traffic.gd").toggle(_main, str(args[0]) if args.size() > 0 else "", bool(args[1]) if args.size() > 1 else true))
	reg.call("trafficInfo", func(_a): api._traffic = JSON.stringify(load("res://place/web_traffic.gd").info(_main)))
	reg.call("wallCut", func(args): api._last = load("res://place/web_walls.gd").toggle(_main, str(args[0]) if args.size() > 0 else "", args[1] if args.size() > 1 else null))
	reg.call("wallBreakdown", func(_a): api._walls = JSON.stringify(load("res://place/web_walls.gd").breakdown(_main)))
	reg.call("saveNow", func(_a):
		if _main: _main.autosave()
		api._last = "ok")
	reg.call("hasSave", func(_a):
		var enabled := bool(_main and _main.sandbox and not _main.sandbox.menu.buttons.continue.disabled)
		api._last = "true" if enabled else "false")
	reg.call("newGame", func(_a):
		if _main and _main.sandbox:
			_main.sandbox.start_new_game(_main.sandbox.menu.config())
			api._last = "ok"
		else:
			api._last = "no_sandbox")
	reg.call("practice", func(args):
		if _main and _main.sandbox:
			var id := str(args[0]) if args.size() > 0 else "sapphire4"
			_main.sandbox.arena.play(id)
			api._last = "ok"
		else:
			api._last = "no_sandbox")
	win.novino = api


static func _ensure_harness_volumes(ids: Array, then: Callable) -> void:
	var need := _missing(ids)
	if need.is_empty():
		if then.is_valid(): then.call()
		return
	if not is_instance_valid(_main): return
	_harness_busy = true
	var ok := await ensure_volumes(need, _main)
	_harness_busy = false
	if ok and then.is_valid(): then.call()


static func _state() -> Dictionary:
	if not is_instance_valid(_main): return {}
	var m := _main
	var vp := m.get_viewport()
	var rid := vp.get_viewport_rid()
	var pos: Vector3 = m.sandbox.position() if m.sandbox else m.walker.body
	var cam := vp.get_camera_3d()
	var cam_pos := cam.global_position if cam else Vector3.ZERO
	var memfs_total := 0
	for n: int in _vol_memfs_bytes.values(): memfs_total += n
	return {
		"started": bool(m.sandbox.started) if m.sandbox else true,
		"hasSave": bool(not m.sandbox.menu.buttons.continue.disabled) if m.sandbox else false,
		"menuVisible": bool(m.sandbox.menu.visible) if m.sandbox else false,
		"menuPanel": str(m.sandbox.menu.showing()) if m.sandbox else "",
		"lang": str(m.sandbox.loc.language) if m.sandbox else "en",
		"hour": float(m.hour),
		"rain": float(m.rain),
		"grey": float(m.grey),
		"pos": [pos.x, pos.y, pos.z],
		"cam": [cam_pos.x, cam_pos.y, cam_pos.z],
		"yaw": float(m.yaw),
		"pitch": float(m.pitch),
		"mode": str(m.state()),
		"scenePlaying": bool(m.sandbox.scenes.playing()) if m.sandbox else false,
		"curtainBusy": bool((m.load_curtain and m.load_curtain.busy) or _curtain_waiting or _harness_busy),
		"curtainText": str(m.load_curtain._note.text) if m.load_curtain else "",
		"frontsNamed": bool(m.parts.finish.fronts.named()) if m.parts.has("finish") and m.parts.finish.fronts and m.parts.finish.fronts.has_method("named") else true,
		"fightState": str(m.sandbox.street.state) if m.sandbox else "",
		"arenaState": str(m.sandbox.arena.state) if m.sandbox else "",
		"mission": str(m.sandbox.story.current_step().get("id", "")) if m.sandbox else "",
		"draws": RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"tris": RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		"shadowDraws": RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"shadowTris": RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		"vramBytes": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
		"staticMemBytes": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
		"fps": float(Engine.get_frames_per_second()),
		"bootMarks": _boot_marks,
		"volumesTotal": _vol_available.size(),
		"volumesLoaded": _vol_mounted.keys(),
		"volumesEvicted": _vol_evicted.keys(),
		"volumeMemfsBytes": memfs_total,
	}


static func _set_view(json_str: String) -> String:
	if not is_instance_valid(_main): return "no_main"
	var view = JSON.parse_string(json_str)
	if not view is Dictionary: return "bad_json"
	var need: Array = []
	if view.has("at") and view.at is Array and view.at.size() >= 3:
		need = _missing(volumes_for_pos(Vector3(float(view.at[0]), float(view.at[1]), float(view.at[2]))))
	if not need.is_empty():
		_ensure_harness_volumes(need, func(): _set_view(json_str))
		return "loading"
	var m := _main
	if m.sandbox:
		if m.sandbox.arena.state != "": m.sandbox.arena.to_menu()
		m.sandbox.menu.visible = false
		m.sandbox.hud.visible = false
		m.sandbox.vista.leave()
		m.sandbox.scenes.abort()
		m.sandbox.street.stop()
	m.hud.visible = false
	m.set_process(false)
	m.set_physics_process(false)
	m.camera.make_current()
	m.show_view(view)
	if m.parts.has("life"):
		m.parts.life.step(0.0, m.camera.global_position)
		m.parts.life.step(0.0, m.camera.global_position)
	if m.parts.has("landmarks"): m.parts.landmarks.fill(m.camera.global_position)
	if m.parts.has("lobby"): m.parts.lobby.fill(m.camera.global_position)
	m.light()
	m.drops.sync(1.0 / 60.0, m.camera.global_position, m.rain, maxf(m.rig.day, 0.5))
	return "ok"


static func _resume_play() -> String:
	if not is_instance_valid(_main): return "no_main"
	_main.set_process(true)
	_main.set_physics_process(true)
	if _main.sandbox: _main.sandbox.hud.visible = true
	_main.hud.visible = true
	return "ok"


static func _goto(json_str: String) -> String:
	if not is_instance_valid(_main): return "no_main"
	var req = JSON.parse_string(json_str)
	if not req is Dictionary: return "bad_json"
	var need: Array = []
	if req.has("x") and req.has("z"):
		need.append_array(volumes_for_pos(Vector3(float(req.x), float(req.get("y", 0.0)), float(req.z))))
	if req.get("vehicle") == "car":
		need.append("cars_story")
	var missing := _missing(need)
	if not missing.is_empty():
		_ensure_harness_volumes(missing, func(): _goto(json_str))
		return "loading"
	var m := _main
	if m.sandbox:
		if m.sandbox.arena.state != "": m.sandbox.arena.to_menu()
		m.sandbox.menu.visible = false
		m.sandbox.vista.leave()
		m.sandbox.scenes.abort()
		m.sandbox.story.pending.clear()
		m.sandbox.started = true
		m.sandbox._been = true
		m.sandbox.hud.visible = true
	m.hud.visible = true
	m.set_process(true)
	m.set_physics_process(true)
	m.camera.make_current()
	if req.has("hour"):
		m.hour = float(req.hour)
		if m.sandbox: m.sandbox.story.trip.hour = m.hour
	if req.has("rain"):
		m.rain = float(req.rain)
		m.wet.step(1.0, m.rain, true)
	if req.has("grey"): m.grey = float(req.grey)
	if req.has("x") and req.has("z"):
		var target := Vector3(float(req.x), float(req.get("y", 0.0)), float(req.z))
		var stood: Vector3 = m.stands_at(target)
		if stood.is_finite(): m.walker.place(stood)
		else: m.walker.place(target)
	if req.has("yaw"): m.yaw = float(req.yaw)
	if req.has("pitch"): m.pitch = float(req.pitch)
	if req.has("vehicle") and m.parts.has("driving"):
		var kind := str(req.vehicle)
		if kind == "foot" and m.ride and m.ride.seated:
			m.ride.driver.place(m.ride.driver.pose.origin, m.ride.driver.pose.basis.get_euler().y)
			m.ride.seated = false
			m.ride._door = 9.0
			m.ride._out = 1.0
		elif kind in ["scooter", "car"]:
			var folder := "res://assets/bikes/veryfast_e200" if kind == "scooter" else "res://assets/cars/veryfast_7"
			var way := Vector3.FORWARD.rotated(Vector3.UP, float(m.yaw))
			if m.ride:
				if m.ride.folder != folder:
					m.ride._open(folder, {}, {})
					m.parts.driving._dashboard()
					if m.parts.driving.wrecks: m.parts.driving._safe_car()
				m.parts.driving.put(m.walker.body, way)
				m.ride.car.visible = true
				m.ride.enter(m.camera)
				m.parts.driving.shut()
				m.parts.driving.sit("behind")
	m.light()
	m.arrive(m.walker.body)
	if m.parts.has("landmarks"): m.parts.landmarks.fill(m.walker.body)
	if m.parts.has("lobby"): m.parts.lobby.fill(m.walker.body)
	m.look_out(0.0)
	return "ok"


static func _hide_part(kind: String, hidden: bool) -> String:
	if not is_instance_valid(_main): return "no_main"
	var m := _main
	var fin = m.parts.get("finish")
	var gnd = m.parts.get("ground")
	var life = m.parts.get("life")
	var vis := not hidden
	match kind:
		"reflections":
			if fin and fin.finish and fin.finish.mirror: fin.finish.mirror.visible = vis
			if gnd and gnd.mirror: gnd.mirror.on = vis
		"water":
			if gnd and gnd.lakes: gnd.lakes.visible = vis
		"leaves":
			if fin and fin.finish:
				if fin.finish.grove: fin.finish.grove.visible = vis
				if fin.finish.lawn: fin.finish.lawn.visible = vis
			if fin and fin.tufts: fin.tufts.visible = vis
		"glass":
			if fin and fin.fronts:
				if hidden:
					if _skip_mat == null:
						var sh := Shader.new()
						sh.code = "shader_type spatial;\nrender_mode unshaded, skip_vertex_transform;\nvoid vertex() { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }\nvoid fragment() { discard; }\n"
						_skip_mat = ShaderMaterial.new()
						_skip_mat.shader = sh
					if _saved_glass.is_empty():
						var meshes := {}
						for node in fin.fronts.find_children("*", "MultiMeshInstance3D", true, false):
							if node.multimesh and node.multimesh.mesh: meshes[node.multimesh.mesh] = true
						for node in fin.fronts.find_children("*", "MeshInstance3D", true, false):
							if node.mesh: meshes[node.mesh] = true
						for mesh: Mesh in meshes.keys():
							for s in mesh.get_surface_count():
								var mat := mesh.surface_get_material(s)
								if mat == fin.fronts._clear or mat == fin.fronts._panes:
									_saved_glass.append([mesh, s, mat])
									mesh.surface_set_material(s, _skip_mat)
				else:
					for entry: Array in _saved_glass:
						if is_instance_valid(entry[0]): entry[0].surface_set_material(entry[1], entry[2])
					_saved_glass.clear()
		"fronts":
			if fin and fin.fronts: fin.fronts.visible = vis
		"vehicles":
			if life and life.fleet: life.fleet.visible = vis
		"people":
			if life:
				if life.crowd: life.crowd.visible = vis
				if life.visitors: life.visitors.visible = vis
		"ground":
			if m.town: m.town.visible = vis
			if gnd: gnd.visible = vis
		_: return "unknown"
	return "ok"


static func _fronts_info() -> Dictionary:
	if not is_instance_valid(_main) or not _main.parts.has("finish"): return {}
	var f = _main.parts.finish.fronts
	if f == null: return {}
	var seen := []
	var dict = f.get("_seen_nodes")
	if dict is Dictionary:
		for k in dict:
			var n: MultiMeshInstance3D = dict[k]
			var mm := n.multimesh
			var mesh: Mesh = mm.mesh if mm else null
			var surfs := []
			if mesh:
				for s in mesh.get_surface_count():
					var mat: Material = mesh.surface_get_material(s)
					var sh_len: int = mat.shader.code.length() if mat is ShaderMaterial and mat.shader else 0
					surfs.append({"name": mesh.surface_get_name(s) if mesh is ArrayMesh else "", "mat": "solid" if mat == f._solid else ("panes" if mat == f.get("_panes") else ("clear" if mat == f._clear else "other")), "shLen": sh_len})
			seen.append({"k": k, "vis": n.visible, "inst": mm.instance_count if mm else 0, "visInst": mm.visible_instance_count if mm else 0, "cast": n.cast_shadow, "surfs": surfs})
	return {
		"apart": f.get("apart"),
		"near": f.near,
		"shade": f.shade,
		"named": f.named() if f.has_method("named") else true,
		"wordRows": f._solid.get_shader_parameter("anka_front_word_rows"),
		"shownCount": f.shown.size(),
		"seenCount": seen.size(),
		"seen": seen.slice(0, 12),
	}


## True when running in a browser with `?harness=1` (automated verification / benchmarking).
static func harness_enabled() -> bool:
	if _harness_want < 0:
		_harness_want = 1 if (_browser and bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('harness') === '1'"))) else 0
	return _harness_want == 1


## Performance budget for sun shadows, plants, lawns and water in the simple renderer (WebGL 2 / Compatibility).
## Empty on Forward+ desktop so desktop appearance and counts stay untouched.
static func outdoor_budget() -> Dictionary:
	if not _simple: return {}
	return {
		"shadow_distance": 95.0,
		"shadow_split": 0.34,
		"shadow_atlas": 2048,
		"hut_shadow_reach": 55.0,
		"lounger_shadow_reach": 35.0,
		"grove_near": 14.0,
		"grove_mid": 52.0,
		"grove_shade": 36.0,
		"grove_variants": 1,
		"grove_min_shadow_height": 0.65,
		"lawn_radius": 6.5,
		"lawn_spacing": 0.115,
		"tuft_rings": [
			{"span": Vector4(3.0, 6.5, 13.0, 20.0), "spacing": 0.28, "tall": Vector2(0.053, 0.104), "blade": 0.018, "parts": 2},
			{"span": Vector4(12.0, 19.0, 25.0, 35.0), "spacing": 0.65, "tall": Vector2(0.063, 0.119), "blade": 0.027, "parts": 2},
		],
		"water_ripples": 7,
		"water_rays": 3,
	}


## Performance budget for building fronts, far tiles, shopfronts, sign atlas and sports courts in the simple renderer (WebGL 2 / Compatibility).
## Empty on Forward+ desktop so desktop appearance and counts stay untouched.
static func walls_budget() -> Dictionary:
	if not _simple: return {}
	return {
		"fronts_near": 48.0,
		"fronts_shade": 0.0,
		"tall": 14.0,
		"apart": true,
		"fitted": true,
		"lived": true,
		"sparing": true,
		"carved": 1.0,
		"dressed": 1.0,
		"mirrors": 1.0,
		"far_decks": true,
		"far_bodies": true,
		"body_shadows": false,
		"far_strips": true,
		"deck_cell": 1400.0,
		"body_cell": 1280.0,
		"strip_cell": 640.0,
		"courts": true,
		"court_surface_cell": 240.0,
		"court_prop_cell": 160.0,
		"court_shadow_cell": 80.0,
		"court_surface_reach": 520.0,
		"court_prop_reach": 220.0,
		"court_wire_reach": 200.0,
		"court_net_reach": 120.0,
		"court_shadow_reach": 60.0,
		"shop_reach": 44.0,
		"shop_shade": 24.0,
		"shop_glows": true,
		"glow_cell": 180.0,
		"wire_reach": 140.0,
		"finish_shadows": true,
		"finish_shadow_reach": 60.0,
		"bars_reach": 75.0,
		"hysteresis": true,
		"fast_signs": true,
	}
