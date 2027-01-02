#!/usr/bin/env node
// Portable Chrome WebGL 2 verifier, matched-view capturer, and cost measurer for Novino.
// Works on Linux (GTX 1650 / Xvfb) and macOS (Apple Silicon / Metal) with plain Node 20+ and Chrome.
//
//   node tools/web_bench.mjs --page /path/to/site --out /path/to/out --mode play
//   node tools/web_bench.mjs --page /path/to/site --out /path/to/out --mode views --views tests/web_views.json
//   node tools/web_bench.mjs --page /path/to/site --out /path/to/out --mode measure --vsync-off --rounds 3
//   node tools/web_bench.mjs --page /path/to/site --out /path/to/out --mode all
//
// Never uses hardcoded machine paths. Serves --page on 127.0.0.1 on an ephemeral port and closes Chrome and server on exit.

import { createServer } from 'node:http'
import { spawn } from 'node:child_process'
import {
  closeSync, createReadStream, existsSync, fstatSync, mkdirSync, mkdtempSync,
  openSync, readFileSync, realpathSync, rmSync, statSync, writeFileSync,
} from 'node:fs'
import { extname, join, resolve, sep } from 'node:path'
import { homedir, loadavg, platform, tmpdir } from 'node:os'
import { pipeline } from 'node:stream'
import { createBrotliDecompress } from 'node:zlib'
import { execSync } from 'node:child_process'

const args = process.argv.slice(2)
const opt = (flag, def = null) => {
  const i = args.indexOf(flag)
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def
}
const has = (flag) => args.includes(flag)

const PAGE = opt('--page')
const OUT = opt('--out')
const MODE = opt('--mode', 'play')
const VIEWS_FILE = opt('--views', resolve('tests/web_views.json'))
function findProbe() {
  const candidates = [
    opt('--probe'),
    process.env.NOVINO_ATUM_LOCAL ? join(process.env.NOVINO_ATUM_LOCAL, 'tools/play/web/probe.js') : null,
    resolve('atum/tools/play/web/probe.js'),
    resolve('../novino-engine-web/tools/play/web/probe.js'),
    resolve('../novino-engine/tools/play/web/probe.js'),
    join(homedir(), 'Projects/novino-engine-web/tools/play/web/probe.js'),
    join(homedir(), 'Projects/novino-engine/tools/play/web/probe.js'),
  ].filter(Boolean)
  for (const c of candidates) if (existsSync(c)) return c
  return null
}
const PROBE_FILE = findProbe()
const VSYNC_OFF = has('--vsync-off') || MODE === 'measure' || MODE === 'all' || MODE === 'bench'
const ROUNDS = Number(opt('--rounds', '3'))
const SAMPLE_SEC = Number(opt('--sample-sec', '2.0'))
const MIN_FRAMES = Number(opt('--min-frames', '0'))
const NO_PROBE = has('--no-probe')
const SOAK_SEC = Number(opt('--soak-sec', '0'))
const EXTRA_QUERY = opt('--query', '')

if (!PAGE || !OUT) {
  console.error('Usage: node tools/web_bench.mjs --page FOLDER --out FOLDER [--mode play|views|measure|all] [--views FILE] [--probe FILE] [--chrome BIN] [--vsync-off] [--rounds 3] [--soak-sec 0]')
  process.exit(2)
}

mkdirSync(OUT, { recursive: true })

// --- Host load & memory snapshot (Linux + macOS) ---
function hostStats() {
  const load = loadavg().map((n) => +n.toFixed(2))
  let memAvailMiB = null, swapUsedMiB = null
  try {
    if (platform() === 'linux') {
      const text = readFileSync('/proc/meminfo', 'utf8')
      const get = (k) => Number(text.match(new RegExp(`^${k}:\\s+(\\d+)`, 'm'))?.[1] || 0)
      memAvailMiB = Math.round(get('MemAvailable') / 1024)
      swapUsedMiB = Math.round((get('SwapTotal') - get('SwapFree')) / 1024)
    } else if (platform() === 'darwin') {
      const vm = execSync('vm_stat', { encoding: 'utf8' })
      const ps = Number(vm.match(/page size of (\d+)/)?.[1] || 16384)
      const pages = (k) => Number(vm.match(new RegExp(`${k}:\\s+(\\d+)`))?.[1] || 0)
      memAvailMiB = Math.round((pages('Pages free') + pages('Pages inactive') + pages('Pages speculative')) * ps / (1024 * 1024))
      const sw = execSync('sysctl -n vm.swapusage', { encoding: 'utf8' })
      const m = sw.match(/used\s*=\s*([\d.]+)([MG])/)
      if (m) swapUsedMiB = Math.round(Number(m[1]) * (m[2] === 'G' ? 1024 : 1))
    }
  } catch {}
  return { load1: load[0], load5: load[1], memAvailMiB, swapUsedMiB, at: new Date().toISOString() }
}

