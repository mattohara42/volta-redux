## A sprite drawn a second time, faintly and additively, over the room's dark
## (`GAMEPLAY.md` rule 5: what you can touch reads over what is behind it).
## Everything in a room sits under its `LightField`, which multiplies it by
## the dark; this copy sits just over it, so a beast in an unlit corner still
## shows its shape without lighting the wall behind it.
##
## A child of the sprite it copies, so it moves, turns, hides and flashes with
## it (a warning's flash shows over the dark too). It copies the frame each
## tick and decides nothing. How strong it is lives in
## `config/atmosphere.tres` (`echo_enemy`, `echo_hero`).
class_name Echo
extends AnimatedSprite2D

var _source: AnimatedSprite2D


static func attach(source: AnimatedSprite2D, strength: float) -> Echo:
	if source == null or strength <= 0.0:
		return null
	var echo := Echo.new()
	echo._source = source
	echo.sprite_frames = source.sprite_frames
	echo.centered = source.centered
	echo.offset = source.offset
	echo.z_index = LightField.Z + 1
	echo.z_as_relative = false
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	echo.material = add
	echo.modulate = Color(strength, strength, strength)
	source.add_child(echo)
	return echo


func _process(_delta: float) -> void:
	if animation != _source.animation:
		animation = _source.animation
	frame = _source.frame
	flip_h = _source.flip_h
	flip_v = _source.flip_v
