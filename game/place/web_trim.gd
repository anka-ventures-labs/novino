extends RefCounted
## Browser / Compatibility renderer helpers that feed Atum World's native budget knobs:
## - `WebGrove`: passes native `near`, `mid`, `shade`, `variants`, `far_shadows` and `min_shadow_height` into `Grove.open()`.
## - `hut_shadow_mesh()` / `lounger_shadow_mesh()`: low-poly shadow proxies passed directly to `Spread.lay(..., shadow_mesh, shadow_block)`.
## Forward+ desktop never instantiates `WebGrove` or requests these proxies.

const Shapes := preload("res://addons/anka_world/props/shapes.gd")
const Web := preload("res://web.gd")


class WebGrove extends "res://addons/anka_world/planting/grove.gd":
	func open(folder: String, more := {}) -> bool:
		var b := Web.outdoor_budget()
		if not b.is_empty():
			more = more.merged({
				"near": float(b.get("grove_near", more.get("near", 34.0))),
				"mid": float(b.get("grove_mid", more.get("mid", 115.0))),
				"shade": float(b.get("grove_shade", more.get("shade", 0.0))),
				"variants": int(b.get("grove_variants", 0)),
				"far_shadows": false,
				"min_shadow_height": float(b.get("grove_min_shadow_height", 0.0)),
			}, true)
		return super.open(folder, more)


## 14-sided solid cone + post matching data/furniture.json "hut" (radius 1.5, high 3.5, post 0.1). ~84 tris vs ~900+ for 4-tier thatch.
static func hut_shadow_mesh() -> ArrayMesh:
	var s := Shapes.new()
	s.turned(Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO), PackedVector2Array([
		Vector2(0.10, 0.0), Vector2(0.10, 2.0), Vector2(1.52, 2.0), Vector2(0.0, 3.5)
	]), 14, Color.WHITE)
	var mesh := ArrayMesh.new()
	s.add_to(mesh)
	return mesh


## 2-box solid proxy matching Kit.lounger() seat + angled backrest. 24 tris vs ~450+ for 22 slats.
static func lounger_shadow_mesh() -> ArrayMesh:
	var s := Shapes.new()
	s.bar(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.24, 0.15)), Vector3(0.65, 0.16, 1.85), Color.WHITE, 0.0)
	s.bar(Transform3D(Basis(Vector3.RIGHT, 0.65), Vector3(0.0, 0.53, -0.48)), Vector3(0.65, 0.10, 0.75), Color.WHITE, 0.0)
	var mesh := ArrayMesh.new()
	s.add_to(mesh)
	return mesh
