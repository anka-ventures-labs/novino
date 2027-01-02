// First look: which programs draw the fronts, in what state, and does any sample pass?
export const summarise = (c) => {
  const by = {}
  for (const d of c.draws) {
    const k = ['t' + d.tick, d.tag, d.prog, 'fb' + d.fb, 'dt' + d.depthTest, 'df' + d.depthFunc, 'dm' + d.depthMask, 'cm' + String(d.colorMask).replaceAll('true', '1').replaceAll('false', '0'), 'cull' + d.cull + ':' + d.cullMode, 'bl' + d.blend, 'st' + d.stencil, 'sc' + d.scissor, 'vp' + (d.viewport || []).join('x')].join(' ')
    const e = by[k] ||= { n: 0, passed: 0, notAvail: 0, err: {}, pre: {}, inst: 0, counts: {} }
    e.n++
    if (d.passed) e.passed++
    if (!d.avail) e.notAvail++
    if (d.err) e.err[d.err] = (e.err[d.err] || 0) + 1
    if (d.pre) e.pre[d.pre] = (e.pre[d.pre] || 0) + 1
    e.inst += d.args[4] || 0
    e.counts[d.args[1]] = (e.counts[d.args[1]] || 0) + 1
  }
  return by
}
export default async function (b) {
  await b.shot('asis.png')
  b.write('progs.json', await b.ev('window.__w.progs'))
  const c = await b.capture('{ state: true, deep: 2, ticks: 2 }')
  b.write('asis.json', c)
  console.log('ASIS', JSON.stringify(summarise(c), null, 1))
  const colour = `rec.colorMask !== 'false,false,false,false' && String(rec.colorMask).includes('true')`
  // Depth test always passes for the walls.
  await b.ev(`window.__w.mods.SOLID = (gl, rec, p) => { if (!(${colour})) return null; const f = gl.getParameter(gl.DEPTH_FUNC); gl.depthFunc(gl.ALWAYS); return () => gl.depthFunc(f) }; 0`)
  await b.sleep(600)
  const c2 = await b.capture('{ state: true, ticks: 2 }')
  await b.shot('always.png')
  console.log('ALWAYS', JSON.stringify(summarise(c2), null, 1))
  // And with culling off besides.
  await b.ev(`window.__w.mods.SOLID = (gl, rec, p) => { if (!(${colour})) return null; const f = gl.getParameter(gl.DEPTH_FUNC), cu = gl.isEnabled(gl.CULL_FACE), st = gl.isEnabled(gl.STENCIL_TEST), sc = gl.isEnabled(gl.SCISSOR_TEST); gl.depthFunc(gl.ALWAYS); gl.disable(gl.CULL_FACE); gl.disable(gl.STENCIL_TEST); gl.disable(gl.SCISSOR_TEST); return () => { gl.depthFunc(f); if (cu) gl.enable(gl.CULL_FACE); if (st) gl.enable(gl.STENCIL_TEST); if (sc) gl.enable(gl.SCISSOR_TEST) } }; 0`)
  await b.sleep(600)
  const c3 = await b.capture('{ state: true, ticks: 2 }')
  await b.shot('always_nocull.png')
  console.log('ALWAYS_NOCULL', JSON.stringify(summarise(c3), null, 1))
  // The walls drawn as points, whatever the depth: do their corners land in the picture at all?
  await b.ev(`window.__w.mods.SOLID = null; 0`)
  b.write('errors.json', await b.ev('({ tagErr: window.__w.tagErr || null, editErr: window.__w.editErr || null, frame: window.__w.frame })'))
}
