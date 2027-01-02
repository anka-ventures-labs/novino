// A phone has neither the screen nor the memory for the largest mip of each texture.
// Strip the top mip(s) of compressed textures inside an exported PCK without re-importing:
// the smaller mip levels are already stored sequentially in Godot 4.7.2's .ctex / .ctexarray.
// Godot 4.7.2 files have a 36-byte header, then per image a 16-byte header and its mip chain.
// Also provides PCK v4 inspection, plain-script unpacking (.gdc Zstd -> plain binary tokens),
// and coverage-ordered texture budget fitting for `pack.mjs`.
import { createHash } from 'node:crypto'
import { zstdDecompressSync } from 'node:zlib'

const OWN = 36, IMAGE = 16
// Default mobile mip-strip formats (16 bytes per 4x4 block): ETC2_RG11 (28), ASTC_4x4 (35).
const BLOCKS = new Set([28, 35])

// Godot 4.7.2 Image::Format tables (VRAM bytes counted at 4 B for RGB8, matching GPU drivers).
export const PIXEL_FORMATS = {
  0: { name: 'L8', bpp: 1 },
  1: { name: 'LA8', bpp: 2 },
  2: { name: 'R8', bpp: 1 },
  3: { name: 'RG8', bpp: 2 },
  4: { name: 'RGB8', bpp: 4, packedBpp: 3 },
  5: { name: 'RGBA8', bpp: 4 },
  6: { name: 'RGBA4444', bpp: 2 },
  7: { name: 'RGB565', bpp: 2 },
  8: { name: 'RF', bpp: 4 },
  9: { name: 'RGF', bpp: 8 },
  10: { name: 'RGBF', bpp: 12 },
  11: { name: 'RGBAF', bpp: 16 },
  12: { name: 'RH', bpp: 2 },
  13: { name: 'RGH', bpp: 4 },
  14: { name: 'RGBH', bpp: 6 },
  15: { name: 'RGBAH', bpp: 8 },
  16: { name: 'RGBE9995', bpp: 4 },
  39: { name: 'R16', bpp: 2 },
  40: { name: 'RG16', bpp: 4 },
  41: { name: 'RGB16', bpp: 6 },
  42: { name: 'RGBA16', bpp: 8 },
  43: { name: 'R16I', bpp: 2 },
  44: { name: 'RG16I', bpp: 4 },
  45: { name: 'RGB16I', bpp: 6 },
  46: { name: 'RGBA16I', bpp: 8 },
}
export const BLOCK_FORMATS = {
  17: { name: 'DXT1', bw: 4, bh: 4, bytes: 8, family: 's3tc' },
  18: { name: 'DXT3', bw: 4, bh: 4, bytes: 16, family: 's3tc' },
  19: { name: 'DXT5', bw: 4, bh: 4, bytes: 16, family: 's3tc' },
  20: { name: 'RGTC_R', bw: 4, bh: 4, bytes: 8, family: 'rgtc' },
  21: { name: 'RGTC_RG', bw: 4, bh: 4, bytes: 16, family: 'rgtc' },
  22: { name: 'BPTC_RGBA', bw: 4, bh: 4, bytes: 16, family: 'bptc' },
  23: { name: 'BPTC_RGBF', bw: 4, bh: 4, bytes: 16, family: 'bptc' },
  24: { name: 'BPTC_RGBFU', bw: 4, bh: 4, bytes: 16, family: 'bptc' },
  25: { name: 'ETC', bw: 4, bh: 4, bytes: 8, family: 'etc2' },
  26: { name: 'ETC2_R11', bw: 4, bh: 4, bytes: 8, family: 'etc2' },
  27: { name: 'ETC2_R11S', bw: 4, bh: 4, bytes: 8, family: 'etc2' },
  28: { name: 'ETC2_RG11', bw: 4, bh: 4, bytes: 16, family: 'etc2' },
  29: { name: 'ETC2_RG11S', bw: 4, bh: 4, bytes: 16, family: 'etc2' },
  30: { name: 'ETC2_RGB8', bw: 4, bh: 4, bytes: 8, family: 'etc2' },
  31: { name: 'ETC2_RGBA8', bw: 4, bh: 4, bytes: 16, family: 'etc2' },
  32: { name: 'ETC2_RGB8A1', bw: 4, bh: 4, bytes: 8, family: 'etc2' },
  33: { name: 'ETC2_RA_AS_RG', bw: 4, bh: 4, bytes: 16, family: 'etc2' },
  34: { name: 'DXT5_RA_AS_RG', bw: 4, bh: 4, bytes: 16, family: 's3tc' },
  35: { name: 'ASTC_4x4', bw: 4, bh: 4, bytes: 16, family: 'astc' },
  36: { name: 'ASTC_4x4_HDR', bw: 4, bh: 4, bytes: 16, family: 'astc' },
  37: { name: 'ASTC_8x8', bw: 8, bh: 8, bytes: 16, family: 'astc' },
  // Godot 4.7.2 Image::get_format_pixel_rshift applies the 8x8 shift only to LDR.
  38: { name: 'ASTC_8x8_HDR', bw: 8, bh: 8, bytes: 16, storedBytes: 64, family: 'astc' },
}

