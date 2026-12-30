## The forest drawn as growing things rather than boxes (Matt, Dec 30: "nothing
## looks like it fits together. these don't look like branches or trees").
##
## Used where a tile set says `organic` (`ActTiles`), which is the forest's.
## Nothing here changes what is solid: every shape is drawn inside the cells
## the level already made solid, or hangs off them as decoration you cannot
## stand on, so a test of the level is a test of this too.
##
## - Ground: a cell with air beside it has a worn side, a few pixels eaten in
##   unevenly, with a root or a stone poking out now and then, and a top
##   corner rounded off. The bake is drawn on clear, so "eaten" means those
##   pixels are never drawn.
## - Wood you stand on grows: a run of wood is a limb, thick where it leaves
##   a trunk and thinning toward its tip, the walk on its top edge, twigs and
##   leaves past the tip. The trunk is the tree it crosses, the post under it
##   or the vine at its end; failing those, a trunk is drawn behind it,
##   standing on the ground below.
## - A post of wood is a young trunk, flared into roots where it meets the
##   ground. A block of wood three rows deep is a fallen log.
##
## Purely how it looks, so its numbers sit here (`Burst` says why).
class_name ForestArt
extends RefCounted

## How far a worn side is eaten in, px, at most.
const WEAR := 4
## The rounded top corner of exposed ground, px eaten per row from the top.
const CORNER: Array[int] = [9, 6, 4, 3, 2, 1, 1]
## A limb's thickness at its trunk and at its tip, as a fraction of its rows.
const LIMB_ROOT := 1.0
const LIMB_TIP := 0.5
## How far the twigs past a limb's tip reach, px.
const TWIG := 9.0
## Wear and roots read against the dark, so they are the set's own darks.
const ROOT := Color("3a2a2c")
const STONE := Color("4b4660")
const STONE_LIT := Color("6a6585")


# --- Ground ----------------------------------------------------------------

## Every face of ground in `level`, cell by cell, with its exposed sides worn
## and its exposed top corners rounded. Takes the place of `TileArt.
## draw_ground` for an organic set.
static func draw_ground(canvas: CanvasItem, level: LevelGrid.Level, tiles: ActTiles) -> void:
	var cell := int(level.cell)
	for rect in level.ground_faces:
		var x0 := int(rect.position.x) / cell
		var y0 := int(rect.position.y) / cell
		for cy in int(rect.size.y) / cell:
			for cx in int(rect.size.x) / cell:
				_draw_ground_cell(canvas, level, tiles, Vector2i(x0 + cx, y0 + cy))


static func _draw_ground_cell(canvas: CanvasItem, level: LevelGrid.Level, tiles: ActTiles, at: Vector2i) -> void:
	var cell := int(level.cell)
	var depth := 0
	while at.y - depth - 1 >= 0 and TileShape.is_solid(level.rows, at.x, at.y - depth - 1):
		depth += 1
	var texture: Texture2D
	var shade := Color.WHITE
	if depth == 0:
		texture = tiles.floor_tiles[TileVariety.pick(at, tiles.floor_tiles.size())]
	else:
		texture = tiles.wall_tiles[TileVariety.pick(at, tiles.wall_tiles.size())]
		shade = Palette.GROUND_SHADE[mini(depth - 1, Palette.GROUND_SHADE.size() - 1)]
	var sides := TileShape.open_sides(level.rows, at.x, at.y)
	var origin := Vector2(at * cell)
	for r in cell:
		var left := _eaten(at, r, sides, TileShape.LEFT, depth)
		var right := _eaten(at, r, sides, TileShape.RIGHT, depth)
		var width := cell - left - right
		if width <= 0:
			continue
		canvas.draw_texture_rect_region(
			texture, Rect2(origin + Vector2(left, r), Vector2(width, 1)),
			Rect2(Vector2(left, r), Vector2(width, 1)), shade
		)
		# Round it: the earth falls into shade toward a worn side.
		if depth > 0 or r >= 4:
			if sides & TileShape.LEFT:
				canvas.draw_rect(Rect2(origin + Vector2(left + 1, r), Vector2(3, 1)), Color(tiles.edge_dark, 0.45))
			if sides & TileShape.RIGHT:
				canvas.draw_rect(Rect2(origin + Vector2(cell - right - 4, r), Vector2(3, 1)), Color(tiles.edge_dark, 0.45))
		# The worn edge's own dark line, below the grass.
		if r >= 4 or depth > 0:
			if sides & TileShape.LEFT:
				canvas.draw_rect(Rect2(origin + Vector2(left, r), Vector2(1, 1)), tiles.edge_dark)
			if sides & TileShape.RIGHT:
				canvas.draw_rect(Rect2(origin + Vector2(cell - right - 1, r), Vector2(1, 1)), tiles.edge_dark)
	for side in [TileShape.LEFT, TileShape.RIGHT]:
		if sides & side and depth > 0:
			_poke_out(canvas, at, origin, cell, side)
		if sides & side and depth == 0:
			_droop(canvas, at, origin, cell, side, tiles)
	if depth > 0:
		_bury(canvas, at, origin, depth)


