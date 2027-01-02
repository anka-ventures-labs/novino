// The page as published, on another way from Chrome to the card (--angle vulkan, swiftshader ...): do the walls' depth programs draw there?
export default async function (b) {
  console.log('GL', JSON.stringify(await b.ev(`(() => { const gl = window.__w.gl, d = gl.getExtension('WEBGL_debug_renderer_info'); return { renderer: d ? gl.getParameter(d.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER), version: gl.getParameter(gl.VERSION) } })()`)))
  await b.shot('view.png')
  const first = await b.capture('{ state: true, ticks: 2 }')
  const kinds = {}
  for (const d of first.draws) {
    const key = d.tag + (String(d.colorMask).includes('true') ? ':colour' : d.viewport[2] === 1280 ? ':depth' : ':shadow')
    kinds[key] ??= d.prog
  }
  console.log('KINDS', JSON.stringify(kinds))
  const ids = [kinds['SOLID:depth'], kinds['SOLID:shadow'], kinds['PANES:depth']].filter((x) => x != null)
  const c = await b.capture(`{ state: false, ticks: 2, test: [${ids}], nofresh: true, others: [] }`)
  b.write('tests.json', c.results || [])
  for (const r of c.results || []) {
    console.log('-----', r.tag, r.id, JSON.stringify({ args: r.args, currentIsIt: r.currentIsIt, link: r.link, notes: r.notes, fail: r.fail }))
    for (const [k, v] of Object.entries(r)) if (v && typeof v === 'object' && ('points' in v || 'fail' in v)) console.log('   ', k.padEnd(20), 'points' in v ? (v.untouched ? 'NOTHING' : 'draws  ') + ' ' + JSON.stringify(v.first.slice(0, 4)) + ' zero ' + v.zero + ' errs ' + v.errs : JSON.stringify(v))
  }
}