export const DEFAULT_CAP = { defaultCap: 512, largeAt: 4096, largeCap: 1024, rules: [] }

function compileRules(rules = []) {
  return rules.map((r) => ({
    match: r.match instanceof RegExp ? r.match : new RegExp(r.match),
    cap: r.cap,
  }))
}

// Maximum pixel side length allowed for a texture, driven by game-supplied rules.
// `config` may be `{ defaultCap, largeAt, largeCap, rules: [{ match, cap }] }` or a function `(name, longest) => cap`.
export function cap(name, longest, config = DEFAULT_CAP) {
  if (typeof config === 'function') return config(name, longest)
  const opts = config && typeof config === 'object' ? config : DEFAULT_CAP
  if (opts.rules?.length) {
    const compiled = opts._compiled ?? (opts._compiled = compileRules(opts.rules))
    for (const rule of compiled) if (rule.match.test(name)) return rule.cap
  }
  const largeAt = opts.largeAt ?? DEFAULT_CAP.largeAt
  if (largeAt && longest >= largeAt) return opts.largeCap ?? DEFAULT_CAP.largeCap
  return opts.defaultCap ?? DEFAULT_CAP.defaultCap
}

export function levelBytes(formatId, w, h, stored = false) {
  const b = BLOCK_FORMATS[formatId]
  if (b) return Math.ceil(w / b.bw) * Math.ceil(h / b.bh) * (stored && b.storedBytes ? b.storedBytes : b.bytes)
  const p = PIXEL_FORMATS[formatId]
  if (p) return w * h * (stored && p.packedBpp ? p.packedBpp : p.bpp)
  return null
}

// One walk for in-memory and streamed files. Yield only the metadata ranges needed to
// locate each image. Never read payloads or decide whether to strip before validating all layers.
// Godot 4.7.2: ResourceImporterTexture::save_to_ctex_format, CompressedTexture2D::load_image_from_file.
function* scanTexture(size, headerOnly = false) {
  if (size < OWN + IMAGE) return null
  const own = yield [0, OWN]
  const magic = own.toString('latin1', 0, 4)
  if (magic !== 'GST2' && magic !== 'GSTL') return null
  const declared = magic === 'GSTL' ? own.readUInt32LE(8) : 1
  const images = []
  let info, at = OWN
  // Some exporters leave the array count zero. In that case walk to the exact end.
  while (at < size || images.length < declared) {
    const where = magic === 'GSTL' ? `GSTL layer ${images.length}` : magic
    if (declared && images.length === declared) throw new Error(`Trailing bytes in ${magic}`)
    if (at + IMAGE > size) throw new Error(`Truncated header in ${where}`)
    const head = yield [at, IMAGE]
    at += IMAGE
    const kind = head.readUInt32LE(0)
    const width = head.readUInt16LE(4), height = head.readUInt16LE(6)
    const mips = head.readUInt32LE(8) + 1
    const formatId = head.readUInt32LE(12)
    const format = BLOCK_FORMATS[formatId] ?? PIXEL_FORMATS[formatId]
    if (!format) throw new Error(`Unsupported texture format ${formatId} in ${where}`)
    if (kind > 3) throw new Error(`Unsupported texture kind ${kind} in ${where}`)
    if (!width || !height || mips > 1 + Math.floor(Math.log2(Math.max(width, height)))) {
      throw new Error(`Invalid dimensions or mip count in ${where}`)
    }
    if (info && (width !== info.width || height !== info.height || mips !== info.mips ||
        formatId !== info.formatId || kind !== info.kind)) {
      throw new Error(`Mismatched texture layout in ${where}`)
    }
    let stored = 0, vram = 0
    for (let i = 0, w = width, h = height; i < mips; i++, w = Math.max(1, w >> 1), h = Math.max(1, h >> 1)) {
      stored += levelBytes(formatId, w, h, true)
      vram += levelBytes(formatId, w, h)
    }
    info ??= {
      magic, kind, width, height, mips, formatId, format: format.name, family: format.family ?? null,
      lossless: kind === 1 || kind === 2, layers: 0, vram: 0,
    }
    if (headerOnly) {
      info.layers = declared || 1
      info.vram = vram * info.layers
      break
    }
    const start = at
    if (kind === 0) {
      at += stored
    } else {
      // PNG/WebP store one length per mip. Basis Universal stores one for the entire image.
      for (let i = 0; i < (kind === 3 ? 1 : mips); i++) {
        if (at + 4 > size) throw new Error(`Truncated payload length in ${where}`)
        const length = (yield [at, 4]).readUInt32LE(0)
        if (!length) throw new Error(`Empty payload in ${where}`)
        at += 4 + length
      }
    }
    if (at > size) {
      if (magic === 'GST2') return null // The phone path leaves incomplete single images untouched.
      throw new Error(`Truncated payload in ${where}`)
    }
    images.push({ head, start, size: at - start })
    info.layers++
    info.vram += vram
  }
  return { own, info, images }
}