// --- Minimal Brotli loopback server matching tools/play/web/serve.mjs ---
const KINDS = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.wasm': 'application/wasm', '.png': 'image/png', '.json': 'application/json',
  '.txt': 'text/plain; charset=utf-8', '.css': 'text/css; charset=utf-8',
  '.webp': 'image/webp', '.jpg': 'image/jpeg',
}
const VERSION_RE = /^(?:v|parts|part)-[0-9a-f]{12}$/
const PIECE_RE = /^[0-9a-f]{20}$/

function startServer(folder) {
  const root = realpathSync(folder)
  const server = createServer((req, res) => {
    if (req.method !== 'GET' && req.method !== 'HEAD') return res.writeHead(405).end()
    let file
    try {
      const { pathname, search } = new URL(req.url, 'http://x')
      file = join(root, decodeURIComponent(pathname))
      file = existsSync(file) || !existsSync(file + '.br') ? realpathSync(file) : realpathSync(file + '.br').slice(0, -3)
      if ((file === root || file.startsWith(root + sep)) && existsSync(file) && statSync(file).isDirectory()) {
        file = realpathSync(join(file, 'index.html'))
        if (!pathname.endsWith('/')) return res.writeHead(302, { location: `./${pathname.split('/').at(-1)}/${search}` }).end()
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
    const { size, mtimeMs } = fstatSync(fd)
    const relParts = file.slice(root.length + 1).split(sep)
    const immutable = relParts.slice(0, -1).some((p) => VERSION_RE.test(p)) || (relParts.length >= 2 && relParts.at(-2) === 'p' && PIECE_RE.test(relParts.at(-1)))
    const etag = `"${unpack ? 'u' : ''}${size.toString(36)}-${Math.floor(mtimeMs).toString(36)}"`
    const headers = {
      'content-type': KINDS[extname(file)] ?? 'application/octet-stream',
      'cache-control': immutable ? 'public, max-age=31536000, immutable' : 'no-cache',
      etag, vary: 'accept-encoding', 'x-content-type-options': 'nosniff',
    }
    if (req.headers['if-none-match'] === etag) { closeSync(fd); return res.writeHead(304, headers).end() }
    res.writeHead(200, { ...headers, ...(unpack ? {} : { 'content-length': size }), ...(packed ? { 'content-encoding': 'br' } : {}) })
    if (req.method === 'HEAD') { closeSync(fd); return res.end() }
    pipeline([createReadStream(null, { fd, highWaterMark: 256 * 1024 }), ...(unpack ? [createBrotliDecompress()] : []), res], () => {})
  })
  return new Promise((res, rej) => {
    server.on('error', rej)
    server.listen(0, '127.0.0.1', () => res({ server, port: server.address().port }))
  })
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

async function launchChrome(profile, { vsyncOff = false } = {}) {
  const bin = findChrome()
  const env = { ...process.env }
  const chromeArgs = [
    '--headless=new',
    '--no-sandbox',
    '--no-first-run',
    '--ignore-gpu-blocklist',
    '--enable-webgl',
    '--enable-precise-memory-info',
    '--window-size=1280,720',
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
  if (vsyncOff) chromeArgs.push('--disable-gpu-vsync', '--disable-frame-rate-limit')
  chromeArgs.push('about:blank')

  const proc = spawn(bin, chromeArgs, { env, stdio: ['ignore', 'pipe', 'pipe'] })
  let wsUrl = '', errLog = ''
  proc.stderr.on('data', (d) => {
    const s = d.toString()
    errLog += s
    const m = s.match(/DevTools listening on (ws:\/\/[^\s]+)/)
    if (m) wsUrl = m[1]
  })
  for (let i = 0; i < 600 && !wsUrl; i++) await new Promise((r) => setTimeout(r, 100))
  if (!wsUrl) { proc.kill('SIGTERM'); throw new Error('Chrome DevTools failed:\n' + errLog.slice(-1500)) }
  const port = new URL(wsUrl).port
  const pages = await (await fetch(`http://127.0.0.1:${port}/json`)).json()
  const ws = new WebSocket(pages[0].webSocketDebuggerUrl)
  await new Promise((r) => ws.addEventListener('open', r, { once: true }))

  let nextId = 1
  const pending = new Map()
  const logs = { error: [], warn: [], exception: [], failedReq: [], crashed: false }
  ws.addEventListener('message', (ev) => {
    const m = JSON.parse(ev.data)
    if (m.id && pending.has(m.id)) {
      const { res, rej } = pending.get(m.id)
      pending.delete(m.id)
      m.error ? rej(new Error(m.error.message)) : res(m.result)
    } else if (m.method === 'Inspector.targetCrashed') {
      logs.crashed = true
      logs.error.push('[cdp] Inspector.targetCrashed')
    } else if (m.method === 'Runtime.consoleAPICalled') {
      const txt = (m.params.args || []).map((a) => a.value ?? a.description ?? '').join(' ')
      if (m.params.type === 'error') logs.error.push(txt)
      else if (m.params.type === 'warning') logs.warn.push(txt)
    } else if (m.method === 'Runtime.exceptionThrown') {
      logs.exception.push(m.params.exceptionDetails?.exception?.description || m.params.exceptionDetails?.text || 'exception')
    } else if (m.method === 'Log.entryAdded') {
      if (m.params.entry.level === 'error') logs.error.push(`[${m.params.entry.source}] ${m.params.entry.text}`)
      else if (m.params.entry.level === 'warning') logs.warn.push(`[${m.params.entry.source}] ${m.params.entry.text}`)
    } else if (m.method === 'Network.loadingFailed') {
      logs.failedReq.push(`${m.params.errorText} (${m.params.type})`)
    }
  })

  const send = (method, params = {}) => new Promise((res, rej) => {
    const id = nextId++
    pending.set(id, { res, rej })
    ws.send(JSON.stringify({ id, method, params }))
  })
  const ev = async (expr) => {
    const res = await send('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true })
    if (res?.exceptionDetails) {
      logs.exception.push(res.exceptionDetails.exception?.description || res.exceptionDetails.text || expr.slice(0, 80))
      return undefined
    }
    return res?.result?.value
  }
  const shot = async (relName) => {
    const full = join(OUT, relName)
    mkdirSync(resolve(full, '..'), { recursive: true })
    const r = await send('Page.captureScreenshot', { format: 'png' })
    writeFileSync(full, Buffer.from(r.data, 'base64'))
    return full
  }
  const key = async (code, keyStr, keyCode, holdMs = 80) => {
    await send('Input.dispatchKeyEvent', { type: 'keyDown', code, key: keyStr, windowsVirtualKeyCode: keyCode, nativeVirtualKeyCode: keyCode })
    await new Promise((r) => setTimeout(r, holdMs))
    await send('Input.dispatchKeyEvent', { type: 'keyUp', code, key: keyStr, windowsVirtualKeyCode: keyCode, nativeVirtualKeyCode: keyCode })
  }
  const click = async (x, y) => {
    await send('Input.dispatchMouseEvent', { type: 'mouseMoved', x, y })
    await send('Input.dispatchMouseEvent', { type: 'mousePressed', x, y, button: 'left', clickCount: 1 })
    await new Promise((r) => setTimeout(r, 60))
    await send('Input.dispatchMouseEvent', { type: 'mouseReleased', x, y, button: 'left', clickCount: 1 })
  }
  const drag = async (x0, y0, dx, dy, steps = 8) => {
    for (let i = 1; i <= steps; i++) {
      await send('Input.dispatchMouseEvent', { type: 'mouseMoved', x: x0 + dx * i / steps, y: y0 + dy * i / steps, movementX: dx / steps, movementY: dy / steps })
      await new Promise((r) => setTimeout(r, 25))
    }
  }
  const close = async () => {
    try { ws.close() } catch {}
    try { proc.kill('SIGTERM') } catch {}
    await new Promise((r) => setTimeout(r, 400))
  }

  await send('Page.enable')
  await send('Runtime.enable')
  await send('Log.enable')
  await send('Network.enable')
  await send('Emulation.setDeviceMetricsOverride', { width: 1280, height: 720, deviceScaleFactor: 1, mobile: false })

  // Inject probe.js (if measuring) and WebGL adapter / shader-link / audio / frame-timing hooks.
  let initScript = ''
  if (!NO_PROBE && VSYNC_OFF && PROBE_FILE && existsSync(PROBE_FILE)) initScript += readFileSync(PROBE_FILE, 'utf8') + ';\n'
  initScript += `(() => {
    const shaderStats = window.__novinoShaders = { bootLinks: 0, bootMs: 0, playLinks: 0, playMs: 0, maxPlayMs: 0, pauses: [] };
    window.__novinoInPlay = false;
    const proto = WebGL2RenderingContext.prototype;
    const origLink = proto.linkProgram;
    proto.linkProgram = function(p) {
      const t0 = performance.now();
      const res = origLink.call(this, p);
      const dt = performance.now() - t0;
      if (window.__novinoInPlay) {
        shaderStats.playLinks++;
        shaderStats.playMs += dt;
        if (dt > shaderStats.maxPlayMs) shaderStats.maxPlayMs = dt;
        if (dt >= 5) shaderStats.pauses.push(+dt.toFixed(1));
      } else {
        shaderStats.bootLinks++;
        shaderStats.bootMs += dt;
      }
      return res;
    };
    const origGetCtx = HTMLCanvasElement.prototype.getContext;
    HTMLCanvasElement.prototype.getContext = function(type, opts) {
      const ctx = origGetCtx.call(this, type, opts);
      if (ctx && (type === 'webgl2' || type === 'experimental-webgl2') && !window.__novinoGL) {
        window.__novinoGL = ctx;
        const dbg = ctx.getExtension('WEBGL_debug_renderer_info');
        window.__glAdapter = dbg ? ctx.getParameter(dbg.UNMASKED_RENDERER_WEBGL) : ctx.getParameter(ctx.RENDERER);
        window.__glUnits = ctx.getParameter(ctx.MAX_TEXTURE_IMAGE_UNITS);
      }
      return ctx;
    };
    const origAC = window.AudioContext || window.webkitAudioContext;
    if (origAC) {
      const Wrapped = function(...a) { const c = new origAC(...a); window.__audioCtx = c; return c; };
      Wrapped.prototype = origAC.prototype;
      window.AudioContext = Wrapped;
    }
    // Frame sampler (wall interval + total main-thread rAF duration per distinct animation frame).
    const origRaf = window.requestAnimationFrame.bind(window);
    window.__sampleFrames = null;
    let lastT = 0;
    window.requestAnimationFrame = (cb) => origRaf((now) => {
      const t0 = performance.now();
      try { return cb(now); } finally {
        const cpu = performance.now() - t0;
        const sf = window.__sampleFrames;
        if (sf) {
          if (now === lastT && sf.cpu.length > 0) {
            sf.cpu[sf.cpu.length - 1] += cpu;
          } else {
            if (lastT > 0 && now > lastT) sf.dt.push(now - lastT);
            sf.cpu.push(cpu);
          }
        }
        if (now > lastT) lastT = now;
      }
    });
  })();`
  await send('Page.addScriptToEvaluateOnNewDocument', { source: initScript })

  return { send, ev, shot, key, click, drag, logs, close }
}

async function waitReady(b, url, timeoutSec = 420, { captureLoading = false } = {}) {
  await b.ev(`window.__prevBenchPage = true`).catch(() => {})
  const t0 = Date.now()
  let capturedLoading = false
  await b.send('Page.navigate', { url })
  for (let i = 0; i < timeoutSec * 2; i++) {
    await new Promise((r) => setTimeout(r, 500))
    const st = await b.ev(`(() => ({
      prev: !!window.__prevBenchPage,
      wait: !!document.getElementById('wait'),
      retry: document.getElementById('retry') ? !document.getElementById('retry').hidden : false,
      say: document.getElementById('say')?.textContent || '',
      title: document.title || '',
      heading: document.getElementById('title')?.textContent || '',
      hasHarness: !!window.novino,
      boot: window.atumBoot || null,
      renderer: window.atumRenderer || null,
      adapter: window.__glAdapter || null,
      units: window.__glUnits || 0,
      audio: window.__audioCtx?.state || 'none',
      soundHintHidden: document.getElementById('sound')?.hidden ?? true,
      soundHintText: document.getElementById('sound')?.textContent || '',
    }))()`)
    if (!st || st.prev) continue
    if (captureLoading && !capturedLoading && st && st.wait && st.heading) {
      await b.shot('play_00_loading.png')
      capturedLoading = true
    }
    if (st && st.retry) throw new Error('Page failed with retry: ' + st.say)
    if (st && !st.wait && st.hasHarness) {
      const elapsedS = +((Date.now() - t0) / 1000).toFixed(2)
      const branding = await b.ev(`(async () => {
        const checkImg = async (href) => {
          if (!href) return { href, ok: false }
          const r = await fetch(href)
          const buf = r.ok ? await r.arrayBuffer() : new ArrayBuffer(0)
          return { href, status: r.status, ok: r.ok, bytes: buf.byteLength }
        }
        const iconHref = document.querySelector('link[rel="icon"]')?.href || ''
        const appleHref = document.querySelector('link[rel="apple-touch-icon"]')?.href || ''
        const splashHref = new URL('index.png', document.baseURI).href
        const bodyText = (document.title + ' ' + (document.body?.innerText || '')).toLowerCase()
        return {
          title: document.title,
          mentionsGodot: bodyText.includes('godot'),
          icon: await checkImg(iconHref),
          appleTouchIcon: await checkImg(appleHref),
          bootSplash: await checkImg(splashHref),
        }
      })()`)
      const transfer = await b.ev(`(() => {
        const entries = performance.getEntriesByType('resource')
        return {
          transferBytes: entries.reduce((s, e) => s + (e.transferSize || 0), 0),
          encodedBytes: entries.reduce((s, e) => s + (e.encodedBodySize || 0), 0),
          decodedBytes: entries.reduce((s, e) => s + (e.decodedBodySize || 0), 0),
          requests: entries.length,
        }
      })()`)
      return { ...st, elapsedS, branding, transfer, host: hostStats() }
    }
  }
  throw new Error('Timed out waiting for title ready')
}

async function getState(b) {
  const raw = await b.ev(`(() => { if (!window.novino) return '{}'; const r = window.novino.state(); return (typeof r === 'string' && r) ? r : (window.novino._state || '{}') })()`)
  try { return JSON.parse(raw || '{}') } catch { return {} }
}

async function getMem(b) {
  return await b.ev(`(() => ({
    jsHeapUsedMiB: performance.memory ? +(performance.memory.usedJSHeapSize / 1048576).toFixed(1) : null,
    jsHeapTotalMiB: performance.memory ? +(performance.memory.totalJSHeapSize / 1048576).toFixed(1) : null,
  }))()`)
}

function pct(arr, p) {
  if (!arr.length) return 0
  const s = [...arr].sort((a, b) => a - b)
  return +s[Math.min(s.length - 1, Math.floor((s.length - 1) * p))].toFixed(2)
}

async function sampleScene(b, seconds = 3.0) {
  await new Promise((r) => setTimeout(r, 600))
  await b.ev(`window.__sampleFrames = { dt: [], cpu: [] }`)
  const t0 = Date.now()
  const minMs = seconds * 1000
  const maxMs = Math.max(minMs, MIN_FRAMES > 0 ? 15000 : minMs)
  while (Date.now() - t0 < maxMs) {
    await new Promise((r) => setTimeout(r, 250))
    if (Date.now() - t0 < minMs) continue
    if (MIN_FRAMES <= 0) break
    const n = await b.ev(`window.__sampleFrames?.dt?.length || 0`)
    if (n >= MIN_FRAMES) break
  }
  const got = await b.ev(`(() => { const d = window.__sampleFrames; window.__sampleFrames = null; return d })()`)
  const probeLast = await b.ev(`window.atumProbe?.last || null`)
  const st = await getState(b)
  return {
    n: got.dt.length,
    p50Ms: pct(got.dt, 0.5),
    p95Ms: pct(got.dt, 0.95),
    p99Ms: pct(got.dt, 0.99),
    worstMs: got.dt.length ? +Math.max(...got.dt).toFixed(2) : 0,
    cpuP50Ms: pct(got.cpu, 0.5),
    cpuP95Ms: pct(got.cpu, 0.95),
    draws: st.draws,
    tris: st.tris,
    shadowDraws: st.shadowDraws,
    shadowTris: st.shadowTris,
    probeLast,
    vramMiB: +(st.vramBytes / 1048576).toFixed(1),
    staticMemMiB: +(st.staticMemBytes / 1048576).toFixed(1),
    host: hostStats(),
  }
}

async function compareExtraPasses(b, parts, seconds = 2.0, rounds = 2) {
  const results = {}
  const counts = {}
  for (const part of parts) { results[part] = []; counts[part] = null }
  let base = await sampleScene(b, seconds)
  for (let r = 0; r < rounds; r++) {
    const order = r % 2 ? [...parts].reverse() : parts
    for (const part of order) {
      await b.ev(`window.novino.hide(${JSON.stringify(part)}, true)`)
      const off = await sampleScene(b, seconds)
      await b.ev(`window.novino.hide(${JSON.stringify(part)}, false)`)
      const after = await sampleScene(b, seconds)
      results[part].push(+((base.p50Ms + after.p50Ms) / 2 - off.p50Ms).toFixed(2))
      if (!counts[part]) {
        counts[part] = {
          drawsSaved: Math.max(0, Math.round((base.draws + after.draws) / 2 - off.draws)),
          trisSaved: Math.max(0, Math.round((base.tris + after.tris) / 2 - off.tris)),
          shadowDrawsSaved: Math.max(0, Math.round((base.shadowDraws + after.shadowDraws) / 2 - off.shadowDraws)),
          shadowTrisSaved: Math.max(0, Math.round((base.shadowTris + after.shadowTris) / 2 - off.shadowTris)),
        }
      }
      base = after
    }
  }
  const out = {}
  for (const part of parts) {
    const arr = results[part]
    out[part] = { median: pct(arr, 0.5), least: Math.min(...arr), most: Math.max(...arr), n: arr.length, ...(counts[part] || {}) }
  }
  return out
}

const { server, port } = await startServer(PAGE)
const profile = mkdtempSync(join(tmpdir(), 'novino-bench-'))
const url = `http://127.0.0.1:${port}/?harness=1${EXTRA_QUERY ? '&' + EXTRA_QUERY : ''}`
const report = { page: resolve(PAGE), mode: MODE, vsyncOff: VSYNC_OFF, hostStart: hostStats() }

let b
try {
  b = await launchChrome(profile, { vsyncOff: VSYNC_OFF })
  const goto = (obj) => b.ev(`window.novino.goto(${JSON.stringify(JSON.stringify(obj))})`)
  const setView = (obj) => b.ev(`window.novino.view(${JSON.stringify(JSON.stringify(obj))})`)
  const cold = await waitReady(b, url, 420, { captureLoading: MODE === 'play' || MODE === 'all' })
  report.coldBoot = cold
  report.adapter = cold.adapter
  report.maxTexUnits = cold.units
  if (/swiftshader|llvmpipe|software/i.test(String(cold.adapter))) {
    console.warn('WARNING: Software WebGL renderer detected:', cold.adapter)
  }
  const titleState = await getState(b)
  report.bootMarks = titleState.bootMarks
  report.memoryAtTitle = { ...(await getMem(b)), vramMiB: +(titleState.vramBytes / 1048576).toFixed(1), staticMemMiB: +(titleState.staticMemBytes / 1048576).toFixed(1) }
  await b.ev(`window.__novinoInPlay = true`)

  if (MODE === 'play' || MODE === 'all' || MODE === 'bench') {
    const play = {}
    // a) Title in EN and VI + audio unlock
    await new Promise((r) => setTimeout(r, 800))
    await b.shot('play_01_title_en.png')
    play.audioBeforeClick = cold.audio
    await b.click(640, 360)
    await new Promise((r) => setTimeout(r, 400))
    play.audioAfterClick = await b.ev(`window.__audioCtx?.state || 'none'`)
    await b.key('F8', 'F8', 119)
    await new Promise((r) => setTimeout(r, 800))
    await b.shot('play_02_title_vi.png')
    play.viLang = (await getState(b)).lang
    play.viSoundHint = await b.ev(`document.getElementById('sound')?.textContent || ''`)
    await b.key('F8', 'F8', 119)
    await new Promise((r) => setTimeout(r, 500))

    // b) New game -> prologue cutscene (wait for load curtain to lift & cutscene frames to settle)
    await b.ev(`window.novino.newGame()`)
    for (let i = 0; i < 80; i++) {
      await new Promise((r) => setTimeout(r, 500))
      const st = await getState(b)
      if (!st.curtainBusy && st.scenePlaying && i >= 6) break
    }
    await new Promise((r) => setTimeout(r, 1500))
    play.prologueState = await getState(b)
    await b.shot('play_03_prologue.png')
    // Skip cutscene via real Escape twice
    await b.key('Escape', 'Escape', 27)
    await new Promise((r) => setTimeout(r, 400))
    await b.key('Escape', 'Escape', 27)
    await new Promise((r) => setTimeout(r, 1500))

    // c) Walk street by day & at 18:30 with real WASD + mouse
    await goto({ x: -640, z: 44, yaw: -0.9, hour: 9.5, rain: 0.0, vehicle: 'foot' })
    await new Promise((r) => setTimeout(r, 1500))
    const beforeWalk = (await getState(b)).pos || [0, 0, 0]
    await b.click(640, 360)
    await b.key('KeyW', 'w', 87, 900)
    await b.drag(640, 360, 120, 0)
    await new Promise((r) => setTimeout(r, 400))
    const afterWalk = (await getState(b)).pos || beforeWalk
    play.walkDayDeltaM = +Math.hypot(afterWalk[0] - beforeWalk[0], afterWalk[2] - beforeWalk[2]).toFixed(2)
    await b.shot('play_04_street_day.png')

    await goto({ x: -640, z: 44, yaw: -0.9, hour: 18.5, rain: 0.0 })
    await new Promise((r) => setTimeout(r, 1200))
    await b.key('KeyW', 'w', 87, 500)
    await b.shot('play_05_street_1830.png')

    // d) Fight (Brawl Practice sapphire4) with real combat inputs
    await b.ev(`window.novino.practice("sapphire4")`)
    await new Promise((r) => setTimeout(r, 2500))
    await b.click(640, 360)
    await b.key('KeyW', 'w', 87, 400)
    await b.click(640, 360)
    await new Promise((r) => setTimeout(r, 300))
    await b.key('KeyR', 'r', 82, 120)
    await new Promise((r) => setTimeout(r, 400))
    await b.key('Space', ' ', 32, 120)
    await new Promise((r) => setTimeout(r, 400))
    play.fightState = await getState(b)
    await b.shot('play_06_fight.png')
    // Exit practice via Escape twice (first releases pointer lock if active, second exits arena)
    await b.key('Escape', 'Escape', 27)
    await new Promise((r) => setTimeout(r, 300))
    await b.key('Escape', 'Escape', 27)
    await new Promise((r) => setTimeout(r, 600))

    // e) Scooter and car through traffic
    await goto({ x: 755, z: 245, yaw: -1.55, hour: 15.0, rain: 0.0, vehicle: 'scooter' })
    await new Promise((r) => setTimeout(r, 1500))
    const beforeScooter = (await getState(b)).pos || [0, 0, 0]
    await b.key('KeyW', 'w', 87, 1400)
    await new Promise((r) => setTimeout(r, 400))
    const afterScooter = (await getState(b)).pos || beforeScooter
    play.scooterMode = (await getState(b)).mode || ''
    play.scooterDeltaM = +Math.hypot(afterScooter[0] - beforeScooter[0], afterScooter[2] - beforeScooter[2]).toFixed(2)
    await b.shot('play_07_scooter.png')
    await goto({ vehicle: 'foot' })

    await goto({ x: 755, z: 245, yaw: -1.55, hour: 16.0, rain: 0.0, vehicle: 'car' })
    await new Promise((r) => setTimeout(r, 1500))
    const beforeCar = (await getState(b)).pos || [0, 0, 0]
    await b.key('KeyW', 'w', 87, 1400)
    await new Promise((r) => setTimeout(r, 400))
    const afterCar = (await getState(b)).pos || beforeCar
    play.carMode = (await getState(b)).mode || ''
    play.carDeltaM = +Math.hypot(afterCar[0] - beforeCar[0], afterCar[2] - beforeCar[2]).toFixed(2)
    await b.shot('play_08_car.png')
    await goto({ vehicle: 'foot' })

    // f) Lake shore, rain, shopfront/interior, TechnoPark lobby
    await goto({ x: 835, z: 177, yaw: -2.5, hour: 9.5, rain: 0.0 })
    await new Promise((r) => setTimeout(r, 1400))
    await b.shot('play_09_lake.png')

    await goto({ x: 752, z: 240, yaw: -1.35, hour: 17.6, rain: 0.7 })
    await new Promise((r) => setTimeout(r, 1400))
    await b.shot('play_10_rain.png')

    await goto({ x: -600.8, z: 5.8, yaw: 2.6, hour: 11.0, rain: 0.0 })
    await new Promise((r) => setTimeout(r, 1400))
    await b.shot('play_11_shop.png')

    await goto({ x: -610.0, z: 621.0, yaw: -1.35, hour: 14.0, rain: 0.0 })
    await new Promise((r) => setTimeout(r, 2000))
    await b.shot('play_12_lobby.png')

    // g) Save, reload page (warm load), click Continue, verify persistence
    play.shadersBeforeReload = await b.ev(`window.__novinoShaders || null`)
    play.aheadBeforeReload = await b.ev(`window.atumAhead ? { all: atumAhead.all, done: atumAhead.done, taken: atumAhead.taken, waited: atumAhead.waited, hurried: atumAhead.hurried, missed: atumAhead.missed, pipesAll: atumAhead.pipesAll, pipesDone: atumAhead.pipesDone, pipesWarmed: atumAhead.pipesWarmed } : null`)
    const savedPos = (await getState(b)).pos || [0, 0, 0]
    const savedHour = (await getState(b)).hour ?? 0
    await b.key('F5', 'F5', 116)
    await b.ev(`window.novino.saveNow()`)
    await new Promise((r) => setTimeout(r, 2000))

    const warm = await waitReady(b, url)
    report.warmBoot = warm
    await b.ev(`window.__novinoInPlay = true`)
    await new Promise((r) => setTimeout(r, 800))
    // Focus canvas safely away from left-side buttons, then ArrowDown -> Enter hits Continue
    await b.click(1050, 360)
    await new Promise((r) => setTimeout(r, 200))
    await b.key('ArrowDown', 'ArrowDown', 40)
    await new Promise((r) => setTimeout(r, 200))
    await b.key('Enter', 'Enter', 13)
    await new Promise((r) => setTimeout(r, 3500))
    const contState = await getState(b)
    play.saveReload = {
      savedPos: savedPos.map((n) => +n.toFixed(1)),
      savedHour: +savedHour.toFixed(2),
      restoredPos: contState.pos?.map((n) => +n.toFixed(1)),
      restoredHour: +contState.hour?.toFixed(2),
      menuClosed: !contState.menuVisible,
      started: contState.started,
    }
    await b.shot('play_13_continued.png')
    report.play = play
  }

  if (MODE === 'views' || MODE === 'all') {
    for (let i = 0; i < 30; i++) {
      if ((await getState(b)).frontsNamed) break
      await new Promise((r) => setTimeout(r, 500))
    }
    const views = JSON.parse(readFileSync(VIEWS_FILE, 'utf8')).views
    const viewStats = {}
    for (const v of views) {
      await setView(v)
      await new Promise((r) => setTimeout(r, 1800))
      await b.shot(`views/${v.id}.png`)
      const st = await getState(b)
      viewStats[v.id] = { draws: st.draws, tris: st.tris, shadowDraws: st.shadowDraws, shadowTris: st.shadowTris, vramMiB: +(st.vramBytes / 1048576).toFixed(1), frontsNamed: st.frontsNamed }
      if (v.id === 's1-plaza') {
        const rawF = await b.ev(`(() => { if (!window.novino?.frontsInfo) return '{}'; window.novino.frontsInfo(); return window.novino._fronts || '{}' })()`)
        try { report.frontsInfo = JSON.parse(rawF || '{}') } catch {}
      }
    }
    report.views = viewStats
  }

  if (MODE === 'measure' || MODE === 'all' || MODE === 'bench') {
    const scenes = [
      { id: 'street-day', kind: 'view', view: { at: [-640, 1.65, 44], look: [-596, 9, 14], hour: 9.5, fov: 60 }, extras: ['reflections', 'leaves', 'glass'] },
      { id: 'street-night', kind: 'view', view: { at: [-640, 1.65, 44], look: [-596, 9, 14], hour: 20.5, fov: 60 }, extras: ['reflections', 'leaves', 'glass'] },
      { id: 'lake-shore', kind: 'view', view: { at: [835, 1.65, 177], look: [935, 3, 40], hour: 9.5, fov: 60 }, extras: ['reflections', 'water', 'leaves'] },
      { id: 'traffic-ride', kind: 'goto', goto: { x: 755, z: 245, yaw: -1.55, hour: 15.0, rain: 0.0, vehicle: 'scooter' }, extras: ['reflections', 'leaves', 'glass'] },
      { id: 'fight', kind: 'practice', arena: 'sapphire4', extras: [] },
      { id: 'cutscene', kind: 'cutscene', extras: [] },
    ]
    const measured = {}
    for (const sc of scenes) {
      if (sc.kind === 'view') {
        await setView(sc.view)
        await new Promise((r) => setTimeout(r, 1500))
      } else if (sc.kind === 'goto') {
        await goto(sc.goto)
        await new Promise((r) => setTimeout(r, 1500))
      } else if (sc.kind === 'practice') {
        await b.ev(`window.novino.resumePlay(); window.novino.practice(${JSON.stringify(sc.arena)})`)
        await new Promise((r) => setTimeout(r, 2500))
      } else if (sc.kind === 'cutscene') {
        await b.ev(`window.novino.resumePlay(); window.novino.newGame()`)
        for (let i = 0; i < 80; i++) {
          await new Promise((r) => setTimeout(r, 500))
          const st = await getState(b)
          if (!st.curtainBusy && st.scenePlaying && i >= 4) break
        }
        await new Promise((r) => setTimeout(r, 1000))
      }
      const base = await sampleScene(b, Math.max(3.0, SAMPLE_SEC))
      let probe = null
      const hasProbe = !NO_PROBE && await b.ev(`!!window.atumProbe`)
      if (hasProbe) {
        try {
          probe = await b.ev(`window.atumProbe.compare(['skin', 'sun', 'lamp', 'main'], { seconds: ${SAMPLE_SEC}, rounds: ${ROUNDS} })`)
        } catch (e) { probe = { error: String(e) } }
      }
      let extra = null
      if (!NO_PROBE && sc.extras.length) {
        extra = await compareExtraPasses(b, sc.extras, SAMPLE_SEC, Math.min(2, ROUNDS))
      }
      measured[sc.id] = { base, probe, extra }
      console.log(`Measured ${sc.id}: n=${base.n} p50=${base.p50Ms}ms p95=${base.p95Ms}ms p99=${base.p99Ms}ms worst=${base.worstMs}ms cpu=${base.cpuP50Ms}ms draws=${base.draws}+${base.shadowDraws} tris=${(base.tris/1e6).toFixed(2)}M+${(base.shadowTris/1e6).toFixed(2)}M`)
      if (sc.kind === 'practice') {
        await b.key('Escape', 'Escape', 27)
        await new Promise((r) => setTimeout(r, 300))
        await b.key('Escape', 'Escape', 27)
        await new Promise((r) => setTimeout(r, 600))
      }
    }
    report.measure = measured
  }

  if (SOAK_SEC > 0) {
    console.log(`Soaking for ${SOAK_SEC}s to measure sustained memory...`)
    await goto({ x: -640, z: 44, yaw: -0.9, hour: 15.0, rain: 0.0 })
    await new Promise((r) => setTimeout(r, SOAK_SEC * 1000))
    const endState = await getState(b)
    report.memoryAfterSoak = {
      soakSec: SOAK_SEC,
      ...(await getMem(b)),
      vramMiB: +(endState.vramBytes / 1048576).toFixed(1),
      staticMemMiB: +(endState.staticMemBytes / 1048576).toFixed(1),
      host: hostStats(),
    }
  }

  report.shaders = await b.ev(`window.__novinoShaders || null`)
  report.ahead = await b.ev(`window.atumAhead ? { all: atumAhead.all, done: atumAhead.done, taken: atumAhead.taken, waited: atumAhead.waited, hurried: atumAhead.hurried, missed: atumAhead.missed, pipesAll: atumAhead.pipesAll, pipesDone: atumAhead.pipesDone, pipesWarmed: atumAhead.pipesWarmed } : null`)
  report.renderer = await b.ev(`window.atumRenderer || null`)
  report.glErr = await b.ev(`window.__novinoGL ? window.__novinoGL.getError() : -1`)
  report.console = {
    errors: b.logs.error.length,
    exceptions: b.logs.exception.length,
    warnings: b.logs.warn.length,
    failedReq: b.logs.failedReq.length,
    errorSamples: b.logs.error.slice(0, 20),
    warnSamples: b.logs.warn.slice(0, 20),
    exceptionSamples: b.logs.exception.slice(0, 10),
  }
  report.hostEnd = hostStats()
  writeFileSync(join(OUT, 'report.json'), JSON.stringify(report, null, 2))
  console.log('Wrote', join(OUT, 'report.json'))
  console.log('SUMMARY:', JSON.stringify({
    adapter: report.adapter,
    strange: report.renderer?.strange,
    glErr: report.glErr,
    errors: report.console.errors,
    exceptions: report.console.exceptions,
    warnings: report.console.warnings,
    coldBootS: report.coldBoot?.elapsedS,
    warmBootS: report.warmBoot?.elapsedS,
  }))
} catch (err) {
  report.fatalError = String(err?.stack || err)
  if (b) {
    report.console = {
      crashed: b.logs.crashed,
      errors: b.logs.error.length,
      exceptions: b.logs.exception.length,
      warnings: b.logs.warn.length,
      failedReq: b.logs.failedReq.length,
      errorSamples: b.logs.error.slice(0, 30),
      warnSamples: b.logs.warn.slice(0, 30),
      exceptionSamples: b.logs.exception.slice(0, 20),
    }
  }
  report.hostEnd = hostStats()
  writeFileSync(join(OUT, 'report.json'), JSON.stringify(report, null, 2))
  console.error('FATAL:', report.fatalError)
  console.error('CONSOLE:', JSON.stringify(report.console, null, 2))
  process.exitCode = 1
} finally {
  if (b) await b.close()
  server.close()
  try { rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 250 }) } catch {}
}
