## A level written as text (Matt, 2026-10-06: `LEVELS.md`), read into the
## rectangles and placements `Bench` already knows how to build. Pure, so a
## test can read a level the way the game does.
##
## A level file has a `[map]`, one character per cell, and a `[things]` list
## for anything with numbers or wiring attached:
##
##     size 16
##     height 360         (optional: the room's height, if not the map's)
##     [map]
##     ...........G........
##     .@.B.C..w..G.....E..
##     ####################
##     [things]
##     G gate
##
## The map's characters:
##
##     .  air                    #  stone, drawn as ground
##     %  stone, drawn as wall   w  wood (a sword sticks in it)
##     &  stone, drawn as the castle's wall whatever the level's art (the
##        outer wall at the forest's end)
##     ~  lava                   ^  spikes, standing on the cell below
##     =  a falling slab         H  a ladder, filling the air it climbs
##     @  where the hero starts  B  a brazier   C  a chest   E  the exit
##
## Any other letter or digit is an anchor (lowercase too, but `w` is wood):
## every cell carrying it makes one rectangle, and a line in `[things]` says
## what it is. A line is
## `<anchor> <kind> key=value ...`. The kinds a `GridRoom` builds:
##
##     gate                     a portcullis
##     switch opens=G           wood a sword holds down, opening gate G
##     scorpion range=96        a patrol; `dormant` asleep until you come near;
##                              `faces_left` turns it to meet a hero from the left
##     bat                      flies about the rect it fills; `dormant` asleep
##                              at its middle until you come near (a roost)
##     portal to=Q              a door you run into while it is open, coming
##                              out of door Q; the two take turns (`Portal`)
##     portal                   the other door of a pair
##     plate opens=G            lying on the floor under it; weight holds it
##     lift travel=0,-6         a platform at its near end, going this many
##                              cells and back on its own clock
##     geyser                   a shaft: the jet comes out of its floor and
##                              throws as high as its top
##     tide                     lava over a passage, on a clock: high at the
##                              rect's top, low a cell under its foot (under
##                              the passage floor); `climb` rises at a climbing
##                              pace instead, up a shaft
##     ant                      walks the inside faces of the hollow it fills,
##                              or with `range=96` a floor, there and back
##     eyeball                  roams the rect it fills, starting in the middle
##     slab holds=1             a falling slab that holds this many landings
##                              and goes on the next
##     beacon opens=G           a brazier that opens gate G, for good, when lit
##     coal                     a live coal: his ward takes one more touch
##     sword                    a sword lying on the floor of its cell, to be
##                              found; a death takes it back to where it lay
##
## A gate opened by more than one switch or plate opens only while every one
## of them is held. Two kinds belong to the outer wall alone (`Act1Wall`):
## `sill height=12` and `cage`. A kind not listed here is an error, so a typo
## does not quietly place nothing.
##
## Every placement stands on the bottom of its cell: a brazier, a chest, the
## hero's feet and the exit all sit on whatever is below. A ladder's top is the
## top of its highest `H`, which is the surface it serves.
##
## Two more grids may follow, laid over the same cells as `[map]` and no
## bigger than it (N2, Matt 2026-10-07). Neither is solid and neither changes
## what plays; both are how it looks, kept as text so they can be reviewed.
##
##     [back]    a wall behind the hero: `#` the set's fill (masonry,
##               earth), `%` its face (castle face, bark), `w` its wood
##     [decor]   one decoration per cell, written by `tools/dev.sh decorate`
##               from rules or by hand (`DECOR`)
class_name LevelGrid
extends RefCounted

