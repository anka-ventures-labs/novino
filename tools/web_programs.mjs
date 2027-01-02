#!/usr/bin/env node
// Record all WebGL 2 shader programs and pipeline states for Novino into programs.json (ahead.js v2 format).
// Repeatable one-command generator with no hardcoded machine paths.
//
//   node tools/web_programs.mjs --page ~/novino-web-d/site --out tools/web_programs.json
//   node tools/web_programs.mjs --page ~/novino-web-d/site --out tools/web_programs.json --densities 1,2
//
// Tours: title (EN/VI + custom + practice menu), all districts, day, 18:30, night, rain,
// scooter & car (all views), TechnoPark lobby, all 4 brawl practice rooms, every cutscene
// in story/cutscenes.json, scooter workshop, and touch interface, finishing with an ordinary
// opening run so ahead.js queues the player's first-visit order first.

import { createServer } from 'node:http'
import { spawn } from 'node:child_process'
import {
  closeSync, createReadStream, existsSync, fstatSync, mkdirSync, mkdtempSync,
  openSync, readFileSync, realpathSync, rmSync, statSync, writeFileSync,
} from 'node:fs'
import { extname, join, resolve, sep } from 'node:path'
import { loadavg, platform, tmpdir } from 'node:os'
import { pipeline } from 'node:stream'
import { createBrotliDecompress } from 'node:zlib'

const args = process.argv.slice(2)
const opt = (flag, def = null) => {
  const i = args.indexOf(flag)
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def
}
const has = (flag) => args.includes(flag)

const PAGE = opt('--page')
const OUT = resolve(opt('--out', 'tools/web_programs.json'))
const IN_FILE = opt('--in')
const DENSITIES = opt('--densities', '1,2').split(',').map((n) => Number(n.trim())).filter((n) => n > 0)
const PASSES = opt('--passes', 'world,fight,scenes').split(',').map((s) => s.trim()).filter(Boolean)
const QUICK = has('--quick')
const FINAL_ORDER = !has('--no-order')

if (!PAGE) {
  console.error('Usage: node tools/web_programs.mjs --page FOLDER [--out tools/web_programs.json] [--in SEED.json] [--densities 1,2] [--passes world,fight,scenes] [--no-order] [--chrome BIN] [--quick]')
  process.exit(2)
}

const KINDS = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.wasm': 'application/wasm', '.png': 'image/png', '.json': 'application/json',
  '.txt': 'text/plain; charset=utf-8', '.css': 'text/css; charset=utf-8',
  '.webp': 'image/webp', '.jpg': 'image/jpeg',
}

