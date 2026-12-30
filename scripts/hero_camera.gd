## The camera that rides on the hero, leading the way they run
## (`CameraLead`). The room sets its limits (`Bench._frame_camera`).
class_name HeroCamera
extends Camera2D

@export var config: CameraConfig

var _lead := 0.0
## A slide in progress (`glide_from`): where the view started, and how far
## through it is, 0 to 1. Negative when there is none.
var _glide_from := Vector2.ZERO
var _glide := -1.0


func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = config.smoothing_speed
	position.y = -config.raise


## Slides the view from `from`, the centre it showed a moment ago, to the
## hero wherever he is now, instead of cutting there. A portal calls it, so
## you watch the trip and know where you came out.
func glide_from(from: Vector2) -> void:
	if config.portal_glide_seconds <= 0.0:
		reset_smoothing()
		return
	_glide_from = from
	_glide = 0.0
	position_smoothing_enabled = false
	top_level = true
	global_position = from


func _physics_process(delta: float) -> void:
	if _glide >= 0.0:
		_step_glide(delta)
		return
	# Pulled off the hero (the capture tool's overviews): nothing to lead.
	if top_level:
		return
	var hero := get_parent() as CharacterBody2D
	if hero == null:
		return
	_lead = CameraLead.step(
		_lead, hero.velocity.x, config.look_ahead, config.look_ahead_speed,
		config.look_ahead_min_speed, delta
	)
	position.x = _lead


## Eased in and out, toward a hero who may already be running: the end of the
## slide is where the view would sit on him now.
func _step_glide(delta: float) -> void:
	var hero := get_parent() as Node2D
	_glide = minf(_glide + delta / config.portal_glide_seconds, 1.0)
	var to := hero.global_position + Vector2(_lead, -config.raise)
	global_position = _glide_from.lerp(to, smoothstep(0.0, 1.0, _glide))
	if _glide >= 1.0:
		_glide = -1.0
		top_level = false
		position = Vector2(_lead, -config.raise)
		position_smoothing_enabled = true
		reset_smoothing()
