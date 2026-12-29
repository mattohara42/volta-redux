## Act 2's one level (`levels/act2_caverns.level`, beats 1 to 19 of
## `levels/act2_caverns.beats`): each beat is where the sheet puts it.
extends TestCase

const LEVEL := "res://levels/act2_caverns.level"
const CELL := 16.0
const FLOOR_5 := 14.0 * CELL
const FLOOR_4 := 20.0 * CELL
const FLOOR_3 := 26.0 * CELL
const FLOOR_2 := 36.0 * CELL
const FLOOR_1 := 42.0 * CELL
const HAZARDS: HazardConfig = preload("res://config/hazards.tres")
const MOVEMENT: MovementConfig = preload("res://config/movement.tres")
const WORLD: WorldConfig = preload("res://config/world.tres")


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
	check_eq(lifts.size(), 4, "three ferries and the gate's lift")
	for t in lifts:
		if t.anchor == "Y":
			continue
		var travel := GridRoom.lift_travel(t, CELL)
		check(travel.x > 0.0 and travel.y == 0.0, "ferry %s rides across" % t.anchor)
		var over := false
		for lava in level.lava:
			over = over or (lava.position.x < t.rect.end.x + travel.x and lava.end.x > t.rect.position.x)
		check(over, "ferry %s crosses lava" % t.anchor)


func test_every_jet_tops_out_level_with_the_surface_it_serves() -> void:
	var level := _level()
	var tops: Array[float] = []
	for anchor in ["V", "J"]:
		tops.append(level.thing(anchor).rect.position.y)
	for top in tops:
		check_eq(top, FLOOR_5, "a jet throws you to floor 5's surface")
	check_eq(level.thing("X").rect.position.y, FLOOR_3, "the flue throws you back to the forge hall's floor")
	check_eq(level.of_kind("geyser").size(), 4, "the vent, the well, the flue and the high bank's jet")


func test_the_well_jet_rises_from_rock_not_lava() -> void:
	var level := _level()
	var jet := level.thing("J")
	for lava in level.lava:
		check(not lava.intersects(Rect2(jet.rect.position.x, jet.rect.end.y, jet.rect.size.x, CELL)), "rock under the jet (Matt, 2026-12-27)")


func test_the_tides_flood_over_a_floor_and_sink_under_it() -> void:
	var level := _level()
	var tides := level.of_kind("tide")
	check_eq(tides.size(), 4, "the low passage, the gallery, the shaft and the planks")
	for anchor in ["L", "O"]:
		var tide := level.thing(anchor)
		check(tide.rect.size.x >= 30.0 * CELL, "%s: a long passage" % anchor)
		check_eq(tide.rect.end.y, FLOOR_3, "%s: low tide under the floor-3 passage" % anchor)


func test_the_shaft_tide_climbs_slower_than_a_hero() -> void:
	var level := _level()
	var shaft := level.thing("Z")
	check(shaft.flag("climb"), "the shaft's tide climbs")
	var rise := (shaft.rect.size.y + CELL) / HAZARDS.tide_climb_speed
	check(rise > 3.0, "a climb you can see coming: %.1fs" % rise)
	check(HAZARDS.tide_climb_speed < MOVEMENT.climb_speed, "a ladder outruns it")


func test_the_high_bank_is_a_storey_above_its_jet() -> void:
	var level := _level()
	var jet := level.thing("6")
	var storey := jet.rect.position.y - (FLOOR_2 - 4.0 * CELL)
	check(storey > MOVEMENT.jump_height, "the jet's top is too low to jump onto the bank")
	check(storey - WORLD.hero_height * 0.5 < MOVEMENT.jump_height, "a sword thrown from it is high enough to")


func test_the_gate_lift_passes_its_switch() -> void:
	var level := _level()
	var lift := level.thing("Y")
	var travel := GridRoom.lift_travel(lift, CELL)
	check(travel.x == 0.0 and travel.y > 0.0, "the gate's lift rides down")
	var switch := level.thing("W")
	check_eq(String(switch.params.get("opens", "")), "D", "the switch holds the gate")
	var top_throw := lift.rect.position.y - WORLD.hero_height * 0.5
	var foot_throw := top_throw + travel.y
	check(switch.rect.position.y > top_throw and switch.rect.end.y < foot_throw, "out of reach from either dock, in reach on the way")


func test_it_ends_on_floor_one() -> void:
	var level := _level()
	check(level.exit.size != Vector2.ZERO, "an exit")
	check_eq(level.exit.end.y, FLOOR_1, "on floor 1, at the lair stair's foot")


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