function readTexture(buf, headerOnly = false) {
  if (!buf) return null
  const scan = scanTexture(buf.length, headerOnly)
  let next = scan.next()
  while (!next.done) {
    const [at, n] = next.value
    next = scan.next(buf.subarray(at, at + n))
  }
  return next.value
}

// A 52-byte metadata slice may estimate layers from the GSTL count. PCK entries always
// require complete payloads, even if the entry happens to be exactly 52 bytes long.
export function textureInfo(buf) {
  return readTexture(buf, buf?.length === OWN + IMAGE)?.info ?? null
}

function packTexture(item) {
  try {
    const texture = readTexture(item.data)
    if (!texture) throw new Error('Unreadable or unsupported texture header')
    return texture
  } catch (err) {
    throw new Error(`${err.message} (${item.name})`)
  }
}

// Each cut describes a prefix of each raw layer to discard, without copying any mip data.
function mipCut(info, limit, drops) {
  if (info.kind !== 0) return null
  const block = BLOCK_FORMATS[info.formatId]
  const alignW = (block?.bw ?? 1) * 2, alignH = (block?.bh ?? 1) * 2
  let { width, height, mips } = info
  let offset = 0, vram = 0, count = 0
  while (count < drops && mips > 1 && Math.max(width, height) > limit && width % alignW === 0 && height % alignH === 0) {
    offset += levelBytes(info.formatId, width, height, true)
    vram += levelBytes(info.formatId, width, height)
    width >>= 1; height >>= 1; mips--; count++
  }
  if (!count || (drops !== Infinity && count !== drops)) return null
  return { width, height, mips, offset, vram }
}

function cutParts(texture, cut) {
  const parts = [{ bytes: texture.own }]
  for (const image of texture.images) {
    const head = Buffer.from(image.head)
    head.writeUInt16LE(cut.width, 4)
    head.writeUInt16LE(cut.height, 6)
    head.writeUInt32LE(cut.mips - 1, 8)
    parts.push({ bytes: head }, { start: image.start + cut.offset, size: image.size - cut.offset })
  }
  return parts
}

function cutBuffer(buf, texture, cut) {
  return Buffer.concat(cutParts(texture, cut).map(p => p.bytes ?? buf.subarray(p.start, p.start + p.size)))
}

// Return the parts of the texture file to keep, or null to leave unchanged.
export async function lighten(name, size, read, config = DEFAULT_CAP, matchName = name) {
  if (!/\.(?:ctex|ctexarray)$/.test(name)) return null
  const scan = scanTexture(size)
  let next = scan.next()
  try {
    while (!next.done) {
      const [at, n] = next.value
      const bytes = await read(at, n)
      if (bytes.length !== n) throw new Error('Truncated texture read')
      next = scan.next(bytes)
    }
  } catch (err) {
    throw new Error(`${err.message} (${name})`)
  }
  const texture = next.value
  if (!texture || texture.info.kind !== 0 || !BLOCKS.has(texture.info.formatId)) return null
  const { width, height, layers } = texture.info
  const longest = Math.max(width, height)
  const limit = matchName !== name ? Math.max(cap(name, longest, config), cap(matchName, longest, config)) : cap(name, longest, config)
  const cut = mipCut(texture.info, limit, Infinity)
  return cut ? { parts: cutParts(texture, cut), size: size - cut.offset * layers } : null
}

