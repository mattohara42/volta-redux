## The ward: fire that takes an enemy's touch for you (Matt, 2026-12-22:
## "maybe a single touch from an enemy is also not instant death"). It holds
## off beasts and bosses. Lava, spikes and live metal still kill, since those
## are the room and not a fight.
class_name WardRules

enum Outcome {
	## Struck a moment ago: nothing touches him yet.
	SPARED,
	## The ward breaks and he lives.
	HELD,
	## Nothing left to break.
	DIES,
}


static func struck(ward: int, mercy_left: float) -> Outcome:
	if mercy_left > 0.0:
		return Outcome.SPARED
	return Outcome.HELD if ward > 0 else Outcome.DIES


## What the ward takes when it is whole, with `coals` live coals found. With
## the ward turned off a coal gives nothing.
static func full(hits: int, coals: int, most: int) -> int:
	return mini(hits + coals, maxi(most, hits)) if hits > 0 else 0


## Which way a hit throws him: away from what hit him, and backward if it is
## dead centre. `knock` is the push for a hit from his left.
static func knock_velocity(hero_x: float, from_x: float, facing: float, knock: Vector2) -> Vector2:
	var away := signf(hero_x - from_x)
	if is_zero_approx(away):
		away = -signf(facing)
	return Vector2(away * knock.x, knock.y)
