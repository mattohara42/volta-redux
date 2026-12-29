## The gentle nudge, as arithmetic (`NudgeRules`, `GAMEPLAY.md` rule 7).
extends TestCase

const DT := 1.0 / 60.0
const AFTER := 20.0
const PERIOD := 1.6


func test_it_points_at_the_next_fire_on_the_way() -> void:
	var unlit: Array[Vector2] = [Vector2(-200, 0), Vector2(300, 0), Vector2(600, 0)]
	var target := NudgeRules.pick(Vector2(100, 0), unlit, Vector2(1000, 0), 32.0)
	check_eq(target, Vector2(300, 0), "the nearest unlit brazier ahead, not the one behind")


func test_with_every_fire_lit_it_points_at_the_exit() -> void:
	var unlit: Array[Vector2] = []
	check_eq(NudgeRules.pick(Vector2(100, 0), unlit, Vector2(1000, 0), 32.0), Vector2(1000, 0), "the exit")


func test_a_brazier_past_the_exit_is_not_on_the_way() -> void:
	var unlit: Array[Vector2] = [Vector2(1200, 0)]
	check_eq(NudgeRules.pick(Vector2(100, 0), unlit, Vector2(1000, 0), 32.0), Vector2(1000, 0), "the exit first")


func test_it_waits_twenty_seconds_of_wandering() -> void:
	var s := NudgeRules.State.new()
	var target := Vector2(500, 0)
	for i in int((AFTER - 1.0) / DT):
		NudgeRules.step(s, target, Vector2(0, 0), 48.0, DT)
	check_eq(NudgeRules.pulse(s, AFTER, PERIOD), 0.0, "nothing before twenty seconds")
	for i in int(2.0 / DT):
		NudgeRules.step(s, target, Vector2(0, 0), 48.0, DT)
	check(NudgeRules.pulse(s, AFTER, PERIOD) > 0.0, "a pulse after")


func test_getting_closer_starts_the_clock_again() -> void:
	var s := NudgeRules.State.new()
	var target := Vector2(500, 0)
	var x := 0.0
	for i in int(40.0 / DT):
		x += 2.0
		NudgeRules.step(s, target, Vector2(minf(x, 480.0), 0), 48.0, DT)
		if x < 400.0:
			check_eq(NudgeRules.pulse(s, AFTER, PERIOD), 0.0, "walking toward it is not wandering")