## Grass hanging over a top corner, so the lip curls over rather than stops.
static func _droop(canvas: CanvasItem, at: Vector2i, origin: Vector2, cell: int, side: int, tiles: ActTiles) -> void:
	var texture: Texture2D = tiles.floor_tiles[0]
	var image := texture.get_image()
	var grass := image.get_pixel(8, 1) if image != null else Palette.WOOD_FACE
	var corner := float(CORNER[0])
	var x := origin.x + corner - 2.0 if side == TileShape.LEFT else origin.x + float(cell) - corner + 1.0
	var out := -1.0 if side == TileShape.LEFT else 1.0
	for i in 3:
		var bx := x + out * float(i)
		var length := 2.0 + float((_hash(at.x + i, at.y) % 3))
		canvas.draw_rect(Rect2(bx, origin.y + 2.0 + float(i), 1, length), grass.darkened(0.25 * float(i)))


## A stone or a thread of root now and then in the earth itself, so a face of
## ground is ground and not a fill.
static func _bury(canvas: CanvasItem, at: Vector2i, origin: Vector2, depth: int) -> void:
	var h := _hash(at.x * 5 + 11, at.y * 3 + 7)
	var shade := clampf(1.0 - 0.12 * float(depth), 0.6, 1.0)
	match h % 7:
		0:
			var p := origin + Vector2(3 + h % 8, 4 + (h / 8) % 8)
			canvas.draw_rect(Rect2(p, Vector2(4, 3)), STONE.darkened(1.0 - shade))
			canvas.draw_rect(Rect2(p + Vector2(1, 0), Vector2(2, 1)), STONE_LIT.darkened(1.0 - shade))
		1:
			var p := origin + Vector2(2 + h % 10, 3 + (h / 10) % 9)
			for i in 5:
				canvas.draw_rect(Rect2(p + Vector2(i, (i * i) / 6), Vector2.ONE), ROOT)
		_:
			pass


## How many px of row `r` of cell `at` are eaten on `side`.
static func _eaten(at: Vector2i, r: int, sides: int, side: int, depth: int) -> int:
	if not (sides & side):
		return 0
	# Wear wanders: a slow wave plus a little noise, never the same twice.
	var phase := float(_hash(at.x * 7 + (1 if side == TileShape.LEFT else 3), at.y)) * 0.01
	var y := float(at.y * 16 + r)
	var wave := 0.5 + 0.5 * sin(y * 0.45 + phase)
	var bit := _hash(at.x * 31 + side, at.y * 17 + r) % 3 == 0
	var eaten := clampi(int(roundf(wave * float(WEAR - 1))) + (1 if bit else 0), 0, WEAR)
	if depth == 0 and (sides & TileShape.UP) and r < CORNER.size():
		eaten = maxi(eaten, CORNER[r])
	if depth == 0 and r < 3:
		# The grass lip holds together over the wear.
		eaten = mini(eaten, CORNER[r] if (sides & TileShape.UP) else 0)
	return eaten


