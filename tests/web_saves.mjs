#!/usr/bin/env node
// Reproducible browser-save test for Novino (Godot 4.7.2 single-threaded Web export).
//
// Usage:
//   # 1) Tiny Godot probe using only engine keep.gd (proves raw IDBFS loss)
//   node tests/web_saves.mjs --mode raw --out ~/novino-web-saves/probe-raw
//
//   # 2) Tiny Godot probe using Novino's browser save fix (verifies >=50 reloads, 0 lost/older)
//   node tests/web_saves.mjs --mode fixed --out ~/novino-web-saves/probe-fixed
//
//   # 3) Real Novino web build check (saves, reloads at short delays, checks Continue + state)
//   node tests/web_saves.mjs --mode game --page ~/novino-web-saves/site --out ~/novino-web-saves/game-check
//
// Always binds to 127.0.0.1. Run via ~/tools/heavy.sh on acer-aspire.

import { createServer } from 'node:http'
import { execFileSync, spawn } from 'node:child_process'
import {
  closeSync, copyFileSync, createReadStream, existsSync, fstatSync, mkdirSync,
  mkdtempSync, openSync, readFileSync, realpathSync, rmSync, statSync, writeFileSync,
} from 'node:fs'
import { extname, join, resolve, sep } from 'node:path'
import { homedir, platform, tmpdir } from 'node:os'
import { pipeline } from 'node:stream'
import { createBrotliDecompress } from 'node:zlib'

const args = process.argv.slice(2)
const opt = (flag, def = null) => {
  const i = args.indexOf(flag)
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def
}
const has = (flag) => args.includes(flag)

const ROOT = resolve(import.meta.dirname, '..')
const MODE = opt('--mode', 'fixed')
const OUT = resolve(opt('--out', join(tmpdir(), `novino-save-${MODE}`)))
const PAGE = opt('--page') ? resolve(opt('--page')) : null
const ROUNDS = Number(opt('--rounds', '4'))
const SKIP_EXPORT = has('--skip-export')

function findGodot() {
  const candidates = [
    opt('--godot'),
    process.env.GODOT,
    join(homedir(), 'novino-run/godot/Godot_v4.7.2-stable_linux.x86_64'),
    '/Applications/Godot 4.7.2.app/Contents/MacOS/Godot',
    'godot',
  ].filter(Boolean)
  for (const c of candidates) if (c === 'godot' || existsSync(c)) return c
  return 'godot'
}

function findChrome() {
  const explicit = opt('--chrome') || process.env.CHROME_BIN
  if (explicit && existsSync(explicit)) return explicit
  const candidates = platform() === 'darwin'
    ? ['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '/Applications/Chromium.app/Contents/MacOS/Chromium']
    : ['/usr/local/bin/google-chrome', '/usr/bin/google-chrome', '/usr/bin/google-chrome-stable', '/usr/bin/chromium', '/usr/bin/chromium-browser']
  for (const c of candidates) if (existsSync(c)) return c
  throw new Error('Could not find Chrome. Pass --chrome /path/to/chrome or set CHROME_BIN.')
}

// --- Static loopback server (127.0.0.1 only) ---
const KINDS = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.wasm': 'application/wasm', '.png': 'image/png', '.json': 'application/json',
  '.txt': 'text/plain; charset=utf-8', '.css': 'text/css; charset=utf-8',
  '.pck': 'application/octet-stream', '.icon': 'image/png',
}

function startServer(folder) {
  const root = realpathSync(folder)
  const server = createServer((req, res) => {
    if (req.method !== 'GET' && req.method !== 'HEAD') return res.writeHead(405).end()
    let file
    try {
      const { pathname } = new URL(req.url, 'http://x')
      file = join(root, decodeURIComponent(pathname))
      file = existsSync(file) || !existsSync(file + '.br') ? realpathSync(file) : realpathSync(file + '.br').slice(0, -3)
      if ((file === root || file.startsWith(root + sep)) && existsSync(file) && statSync(file).isDirectory()) {
        file = realpathSync(join(file, 'index.html'))
      }
      if (!file.startsWith(root + sep)) throw 0
    } catch { return res.writeHead(404).end() }
    const open = (p) => {
      try {
        const rp = realpathSync(p)
        return rp.startsWith(root + sep) && statSync(rp).isFile() ? openSync(rp) : null
      } catch { return null }
    }
    const wantsBr = String(req.headers['accept-encoding'] || '').toLowerCase().includes('br')
    let fd = wantsBr ? open(file + '.br') : null
    const packed = fd !== null
    fd ??= open(file)
    const unpack = fd === null && (fd = open(file + '.br')) !== null
    if (fd === null) return res.writeHead(404).end()
    const { size } = fstatSync(fd)
    res.writeHead(200, {
      'content-type': KINDS[extname(file)] ?? 'application/octet-stream',
      'cache-control': 'no-cache',
      ...(unpack ? {} : { 'content-length': size }),
      ...(packed ? { 'content-encoding': 'br' } : {}),
    })
    if (req.method === 'HEAD') { closeSync(fd); return res.end() }
    pipeline([createReadStream(null, { fd, highWaterMark: 256 * 1024 }), ...(unpack ? [createBrotliDecompress()] : []), res], () => {})
  })
  return new Promise((res, rej) => {
    server.on('error', rej)
    server.listen(0, '127.0.0.1', () => res({ server, port: server.address().port }))
  })
}

