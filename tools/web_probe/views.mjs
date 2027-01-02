// Pictures of some views of tests/web_views.json, a few per run so that the page holds little of the town at once.
//   PROBE_VIEWS=s1-plaza,s1-dusk node probe.mjs --page SITE --view none --hook tools/web_probe/no_hook.js --exp tools/web_probe/views.mjs --out DIR
// Writes DIR/<id>.png and DIR/views_<first id>.json with what the game and the page say (draws, errors, GL errors).
export default async function (b) {
  const ids = (process.env.PROBE_VIEWS || 's1-plaza,s1-dusk').split(',').filter(Boolean)
  const gl = await b.ev(`(() => { const c = document.querySelector('canvas'); const g = c && c.getContext('webgl2'); if (!g) return null; const d = g.getExtension('WEBGL_debug_renderer_info'); return d ? g.getParameter(d.UNMASKED_RENDERER_WEBGL) : g.getParameter(g.RENDERER) })()`)
  console.log('GL', gl)
  const report = { gl, views: {} }
  for (const id of ids) {
    await b.setView(id)
    // The sound banner would stand in the picture, and a view far away needs its town loaded.
    await b.ev(`(() => { const e = document.getElementById('sound'); if (e) e.style.display = 'none'; return 0 })()`)
    await b.sleep(2500)
    await b.shot(`${id}.png`)
    const st = await b.state()
    const glErr = await b.ev(`(() => { const c = document.querySelector('canvas'); const g = c && c.getContext('webgl2'); return g ? g.getError() : -1 })()`)
    report.views[id] = { draws: st.draws, tris: st.tris, shadowDraws: st.shadowDraws, frontsNamed: st.frontsNamed, glErr }
    console.log('VIEW', id, JSON.stringify(report.views[id]))
  }
  report.errors = b.logs.error.slice(0, 40)
  report.exceptions = b.logs.exception.slice(0, 20)
  report.warnings = [...new Set(b.logs.warn)].slice(0, 40)
  console.log('ERRORS', report.errors.length, 'EXCEPTIONS', report.exceptions.length, 'WARNINGS', report.warnings.length)
  for (const e of report.errors.slice(0, 8)) console.log('  error:', String(e).slice(0, 200))
  for (const e of report.exceptions.slice(0, 8)) console.log('  exception:', String(e).slice(0, 200))
  b.write(`views_${ids[0]}.json`, report)
}
