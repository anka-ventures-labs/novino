// In the page itself: is it the program as it was linked there, or what is bound when it draws?
export default async function (b) {
  const first = await b.capture('{ state: true, ticks: 2 }')
  const kinds = {}
  for (const d of first.draws) {
    const key = d.tag + (String(d.colorMask).includes('true') ? ':colour' : d.viewport[2] === 1280 ? ':depth' : ':shadow')
    kinds[key] ??= d.prog
  }
  console.log('KINDS', JSON.stringify(kinds))
  const pre = {}
  for (const d of first.draws) if (d.pre || d.err) (pre[d.prog + ':' + d.pre + ':' + d.err] ||= []).push(d.i)
  console.log('ERRORS AT DRAWS', JSON.stringify(pre).slice(0, 600))
  const test = [kinds['SOLID:depth'], kinds['PANES:depth'], kinds['SOLID:shadow'], kinds['SOLID:colour']].filter((x) => x !== undefined)
  const others = [kinds['SOLID:depth'], kinds['PANES:depth']].filter((x) => x !== undefined)
  const c = await b.capture(`{ state: false, ticks: 2, test: ${JSON.stringify(test)}, others: ${JSON.stringify(others)} }`)
  b.write('tests.json', c.results || [])
  for (const r of c.results || []) {
    console.log('-----', r.tag, r.id, JSON.stringify({ args: r.args, currentIsIt: r.currentIsIt, currentTag: r.currentTag, link: r.link, varyings: r.varyings, discardOn: r.discardOn, tfActive: r.tfActive, freshLinked: r.freshLinked, freshLog: r.freshLog, fail: r.fail }))
    for (const [k, v] of Object.entries(r)) if (v && typeof v === 'object' && 'points' in v) console.log('   ', k.padEnd(18), JSON.stringify(v))
  }
  // The walls' colour draws write depth themselves, as they would without a depth prepass.
  await b.ev(`window.__w.mods.SOLID = (gl, rec, p) => { if (!gl.getParameter(gl.COLOR_WRITEMASK)[0]) return null; const m = gl.getParameter(gl.DEPTH_WRITEMASK); gl.depthMask(true); return () => gl.depthMask(m) }; 0`)
  await b.sleep(500)
  await b.capture('{ state: false, ticks: 2 }')
  await b.sleep(300)
  await b.shot('walls_write_depth.png')
  await b.ev('window.__w.mods.SOLID = null; 0')
  b.write('errors.json', await b.ev('({ tagErr: window.__w.tagErr || null, editErr: window.__w.editErr || null, frame: window.__w.frame })'))
}
