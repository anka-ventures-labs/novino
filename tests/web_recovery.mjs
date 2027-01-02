// node tests/web_recovery.mjs — run the embedded browser helpers without Godot.
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { runInNewContext } from 'node:vm'

const source = name => readFileSync(new URL('../game/' + name, import.meta.url), 'utf8')
const window = { addEventListener() {} }
const navigator = { onLine: false }
const saved = new Map([['slot', 'b64:previous']])
const localStorage = {
  getItem: key => saved.get(key) ?? null,
  setItem() { throw new Error('QuotaExceededError') },
  removeItem: key => saved.delete(key),
}
const keep = source('addons/anka_world/interface/keep.gd').split('const _WEB_HELPER_JS := """')[1].split('"""')[0]
runInNewContext(keep, { window, navigator, localStorage })
// Quota failure leaves the previous mirror intact and reports blocked (0) without IDBFS, or 2 with persistent IDBFS.
assert.equal(window.__atumKeep.saveAndSync('slot', 'b64:larger', false), 0)
assert.equal(saved.get('slot'), 'b64:previous')
assert.equal(window.__atumKeep.saveAndSync('slot', 'del:123', true), 2)
assert.equal(saved.get('slot'), 'b64:previous')

// One-time browser migration: copy pre-Release-10 novino-keep: entries into atum-keep:
// without overwriting any existing atum-keep: key.
const migStore = {
  'novino-keep:user://novino.auto': 'b64:legacy-auto',
  'novino-keep:user://novino.hand': 'b64:legacy-hand',
  'atum-keep:user://novino.hand': 'b64:newer-hand',
}
const migLS = new Proxy(migStore, {
  get(t, p) {
    if (p === 'getItem') return k => (Object.prototype.hasOwnProperty.call(t, k) ? t[k] : null)
    if (p === 'setItem') return (k, v) => { t[k] = String(v) }
    return t[p]
  },
})
const migrate = source('web.gd').split('const _MIGRATE_KEEP_JS := """')[1].split('"""')[0]
runInNewContext(migrate, { localStorage: migLS })
assert.equal(migStore['atum-keep:user://novino.auto'], 'b64:legacy-auto')
assert.equal(migStore['atum-keep:user://novino.hand'], 'b64:newer-hand')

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
console.log('Browser quota recovery, novino-keep migration, and multi-volume retry OK')
