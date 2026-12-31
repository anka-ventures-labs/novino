"""The studio's own hair, bent once and for all.

The studio keeps hair as straight strips and bends them in a shader of a thousand lines, one of ten, anew in every frame. Here that very shader is compiled
as C++ and run a single time for each point: where every hair lies, which way it goes, how wide and of what colour it is. So nothing is measured or drawn
again by hand, and the game needs none of it. The language of the engine is close enough to C++ with the vectors of clang that a few replacements do."""
import ctypes
import gzip
import hashlib
import json
import re
import struct
import subprocess
import tempfile
from pathlib import Path

import numpy as np

from dumped import unpacked

GLSL = r"""
#include <math.h>
#include <string.h>
namespace g {
typedef float vec2 __attribute__((ext_vector_type(2)));
typedef float vec3 __attribute__((ext_vector_type(3)));
typedef float vec4 __attribute__((ext_vector_type(4)));
typedef int ivec2 __attribute__((ext_vector_type(2)));
typedef const vec2& c2; typedef const vec3& c3; typedef const vec4& c4;
inline vec2 mk2(float a) { return (vec2){a, a}; }
inline vec2 mk2(float a, float b) { return (vec2){a, b}; }
inline vec3 mk3(float a) { return (vec3){a, a, a}; }
inline vec3 mk3(float a, float b, float c) { return (vec3){a, b, c}; }
inline vec3 mk3(vec2 a, float c) { return (vec3){a.x, a.y, c}; }
inline vec3 mk3(float c, vec2 a) { return (vec3){c, a.x, a.y}; }
inline vec3 mk3(vec4 a) { return a.xyz; }
inline vec4 mk4(float a) { return (vec4){a, a, a, a}; }
inline vec4 mk4(float a, float b, float c, float d) { return (vec4){a, b, c, d}; }
inline vec4 mk4(vec3 a, float d) { return (vec4){a.x, a.y, a.z, d}; }
inline vec4 mk4(vec2 a, vec2 b) { return (vec4){a.x, a.y, b.x, b.y}; }
inline ivec2 mki2(int a, int b) { return (ivec2){a, b}; }
#define EACH(WHAT) \
	inline float WHAT(float a) { return ::WHAT##f(a); } \
	inline vec2 WHAT(vec2 a) { return mk2(WHAT(a.x), WHAT(a.y)); } \
	inline vec3 WHAT(vec3 a) { return mk3(WHAT(a.x), WHAT(a.y), WHAT(a.z)); } \
	inline vec4 WHAT(vec4 a) { return mk4(WHAT(a.x), WHAT(a.y), WHAT(a.z), WHAT(a.w)); }
EACH(sin) EACH(cos) EACH(floor) EACH(sqrt) EACH(exp) EACH(exp2) EACH(log2) EACH(tanh) EACH(fabs) EACH(atan) EACH(acos) EACH(tan) EACH(ceil)
#define abs(a) fabs(a)
inline float inversesqrt(float a) { return 1.f / ::sqrtf(a); }
inline float atan(float a, float b) { return ::atan2f(a, b); }
template <class T> inline T fract(T a) { return a - floor(a); }
inline float sign(float a) { return a > 0 ? 1.f : a < 0 ? -1.f : 0.f; }
inline vec2 sign(vec2 a) { return mk2(sign(a.x), sign(a.y)); }
inline vec3 sign(vec3 a) { return mk3(sign(a.x), sign(a.y), sign(a.z)); }
#define PAIR(f, how) \
	inline float f(float a, float b) { return how; } \
	inline vec2 f(vec2 a, vec2 b) { return mk2(f(a.x, b.x), f(a.y, b.y)); } \
	inline vec3 f(vec3 a, vec3 b) { return mk3(f(a.x, b.x), f(a.y, b.y), f(a.z, b.z)); } \
	inline vec4 f(vec4 a, vec4 b) { return mk4(f(a.x, b.x), f(a.y, b.y), f(a.z, b.z), f(a.w, b.w)); } \
	inline vec2 f(vec2 a, float b) { return f(a, mk2(b)); } \
	inline vec3 f(vec3 a, float b) { return f(a, mk3(b)); } \
	inline vec4 f(vec4 a, float b) { return f(a, mk4(b)); }
PAIR(min, a < b ? a : b) PAIR(max, a > b ? a : b) PAIR(pow, ::powf(a, b)) PAIR(mod, a - b * ::floorf(a / b))
inline int min(int a, int b) { return a < b ? a : b; }
inline int max(int a, int b) { return a > b ? a : b; }
template <class T, class A> inline T clamp(T x, A a, A b) { return min(max(x, a), b); }
inline float mix(float a, float b, float t) { return a * (1 - t) + b * t; }
template <class T> inline T mix(T a, T b, float t) { return a * (1 - t) + b * t; }
template <class T> inline T mix(T a, T b, T t) { return a * (1 - t) + b * t; }
inline float step(float e, float x) { return x < e ? 0.f : 1.f; }
inline vec3 step(float e, vec3 x) { return mk3(step(e, x.x), step(e, x.y), step(e, x.z)); }
inline float smoothstep(float a, float b, float x) { x = clamp((x - a) / (b - a), 0.f, 1.f); return x * x * (3 - 2 * x); }
inline vec2 smoothstep(float a, float b, vec2 x) { return mk2(smoothstep(a, b, x.x), smoothstep(a, b, x.y)); }
inline vec3 smoothstep(float a, float b, vec3 x) { return mk3(smoothstep(a, b, x.x), smoothstep(a, b, x.y), smoothstep(a, b, x.z)); }
inline float dot(vec2 a, vec2 b) { return a.x * b.x + a.y * b.y; }
inline float dot(vec3 a, vec3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
inline float dot(vec4 a, vec4 b) { return a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w; }
template <class T> inline float length(T a) { return ::sqrtf(dot(a, a)); }
template <class T> inline float distance(T a, T b) { return length(a - b); }
template <class T> inline T normalize(T a) { return a / length(a); }
inline vec3 cross(vec3 a, vec3 b) { return mk3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x); }
struct mat3 { vec3 c[3]; vec3& operator[](int i) { return c[i]; } };
struct mat4 { vec4 c[4]; vec4& operator[](int i) { return c[i]; } };
inline mat3 mkm3(const mat4& m) { return {{m.c[0].xyz, m.c[1].xyz, m.c[2].xyz}}; }
inline mat3 mkm3(vec3 a, vec3 b, vec3 c) { return {{a, b, c}}; }
inline mat3 transpose(const mat3& m) { return {{mk3(m.c[0].x, m.c[1].x, m.c[2].x), mk3(m.c[0].y, m.c[1].y, m.c[2].y), mk3(m.c[0].z, m.c[1].z, m.c[2].z)}}; }
inline vec3 operator*(const mat3& m, vec3 v) { return m.c[0] * v.x + m.c[1] * v.y + m.c[2] * v.z; }
inline vec4 operator*(const mat4& m, vec4 v) { return m.c[0] * v.x + m.c[1] * v.y + m.c[2] * v.z + m.c[3] * v.w; }
struct sampler2D { const float* at; int w, h, d; };
typedef sampler2D sampler3D;
inline vec4 cell(const sampler2D& s, int x, int y, int z = 0) {
	if (!s.at) return mk4(0.f);
	x = clamp(x, 0, s.w - 1); y = clamp(y, 0, s.h - 1); z = clamp(z, 0, s.d - 1);
	const float* p = s.at + 4 * (x + s.w * (y + (long)s.h * z));
	return mk4(p[0], p[1], p[2], p[3]);
}
inline vec4 flat(const sampler2D& s, float x, float y, int z) {
	int i = ::floorf(x), j = ::floorf(y);
	return mix(mix(cell(s, i, j, z), cell(s, i + 1, j, z), x - i), mix(cell(s, i, j + 1, z), cell(s, i + 1, j + 1, z), x - i), y - j);
}
inline vec4 textureLod(const sampler2D& s, vec2 uv, float) { return flat(s, uv.x * s.w - .5f, uv.y * s.h - .5f, 0); }
inline vec4 textureLod(const sampler2D& s, vec3 p, float) { float z = p.z * s.d - .5f; int k = ::floorf(z); return mix(flat(s, p.x * s.w - .5f, p.y * s.h - .5f, k), flat(s, p.x * s.w - .5f, p.y * s.h - .5f, k + 1), z - k); }
inline vec4 texelFetch(const sampler2D& s, ivec2 p, int) { return cell(s, p.x, p.y); }
inline ivec2 textureSize(const sampler2D& s, int) { return mki2(s.w, s.h); }
template <class T> inline T fwidth(T a) { return a * 0.f + 1.f; }	// every hair as wide as a pixel, so that nothing finer is painted on it
static vec3 VERTEX, NORMAL; static vec2 UV, UV2; static vec4 COLOR; static int VERTEX_ID; static float TIME;
static const mat4 ONE = {{{1, 0, 0, 0}, {0, 1, 0, 0}, {0, 0, 1, 0}, {0, 0, 0, 1}}};
static mat4 MODEL_MATRIX = ONE, MODELVIEW_MATRIX = ONE, VIEW_MATRIX = ONE, INV_VIEW_MATRIX = {{{1, 0, 0, 0}, {0, 1, 0, 0}, {0, 0, 1, 0}, {0, 1.6, 1000, 1}}};
static mat4 PROJECTION_MATRIX = {{{1e9, 0, 0, 0}, {0, 1e9, 0, 0}, {0, 0, 1, 0}, {0, 0, 0, 1}}};	// a pixel is next to nothing, so a hair has its own width
static vec2 VIEWPORT_SIZE = {1000, 1000}; static vec3 VIEW = {0, 0, 1};
static vec3 colour;
"""
TAIL = r"""
}
extern "C" int told(const char* name, const float* v, int n) { using namespace g; %s return 0; }
extern "C" int drawn(const char* name, const float* v, int w, int h, int d) { using namespace g; %s return 0; }
extern "C" void run(int n, const float* at, const float* way, const float* uv, const float* uv2, const float* color, float* out) {
	using namespace g;
	for (int i = 0; i < n; i++, out += 19) {
		VERTEX = mk3(at[3 * i], at[3 * i + 1], at[3 * i + 2]); NORMAL = mk3(way[3 * i], way[3 * i + 1], way[3 * i + 2]);
		UV = mk2(uv[2 * i], uv[2 * i + 1]); UV2 = mk2(uv2[2 * i], uv2[2 * i + 1]); COLOR = mk4(color[4 * i], color[4 * i + 1], color[4 * i + 2], color[4 * i + 3]); VERTEX_ID = i;
		clipped25 = 0;
		vertex();
		edge = 0;
		pigmented();
		float row[19] = {VERTEX.x, VERTEX.y, VERTEX.z, shaft.x, shaft.y, shaft.z, head_normal.x, head_normal.y, head_normal.z, arc, occlusion, seed, hairline20, clipped25, colour.x, colour.y, colour.z, 0, 0};
		memcpy(out, row, sizeof row);
	}
}
"""
BUILT = {}


