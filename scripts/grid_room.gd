## A room built from a level file (`LevelGrid`), through the same `Bench`
## builders every hand-written room uses, so the walk-back check, the tests
## and the drawing all see it the same way.
##
## A room with something the map cannot say (the bailey's caged dragon, a
## chain that links a switch to its gate) extends this, reads what it needs
## from `level`, and adds the rest in `_built` and `_draw_over`.
class_name GridRoom
extends Bench

## The default killing boxes for creatures placed from a map, the same sizes
## the hand-written rooms use. A `[things]` line can set its own with `size=`.
const SCORPION_SIZE := Vector2(30.0, 34.0)
const BAT_SIZE := Vector2(20.0, 14.0)
## Half the drawn bat, wingtip to wingtip, from its 34 px flap frames: what
## must stay out of a wall the bat's box touches (`BatFlight.fitted_box`).
const BAT_DRAWN_HALF := Vector2(17.0, 17.0)
const ANT_SIZE := Vector2(22.0, 16.0)
const EYEBALL_SIZE := Vector2(24.0, 24.0)
## How deep a floor plate sits in the floor it is set into, as the
## hand-written plate rooms have it.
const PLATE_DEPTH: float = 8.0
const GROUND_SHADE: Shader = preload("res://shaders/ground_shade.gdshader")
const WEATHER: Shader = preload("res://shaders/weather.gdshader")
## Above the hero and every creature, below the room's dark (`LightField.Z`).
const FRONT_Z := 50
## A hidden gate going up somewhere, as he feels it at the beacon: art px, s.
const BEACON_SHAKE: float = 2.0
const BEACON_SHAKE_SECONDS: float = 0.5

@export_file("*.level") var level_file: String
## The level's own art, if it is not its act's (the forest is Act 1 and is not
## drawn in the castle's stone). Null draws the act's set.
@export var tiles: ActTiles

var level: LevelGrid.Level
## What the map's anchors built, by anchor, for a room to reach in `_built`.
var switches := {}
var gates := {}
## Each sword the level lays, by where it lies, so a death can lay it again.
var _loose := {}
var _tiles: ActTiles
var _firelight: Firelight


## A plate marked on the air above a floor lies on that floor, as the
## hand-built plate rooms have it, so a sword lying there is on it.
static func plate_rect(cells: Rect2) -> Rect2:
	return Rect2(cells.position.x, cells.end.y - PLATE_DEPTH, cells.size.x, PLATE_DEPTH)


## An ant marked on the air of a hollow walks its inside faces, so its
## centre's loop is the hollow pulled in by half its body.
static func ant_track(cells: Rect2, size: Vector2) -> Rect2:
	return cells.grow(-size.y * 0.5)


## Where a floor ant's centre starts: over its anchor, feet on its cells' floor.
static func ant_home(t: LevelGrid.Thing, size: Vector2) -> Vector2:
	return Vector2(t.rect.get_center().x, t.rect.end.y - size.y * 0.5)


## A lift's `travel=x,y` is in cells; the platform needs px.
static func lift_travel(t: LevelGrid.Thing, cell: float) -> Vector2:
	var parts := String(t.params.get("travel", "0,0")).split(",")
	if parts.size() != 2:
		return Vector2.ZERO
	return Vector2(float(parts[0]), float(parts[1])) * cell


## The level a room's file describes, read the way the room reads it, for the
## tests and tools that want its geometry without building the room.
static func read(path: String) -> LevelGrid.Level:
	return LevelGrid.parse(FileAccess.get_file_as_string(path))


func _ready() -> void:
	texture_repeat = TEXTURE_REPEAT_ENABLED
	level = read(level_file)
	room_height = level.height
	for error in level.errors:
		push_error("%s: %s" % [level_file, error])
	var act_state := get_node_or_null("/root/ActState")
	if act_state != null and not scene_file_path.is_empty():
		var act: ActConfig = act_state.act_of(scene_file_path)
		if act != null:
			_tiles = act.tiles
	if tiles != null:
		_tiles = tiles
	_build()
	_built()
	_bake()
	_add_fronds()
	_add_enclosure(level.size.x)
	_frame_camera(level.size.x)
	queue_redraw()