// Strip exactly dropLevels from every raw layer or leave the texture unchanged.
export function stripTopMips(buf, dropLevels = 1, { minSize = 64 } = {}) {
  const texture = readTexture(buf)
  if (!texture) return null
  const { info } = texture
  const cut = mipCut(info, minSize, dropLevels)
  if (!cut) return null
  return {
    buffer: cutBuffer(buf, texture, cut), from: [info.width, info.height],
    to: [cut.width, cut.height], format: info.format,
  }
}

// Parse an unencrypted Godot 4.7.2 PCK v4 buffer and verify entry MD5 digests.
export function parsePck(buf) {
  if (!buf || buf.length < 112 || buf.toString('ascii', 0, 4) !== 'GDPC') {
    throw new Error('Unexpected Godot PCK header')
  }
  const version = buf.readUInt32LE(4)
  if (version !== 4) throw new Error(`Unsupported PCK version ${version} (expected 4)`)
  const flags = buf.readUInt32LE(20)
  const base = Number(buf.readBigUInt64LE(24))
  const dirOffset = Number(buf.readBigUInt64LE(32))
  if (dirOffset < 112 || dirOffset > buf.length - 4) throw new Error('Invalid PCK directory offset')
  const count = buf.readUInt32LE(dirOffset)
  let at = dirOffset + 4
  const items = []
  const impMap = new Map()
  for (let i = 0; i < count; i++) {
    const nameSize = buf.readUInt32LE(at)
    const field = at + 4 + nameSize
    const rawName = buf.toString('utf8', at + 4, field).replace(/\0+$/, '')
    const name = rawName.replace(/^res:\/\//, '')
    const relOff = Number(buf.readBigUInt64LE(field))
    const length = Number(buf.readBigUInt64LE(field + 8))
    const digest = buf.subarray(field + 16, field + 32)
    const entryFlags = buf.readUInt32LE(field + 32)
    const start = ((flags & 2) ? base : 0) + relOff
    if (start < 112 || start + length > dirOffset) throw new Error(`Unexpected PCK entry bounds: ${name}`)
    const data = buf.subarray(start, start + length)
    if (!createHash('md5').update(data).digest().equals(digest)) {
      throw new Error(`Damaged file in PCK: ${name}`)
    }
    items.push({ rawName, name, data, flags: entryFlags })
    at = field + 36
  }
  for (const item of items) {
    if (!item.name.endsWith('.import') || item.data.length === 0 || item.data.length > 65536) continue
    const src = item.name.slice(0, -7)
    for (const m of item.data.toString('utf8').matchAll(/"res:\/\/(\.godot\/imported\/[^"]+)"/g)) {
      impMap.set(m[1], src)
    }
  }
  return { header: Buffer.from(buf.subarray(0, 112)), items, impMap }
}

// Serialize parsed PCK items back into a valid Godot 4.7.2 PCK v4 buffer with updated MD5s.
export function writePck(header, items) {
  const h = Buffer.from(header)
  const flags = h.readUInt32LE(20)
  const base = Number(h.readBigUInt64LE(24))
  const dataChunks = []
  const dirEntries = []
  let pos = 0
  for (const item of items) {
    const payload = item.data
    const padded = Math.ceil(payload.length / 16) * 16
    dataChunks.push(payload)
    if (padded > payload.length) dataChunks.push(Buffer.alloc(padded - payload.length))
    const nameBytes = Buffer.from(item.rawName ?? item.name, 'utf8')
    const namePad = Math.ceil(nameBytes.length / 4) * 4
    const entry = Buffer.alloc(4 + namePad + 36)
    entry.writeUInt32LE(namePad, 0)
    nameBytes.copy(entry, 4)
    const storedOff = (flags & 2) ? pos : base + pos
    entry.writeBigUInt64LE(BigInt(storedOff), 4 + namePad)
    entry.writeBigUInt64LE(BigInt(payload.length), 4 + namePad + 8)
    createHash('md5').update(payload).digest().copy(entry, 4 + namePad + 16)
    entry.writeUInt32LE(item.flags ?? 0, 4 + namePad + 32)
    dirEntries.push(entry)
    pos += padded
  }
  h.writeBigUInt64LE(BigInt(base + pos), 32)
  const count = Buffer.alloc(4)
  count.writeUInt32LE(items.length)
  return Buffer.concat([h, ...dataChunks, count, ...dirEntries])
}

