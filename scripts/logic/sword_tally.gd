## The sword set's rules, as pure functions (Matt, 2026-12-27: "maybe we just
## get rid of losing swords completely").
##
## You own a set of swords, three unless a room hands out fewer, and you never
## lose one. A sword is either in your hand or out in the world (flying, stuck,
## lying, falling, or out of reach in lava), so the swords in hand are always
## the set less the ones out. A sword burnt by current comes back to the hand.
## Throw with an empty hand and the oldest sword out flies home while the new
## one goes, so no more than the set is ever out.
class_name SwordTally


## One entry per icon, left to right: true for a sword in hand, false for one
## that is out. Never more than `owned`.
static func icons(held: int, out: int, owned: int) -> Array[bool]:
	var result: Array[bool] = []
	for i in mini(maxi(held, 0), owned):
		result.append(true)
	for i in mini(maxi(out, 0), owned - result.size()):
		result.append(false)
	return result


## How many of the set are in hand when `out` are out in the world. Never
## below zero, never above the set.
static func in_hand(owned: int, out: int) -> int:
	return clampi(owned - out, 0, maxi(owned, 0))


## The hand after one sword comes back to it (caught, picked up, or burnt and
## remade): one more, but never more than the set allows with `out` still out.
## So a sword found lying in a level adds nothing to a full set, and the sword
## an empty-handed throw sent home adds nothing either: its place in the set
## went out with the new throw.
static func after_return(held: int, owned: int, out: int) -> int:
	return mini(held + 1, in_hand(owned, out))


## Which sword an empty-handed throw sends home: the oldest out that a recall
## can call. `states` is each sword out, oldest first. One in the air (thrown
## or already on its way home) cannot be called, so it is passed over. -1 when
## none can be called, and then the throw does nothing.
static func oldest_to_call(states: Array[int]) -> int:
	for i in states.size():
		if SwordFlight.answers_recall(states[i] as SwordFlight.State):
			return i
	return -1
