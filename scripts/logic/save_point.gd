## Where a saved game picks up (`BUILD_PLAN.md` M16: a save per act), where a
## headless test can reach it. `ActState` is the part that reads and writes
## the file and changes the scene.
##
## A save is the act and the room you were in, the brazier you last lit there
## (if any), the swords and gems you had, and the run's tally so far (Matt,
## 2026-10-07: a save at braziers). A game picks up at that brazier, with the
## level otherwise fresh: gates shut, swords you left in walls gone. A save
## from before a brazier was lit picks up at the room's start.
class_name SavePoint

## Bumped when the shape of a save changes, so an old one is ignored rather
## than misread.
const VERSION := 2
const SECTION := "game"


## A save as the values `ActState` writes. `swords` and `gems` are -1 for the
## room's own count rather than a carried one; `room` is empty for the act's
## first room, and `has_brazier` false for a room's start.
static func make(
	act: int, swords: int, act_deaths_before: int, deaths: int, seconds: float,
	room: String = "", brazier: Vector2 = Vector2.ZERO, has_brazier: bool = false, gems: int = -1,
	coals: Array = []
) -> Dictionary:
	return {
		"version": VERSION,
		"act": act,
		"swords": swords,
		"act_deaths_before": act_deaths_before,
		"deaths": deaths,
		"seconds": seconds,
		"room": room,
		"brazier": brazier,
		"has_brazier": has_brazier,
		"gems": gems,
		"coals": coals,
	}


## A save read back, made safe to act on, or empty when there is nothing to
## resume: no save, an old shape, or an act that no longer exists. Counts out
## of range are pulled back into it rather than refused, because a tally a
## little wrong is better than a lost game.
static func resume(data: Dictionary, act_count: int, max_swords: int) -> Dictionary:
	if int(data.get("version", 0)) != VERSION or not data.has("act"):
		return {}
	var act := int(data["act"])
	if act < 0 or act >= act_count:
		return {}
	var deaths := maxi(int(data.get("deaths", 0)), 0)
	return make(
		act,
		clampi(int(data.get("swords", -1)), -1, max_swords),
		clampi(int(data.get("act_deaths_before", 0)), 0, deaths),
		deaths,
		maxf(float(data.get("seconds", 0.0)), 0.0),
		String(data.get("room", "")),
		data.get("brazier", Vector2.ZERO) as Vector2,
		bool(data.get("has_brazier", false)),
		maxi(int(data.get("gems", -1)), -1),
		(data.get("coals", []) as Array).filter(func(k: Variant) -> bool: return k is String),
	)


## Whether this run of the engine plays for real and so may read and write
## the save. A tool or the tests (`--script`) never do: a capture of the first
## room must not depend on where someone's game was left, and walking the
## route must not overwrite it.
static func enabled(cmdline_args: PackedStringArray) -> bool:
	return not cmdline_args.has("--script")