// Inspect every texture in a PCK and return their formats, mip counts and GPU VRAM bytes.
export function inspectPack(buf) {
  const { items, impMap } = parsePck(buf)
  const textures = {}
  let totalVram = 0
  for (const item of items) {
    if (!/\.(?:ctex|ctexarray)$/.test(item.name)) continue
    const { info } = packTexture(item)
    const source = impMap.get(item.name) || item.name
    textures[item.name] = { ...info, source, bytes: item.data.length }
    totalVram += info.vram
  }
  return { entries: items.length, textures, totalVram }
}

// Unpack Zstd-compressed GDScript binary token files (.gdc, script_export_mode=2) into plain
// uncompressed binary tokens (script_export_mode=1) so outer Brotli can compress across scripts.
export function plainScripts(pckBuf) {
  const { header, items } = parsePck(pckBuf)
  let count = 0, rawDelta = 0
  const next = items.map((item) => {
    if (!item.name.endsWith('.gdc') || item.data.length < 16) return item
    if (item.data.toString('ascii', 0, 4) !== 'GDSC') return item
    const decompressedSize = item.data.readUInt32LE(8)
    if (decompressedSize === 0) return item
    const rawTokens = zstdDecompressSync(item.data.subarray(12))
    if (rawTokens.length !== decompressedSize) {
      throw new Error(`Unexpected .gdc token size for ${item.name}: got ${rawTokens.length}, expected ${decompressedSize}`)
    }
    const out = Buffer.allocUnsafe(12 + rawTokens.length)
    item.data.copy(out, 0, 0, 8)
    out.writeUInt32LE(0, 8)
    rawTokens.copy(out, 12)
    count++
    rawDelta += out.length - item.data.length
    return { ...item, data: out }
  })
  if (!count) return { buffer: pckBuf, count: 0, rawDelta: 0 }
  return { buffer: writePck(header, next), count, rawDelta }
}

