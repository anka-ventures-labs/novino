// Does the set of extensions that is on when the shaders are compiled matter?
export default (s, read) => {
  const panes = read('case_PANES_depth.json')
  return [
    { name: 'walls depth', ...s },
    { name: 'panes depth', ...panes },
  ]
}
