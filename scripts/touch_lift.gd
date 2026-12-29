## The room's ladders and vines drawn a second time, faintly and additively,
## over the room's dark (`GAMEPLAY.md` rule 5: what you can touch reads over
## what is behind it). Only the ladder's own pixels brighten, so it stands out
## from the wall behind it rather than lighting a column of the wall.
##
## Added by `GridRoom` over its `LightField`. Its picture is drawn once; how
## strong it is lives in `config/atmosphere.tres` (`ladder_lift`).
class_name TouchLift
extends Node2D

const CONFIG: AtmosphereConfig = preload("res://config/atmosphere.tres")

var _ladders: Array[Rect2] = []
var _tiles: ActTiles


func setup(ladders: Array[Rect2], tiles: ActTiles) -> void:
	_ladders = ladders
	_tiles = tiles
	z_index = LightField.Z + 1
	z_as_relative = false
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	var k := CONFIG.ladder_lift
	modulate = Color(k, k, k)


func _draw() -> void:
	for ladder in _ladders:
		TileArt.draw_ladder(self, ladder, _tiles)
