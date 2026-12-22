## The ward takes a hit, spares a moment, and then the next one kills.
extends TestCase


func test_a_ward_takes_one_touch_and_the_next_kills() -> void:
	check_eq(WardRules.struck(1, 0.0), WardRules.Outcome.HELD, "the ward takes it")
	check_eq(WardRules.struck(0, 0.5), WardRules.Outcome.SPARED, "nothing more for a moment, even with none left")
	check_eq(WardRules.struck(0, 0.0), WardRules.Outcome.DIES, "then it is a death again")


func test_a_hit_throws_him_away_from_what_hit_him() -> void:
	var knock := Vector2(100.0, -50.0)
	check_eq(WardRules.knock_velocity(10.0, 0.0, 1.0, knock), Vector2(100.0, -50.0), "from the left, to the right")
	check_eq(WardRules.knock_velocity(0.0, 10.0, -1.0, knock), Vector2(-100.0, -50.0), "from the right, to the left")
	check_eq(WardRules.knock_velocity(5.0, 5.0, 1.0, knock), Vector2(-100.0, -50.0), "dead centre, backward")


## The knock must be shorter than the mercy, or he could be hit while he
## cannot answer.
func test_he_can_move_again_before_he_can_be_hit_again() -> void:
	var config: DeathConfig = load("res://config/death.tres")
	check(config.ward_hits >= 1, "he starts with a ward")
	check(config.knock_seconds < config.mercy_seconds * 0.5, "most of the mercy is his to use")


func test_each_coal_adds_a_touch_up_to_the_cap() -> void:
	check_eq(WardRules.full(1, 0, 3), 1, "none found")
	check_eq(WardRules.full(1, 1, 3), 2, "one")
	check_eq(WardRules.full(1, 9, 3), 3, "never past the cap")
	check_eq(WardRules.full(0, 2, 3), 0, "and none with the ward turned off")
