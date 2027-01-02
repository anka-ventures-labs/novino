// Takes everything that one wall draw of the depth program needs, so that it can be drawn again on a page of its own.
export default async function (b) {
  const progs = await b.ev('window.__w.progs')
  b.write('progs.json', progs)
  // The programs that draw: found by a first frame.
  const first = await b.capture('{ state: true, ticks: 2 }')
  const kinds = {}
  for (const d of first.draws) {
    const key = d.tag + (String(d.colorMask).includes('true') ? ':colour' : d.viewport[2] === 1280 ? ':depth' : ':shadow')
    kinds[key] ??= d.prog
  }
  console.log('KINDS', JSON.stringify(kinds))
  b.write('kinds.json', kinds)
  const ids = Object.values(kinds)
  const c = await b.capture(`{ state: true, ticks: 2, grab: ${JSON.stringify(ids)} }`)
  const errs = c.draws.filter((d) => d.grabErr).map((d) => d.grabErr)
  console.log('grab errors', errs.slice(0, 3))
  for (const [key, id] of Object.entries(kinds)) {
    const g = await b.ev(`window.__w.grabbed?.[${id}] || null`)
    if (g) b.write(`case_${key.replace(':', '_')}.json`, JSON.stringify(g))
    console.log(key, id, g ? `blocks ${g.blocks.length} uniforms ${g.uniforms.length} samplers ${g.samplers.map((s) => s.name + '@' + s.unit + (s.pixels ? '*' : '')).join(' ')} err ${g.err}` : 'none')
  }
  b.write('errors.json', await b.ev('({ tagErr: window.__w.tagErr || null, editErr: window.__w.editErr || null, frame: window.__w.frame })'))
}
