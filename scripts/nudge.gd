## The gentle nudge on screen (`GAMEPLAY.md`, rule 7): a soft ring of firelight
## that swells and fades over the room's next objective once the hero has
## wandered for `nudge_after_seconds`. `NudgeRules` decides what and when.
##
## Drawn over the room's dark (`LightField.Z`), so it shows wherever the
## objective is, lit or not. Added by `Bench` to every room that belongs to an
## act; a bench is an instrument and has nothing to find.
class_name Nudge
extends Node2D

const CONFIG: AtmosphereConfig = preload("res://config/atmosphere.tres")
## How far above a brazier's foot the ring sits, art px: over the bowl.
const BRAZIER_LIFT := 12.0

var _state := NudgeRules.State.new()
var _deaths := -1
var _strength := 0.0


func _ready() -> void:
	z_index = LightField.Z + 1
	z_as_relative = false


func _process(delta: float) -> void:
	var hero := get_tree().get_first_node_in_group("player") as Node2D
	if hero == null:
		return
	# A death is not wandering: the hero is back at a fire and trying again.
	var deaths := int(hero.get("deaths"))
	if deaths != _deaths:
		_deaths = deaths
		_state = NudgeRules.State.new()
	var unlit: Array[Vector2] = []
	for node in get_tree().get_nodes_in_group("braziers"):
		var brazier := node as Brazier
		if brazier != null and not brazier.is_lit:
			unlit.append(brazier.global_position + Vector2(0.0, -BRAZIER_LIFT))
	var exit := Vector2.INF
	for node in get_tree().get_nodes_in_group("room_exits"):
		exit = (node as Node2D).global_position
	var target := NudgeRules.pick(hero.global_position, unlit, exit, CONFIG.nudge_behind)
	NudgeRules.step(_state, target, hero.global_position, CONFIG.nudge_progress, delta)
	var strength := NudgeRules.pulse(_state, CONFIG.nudge_after_seconds, CONFIG.nudge_period)
	if strength != _strength or strength > 0.0:
		_strength = strength
		queue_redraw()


func _draw() -> void:
	if _strength <= 0.0 or _state.target == Vector2.INF:
		return
	var alpha := _strength * CONFIG.nudge_strength
	var r := CONFIG.nudge_radius
	var at := _state.target
	# An objective off the screen pulses at the screen's edge on the way to
	# it, smaller, so the nudge still says which way without showing more.
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	var inner := view.grow(-r * 1.5)
	var off := not inner.has_point(at)
	if off and inner.size.x > 0.0 and inner.size.y > 0.0:
		at = Vector2(clampf(at.x, inner.position.x, inner.end.x), clampf(at.y, inner.position.y, inner.end.y))
		r *= 0.6
	at -= global_position
	draw_circle(at, r * 0.6, Color(Palette.FIRE_HOT, alpha * 0.35))
	draw_arc(at, r * (0.8 + 0.2 * _strength), 0.0, TAU, 24, Color(Palette.FIRE_HOT, alpha), 1.0)
	draw_arc(at, r * (1.1 + 0.3 * _strength), 0.0, TAU, 28, Color(Palette.FIRE_CORE, alpha * 0.5), 1.0)