const AIR := "."
const MATERIALS := "#%&w~^="
const MARKERS := "@BCEH"
## What a `[back]` cell can be. Air is `.`, as in the map.
const BACK := "#%w"
## What a `[decor]` cell can be, and the kind each character is.
const DECOR := {
	"n": "battlement", "t": "torch", "c": "chain", ",": "tuft", "'": "root",
	"l": "slit", "a": "niche", "p": "pier", "d": "drain", "x": "breach",
	"o": "ring", "f": "footing", "b": "banner", "v": "ivy",
	"r": "boulder", "s": "stones", "z": "skull", "g": "strata", "m": "standing_stone",
	"e": "fern", "u": "toadstools",
	"y": "tree", "k": "crown", "q": "leaves", "j": "leaves_small", "h": "bush", "i": "moss",
	";": "frond", "<": "bough_left", ">": "bough_right",
	"Y": "pale_tree", "K": "pale_crown", "L": "log",
	"T": "trebuchet", "A": "ballista", "W": "cart", "R": "barrels", "X": "crates",
	"G": "rack", "O": "shot", "U": "rubble", "S": "sacks",
	"F": "flat_rock", "M": "mossy_log", "E": "reeds", "B": "boulder_fern", "N": "fungus",
	"w": "window", "I": "fire_basket",
	"D": "leaf_drift", "V": "ruin", "J": "hang_roots",
}
const KINDS: PackedStringArray = [
	"gate", "switch", "plate", "scorpion", "bat", "lift", "geyser", "tide", "ant",
	"eyeball", "slab", "sword", "sill", "cage", "portal", "beacon", "coal",
]


class Thing:
	extends RefCounted
	var anchor := ""
	var kind := ""
	var rect := Rect2()
	var params := {}

	func number(key: String, fallback: float) -> float:
		return float(params[key]) if params.has(key) else fallback

	func size(key: String, fallback: Vector2) -> Vector2:
		if not params.has(key):
			return fallback
		var parts := String(params[key]).split("x")
		return Vector2(float(parts[0]), float(parts[1])) if parts.size() == 2 else fallback

	func flag(key: String) -> bool:
		return params.has(key)


class Level:
	extends RefCounted
	var cell := 16.0
	var size := Vector2.ZERO
	## How tall the room is, if the file says (`height 360`); otherwise the
	## map's own height. A one-screen room's map overhangs by half a row,
	## since 360 is not a whole number of 16 px rows.
	var height := 0.0
	var ground: Array[Rect2] = []
	var walls: Array[Rect2] = []
	## The same stone, merged down each column first, for drawing: every top
	## edge of one of these is a real surface, where the row-first merge above
	## (fewer pieces, for collision) leaves seams that would draw as ledges.
	var ground_faces: Array[Rect2] = []
	var wall_faces: Array[Rect2] = []
	## Castle stone (`&`): solid like a wall, always drawn in the castle's art.
	var castle: Array[Rect2] = []
	var castle_faces: Array[Rect2] = []
	var wood: Array[Rect2] = []
	var lava: Array[Rect2] = []
	var spikes: Array[Rect2] = []
	var falling: Array[Rect2] = []
	var ladders: Array[Rect2] = []
	var start := Vector2.ZERO
	var has_start := false
	var braziers: Array[Vector2] = []
	var chests: Array[Vector2] = []
	var exit := Rect2()
	var things: Array[Thing] = []
	## The map itself, every row padded with air to the map's width, for what
	## reads cells rather than rectangles (`TileShape`).
	var rows: Array[String] = []
	## The back wall, by `BACK` character, merged as a material is.
	var back := {}
	## The decoration, by kind (`DECOR`), each a list of cells.
	var decor := {}
	var errors: Array[String] = []

	func back_rects(c: String) -> Array[Rect2]:
		var found: Array[Rect2] = []
		found.assign(back.get(c, []))
		return found

	func decor_cells(kind: String) -> Array[Vector2i]:
		var found: Array[Vector2i] = []
		found.assign(decor.get(kind, []))
		return found

	## Everything solid: ground, walls, castle stone and wood.
	func solids() -> Array[Rect2]:
		var all: Array[Rect2] = []
		all.append_array(ground)
		all.append_array(walls)
		all.append_array(castle)
		all.append_array(wood)
		return all

	func thing(anchor: String) -> Thing:
		for t in things:
			if t.anchor == anchor:
				return t
		return null

	func of_kind(kind: String) -> Array[Thing]:
		var found: Array[Thing] = []
		for t in things:
			if t.kind == kind:
				found.append(t)
		return found