## Now and then a root curls out of a worn side, or a stone sits in it.
static func _poke_out(canvas: CanvasItem, at: Vector2i, origin: Vector2, cell: int, side: int) -> void:
	var h := _hash(at.x * 13 + side, at.y * 29)
	var out := -1.0 if side == TileShape.LEFT else 1.0
	var edge := origin.x if side == TileShape.LEFT else origin.x + cell
	match h % 3:
		0:
			# A root: down and out, then hanging.
			var y := origin.y + 3.0 + float(h % 7)
			for i in 4:
				canvas.draw_rect(Rect2(edge + out * float(i) - (1.0 if out < 0.0 else 0.0), y + float(i / 2), 1, 1), ROOT)
			canvas.draw_rect(Rect2(edge + out * 4.0 - (1.0 if out < 0.0 else 0.0), y + 2.0, 1, 3), ROOT)
		1:
			# A stone set in the side, half out of it.
			var y := origin.y + 4.0 + float(h % 6)
			var x := edge - (3.0 if out < 0.0 else 1.0)
			canvas.draw_rect(Rect2(x, y, 4, 3), STONE)
			canvas.draw_rect(Rect2(x + 1, y, 2, 1), STONE_LIT)
		_:
			pass


# --- Wood ------------------------------------------------------------------

## Every run of wood in `level`: limbs, posts and logs. Takes the place of
## `TileArt.draw_wood` for an organic set.
static func draw_wood(canvas: CanvasItem, level: LevelGrid.Level, tiles: ActTiles) -> void:
	var trunks := _trunks(level)
	var posts: Array[Rect2] = []
	for rect in level.wood:
		if rect.size.y > rect.size.x:
			posts.append(rect)
	for rect in posts:
		_draw_post(canvas, level, tiles, rect)
	for rect in level.wood:
		if rect.size.y > rect.size.x:
			continue
		if rect.size.y >= level.cell * 3.0:
			_draw_log(canvas, tiles, rect)
			continue
		var anchor := _anchor(level, rect, trunks, posts)
		if anchor["behind"]:
			_draw_back_trunk(canvas, level, float(anchor["x"]), rect)
		var x: float = anchor["x"]
		if x > rect.position.x + 1.0:
			_draw_limb(canvas, tiles, rect, minf(x, rect.end.x), rect.position.x)
		if x < rect.end.x - 1.0:
			_draw_limb(canvas, tiles, rect, maxf(x, rect.position.x), rect.end.x)


## Where a run of wood grows from, as `{x, behind}`: a tree trunk crossing it
## or at its end, a post under it, a vine at its end; or, failing those, its
## middle, with `behind` true so a trunk is drawn there.
static func _anchor(level: LevelGrid.Level, rect: Rect2, trunks: Array[Dictionary], posts: Array[Rect2]) -> Dictionary:
	var cell := level.cell
	for post in posts:
		if post.position.y >= rect.end.y - 0.5 and post.position.y <= rect.end.y + 0.5 \
				and post.position.x >= rect.position.x - cell and post.end.x <= rect.end.x + cell:
			return {"x": post.get_center().x, "behind": false}
	for t in trunks:
		var tx: float = t["x"]
		# A run at the crown counts: the crown is where a tree's limbs are.
		if rect.position.y >= float(t["top"]) - cell * 3.0 and rect.end.y <= float(t["bottom"]) \
				and tx >= rect.position.x - cell * 2.0 and tx <= rect.end.x + cell * 2.0:
			return {"x": clampf(tx, rect.position.x, rect.end.x), "behind": false}
	for ladder in level.ladders:
		if ladder.position.y <= rect.position.y + 0.5 and ladder.end.y >= rect.end.y - 0.5:
			if absf(ladder.position.x - rect.end.x) <= cell * 1.5:
				return {"x": rect.end.x, "behind": true}
			if absf(ladder.end.x - rect.position.x) <= cell * 1.5:
				return {"x": rect.position.x, "behind": true}
	return {"x": snappedf(rect.get_center().x, 1.0), "behind": true}


