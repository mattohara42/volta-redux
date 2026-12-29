## `WalkBack`, on rooms small enough to see in your head. The claims: a drop
## deeper than the jump strands you unless a ladder serves it, a step the jump
## clears does not, a sword ledge takes you forward and never home, lava is
## never somewhere to stand, and a room the model cannot cross says so.
extends TestCase

const MOVEMENT: MovementConfig = preload("res://config/movement.tres")
const WORLD: WorldConfig = preload("res://config/world.tres")
const SWORD: SwordConfig = preload("res://config/sword.tres")

const WIDTH: float = 640.0
const FLOOR: float = 320.0


func _moves() -> WalkBack.Moves:
	var moves := WalkBack.Moves.new()
	moves.jump_height = MOVEMENT.jump_height
	moves.time_to_apex = MOVEMENT.time_to_apex
	moves.fall_multiplier = MOVEMENT.fall_gravity_multiplier
	moves.run_speed = MOVEMENT.max_run_speed
	moves.max_fall_speed = MOVEMENT.max_fall_speed
	moves.hero_width = WORLD.hero_width
	moves.hero_height = WORLD.hero_height
	moves.sword_range = SWORD.max_range
	moves.sword_length = WORLD.sword_length
	return moves


## A room whose left half stands `step` px above its right half, with walls,
## the hero starting on the left and the exit on the right.
func _stepped(step: float) -> WalkBack.Layout:
	var layout := WalkBack.Layout.new()
	layout.solids = [
		Rect2(0.0, FLOOR - step, 320.0, 360.0 - FLOOR + step),
		Rect2(320.0, FLOOR, WIDTH - 320.0, 360.0 - FLOOR),
		Rect2(-24.0, 0.0, 24.0, 360.0),
		Rect2(WIDTH, 0.0, 24.0, 360.0),
	]
	layout.start = Vector2(40.0, FLOOR - step)
	layout.exit = Rect2(600.0, FLOOR - 48.0, 8.0, 48.0)
	return layout


func test_a_drop_deeper_than_the_jump_strands_you() -> void:
	var report := WalkBack.check(_stepped(MOVEMENT.jump_height + 8.0), _moves())
	check(report.start_found, "the hero starts on the upper level")
	check(report.exit_reached, "the drop takes you to the exit")
	check_eq(report.stranded.size(), 1, "the lower level has no way back")


func test_a_step_the_jump_clears_does_not() -> void:
	var report := WalkBack.check(_stepped(MOVEMENT.jump_height - 16.0), _moves())
	check(report.exit_reached, "the step down takes you to the exit")
	check_eq(report.stranded.size(), 0, "and a jump takes you back up")


func test_a_ladder_is_a_way_back() -> void:
	var step := MOVEMENT.jump_height + 40.0
	var layout := _stepped(step)
	layout.ladders = [Rect2(320.0, FLOOR - step - 28.0, 16.0, step + 28.0)]
	var report := WalkBack.check(layout, _moves())
	check_eq(report.stranded.size(), 0, "the ladder at the foot of the drop serves the top")


## A ladder up through a hole in a floor too high to jump to. The hero is
## wider than one cell, so a one-cell hole stops the climb under the floor,
## and the walk-back model has to know it (N3 slice 1, found by a real run).
func _hole(hole: float) -> WalkBack.Layout:
	var upper := FLOOR - 120.0
	var layout := WalkBack.Layout.new()
	layout.solids = [
		Rect2(0.0, FLOOR, WIDTH, 360.0 - FLOOR),
		Rect2(0.0, upper, 320.0, 16.0),
		Rect2(320.0 + hole, upper, WIDTH - 320.0 - hole, 16.0),
		Rect2(-24.0, 0.0, 24.0, 360.0),
		Rect2(WIDTH, 0.0, 24.0, 360.0),
	]
	layout.ladders = [Rect2(320.0, upper, 16.0, FLOOR - upper)]
	layout.start = Vector2(40.0, FLOOR)
	layout.exit = Rect2(600.0, upper - 48.0, 8.0, 48.0)
	return layout