static func parse(text: String) -> Level:
	var level := Level.new()
	var rows: Array[String] = []
	var back_rows: Array[String] = []
	var decor_rows: Array[String] = []
	var lines: Array[String] = []
	var section := ""
	for raw in text.split("\n"):
		var line := raw.strip_edges(false, true)
		var bare := line.strip_edges()
		if bare.begins_with("[") and bare.ends_with("]"):
			section = bare
			continue
		if section in ["[map]", "[back]", "[decor]"]:
			if not bare.is_empty():
				var grid: Array[String] = rows if section == "[map]" else back_rows if section == "[back]" else decor_rows
				grid.append(line.replace(" ", AIR))
			continue
		if bare.is_empty() or bare.begins_with("#"):
			continue
		if section == "[things]":
			lines.append(bare)
		elif bare.begins_with("size "):
			level.cell = float(bare.substr(5))
		elif bare.begins_with("height "):
			level.height = float(bare.substr(7))
	if rows.is_empty():
		level.errors.append("no [map]")
		return level
	var width := 0
	for row in rows:
		width = maxi(width, row.length())
	level.size = Vector2(width, rows.size()) * level.cell
	if level.height <= 0.0:
		level.height = level.size.y
	for row in rows:
		level.rows.append(row.rpad(width, AIR))
	_read_back(level, back_rows, width, rows.size())
	_read_decor(level, decor_rows, width, rows.size())

	var cells := {}
	for y in rows.size():
		for x in rows[y].length():
			var c := rows[y][x]
			if c == AIR:
				continue
			if not cells.has(c):
				cells[c] = []
			cells[c].append(Vector2i(x, y))

	level.ground = _merged(rows, "#", level.cell)
	level.walls = _merged(rows, "%", level.cell)
	level.ground_faces = _merged_down(rows, "#", level.cell)
	level.wall_faces = _merged_down(rows, "%", level.cell)
	level.castle = _merged(rows, "&", level.cell)
	level.castle_faces = _merged_down(rows, "&", level.cell)
	level.wood = _merged(rows, "w", level.cell)
	level.lava = _merged(rows, "~", level.cell)
	level.spikes = _merged(rows, "^", level.cell)
	level.falling = _merged(rows, "=", level.cell)
	level.ladders = _merged(rows, "H", level.cell)
	# A ladder ends in air beside the surface it serves. One that runs up into
	# something solid stops the hero under it, short of the top.
	for y in range(1, rows.size()):
		for x in rows[y].length():
			if rows[y][x] == "H" and x < rows[y - 1].length() and "#%&w=".contains(rows[y - 1][x]):
				level.errors.append("a ladder climbs into the solid above it at cell (%d, %d)" % [x, y - 1])

	var anchors := {}
	for c: String in cells:
		var at: Array = cells[c]
		match c:
			"@":
				level.start = _stand(at[0], level.cell)
				level.has_start = true
			"B":
				for p: Vector2i in at:
					level.braziers.append(_stand(p, level.cell))
			"C":
				for p: Vector2i in at:
					level.chests.append(_stand(p, level.cell))
			"E":
				level.exit = _bounds(at, level.cell)
			_:
				if MATERIALS.contains(c) or c == "H":
					continue
				# Any letter (but `w`, wood, matched above) or digit. Lowercase
				# too, since a big level runs out of capitals (N3's wall).
				if c.to_upper() != c.to_lower() or c.is_valid_int():
					anchors[c] = _bounds(at, level.cell)
				else:
					level.errors.append("unknown map character '%s'" % c)

	for line in lines:
		var words := line.split(" ", false)
		if words.size() < 2:
			level.errors.append("a thing needs an anchor and a kind: '%s'" % line)
			continue
		var t := Thing.new()
		t.anchor = words[0]
		t.kind = words[1]
		for i in range(2, words.size()):
			var pair := words[i].split("=")
			t.params[pair[0]] = pair[1] if pair.size() > 1 else true
		if not KINDS.has(t.kind):
			level.errors.append("unknown kind '%s' for '%s'" % [t.kind, t.anchor])
		if not anchors.has(t.anchor):
			level.errors.append("thing '%s' has no anchor in the map" % t.anchor)
			continue
		t.rect = anchors[t.anchor]
		level.things.append(t)
	for a: String in anchors:
		if level.thing(a) == null:
			level.errors.append("anchor '%s' in the map has no line in [things]" % a)
	return level


