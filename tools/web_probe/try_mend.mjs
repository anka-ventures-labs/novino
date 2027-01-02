// The mend tried in the page before any build: every fragment text that holds anka_bills gets its loop of two rounds
// written as two calls (as the engine patch does). Then a picture, and what the walls' depth and shadow programs give.
// Further forms of the loop are linked beside it to learn what exactly the driver cannot take.
export const init = `(() => {
  const W = window.__w
  if (!W) return
  W.origOf = new Map()
  const SIG = 'void m_anka_bills(inout vec3 m_color, vec2 m_along, float m_high, float m_pixel)'
  const HEAD = 'for (int m_i=0;(m_i < 2);m_i++)'
  W.parts = (src) => {
    const a = src.indexOf(SIG), z = a < 0 ? -1 : src.indexOf('\\nvec3 m_anka_blind(', a)
    if (a < 0 || z < 0) return null
    const fn = src.slice(a, z), h = fn.indexOf(HEAD)
    if (h < 0) return null
    const open = fn.indexOf('{') + 1, rest = fn.slice(h + HEAD.length), close = rest.lastIndexOf('}')
    return { a, z, fn, guard: fn.slice(open, h), block: rest.slice(0, close) }
  }
  W.inBills = (src, f) => { const p = W.parts(src); if (!p) { (W.missed ||= []).push('bills'); return src } return src.slice(0, p.a) + f(p.fn, p) + src.slice(p.z) }
  W.unroll = (src, guardInside) => W.inBills(src, (fn, p) =>
    'void m_anka_bill(inout vec3 m_color, vec2 m_along, float m_high, float m_pixel, float m_i)\\n{' + (guardInside ? p.guard : '') + p.block.split('continue;').join('return;').split('float(m_i)').join('m_i') + '}\\n\\n' +
    SIG + '\\n{' + (guardInside ? '' : p.guard) + 'm_anka_bill(m_color, m_along, m_high, m_pixel, 0.0);\\nm_anka_bill(m_color, m_along, m_high, m_pixel, 1.0);\\n}\\n')
  W.looped = (src) => W.inBills(src, (fn, p) =>
    'void m_anka_bill(inout vec3 m_color, vec2 m_along, float m_high, float m_pixel, float m_i)\\n{' + p.block.split('continue;').join('return;').split('float(m_i)').join('m_i') + '}\\n\\n' +
    SIG + '\\n{' + p.guard + HEAD + '\\n{ m_anka_bill(m_color, m_along, m_high, m_pixel, float(m_i)); }\\n}\\n')
  W.HEAD = HEAD
  let n = 0
  W.fresh = (src) => src + '\\n// probe ' + (++n) + ' ' + Math.random() + '\\n'
  W.orig = (src) => W.origOf.get(src) || src
  W.edits.push((src, isV) => {
    if (isV || W.noMend || !src.includes(SIG)) return src
    const out = W.unroll(src, false)
    if (out !== src) { W.origOf.set(out, src); W.mended = (W.mended || 0) + 1 }
    return out
  })
})()`

export default async function (b) {
  console.log('MENDED TEXTS', await b.ev('window.__w.mended || 0'), 'MISSED', JSON.stringify(await b.ev('window.__w.missed || []')))
  await b.shot('mended.png')
  const first = await b.capture('{ state: true, ticks: 2 }')
  const kinds = {}
  for (const d of first.draws) {
    const key = d.tag + (String(d.colorMask).includes('true') ? ':colour' : d.viewport[2] === 1280 ? ':depth' : ':shadow')
    kinds[key] ??= d.prog
  }
  console.log('KINDS', JSON.stringify(kinds))
  const show = (c) => {
    for (const r of c.results || []) {
      console.log('-----', r.tag, r.id, JSON.stringify({ args: r.args, currentIsIt: r.currentIsIt, link: r.link, notes: r.notes, fail: r.fail }))
      for (const [k, v] of Object.entries(r)) if (v && typeof v === 'object' && ('points' in v || 'fail' in v)) console.log('   ', k.padEnd(40), 'points' in v ? (v.untouched ? 'NOTHING' : 'draws  ') + ' ' + JSON.stringify(v.first.slice(0, 4)) + ' zero ' + v.zero + ' errs ' + v.errs : JSON.stringify(v))
    }
  }
  const F = (expr) => `const W = window.__w; if (isV) return W.fresh(src); const o = W.orig(src); return W.fresh(${expr})`
  const edits = {
    'as Godot wrote it': F('o'),
    'two calls, as mended': F('W.unroll(o, false)'),
    'two calls, the early return inside': F('W.unroll(o, true)'),
    'loop of two rounds calling a function': F('W.looped(o)'),
    'loop, its two continue taken out': F(`W.inBills(o, (fn) => fn.split('continue;').join(''))`),
    'loop, break for continue': F(`W.inBills(o, (fn) => fn.split('continue;').join('break;'))`),
    'loop, no early return before it': F(`W.inBills(o, (fn) => fn.replace('return;', ''))`),
    'loop counted in float': F(`W.inBills(o, (fn) => fn.replace(W.HEAD, 'for (float m_i=0.0;(m_i < 2.0);m_i++)'))`),
    'loop of three rounds': F(`W.inBills(o, (fn) => fn.replace(W.HEAD, 'for (int m_i=0;(m_i < 3);m_i++)'))`),
    'loop, called with a plain height': F(`o.replace('(m_v_world.y - m_anka_field((m_v_world + (m_out_ * 0.60000002384186))).w)', 'm_v_world.y')`),
  }
  const ids = [kinds['SOLID:depth'], kinds['SOLID:shadow']].filter((x) => x != null)
  const c = await b.capture(`{ state: false, ticks: 2, test: [${ids}], nofresh: true, others: [], edits: ${JSON.stringify(edits)} }`)
  b.write('tests.json', c.results || [])
  show(c)
  b.write('errors.json', await b.ev('({ tagErr: window.__w.tagErr || null, editErr: window.__w.editErr || null, missed: window.__w.missed || [], mended: window.__w.mended || 0, frame: window.__w.frame })'))
  console.log('ERRORS', JSON.stringify(await b.ev('({ tagErr: window.__w.tagErr || null, editErr: window.__w.editErr || null, missed: window.__w.missed || [] })')))
}
