#!/usr/bin/env node
// Loads the published page in Chrome on the real GPU, sets a view, and runs an experiment script against it.
//   node probe.mjs --page SITE --out DIR --exp exp.mjs [--view s1-plaza] [--hook hook.js] [--query 'a=1']
// The experiment module exports `default async function (b, api)`.
import { createServer } from 'node:http'
import { spawn } from 'node:child_process'
import { appendFileSync, closeSync, createReadStream, existsSync, fstatSync, mkdirSync, mkdtempSync, openSync, readFileSync, realpathSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { extname, join, resolve, sep } from 'node:path'
import { homedir } from 'node:os'
import { pipeline } from 'node:stream'
import { createBrotliDecompress } from 'node:zlib'
import { pathToFileURL } from 'node:url'

const args = process.argv.slice(2)
const opt = (f, d = null) => { const i = args.indexOf(f); return i >= 0 && i + 1 < args.length ? args[i + 1] : d }
const PAGE = opt('--page', join(homedir(), 'novino-web/site'))
const OUT = opt('--out', join(homedir(), '.cache/novino-probe/out'))
const HOOK = opt('--hook', join(import.meta.dirname, 'hook.js'))
const EXP = opt('--exp')
const VIEW = opt('--view', 's1-plaza')
const VIEWS = opt('--views', join(import.meta.dirname, '../../tests/web_views.json'))
const QUERY = opt('--query', '')
mkdirSync(OUT, { recursive: true })

const KINDS = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.wasm': 'application/wasm', '.png': 'image/png', '.json': 'application/json' }
function startServer(folder) {
  const root = realpathSync(folder)
  const server = createServer((req, res) => {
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
    const open = (p) => { try { const rp = realpathSync(p); return rp.startsWith(root + sep) && statSync(rp).isFile() ? openSync(rp) : null } catch { return null } }
    const wantsBr = String(req.headers['accept-encoding'] || '').includes('br')
    let fd = wantsBr ? open(file + '.br') : null
    const packed = fd !== null
    fd ??= open(file)
    const unpack = fd === null && (fd = open(file + '.br')) !== null
    if (fd === null) return res.writeHead(404).end()
    const { size } = fstatSync(fd)
    res.writeHead(200, { 'content-type': KINDS[extname(file)] ?? 'application/octet-stream', 'cache-control': 'no-cache', ...(unpack ? {} : { 'content-length': size }), ...(packed ? { 'content-encoding': 'br' } : {}) })
    if (req.method === 'HEAD') { closeSync(fd); return res.end() }
    pipeline([createReadStream(null, { fd, highWaterMark: 256 * 1024 }), ...(unpack ? [createBrotliDecompress()] : []), res], () => {})
  })
  return new Promise((res, rej) => { server.on('error', rej); server.listen(0, '127.0.0.1', () => res({ server, port: server.address().port })) })
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms))
const { server, port } = await startServer(PAGE)
const profile = (mkdirSync(join(homedir(), '.cache/novino-probe'), { recursive: true }), mkdtempSync(join(homedir(), '.cache/novino-probe/profile-')))
const env = { ...process.env, __NV_PRIME_RENDER_OFFLOAD: '1', __GLX_VENDOR_LIBRARY_NAME: 'nvidia' }
if (existsSync('/usr/share/glvnd/egl_vendor.d/10_nvidia.json')) env.__EGL_VENDOR_LIBRARY_FILENAMES = '/usr/share/glvnd/egl_vendor.d/10_nvidia.json'
const proc = spawn('/usr/local/bin/google-chrome', ['--headless=new', '--no-first-run', '--ignore-gpu-blocklist', '--enable-webgl', '--window-size=1280,720', '--remote-debugging-port=0',
  `--user-data-dir=${profile}`, '--ozone-platform=x11', '--use-gl=angle', `--use-angle=${opt('--angle', 'gl-egl')}`, ...(opt('--flags', '') ? opt('--flags').split(' ') : []), 'about:blank'], { env, stdio: ['ignore', 'pipe', 'pipe'] })
