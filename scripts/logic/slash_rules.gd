## The slash with the sword that never leaves his hand (`SPEC.md`, Matt,
## 2026-10-25). Pure, so the tests can reach it.
##
## It costs nothing and is always there, so what stops it making the throw
## optional is its reach and its recovery: a short box in front of the hero,
## live for a moment, then a pause before the next. Both are dials in
## `config/sword.tres`.
class_name SlashRules

## How many pieces the drawn arc is made of, and how much of the reach it is
## deep at the blade. Look only.
const TRAIL_STEPS: int = 10
const TRAIL_DEPTH: float = 0.45


## Where the strike lands, relative to the hero's centre: a box `reach` px
## out from his front, `height` tall, centred on his middle.
static func box(facing: float, hero_half_width: float, reach: float, height: float) -> Rect2:
	var near := hero_half_width
	var x := near if facing > 0.0 else -near - reach
	return Rect2(x, -height * 0.5, reach, height)


## Whether a slash started `elapsed` seconds ago can still cut.
static func is_striking(elapsed: float, active: float) -> bool:
	return elapsed >= 0.0 and elapsed < active


## Whether a new slash may start: the last one is `elapsed` seconds old, and a
## slash takes `active` to strike and `recovery` more before the hand is free.
## A somersault holds it, though not the throw, and so does a dive's recovery.
static func can_slash(elapsed: float, active: float, recovery: float, somersaulting: bool, recovering: bool) -> bool:
	if somersaulting or recovering:
		return false
	return elapsed >= active + recovery


## The blade's angle while it strikes, radians, for a hero facing right: from
## raised behind (`-sweep / 2` above level) down through level to `sweep / 2`
## below, eased so it whips through the middle. Mirrored by the caller.
static func blade_angle(elapsed: float, active: float, sweep: float) -> float:
	var t := clampf(elapsed / maxf(active, 0.0001), 0.0, 1.0)
	var eased := t * t * (3.0 - 2.0 * t)
	return lerpf(-sweep * 0.5, sweep * 0.5, eased)


## The arc the blade has cut so far, from where the sweep began to `angle`, as
## an outline round the hand for a hero facing right. Its outer edge touches
## the front, top and bottom of the strike's own box, so what is drawn is what
## cuts, and it tapers to nothing where the sweep began.
static func trail(angle: float, sweep: float, reach: float, height: float) -> PackedVector2Array:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var from := -sweep * 0.5
	for i in TRAIL_STEPS + 1:
		var along := float(i) / TRAIL_STEPS
		var a := lerpf(from, angle, along)
		var edge := Vector2(cos(a) * reach, sin(a) * height * 0.5)
		outer.append(edge)
		inner.append(edge * (1.0 - TRAIL_DEPTH * along))
	inner.reverse()
	return outer + inner