func _build() -> void:
	if _tiles != null and _tiles.unlit_light != Color.WHITE:
		_firelight = Firelight.new()
		_firelight.setup(level)
		add_child(_firelight)
	for rect in level.ground:
		_add_solid(rect)
	for rect in level.walls:
		_add_solid(rect)
	for rect in level.castle:
		_add_solid(rect)
	for rect in level.wood:
		_add_wood(rect, false)
	for rect in level.lava:
		_add_lava(rect)
	for rect in level.spikes:
		_add_spikes(rect.end.y, rect.position.x, int(rect.size.x / hazards.spike_tooth_pitch))
	for rect in level.falling:
		var platform := _add_falling_platform(rect)
		if platform != null and _tiles != null and _tiles.crumble_tile != null:
			platform.art = _tiles.crumble_tile
	for rect in level.ladders:
		_add_ladder(rect.position.x, rect.position.y, rect.end.y)
	for base in level.braziers:
		_add_brazier(base)
	for base in level.chests:
		_add_chest(base)
	if level.exit.size != Vector2.ZERO:
		_add_exit(level.exit)
	if level.has_start:
		for node in get_tree().get_nodes_in_group("player"):
			var player := node as Node2D
			if player != null:
				player.position = level.start - Vector2(0.0, world.hero_height * 0.5)
	_build_things()


## Things that come in pairs are wired here: a switch or a plate names the
## gate it opens, and a gate with more than one opens only while all of them
## are held.
func _build_things() -> void:
	for t in level.of_kind("gate"):
		var gate := _add_gate(t.rect)
		gate.art = TileArt.PORTCULLIS_TILE
		gates[t.anchor] = gate
	var openers := {}
	for t in level.of_kind("switch"):
		var switch := _add_switch(t.rect)
		switch.latches = t.flag("latch")
		switches[t.anchor] = switch
		_wire_opener(t, switch, openers)
	for t in level.of_kind("plate"):
		_wire_opener(t, _add_plate(plate_rect(t.rect)), openers)
	for opens: String in openers:
		var held: Array = openers[opens]
		var gate: Gate = gates[opens]
		for opener: Node in held:
			opener.held_changed.connect(func(_is_held: bool) -> void:
				gate.set_open(held.all(func(o: Node) -> bool: return o.is_held)))
	for t in level.of_kind("beacon"):
		var opens := String(t.params.get("opens", ""))
		if not gates.has(opens):
			push_error("%s: beacon '%s' opens no gate ('%s')" % [level_file, t.anchor, opens])
			continue
		var hidden: Gate = gates[opens]
		_add_brazier(Vector2(t.rect.get_center().x, t.rect.end.y)).lit.connect(func() -> void:
			hidden.set_open(true)
			# Felt from wherever he is, since the gate is somewhere else.
			Shake.kick(self, BEACON_SHAKE, BEACON_SHAKE_SECONDS))
	for t in level.of_kind("coal"):
		_add_coal(t)
	for t in level.of_kind("lift"):
		_add_moving_platform(t.rect, lift_travel(t, level.cell))
	for t in level.of_kind("geyser"):
		_add_geyser(t.rect)
	for t in level.of_kind("tide"):
		var tide := _add_tide(t.rect)
		if t.flag("climb"):
			tide.climbing()
	for t in level.of_kind("ant"):
		var size := t.size("size", ANT_SIZE)
		if t.params.has("range"):
			_add_floor_ant(size, ant_home(t, size), t.number("range", 0.0))
		else:
			_add_ant(size, ant_track(t.rect, size))
	for t in level.of_kind("slab"):
		var slab := _add_falling_platform(t.rect)
		if slab != null:
			slab.holds = int(t.number("holds", 1.0))
			if _tiles != null and _tiles.crumble_tile != null:
				slab.art = _tiles.crumble_tile
	for t in level.of_kind("sword"):
		_lay_sword(Vector2(t.rect.get_center().x, t.rect.end.y))
	for t in level.of_kind("eyeball"):
		var size := t.size("size", EYEBALL_SIZE)
		_add_eyeball(Rect2(t.rect.get_center() - size * 0.5, size), t.rect)
	for t in level.of_kind("scorpion"):
		var size := t.size("size", SCORPION_SIZE)
		var base := Vector2(t.rect.get_center().x, t.rect.end.y)
		var scorpion := _add_scorpion(Rect2(base - Vector2(size.x * 0.5, size.y), size), t.number("range", 0.0))
		if scorpion != null and t.flag("faces_left"):
			scorpion.face(-1.0)
		if scorpion != null and t.flag("dormant"):
			scorpion.start_dormant()
	for t in level.of_kind("portal"):
		if not t.params.has("to"):
			continue
		var other := level.thing(String(t.params["to"]))
		if other == null or other.kind != "portal":
			push_error("%s: portal '%s' leads to no portal ('%s')" % [level_file, t.anchor, t.params["to"]])
			continue
		var portal := _add_portal(t.rect, other.rect)
		if portal != null:
			portal.art = _tiles
	for at in level.decor_cells("torch"):
		var torch := WallTorch.new()
		torch.position = Vector2((at.x + 0.5) * level.cell, (at.y + 1) * level.cell)
		if _firelight != null and _is_indoors(at):
			_firelight.wait_for_fire(torch, at)
		add_child(torch)
	for at in level.decor_cells("fire_basket"):
		var basket := FireBasket.new()
		basket.position = Vector2((at.x + 0.5) * level.cell, at.y * level.cell)
		if _firelight != null and _is_indoors(at):
			_firelight.wait_for_fire(basket, at)
		add_child(basket)
	for at in level.decor_cells("window"):
		add_child(StormWindow.at(Vector2((at.x + 0.5) * level.cell, (at.y + 1) * level.cell)))
	for t in level.of_kind("bat"):
		var size := t.size("size", BAT_SIZE)
		var roam := BatFlight.fitted_box(t.rect, BAT_DRAWN_HALF, level.solids())
		var bat := _add_bat(Rect2(roam.get_center() - size * 0.5, size), roam.size * 0.5)
		if bat != null and t.flag("dormant"):
			bat.start_dormant()


