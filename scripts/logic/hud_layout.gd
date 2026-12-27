## Where the sword counter's pieces sit, as pure functions. `GAMEPLAY.md` rule
## 9: counters live on the hero, not floating on screen (Matt, 2026-12-27).
##
## One row, centred over the top of the hero's frame: the swords, a gap, then
## the ward's flames, their feet on one line so the row reads as a single
## strip. Act 4's gems, once there are any, sit centred above it. The row's
## top left is the origin every other position here is measured from.
##
## Everything is design pixels and whole pixels: a counter drawn at a
## sub-pixel position smears (`ART_DIRECTION.md`). These are sizes, not
## tuning, the same as the drawing in `SwordCounter`.
class_name HudLayout

const SWORD_SIZE := Vector2(5.0, 13.0)
const SWORD_SPACING: float = 7.0
const FLAME_SIZE := Vector2(5.0, 7.0)
const FLAME_SPACING: float = 7.0
const GEM_SIZE := Vector2(6.0, 8.0)
const GEM_SPACING: float = 9.0
## Between the last sword and the first flame, so swords and flames read as two
## counts and not one long one.
const GROUP_GAP: float = 4.0
## Clear air between the top of the hero's frame and the bottom of the row.
const HEAD_GAP: float = 3.0
## Between the gems and the row under them.
const GEM_GAP: float = 3.0
## The row never comes closer than this to the edge of the screen, so a hero at
## the very top or side of the view still shows his count.
const EDGE: float = 2.0


## How wide the row is with `swords` sword icons and `flames` flames.
static func row_width(swords: int, flames: int) -> float:
	var width := 0.0
	if swords > 0:
		width += SWORD_SIZE.x + SWORD_SPACING * float(swords - 1)
	if flames > 0:
		if width > 0.0:
			width += GROUP_GAP
		width += FLAME_SIZE.x + FLAME_SPACING * float(flames - 1)
	return width


## How much room the gems take above the row, gap included. None, none.
static func gem_band(gems: int) -> float:
	return GEM_SIZE.y + GEM_GAP if gems > 0 else 0.0


## The row's top left on screen, in whole pixels. `head` is the top of the
## hero's frame on screen; `screen` is the view's size.
static func row_origin(head: Vector2, swords: int, flames: int, gems: int, screen: Vector2) -> Vector2:
	var width := row_width(swords, flames)
	var left := roundf(head.x - width * 0.5)
	var top := roundf(head.y - HEAD_GAP - SWORD_SIZE.y)
	var lowest_top := EDGE + gem_band(gems)
	left = clampf(left, EDGE, maxf(EDGE, screen.x - EDGE - width))
	top = clampf(top, lowest_top, maxf(lowest_top, screen.y - EDGE - SWORD_SIZE.y))
	return Vector2(left, top)


## The `i`th sword icon's top left, from the row's origin.
static func sword_at(i: int) -> Vector2:
	return Vector2(SWORD_SPACING * float(i), 0.0)


## The `i`th flame's top left, from the row's origin, after `swords` swords.
## Its foot is level with the swords' pommels.
static func flame_at(i: int, swords: int) -> Vector2:
	var start := 0.0
	if swords > 0:
		start = SWORD_SIZE.x + SWORD_SPACING * float(swords - 1) + GROUP_GAP
	return Vector2(start + FLAME_SPACING * float(i), SWORD_SIZE.y - FLAME_SIZE.y)


## The `i`th of `gems` gems' centre, from the row's origin, centred over a row
## `width` wide.
static func gem_centre(i: int, gems: int, width: float) -> Vector2:
	var span := GEM_SIZE.x + GEM_SPACING * float(maxi(gems - 1, 0))
	var left := roundf((width - span) * 0.5)
	return Vector2(left + GEM_SIZE.x * 0.5 + GEM_SPACING * float(i), -GEM_GAP - GEM_SIZE.y * 0.5)


## How visible the counter is, 0 to 1, `since` real seconds after its tally
## last changed: whole for `hold` seconds, then fading to nothing over
## `fade` (Matt, 2026-12-27: always on was too distracting).
static func shown(since: float, hold: float, fade: float) -> float:
	if since <= hold:
		return 1.0
	if fade <= 0.0:
		return 0.0
	return clampf(1.0 - (since - hold) / fade, 0.0, 1.0)
