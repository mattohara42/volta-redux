## A thing you can touch drawn a second time, faintly and additively, over the
## room's dark (`GAMEPLAY.md` rule 5), the way `TouchLift` lifts ladders and
## `Echo` lifts sprites. Its owner hands in how to draw itself; this redraws
## it every frame on a canvas just over the `LightField`, so a gate dropping
## or a switch taking a sword shows in an unlit corner.
class_name Lift
extends Node2D

var _draw_on: Callable


## Lifts `owner`, drawn by `draw_on(canvas)`, at `strength`. Nought lifts
## nothing.
static func attach(owner: Node2D, draw_on: Callable, strength: float) -> Lift:
	if strength <= 0.0:
		return null
	var lift := Lift.new()
	lift._draw_on = draw_on
	lift.z_index = LightField.Z + 1
	lift.z_as_relative = false
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lift.material = add
	lift.modulate = Color(strength, strength, strength)
	owner.add_child(lift)
	return lift


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_draw_on.call(self)