func _add_coal(t: LevelGrid.Thing) -> void:
	var coal := LiveCoal.new()
	coal.key = "%s:%s" % [level_file.get_file(), t.anchor]
	coal.position = Vector2(t.rect.get_center().x, t.rect.end.y)
	var act_state := get_node_or_null("/root/ActState")
	if act_state != null and act_state.coals.has(coal.key):
		coal.free()
		return
	add_child(coal)


func _art(act: ActConfig) -> ActTiles:
	return tiles if tiles != null else act.tiles


## A sword lying on the floor at `base`, as one left after a missed catch.
static func lying_at(base: Vector2, sword_length: float) -> Vector2:
	return base - Vector2(0.0, sword_length * 0.25)


func _lay_sword(base: Vector2) -> void:
	for node in get_tree().get_nodes_in_group("player"):
		var player := node as Player
		if player == null or player.sword_scene == null:
			continue
		var sword := player.sword_scene.instantiate() as Sword
		add_child(sword)
		sword.lie(player, lying_at(base, world.sword_length))
		player.adopt(sword)
		_loose[base] = sword
		return


## A found sword does not survive a death (Matt, 2026-10-08): the hand goes
## back to what it was, and the sword goes back to where it lay.
func _on_hero_respawned(at: Vector2, frozen_for: float) -> void:
	super._on_hero_respawned(at, frozen_for)
	for base: Vector2 in _loose:
		if not is_instance_valid(_loose[base]):
			_lay_sword(base)


func _wire_opener(t: LevelGrid.Thing, opener: Node, openers: Dictionary) -> void:
	var opens := String(t.params.get("opens", ""))
	if not gates.has(opens):
		push_error("%s: %s '%s' opens no gate ('%s')" % [level_file, t.kind, t.anchor, opens])
		return
	if not openers.has(opens):
		openers[opens] = []
	openers[opens].append(opener)


## For a room to add what the map cannot say. Runs after the map is built.
func _built() -> void:
	pass


## The level's still parts, drawn once (`LevelBake`), behind every mechanism,
## creature and light the room adds.
func _bake() -> void:
	var bake := LevelBake.new()
	bake.name = "Bake"
	var weather := _weather()
	bake.add_layer(_draw_back, weather)
	bake.add_layer(_draw_stone, weather)
	bake.add_layer(_draw_level)
	var shade := ShaderMaterial.new()
	shade.shader = GROUND_SHADE
	shade.set_shader_parameter("steps", ATMOSPHERE.ground_shade_steps)
	var field := TileArt.shade_field(level, ATMOSPHERE, _tiles)
	var cells := Rect2(Vector2.ZERO, Vector2(level.rows[0].length(), level.rows.size()) * level.cell)
	bake.add_layer(func(canvas: CanvasItem) -> void: canvas.draw_texture_rect(field, cells, false), shade, CanvasItem.TEXTURE_FILTER_LINEAR)
	bake.add_layer(_draw_finish)
	add_child(bake)
	move_child(bake, 0)
	bake.build(Vector2(level.size.x, maxf(level.size.y, room_height)))


## Fronds in front of the hero (Matt, 2026-10-24: low and sparse), under the
## room's light and dark so the ambient falls on them as on everything.
func _add_fronds() -> void:
	if level.decor_cells("frond").is_empty():
		return
	var front := Node2D.new()
	front.name = "Fronds"
	front.z_index = FRONT_Z
	front.z_as_relative = false
	front.draw.connect(func() -> void: TileArt.draw_fronds(front, level))
	add_child(front)


func firelight() -> Firelight:
	return _firelight


## Whether a cell has a room's masonry behind it.
func _is_indoors(at: Vector2i) -> bool:
	return level.back_rects("#").any(func(r: Rect2) -> bool: return r.has_point((Vector2(at) + Vector2(0.5, 0.5)) * level.cell))


## The light field's (not `stone`) is feathered at doorways; the storm's
## shelter keeps hard edges, because rain either falls on a cell or does not.
func indoors(stone: bool) -> ImageTexture:
	return TileArt.indoor_field(level, stone, 0 if stone else ATMOSPHERE.indoor_feather_cells)


