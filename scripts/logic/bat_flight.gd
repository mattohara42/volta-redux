## The bat's path. Pure, so the tests can reach it.
##
## SPEC.md: erratic flight, fast, no ground contact, and the mistake it
## punishes is throwing at a moving target. A true random walk cannot be
## tested or replayed, so this is a Lissajous figure instead: two sine waves at
## a ratio away from 1:1, which never closes into a circle or an ellipse and
## reads as tumbling rather than as a lap.
##
## The room owns the box the bat tumbles inside, the way it owns a ferry's span
## and a geyser's shaft: `half_extents` is a fact about where the bat was put,
## and this file only knows the shape of the path, not where it flies.
class_name BatFlight

## Splits the two axes out of phase, so the path is a figure rather than a
## line traced twice. A quarter turn, the way two waves are put in quadrature.
const PHASE: float = PI * 0.5
## The second waves' speeds against the first, and the darting's: none a
## simple fraction of another, so a path does not come round again soon.
const FLUTTER_RATIO := Vector2(2.3, 1.7)
const DART_RATIO: float = 0.41
## The slice of path `facing_at` reads its direction from, and what counts as
## not moving across it.
const FACING_STEP: float = 0.01
const FACING_DEAD_PX: float = 0.01


## What makes one bat's flight its own (Matt, 2026-12-22: they moved in unison
## and too predictably). The defaults are the plain figure.
class Temper:
	extends RefCounted
	## Where in each wave it starts, radians.
	var phase := Vector2.ZERO
	## How fast it flies against the config's speed.
	var rate := 1.0
	## How much of its path is a second, quicker wave: the tumble.
	var flutter := 0.0
	## How far it runs ahead of its own clock and falls behind it, radians:
	## the darting.
	var dart := 0.0


## A temper drawn from `seed`, so a run can still be replayed and tested.
static func temper(seed: int, rate_spread: float, flutter: float, dart: float) -> Temper:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var t := Temper.new()
	t.phase = Vector2(rng.randf() * TAU, rng.randf() * TAU)
	t.rate = 1.0 + rng.randf_range(-rate_spread, rate_spread)
	t.flutter = flutter
	t.dart = dart
	return t


## Offset from the centre of the box, at `elapsed` seconds. The two waves on
## an axis share it out between them, so it never leaves the box.
static func offset_at(
	elapsed: float, angular_speed: float, axis_ratio: float, half_extents: Vector2,
	temper: Temper = null
) -> Vector2:
	var own := temper if temper != null else Temper.new()
	var angle := elapsed * angular_speed * own.rate
	angle += own.dart * sin(angle * DART_RATIO + own.phase.y)
	# Half the tumble sideways, or it would flip its facing mid-crossing.
	var across := own.flutter * 0.5
	return Vector2(
		half_extents.x * lerpf(sin(angle + own.phase.x), sin(angle * FLUTTER_RATIO.x + own.phase.y), across),
		half_extents.y * lerpf(
			sin(angle * axis_ratio + PHASE + own.phase.y), sin(angle * FLUTTER_RATIO.y + own.phase.x), own.flutter
		)
	)


## Which way it is pointed, for the sprite. Holds the last facing rather than
## flipping at the instant the horizontal speed is exactly zero, which it
## crosses at each end of every swing.
static func facing_at(
	elapsed: float, angular_speed: float, axis_ratio: float, half_extents: Vector2, previous: float,
	temper: Temper = null
) -> float:
	var before := offset_at(elapsed - FACING_STEP, angular_speed, axis_ratio, half_extents, temper).x
	var after := offset_at(elapsed + FACING_STEP, angular_speed, axis_ratio, half_extents, temper).x
	if absf(after - before) < FACING_DEAD_PX:
		return previous
	return signf(after - before)


## The box a bat's centre roams, given the box the level drew for it. A side
## of `box` that touches something solid is pulled in by `body_half`, so the
## drawn bat stops at the wall, floor or ceiling instead of flying into it
## (Matt, 2026-10-25). A side open to air is left alone: the bat may lean out
## over it, as it always could. A box too small for the bat on an axis
## collapses to its middle there, and the bat holds still on that axis.
static func fitted_box(box: Rect2, body_half: Vector2, solids: Array[Rect2]) -> Rect2:
	var left := box.position.x
	var right := box.end.x
	var top := box.position.y
	var bottom := box.end.y
	if _touches(Rect2(box.position.x - 1.0, box.position.y, 1.0, box.size.y), solids):
		left += body_half.x
	if _touches(Rect2(box.end.x, box.position.y, 1.0, box.size.y), solids):
		right -= body_half.x
	if _touches(Rect2(box.position.x, box.position.y - 1.0, box.size.x, 1.0), solids):
		top += body_half.y
	if _touches(Rect2(box.position.x, box.end.y, box.size.x, 1.0), solids):
		bottom -= body_half.y
	if right < left:
		left = (left + right) * 0.5
		right = left
	if bottom < top:
		top = (top + bottom) * 0.5
		bottom = top
	return Rect2(left, top, right - left, bottom - top)


static func _touches(strip: Rect2, solids: Array[Rect2]) -> bool:
	for s in solids:
		if s.intersects(strip):
			return true
	return false