func test_a_ladder_climbs_only_through_a_hole_the_hero_fits() -> void:
	var narrow := WalkBack.check(_hole(16.0), _moves())
	check(not narrow.exit_reached, "a one-cell hole is narrower than the hero")
	check_eq(narrow.climbable.size(), 1, "the ladder is climbable under the floor only")
	check_eq(narrow.climbable[0].position.y, FLOOR - 104.0 + WORLD.hero_height, "up to a head under the floor")
	var wide := WalkBack.check(_hole(32.0), _moves())
	check(wide.exit_reached, "a two-cell hole lets the hero through")
	check_eq(wide.climbable.size(), 1, "and the ladder is whole")
	check_eq(wide.stranded.size(), 0, "and climbs back down")


## A tall wooden wall in the middle of a flat room: a sword thrown into it is
## the only way over, and coming back over it would need another.
func test_a_sword_ledge_goes_forward_and_never_home() -> void:
	var layout := _stepped(0.0)
	var wall := Rect2(300.0, FLOOR - 100.0, 24.0, 100.0)
	layout.solids.append(wall)
	layout.embeddable = [wall]
	var report := WalkBack.check(layout, _moves())
	check(report.exit_reached, "a ledge in the wood gets you over")
	check_eq(report.stranded.size(), 1, "and the far side has no way home without one")
	layout.embeddable = []
	check(not WalkBack.check(layout, _moves()).exit_reached, "stone gives no ledge, so the exit is out of reach")


## N1: a hero can stop on a ladder, throw from it and jump off it. A wooden
## wall too tall for any ledge thrown from the floor is crossed by one thrown
## from the top of a ladder beside it.
func test_a_sword_thrown_from_a_ladder_is_a_ledge() -> void:
	var layout := _stepped(0.0)
	var wall := Rect2(300.0, 80.0, 24.0, FLOOR - 80.0)
	layout.solids.append(wall)
	layout.embeddable = [wall]
	check(not WalkBack.check(layout, _moves()).exit_reached, "from the floor, no ledge reaches the top")
	layout.ladders = [Rect2(276.0, 144.0, 16.0, FLOOR - 144.0)]
	check(WalkBack.check(layout, _moves()).exit_reached, "from the ladder's top, one does")


## Act 2's high bank: a jet throws you a storey short of a bank with a timber
## face, and off its top you can step onto a shelf beside it. Nothing from the
## floor reaches the bank, and the jet alone leaves you short, but a sword
## thrown from the jet's top is a step the shelf can jump to.
func test_a_sword_thrown_from_a_jets_top_is_a_ledge() -> void:
	var layout := WalkBack.Layout.new()
	var bank_top := FLOOR - 160.0
	var jet_top := bank_top + 64.0
	var face := Rect2(280.0, bank_top, 20.0, 96.0)
	layout.solids = [
		Rect2(0.0, bank_top, 280.0, 360.0 - bank_top),
		face,
		Rect2(280.0, bank_top + 96.0, 20.0, 360.0 - bank_top - 96.0),
		Rect2(332.0, jet_top + 32.0, 48.0, 16.0),
		Rect2(300.0, FLOOR, WIDTH - 300.0, 360.0 - FLOOR),
		Rect2(-24.0, 0.0, 24.0, 360.0),
		Rect2(WIDTH, 0.0, 24.0, 360.0),
	]
	layout.start = Vector2(500.0, FLOOR)
	layout.exit = Rect2(40.0, bank_top - 48.0, 8.0, 48.0)
	check(not WalkBack.check(layout, _moves()).exit_reached, "no jet: the bank is out of reach")
	layout.geysers = [Rect2(300.0, jet_top, 32.0, FLOOR - jet_top)]
	check(not WalkBack.check(layout, _moves()).exit_reached, "a jet alone leaves you a storey short")
	layout.embeddable = [face]
	check(WalkBack.check(layout, _moves()).exit_reached, "a sword in the timber is the step up")


