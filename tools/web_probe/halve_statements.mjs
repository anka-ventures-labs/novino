// In the page: (1) does any piece of GL state decide whether the walls' depth program draws,
// (2) which statement of the deciding branch does it, (3) what ANGLE hands the driver.
export default async function (b) {
  const first = await b.capture('{ state: true, ticks: 2 }')
  const kinds = {}
  for (const d of first.draws) {
    const key = d.tag + (String(d.colorMask).includes('true') ? ':colour' : d.viewport[2] === 1280 ? ':depth' : ':shadow')
    kinds[key] ??= d.prog
  }
  console.log('KINDS', JSON.stringify(kinds))
  const solid = kinds['SOLID:depth'], panes = kinds['PANES:depth']
  const show = (c) => {
    for (const r of c.results || []) {
      console.log('-----', r.tag, r.id, JSON.stringify({ args: r.args, currentIsIt: r.currentIsIt, link: r.link, notes: r.notes, fail: r.fail, translated: r.translated, validate: r.validate, live: r.live }))
      for (const [k, v] of Object.entries(r)) if (v && typeof v === 'object' && ('points' in v || 'fail' in v)) console.log('   ', k.padEnd(34), 'points' in v ? (v.untouched ? 'NOTHING' : 'draws  ') + ' ' + JSON.stringify(v.first.slice(0, 4)) + ' zero ' + v.zero + ' errs ' + v.errs : JSON.stringify(v))
    }
  }
  const states = {
    'clip control as GL starts': `
      const e = O.getExtension.call(gl, 'EXT_clip_control'); if (!e) { (W.info ||= {}).clip = 'no extension'; return null }
      const o = O.getParameter.call(gl, e.CLIP_ORIGIN_EXT), d = O.getParameter.call(gl, e.CLIP_DEPTH_MODE_EXT)
      ;(W.info ||= {}).clip = [o, d, e.LOWER_LEFT_EXT, e.NEGATIVE_ONE_TO_ONE_EXT, e.ZERO_TO_ONE_EXT]
      e.clipControlEXT(e.LOWER_LEFT_EXT, e.NEGATIVE_ONE_TO_ONE_EXT)
      return () => e.clipControlEXT(o, d)`,
    'no texture on units it does not read': `
      const act = O.getParameter.call(gl, gl.ACTIVE_TEXTURE), keep = [], T = [[gl.TEXTURE_2D, gl.TEXTURE_BINDING_2D], [gl.TEXTURE_2D_ARRAY, gl.TEXTURE_BINDING_2D_ARRAY], [gl.TEXTURE_CUBE_MAP, gl.TEXTURE_BINDING_CUBE_MAP], [gl.TEXTURE_3D, gl.TEXTURE_BINDING_3D]]
      const n = O.getParameter.call(gl, gl.MAX_COMBINED_TEXTURE_IMAGE_UNITS)
      for (let u = 0; u < n; u++) { if (u >= 1 && u <= 4) continue; O.activeTexture.call(gl, gl.TEXTURE0 + u); for (const [t, q] of T) { const x = O.getParameter.call(gl, q); if (x) { keep.push([u, t, x]); O.bindTexture.call(gl, t, null) } } }
      ;(W.info ||= {}).unbound = keep.map((k) => k[0] + ':' + k[1])
      O.activeTexture.call(gl, act)
      return () => { for (const [u, t, x] of keep) { O.activeTexture.call(gl, gl.TEXTURE0 + u); O.bindTexture.call(gl, t, x) } O.activeTexture.call(gl, act) }`,
    'no texture at all': `
      const act = O.getParameter.call(gl, gl.ACTIVE_TEXTURE), keep = [], T = [[gl.TEXTURE_2D, gl.TEXTURE_BINDING_2D], [gl.TEXTURE_2D_ARRAY, gl.TEXTURE_BINDING_2D_ARRAY], [gl.TEXTURE_CUBE_MAP, gl.TEXTURE_BINDING_CUBE_MAP], [gl.TEXTURE_3D, gl.TEXTURE_BINDING_3D]]
      const n = O.getParameter.call(gl, gl.MAX_COMBINED_TEXTURE_IMAGE_UNITS)
      for (let u = 0; u < n; u++) { O.activeTexture.call(gl, gl.TEXTURE0 + u); for (const [t, q] of T) { const x = O.getParameter.call(gl, q); if (x) { keep.push([u, t, x]); O.bindTexture.call(gl, t, null) } } }
      O.activeTexture.call(gl, act)
      return () => { for (const [u, t, x] of keep) { O.activeTexture.call(gl, gl.TEXTURE0 + u); O.bindTexture.call(gl, t, x) } O.activeTexture.call(gl, act) }`,
    'only the kinds table bound': `
      const act = O.getParameter.call(gl, gl.ACTIVE_TEXTURE), keep = []
      for (const u of [1, 2, 3]) { O.activeTexture.call(gl, gl.TEXTURE0 + u); const x = O.getParameter.call(gl, gl.TEXTURE_BINDING_2D); keep.push([u, x]); O.bindTexture.call(gl, gl.TEXTURE_2D, null) }
      O.activeTexture.call(gl, act)
      return () => { for (const [u, x] of keep) { O.activeTexture.call(gl, gl.TEXTURE0 + u); O.bindTexture.call(gl, gl.TEXTURE_2D, x) } O.activeTexture.call(gl, act) }`,
    'far field unbound (unit 2)': `
      const act = O.getParameter.call(gl, gl.ACTIVE_TEXTURE); O.activeTexture.call(gl, gl.TEXTURE0 + 2); const x = O.getParameter.call(gl, gl.TEXTURE_BINDING_2D); O.bindTexture.call(gl, gl.TEXTURE_2D, null); O.activeTexture.call(gl, act)
      return () => { O.activeTexture.call(gl, gl.TEXTURE0 + 2); O.bindTexture.call(gl, gl.TEXTURE_2D, x); O.activeTexture.call(gl, act) }`,
    'near field unbound (unit 1)': `
      const act = O.getParameter.call(gl, gl.ACTIVE_TEXTURE); O.activeTexture.call(gl, gl.TEXTURE0 + 1); const x = O.getParameter.call(gl, gl.TEXTURE_BINDING_2D); O.bindTexture.call(gl, gl.TEXTURE_2D, null); O.activeTexture.call(gl, act)
      return () => { O.activeTexture.call(gl, gl.TEXTURE0 + 1); O.bindTexture.call(gl, gl.TEXTURE_2D, x); O.activeTexture.call(gl, act) }`,
    'paint unbound (unit 3)': `
      const act = O.getParameter.call(gl, gl.ACTIVE_TEXTURE); O.activeTexture.call(gl, gl.TEXTURE0 + 3); const x = O.getParameter.call(gl, gl.TEXTURE_BINDING_2D); O.bindTexture.call(gl, gl.TEXTURE_2D, null); O.activeTexture.call(gl, act)
      return () => { O.activeTexture.call(gl, gl.TEXTURE0 + 3); O.bindTexture.call(gl, gl.TEXTURE_2D, x); O.activeTexture.call(gl, act) }`,
    'drawn to the canvas': `
      const d = O.getParameter.call(gl, gl.DRAW_FRAMEBUFFER_BINDING), r = O.getParameter.call(gl, gl.READ_FRAMEBUFFER_BINDING)
      O.bindFramebuffer.call(gl, gl.FRAMEBUFFER, null)
      return () => { O.bindFramebuffer.call(gl, gl.DRAW_FRAMEBUFFER, d); O.bindFramebuffer.call(gl, gl.READ_FRAMEBUFFER, r) }`,
    'tests and masks as GL starts': `
      const caps = [gl.DEPTH_TEST, gl.CULL_FACE, gl.POLYGON_OFFSET_FILL, gl.BLEND, gl.SCISSOR_TEST, gl.STENCIL_TEST, gl.SAMPLE_ALPHA_TO_COVERAGE, gl.DITHER].map((c) => [c, O.isEnabled.call(gl, c)])
      const cm = O.getParameter.call(gl, gl.COLOR_WRITEMASK), dm = O.getParameter.call(gl, gl.DEPTH_WRITEMASK)
      for (const [c] of caps) O.disable.call(gl, c)
      O.colorMask.call(gl, true, true, true, true); O.depthMask.call(gl, true)
      return () => { for (const [c, on] of caps) (on ? O.enable : O.disable).call(gl, c); O.colorMask.call(gl, ...cm); O.depthMask.call(gl, dm) }`,
    'no sampler objects': `
      const act = O.getParameter.call(gl, gl.ACTIVE_TEXTURE), keep = []
      for (let u = 0; u < 32; u++) { O.activeTexture.call(gl, gl.TEXTURE0 + u); const s = O.getParameter.call(gl, gl.SAMPLER_BINDING); if (s) { keep.push([u, s]); O.bindSampler.call(gl, u, null) } }
      ;(W.info ||= {}).samplerObjects = keep.length
      O.activeTexture.call(gl, act)
      return () => { for (const [u, s] of keep) O.bindSampler.call(gl, u, s) }`,
  }
  const c1 = await b.capture(`{ state: false, ticks: 2, test: [${solid}, ${panes}], nofresh: true, translated: true, others: [], states: ${JSON.stringify(states)} }`)
  b.write('states.json', c1.results || [])
  show(c1)
  console.log('INFO', JSON.stringify(await b.ev('window.__w.info || null')))
  for (const id of [solid, panes]) {
    const n = await b.ev(`(window.__w.translated && window.__w.translated[${id}] || []).length`)
    for (let i = 0; i < n; i++) {
      const s = await b.ev(`window.__w.translated[${id}][${i}]`)
      b.write(`translated_${id}_${s.includes('gl_Position') ? 'vertex' : 'fragment'}.glsl`, s)
    }
  }
  // Statements of the deciding branch, one cut or one kept.
  await b.ev(`(() => {
    const W = window.__w
    let n = 0
    W.fresh = (src) => src + '\\n// probe ' + (++n) + ' ' + Math.random() + '\\n'
    const CALLS = {
      grime: ['m_p.m_color*=m_anka_grime(m_v_along, m_age);', ''],
      worked: ['m_anka_worked(m_p.m_color,', 'if (false) m_anka_worked(m_p.m_color,'],
      carvedblock: ['if (m_carved)', 'if (false)'],
      carved: ['m_reached=m_anka_carved(', 'if (false) m_reached=m_anka_carved('],
      handmade: ['m_anka_handmade(m_p.m_color', 'if (false) m_anka_handmade(m_p.m_color'],
      fitted: ['m_anka_fitted(m_p.m_color', 'if (false) m_anka_fitted(m_p.m_color'],
      age: ['m_p.m_rough+=m_anka_front_age(', 'if (false) m_p.m_rough+=m_anka_front_age('],
      bills: ['m_anka_bills(m_p.m_color', 'if (false) m_anka_bills(m_p.m_color'],
    }
    W.missed = []
    W.cut = (src, names) => { for (const k of names) { const [a, z] = CALLS[k]; if (!src.includes(a)) W.missed.push(k); src = src.replace(a, z) } return src }
    W.names = Object.keys(CALLS)
    W.swapText = (src, a, z) => { if (!src.includes(a)) W.missed.push(a.slice(0, 30)); return src.split(a).join(z) }
    return 0
  })()`)
  const names = ['grime', 'worked', 'carvedblock', 'carved', 'handmade', 'fitted', 'age', 'bills']
  const inside = ['carved', 'handmade', 'fitted']
  const F = (expr) => `const W = window.__w; return W.fresh(isV ? src : ${expr})`
  const edits = { 'none of the eight': F(`W.cut(src, ${JSON.stringify(names.filter((x) => x !== 'carvedblock'))})`) }
  for (const k of names) edits['without ' + k] = F(`W.cut(src, ${JSON.stringify([k])})`)
  for (const k of names.filter((x) => x !== 'carvedblock')) edits['only ' + k] = F(`W.cut(src, ${JSON.stringify(names.filter((x) => x !== k && x !== 'carvedblock'))})`)
  edits['bills: one round of its loop'] = F(`W.swapText(src, 'for (int m_i=0;(m_i < 2);m_i++)', 'for (int m_i=0;(m_i < 1);m_i++)')`)
  edits['every loop in user code: break at once'] = F(`W.swapText(src, 'for (int m_i=0;(m_i < 2);m_i++)\\n\\t\\t{', 'for (int m_i=0;(m_i < 2);m_i++)\\n\\t\\t{ break;')`)
  const c2 = await b.capture(`{ state: false, ticks: 2, test: [${solid}], nofresh: true, others: [], edits: ${JSON.stringify(edits)} }`)
  b.write('tests.json', c2.results || [])
  show(c2)
  b.write('errors.json', await b.ev('({ tagErr: window.__w.tagErr || null, editErr: window.__w.editErr || null, missed: window.__w.missed, frame: window.__w.frame })'))
  console.log('MISSED', JSON.stringify(await b.ev('window.__w.missed')))
}
