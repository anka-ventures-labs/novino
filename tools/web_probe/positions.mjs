// Where do the corners of the walls land? gl_Position of some wall draws, read back by transform feedback,
// for the depth program and the colour program, with what went in.
import { summarise } from './states.mjs'
export default async function (b) {
  const c = await b.capture('{ state: true, ticks: 2, deep: 1, tf: [0, 1, 2, 30, 120] }')
  console.log('ASIS', JSON.stringify(summarise(c), null, 1))
  b.write('asis.json', c)
  b.write('progs.json', await b.ev('window.__w.progs'))
  const used = [...new Set(c.draws.map((d) => d.prog))]
  for (const id of used) {
    const srcs = await b.ev(`window.__w.byId[${id}].__srcs`)
    b.write(`prog${id}_vs.glsl`, srcs[0] || '')
    b.write(`prog${id}_fs.glsl`, srcs[1] || '')
  }
  const fb = await b.ev(`(() => {
    const fb = window.__w.last.fb || {}
    const out = {}
    for (const k in fb) {
      const f = fb[k]
      const per = f.nV * f.nOut, keep = Math.min(f.inst, 4)
      let nan = 0, zero = 0
      for (let i = 0; i < f.out.length; i += f.nOut) { if (f.out[i] !== f.out[i] || f.out[i + 3] !== f.out[i + 3]) nan++; if (f.out[i] === 0 && f.out[i + 1] === 0 && f.out[i + 3] === 0) zero++ }
      out[k] = { nV: f.nV, inst: f.inst, nOut: f.nOut, err: f.err, nan, zero, points: f.out.length / f.nOut, pos: f.pos, custom: f.custom, instF: f.instF.slice(0, keep * 16), instU: f.instU.slice(0, keep * 16), out: Array.from(f.out.subarray(0, keep * per)) }
    }
    // The same draw by two programs: are the positions the same to the bit?
    const cmp = {}
    const keys = Object.keys(fb)
    for (const a of keys) for (const z of keys) {
      const [pa, na] = a.split(':'), [pz, nz] = z.split(':')
      if (na !== nz || +pa >= +pz) continue
      const x = fb[a].out, y = fb[z].out
      if (x.length !== y.length) { cmp[a + ' vs ' + z] = 'other size'; continue }
      let same = 0, diff = 0, most = 0, nearer = 0, farther = 0
      for (let i = 0; i < x.length; i++) { if (x[i] === y[i] || (x[i] !== x[i] && y[i] !== y[i])) same++; else { diff++; most = Math.max(most, Math.abs(x[i] - y[i])) } }
      for (let i = 0; i < x.length; i += fb[a].nOut) { const da = x[i + 2] / x[i + 3], dz = y[i + 2] / y[i + 3]; if (da > dz) nearer++; else if (da < dz) farther++ }
      cmp[a + ' vs ' + z] = { same, diff, most, firstDeeper: nearer, secondDeeper: farther }
    }
    return { out, cmp }
  })()`)
  b.write('feedback.json', fb)
  console.log('CMP', JSON.stringify(fb.cmp, null, 1))
  await b.shot('asis.png')
  b.write('errors.json', await b.ev('({ tagErr: window.__w.tagErr || null, editErr: window.__w.editErr || null, frame: window.__w.frame })'))
}
