## Act 2's one level, first half (`levels/act2_caverns.level`, beats 1 to 8a
## of `levels/act2_caverns.beats`): each beat is where the sheet puts it.
extends TestCase

const LEVEL := "res://levels/act2_caverns.level"
const CELL := 16.0
const FLOOR_5 := 14.0 * CELL
const FLOOR_4 := 20.0 * CELL
const FLOOR_3 := 26.0 * CELL


func _level() -> LevelGrid.Level:
	return GridRoom.read(LEVEL)


func test_it_reads_clean_and_is_in_act_two() -> void:
	var level := _level()
	check(level.errors.is_empty(), "no errors: %s" % [level.errors])
	var act: ActConfig = load("res://config/act2.tres")
	check_eq(act.rooms[0], "res://scenes/rooms/act2_caverns.tscn", "the act begins with it")
	check(not act.rooms.has("res://scenes/rooms/act2_mouth.tscn"), "in place of the cavern mouth")


func test_the_ferries_ride_across_lava() -> void:
	var level := _level()
	var lifts := level.of_kind("lift")
	check_eq(lifts.size(), 2, "two ferries")
	for t in lifts:
		var travel := GridRoom.lift_travel(t, CELL)
		check(travel.x > 0.0 and travel.y == 0.0, "ferry %s rides across" % t.anchor)
		var over := false
		for lava in level.lava:
			over = over or (lava.position.x < t.rect.end.x + travel.x and lava.end.x > t.rect.position.x)
		check(over, "ferry %s crosses lava" % t.anchor)


func test_every_jet_tops_out_level_with_the_surface_it_serves() -> void:
	var level := _level()
	var tops: Array[float] = []
	for t in level.of_kind("geyser"):
		tops.append(t.rect.position.y)
	check_eq(tops.size(), 2, "the vent and the well's jet")
	for top in tops:
		check_eq(top, FLOOR_5, "a jet throws you to floor 5's surface")


func test_the_well_jet_rises_from_rock_not_lava() -> void:
	var level := _level()
	var jet := level.thing("J")
	for lava in level.lava:
		check(not lava.intersects(Rect2(jet.rect.position.x, jet.rect.end.y, jet.rect.size.x, CELL)), "rock under the jet (Matt, 2026-12-27)")


func test_the_tide_runs_under_the_low_passage() -> void:
	var level := _level()
	var tides := level.of_kind("tide")
	check_eq(tides.size(), 1, "one tide")
	var tide := tides[0]
	check(tide.rect.size.x >= 30.0 * CELL, "a long passage")
	check(tide.rect.position.y > FLOOR_3, "high tide stays under the refuges' tops")


func test_the_graveyard_is_sealed_and_holds_a_coal() -> void:
	var level := _level()
	var top := level.thing("U")
	var bottom := level.thing("T")
	check_eq(String(bottom.params.get("to", "")), "U", "the lip's door leads to the cave")
	check(top.rect.end.y < FLOOR_5 - 6.0 * CELL, "the cave is above the well's top")
	var coal := level.thing("c")
	check(coal != null and coal.kind == "coal", "a live coal in place of the fourth sword")
	check(coal.rect.position.y < FLOOR_5, "up in the cave")
	check_eq(level.of_kind("sword").size(), 0, "no found swords (the set is three)")