## A portal pair between the lower level and the upper one is a way back up,
## and it runs both ways.
func test_a_portal_pair_is_a_way_back_both_ways() -> void:
	var step := MOVEMENT.jump_height + 40.0
	var layout := _stepped(step)
	check(not WalkBack.check(layout, _moves()).stranded.is_empty(), "without it, the drop strands you")
	layout.portals = [Vector2(500.0, FLOOR), Vector2(100.0, FLOOR - step)]
	check_eq(WalkBack.check(layout, _moves()).stranded.size(), 0, "the door below takes you back up")
	layout.portals = [Vector2(100.0, FLOOR - step), Vector2(500.0, FLOOR)]
	check_eq(WalkBack.check(layout, _moves()).stranded.size(), 0, "whichever door opens first")





func test_lava_is_never_somewhere_to_stand() -> void:
	var layout := _stepped(0.0)
	var pit := Rect2(200.0, FLOOR - 1.0, 40.0, 360.0 - FLOOR)
	layout.deadly = [pit]
	var surfaces := WalkBack.surfaces_of(layout.solids, layout.deadly, WORLD.hero_height)
	for surface in surfaces:
		check(surface.end.x <= pit.position.x or surface.position.x >= pit.end.x,
			"no surface runs under the lava (%s)" % surface)


func test_a_low_ceiling_is_not_somewhere_to_stand() -> void:
	var solids: Array[Rect2] = [
		Rect2(0.0, FLOOR, WIDTH, 40.0),
		Rect2(100.0, FLOOR - WORLD.hero_height + 4.0, 100.0, 8.0),
	]
	var surfaces := WalkBack.surfaces_of(solids, [], WORLD.hero_height)
	for surface in surfaces:
		if is_equal_approx(surface.position.y, FLOOR):
			check(surface.end.x <= 100.0 or surface.position.x >= 200.0,
				"the floor under a slab too low to stand under is not a surface")


## A barrier from floor to ceiling cuts a room in two. Stepping off the end of
## the floor it cuts used to "land" on the far side before the arc checked for
## death, which let the rungs room's floor cross its barrier.
func test_nothing_crosses_a_barrier() -> void:
	var layout := _stepped(0.0)
	layout.deadly = [Rect2(400.0, 0.0, 6.0, FLOOR)]
	var report := WalkBack.check(layout, _moves())
	check(not report.exit_reached, "the exit beyond the barrier is out of reach")


## A slab across a hole in the floor, the exit down the hole: standing on a
## slab that falls takes you down through it, which is the only way there.
func test_a_falling_slab_is_a_way_down_through_it() -> void:
	var layout := WalkBack.Layout.new()
	var slab := Rect2(280.0, FLOOR, 80.0, 16.0)
	layout.solids = [
		Rect2(0.0, FLOOR, 280.0, 16.0),
		slab,
		Rect2(360.0, FLOOR, WIDTH - 360.0, 16.0),
		Rect2(0.0, 600.0, WIDTH, 40.0),
		Rect2(-24.0, 0.0, 24.0, 640.0),
		Rect2(WIDTH, 0.0, 24.0, 640.0),
	]
	layout.start = Vector2(40.0, FLOOR)
	layout.exit = Rect2(320.0, 600.0 - 48.0, 8.0, 48.0)
	var report := WalkBack.check(layout, _moves())
	check(not report.exit_reached, "with the slab only ever present, nothing reaches the floor below")
	layout.slabs = [slab]
	report = WalkBack.check(layout, _moves())
	check(report.exit_reached, "a slab that falls is a way down through it")
	check_eq(report.stranded.size(), 1, "and the floor below has no way back")