static func _read_back(level: Level, grid: Array[String], width: int, height: int) -> void:
	if not _fits(level, grid, width, height, "[back]"):
		return
	for y in grid.size():
		for x in grid[y].length():
			var c := grid[y][x]
			if c != AIR and not BACK.contains(c):
				level.errors.append("unknown [back] character '%s' at cell (%d, %d)" % [c, x, y])
	for c in BACK:
		var rects := _merged(grid, c, level.cell)
		if not rects.is_empty():
			level.back[c] = rects


static func _read_decor(level: Level, grid: Array[String], width: int, height: int) -> void:
	if not _fits(level, grid, width, height, "[decor]"):
		return
	for y in grid.size():
		for x in grid[y].length():
			var c := grid[y][x]
			if c == AIR:
				continue
			if not DECOR.has(c):
				level.errors.append("unknown [decor] character '%s' at cell (%d, %d)" % [c, x, y])
				continue
			var kind: String = DECOR[c]
			if not level.decor.has(kind):
				level.decor[kind] = []
			level.decor[kind].append(Vector2i(x, y))


## A grid laid over the map cannot reach past it.
static func _fits(level: Level, grid: Array[String], width: int, height: int, name: String) -> bool:
	var widest := 0
	for row in grid:
		widest = maxi(widest, row.length())
	if grid.size() > height or widest > width:
		level.errors.append("%s is %d by %d, bigger than the map's %d by %d" % [name, widest, grid.size(), width, height])
		return false
	return true


## Every cell of `c`, as few rectangles as a row-then-column merge makes:
## runs along each row, then runs of the same span stacked down the rows.
static func _merged(rows: Array[String], c: String, cell: float) -> Array[Rect2]:
	var open := {}
	var done: Array[Rect2] = []
	for y in rows.size():
		var runs := {}
		var x := 0
		var row := rows[y]
		while x < row.length():
			if row[x] != c:
				x += 1
				continue
			var start := x
			while x < row.length() and row[x] == c:
				x += 1
			runs[Vector2i(start, x)] = true
		var still := {}
		for span: Vector2i in open:
			if runs.has(span):
				still[span] = open[span]
			else:
				done.append(_span_rect(span, open[span], y, cell))
		for span: Vector2i in runs:
			if not still.has(span):
				still[span] = y
		open = still
	for span: Vector2i in open:
		done.append(_span_rect(span, open[span], rows.size(), cell))
	done.sort_custom(func(a: Rect2, b: Rect2) -> bool:
		return a.position.y < b.position.y or (a.position.y == b.position.y and a.position.x < b.position.x))
	return done


## The same cells, merged down each column first and then across, so pieces
## break only where a surface does.
static func _merged_down(rows: Array[String], c: String, cell: float) -> Array[Rect2]:
	var width := 0
	for row in rows:
		width = maxi(width, row.length())
	var columns: Array[String] = []
	for x in width:
		var column := ""
		for row in rows:
			column += row[x] if x < row.length() else AIR
		columns.append(column)
	var flipped: Array[Rect2] = []
	for rect in _merged(columns, c, cell):
		flipped.append(Rect2(rect.position.y, rect.position.x, rect.size.y, rect.size.x))
	return flipped


static func _span_rect(span: Vector2i, top: int, bottom: int, cell: float) -> Rect2:
	return Rect2(span.x * cell, top * cell, (span.y - span.x) * cell, (bottom - top) * cell)


## The middle of the bottom of a cell: where something standing in it stands.
static func _stand(p: Vector2i, cell: float) -> Vector2:
	return Vector2((p.x + 0.5) * cell, (p.y + 1) * cell)


static func _bounds(at: Array, cell: float) -> Rect2:
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := Vector2i(-1, -1)
	for p: Vector2i in at:
		lo = Vector2i(mini(lo.x, p.x), mini(lo.y, p.y))
		hi = Vector2i(maxi(hi.x, p.x), maxi(hi.y, p.y))
	return Rect2(Vector2(lo) * cell, Vector2(hi - lo + Vector2i.ONE) * cell)
