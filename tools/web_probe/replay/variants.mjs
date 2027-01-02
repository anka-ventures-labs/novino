// First round: does the fault come again on a page of its own, and which half holds it?
export default (s, read) => {
  const panes = read('case_PANES_depth.json')
  const colour = read('case_SOLID_colour.json')
  const empty = s.fs.slice(0, s.fs.lastIndexOf('\nvoid main() {')) + '\nvoid main() {\n}\n'
  return [
    { name: 'walls depth, as it is', ...s },
    { name: 'walls depth, no feedback', ...s, tf: false },
    { name: 'panes depth', ...panes },
    { name: 'walls colour', ...colour },
    { name: 'walls vs + panes fs', vs: s.vs, fs: panes.fs },
    { name: 'panes vs + walls fs', vs: panes.vs, fs: s.fs },
    { name: 'walls depth, not invariant', vs: s.vs.replace('invariant gl_Position;', ''), fs: s.fs },
    { name: 'walls depth, empty fragment main', vs: s.vs, fs: empty },
  ]
}
