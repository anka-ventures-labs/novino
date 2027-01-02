// node tests/web_recovery.mjs — run the two embedded browser helpers without Godot.
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { runInNewContext } from 'node:vm'

const source = name => readFileSync(new URL('../game/' + name, import.meta.url), 'utf8')
const window = { addEventListener() {} }
const navigator = { onLine: false }
const saved = new Map([['slot', 'b64:previous']])
const localStorage = {
  getItem: key => saved.get(key),
  setItem() { throw new Error('QuotaExceededError') },
  removeItem: key => saved.delete(key),
}
const keep = source('place/keep_web.gd').split('const _HELPER_JS := """')[1].split('"""')[0]
runInNewContext(keep, { window, navigator, localStorage })
assert.equal(window.__novinoKeep.saveAndSync('slot', 'b64:larger', false), 0)
assert.equal(saved.get('slot'), 'b64:previous')
assert.equal(window.__novinoKeep.saveAndSync('slot', 'del:123', true), 2)
assert.equal(saved.has('slot'), false)

// One urgent volume failed. Retry while a second volume owns the download
// pump and has more than one piece. Both must finish without another click.
window.atumVolumes = { first: [['a', 1]], second: [['b', 1], ['c', 1]] }
window.atumSteady = { async piece() { return new Uint8Array(1) } }
const loader = source('web.gd').split('var info_json := str(JavaScriptBridge.eval("""')[1].split('"""')[0]
runInNewContext(loader, { window, navigator, setTimeout })
const api = window.novinoVolumes
const status = () => JSON.parse(api.status(''))
api.start('first', true)
assert.equal(status().offline, true)
navigator.onLine = true
api.start('second', true)
api.retry('first')
api.retry('second')
for (const [id, index] of [['second', 0], ['second', 1], ['first', 0]]) {
  await new Promise(resolve => setImmediate(resolve))
  assert.deepEqual(status().pendingPieces.map(p => [p.id, p.index]), [[id, index]])
  api.ackPiece(id)
}
assert.equal(status().pct, 100)
assert.equal(api.activeCount(), 0)
console.log('Browser quota recovery and multi-volume retry OK')
