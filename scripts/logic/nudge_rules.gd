## The gentle nudge (`GAMEPLAY.md`, rule 7): after a stretch of wandering,
## the room's main objective pulses softly. Pure, so the tests reach it; the
## `Nudge` node asks the room what is where and hands it in here.
##
## The objective is the next fire on the way to the exit: the nearest unlit
## brazier between the hero and the exit, or the exit itself when none is
## left. Wandering is time spent not getting closer to it. Every
## `progress` px nearer than the hero has ever been starts the clock again,
## and so does a new objective. It points at where, never at how (rule 6).
class_name NudgeRules


class State:
	## Seconds since the hero last got closer to the objective.
	var idle := 0.0
	## The closest the hero has been to it, px.
	var best := INF
	var target := Vector2.INF


## Where the nudge points: the nearest unlit brazier that lies on the way from
## `hero` to `exit` (none behind him by more than `behind` px), or the exit.
## With no exit, the nearest unlit brazier; with neither, `Vector2.INF`.
static func pick(hero: Vector2, unlit: Array[Vector2], exit: Vector2, behind: float) -> Vector2:
	var best := Vector2.INF
	var best_d := INF
	var has_exit := exit != Vector2.INF
	var way := signf(exit.x - hero.x) if has_exit else 0.0
	for at in unlit:
		if has_exit and way != 0.0:
			if (at.x - hero.x) * way < -behind or (exit.x - at.x) * way < 0.0:
				continue
		var d := hero.distance_to(at)
		if d < best_d:
			best_d = d
			best = at
	if best != Vector2.INF:
		return best
	return exit


## One frame. A new `target` starts over; getting `progress` px closer than
## ever starts over; anything else is wandering.
static func step(s: State, target: Vector2, hero: Vector2, progress: float, delta: float) -> void:
	if target == Vector2.INF:
		s.target = target
		s.idle = 0.0
		return
	var d := hero.distance_to(target)
	if target != s.target:
		s.target = target
		s.best = d
		s.idle = 0.0
		return
	if d < s.best - progress:
		s.best = d
		s.idle = 0.0
	else:
		s.idle += delta


## How strongly the objective pulses now, 0 to 1: nothing until `after`
## seconds of wandering, then a soft swell and fade every `period` seconds.
static func pulse(s: State, after: float, period: float) -> float:
	if s.target == Vector2.INF or s.idle < after:
		return 0.0
	return 0.5 - 0.5 * cos(TAU * (s.idle - after) / maxf(period, 0.01))
