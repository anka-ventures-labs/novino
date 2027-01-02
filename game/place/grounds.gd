extends "res://addons/anka_world/roadside/grounds.gd"
## Atum World's schools and gates, whose boards say what data/novino/brands.json calls them (`grounds`, docs/PARODY_SIGNS.md). Walls, gates and places stay as they were dressed.


func open(folder: String) -> bool:
	if not super.open(folder): return false
	for one: Dictionary in preload("brands.gd").book().grounds:
		var found := false
		for row: Dictionary in book.gates + book.get("boards", []):
			if row.name == "" or Vector2(row.at[0], row.at[-1]).distance_to(Vector2(one.at[0], one.at[1])) > 1.0: continue
			row.name = one.name
			if one.has("lines"): row.own = row.get("own", {"on": "wall"}).merged({"lines": one.lines}, true)
			found = true
		if not found: push_warning("No board of a school stands at %s any more. See data/novino/brands.json." % [one.at])
	return true
