#!/usr/bin/env node
// Draws one captured wall draw again in Chrome with variants of its shader texts.
//   node replay.mjs --case case.json --variants variants.mjs [--angle gl-egl]
// The variants module exports `default (srcs, read) => [{ name, vs, fs, tf?, names? }]`; srcs = { vs, fs } of the case.
import { createServer } from 'node:http'
import { spawn } from 'node:child_process'
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { join, resolve, dirname } from 'node:path'
import { homedir } from 'node:os'
import { pathToFileURL } from 'node:url'

const args = process.argv.slice(2)
const opt = (f, d = null) => { const i = args.indexOf(f); return i >= 0 && i + 1 < args.length ? args[i + 1] : d }
const CASE = resolve(opt('--case'))
const VARIANTS = resolve(opt('--variants'))
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))
const here = import.meta.dirname
const server = createServer((req, res) => {
  const path = new URL(req.url, 'http://x').pathname
  if (path === '/replay.html') { res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' }); return res.end(readFileSync(join(here, 'replay.html'))) }
  if (path === '/case.json') { res.writeHead(200, { 'content-type': 'application/json' }); return res.end(readFileSync(CASE)) }
  res.writeHead(404).end()
})
await new Promise((r) => server.listen(0, '127.0.0.1', r))
const port = server.address().port
const profile = (mkdirSync(join(homedir(), '.cache/novino-probe'), { recursive: true }), mkdtempSync(join(homedir(), '.cache/novino-probe/profile-')))
const env = { ...process.env, __NV_PRIME_RENDER_OFFLOAD: '1', __GLX_VENDOR_LIBRARY_NAME: 'nvidia' }
if (existsSync('/usr/share/glvnd/egl_vendor.d/10_nvidia.json')) env.__EGL_VENDOR_LIBRARY_FILENAMES = '/usr/share/glvnd/egl_vendor.d/10_nvidia.json'
const proc = spawn('/usr/local/bin/google-chrome', ['--headless=new', '--no-first-run', '--ignore-gpu-blocklist', '--enable-webgl', '--window-size=1280,720', '--remote-debugging-port=0',
  `--user-data-dir=${profile}`, '--ozone-platform=x11', '--use-gl=angle', `--use-angle=${opt('--angle', 'gl-egl')}`, ...(opt('--flags', '') ? opt('--flags').split(' ') : []), 'about:blank'], { env, stdio: ['ignore', 'pipe', 'pipe'] })
let code = 0
try {
  let wsUrl = ''
  proc.stderr.on('data', (d) => { const m = d.toString().match(/DevTools listening on (ws:\/\/[^\s]+)/); if (m) wsUrl = m[1] })
  for (let i = 0; i < 300 && !wsUrl; i++) await sleep(100)
  if (!wsUrl) throw new Error('No DevTools')
  const pages = await (await fetch(`http://127.0.0.1:${new URL(wsUrl).port}/json`)).json()
  const ws = new WebSocket(pages[0].webSocketDebuggerUrl)
  await new Promise((r) => ws.addEventListener('open', r, { once: true }))
  let nextId = 1
  const pending = new Map()
  const warns = []
  ws.addEventListener('message', (ev) => {
    const m = JSON.parse(ev.data)
    if (m.id && pending.has(m.id)) { const { res, rej } = pending.get(m.id); pending.delete(m.id); m.error ? rej(new Error(m.error.message)) : res(m.result) }
    else if (m.method === 'Log.entryAdded') warns.push(m.params.entry.text)
    else if (m.method === 'Runtime.consoleAPICalled') warns.push((m.params.args || []).map((a) => a.value ?? a.description ?? '').join(' '))
  })
  const send = (method, params = {}) => new Promise((res, rej) => { const id = nextId++; pending.set(id, { res, rej }); ws.send(JSON.stringify({ id, method, params })) })
  const ev = async (expr) => {
    const res = await send('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true })
    if (res?.exceptionDetails) throw new Error('page: ' + (res.exceptionDetails.exception?.description || res.exceptionDetails.text))
    return res?.result?.value
  }
  await send('Page.enable'); await send('Runtime.enable'); await send('Log.enable')
  let sets = (opt('--exts', '') || '').split(';')
  if (opt('--each')) {
    // Every extension alone, to find the one that matters.
    await send('Page.navigate', { url: `http://127.0.0.1:${port}/replay.html` })
    for (let i = 0; i < 100; i++) { await sleep(100); if (await ev('window.ready === true').catch(() => false)) break }
    sets = (await ev('gl.getSupportedExtensions()')).filter((e) => !e.includes('lose_context') && !e.includes('debug'))
    if (opt('--each') === 'without') sets = sets.map((e) => 'not:' + e + ',WEBGL_lose_context,WEBGL_debug_shaders,WEBGL_debug_renderer_info')
  }
  const all = {}
  for (const set of sets) {
    console.log('=== extensions:', set || 'none')
    await send('Page.navigate', { url: `http://127.0.0.1:${port}/replay.html?exts=${encodeURIComponent(set)}` })
    for (let i = 0; i < 100; i++) { await sleep(100); if (await ev('window.ready === true').catch(() => false)) break }
    const info = await ev(`(() => { const d = gl.getExtension('WEBGL_debug_renderer_info'); return { renderer: d ? gl.getParameter(d.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER), version: gl.getParameter(gl.VERSION) } })()`)
    console.log('GL', JSON.stringify(info))
    console.log('EXTS ON', JSON.stringify(await ev('window.extsOn')))
    if (opt('--list')) console.log('SUPPORTED', JSON.stringify(await ev('gl.getSupportedExtensions()')))
    console.log('CASE', JSON.stringify(await ev(`load('/case.json')`)))
    const c = JSON.parse(readFileSync(CASE, 'utf8'))
    // The capture kept them in the order of attaching: the fragment text first.
    const srcs = c.srcs[0].includes('gl_Position') ? { vs: c.srcs[0], fs: c.srcs[1] } : { vs: c.srcs[1], fs: c.srcs[0] }
    const read = (file) => { const o = JSON.parse(readFileSync(resolve(dirname(CASE), file), 'utf8')); return o.srcs[0].includes('gl_Position') ? { vs: o.srcs[0], fs: o.srcs[1] } : { vs: o.srcs[1], fs: o.srcs[0] } }
    const variants = (await import(pathToFileURL(VARIANTS).href)).default(srcs, read)
    const results = {}
    for (const v of variants) {
      const { name, ...rest } = v
      let r
      try { r = await ev(`replay(${JSON.stringify(rest)})`) } catch (e) { r = { error: String(e).slice(0, 400) } }
      results[name] = r
      const { samplers, ...short } = r
      console.log(name.padEnd(34), JSON.stringify(short))
    }
      all[set || 'none'] = results
  }
  if (opt('--out')) writeFileSync(resolve(opt('--out')), JSON.stringify(all, null, 1))
  const uniq = [...new Set(warns)]
  if (uniq.length) console.log('PAGE SAID', uniq.slice(0, 12).join('\n  '))
  try { ws.close() } catch {}
} catch (e) { console.error('FATAL', e?.stack || e); code = 1 } finally {
  try { proc.kill('SIGTERM') } catch {}
  await sleep(500)
  server.close()
  try { rmSync(profile, { recursive: true, force: true }) } catch {}
}
process.exit(code)
