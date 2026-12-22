## Firelight goes where air goes, and no further.
extends TestCase

const ROWS: Array[String] = [
	"#########",
	"#...#...#",
	"#...#...#",
	"#.......#",
	"#########",
	"#.......#",
	"#########",
]


func _at(from: Vector2i, reach: int, into_stone: int = 1) -> Dictionary:
	var found := {}
	for c in FireSpread.cells(ROWS, from, reach, into_stone):
		found[Vector2i(c.x, c.y)] = c.z
	return found


func test_light_goes_round_a_wall_and_not_through_it() -> void:
	var lit := _at(Vector2i(1, 1), 20)
	check_eq(lit.get(Vector2i(7, 1), -1), 10, "the far side is reached the long way, under the wall")
	check(lit.has(Vector2i(4, 1)), "the wall's own face is lit")
	check(not lit.has(Vector2i(3, 5)), "the room under the floor stays dark")


func test_light_stops_at_its_reach() -> void:
	var lit := _at(Vector2i(1, 3), 3)
	check(lit.has(Vector2i(4, 3)), "three cells off")
	check(not lit.has(Vector2i(5, 3)), "not four")


func test_it_arrives_nearest_first() -> void:
	var last := 0
	for c in FireSpread.cells(ROWS, Vector2i(2, 2), 20, 1):
		check(c.z >= last, "in order")
		last = c.z


func test_a_fire_in_stone_lights_nothing() -> void:
	check(FireSpread.cells(ROWS, Vector2i(0, 0), 5, 1).is_empty(), "nor off the map")
	check(FireSpread.cells(ROWS, Vector2i(-3, 0), 5, 1).is_empty(), "nor outside it")


func test_light_fades_out_at_its_edge() -> void:
	check_eq(FireSpread.strength(0, 10, 4.0), 1.0, "full at the fire")
	check_eq(FireSpread.strength(8, 10, 4.0), 0.5, "half way through the fade")
	check_eq(FireSpread.strength(10, 10, 4.0), 0.0, "nothing at its reach")


## A brazier on the wall lights a room, not a doorway.
func test_the_guardroom_brazier_lights_its_hall_end_to_end() -> void:
	var level := GridRoom.read("res://levels/act1_wall.level")
	var config: AtmosphereConfig = load("res://config/atmosphere.tres")
	var lit := {}
	for c in FireSpread.cells(level.rows, Vector2i(107, 37), config.fire_reach_brazier, 1):
		lit[Vector2i(c.x, c.y)] = FireSpread.strength(c.z, config.fire_reach_brazier, config.fire_fade)
	for at: Vector2i in [Vector2i(68, 37), Vector2i(68, 25), Vector2i(109, 25)]:
		check(float(lit.get(at, 0.0)) > 0.5, "the hall at %s is lit" % at)
