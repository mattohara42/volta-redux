## SPEC.md's bat: erratic flight, fast, no ground contact. The mistake it
## punishes is throwing at a moving target, and the path in `BatFlight` is what
## makes that true without a hitscan or a difficulty dial: it is fast and it
## does not go where a straight throw would expect.
##
## The room owns the box it tumbles inside, the way it owns a ferry's span,
## because how far a bat is allowed to roam is a fact about where it was put.
class_name Bat
extends Enemy

## The pixel-art bat (`ANIMATION.md`): a flap loop, drawn at 1x.
const SPRITE_SCENE: PackedScene = preload("res://scenes/bat_sprite.tscn")

var _half_extents := Vector2.ZERO
var _centre := Vector2.ZERO
var _elapsed: float = 0.0
var _facing := 1.0
var _temper: BatFlight.Temper
## How many times it has started over, so each life flies a new path.
var _starts := 0
## How far out along its path it is let swing, 0 to 1: grows as it wakes.
var _swing := 1.0


## Not `configure`: `Hazard` already gives that name one argument, and a
## species with more to say needs a name of its own rather than an override
## with a different arity. `Platform`'s two subclasses make the same choice
## for the same reason, just with `_build` underneath instead of `Enemy`'s
## `configure`.
func place(size: Vector2, half_extents: Vector2, enemy_config: EnemyConfig) -> void:
	configure(size)
	_half_extents = half_extents
	_config = enemy_config
	add_to_group("mechanisms")


func _ready() -> void:
	_centre = position
	_take_temper()
	_attach_sprite(SPRITE_SCENE, "fly")
	# Its wings start partway through a beat of their own, too.
	_sprite_tree.advance(_temper.phase.x / TAU)
	_face_sprite(_facing)


## A sleeping bat hovers about where it is, flapping: it hangs in open air, where
## one held still read as broken (Matt, 2026-12-22).
func start_dormant() -> void:
	super.start_dormant()
	_wake_range = _config.bat_wake_range
	_animates_asleep = true
	_swing = _config.bat_sleep_swing


func _physics_process(delta: float) -> void:
	var asleep := _step_dormancy(delta)
	_elapsed += delta
	if not asleep:
		_swing = move_toward(_swing, 1.0, delta / maxf(_config.bat_wake_ease, 0.001))
	_update()


func _update() -> void:
	_facing = BatFlight.facing_at(
		_elapsed, _config.bat_angular_speed, _config.bat_axis_ratio, _half_extents, _facing, _temper
	)
	position = _centre + _swing * BatFlight.offset_at(
		_elapsed, _config.bat_angular_speed, _config.bat_axis_ratio, _half_extents, _temper
	)
	_face_sprite(_facing)


## Its own path, from where it was put and how often it has started over:
## no two bats alike, and no two lives alike, but the same run plays the same.
func _take_temper() -> void:
	_temper = BatFlight.temper(
		hash([Vector2i(_centre), _starts]), _config.bat_rate_spread, _config.bat_flutter, _config.bat_dart
	)


## Back to the start of a new path. A bat left running through a respawn could
## be anywhere in its box; that no box reaches a brazier is a test's to hold
## (`test_bat_flight.gd`), not this function's.
func reset(frozen_for: float) -> void:
	_starts += 1
	_take_temper()
	_elapsed = -maxf(frozen_for, 0.0)
	_swing = _config.bat_sleep_swing if is_dormant else 1.0
	_update()


func status() -> String:
	return "bat" + _status_suffix()