def translated(app, path):
    text = (app / path.removeprefix("res://")).read_text()
    while "#include" in text: text = re.sub(r'#include "res://([^"]+)"', lambda m: (app / m[1]).read_text(), text)
    text = re.sub(r"/\*.*?\*/|//[^\n]*", "", text, flags=re.S)
    text = re.sub(r"shader_type[^;]*;|render_mode[^;]*;", "", text)
    head, rest = text.split("void fragment()", 1)
    # Of the paint only what the hair is made of, not the lamps of the studio.
    paint = rest.split("vec3 beta=", 1)
    paint = "void pigmented()" + paint[0] + "vec3 beta=" + paint[1].split(";", 1)[0] + ";\n"
    if "clip25" in head:
        paint += "vec3 root_=mix(absorb,fiber_return,.287); vec3 short_=pow(max(mix(root_,clip25.rgb,.17+.197*clipped25),vec3(0.)),vec3(2.2))*.8; beta=mix(beta,short_,.793*clipped25);\n"
    if "modulate27(vec3 rgb,vec3 p" in head: paint += "if(parting27>0)beta=modulate27(beta,point,arc,seed,occlusion);\n"
    text = head + paint + "colour=beta;}\n"
    if "clipped25" not in head: text = "float clipped25;\n" + text
    uniforms = re.findall(r"uniform\s+(\w+)\s+(\w+)\s*(?:\[(\d+)\])?", text)
    text = re.sub(r"(uniform\s+\w+\s+\w+\s*(?:\[\d+\])?)\s*:[^;=]*(=[^;]*)?;", r"\1\2;", text)
    text = re.sub(r"\b(uniform|varying)\s+(flat\s+)?", "static ", text)
    text = re.sub(r"(?<![\w.])(\d+\.\d*|\.\d+|\d+(?=e-?\d))(e-?\d+)?(?![\w.])", lambda m: m[0] + "f", text)
    text = re.sub(r"\b(inout|out)\s+(\w+)\s+(\w+)", r"\2& \3", text)
    text = re.sub(r"\bin\s+(?=(float|vec|int))", "", text)
    text = re.sub(r"\bdiscard\s*;", ";", text)
    for kind, make in (("ivec2", "mki2"), ("vec2", "mk2"), ("vec3", "mk3"), ("vec4", "mk4"), ("mat3", "mkm3")): text = re.sub(rf"\b{kind}\s*\(", make + "(", text)
    size = {"float": 1, "vec2": 2, "vec3": 3, "vec4": 4}
    told, drawn = [], []
    for kind, name, many in dict.fromkeys(uniforms):
        if "sampler" in kind: drawn.append(f'if (!strcmp(name, "{name}")) {{ {name} = {{v, w, h, d}}; return 1; }}')
        elif kind in ("bool", "int"): told.append(f'if (!strcmp(name, "{name}")) {{ {name} = v[0]; return 1; }}')
        elif kind in size and many: told.append(f'if (!strcmp(name, "{name}")) {{ for (int i = 0; i < n / {size[kind]} && i < {many}; i++) for (int k = 0; k < {size[kind]}; k++) ((float*)&{name}[i])[k] = v[i * {size[kind]} + k]; return 1; }}')
        elif kind in size: told.append(f'if (!strcmp(name, "{name}")) {{ memcpy(&{name}, v, {4 * size[kind]}); return 1; }}')
    return GLSL + text + TAIL % (" ".join(told), " ".join(drawn))