## The level's decor trees, as their trunk's column: `{x, top, bottom}`.
static func _trunks(level: LevelGrid.Level) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var cell := level.cell
	for pair in [["tree", "crown"], ["pale_tree", "pale_crown"]]:
		var crowns := level.decor_cells(pair[1])
		for foot in level.decor_cells(pair[0]):
			var top := 0.0
			for c in crowns:
				if c.x == foot.x and c.y < foot.y:
					top = maxf(top, c.y * cell)
			found.append({"x": (foot.x + 0.5) * cell, "top": top, "bottom": (foot.y + 1) * cell})
	return found


## One limb of `rect`, from `root_x` (at its trunk, thick) to `tip_x`.
static func _draw_limb(canvas: CanvasItem, tiles: ActTiles, rect: Rect2, root_x: float, tip_x: float) -> void:
	var texture: Texture2D = tiles.wood_tiles[0]
	var rows := rect.size.y
	var length := absf(tip_x - root_x)
	if length < 1.0:
		return
	var step := 1.0 if tip_x > root_x else -1.0
	var top := rect.position.y
	for i in int(length):
		var x := root_x + step * float(i) - (1.0 if step < 0.0 else 0.0)
		var t := float(i) / length
		var thick := rows * lerpf(LIMB_ROOT, LIMB_TIP, smoothstep(0.0, 1.0, t))
		# The last few px round off: the tip is a tip, not a cut end.
		var left := length - float(i)
		if left < 4.0:
			thick = minf(thick, rows * LIMB_TIP * (0.4 + 0.15 * left))
		thick = maxf(roundf(thick), 3.0)
		var lift := 0.0 if left >= 3.0 else 3.0 - left
		var u := fposmod(x, float(texture.get_width()))
		canvas.draw_texture_rect_region(texture, Rect2(x, top + lift, 1, thick - lift), Rect2(u, 0, 1, texture.get_height()))
		canvas.draw_rect(Rect2(x, top + thick - 1.0, 1, 1), Palette.WOOD_DEEP.darkened(0.35))
		# A knot now and then.
		if _hash(int(x), int(top)) % 23 == 0 and thick >= 8.0 and left > 6.0:
			canvas.draw_rect(Rect2(x, top + thick * 0.5, 2, 2), Palette.WOOD_DEEP)
	# Twigs and a leaf past the tip, decoration only.
	var tip := Vector2(tip_x, top + 2.0)
	var dir := step
	for k in 3:
		var a := Vector2(dir * (TWIG - float(k) * 2.0), -4.0 + float(k) * 3.0)
		_line(canvas, tip, tip + a, Palette.WOOD_DEEP)
	var leaves: Texture2D = TileArt.LEAVES_SMALL[0]
	canvas.draw_texture(leaves, (tip + Vector2(dir * TWIG, -3.0) - leaves.get_size() * 0.5).floor())


## A post of wood as a young trunk: bark up it, flared into the ground.
static func _draw_post(canvas: CanvasItem, level: LevelGrid.Level, tiles: ActTiles, rect: Rect2) -> void:
	TileArt.draw_wood(canvas, rect, tiles)
	# Shade its sides round, so it reads as a trunk and not a plank.
	canvas.draw_rect(Rect2(rect.position, Vector2(2, rect.size.y)), Palette.WOOD_DEEP)
	canvas.draw_rect(Rect2(rect.end.x - 3.0, rect.position.y, 3, rect.size.y), Palette.WOOD_DEEP.darkened(0.3))
	var foot_x := int(rect.get_center().x / level.cell)
	var below := int(rect.end.y / level.cell)
	if TileShape.is_solid(level.rows, foot_x, below):
		_draw_roots(canvas, rect.position.x, rect.end.x, rect.end.y, Palette.WOOD_FACE, Palette.WOOD_DEEP)


