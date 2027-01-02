// Injected before any page script. Tags the programs of the fronts and records, for one frame on demand,
// every draw with such a program: state, errors, and whether any sample passed.
(() => {
  const P = WebGL2RenderingContext.prototype
  const O = {}
  for (const k of Object.getOwnPropertyNames(P)) { const d = Object.getOwnPropertyDescriptor(P, k); if (d && typeof d.value === 'function') O[k] = d.value }
  const W = window.__w = { progs: [], cur: null, cap: null, on: null, frame: 0, done: [], mods: {}, edits: [] }
  const srcOf = new WeakMap()
  const oSS = P.shaderSource
  P.shaderSource = function (s, src) {
    for (const e of W.edits) { try { src = e(src, this.getShaderParameter(s, this.SHADER_TYPE) === this.VERTEX_SHADER) } catch (err) { W.editErr = String(err) } }
    srcOf.set(s, src)
    return oSS.call(this, s, src)
  }
  const oAS = P.attachShader
  P.attachShader = function (p, s) { (p.__sh ||= []).push(s); return oAS.call(this, p, s) }
  const oLP = P.linkProgram
  const wantTF = !location.search.includes('notf=1')
  P.linkProgram = function (p) {
    let tag = null, srcs = [], all = ''
    try {
      srcs = (p.__sh || []).map((s) => srcOf.get(s) || '')
      all = srcs.join('\n')
      if (all.includes('m_v_cell') && all.includes('m_anka_front_kinds')) {
        if (/m_rolled\s*=\s*\(+false/.test(all)) tag = 'SOLID'
        else if (/m_rolled\s*=\s*\(+true/.test(all)) tag = 'PANES'
        else tag = 'CLEAR'
      }
      if (tag && wantTF) this.transformFeedbackVaryings(p, W.tfNames || ['gl_Position'], this.INTERLEAVED_ATTRIBS)
    } catch (e) { W.tagErr = String(e) }
    const r = oLP.call(this, p)
    try {
      if (tag) {
        const defs = [...new Set((all.match(/^#define\s+\w+.*$/gm) || []).map((d) => d.replace(/^#define\s+/, '').trim()))].filter((d) => !/^(M_PI|MAX_|SHADER_|FLAGS_|LIGHT_|INSTANCE_|PI\b|TAU|E\b)/.test(d))
        p.__tag = tag
        p.__id = W.progs.length
        p.__srcs = srcs
        W.byId ||= []
        W.byId[p.__id] = p
        W.progs.push({ id: p.__id, tag, defs: defs.slice(0, 80), vlen: srcs[0]?.length, flen: srcs[1]?.length })
      }
    } catch (e) { W.tagErr = String(e) }
    return r
  }
  const oUP = P.useProgram
  P.useProgram = function (p) { W.cur = p; return oUP.call(this, p) }

  const state = (gl) => {
    const fb = gl.getParameter(gl.DRAW_FRAMEBUFFER_BINDING)
    return {
      fb: fb ? (fb.__n ??= (W.fbn = (W.fbn || 0) + 1)) : 0,
      depthTest: gl.isEnabled(gl.DEPTH_TEST), depthFunc: gl.getParameter(gl.DEPTH_FUNC), depthMask: gl.getParameter(gl.DEPTH_WRITEMASK),
      colorMask: gl.getParameter(gl.COLOR_WRITEMASK).join(','), cull: gl.isEnabled(gl.CULL_FACE), cullMode: gl.getParameter(gl.CULL_FACE_MODE), front: gl.getParameter(gl.FRONT_FACE),
      blend: gl.isEnabled(gl.BLEND), stencil: gl.isEnabled(gl.STENCIL_TEST), scissor: gl.isEnabled(gl.SCISSOR_TEST),
      viewport: Array.from(gl.getParameter(gl.VIEWPORT)), range: Array.from(gl.getParameter(gl.DEPTH_RANGE)),
      discard: gl.isEnabled(gl.RASTERIZER_DISCARD), poly: gl.isEnabled(gl.POLYGON_OFFSET_FILL),
    }
  }
  const deep = (gl, p) => {
    const out = { attrs: [], blocks: {}, uniforms: {}, samplers: [] }
    const na = gl.getProgramParameter(p, gl.ACTIVE_ATTRIBUTES)
    for (let i = 0; i < na; i++) {
      const a = gl.getActiveAttrib(p, i), loc = gl.getAttribLocation(p, a.name)
      if (loc < 0) { out.attrs.push({ name: a.name, loc }); continue }
      const buf = gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_BUFFER_BINDING)
      let size = null
      if (buf) { const prev = gl.getParameter(gl.ARRAY_BUFFER_BINDING); gl.bindBuffer(gl.ARRAY_BUFFER, buf); size = gl.getBufferParameter(gl.ARRAY_BUFFER, gl.BUFFER_SIZE); gl.bindBuffer(gl.ARRAY_BUFFER, prev) }
      out.attrs.push({ name: a.name, loc, type: a.type, on: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_ENABLED), n: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_SIZE), t: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_TYPE),
        norm: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_NORMALIZED), int: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_INTEGER), stride: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_STRIDE), off: gl.getVertexAttribOffset(loc, gl.VERTEX_ATTRIB_ARRAY_POINTER),
        div: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_DIVISOR), buf: buf ? (buf.__n ??= (W.bn = (W.bn || 0) + 1)) : 0, bufSize: size, cur: Array.from(gl.getVertexAttrib(loc, gl.CURRENT_VERTEX_ATTRIB)) })
    }
    const eb = gl.getParameter(gl.ELEMENT_ARRAY_BUFFER_BINDING)
    out.elemSize = eb ? gl.getBufferParameter(gl.ELEMENT_ARRAY_BUFFER, gl.BUFFER_SIZE) : null
    const nu = gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS)
    const idx = [...Array(nu).keys()]
    const blk = gl.getActiveUniforms(p, idx, gl.UNIFORM_BLOCK_INDEX), offs = gl.getActiveUniforms(p, idx, gl.UNIFORM_OFFSET)
    const bufs = {}
    let unit = 0
    for (let i = 0; i < nu; i++) {
      const u = gl.getActiveUniform(p, i)
      if (blk[i] < 0) {
        const loc = gl.getUniformLocation(p, u.name)
        let v = loc ? gl.getUniform(p, loc) : null
        if (v && v.length !== undefined) v = Array.from(v)
        if (u.type === gl.SAMPLER_2D || u.type === gl.SAMPLER_2D_ARRAY || u.type === gl.SAMPLER_CUBE || u.type === gl.SAMPLER_3D || u.type === gl.SAMPLER_2D_SHADOW || u.type === gl.SAMPLER_2D_ARRAY_SHADOW || u.type === 0x8DC5 || u.type === 0x8DCA || u.type === 0x8DD2) {
          const prevU = gl.getParameter(gl.ACTIVE_TEXTURE)
          gl.activeTexture(gl.TEXTURE0 + v)
          const bind = { [gl.SAMPLER_2D]: gl.TEXTURE_BINDING_2D, [gl.SAMPLER_2D_SHADOW]: gl.TEXTURE_BINDING_2D, [gl.SAMPLER_2D_ARRAY]: gl.TEXTURE_BINDING_2D_ARRAY, [gl.SAMPLER_2D_ARRAY_SHADOW]: gl.TEXTURE_BINDING_2D_ARRAY, [gl.SAMPLER_CUBE]: gl.TEXTURE_BINDING_CUBE_MAP, [gl.SAMPLER_3D]: gl.TEXTURE_BINDING_3D }[u.type] || gl.TEXTURE_BINDING_2D
          const tex = gl.getParameter(bind)
          out.samplers.push({ name: u.name, type: u.type, unit: v, tex: tex ? (tex.__n ??= (W.tn = (W.tn || 0) + 1)) : 0 })
          gl.activeTexture(prevU)
        } else out.uniforms[u.name] = v
        continue
      }
      const bi = blk[i], bname = gl.getActiveUniformBlockName(p, bi)
      if (!bufs[bi]) {
        const binding = gl.getActiveUniformBlockParameter(p, bi, gl.UNIFORM_BLOCK_BINDING)
        const buf = gl.getIndexedParameter(gl.UNIFORM_BUFFER_BINDING, binding)
        const start = gl.getIndexedParameter(gl.UNIFORM_BUFFER_START, binding)
        let data = null
        if (buf) {
          const prev = gl.getParameter(gl.UNIFORM_BUFFER_BINDING)
          gl.bindBuffer(gl.UNIFORM_BUFFER, buf)
          const size = gl.getBufferParameter(gl.UNIFORM_BUFFER, gl.BUFFER_SIZE)
          data = new Float32Array(Math.floor((size - start) / 4))
          gl.getBufferSubData(gl.UNIFORM_BUFFER, start, data)
          gl.bindBuffer(gl.UNIFORM_BUFFER, prev)
        }
        bufs[bi] = { data, binding, need: gl.getActiveUniformBlockParameter(p, bi, gl.UNIFORM_BLOCK_DATA_SIZE) }
        out.blocks[bname] = { binding, need: bufs[bi].need, have: data ? data.length * 4 : null, vals: {} }
      }
      const d = bufs[bi].data
      const n = { [gl.FLOAT]: 1, [gl.FLOAT_VEC2]: 2, [gl.FLOAT_VEC3]: 3, [gl.FLOAT_VEC4]: 4, [gl.FLOAT_MAT4]: 16, [gl.FLOAT_MAT3]: 12, [gl.INT]: 1, [gl.UNSIGNED_INT]: 1, [gl.BOOL]: 1 }[u.type] || 4
      const isInt = u.type === gl.INT || u.type === gl.UNSIGNED_INT || u.type === gl.BOOL
      if (d) {
        const at = offs[i] / 4
        let vals = Array.from(d.subarray(at, at + Math.min(n * Math.min(u.size, 2), 32)))
        if (isInt) vals = Array.from(new Int32Array(d.buffer, d.byteOffset + offs[i], 1))
        out.blocks[bname].vals[u.name] = vals
      }
    }
    return out
  }
  const readBuf = (gl, target, bindingEnum, buf, bytes) => {
    const prev = gl.getParameter(bindingEnum)
    gl.bindBuffer(target, buf)
    const size = Math.min(bytes ?? 1e9, gl.getBufferParameter(target, gl.BUFFER_SIZE))
    const data = new Uint8Array(size)
    gl.getBufferSubData(target, 0, data)
    gl.bindBuffer(target, prev)
    return data
  }
  const oDAI = P.drawArraysInstanced
  const feedback = (gl, p, inst, nOut) => {
    const b6 = gl.getVertexAttrib(6, gl.VERTEX_ATTRIB_ARRAY_BUFFER_BINDING), b0 = gl.getVertexAttrib(0, gl.VERTEX_ATTRIB_ARRAY_BUFFER_BINDING), b12 = gl.getVertexAttrib(12, gl.VERTEX_ATTRIB_ARRAY_BUFFER_BINDING)
    const custom = new Float32Array(readBuf(gl, gl.ARRAY_BUFFER, gl.ARRAY_BUFFER_BINDING, b6).buffer)
    const nV = custom.length / 4
    const vraw = readBuf(gl, gl.ARRAY_BUFFER, gl.ARRAY_BUFFER_BINDING, b0)
    const pos = new Float32Array(vraw.buffer, 0, nV * 3)
    const iraw = readBuf(gl, gl.ARRAY_BUFFER, gl.ARRAY_BUFFER_BINDING, b12, inst * 64)
    const prevTF = gl.getParameter(gl.TRANSFORM_FEEDBACK_BINDING), prevTB = gl.getParameter(gl.TRANSFORM_FEEDBACK_BUFFER_BINDING), hadDiscard = gl.isEnabled(gl.RASTERIZER_DISCARD)
    const tfo = gl.createTransformFeedback(), buf = gl.createBuffer()
    gl.bindTransformFeedback(gl.TRANSFORM_FEEDBACK, tfo)
    gl.bindBuffer(gl.TRANSFORM_FEEDBACK_BUFFER, buf)
    gl.bufferData(gl.TRANSFORM_FEEDBACK_BUFFER, nV * inst * nOut * 4, gl.STATIC_READ)
    gl.bindBufferBase(gl.TRANSFORM_FEEDBACK_BUFFER, 0, buf)
    gl.enable(gl.RASTERIZER_DISCARD)
    gl.beginTransformFeedback(gl.POINTS)
    oDAI.call(gl, gl.POINTS, 0, nV, inst)
    gl.endTransformFeedback()
    if (!hadDiscard) gl.disable(gl.RASTERIZER_DISCARD)
    const out = new Float32Array(nV * inst * nOut)
    gl.getBufferSubData(gl.TRANSFORM_FEEDBACK_BUFFER, 0, out)
    gl.bindBufferBase(gl.TRANSFORM_FEEDBACK_BUFFER, 0, null)
    gl.bindTransformFeedback(gl.TRANSFORM_FEEDBACK, prevTF)
    gl.bindBuffer(gl.TRANSFORM_FEEDBACK_BUFFER, prevTB)
    gl.deleteTransformFeedback(tfo); gl.deleteBuffer(buf)
    return { nV, inst, nOut, out, pos: Array.from(pos), custom: Array.from(custom), instF: Array.from(new Float32Array(iraw.buffer, 0, inst * 16)), instU: Array.from(new Uint32Array(iraw.buffer, 0, inst * 16)), err: gl.getError() }
  }
  // Sizes of pictures, which WebGL does not tell afterwards.
  for (const [name, bind, wi, hi, fi] of [['texImage2D', 0x8069, 3, 4, 2], ['texStorage2D', 0x8069, 3, 4, 2], ['texImage3D', 0x8C1D, 3, 4, 2], ['texStorage3D', 0x8C1D, 3, 4, 2]]) {
    const o = P[name]
    P[name] = function (...a) {
      try {
        if (a[0] === 0x0DE1 || a[0] === 0x8C1A) { const t = this.getParameter(a[0] === 0x0DE1 ? 0x8069 : 0x8C1D); if (t && (name.startsWith('texStorage') || a[1] === 0) && typeof a[wi] === 'number') { t.__w = a[wi]; t.__h = a[hi]; t.__f = a[fi] } }
      } catch (e) {}
      return o.apply(this, a)
    }
  }
  const b64 = (u8) => { let s = ''; for (let i = 0; i < u8.length; i += 0x8000) s += String.fromCharCode.apply(null, u8.subarray(i, i + 0x8000)); return btoa(s) }
  // All that one draw needs, to draw it again on a page of its own.
  const grab = (gl, p, a) => {
    const out = { args: a.slice(0, 5), blocks: [], uniforms: [], samplers: [], attrs: [], bufs: {}, textures: {} }
    const nb = gl.getProgramParameter(p, gl.ACTIVE_UNIFORM_BLOCKS)
    for (let i = 0; i < nb; i++) {
      const name = gl.getActiveUniformBlockName(p, i), binding = gl.getActiveUniformBlockParameter(p, i, gl.UNIFORM_BLOCK_BINDING), size = gl.getActiveUniformBlockParameter(p, i, gl.UNIFORM_BLOCK_DATA_SIZE)
      const buf = gl.getIndexedParameter(gl.UNIFORM_BUFFER_BINDING, binding), start = gl.getIndexedParameter(gl.UNIFORM_BUFFER_START, binding)
      let bytes = null
      if (buf) {
        const prev = gl.getParameter(gl.UNIFORM_BUFFER_BINDING)
        gl.bindBuffer(gl.UNIFORM_BUFFER, buf)
        const have = gl.getBufferParameter(gl.UNIFORM_BUFFER, gl.BUFFER_SIZE)
        const data = new Uint8Array(Math.min(size, have - start))
        gl.getBufferSubData(gl.UNIFORM_BUFFER, start, data)
        gl.bindBuffer(gl.UNIFORM_BUFFER, prev)
        bytes = b64(data)
      }
      out.blocks.push({ name, binding, size, bytes })
    }
    const nu = gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS)
    const idx = [...Array(nu).keys()]
    const blk = gl.getActiveUniforms(p, idx, gl.UNIFORM_BLOCK_INDEX)
    for (let i = 0; i < nu; i++) {
      if (blk[i] >= 0) continue
      const u = gl.getActiveUniform(p, i), loc = gl.getUniformLocation(p, u.name)
      let v = loc ? gl.getUniform(p, loc) : null
      if (v && v.length !== undefined) v = Array.from(v)
      const isSampler = [gl.SAMPLER_2D, gl.SAMPLER_2D_ARRAY, gl.SAMPLER_CUBE, gl.SAMPLER_3D, gl.SAMPLER_2D_SHADOW, gl.SAMPLER_2D_ARRAY_SHADOW, gl.SAMPLER_CUBE_SHADOW, 0x8DCA, 0x8DD2, 0x8DC5].includes(u.type)
      if (!isSampler) { out.uniforms.push({ name: u.name, type: u.type, size: u.size, value: v }); continue }
      const rec = { name: u.name, type: u.type, unit: v }
      if (v !== null && u.type === gl.SAMPLER_2D) {
        const prevU = gl.getParameter(gl.ACTIVE_TEXTURE)
        gl.activeTexture(gl.TEXTURE0 + v)
        const tex = gl.getParameter(gl.TEXTURE_BINDING_2D)
        if (tex) {
          Object.assign(rec, { w: tex.__w, h: tex.__h, f: tex.__f, min: gl.getTexParameter(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER), mag: gl.getTexParameter(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER) })
          if (tex.__w && tex.__w * tex.__h <= 65536 && (tex.__f === gl.RGBA32F || tex.__f === gl.RGBA16F || tex.__f === gl.RGBA8)) {
            gl.getExtension('EXT_color_buffer_float')
            const prevF = gl.getParameter(gl.FRAMEBUFFER_BINDING), fbo = gl.createFramebuffer()
            gl.bindFramebuffer(gl.FRAMEBUFFER, fbo)
            gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tex, 0)
            rec.status = gl.checkFramebufferStatus(gl.FRAMEBUFFER)
            if (rec.status === gl.FRAMEBUFFER_COMPLETE) {
              const px = new Float32Array(tex.__w * tex.__h * 4)
              gl.readPixels(0, 0, tex.__w, tex.__h, gl.RGBA, gl.FLOAT, px)
              rec.pixels = b64(new Uint8Array(px.buffer))
            }
            gl.bindFramebuffer(gl.FRAMEBUFFER, prevF)
            gl.deleteFramebuffer(fbo)
          }
        }
        gl.activeTexture(prevU)
      }
      out.samplers.push(rec)
    }
    const na = gl.getProgramParameter(p, gl.ACTIVE_ATTRIBUTES)
    for (let i = 0; i < na; i++) {
      const at = gl.getActiveAttrib(p, i), loc = gl.getAttribLocation(p, at.name)
      if (loc < 0) continue
      const buf = gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_BUFFER_BINDING)
      const rec = { name: at.name, loc, type: at.type, on: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_ENABLED), n: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_SIZE), t: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_TYPE),
        norm: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_NORMALIZED), int: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_INTEGER), stride: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_STRIDE), off: gl.getVertexAttribOffset(loc, gl.VERTEX_ATTRIB_ARRAY_POINTER),
        div: gl.getVertexAttrib(loc, gl.VERTEX_ATTRIB_ARRAY_DIVISOR), cur: Array.from(gl.getVertexAttrib(loc, gl.CURRENT_VERTEX_ATTRIB)), buf: null }
      if (buf) {
        rec.buf = (buf.__n ??= (W.bn = (W.bn || 0) + 1))
        if (!out.bufs[rec.buf]) out.bufs[rec.buf] = b64(readBuf(gl, gl.ARRAY_BUFFER, gl.ARRAY_BUFFER_BINDING, buf, rec.div ? (a[4] || 1) * 64 : undefined))
      }
      out.attrs.push(rec)
    }
    const eb = gl.getParameter(gl.ELEMENT_ARRAY_BUFFER_BINDING)
    if (eb) { const d = new Uint8Array(gl.getBufferParameter(gl.ELEMENT_ARRAY_BUFFER, gl.BUFFER_SIZE)); gl.getBufferSubData(gl.ELEMENT_ARRAY_BUFFER, 0, d); out.index = b64(d) }
    out.srcs = p.__srcs
    out.err = gl.getError()
    return out
  }
  // Positions back from the draw as it stands, with whatever program is current. The store is filled with -777 first, to tell "wrote nothing" from "wrote noughts".
  const tfRun = (gl, nV, inst) => {
    while (O.getError.call(gl)) {}
    const prevTF = O.getParameter.call(gl, gl.TRANSFORM_FEEDBACK_BINDING), prevTB = O.getParameter.call(gl, gl.TRANSFORM_FEEDBACK_BUFFER_BINDING), hadDiscard = O.isEnabled.call(gl, gl.RASTERIZER_DISCARD)
    const tfo = O.createTransformFeedback.call(gl), buf = O.createBuffer.call(gl)
    O.bindTransformFeedback.call(gl, gl.TRANSFORM_FEEDBACK, tfo)
    O.bindBuffer.call(gl, gl.TRANSFORM_FEEDBACK_BUFFER, buf)
    O.bufferData.call(gl, gl.TRANSFORM_FEEDBACK_BUFFER, new Float32Array(nV * inst * 4).fill(-777), gl.STATIC_READ)
    O.bindBufferBase.call(gl, gl.TRANSFORM_FEEDBACK_BUFFER, 0, buf)
    O.enable.call(gl, gl.RASTERIZER_DISCARD)
    const errs = []
    O.beginTransformFeedback.call(gl, gl.POINTS); errs.push(O.getError.call(gl))
    O.drawArraysInstanced.call(gl, gl.POINTS, 0, nV, inst); errs.push(O.getError.call(gl))
    O.endTransformFeedback.call(gl); errs.push(O.getError.call(gl))
    if (!hadDiscard) O.disable.call(gl, gl.RASTERIZER_DISCARD)
    const out = new Float32Array(nV * inst * 4)
    O.getBufferSubData.call(gl, gl.TRANSFORM_FEEDBACK_BUFFER, 0, out)
    O.bindBufferBase.call(gl, gl.TRANSFORM_FEEDBACK_BUFFER, 0, null)
    O.bindTransformFeedback.call(gl, gl.TRANSFORM_FEEDBACK, prevTF)
    O.bindBuffer.call(gl, gl.TRANSFORM_FEEDBACK_BUFFER, prevTB)
    O.deleteTransformFeedback.call(gl, tfo); O.deleteBuffer.call(gl, buf)
    let zero = 0, untouched = 0
    for (let i = 0; i < out.length; i += 4) { if (out[i] === 0 && out[i + 1] === 0 && out[i + 2] === 0 && out[i + 3] === 0) zero++; if (out[i] === -777) untouched++ }
    return { points: out.length / 4, zero, untouched, first: Array.from(out.subarray(0, 8)).map((x) => +x.toFixed(3)), errs }
  }
  const SAMPLERS = [0x8B5E, 0x8DC1, 0x8B60, 0x8B5F, 0x8B62, 0x8DC4, 0x8DC5, 0x8DCA, 0x8DD2]
  // The same texts linked anew, with what the old program was told.
  const rebuild = (gl, p, edit) => {
    const made = []
    const q = O.createProgram.call(gl)
    for (let src of p.__srcs) {
      const isV = src.includes('gl_Position')
      if (edit) src = edit(src, isV)
      const sh = O.createShader.call(gl, isV ? gl.VERTEX_SHADER : gl.FRAGMENT_SHADER)
      O.shaderSource.call(gl, sh, src); O.compileShader.call(gl, sh); O.attachShader.call(gl, q, sh); made.push(sh)
    }
    const na = O.getProgramParameter.call(gl, p, gl.ACTIVE_ATTRIBUTES)
    for (let i = 0; i < na; i++) { const a = O.getActiveAttrib.call(gl, p, i); O.bindAttribLocation.call(gl, q, O.getAttribLocation.call(gl, p, a.name), a.name) }
    O.transformFeedbackVaryings.call(gl, q, ['gl_Position'], gl.INTERLEAVED_ATTRIBS)
    O.linkProgram.call(gl, q)
    const ok = O.getProgramParameter.call(gl, q, gl.LINK_STATUS)
    const log = ok ? '' : String(O.getProgramInfoLog.call(gl, q)).slice(0, 300)
    if (ok) {
      O.useProgram.call(gl, q)
      const nb = O.getProgramParameter.call(gl, q, gl.ACTIVE_UNIFORM_BLOCKS)
      for (let i = 0; i < nb; i++) { const name = O.getActiveUniformBlockName.call(gl, q, i), at = O.getUniformBlockIndex.call(gl, p, name); if (at !== gl.INVALID_INDEX) O.uniformBlockBinding.call(gl, q, i, O.getActiveUniformBlockParameter.call(gl, p, at, gl.UNIFORM_BLOCK_BINDING)) }
      const nu = O.getProgramParameter.call(gl, q, gl.ACTIVE_UNIFORMS)
      const blk = O.getActiveUniforms.call(gl, q, [...Array(nu).keys()], gl.UNIFORM_BLOCK_INDEX)
      for (let i = 0; i < nu; i++) {
        if (blk[i] >= 0) continue
        const u = O.getActiveUniform.call(gl, q, i), to = O.getUniformLocation.call(gl, q, u.name), from = O.getUniformLocation.call(gl, p, u.name)
        if (!to || !from) continue
        const v = O.getUniform.call(gl, p, from)
        if (SAMPLERS.includes(u.type) || u.type === gl.INT || u.type === gl.BOOL) O.uniform1i.call(gl, to, v)
        else if (u.type === gl.UNSIGNED_INT) O.uniform1ui.call(gl, to, v)
        else if (u.type === gl.FLOAT) O.uniform1f.call(gl, to, v)
        else if (u.type === gl.FLOAT_VEC2) O.uniform2fv.call(gl, to, v)
        else if (u.type === gl.FLOAT_VEC3) O.uniform3fv.call(gl, to, v)
        else if (u.type === gl.FLOAT_VEC4) O.uniform4fv.call(gl, to, v)
        else if (u.type === gl.FLOAT_MAT4) O.uniformMatrix4fv.call(gl, to, false, v)
      }
    }
    return { q, ok, log, made }
  }
  const tests = (gl, p, a, c) => {
    const res = { id: p.__id, tag: p.__tag, args: a.slice(0, 5), notes: [] }
    const step = (name, fn) => { try { res[name] = fn() } catch (e) { res.notes.push(name + ': ' + String(e && e.stack || e).slice(0, 300)) } }
    const inst = a[4] || 1
    let nV = 4
    step('nV', () => {
      const b6 = O.getVertexAttrib.call(gl, 6, gl.VERTEX_ATTRIB_ARRAY_BUFFER_BINDING), prevAB = O.getParameter.call(gl, gl.ARRAY_BUFFER_BINDING)
      O.bindBuffer.call(gl, gl.ARRAY_BUFFER, b6)
      nV = O.getBufferParameter.call(gl, gl.ARRAY_BUFFER, gl.BUFFER_SIZE) / 16
      O.bindBuffer.call(gl, gl.ARRAY_BUFFER, prevAB)
      return nV
    })
    const cur = O.getParameter.call(gl, gl.CURRENT_PROGRAM)
    res.currentIsIt = cur === p
    res.currentTag = cur ? (cur.__tag || 'other') + ':' + (cur.__id ?? '?') : 'none'
    step('link', () => O.getProgramParameter.call(gl, p, gl.LINK_STATUS))
    step('varyings', () => O.getProgramParameter.call(gl, p, gl.TRANSFORM_FEEDBACK_VARYINGS))
    step('attached', () => O.getProgramParameter.call(gl, p, gl.ATTACHED_SHADERS))
    step('discardOn', () => O.isEnabled.call(gl, gl.RASTERIZER_DISCARD))
    step('tfActive', () => O.getParameter.call(gl, gl.TRANSFORM_FEEDBACK_ACTIVE))
    step('asis', () => tfRun(gl, nV, inst))
    // One piece of state changed for one draw, then put back.
    for (const [name, body] of Object.entries(c.states || {})) {
      step('state ' + name, () => {
        const undo = new Function('gl', 'O', 'W', 'p', body)(gl, O, W, p)
        const out = tfRun(gl, nV, inst)
        if (typeof undo === 'function') undo()
        return out
      })
    }
    if (c.translated) step('translated', () => {
      const ext = O.getExtension.call(gl, 'WEBGL_debug_shaders')
      if (!ext) return 'no WEBGL_debug_shaders'
      ;(W.translated ||= {})[p.__id] = O.getAttachedShaders.call(gl, p).map((s) => ext.getTranslatedShaderSource(s))
      return 'kept'
    })
    if (c.translated) step('validate', () => { O.validateProgram.call(gl, p); return { ok: O.getProgramParameter.call(gl, p, gl.VALIDATE_STATUS), log: String(O.getProgramInfoLog.call(gl, p)).slice(0, 400) } })
    if (c.translated) step('live', () => {
      const n = O.getProgramParameter.call(gl, p, gl.ACTIVE_UNIFORMS), out = []
      for (let i = 0; i < n; i++) { const u = O.getActiveUniform.call(gl, p, i); const l = O.getUniformLocation.call(gl, p, u.name); if (SAMPLERS.includes(u.type)) out.push(u.name + '@' + (l ? O.getUniform.call(gl, p, l) : 'none')) }
      return out
    })
    let fresh = null
    if (!c.nofresh) step('freshLinked', () => { fresh = rebuild(gl, p, null); res.freshLog = fresh.log; return fresh.ok })
    if (fresh?.ok) step('fresh', () => tfRun(gl, nV, inst))
    for (const [name, edit] of Object.entries(c.edits || {})) {
      step('fresh ' + name, () => {
        const f = rebuild(gl, p, new Function('src', 'isV', edit))
        const out = f.ok ? tfRun(gl, nV, inst) : { fail: f.log }
        for (const sh of f.made) O.deleteShader.call(gl, sh)
        O.deleteProgram.call(gl, f.q)
        return out
      })
    }
    for (const other of c.others || []) {
      const o = W.byId[other]
      if (!o || o === p) continue
      step('with ' + o.__tag + ':' + other, () => { O.useProgram.call(gl, o); return tfRun(gl, nV, inst) })
    }
    O.useProgram.call(gl, p)
    // The old program told again what Godot told it once.
    step('again', () => tfRun(gl, nV, inst))
    step('retold', () => {
      const nb = O.getProgramParameter.call(gl, p, gl.ACTIVE_UNIFORM_BLOCKS)
      for (let i = 0; i < nb; i++) O.uniformBlockBinding.call(gl, p, i, O.getActiveUniformBlockParameter.call(gl, p, i, gl.UNIFORM_BLOCK_BINDING))
      return tfRun(gl, nV, inst)
    })
    if (fresh) { for (const sh of fresh.made) O.deleteShader.call(gl, sh); O.deleteProgram.call(gl, fresh.q) }
    return res
  }
  const wrapDraw = (name, instAt) => {
    const o = P[name]
    P[name] = function (...a) {
      const c = W.on, p = W.cur
      if (!p || !p.__tag) return o.apply(this, a)
      if (!c) {
        // Outside a captured frame a change of state still holds, for pictures.
        const m = W.mods[p.__tag]
        if (!m) return o.apply(this, a)
        const back = m(this, { colorMask: String(this.getParameter(this.COLOR_WRITEMASK)) }, p)
        if (back === 'skip') return
        const r = o.apply(this, a)
        if (typeof back === 'function') back()
        return r
      }
      const gl = this
      const mod = W.mods[p.__tag] || W.mods['*'] || null
      const rec = { i: c.draws.length, fn: name, prog: p.__id, tag: p.__tag, args: a.slice(0, 5), pre: gl.getError() }
      rec.tick = W.frame - c.frame
      if (c.state) Object.assign(rec, state(gl))
      if (c.deep) { const k = p.__id; c.seen ||= {}; c.seen[k] = (c.seen[k] || 0) + 1; if (c.seen[k] <= c.deep) { try { rec.deep = deep(gl, p) } catch (e) { rec.deepErr = String(e) } } }
      if (c.grab && c.grab.includes(p.__id) && !(W.grabbed ||= {})[p.__id]) { try { W.grabbed[p.__id] = grab(gl, p, a) } catch (e) { rec.grabErr = String(e && e.stack || e) } }
      if (c.test && c.test.includes(p.__id) && !(c.tested ||= {})[p.__id]) { c.tested[p.__id] = true; try { (c.results ||= []).push(tests(gl, p, a, c)) } catch (e) { (c.results ||= []).push({ id: p.__id, fail: String(e && e.stack || e) }) } }
      if (c.tf) {
        c.nth ||= {}
        const nth = c.nth[p.__id] = (c.nth[p.__id] ?? -1) + 1
        rec.nth = nth
        if (c.tf.includes(nth) && (a[4] || 1) * 1 <= 400) { try { (c.fb ||= {})[p.__id + ':' + nth] = feedback(gl, p, a[4] || 1, c.nOut || 4); rec.tf = true } catch (e) { rec.tfErr = String(e) } }
      }
      let undo = null
      if (mod) undo = mod(gl, rec, p)
      if (undo === 'skip') { rec.skipped = true; c.draws.push(rec); return }
      const q = gl.createQuery()
      gl.beginQuery(gl.ANY_SAMPLES_PASSED, q)
      const r = o.apply(this, a)
      gl.endQuery(gl.ANY_SAMPLES_PASSED)
      rec.err = gl.getError()
      rec.q = q
      if (typeof undo === 'function') undo()
      c.draws.push(rec)
      return r
    }
  }
  wrapDraw('drawElementsInstanced'); wrapDraw('drawElements'); wrapDraw('drawArrays'); wrapDraw('drawArraysInstanced'); wrapDraw('drawRangeElements')

  const oRaf = window.requestAnimationFrame.bind(window)
  window.requestAnimationFrame = (cb) => oRaf((now) => {
    W.frame++
    if (W.on && W.frame >= W.on.frame + (W.on.ticks || 1)) { W.done.push(W.on); W.on = null }
    if (W.cap && !W.on) { W.on = W.cap; W.cap = null; W.on.draws = []; W.on.frame = W.frame }
    return cb(now)
  })
  W.answered = (gl) => {
    const c = W.done[0]
    if (!c) return false
    const last = c.draws.findLast((d) => d.q)
    return !last || gl.getQueryParameter(last.q, gl.QUERY_RESULT_AVAILABLE)
  }
  // Results of the queries, some frames later.
  W.collect = (gl) => {
    const c = W.done.shift()
    if (!c) return null
    W.last = c
    for (const d of c.draws) {
      if (d.q) {
        d.avail = gl.getQueryParameter(d.q, gl.QUERY_RESULT_AVAILABLE)
        d.passed = d.avail ? gl.getQueryParameter(d.q, gl.QUERY_RESULT) : null
        gl.deleteQuery(d.q)
        delete d.q
      }
    }
    const { fb, ...rest } = c
    return rest
  }
  const oGC = HTMLCanvasElement.prototype.getContext
  HTMLCanvasElement.prototype.getContext = function (type, opts) {
    const ctx = oGC.call(this, type, opts)
    if (ctx && type === 'webgl2' && !W.gl) W.gl = ctx
    return ctx
  }
})()
