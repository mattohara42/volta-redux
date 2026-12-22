## How firelight rolls out from a fire (Matt, 2026-12-22: "let's make lighting
## the braziers add light to the room. give us a fog-of-war kind of effect"):
## a cell at a time through open air, round corners and up shafts, and a few
## cells into the stone it washes over, but never out the other side of it.
class_name FireSpread


## Every cell the light reaches, nearest first, as (x, y, cells from the fire).
static func cells(rows: Array[String], from: Vector2i, reach: int, into_stone: int) -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	if rows.is_empty():
		return found
	var size := Vector2i(rows[0].length(), rows.size())
	if not Rect2i(Vector2i.ZERO, size).has_point(from) or TileShape.is_solid(rows, from.x, from.y):
		return found
	# How deep in stone each cell seen was reached: 0 is air, -1 not seen.
	var depth := PackedInt32Array()
	depth.resize(size.x * size.y)
	depth.fill(-1)
	depth[from.y * size.x + from.x] = 0
	found.append(Vector3i(from.x, from.y, 0))
	var next := 0
	while next < found.size():
		var at := found[next]
		next += 1
		if at.z >= reach:
			continue
		var deep := depth[at.y * size.x + at.x]
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var to := Vector2i(at.x, at.y) + step
			if to.x < 0 or to.y < 0 or to.x >= size.x or to.y >= size.y or depth[to.y * size.x + to.x] >= 0:
				continue
			var solid := TileShape.is_solid(rows, to.x, to.y)
			if deep > 0 and not solid or solid and deep >= into_stone:
				continue
			depth[to.y * size.x + to.x] = deep + 1 if solid else 0
			found.append(Vector3i(to.x, to.y, at.z + 1))
	return found


## How lit a cell is `away` cells from a fire that reaches `reach`: full, then
## fading over its last `fade` cells.
static func strength(away: int, reach: int, fade: float) -> float:
	return clampf(float(reach - away) / maxf(fade, 1.0), 0.0, 1.0)
