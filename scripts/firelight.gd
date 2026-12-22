## The level's memory of which rooms have been lit. Indoors is near dark until
## a fire is lit there; then the light rolls out from it (`FireSpread`), the
## wall torches it passes catch, and it stays lit. `LightField` reads the map.
##
## Purely how it looks: nothing here changes what anything does.
class_name Firelight
extends Node

const CONFIG: AtmosphereConfig = preload("res://config/atmosphere.tres")
const GROUP := "firelights"

## One texel a cell, white where it has been lit.
var map: ImageTexture
var _image: Image
var _rows: Array[String] = []
var _cell := 16.0
var _torches := {}
## Light on its way out: the cells, how far it has got, and its reach.
var _waves: Array[Dictionary] = []


func setup(level: LevelGrid.Level) -> void:
	_rows.assign(level.rows)
	# No light through a portcullis: what it shuts away has fires of its own.
	for gate in level.of_kind("gate"):
		for y in range(int(gate.rect.position.y / level.cell), int(gate.rect.end.y / level.cell)):
			for x in range(int(gate.rect.position.x / level.cell), int(gate.rect.end.x / level.cell)):
				_rows[y][x] = "#"
	_cell = level.cell
	_image = Image.create(_rows[0].length(), _rows.size(), false, Image.FORMAT_L8)
	map = ImageTexture.create_from_image(_image)
	add_to_group(GROUP)


## A torch that waits for the light to reach it.
func wait_for_fire(torch: WallTorch, at: Vector2i) -> void:
	_torches[at] = torch
	torch.put_out()


## A fire was lit by `fire`: its light rolls `reach` cells out into the level,
## if this level keeps the dark at all.
static func kindle(fire: Node2D, reach: int) -> void:
	for node in fire.get_tree().get_nodes_in_group(GROUP):
		(node as Firelight)._spread(fire.global_position, reach)


func _spread(from: Vector2, reach: int) -> void:
	# A fire stands on the bottom of its cell, so its feet are on the line.
	var at := Vector2i(((from - Vector2(0.0, 1.0)) / _cell).floor())
	_waves.append({
		"cells": FireSpread.cells(_rows, at, reach, TileArt.INDOOR_REACH),
		"next": 0, "gone": 0.0, "reach": reach,
	})


func _process(delta: float) -> void:
	if _waves.is_empty():
		return
	for wave in _waves:
		var cells: Array[Vector3i] = wave["cells"]
		wave["gone"] += delta * CONFIG.fire_speed
		while wave["next"] < cells.size() and cells[wave["next"]].z <= wave["gone"]:
			_light(cells[wave["next"]], wave["reach"])
			wave["next"] += 1
	map.update(_image)
	_waves = _waves.filter(func(w: Dictionary) -> bool: return w["next"] < (w["cells"] as Array).size())


func _light(cell: Vector3i, reach: int) -> void:
	var at := Vector2i(cell.x, cell.y)
	var lit := maxf(_image.get_pixelv(at).r, FireSpread.strength(cell.z, reach, CONFIG.fire_fade))
	_image.set_pixelv(at, Color(lit, lit, lit))
	if lit > 0.0 and _torches.has(at):
		(_torches[at] as WallTorch).catch_fire()


## For the capture tool: how many of the level's torches burn.
func status() -> String:
	var burning := 0
	for at: Vector2i in _torches:
		if (_torches[at] as WallTorch).is_lit:
			burning += 1
	return "%d of %d torch(es) lit" % [burning, _torches.size()]