async function launchChrome(profile, windowSize = '640,360') {
  const bin = findChrome()
  const env = { ...process.env }
  const chromeArgs = [
    '--headless=new',
    '--no-sandbox',
    '--no-first-run',
    '--ignore-gpu-blocklist',
    '--enable-webgl',
    `--window-size=${windowSize}`,
    '--remote-debugging-port=0',
    `--user-data-dir=${profile}`,
  ]
  if (platform() === 'darwin') {
    chromeArgs.push('--use-angle=metal', '--enable-gpu')
  } else {
    chromeArgs.push('--ozone-platform=x11', '--use-gl=angle', '--use-angle=gl-egl')
    env.__NV_PRIME_RENDER_OFFLOAD = env.__NV_PRIME_RENDER_OFFLOAD || '1'
    env.__GLX_VENDOR_LIBRARY_NAME = env.__GLX_VENDOR_LIBRARY_NAME || 'nvidia'
    if (existsSync('/usr/share/glvnd/egl_vendor.d/10_nvidia.json')) {
      env.__EGL_VENDOR_LIBRARY_FILENAMES = env.__EGL_VENDOR_LIBRARY_FILENAMES || '/usr/share/glvnd/egl_vendor.d/10_nvidia.json'
    }
  }
  chromeArgs.push('about:blank')

  const proc = spawn(bin, chromeArgs, { env, stdio: ['ignore', 'pipe', 'pipe'] })
  let wsUrl = '', errLog = ''
  proc.stderr.on('data', (d) => {
    const s = d.toString()
    errLog += s
    const m = s.match(/DevTools listening on (ws:\/\/[^\s]+)/)
    if (m) wsUrl = m[1]
  })
  for (let i = 0; i < 400 && !wsUrl; i++) await new Promise((r) => setTimeout(r, 100))
  if (!wsUrl) { proc.kill('SIGTERM'); throw new Error('Chrome DevTools failed:\n' + errLog.slice(-1500)) }
  const port = new URL(wsUrl).port
  const pages = await (await fetch(`http://127.0.0.1:${port}/json`)).json()
  const ws = new WebSocket(pages[0].webSocketDebuggerUrl)
  await new Promise((r) => ws.addEventListener('open', r, { once: true }))

  let nextId = 1
  const pending = new Map()
  const logs = { error: [], warn: [], exception: [] }
  ws.addEventListener('message', (ev) => {
    const m = JSON.parse(ev.data)
    if (m.id && pending.has(m.id)) {
      const { res, rej } = pending.get(m.id)
      pending.delete(m.id)
      m.error ? rej(new Error(m.error.message)) : res(m.result)
    } else if (m.method === 'Runtime.consoleAPICalled') {
      const txt = (m.params.args || []).map((a) => a.value ?? a.description ?? '').join(' ')
      if (m.params.type === 'error') logs.error.push(txt)
      else if (m.params.type === 'warning') logs.warn.push(txt)
    } else if (m.method === 'Runtime.exceptionThrown') {
      logs.exception.push(m.params.exceptionDetails?.exception?.description || m.params.exceptionDetails?.text || 'exception')
    }
  })

  const send = (method, params = {}) => new Promise((res, rej) => {
    const id = nextId++
    pending.set(id, { res, rej })
    ws.send(JSON.stringify({ id, method, params }))
  })
  const ev = async (expr, { quiet = false } = {}) => {
    const res = await send('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true })
    if (res?.exceptionDetails) {
      if (!quiet) logs.exception.push(res.exceptionDetails.exception?.description || res.exceptionDetails.text || expr.slice(0, 80))
      return undefined
    }
    return res?.result?.value
  }
  const close = async () => {
    try { ws.close() } catch {}
    try { proc.kill('SIGTERM') } catch {}
    await new Promise((r) => setTimeout(r, 300))
    try { proc.kill('SIGKILL') } catch {}
  }

  await send('Page.enable')
  await send('Runtime.enable')
  return { send, ev, logs, close }
}

// --- Build tiny Godot 4.7.2 Web probe project ---
function buildProbe(mode, outDir) {
  const projDir = join(outDir, 'proj')
  const webDir = join(outDir, 'web')
  mkdirSync(join(projDir, 'addons/anka_world/interface'), { recursive: true })
  mkdirSync(webDir, { recursive: true })

  // Always use the exact unmodified engine keep.gd (native browser localStorage mirror + IDBFS flush since round 8).
  copyFileSync(
    join(ROOT, 'game/addons/anka_world/interface/keep.gd'),
    join(projDir, 'addons/anka_world/interface/keep.gd'),
  )

  const projectGodot = `; Engine configuration file.
config_version=5

[application]
config/name="NovinoSaveProbe"
run/main_scene="res://main.tscn"
config/features=PackedStringArray("4.7", "GL Compatibility")

[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.web="gl_compatibility"
`
  writeFileSync(join(projDir, 'project.godot'), projectGodot)

  const exportPresets = `[preset.0]
name="Web"
platform="Web"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path=""

[preset.0.options]
custom_template/debug=""
custom_template/release=""
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/export_icon=false
html/custom_html_shell=""
html/head_include=""
html/canvas_resize_policy=1
html/focus_canvas_on_start=false
progressive_web_app/enabled=false
`
  writeFileSync(join(projDir, 'export_presets.cfg'), exportPresets)

  const mainTscn = `[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://main.gd" id="1"]
[node name="Main" type="Node"]
script = ExtResource("1")
`
  writeFileSync(join(projDir, 'main.tscn'), mainTscn)

  const keepLoadLine = 'const KeepImpl := preload("res://addons/anka_world/interface/keep.gd")'

  const mainGd = `extends Node

${keepLoadLine}

var keep
var busy_ms := 0
var pagehide_seq := -1
var pagehide_slot := "auto"
var _cbs := []
var _hide_cb: Variant = null


func _ready() -> void:
\tkeep = KeepImpl.new("user://probe", 2)
\tif OS.has_feature("web"):
\t\t_attach_js()
\t\t_attach_pagehide()


func _process(_dt: float) -> void:
\tif busy_ms > 0:
\t\tvar until := Time.get_ticks_usec() + busy_ms * 1000
\t\tvar acc := 0
\t\twhile Time.get_ticks_usec() < until:
\t\t\tacc = (acc * 33 + 7) & 0x7fffffff


func _attach_pagehide() -> void:
\t_hide_cb = JavaScriptBridge.create_callback(func(_args):
\t\tif pagehide_seq >= 0:
\t\t\tkeep.write(pagehide_slot, {"seq": pagehide_seq, "from": "pagehide"})
\t)
\tvar win: JavaScriptObject = JavaScriptBridge.get_interface("window")
\tif win:
\t\twin.addEventListener("pagehide", _hide_cb)
\t\twin.addEventListener("beforeunload", _hide_cb)


func _attach_js() -> void:
\tvar win: JavaScriptObject = JavaScriptBridge.get_interface("window")
\tif not win: return
\tvar api: Variant = JavaScriptBridge.create_object("Object")
\tvar reg := func(name: String, fn: Callable) -> void:
\t\tvar cb := JavaScriptBridge.create_callback(fn)
\t\t_cbs.append(cb)
\t\tapi[name] = cb
\treg.call("read", func(a):
\t\tvar slot := str(a[0]) if a.size() > 0 else "auto"
\t\tvar t0 := Time.get_ticks_usec()
\t\tvar d: Dictionary = keep.read(slot)
\t\tvar dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
\t\tvar p: String = keep.file(slot)
\t\tvar fsize := -1
\t\tif FileAccess.file_exists(p):
\t\t\tvar f := FileAccess.open(p, FileAccess.READ)
\t\t\tif f: fsize = f.get_length()
\t\tapi._res = JSON.stringify({
\t\t\t"has": not d.is_empty(),
\t\t\t"seq": int(d.get("seq", -1)) if not d.is_empty() else -1,
\t\t\t"from": str(d.get("from", "")),
\t\t\t"padLen": d.get("pad", PackedByteArray()).size() if d.get("pad") is PackedByteArray else 0,
\t\t\t"trouble": keep.trouble,
\t\t\t"fileExists": FileAccess.file_exists(p),
\t\t\t"oldExists": FileAccess.file_exists(p + ".old"),
\t\t\t"fileBytes": fsize,
\t\t\t"hasSlot": keep.has(slot),
\t\t\t"readMs": snappedf(dt_ms, 0.01),
\t\t\t"persistent": OS.is_userfs_persistent(),
\t\t})
\t)
\treg.call("write", func(a):
\t\tvar slot := str(a[0]) if a.size() > 0 else "auto"
\t\tvar seq := int(a[1]) if a.size() > 1 else 1
\t\tvar pad_n := int(a[2]) if a.size() > 2 else 0
\t\tvar payload := {"seq": seq, "from": "write"}
\t\tif pad_n > 0:
\t\t\tvar buf := PackedByteArray()
\t\t\tbuf.resize(pad_n)
\t\t\tfor i in pad_n:
\t\t\t\tbuf[i] = (i * 31 + seq) & 0xff
\t\t\tpayload["pad"] = buf
\t\tvar t0 := Time.get_ticks_usec()
\t\tvar ok: bool = keep.write(slot, payload)
\t\tvar dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
\t\tvar p: String = keep.file(slot)
\t\tvar fsize := -1
\t\tif FileAccess.file_exists(p):
\t\t\tvar f := FileAccess.open(p, FileAccess.READ)
\t\t\tif f: fsize = f.get_length()
\t\tapi._res = JSON.stringify({
\t\t\t"ok": ok,
\t\t\t"trouble": keep.trouble,
\t\t\t"writeMs": snappedf(dt_ms, 0.01),
\t\t\t"fileBytes": fsize,
\t\t})
\t)
\treg.call("remove", func(a):
\t\tvar slot := str(a[0]) if a.size() > 0 else "auto"
\t\tvar ok := false
\t\tif keep.has_method("erase"):
\t\t\tok = keep.erase(slot)
\t\telse:
\t\t\tvar p: String = keep.file(slot)
\t\t\tvar e1 := DirAccess.remove_absolute(p) if FileAccess.file_exists(p) else OK
\t\t\tvar e2 := DirAccess.remove_absolute(p + ".old") if FileAccess.file_exists(p + ".old") else OK
\t\t\tok = (e1 == OK and e2 == OK)
\t\tapi._res = JSON.stringify({"ok": ok})
\t)
\treg.call("setBusy", func(a):
\t\tbusy_ms = int(a[0]) if a.size() > 0 else 0
\t\tapi._res = str(busy_ms)
\t)
\treg.call("setPageHide", func(a):
\t\tpagehide_seq = int(a[0]) if a.size() > 0 else -1
\t\tpagehide_slot = str(a[1]) if a.size() > 1 else "auto"
\t\tapi._res = "ok"
\t)
\treg.call("writeNewerVersion", func(a):
\t\tvar slot := str(a[0]) if a.size() > 0 else "auto"
\t\tvar future := KeepImpl.new("user://probe", 99)
\t\tvar ok: bool = future.write(slot, {"seq": 9999, "from": "future"})
\t\tapi._res = JSON.stringify({"ok": ok})
\t)
\treg.call("syncStatus", func(_a):
\t\tif keep.has_method("sync_status"):
\t\t\tapi._res = JSON.stringify(keep.sync_status())
\t\telse:
\t\t\tapi._res = JSON.stringify({"supported": false})
\t)
\tapi.ready = true
\twin.saveProbe = api
`
  writeFileSync(join(projDir, 'main.gd'), mainGd)

  if (!SKIP_EXPORT || !existsSync(join(webDir, 'index.html'))) {
    const godot = findGodot()
    execFileSync(godot, ['--headless', '--audio-driver', 'Dummy', '--path', projDir, '--import'], { stdio: 'inherit' })
    execFileSync(godot, ['--headless', '--audio-driver', 'Dummy', '--path', projDir, '--export-release', 'Web', join(webDir, 'index.html')], { stdio: 'inherit' })
  }
  return webDir
}

async function waitProbeReady(b, url, timeoutMs = 30000) {
  await b.ev(`window.__probeStale = true`, { quiet: true }).catch(() => {})
  await b.send('Page.navigate', { url })
  const t0 = Date.now()
  while (Date.now() - t0 < timeoutMs) {
    const ok = await b.ev(`Boolean(!window.__probeStale && window.saveProbe && window.saveProbe.ready)`, { quiet: true }).catch(() => false)
    if (ok) return Date.now() - t0
    await new Promise((r) => setTimeout(r, 80))
  }
  throw new Error('Timed out waiting for saveProbe.ready')
}

async function reloadProbe(b, timeoutMs = 30000) {
  await b.ev(`window.__probeStale = true`, { quiet: true }).catch(() => {})
  await b.send('Page.reload', { ignoreCache: false })
  const t0 = Date.now()
  while (Date.now() - t0 < timeoutMs) {
    const ok = await b.ev(`Boolean(!window.__probeStale && window.saveProbe && window.saveProbe.ready)`, { quiet: true }).catch(() => false)
    if (ok) return Date.now() - t0
    await new Promise((r) => setTimeout(r, 80))
  }
  throw new Error('Timed out waiting for saveProbe.ready after reload')
}

async function probeCall(b, fn, ...fnArgs) {
  const argStr = fnArgs.map((a) => JSON.stringify(a)).join(', ')
  const raw = await b.ev(`(() => { window.saveProbe.${fn}(${argStr}); return window.saveProbe._res })()`)
  if (raw === undefined) {
    throw new Error(`probeCall(${fn}) returned undefined; errors=${JSON.stringify(b.logs.error.slice(-5))} exc=${JSON.stringify(b.logs.exception.slice(-5))}`)
  }
  try { return JSON.parse(raw) } catch { return raw }
}

async function clearOriginStorage(b) {
  await b.ev(`(async () => {
    try { localStorage.clear() } catch {}
    if (indexedDB.databases) {
      for (const db of await indexedDB.databases()) {
        if (db.name) await new Promise((r) => { const q = indexedDB.deleteDatabase(db.name); q.onsuccess = q.onerror = q.onblocked = r })
      }
    } else {
      await new Promise((r) => { const q = indexedDB.deleteDatabase('/userfs'); q.onsuccess = q.onerror = q.onblocked = r })
    }
    return true
  })()`)
}

async function runProbeSuite() {
  mkdirSync(OUT, { recursive: true })
  const webDir = buildProbe(MODE, OUT)
  const { server, port } = await startServer(webDir)
  const profile = mkdtempSync(join(tmpdir(), 'novino-save-chrome-'))
  const url = `http://127.0.0.1:${port}/index.html`

  const report = {
    mode: MODE,
    rounds: ROUNDS,
    delaysMs: [0, 50, 200, 500, 2000],
    idle: {},
    busy: {},
    rapidBackToBack: {},
    pagehideOnly: {},
    deleteReload: {},
    integrity: {},
    storageBlocked: {},
    timingsMs: { smallWrite: [], largeWrite220KB: [] },
    totals: { reloads: 0, missing: 0, older: 0, ok: 0 },
    consoleErrors: [],
    exceptions: [],
  }

  let b
  try {
    b = await launchChrome(profile)
    // Observe IndexedDB write transactions and GodotFS sync calls without altering behaviour.
    await b.send('Page.addScriptToEvaluateOnNewDocument', {
      source: `(() => {
        window.__idbStats = { rwTx: 0, rwDone: 0, rwAbort: 0, txMs: [] };
        const origTx = IDBDatabase.prototype.transaction;
        IDBDatabase.prototype.transaction = function(names, mode, ...rest) {
          const tx = origTx.call(this, names, mode, ...rest);
          if (mode === 'readwrite') {
            window.__idbStats.rwTx++;
            const t0 = performance.now();
            tx.addEventListener('complete', () => { window.__idbStats.rwDone++; window.__idbStats.txMs.push(+(performance.now() - t0).toFixed(2)); });
            tx.addEventListener('abort', () => { window.__idbStats.rwAbort++; });
            tx.addEventListener('error', () => { window.__idbStats.rwAbort++; });
          }
          return tx;
        };
      })()`,
    })

    await waitProbeReady(b, url)
    await clearOriginStorage(b)
    await reloadProbe(b)

    let seq = 100
    const delays = [0, 50, 200, 500, 2000]

    // 1. Idle reloads across delays (both fresh and overwrite)
    for (const delay of delays) {
      const stats = { trials: 0, ok: 0, missing: 0, older: 0, idbDoneBeforeReload: 0 }
      for (let r = 0; r < ROUNDS; r++) {
        // First round per delay starts from cleared storage to test fresh save (missing),
        // subsequent rounds overwrite previous seq to test stale save (older).
        if (r === 0) {
          await clearOriginStorage(b)
          await reloadProbe(b)
        }
        seq++
        const wr = await probeCall(b, 'write', 'auto', seq, 4096)
        report.timingsMs.smallWrite.push(wr.writeMs)
        if (delay > 0) await new Promise((res) => setTimeout(res, delay))
        const idb = await b.ev(`window.__idbStats`)
        if (idb && idb.rwDone > 0) stats.idbDoneBeforeReload++
        await reloadProbe(b)
        const rd = await probeCall(b, 'read', 'auto')
        stats.trials++
        report.totals.reloads++
        if (!rd.has) { stats.missing++; report.totals.missing++ }
        else if (rd.seq < seq) { stats.older++; report.totals.older++ }
        else if (rd.seq === seq) { stats.ok++; report.totals.ok++ }
        else { stats.older++; report.totals.older++ }
      }
      report.idle[String(delay)] = stats
    }

    // 2. Busy page (80 ms/frame CPU work + 220 KB realistic save payload)
    for (const delay of delays) {
      const stats = { trials: 0, ok: 0, missing: 0, older: 0 }
      for (let r = 0; r < ROUNDS; r++) {
        if (r === 0) {
          await clearOriginStorage(b)
          await reloadProbe(b)
        }
        await probeCall(b, 'setBusy', 80)
        seq++
        const wr = await probeCall(b, 'write', 'auto', seq, 220000)
        report.timingsMs.largeWrite220KB.push(wr.writeMs)
        if (delay > 0) await new Promise((res) => setTimeout(res, delay))
        await reloadProbe(b)
        const rd = await probeCall(b, 'read', 'auto')
        stats.trials++
        report.totals.reloads++
        if (!rd.has) { stats.missing++; report.totals.missing++ }
        else if (rd.seq < seq) { stats.older++; report.totals.older++ }
        else if (rd.seq === seq && rd.padLen === 220000) { stats.ok++; report.totals.ok++ }
        else { stats.older++; report.totals.older++ }
      }
      report.busy[String(delay)] = stats
    }

    // 3. Rapid back-to-back writes (hand + auto, and auto twice within 5ms while sync may be running)
    {
      const stats = { trials: 0, ok: 0, missing: 0, older: 0, alreadySyncingErrors: 0 }
      const errBefore = b.logs.error.length
      for (let r = 0; r < 6; r++) {
        if (r === 0) {
          await clearOriginStorage(b)
          await reloadProbe(b)
        }
        const seqHand = ++seq
        const seqAuto1 = ++seq
        const seqAuto2 = ++seq
        await probeCall(b, 'write', 'hand', seqHand, 16000)
        await probeCall(b, 'write', 'auto', seqAuto1, 16000)
        await new Promise((res) => setTimeout(res, 5))
        await probeCall(b, 'write', 'auto', seqAuto2, 16000)
        await new Promise((res) => setTimeout(res, r % 2 === 0 ? 0 : 200))
        await reloadProbe(b)
        const rdH = await probeCall(b, 'read', 'hand')
        const rdA = await probeCall(b, 'read', 'auto')
        stats.trials++
        report.totals.reloads++
        if (!rdH.has || !rdA.has) { stats.missing++; report.totals.missing++ }
        else if (rdH.seq !== seqHand || rdA.seq !== seqAuto2) { stats.older++; report.totals.older++ }
        else { stats.ok++; report.totals.ok++ }
      }
      stats.alreadySyncingErrors = b.logs.error.slice(errBefore).filter((e) => e.includes('Already syncing')).length
      report.rapidBackToBack = stats
    }

    // 4. Pagehide-only save (no prior write of the new seq; relies on pagehide listener)
    {
      const stats = { trials: 0, ok: 0, missing: 0, older: 0 }
      for (let r = 0; r < 5; r++) {
        if (r === 0) {
          await clearOriginStorage(b)
          await reloadProbe(b)
        }
        seq++
        await probeCall(b, 'setPageHide', seq, 'auto')
        await reloadProbe(b)
        const rd = await probeCall(b, 'read', 'auto')
        stats.trials++
        report.totals.reloads++
        if (!rd.has) { stats.missing++; report.totals.missing++ }
        else if (rd.seq < seq) { stats.older++; report.totals.older++ }
        else { stats.ok++; report.totals.ok++ }
      }
      report.pagehideOnly = stats
    }

    // 5. Delete then reload at 0, 50, 500 ms (while page is busy so IDBFS cannot finish before 0/50 ms reload)
    {
      const stats = { trials: 0, deleted: 0, resurrected: 0 }
      for (const delay of [0, 50, 500]) {
        for (let r = 0; r < 2; r++) {
          seq++
          await probeCall(b, 'setBusy', 0)
          await probeCall(b, 'write', 'auto', seq, 2048)
          // Wait for save to settle in IndexedDB first so delete must genuinely remove persisted data.
          await new Promise((res) => setTimeout(res, 600))
          await reloadProbe(b)
          const beforeDel = await probeCall(b, 'read', 'auto')
          if (!beforeDel.has) continue
          await probeCall(b, 'setBusy', 80)
          await probeCall(b, 'remove', 'auto')
          if (delay > 0) await new Promise((res) => setTimeout(res, delay))
          await reloadProbe(b)
          const afterDel = await probeCall(b, 'read', 'auto')
          stats.trials++
          if (afterDel.has) stats.resurrected++
          else stats.deleted++
        }
      }
      report.deleteReload = stats
    }

    // 6. Integrity & edge-case checks (only meaningful in fixed mode, recorded in both)
    if (MODE === 'fixed') {
      // 6a) Corrupt localStorage backup must NEVER replace a valid IndexedDB save
      await clearOriginStorage(b)
      await reloadProbe(b)
      seq++
      await probeCall(b, 'write', 'auto', seq, 2048)
      await new Promise((res) => setTimeout(res, 600))
      await b.ev(`(() => {
        for (const k of Object.keys(localStorage)) {
          if (k.includes('probe.auto')) localStorage.setItem(k, 'CORRUPTED_BASE64!!!');
        }
      })()`)
      await reloadProbe(b)
      const afterCorrupt = await probeCall(b, 'read', 'auto')
      report.integrity.corruptBackupIgnored = afterCorrupt.has && afterCorrupt.seq === seq

      // 6b) Older localStorage backup must NEVER replace a newer IndexedDB save
      const olderLs = await b.ev(`(() => {
        const out = {};
        for (const k of Object.keys(localStorage)) if (k.includes('probe.auto')) out[k] = localStorage.getItem(k);
        return out;
      })()`)
      const newerSeq = ++seq
      await probeCall(b, 'write', 'auto', newerSeq, 2048)
      await new Promise((res) => setTimeout(res, 600))
      // Restore older snapshot into localStorage, reload, verify newerSeq still wins
      await b.ev(`((old) => { for (const [k, v] of Object.entries(old)) localStorage.setItem(k, v); })(${JSON.stringify(olderLs)})`)
      await reloadProbe(b)
      const afterStaleLs = await probeCall(b, 'read', 'auto')
      report.integrity.staleBackupIgnored = afterStaleLs.has && afterStaleLs.seq === newerSeq

      // 6c) Newer save format version (> 2) must be refused and never overwritten
      await clearOriginStorage(b)
      await reloadProbe(b)
      await probeCall(b, 'writeNewerVersion', 'auto')
      await reloadProbe(b)
      const rdFuture = await probeCall(b, 'read', 'auto')
      const wrOverFuture = await probeCall(b, 'write', 'auto', ++seq, 512)
      report.integrity.newerVersionProtected = (!rdFuture.has && rdFuture.trouble.includes('newer version') && !wrOverFuture.ok)

      // 6d) Pure localStorage recovery when IndexedDB is wiped
      await clearOriginStorage(b)
      await reloadProbe(b)
      const lsOnlySeq = ++seq
      await probeCall(b, 'write', 'auto', lsOnlySeq, 4096)
      await b.ev(`(async () => {
        if (indexedDB.databases) {
          for (const db of await indexedDB.databases()) {
            if (db.name) await new Promise((r) => { const q = indexedDB.deleteDatabase(db.name); q.onsuccess = q.onerror = q.onblocked = r })
          }
        } else {
          await new Promise((r) => { const q = indexedDB.deleteDatabase('/userfs'); q.onsuccess = q.onerror = q.onblocked = r })
        }
      })()`)
      await reloadProbe(b)
      const rdLsRecover = await probeCall(b, 'read', 'auto')
      report.integrity.localStorageRecovery = Boolean(rdLsRecover.has && rdLsRecover.seq === lsOnlySeq && rdLsRecover.fileExists)

      // 6e) Sync completion status reports synced === true once IDBFS finishes
      await clearOriginStorage(b)
      await reloadProbe(b)
      await probeCall(b, 'write', 'auto', ++seq, 4096)
      let syncDone = null
      for (let i = 0; i < 40; i++) {
        await new Promise((res) => setTimeout(res, 50))
        const st = await probeCall(b, 'syncStatus')
        if (st && st.completed >= 1 && st.synced) { syncDone = st; break }
      }
      report.integrity.syncCompletionKnown = Boolean(syncDone && syncDone.synced && !syncDone.lastError)

      // 6e) Storage refused:
      //  (i) Only localStorage throws QuotaExceededError while IDBFS works -> succeeds via IDBFS
      await clearOriginStorage(b)
      await reloadProbe(b)
      await b.ev(`(() => {
        Storage.prototype.setItem = () => { throw new DOMException('Quota exceeded', 'QuotaExceededError'); };
      })()`)
      const wrLsOnly = await probeCall(b, 'write', 'auto', ++seq, 2048)
      const rdMem1 = await probeCall(b, 'read', 'auto')

      //  (ii) Both localStorage AND IDBFS refuse writes -> returns false with STORAGE_BLOCKED, game goes on
      await b.ev(`(() => {
        IDBObjectStore.prototype.put = function() {
          try { this.transaction.abort(); } catch {}
          throw new DOMException('Quota exceeded', 'QuotaExceededError');
        };
      })()`)
      // Trigger one sync failure so IDBFS refusal is observed, then verify honest false + trouble
      await probeCall(b, 'write', 'auto', ++seq, 2048)
      await new Promise((res) => setTimeout(res, 250))
      const wrBoth = await probeCall(b, 'write', 'auto', ++seq, 2048)
      const rdMem2 = await probeCall(b, 'read', 'auto')
      report.storageBlocked = {
        lsOnlyWriteOk: wrLsOnly.ok,
        lsOnlyReadableInSession: rdMem1.has,
        bothBlockedWriteOk: wrBoth.ok,
        bothBlockedTrouble: wrBoth.trouble,
        bothBlockedReadableInSession: rdMem2.has && rdMem2.seq === seq,
      }
    }

    report.consoleErrors = b.logs.error
    report.exceptions = b.logs.exception

    const median = (arr) => {
      if (!arr.length) return 0
      const s = [...arr].sort((a, c) => a - c)
      return s[Math.floor(s.length / 2)]
    }
    report.timingsMs.smallWriteMedian = median(report.timingsMs.smallWrite)
    report.timingsMs.smallWriteMax = report.timingsMs.smallWrite.length ? Math.max(...report.timingsMs.smallWrite) : 0
    report.timingsMs.largeWrite220KBMedian = median(report.timingsMs.largeWrite220KB)
    report.timingsMs.largeWrite220KBMax = report.timingsMs.largeWrite220KB.length ? Math.max(...report.timingsMs.largeWrite220KB) : 0

    writeFileSync(join(OUT, 'report.json'), JSON.stringify(report, null, 2) + '\n')
    console.log(JSON.stringify({
      mode: report.mode,
      totals: report.totals,
      idle: report.idle,
      busy: report.busy,
      rapidBackToBack: report.rapidBackToBack,
      pagehideOnly: report.pagehideOnly,
      deleteReload: report.deleteReload,
      integrity: report.integrity,
      storageBlocked: report.storageBlocked,
      timings: {
        smallWriteMedian: report.timingsMs.smallWriteMedian,
        smallWriteMax: report.timingsMs.smallWriteMax,
        largeWrite220KBMedian: report.timingsMs.largeWrite220KBMedian,
        largeWrite220KBMax: report.timingsMs.largeWrite220KBMax,
      },
      consoleErrorCount: report.consoleErrors.length,
      exceptionCount: report.exceptions.length,
    }, null, 2))

    if (MODE === 'fixed') {
      const ok = report.totals.reloads >= 50
        && report.totals.missing === 0
        && report.totals.older === 0
        && report.deleteReload.resurrected === 0
        && report.integrity.corruptBackupIgnored
        && report.integrity.staleBackupIgnored
        && report.integrity.newerVersionProtected
        && report.integrity.localStorageRecovery
        && report.integrity.syncCompletionKnown
        && report.storageBlocked.lsOnlyWriteOk
        && !report.storageBlocked.bothBlockedWriteOk
        && report.storageBlocked.bothBlockedTrouble === 'This browser blocked saving'
        && report.storageBlocked.bothBlockedReadableInSession
        && report.exceptions.length === 0
      process.exitCode = ok ? 0 : 1
    }
  } finally {
    if (b) await b.close()
    server.close()
    rmSync(profile, { recursive: true, force: true })
  }
}

async function runRealGameCheck() {
  if (!PAGE) throw new Error('--mode game requires --page /path/to/site')
  mkdirSync(OUT, { recursive: true })
  const { server, port } = await startServer(PAGE)
  const profile = mkdtempSync(join(tmpdir(), 'novino-save-game-'))
  const url = `http://127.0.0.1:${port}/?harness=1`
  const report = { mode: 'game', page: PAGE, trials: [], consoleErrors: [], exceptions: [] }

  let b
  try {
    b = await launchChrome(profile, '1280,720')
    const waitGame = async (timeoutS = 360) => {
      const t0 = Date.now()
      while ((Date.now() - t0) / 1000 < timeoutS) {
        await new Promise((r) => setTimeout(r, 300))
        const ready = await b.ev(`Boolean(!window.__gameStale && document.getElementById('wait') === null && window.novino)`, { quiet: true }).catch(() => false)
        if (ready) return +((Date.now() - t0) / 1000).toFixed(2)
      }
      throw new Error('Timed out waiting for Novino title')
    }
    const getState = async () => {
      const raw = await b.ev(`(() => { window.novino.state(); return window.novino._state || '{}' })()`)
      return JSON.parse(raw)
    }

    await b.send('Page.navigate', { url })
    report.coldBootS = await waitGame()

    // Test 2 immediate reloads in the real game: 0 ms (fresh save) and 50 ms (overwrite + F5 hand save)
    const spots = [
      { delayMs: 0, x: -610.0, z: 621.0, hour: 14.25, alsoF5: false },
      { delayMs: 50, x: 752.0, z: 240.0, hour: 17.5, alsoF5: true },
    ]
    for (const sp of spots) {
      await b.ev(`window.novino.goto(${JSON.stringify(JSON.stringify({ x: sp.x, z: sp.z, hour: sp.hour, rain: 0.0, vehicle: 'foot' }))})`)
      // Wait for lazy volumes + goto teleport to finish before saving.
      let before = await getState()
      for (let i = 0; i < 120; i++) {
        await new Promise((r) => setTimeout(r, 250))
        before = await getState()
        const d = Math.hypot((before.pos?.[0] ?? 0) - sp.x, (before.pos?.[2] ?? 0) - sp.z)
        if (before.started && !before.menuVisible && d < 5.0 && Math.abs((before.hour ?? -99) - sp.hour) < 0.2) break
      }
      await new Promise((r) => setTimeout(r, 500))
      before = await getState()
      if (sp.alsoF5) {
        await b.send('Input.dispatchKeyEvent', { type: 'keyDown', code: 'F5', key: 'F5', windowsVirtualKeyCode: 116, nativeVirtualKeyCode: 116 })
        await new Promise((r) => setTimeout(r, 60))
        await b.send('Input.dispatchKeyEvent', { type: 'keyUp', code: 'F5', key: 'F5', windowsVirtualKeyCode: 116, nativeVirtualKeyCode: 116 })
      }
      await b.ev(`window.novino.saveNow()`)
      const lsSizes = await b.ev(`(() => {
        const out = {};
        for (const k of Object.keys(localStorage)) if (k.startsWith('atum-keep:')) out[k] = (localStorage.getItem(k) || '').length;
        return out;
      })()`)
      if (sp.delayMs > 0) await new Promise((r) => setTimeout(r, sp.delayMs))
      await b.ev(`window.__gameStale = true`, { quiet: true }).catch(() => {})
      await b.send('Page.reload', { ignoreCache: false })
      const warmS = await waitGame()
      await new Promise((r) => setTimeout(r, 500))
      const titleSt = await getState()
      const hasContinue = await b.ev(`(() => {
        if (!window.novino || !window.novino.hasSave) return null;
        window.novino.hasSave();
        return window.novino._last;
      })()`)
      // Press Continue via ArrowDown + Enter on canvas
      await b.send('Input.dispatchMouseEvent', { type: 'mousePressed', x: 1050, y: 360, button: 'left', clickCount: 1 })
      await b.send('Input.dispatchMouseEvent', { type: 'mouseReleased', x: 1050, y: 360, button: 'left', clickCount: 1 })
      await new Promise((r) => setTimeout(r, 200))
      for (const [code, key, kc] of [['ArrowDown', 'ArrowDown', 40], ['Enter', 'Enter', 13]]) {
        await b.send('Input.dispatchKeyEvent', { type: 'keyDown', code, key, windowsVirtualKeyCode: kc, nativeVirtualKeyCode: kc })
        await new Promise((r) => setTimeout(r, 80))
        await b.send('Input.dispatchKeyEvent', { type: 'keyUp', code, key, windowsVirtualKeyCode: kc, nativeVirtualKeyCode: kc })
        await new Promise((r) => setTimeout(r, 200))
      }
      let after = await getState()
      for (let i = 0; i < 40; i++) {
        await new Promise((r) => setTimeout(r, 400))
        after = await getState()
        if (!after.menuVisible && !after.curtainBusy) break
      }
      const dist = Math.hypot((after.pos?.[0] ?? 0) - (before.pos?.[0] ?? 0), (after.pos?.[2] ?? 0) - (before.pos?.[2] ?? 0))
      const hourDiff = Math.abs((after.hour ?? -99) - (before.hour ?? 0))
      report.trials.push({
        delayMs: sp.delayMs,
        warmBootS: warmS,
        titleStarted: titleSt.started,
        hasSave: titleSt.hasSave,
        hasContinue,
        lsSizes,
        menuClosed: !after.menuVisible,
        savedPos: before.pos,
        loadedPos: after.pos,
        distM: +dist.toFixed(2),
        savedHour: before.hour,
        loadedHour: after.hour,
        hourDiff: +hourDiff.toFixed(3),
        ok: Boolean(titleSt.started && titleSt.hasSave && !after.menuVisible && dist < 3.0 && hourDiff < 0.05),
      })
    }

    // Legacy novino-keep: -> atum-keep: one-time browser migration trial.
    const migSeed = await b.ev(`(() => {
      const moved = [];
      for (const k of Object.keys(localStorage)) {
        if (!k.startsWith('atum-keep:')) continue;
        const v = localStorage.getItem(k);
        const oldK = 'novino-keep:' + k.slice('atum-keep:'.length);
        localStorage.setItem(oldK, v);
        localStorage.removeItem(k);
        moved.push(oldK);
      }
      return moved;
    })()`)
    await b.ev(`window.__gameStale = true`, { quiet: true }).catch(() => {})
    await b.send('Page.reload', { ignoreCache: false })
    const migBootS = await waitGame()
    await new Promise((r) => setTimeout(r, 500))
    const migSt = await getState()
    const migAfter = await b.ev(`(() => {
      const out = {};
      for (const k of Object.keys(localStorage)) if (k.startsWith('atum-keep:')) out[k] = (localStorage.getItem(k) || '').length;
      return out;
    })()`)
    report.migration = {
      seededOldKeys: migSeed,
      warmBootS: migBootS,
      hasSave: migSt.hasSave,
      migratedKeys: migAfter,
      ok: Boolean(migSeed.length > 0 && Object.keys(migAfter).length > 0 && migSt.hasSave),
    }
    report.consoleErrors = b.logs.error
    report.exceptions = b.logs.exception
    writeFileSync(join(OUT, 'report.json'), JSON.stringify(report, null, 2) + '\n')
    console.log(JSON.stringify(report, null, 2))
    process.exitCode = report.trials.every((t) => t.ok) && report.migration.ok ? 0 : 1
  } finally {
    if (b) await b.close()
    server.close()
    rmSync(profile, { recursive: true, force: true })
  }
}

if (MODE === 'game') {
  await runRealGameCheck()
} else if (MODE === 'raw' || MODE === 'fixed') {
  await runProbeSuite()
} else {
  console.error(`Unknown --mode: ${MODE}. Use raw, fixed, or game.`)
  process.exit(2)
}