function lookupCoverage(name, source, coverage) {
  if (!coverage || typeof coverage !== 'object') return null
  const table = coverage.maps && typeof coverage.maps === 'object' ? coverage.maps : coverage
  const stripCtex = (p) => p.replace(/^.*\//, '').replace(/-[0-9a-f]{32}(?:\.[^.]+)?\.ctex(?:array)?$/, '').replace(/\.[^.]+$/, '')
  const candidates = [
    source,
    name,
    source.replace(/^.*\//, ''),
    source.replace(/^.*\//, '').replace(/\.[^.]+$/, ''),
    stripCtex(name),
    stripCtex(name).replace(/(?:N|ORM)$/, ''),
  ]
  for (const key of candidates) {
    if (key in table) {
      const val = table[key]
      if (typeof val === 'number') return val
      if (val && typeof val === 'object' && typeof val.area === 'number') return val.area
    }
  }
  return null
}

// Shrink textures inside `pckBuf`, lowest-coverage first, until the pack fits `transferBudget`
// (Brotli bytes) and/or `vramBudget` (GPU bytes). Throws a plain Error when it cannot fit.
export async function fitPackBudget(pckBuf, options = {}) {
  const {
    transferBudget = 0,
    vramBudget = 0,
    coverage = null,
    minSize = 64,
    keep = [],
    compress,
    label = 'index.pck',
  } = options
  if (transferBudget <= 0 && vramBudget <= 0) {
    return { buffer: pckBuf, brBuffer: null, brSize: 0, vram: inspectPack(pckBuf).totalVram, shrunk: [] }
  }
  if (transferBudget > 0 && typeof compress !== 'function') {
    throw new Error('fitPackBudget requires a compress(buf) function when transferBudget is set')
  }
  const keepRes = keep.map((r) => (r instanceof RegExp ? r : new RegExp(r)))
  const { header, items, impMap } = parsePck(pckBuf)
  const candidates = []
  let baseVram = 0
  for (const [index, item] of items.entries()) {
    if (!/\.(?:ctex|ctexarray)$/.test(item.name)) continue
    const texture = packTexture(item)
    const { info } = texture
    baseVram += info.vram
    if (info.kind !== 0 || info.mips <= 1) continue
    const source = impMap.get(item.name) || item.name
    if (keepRes.some((re) => re.test(source) || re.test(item.name))) continue
    const area = lookupCoverage(item.name, source, coverage)
    candidates.push({ index, source, coverage: area ?? Infinity, texture, previousRaw: 0, previousVram: 0 })
  }
  candidates.sort((a, b) => (a.coverage - b.coverage) || a.source.localeCompare(b.source))

  // Every prefix is the old fewest-drops-first loop in coverage order. Keep only cut
  // offsets here. A probe materializes just the last cut for each affected texture.
  const plan = []
  const cumRaw = [0], remainingVram = [baseVram]
  for (let round = 1; ; round++) {
    const before = plan.length
    for (const c of candidates) {
      const { info } = c.texture
      const cut = mipCut(info, minSize, round)
      if (!cut) continue
      cumRaw.push(cumRaw.at(-1) + (cut.offset - c.previousRaw) * info.layers)
      remainingVram.push(remainingVram.at(-1) - (cut.vram - c.previousVram) * info.layers)
      c.previousRaw = cut.offset
      c.previousVram = cut.vram
      plan.push({ candidate: c, cut })
    }
    if (before === plan.length) break
  }

  const buildAt = (k) => {
    if (!k) return pckBuf
    const latest = new Map()
    for (let i = 0; i < k; i++) latest.set(plan[i].candidate, plan[i].cut)
    const next = items.slice()
    for (const [{ index, texture }, cut] of latest) {
      const item = items[index]
      next[index] = { ...item, data: cutBuffer(item.data, texture, cut) }
    }
    return writePck(header, next)
  }
  const result = (k, state) => {
    const shrunk = plan.slice(0, k).map(({ candidate, cut }) => {
      const { index, source, coverage, texture: { info } } = candidate
      return {
        name: items[index].name, source, coverage: Number.isFinite(coverage) ? coverage : null,
        from: [info.width, info.height], to: [cut.width, cut.height], format: info.format,
      }
    })
    return { ...state, vram: remainingVram[k], shrunk }
  }
  const last = plan.length
  const failBudget = (reason) => {
    throw new Error(`Pack ${label} cannot fit its budget after shrinking ${last} texture step(s): ${reason}`)
  }
  let lo = 0
  if (vramBudget > 0) {
    lo = remainingVram.findIndex(bytes => bytes <= vramBudget)
    if (lo < 0) {
      failBudget(`uses ${remainingVram[last]} bytes VRAM (budget ${vramBudget} bytes)`)
    }
  }
  if (transferBudget <= 0) return result(lo, { buffer: buildAt(lo), brBuffer: null, brSize: 0 })

  const measure = async (k) => {
    const buffer = buildAt(k)
    const brBuffer = await compress(buffer)
    return { buffer, brBuffer, brSize: brBuffer.length }
  }
  const initial = await measure(lo)
  if (initial.brSize <= transferBudget) return result(lo, initial)

  // One ratio estimate, then bracket with the endpoint if needed. On flat or highly
  // compressible inputs repeated estimates could advance just one step per compression.
  const ratio = Math.max(0.35, Math.min(1, initial.brSize / initial.buffer.length))
  const target = cumRaw[lo] + (initial.brSize - transferBudget) * 1.05 / ratio
  let k = lo + 1
  while (k < last && cumRaw[k] < target) k++
  let loSize = initial.brSize, hi = last + 1, best = null
  let interpolate = true
  while (lo + 1 < hi) {
    let state = await measure(k)
    // Brotli can grow slightly after a cut. Before excluding a range, catch a fit
    // followed by a one-step rebound (including at the very last cut).
    if (state.brSize > transferBudget && k > lo + 1) {
      const prior = await measure(k - 1)
      if (prior.brSize <= transferBudget) {
        k--
        state = prior
      }
    }
    if (state.brSize <= transferBudget) {
      hi = k
      best = state
    } else {
      lo = k
      loSize = state.brSize
    }
    if (!best) {
      k = last
    } else if (interpolate && lo + 1 < hi) {
      // Interpolate once. Every remaining probe bisects, even on a poor prediction.
      interpolate = false
      const fraction = (loSize - transferBudget) / (loSize - best.brSize)
      const raw = cumRaw[lo] + fraction * (cumRaw[hi] - cumRaw[lo])
      k = lo + 1
      while (k < hi - 1 && cumRaw[k + 1] <= raw) k++
    } else {
      k = Math.floor((lo + hi) / 2)
    }
  }
  if (!best) failBudget(`transfers ${loSize} bytes (budget ${transferBudget} bytes, ${loSize - transferBudget} bytes over)`)
  return result(hi, best)
}

export async function md5(parts, read) {
  const sum = createHash('md5')
  for (const p of parts) sum.update(p.bytes ?? await read(p.start, p.size))
  return sum.digest()
}
