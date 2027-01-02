extends RefCounted
## Everything by which the browser (Web / WebGL 2 / Compatibility) differs from desktop Forward+.
## Keep every browser or simple-renderer decision behind this file so Forward+ stays untouched.

const Simple := preload("res://addons/anka_world/display/simple.gd")
const _GLYPH_FALLBACKS := {"◀": "<", "▶": ">", "↔": "—", "★": "*"}

static var _browser := OS.has_feature("web")
static var _simple := RenderingServer.get_current_rendering_method() == "gl_compatibility"
static var _hide_cb: Variant = null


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


## Convert a runtime-authored spatial/sky shader for Compatibility; no-op in Forward+.
static func adapt_shader(code: String) -> String:
	return Simple.adapt(code) if _simple else code


## Apply text replacements to a shader that may already have been turned by display/simple_files.gd.
## Returns "" if any target fails to match, so callers can warn and keep the original shader.
static func patch_shader(code: String, pairs: Array) -> String:
	if not _simple or not code.contains(Simple.HELP):
		for pair in pairs:
			if not code.contains(pair[0]): return ""
			code = code.replace(pair[0], pair[1])
		return code
	var pictures: Array = Simple._marked(code, true)
	var colours: Array = Simple._marked(code, false)
	for pair in pairs:
		var target: String = pair[0]
		var replacement: String = pair[1]
		if code.contains(target):
			code = code.replace(target, _adapt_snippet(replacement, pictures, colours))
			continue
		var turned_target := _adapt_snippet(target, pictures, colours)
		if code.contains(turned_target):
			code = code.replace(turned_target, _adapt_snippet(replacement, pictures, colours))
			continue
		return ""
	return code


static func _adapt_snippet(snippet: String, pictures: Array, colours: Array) -> String:
	var out := snippet
	for name: String in pictures:
		out = Simple._around(out, Simple.READ % name)
	for name: String in colours:
		out = Simple._named(out, name)
	return out


## Replace the four glyphs absent from the bundled font in a browser where no system font fallback exists.
static func safe_text(text: String) -> String:
	if not _browser: return text
	for missing: String in _GLYPH_FALLBACKS:
		if text.contains(missing): text = text.replace(missing, _GLYPH_FALLBACKS[missing])
	return text


## Report startup progress (0..1) to tools/play/web/shell.html.
static func progress(done: float, next: float) -> void:
	if _browser:
		JavaScriptBridge.eval("window.atumProgress?.(%f, %f)" % [done, next])


## Signal tools/play/web/shell.html that the first live title frame is ready.
static func ready() -> void:
	if _browser:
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


## Flush autosaves when a browser tab is hidden or unloaded.
static func on_page_hide(callback: Callable) -> void:
	if not _browser or _hide_cb != null: return
	_hide_cb = JavaScriptBridge.create_callback(func(_args):
		if callback.is_valid(): callback.call())
	var win := JavaScriptBridge.get_interface("window")
	if win:
		win.addEventListener("pagehide", _hide_cb)
		win.addEventListener("beforeunload", _hide_cb)