## Roots spreading from a trunk between `x0` and `x1` onto the ground at `y`.
static func _draw_roots(canvas: CanvasItem, x0: float, x1: float, y: float, face: Color, deep: Color) -> void:
	for i in 7:
		var d := float(7 - i)
		canvas.draw_rect(Rect2(x0 - d, y - float(i) - 1.0, d, 1), deep if i < 2 else face)
		canvas.draw_rect(Rect2(x1, y - float(i) - 1.0, d, 1), deep if i < 2 else face)


## A tree behind a limb that had none, standing on the ground below with its
## crown at the limb: one of the level's own trees (`TileArt.TREE_KINDS`), so
## it is the same cold bark and leaves as the rest, and says no sword bites.
static func _draw_back_trunk(canvas: CanvasItem, level: LevelGrid.Level, x: float, rect: Rect2) -> void:
	var cell := level.cell
	var col := int(x / cell)
	var y := int(rect.end.y / cell)
	while y < level.rows.size() and not TileShape.is_solid(level.rows, col, y):
		y += 1
	var foot := Vector2i(col, y - 1)
	var crown := Vector2i(col, int(rect.position.y / cell) - 1)
	if foot.y <= crown.y + 2:
		return
	TileArt._draw_tree(canvas, TileArt.TREE_KINDS[0], foot, crown, cell)


## A fallen log: wood three rows deep drawn as one round body, lit on top and
## falling into shade underneath, its ends cut and ringed, inside its cells.
static func _draw_log(canvas: CanvasItem, tiles: ActTiles, rect: Rect2) -> void:
	var texture: Texture2D = tiles.wood_tiles[0]
	var h := rect.size.y
	var end := h * 0.22
	for i in int(rect.size.x):
		var x := rect.position.x + float(i)
		# Round at the ends: the body narrows toward each cut face.
		var from_end := minf(float(i), rect.size.x - 1.0 - float(i))
		var pinch := 0.0 if from_end >= end else roundf((end - from_end) * 0.35)
		var u := fposmod(x, float(texture.get_width()))
		canvas.draw_texture_rect_region(texture, Rect2(x, rect.position.y + pinch, 1, h - pinch * 2.0), Rect2(u, 0, 1, texture.get_height()))
		# Shade down its round side.
		canvas.draw_rect(Rect2(x, rect.position.y + h * 0.62, 1, h * 0.38 - pinch), Color(Palette.WOOD_DEEP, 0.45))
		canvas.draw_rect(Rect2(x, rect.end.y - pinch - 2.0, 1, 2), Palette.WOOD_DEEP.darkened(0.4))
	for side in [-1.0, 1.0]:
		var cx := rect.position.x + end * 0.5 if side < 0.0 else rect.end.x - end * 0.5
		var c := Vector2(cx, rect.get_center().y)
		_ellipse(canvas, c, Vector2(end * 0.5, h * 0.5 - 1.0), Palette.WOOD_DEEP)
		_ellipse(canvas, c, Vector2(end * 0.5 - 1.0, h * 0.5 - 3.0), Palette.WOOD_FACE)
		_ellipse(canvas, c, Vector2(end * 0.25, h * 0.25), Palette.WOOD_DEEP)


static func _ellipse(canvas: CanvasItem, c: Vector2, r: Vector2, colour: Color) -> void:
	for dy in range(int(-r.y), int(r.y) + 1):
		var w := r.x * sqrt(maxf(0.0, 1.0 - pow(float(dy) / r.y, 2.0)))
		canvas.draw_rect(Rect2(roundf(c.x - w), roundf(c.y) + float(dy), maxf(roundf(w * 2.0), 1.0), 1), colour)


static func _line(canvas: CanvasItem, a: Vector2, b: Vector2, colour: Color) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in n + 1:
		var p := a.lerp(b, float(i) / maxf(float(n), 1.0)).floor()
		canvas.draw_rect(Rect2(p, Vector2.ONE), colour)


static func _hash(a: int, b: int) -> int:
	var h := (a * 73856093) ^ (b * 19349663)
	return absi(h) % 1000003