function startServer(folder, getProgramsJson) {
  const root = realpathSync(folder)
  const server = createServer((req, res) => {
    if (req.method !== 'GET' && req.method !== 'HEAD') return res.writeHead(405).end()
    let pathname = '', search = ''
    try {
      const u = new URL(req.url, 'http://x')
      pathname = decodeURIComponent(u.pathname)
      search = u.search
    } catch { return res.writeHead(400).end() }

    // Intercept programs.json so pass 1 starts empty and pass 2 merges into pass 1 via ahead.js.
    if (pathname.endsWith('/programs.json') || pathname === '/programs.json') {
      const body = getProgramsJson() || ''
      res.writeHead(200, {
        'content-type': 'application/json',
        'cache-control': 'no-cache',
        'content-length': Buffer.byteLength(body),
      })
      return req.method === 'HEAD' ? res.end() : res.end(body)
    }

    let file
    try {
      file = join(root, pathname)
      file = existsSync(file) || !existsSync(file + '.br') ? realpathSync(file) : realpathSync(file + '.br').slice(0, -3)
      if ((file === root || file.startsWith(root + sep)) && existsSync(file) && statSync(file).isDirectory()) {
        file = realpathSync(join(file, 'index.html'))
        if (!pathname.endsWith('/')) return res.writeHead(302, { location: `./${pathname.split('/').at(-1)}/${search}` }).end()
      }
      if (!file.startsWith(root + sep)) throw 0
    } catch { return res.writeHead(404).end() }

    const open = (p) => {
      try { const rp = realpathSync(p); return rp.startsWith(root + sep) && statSync(rp).isFile() ? openSync(rp) : null } catch { return null }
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

function findChrome() {
  const explicit = opt('--chrome') || process.env.CHROME_BIN
  if (explicit && existsSync(explicit)) return explicit
  const candidates = platform() === 'darwin'
    ? ['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '/Applications/Chromium.app/Contents/MacOS/Chromium']
    : ['/usr/local/bin/google-chrome', '/usr/bin/google-chrome', '/usr/bin/google-chrome-stable', '/usr/bin/chromium', '/usr/bin/chromium-browser']
  for (const c of candidates) if (existsSync(c)) return c
  throw new Error('Could not find Chrome. Pass --chrome /path/to/chrome or set CHROME_BIN.')
}

async function launchChrome(profile, dpr) {
  const env = { ...process.env }
  const chromeArgs = [
    '--headless=new', '--no-sandbox', '--no-first-run', '--ignore-gpu-blocklist',
    '--enable-webgl', '--enable-precise-memory-info', '--window-size=1280,720',
    '--remote-debugging-port=0', `--user-data-dir=${profile}`,
    '--disable-gpu-vsync', '--disable-frame-rate-limit',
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

  const proc = spawn(findChrome(), chromeArgs, { env, stdio: ['ignore', 'pipe', 'pipe'] })
  let wsUrl = '', errLog = ''
  proc.stderr.on('data', (d) => {
    const s = d.toString(); errLog += s
    const m = s.match(/DevTools listening on (ws:\/\/[^\s]+)/)
    if (m) wsUrl = m[1]
  })
  for (let i = 0; i < 600 && !wsUrl; i++) await new Promise((r) => setTimeout(r, 100))
  if (!wsUrl) { proc.kill('SIGTERM'); throw new Error('Chrome failed:\n' + errLog.slice(-1200)) }
  const port = new URL(wsUrl).port
  const pages = await (await fetch(`http://127.0.0.1:${port}/json`)).json()
  const ws = new WebSocket(pages[0].webSocketDebuggerUrl)
  await new Promise((r) => ws.addEventListener('open', r, { once: true }))

  let nextId = 1
  const pending = new Map()
  const errors = []
  ws.addEventListener('message', (ev) => {
    const m = JSON.parse(ev.data)
    if (m.id && pending.has(m.id)) {
      const { res, rej } = pending.get(m.id); pending.delete(m.id)
      m.error ? rej(new Error(m.error.message)) : res(m.result)
    } else if (m.method === 'Runtime.consoleAPICalled' && m.params.type === 'error') {
      errors.push((m.params.args || []).map((a) => a.value ?? a.description ?? '').join(' '))
    }
  })
  const send = (method, params = {}) => new Promise((res, rej) => {
    const id = nextId++; pending.set(id, { res, rej }); ws.send(JSON.stringify({ id, method, params }))
  })
  const ev = async (expr) => (await send('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true }))?.result?.value
  const key = async (code, keyStr, keyCode, holdMs = 70) => {
    await send('Input.dispatchKeyEvent', { type: 'keyDown', code, key: keyStr, windowsVirtualKeyCode: keyCode, nativeVirtualKeyCode: keyCode })
    await new Promise((r) => setTimeout(r, holdMs))
    await send('Input.dispatchKeyEvent', { type: 'keyUp', code, key: keyStr, windowsVirtualKeyCode: keyCode, nativeVirtualKeyCode: keyCode })
  }
  const click = async (x, y) => {
    await send('Input.dispatchMouseEvent', { type: 'mouseMoved', x, y })
    await send('Input.dispatchMouseEvent', { type: 'mousePressed', x, y, button: 'left', clickCount: 1 })
    await new Promise((r) => setTimeout(r, 50))
    await send('Input.dispatchMouseEvent', { type: 'mouseReleased', x, y, button: 'left', clickCount: 1 })
  }
  await send('Page.enable'); await send('Runtime.enable')
  await send('Emulation.setDeviceMetricsOverride', { width: 1280, height: 720, deviceScaleFactor: dpr, mobile: false })
  await send('Page.addScriptToEvaluateOnNewDocument', { source: `window.atumAheadRecord = true;` })
  return { send, ev, key, click, errors, close: async () => { try { ws.close() } catch {} try { proc.kill('SIGTERM') } catch {} await new Promise((r) => setTimeout(r, 400)) } }
}

const wait = (ms) => new Promise((r) => setTimeout(r, QUICK ? Math.max(250, Math.round(ms * 0.45)) : ms))

// All 14 story cutscenes + sub-parts/endings
const CUTSCENES = [
  ['open_eighteen', ''],
  ['open_eighteen_gate', ''],
  ['act1_start', ''],
  ['act1_end', ''],
  ['act2_start', ''],
  ['act2_end', ''],
  ['act3_start', ''],
  ['act3_end', ''],
  ['act4_start', ''],
  ['standoff', ''],
  ['act4_end', 'broadcast'],
  ['act4_end', 'pier_clean'],
  ['act4_end', 'deal'],
  ['epilogue', ''],
  ['busted_bql', ''],
  ['busted_school', ''],
]

// Every district, hour (day, 18:30, night), weather (dry + rain), and special area (lobby, lagoon, shops)
const DISTRICTS = [
  // Sapphire S1 & S2 (day, 18:30, night, shop street, rain)
  ['drive', { x: -640, z: 44, yaw: -0.9, hour: 9.5, rain: 0.0, vehicle: 'foot' }],
  ['drive', { x: -640, z: 44, yaw: -0.9, hour: 18.5, rain: 0.0, vehicle: 'foot' }],
  ['drive', { x: -640, z: 44, yaw: -0.9, hour: 20.5, rain: 0.0, vehicle: 'foot' }],
  ['drive', { x: -600.8, z: 5.8, yaw: 2.6, hour: 11.0, rain: 0.0, vehicle: 'foot' }],
  ['drive', { x: -753.2, z: 38.2, yaw: 1.57, hour: 16.5, rain: 0.0, vehicle: 'foot' }],
  // Masteri Waterfront
  ['drive', { x: -414.1, z: 109.9, yaw: 1.3, hour: 10.5, rain: 0.0, vehicle: 'foot' }],
  // VinSchool & Brighton
  ['drive', { x: -1046.0, z: 129.0, yaw: -0.2, hour: 11.4, rain: 0.0, vehicle: 'foot' }],
  ['drive', { x: -790.0, z: 118.5, yaw: 1.0, hour: 15.0, rain: 0.0, vehicle: 'foot' }],
  // Hải Âu (day + rain + wet night)
  ['drive', { x: 752.0, z: 240.0, yaw: -1.35, hour: 15.0, rain: 0.0, vehicle: 'foot' }],
  ['drive rain', { x: 752.0, z: 240.0, yaw: -1.35, hour: 17.6, rain: 0.7, vehicle: 'foot' }],
  ['drive rain', { x: 752.0, z: 240.0, yaw: -1.35, hour: 20.5, rain: 0.8, vehicle: 'foot' }],
  // Vincom Plaza (dusk + night)
  ['drive', { x: 1190.0, z: 104.0, yaw: 0.0, hour: 18.5, rain: 0.0, vehicle: 'foot' }],
  ['drive', { x: 1190.0, z: 104.0, yaw: 0.0, hour: 21.5, rain: 0.0, vehicle: 'foot' }],
  // VinUni Arches & Lawn
  ['drive', { x: -452.0, z: 838.0, yaw: 0.0, hour: 14.5, rain: 0.0, vehicle: 'foot' }],
  ['drive', { x: -250.0, z: 498.0, yaw: 1.3, hour: 10.0, rain: 0.0, vehicle: 'foot' }],
  // Ngọc Trai
  ['drive', { x: -162.0, z: 97.0, yaw: 2.1, hour: 17.0, rain: 0.0, vehicle: 'foot' }],
  ['drive', { x: 121.0, z: -60.0, yaw: 0.0, hour: 12.0, rain: 0.0, vehicle: 'foot' }],
  // Sao Biển
  ['drive', { x: 867.4, z: -119.0, yaw: 0.5, hour: 11.0, rain: 0.0, vehicle: 'foot' }],
  ['drive', { x: 705.5, z: -250.9, yaw: 2.47, hour: 18.5, rain: 0.0, vehicle: 'foot' }],
  // Lagoon Beach & Pier (day + dusk + night)
  ['drive', { x: 835.0, z: 177.0, yaw: -2.5, hour: 9.5, rain: 0.0, vehicle: 'foot' }],
  ['drive', { x: 930.6, z: 118.0, yaw: 0.0, hour: 19.8, rain: 0.0, vehicle: 'foot' }],
  // Old Village
  ['drive', { x: -1282.5, z: 728.5, yaw: 3.5, hour: 19.0, rain: 0.0, vehicle: 'foot' }],
  // TechnoPark Lobby (interior streaming)
  ['drive lobby', { x: -610.0, z: 621.0, yaw: -1.35, hour: 14.0, rain: 0.0, vehicle: 'foot', waitMs: 2800 }],
  ['drive lobby', { x: -616.0, z: 622.0, yaw: 1.5, hour: 20.5, rain: 0.0, vehicle: 'foot', waitMs: 1400 }],
]

async function tourOnce(port, dpr, passKind, isLastPass) {
  const profile = mkdtempSync(join(tmpdir(), `novino-prog-dpr${dpr}-${passKind}-`))
  let b
  try {
    b = await launchChrome(profile, dpr)
    const url = `http://127.0.0.1:${port}/?harness=1`
    await b.send('Page.navigate', { url })
    for (let i = 0; i < 600; i++) {
      await new Promise((r) => setTimeout(r, 500))
      if (await b.ev(`!document.getElementById('wait') && !!window.novino`)) break
    }
    if (!await b.ev(`!!window.novino`)) throw new Error('Timed out waiting for Novino harness')
    console.log(`  DPR ${dpr} [${passKind}]: ready, touring...`)

    const at = (tag) => b.ev(`window.atumAhead?.at(${JSON.stringify(tag)})`)
    const goto = (obj) => b.ev(`window.novino.goto(${JSON.stringify(JSON.stringify(obj))})`)

    // Title screen (early occasion: before seen())
    await wait(800)
    if (passKind === 'world') {
      await b.key('F8', 'F8', 119); await wait(450)
      await b.key('F8', 'F8', 119); await wait(350)
    }
    // Mark end of title/boot programs so everything after goes into 'drive' (and occasion sub-tags)
    await b.ev(`window.atumAhead?.seen()`)

    if (passKind === 'world') {
      // Customize screen & workshop
      await at('drive')
      if (await b.ev(`typeof window.novino.custom === 'function'`)) {
        await b.ev(`window.novino.custom(true)`); await wait(1000)
        await b.ev(`window.novino.custom(false)`); await wait(350)
      }
      if (await b.ev(`typeof window.novino.workshop === 'function'`)) {
        await b.ev(`window.novino.workshop(true)`); await wait(1200)
        await b.ev(`window.novino.workshop(false)`); await wait(350)
      }

      // All districts, day, 18:30, night, rain, lobby
      for (const [tag, stop] of DISTRICTS) {
        await at(tag)
        const { waitMs, ...req } = stop
        await goto(req)
        await wait(waitMs || 950)
        await b.key('KeyW', 'w', 87, 120)
        await wait(200)
      }
    }

    if (passKind === 'world' || passKind === 'vehicles') {
      // Scooter and car (all camera views: behind, seat/dashboard, bonnet, day + night + rain)
      console.log(`  DPR ${dpr} [${passKind}]: districts done, touring vehicles...`)
      await at('drive')
      for (const v of [
        { x: 755, z: 245, yaw: -1.55, hour: 15.0, rain: 0.0, vehicle: 'scooter' },
        { x: 755, z: 245, yaw: -1.55, hour: 20.5, rain: 0.6, vehicle: 'scooter' },
        { x: 755, z: 245, yaw: -1.55, hour: 15.0, rain: 0.0, vehicle: 'car' },
        { x: 755, z: 245, yaw: -1.55, hour: 20.5, rain: 0.6, vehicle: 'car' },
      ]) {
        await goto(v)
        await wait(950)
        await b.key('KeyW', 'w', 87, 350)
        await b.key('KeyB', 'b', 66, 70); await wait(250)
        await b.key('KeyC', 'c', 67, 70); await wait(350)
        await b.key('KeyC', 'c', 67, 70); await wait(350)
        await b.key('KeyC', 'c', 67, 70); await wait(300)
      }
      await goto({ vehicle: 'foot' })
    }

    if (passKind === 'fight' || passKind === 'actors') {
      // All 4 Brawl Practice fight rooms with real combat moves
      await at('drive fight')
      for (const room of ['sapphire4', 'chutam', 'vincom6', 'lagoon16']) {
        await b.ev(`window.novino.practice(${JSON.stringify(room)})`)
        await wait(1600)
        await b.click(640, 360)
        await b.key('KeyW', 'w', 87, 200)
        await b.click(640, 360); await wait(200)
        await b.key('KeyR', 'r', 82, 90); await wait(300)
        await b.key('Space', ' ', 32, 90); await wait(300)
        await b.key('KeyQ', 'q', 81, 70); await wait(200)
        await b.key('Escape', 'Escape', 27); await wait(200)
        await b.key('Escape', 'Escape', 27); await wait(350)
      }

      // Touch interface across walk, ride, fight
      await at('drive touch')
      if (await b.ev(`typeof window.novino.touch === 'function'`)) {
        await b.ev(`window.novino.touch(true)`)
        await goto({ x: -640, z: 44, yaw: -0.9, hour: 15.0, rain: 0.0, vehicle: 'foot' })
        await wait(800)
        await goto({ x: 755, z: 245, yaw: -1.55, hour: 15.0, rain: 0.0, vehicle: 'scooter' })
        await wait(800)
        await b.ev(`window.novino.practice('sapphire4')`)
        await wait(1200)
        await b.key('Escape', 'Escape', 27); await wait(200)
        await b.key('Escape', 'Escape', 27); await wait(300)
        await b.ev(`window.novino.touch(false)`)
        await wait(350)
      }
    }

    if (passKind === 'scenes' || passKind === 'actors') {
      // Every cutscene (all 14 cutscenes & all 3 endings)
      await at('drive scene')
      const hasSceneFn = await b.ev(`typeof window.novino.scene === 'function'`)
      if (hasSceneFn) {
        for (const [id, ending] of CUTSCENES) {
          await b.ev(`window.novino.scene(${JSON.stringify(id)}, ${JSON.stringify(ending)})`)
          await wait(950)
          for (let k = 0; k < 3; k++) {
            const playing = await b.ev(`(() => { window.novino.state(); return JSON.parse(window.novino._state || '{}').scenePlaying })()`)
            if (!playing) break
            await b.key('Space', ' ', 32, 60)
            await wait(300)
          }
          await b.ev(`window.novino.scene('', '')`)
          await wait(200)
        }
      } else {
        await b.ev(`window.novino.newGame()`)
        await wait(3000)
        await b.key('Escape', 'Escape', 27); await wait(250)
        await b.key('Escape', 'Escape', 27); await wait(700)
      }
    }

    // Final ordinary start -> street walk -> 18:30 -> scooter pass (keeps first-visit order on last pass)
    if (isLastPass && FINAL_ORDER) {
      await at('drive')
      await b.ev(`window.novino.newGame()`)
      await wait(2200)
      await b.key('Escape', 'Escape', 27); await wait(250)
      await b.key('Escape', 'Escape', 27); await wait(900)
      await goto({ x: -640, z: 44, yaw: -0.9, hour: 9.5, rain: 0.0, vehicle: 'foot' })
      await wait(800)
      await goto({ x: -640, z: 44, yaw: -0.9, hour: 18.5, rain: 0.0, vehicle: 'scooter' })
      await wait(800)
    }

    const jsonText = await b.ev(`window.atumAhead.list()`)
    const parsed = JSON.parse(jsonText)
    console.log(`DPR ${dpr} [${passKind}]: ${parsed.programs.length} programs (${parsed.first} early), ${parsed.shaders.length} shaders, ${parsed.lines.length} unique lines, occasions=${JSON.stringify(parsed.occasions)}, pipelines=${parsed.pipelines?.byProgram?.reduce((s, a) => s + a.length, 0) || 0}, errors=${b.errors.length}`)
    if (b.errors.length) console.warn('  Console errors:', b.errors.slice(0, 5))
    return jsonText
  } finally {
    if (b) await b.close()
    try { rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 250 }) } catch {}
  }
}

let mergedJson = IN_FILE && existsSync(IN_FILE) ? readFileSync(IN_FILE, 'utf8') : ''
const { server, port } = await startServer(PAGE, () => mergedJson)
try {
  console.log(`Recording programs from ${resolve(PAGE)} for densities [${DENSITIES.join(', ')}] passes [${PASSES.join(', ')}] (load=${loadavg()[0].toFixed(2)})`)
  for (let di = 0; di < DENSITIES.length; di++) {
    for (let pi = 0; pi < PASSES.length; pi++) {
      const isLast = di === DENSITIES.length - 1 && pi === PASSES.length - 1
      mergedJson = await tourOnce(port, DENSITIES[di], PASSES[pi], isLast)
      // Save incrementally after each pass so nothing is lost if interrupted.
      mkdirSync(resolve(OUT, '..'), { recursive: true })
      writeFileSync(OUT, mergedJson)
    }
  }
  const finalObj = JSON.parse(mergedJson)
  console.log(`Wrote ${OUT} (${(Buffer.byteLength(mergedJson) / 1024).toFixed(1)} KiB): ${finalObj.programs.length} programs (${finalObj.first} early), ${finalObj.shaders.length} shaders, ${finalObj.pipelines?.byProgram?.reduce((s, a) => s + a.length, 0) || 0} pipelines`)
} finally {
  server.close()
}