## Lava that rises and falls over the passage `rect` spans (`LavaTideNode`):
## high at its top, low at its bottom, which sits under the passage floor. The
## rock it passes behind is drawn again in front of it, so a low tide sinks out
## of sight, as in the old tide room.
## High at the rect's top, low a cell under its foot: the rect is the air the
## tide floods, and the floor under it is where a low tide hides.
func _add_tide(rect: Rect2) -> LavaTideNode:
	var tide := LavaTideNode.new()
	add_child(tide)
	var low := rect.end.y + level.cell
	tide.configure(Vector2(rect.position.x, rect.end.x), low, rect.position.y, hazards, low + level.cell)
	var layer := GroundLayer.new()
	layer.tiles = _tiles
	var reach := Rect2(rect.position.x, rect.position.y, rect.size.x, rect.size.y + level.cell * 2.0)
	for ground in level.ground:
		var cut := ground.intersection(reach)
		if cut.has_area():
			layer.rects.append(cut)
	add_child(layer)
	return tide


func route() -> ImageTexture:
	return TileArt.route_field(level, ATMOSPHERE.route_lip)


func _lift_touchables() -> void:
	var lift := TouchLift.new()
	lift.setup(_ladders, _tiles)
	add_child(lift)


func indoors_size() -> Vector2:
	return Vector2(level.rows[0].length(), level.rows.size()) * level.cell


## The painting stays the room's own drawing, behind the bake.
func _draw() -> void:
	TileArt.draw_background_across(self, level.size.x, _tiles, room_height)
	_draw_under(self)


## The weather on the stone (`shaders/weather.gdshader`), its numbers from
## `config/` and its colours from `Palette`. Each level sits somewhere else in
## the noise, so no two are weathered alike.
func _weather() -> ShaderMaterial:
	var weather := ShaderMaterial.new()
	weather.shader = WEATHER
	weather.set_shader_parameter("damp", Palette.WEATHER_DAMP)
	weather.set_shader_parameter("dry", Palette.WEATHER_DRY)
	weather.set_shader_parameter("patch_size", ATMOSPHERE.weather_patch_size)
	weather.set_shader_parameter("damp_most", ATMOSPHERE.weather_damp_most)
	weather.set_shader_parameter("dry_most", ATMOSPHERE.weather_dry_most)
	weather.set_shader_parameter("steps", ATMOSPHERE.weather_steps)
	var h := level_file.hash()
	weather.set_shader_parameter("seed", Vector2(h & 0xfff, (h >> 12) & 0xfff))
	return weather


func _draw_back(canvas: CanvasItem) -> void:
	TileArt.draw_trees(canvas, level)
	TileArt.draw_back(canvas, level, _tiles)


## What you stand on and against.
func _draw_stone(canvas: CanvasItem) -> void:
	if _tiles != null and _tiles.organic:
		ForestArt.draw_ground(canvas, level, _tiles)
	else:
		for rect in level.ground_faces:
			TileArt.draw_ground(canvas, rect, _tiles)
	var drawn_as_boughs := TileArt.bough_cells(level)
	for rect in level.wall_faces:
		if not _all_in(rect, drawn_as_boughs):
			TileArt.draw_wall(canvas, rect, _tiles)
	for rect in level.castle_faces:
		TileArt.draw_wall(canvas, rect)
	TileArt.draw_kit_in_stone(canvas, level)
	TileArt.draw_boughs(canvas, level)


## Whether every cell of `rect` is in `cells`.
func _all_in(rect: Rect2, cells: Dictionary) -> bool:
	var from := Vector2i(rect.position / level.cell)
	var to := Vector2i(rect.end / level.cell)
	for y in range(from.y, to.y):
		for x in range(from.x, to.x):
			if not cells.has(Vector2i(x, y)):
				return false
	return true


func _draw_level(canvas: CanvasItem) -> void:
	if _tiles != null and _tiles.organic:
		ForestArt.draw_wood(canvas, level, _tiles)
	else:
		for rect in level.wood:
			TileArt.draw_wood(canvas, rect, _tiles)
	for ladder in _ladders:
		TileArt.draw_ladder(canvas, ladder, _tiles)
	for bed in _spike_beds:
		TileArt.draw_spikes(canvas, bed, _tiles)


## Over the dark of the interiors: the edges, then whatever a room adds.
func _draw_finish(canvas: CanvasItem) -> void:
	TileArt.draw_edges(canvas, level, _tiles)
	TileArt.draw_decor(canvas, level, _tiles)
	_draw_over(canvas)


## For a room to draw behind the level's stone (a window into the dark).
func _draw_under(_canvas: CanvasItem) -> void:
	pass


## For a room to draw over it, once, into the bake (a sill on a face).
func _draw_over(_canvas: CanvasItem) -> void:
	pass
