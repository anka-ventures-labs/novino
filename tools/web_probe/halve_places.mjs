// In the page: which part of the walls' depth program makes its draws come to nothing?
// Every variant is linked anew with a line added, so that no store of linked programs can hand back an old one.
export default async function (b) {
  const first = await b.capture('{ state: true, ticks: 2 }')
  const kinds = {}
  for (const d of first.draws) {
    const key = d.tag + (String(d.colorMask).includes('true') ? ':colour' : d.viewport[2] === 1280 ? ':depth' : ':shadow')
    kinds[key] ??= d.prog
  }
  console.log('KINDS', JSON.stringify(kinds))
  const solid = kinds['SOLID:depth'], panes = kinds['PANES:depth']
  // Lines in which the two fragment texts differ, and a way to take some of them from the panes.
  const sites = await b.ev(`(() => {
    const W = window.__w
    const pick = (p) => { const s = W.byId[p].__srcs; return s[0].includes('gl_Position') ? { vs: s[0], fs: s[1] } : { vs: s[1], fs: s[0] } }
    const S = pick(${solid}), P = pick(${panes})
    const a = S.fs.split('\\n'), z = P.fs.split('\\n')
    const at = []
    if (a.length === z.length) for (let i = 0; i < a.length; i++) if (a[i] !== z[i]) at.push(i)
    W.texts = { S, P, at }
    let n = 0
    W.fresh = (src) => src + '\\n// probe ' + (++n) + ' ' + Math.random() + '\\n'
    W.swap = (which) => { const out = a.slice(); for (const k of which) out[at[k]] = z[at[k]]; return out.join('\\n') }
    return { at, sameVs: S.vs === P.vs, lines: a.length, same: a.length === z.length, sample: at.map((i) => a[i].trim().slice(0, 90)) }
  })()`)
  console.log('SITES', JSON.stringify(sites, null, 1))
  const n = sites.at.length
  const F = (body) => `const W = window.__w; ${body}`
  const edits = {
    'same text, new line': F(`return W.fresh(src)`),
    'same text, new line, again': F(`return W.fresh(src)`),
    'not invariant': F(`return W.fresh(isV ? src.replace('invariant gl_Position;', '') : src)`),
    'panes fragment': F(`return W.fresh(isV ? src : W.texts.P.fs)`),
    'empty fragment main': F(`return W.fresh(isV ? src : src.slice(0, src.lastIndexOf('\\nvoid main() {')) + '\\nvoid main() {\\n}\\n')`),
    'all sites from panes': F(`return W.fresh(isV ? src : W.swap([${[...Array(n).keys()]}]))`),
    'first half from panes': F(`return W.fresh(isV ? src : W.swap([${[...Array(n).keys()].slice(0, Math.ceil(n / 2))}]))`),
    'second half from panes': F(`return W.fresh(isV ? src : W.swap([${[...Array(n).keys()].slice(Math.ceil(n / 2))}]))`),
  }
  for (let k = 0; k < n; k++) edits[`site ${k} from panes`] = F(`return W.fresh(isV ? src : W.swap([${k}]))`)
  const c = await b.capture(`{ state: false, ticks: 2, test: [${solid}], others: [], edits: ${JSON.stringify(edits)} }`)
  b.write('tests.json', c.results || [])
  for (const r of c.results || []) {
    console.log('-----', r.tag, r.id, JSON.stringify({ args: r.args, currentIsIt: r.currentIsIt, link: r.link, notes: r.notes, fail: r.fail }))
    for (const [k, v] of Object.entries(r)) if (v && typeof v === 'object' && ('points' in v || 'fail' in v)) console.log('   ', k.padEnd(30), 'points' in v ? (v.untouched ? 'NOTHING' : 'draws  ') + ' ' + JSON.stringify(v.first.slice(0, 4)) + ' errs ' + v.errs : JSON.stringify(v))
  }
  // The walls' colour draws write depth themselves, as they would without a depth prepass.
  await b.ev(`window.__w.mods.SOLID = (gl, rec, p) => { if (!gl.getParameter(gl.COLOR_WRITEMASK)[0]) return null; const m = gl.getParameter(gl.DEPTH_WRITEMASK); gl.depthMask(true); return () => gl.depthMask(m) }; 0`)
  await b.sleep(1500)
  await b.shot('walls_write_depth.png')
  await b.ev('window.__w.mods.SOLID = null; 0')
  b.write('errors.json', await b.ev('({ tagErr: window.__w.tagErr || null, editErr: window.__w.editErr || null, frame: window.__w.frame })'))
}