def built(app, path):
    """The shader as something that Python can call."""
    if path not in BUILT:
        source = translated(app, path)
        lib = Path(tempfile.gettempdir()) / f"novino-{hashlib.sha256(source.encode()).hexdigest()[:16]}.dylib"
        if not lib.exists():
            new = lib.with_suffix(f".{hash(lib) & 0xffff}.{id(source)}")
            cpp = lib.with_suffix(".cpp")
            cpp.write_text(source)
            subprocess.run(["clang++", "-std=c++17", "-O2", "-ffast-math", "-w", "-dynamiclib", "-o", str(new), str(cpp)], check=True)
            new.replace(lib)
        BUILT[path] = ctypes.CDLL(str(lib))
    return BUILT[path]


floats = lambda a: np.ascontiguousarray(a, np.float32).ctypes.data_as(ctypes.POINTER(ctypes.c_float))


def opened(path):
    """What dump.gd.in wrote down about the hair of one performer, and the numbers behind it."""
    raw = Path(path).read_bytes()
    assert raw[:4] == b"NVS1", path
    n = struct.unpack_from("<I", raw, 4)[0]
    return json.loads(raw[8:8 + n]), raw[8 + n:]


class Strands:
    """The hair of one performer at one level, as a list of hairs. All by hair and by step along it; shorter ones repeat their last step.
    at, way, normal, colour (linear), wide (metres), arc (root 0, tip 1), open (how much sky), seed, hairline, clipped; many: how many steps each has."""

    def __init__(self, app, path, level):
        facts, blob = opened(path)
        blob = unpacked(blob, facts["size"])
        get = lambda s, wide, kind="<f4": np.frombuffer(blob, kind, s[1] // 4, s[0]).reshape(-1, wide)
        self.facts, self.id, self.style = facts, facts["id"], facts["style"]
        lib = built(app, facts["shader"])
        kept = []
        for name, v in facts["told"].items():
            if v is None: continue
            if isinstance(v, dict):
                # The cage of a performer: halves of floats, a fourth of which is no colour.
                assert v["format"] == 15, (name, v["format"])
                a = np.frombuffer(blob, "<f2", v["data"][1] // 2, v["data"][0]).astype(np.float32)
                kept.append(a)
                lib.drawn(name.encode(), floats(a), v["size"][0], v["size"][1], 1)
            else:
                a = np.array(v, np.float32).ravel()
                lib.told(name.encode(), floats(a), len(a))
        lib.told(b"quality", floats([level]), 1)
        self.locks(app, lib, kept)
        rows = []
        for part in facts["levels"][level]:
            at, way, uv, uv2, color, index = get(part["at"], 3), get(part["way"], 3), get(part["uv"], 2), get(part["uv2"], 2), get(part["color"], 4), get(part["index"], 3, "<i4")
            out = np.zeros((len(at), 19), np.float32)
            if "Individual" not in part["name"]: lib.told(b"bounded27", floats([0.0]), 1)      # numbers of points are those of the main strips
            lib.run(len(at), *(floats(a) for a in (at, way, uv, uv2, color)), out.ctypes.data_as(ctypes.POINTER(ctypes.c_float)))
            # Two points across, and the next two along: a hair goes on wherever a face joins them.
            a, b = out[0::2], out[1::2]
            goes = np.zeros(len(a), bool)
            low, high = index.min(1) // 2, index.max(1) // 2
            goes[low[high == low + 1]] = True
            assert (high <= low + 1).all()
            first = np.flatnonzero(~np.r_[False, goes[:-1]])
            many = np.diff(np.r_[first, len(a)])
            row = np.minimum(np.arange(many.max())[None], many[:, None] - 1) + first[:, None]
            mid = (a + b) / 2
            wide = np.linalg.norm(a[:, :3] - b[:, :3], axis=1)
            rows.append((mid[row], wide[row], many))
        steps = max(r[0].shape[1] for r in rows)
        pad = lambda v: np.concatenate([v, np.repeat(v[:, -1:], steps - v.shape[1], 1)], 1)
        o, self.wide, self.many = np.concatenate([pad(r[0]) for r in rows]).astype(float), np.concatenate([pad(r[1]) for r in rows]).astype(float), np.concatenate([r[2] for r in rows])
        unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
        self.at, self.way, self.normal, self.colour = o[..., :3], unit(o[..., 3:6]), unit(o[..., 6:9]), o[..., 14:17]
        self.arc, self.open, self.seed, self.hairline, self.clipped = (o[..., k] for k in (9, 10, 11, 12, 13))

    def locks(self, app, lib, kept):
        """hair25/locks27.gd: the field that parts the locks of the lead, which it only reads where there is a screen."""
        if self.id != "lead" or not lib.told(b"parting27", floats([1.0]), 1): return
        read = lambda name: np.frombuffer(gzip.decompress((app / f"hair25/lead-{name}27.dat").read_bytes()), np.uint8).astype(np.float32) / 255
        field, gain = read("locks"), np.repeat(read("flex")[:, None], 4, 1)
        kept += [field, gain]
        lib.drawn(b"ridges27", floats(field), 136, 208, 136)
        lib.drawn(b"limit27", floats(gain), 256, len(gain) // 256, 1)
        lib.told(b"bounded27", floats([1.0]), 1)
