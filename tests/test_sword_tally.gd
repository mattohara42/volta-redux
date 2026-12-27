## The sword set (Matt, 2026-12-27): three swords you never lose, the hand is
## the set less the ones out, and an empty-handed throw sends the oldest home.
extends TestCase


func test_in_hand_comes_before_out() -> void:
	check_eq(SwordTally.icons(2, 1, 3), [true, true, false] as Array[bool], "two held, one out")


func test_nothing_owned_shows_nothing() -> void:
	check_eq(SwordTally.icons(0, 0, 0).size(), 0, "no swords, no icons")


func test_never_more_than_the_set() -> void:
	check_eq(SwordTally.icons(3, 1, 3).size(), 3, "three held and one out still shows three")
	check_eq(SwordTally.icons(7, 0, 3).size(), 3, "held alone is held to the set too")


func test_negative_counts_are_nothing() -> void:
	check_eq(SwordTally.icons(-1, -2, 3).size(), 0, "a negative count draws no icons")


func test_the_hand_is_the_set_less_the_ones_out() -> void:
	check_eq(SwordTally.in_hand(3, 0), 3, "none out: all three in hand")
	check_eq(SwordTally.in_hand(3, 2), 1, "two stuck in wood: one in hand")
	check_eq(SwordTally.in_hand(3, 3), 0, "all three out: an empty hand")
	check_eq(SwordTally.in_hand(1, 0), 1, "a room that hands out one")
	check_eq(SwordTally.in_hand(3, 5), 0, "never below nothing")


## The chest bug Matt hit (2026-12-27): four slots with three in hand. A sword
## found lying in a level cannot make a fourth.
func test_a_found_sword_adds_nothing_to_a_full_set() -> void:
	check_eq(SwordTally.after_return(3, 3, 0), 3, "a full hand stays three")
	check_eq(SwordTally.after_return(2, 3, 1), 2, "two in hand and one out is already the set")


func test_a_sword_coming_home_fills_the_hand() -> void:
	check_eq(SwordTally.after_return(1, 3, 1), 2, "caught: one more in hand")
	check_eq(SwordTally.after_return(0, 3, 0), 1, "burnt in a barrier: remade in the hand")


## The throw that sends the oldest home has already put a new sword out, so
## the one coming home takes no place in the hand.
func test_the_sword_an_empty_throw_sends_home_adds_nothing() -> void:
	check_eq(SwordTally.after_return(0, 3, 3), 0, "three out after the throw: still empty")


func test_an_empty_throw_calls_the_oldest_stuck_sword() -> void:
	var stuck := SwordFlight.State.EMBEDDED
	var lying := SwordFlight.State.GROUNDED
	var flying := SwordFlight.State.FLYING
	var coming := SwordFlight.State.RETURNING
	check_eq(SwordTally.oldest_to_call([stuck, stuck, stuck] as Array[int]), 0, "the first thrown goes first")
	check_eq(SwordTally.oldest_to_call([flying, lying, stuck] as Array[int]), 1, "one still in the air is passed over")
	check_eq(SwordTally.oldest_to_call([coming, flying, stuck] as Array[int]), 2, "so is one already on its way home")
	check_eq(SwordTally.oldest_to_call([flying, flying, coming] as Array[int]), -1, "all three in the air: nothing to call")