let code = 0
try {
  let wsUrl = '', errLog = ''
  let errKept = 0
  proc.stderr.on('data', (d) => {
    const s = d.toString(); if (errLog.length < 4000) errLog += s
    const m = s.match(/DevTools listening on (ws:\/\/[^\s]+)/); if (m) wsUrl = m[1]
    // What Chrome and the driver say, kept small.
    if (errKept < 1500000) { errKept += s.length; try { appendFileSync(join(OUT, 'chrome.err'), s) } catch {} }
  })
  for (let i = 0; i < 300 && !wsUrl; i++) await sleep(100)
  if (!wsUrl) throw new Error('No DevTools: ' + errLog.slice(-800))
  const pages = await (await fetch(`http://127.0.0.1:${new URL(wsUrl).port}/json`)).json()
  const ws = new WebSocket(pages[0].webSocketDebuggerUrl)
  await new Promise((r) => ws.addEventListener('open', r, { once: true }))
  let nextId = 1
  const pending = new Map()
  const logs = { error: [], warn: [], exception: [] }
  ws.addEventListener('message', (ev) => {
    const m = JSON.parse(ev.data)
    if (m.id && pending.has(m.id)) { const { res, rej } = pending.get(m.id); pending.delete(m.id); m.error ? rej(new Error(m.error.message)) : res(m.result) }
    else if (m.method === 'Runtime.consoleAPICalled') {
      const txt = (m.params.args || []).map((a) => a.value ?? a.description ?? '').join(' ')
      if (m.params.type === 'error') logs.error.push(txt); else if (m.params.type === 'warning') logs.warn.push(txt)
    } else if (m.method === 'Runtime.exceptionThrown') logs.exception.push(m.params.exceptionDetails?.exception?.description || m.params.exceptionDetails?.text || 'exception')
    else if (m.method === 'Log.entryAdded') (m.params.entry.level === 'error' ? logs.error : logs.warn).push(`[${m.params.entry.source}] ${m.params.entry.text}`)
  })
  const send = (method, params = {}) => new Promise((res, rej) => { const id = nextId++; pending.set(id, { res, rej }); ws.send(JSON.stringify({ id, method, params })) })
  const ev = async (expr) => {
    const res = await send('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true })
    if (res?.exceptionDetails) { const d = res.exceptionDetails.exception?.description || res.exceptionDetails.text; logs.exception.push(d); throw new Error('page: ' + d) }
    return res?.result?.value
  }
  const shot = async (name) => { const r = await send('Page.captureScreenshot', { format: 'png' }); const f = join(OUT, name); writeFileSync(f, Buffer.from(r.data, 'base64')); return f }
  await send('Page.enable'); await send('Runtime.enable'); await send('Log.enable')
  await send('Emulation.setDeviceMetricsOverride', { width: 1280, height: 720, deviceScaleFactor: 1, mobile: false })
  await send('Page.addScriptToEvaluateOnNewDocument', { source: readFileSync(HOOK, 'utf8') })
  const exp = EXP ? (await import(pathToFileURL(resolve(EXP)).href)) : null
  if (exp?.init) await send('Page.addScriptToEvaluateOnNewDocument', { source: exp.init })
  const t0 = Date.now()
  await send('Page.navigate', { url: `http://127.0.0.1:${port}/?harness=1${QUERY ? '&' + QUERY : ''}` })
  let ready = false
  for (let i = 0; i < 840; i++) {
    await sleep(500)
    const st = await ev(`({ wait: !!document.getElementById('wait'), retry: document.getElementById('retry') ? !document.getElementById('retry').hidden : false, say: document.getElementById('say')?.textContent || '', h: !!window.novino })`)
    if (st.retry) throw new Error('Page failed: ' + st.say)
    if (!st.wait && st.h) { ready = true; break }
  }
  if (!ready) throw new Error('Timed out waiting for the title')
  console.log('ready after', ((Date.now() - t0) / 1000).toFixed(1), 's')
  const state = async () => JSON.parse(await ev(`(() => { const r = window.novino.state(); return (typeof r === 'string' && r) ? r : (window.novino._state || '{}') })()`) || '{}')
  for (let i = 0; i < 60; i++) { if ((await state()).frontsNamed) break; await sleep(500) }
  const views = JSON.parse(readFileSync(VIEWS, 'utf8')).views
  const setView = async (id) => { const v = typeof id === 'string' ? views.find((x) => x.id === id) : id; await ev(`window.novino.view(${JSON.stringify(JSON.stringify(v))})`); await sleep(1800) }
  // One frame captured with the hook; returns its draws with the query results.
  const capture = async (optsJs = '{ state: true }') => {
    await ev(`window.__w.done.length = 0; window.__w.cap = ${optsJs}; 0`)
    for (let i = 0; i < 100; i++) { await sleep(100); if (await ev('window.__w.done.length > 0')) break }
    for (let i = 0; i < 80; i++) { await sleep(150); if (await ev('window.__w.answered(window.__w.gl)')) break }
    return await ev(`window.__w.collect(window.__w.gl)`)
  }
  const api = { send, ev, shot, sleep, state, setView, capture, logs, OUT, views, write: (name, data) => writeFileSync(join(OUT, name), typeof data === 'string' ? data : JSON.stringify(data, null, 1)) }
  if (VIEW !== 'none') await setView(VIEW)
  if (exp) await exp.default(api)
  else await shot('view.png')
  api.write('logs.json', { error: logs.error.slice(0, 60), warn: [...new Set(logs.warn)].slice(0, 60), exception: logs.exception.slice(0, 30), nWarn: logs.warn.length })
  try { ws.close() } catch {}
} catch (e) { console.error('FATAL', e?.stack || e); code = 1 } finally {
  try { proc.kill('SIGTERM') } catch {}
  await sleep(600)
  server.close()
  try { rmSync(profile, { recursive: true, force: true }) } catch {}
}
process.exit(code)
